class_name StageHazardPlacement
extends RefCounted

## Pure placement of hidden stage hazards. No config load, no state, no tick. Called once per stage by
## RealmGenerator after situations are placed. Every draw uses a NEW seed stream "stage.N.explore.hazard.*",
## so terrain and situation positions of a fixed seed never move. Spacing metric is Chebyshev (ASSUMED A19).
## Candidates are sorted by (col, row) before any draw: Dictionary order must never reach the result.
## Model A (D-72): only level facts (terrain, entry, situations, rules, seed) decide placement.
## Floods use StageTerrain.legal_neighbors over the host region, built once per stage.
## A blocked cell keeps its edges as corners (occupancy only stops entry).
## Base patches never pass base_count and bonus patches start at it, so bonus slots stay append-only.
## Retired streams, never reuse: `.zone`, `.pair`.

const _GEOM := preload("res://core/realms/StageHazardGeometry.gd")

const MODE_LEVEL := "level"
const MODE_RANDOM := "random"
const MODE_NONE := "none"

const _STREAM := "stage.%d.explore.hazard"


## `situations` are SituationModel dicts (cell in `pos`); a bare {col, row} is also read. Returns Array of {id, type, col, row}, in slot order.
## `mode` is internal (probe arms): `level` places patches by depth band and may place one cut hazard, `random` places single cells
## by plain picks, `none` places nothing. `is_prologue` picks counts.prologue instead of the virtue range.
## A realm with no count range returns [] and reports with push_error. A slot that cannot place is dropped; its id is skipped.
static func place(
	width: int,
	height: int,
	walkable: Dictionary,
	bridge_tiles: Dictionary,
	entry: Dictionary,
	situations: Array,
	hazard_cfg: Dictionary,
	realm_seed: int,
	stage_index: int,
	virtue: String,
	mode: String = MODE_LEVEL,
	completed_realms: int = 0,
	is_prologue: bool = false
) -> Array:
	if mode == MODE_NONE or hazard_cfg.is_empty() or walkable.is_empty():
		return []
	var placement_v: Variant = hazard_cfg.get("placement", {})
	var weights_v: Dictionary = type_weights(hazard_cfg, virtue, is_prologue)
	if not placement_v is Dictionary or weights_v.is_empty():
		return []
	var pc: Dictionary = placement_v
	var bounds: Dictionary = { "w": width, "h": height }
	var region: Dictionary = GridService.largest_walkable_region(walkable, bounds)
	if region.is_empty():
		return []

	var drawn: Dictionary = _draw_count(hazard_cfg, realm_seed, stage_index, virtue, completed_realms, is_prologue, region.size())
	var base_count: int = int(drawn["base"])
	var count: int = base_count + int(drawn["bonus"])
	if base_count < 0:
		push_error("StageHazardPlacement: no hazard count range for %s" % ("the prologue" if is_prologue else "virtue '%s'" % virtue))
		return []
	var level: bool = mode == MODE_LEVEL
	var min_entry: int = int(pc.get("min_from_entry", 0))
	var min_sit: int = int(pc.get("min_from_situation", 0))
	var sit_by_type: Dictionary = pc.get("min_from_situation_by_type", {}) if pc.get("min_from_situation_by_type", {}) is Dictionary else {}
	for t_v in sit_by_type:
		min_sit = mini(min_sit, int(sit_by_type[t_v]))
	var max_attempts: int = maxi(int((hazard_cfg.get("retry", {}) as Dictionary).get("max_attempts", 0)), 1)
	var scan_cap: int = maxi(int(pc.get("final_scan_cap", 0)), 0)
	var split: Array = pc.get("depth_band_split", []) if pc.get("depth_band_split", []) is Array else []
	var band_w: Dictionary = pc.get("depth_band_weights", {}) if pc.get("depth_band_weights", {}) is Dictionary else {}
	var size_w: Dictionary = pc.get("patch_size_weights", {}) if pc.get("patch_size_weights", {}) is Dictionary else {}

	var entry_cell := Vector2i(int(entry.get("col", 0)), int(entry.get("row", 0)))
	var sit_cells: Array = []
	for s_v in situations:
		var s: Dictionary = s_v if s_v is Dictionary else {}
		var sp: Dictionary = s.get("pos", s) if s.get("pos", s) is Dictionary else s
		sit_cells.append(Vector2i(int(sp.get("col", 0)), int(sp.get("row", 0))))

	# Flood graph over the host region. A situation the entry cannot reach without hazards is not guarded.
	var graph: Dictionary = _graph(region, walkable, bounds)
	var node: Dictionary = graph["node"]
	var adj: Array = graph["adj"]
	var entry_key := "%d,%d" % [entry_cell.x, entry_cell.y]
	if not node.has(entry_key):
		return []
	var entry_i: int = int(node[entry_key])
	var depth: PackedInt32Array = _GEOM.depth_field(adj, entry_i)
	var max_depth: int = 0
	for d in depth:
		max_depth = maxi(max_depth, d)
	var guarded: Array = []  # node indices
	for sc_v in sit_cells:
		var sc: Vector2i = sc_v
		var sk := "%d,%d" % [sc.x, sc.y]
		if node.has(sk) and depth[int(node[sk])] >= 0:
			guarded.append(int(node[sk]))

	# Base candidates: host region, not a bridge tile, far enough from the entry and every situation.
	# Level mode also needs a depth, so a cell the entry cannot reach is never a candidate there.
	var base: Array = []
	var sit_d: Dictionary = {}  # Vector2i -> Chebyshev distance to the nearest situation, base cells only
	for key in region:
		if bridge_tiles.has(key) or (level and depth[int(node[key])] < 0):
			continue
		var cell: Vector2i = _cell(str(key))
		if _cheb(cell, entry_cell) < min_entry:
			continue
		var d_sit: int = 1 << 30
		for sc_v in sit_cells:
			d_sit = mini(d_sit, _cheb(cell, sc_v as Vector2i))
		if d_sit >= min_sit:
			base.append(cell)
			sit_d[cell] = d_sit
	base.sort_custom(_cell_less)
	var idx_of: Dictionary = {}  # Vector2i -> node index, base cells only
	var band_of: Dictionary = {}  # Vector2i -> "near" | "mid" | "deep", base cells only
	for c_v in base:
		var c: Vector2i = c_v
		idx_of[c] = int(node["%d,%d" % [c.x, c.y]])
		band_of[c] = _band(depth[int(idx_of[c])], max_depth, split)

	# The base pool uses the smallest per-type distance; each type then keeps its own (D-88 option A).
	var sit_ok := func(c: Vector2i, h_type: String) -> bool:
		return int(sit_d[c]) >= int(sit_by_type.get(h_type, pc.get("min_from_situation", 0)))
	var out: Array = []
	var placed: Array = []  # Vector2i
	var placed_types: Array = []  # String, parallel to placed
	# Every hazard cell except the cut hazard. G1 (D-73): `behind` targets (every route passes the cut hazard) are
	# checked with the cut hazard open; `front` targets are checked with it blocked too.
	var blocked := PackedByteArray()
	blocked.resize(adj.size())
	blocked.fill(0)
	var cut_i: int = -1
	var front: Array = guarded
	var behind: Array = []
	var slot: int = 0

	# Cut hazard: rare, at most one, always the first patch (size 1). It skips the open-ground rule (a doorway has few
	# free neighbours, D-73) but keeps distances (base), the band and spacing. It is placed first, so no placed
	# neighbour can fail open ground. A later hazard next to it is rejected by _open_ok only when the cut cell then fails
	# open ground (a narrow doorway); next to a cut cell with open ground (a door in a thin wall) it is allowed.
	# Jeff has not decided this (D-73 note); the current behaviour stays.
	if level and not is_prologue and base_count > 0 and not guarded.is_empty() \
			and CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".cut") % stage_index).randf() < float(pc.get("cut_chance", 0.0)):
		var cut: PackedByteArray = _GEOM.route_cut_cells(adj, entry_i, guarded)
		var c_type: String = _draw_type(weights_v, CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".%d.type") % [stage_index, 0]))
		var doors: Array = base.filter(func(c: Vector2i) -> bool:
			return cut[int(idx_of[c])] == 1 and band_of[c] != "near" and sit_ok.call(c, c_type) and _spaced(c, c_type, placed, placed_types, pc))
		if not doors.is_empty():
			var door: Vector2i = doors[CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".cut.1") % stage_index).randi_range(0, doors.size() - 1)]
			out.append({ "id": "haz.0", "type": c_type, "col": door.x, "row": door.y })
			placed.append(door)
			placed_types.append(c_type)
			slot = 1
			cut_i = int(idx_of[door])
			var only_door := PackedByteArray()
			only_door.resize(adj.size())
			only_door.fill(0)
			only_door[cut_i] = 1
			front = _GEOM.reachable_targets(adj, entry_i, guarded, only_door)
			behind = guarded.filter(func(t: int) -> bool: return not front.has(t))

	# Patches. Bonus slots (>= base_count) form their own patches, so they never change a base patch. A patch that
	# places k of its slots hands the rest to a NEW patch at slot first + k (D-73). A slot is dropped when neither its
	# draws nor the capped final scan find a seed of its type in an allowed band; the next slot then draws its own type.
	while slot < count:
		var first: int = slot
		var size: int = 1
		if level and not size_w.is_empty():
			var room: int = (base_count if first < base_count else count) - first
			size = clampi(int(_draw_type(size_w, CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".%d.patch") % [stage_index, first]))), 1, room)
		var h_type: String = _draw_type(weights_v, CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".%d.type") % [stage_index, first]))
		var pool: Array = _filter(base, placed, placed_types, h_type, pc, region).filter(func(c: Vector2i) -> bool: return sit_ok.call(c, h_type))
		var banded: bool = level and not band_w.is_empty()
		if banded:
			pool = pool.filter(func(c: Vector2i) -> bool: return int(band_w.get(band_of[c], 0)) > 0)
		var seed_cell := Vector2i(-1, -1)
		var no_room := Vector2i(-1, -1)  # first valid pick with no growth neighbour; used only if no better seed
		var attempt: int = 0  # stream index, never reset within a patch
		while seed_cell.x < 0 and attempt < max_attempts and not pool.is_empty():
			var sub: Array = pool
			if banded:
				var avail: Dictionary = {}
				for c_v in pool:
					avail[band_of[c_v]] = int(band_w[band_of[c_v]])
				var band: String = _draw_type(avail, CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".%d.band.%d") % [stage_index, first, attempt]))
				sub = pool.filter(func(c: Vector2i) -> bool: return band_of[c] == band)
			var pick: Vector2i = _pick(sub, realm_seed, stage_index, first, attempt)
			attempt += 1
			pool.erase(pick)
			if not _g1_ok(adj, entry_i, front, behind, blocked, cut_i, int(idx_of[pick])):
				continue
			if size == 1 or _ring([pick], h_type, placed + [pick], placed_types + [h_type], idx_of, region, pc).any(func(c: Vector2i) -> bool: return sit_ok.call(c, h_type)):
				seed_cell = pick
			elif no_room.x < 0:
				no_room = pick
		if seed_cell.x < 0:
			seed_cell = no_room
		# Budget spent: scan the rest in (col, row) order (no draw). The scan examines at most final_scan_cap cells, so
		# a seed costs at most max_attempts + final_scan_cap floods. The slot drops when the scan finds no seed.
		var examined: int = 0
		for c_v in pool:
			if seed_cell.x >= 0 or examined >= scan_cap:
				break
			examined += 1
			if _g1_ok(adj, entry_i, front, behind, blocked, cut_i, int(idx_of[c_v])):
				seed_cell = c_v
		if seed_cell.x < 0:
			slot = first + 1
			continue
		var patch: Array = [seed_cell]
		for step in size:
			if step > 0:
				var grow_rng := CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".%d.grow.%d") % [stage_index, first, step])
				var ring: Array = _ring(patch, h_type, placed, placed_types, idx_of, region, pc).filter(func(c: Vector2i) -> bool: return sit_ok.call(c, h_type))
				var grown := Vector2i(-1, -1)
				var tries: int = 0
				while grown.x < 0 and tries < max_attempts and not ring.is_empty():
					var g: Vector2i = ring[grow_rng.randi_range(0, ring.size() - 1)]
					tries += 1
					ring.erase(g)
					if _g1_ok(adj, entry_i, front, behind, blocked, cut_i, int(idx_of[g])):
						grown = g
				if grown.x < 0:
					break  # the patch stops short; the next patch takes the left-over slots
				patch.append(grown)
			var cell: Vector2i = patch[step]
			out.append({ "id": "haz.%d" % (first + step), "type": h_type, "col": cell.x, "row": cell.y })
			placed.append(cell)
			placed_types.append(h_type)
			blocked[int(idx_of[cell])] = 1
		slot = first + patch.size()
	mark_traps(out, hazard_cfg, realm_seed, stage_index)
	return out


## D-88: each unstable hazard gets `trapped`, one draw on its own stream keyed by hazard index. Runs after every placement
## draw, so no earlier stream moves. With no `trap.share` in config the key is not written.
static func mark_traps(hazards: Array, hazard_cfg: Dictionary, realm_seed: int, stage_index: int) -> void:
	var trap_v: Variant = hazard_cfg.get("trap", {})
	if not trap_v is Dictionary or not (trap_v as Dictionary).has("share"):
		return
	var share: float = float((trap_v as Dictionary)["share"])
	for h_v in hazards:
		var h: Dictionary = h_v
		if str(h["type"]) == "unstable":
			var index: int = int(str(h["id"]).get_slice(".", 1))
			h["trapped"] = CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".%d.trap") % [stage_index, index]).randf() < share


## Growth candidates of a patch, sorted: free 8-neighbours of `patch` that are base cells, not placed, spaced and keep
## open ground for themselves and for placed neighbours. `placed` must already hold the patch cells.
static func _ring(patch: Array, h_type: String, placed: Array, placed_types: Array, idx_of: Dictionary, region: Dictionary, pc: Dictionary) -> Array:
	var ring: Array = []
	for p_v in patch:
		for dc in [-1, 0, 1]:
			for dr in [-1, 0, 1]:
				var n: Vector2i = (p_v as Vector2i) + Vector2i(dc, dr)
				if idx_of.has(n) and not ring.has(n) and not placed.has(n) \
						and _spaced(n, h_type, placed, placed_types, pc) and _open_ok([n], placed, region, pc):
					ring.append(n)
	ring.sort_custom(_cell_less)
	return ring


## The {min, max} range for this realm, or {} when config has none. There is no default range: a virtue missing from
## counts.by_virtue must show up as an error, not as a quiet middle value.
static func count_range(hazard_cfg: Dictionary, virtue: String, is_prologue: bool) -> Dictionary:
	var counts_v: Variant = hazard_cfg.get("counts", {})
	var counts: Dictionary = counts_v if counts_v is Dictionary else {}
	var by_virtue_v: Variant = counts.get("by_virtue", {})
	var by_virtue: Dictionary = by_virtue_v if by_virtue_v is Dictionary else {}
	var range_v: Variant = counts.get("prologue", null) if is_prologue else by_virtue.get(virtue, null)
	if not range_v is Dictionary or not (range_v as Dictionary).has("min") or not (range_v as Dictionary).has("max"):
		return {}
	return range_v


## Hazard count for this stage as { base, bonus }: `base` is one draw in the realm's range, scaled by the host
## region `area` (not in the prologue); `bonus` is +1 per `realm_bonus_every` completed realms, added after scaling.
## The bonus adds slots at the end and never changes earlier slots. base is -1 when there is no range.
static func _draw_count(hazard_cfg: Dictionary, realm_seed: int, stage_index: int, virtue: String, completed_realms: int, is_prologue: bool, area: int) -> Dictionary:
	var range_d: Dictionary = count_range(hazard_cfg, virtue, is_prologue)
	if range_d.is_empty():
		return { "base": -1, "bonus": 0 }
	var lo: int = int(range_d["min"])
	var hi: int = maxi(int(range_d["max"]), lo)
	var n: int = CampaignSeed.get_rng_from(realm_seed, (_STREAM + ".count") % stage_index).randi_range(lo, hi)
	var counts: Dictionary = hazard_cfg.get("counts", {}) if hazard_cfg.get("counts", {}) is Dictionary else {}
	if not is_prologue:
		n = _scale_count(n, area, counts)
	var every: int = int(counts.get("realm_bonus_every", 0))
	var bonus: int = maxi(completed_realms, 0) / every if every > 0 else 0
	return { "base": n, "bonus": bonus }


## D-72 formula A: max(n, floor(n * min(area / area_reference_cells, area_scale_max) + 0.5)). The floor keeps `n`
## on small maps. With no reference the count is `n`.
static func _scale_count(n: int, area: int, counts: Dictionary) -> int:
	var ref: float = float(counts.get("area_reference_cells", 0))
	if ref <= 0.0:
		return n
	var share: float = minf(float(area) / ref, float(counts.get("area_scale_max", 1.0)))
	return maxi(n, floori(n * share + 0.5))


## Type weights for this realm: the `type_weights_by_virtue` row, else the global `type_weights`. The prologue and a
## missing or malformed row (not a Dictionary, a non-number, or a sum of 0 or less) use the global weights without a message.
static func type_weights(hazard_cfg: Dictionary, virtue: String, is_prologue: bool) -> Dictionary:
	var global_v: Variant = hazard_cfg.get("type_weights", {})
	var global: Dictionary = global_v if global_v is Dictionary else {}
	var by_v: Variant = hazard_cfg.get("type_weights_by_virtue", {})
	var row_v: Variant = (by_v as Dictionary).get(virtue, null) if by_v is Dictionary and not is_prologue else null
	if not row_v is Dictionary or (row_v as Dictionary).is_empty():
		return global
	var total: int = 0
	for k in row_v:
		if not (row_v[k] is int or row_v[k] is float):
			return global
		total += int(row_v[k])
	return row_v if total > 0 else global


## Weighted type draw. Keys are sorted so the JSON key order never changes the mapping.
static func _draw_type(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var keys: Array = weights.keys()
	keys.sort()
	var total: int = 0
	for k in keys:
		total += maxi(int(weights[k]), 0)
	if total <= 0:
		return str(keys[0])
	var roll: int = rng.randi_range(0, total - 1)
	for k in keys:
		roll -= maxi(int(weights[k]), 0)
		if roll < 0:
			return str(k)
	return str(keys[keys.size() - 1])


## Attempt 0 uses the `pick` stream, attempt r uses `retry.r`.
static func _pick(pool: Array, realm_seed: int, stage_index: int, slot: int, attempt: int) -> Vector2i:
	var path: String = (_STREAM + ".%d.pick") % [stage_index, slot] if attempt == 0 \
		else (_STREAM + ".%d.retry.%d") % [stage_index, slot, attempt]
	var rng := CampaignSeed.get_rng_from(realm_seed, path)
	return pool[rng.randi_range(0, pool.size() - 1)]


## Cells of type `h_type` that pass the spacing rule and the open-ground rule against placed hazards. Keeps input order.
static func _filter(base: Array, placed: Array, placed_types: Array, h_type: String, pc: Dictionary, region: Dictionary) -> Array:
	var out: Array = []
	for c_v in base:
		var c: Vector2i = c_v
		if _spaced(c, h_type, placed, placed_types, pc) and _open_ok([c], placed, region, pc):
			out.append(c)
	return out


## Chebyshev spacing: min_between_same to a placed hazard of the same type, min_between_other to any other type.
static func _spaced(c: Vector2i, h_type: String, placed: Array, placed_types: Array, pc: Dictionary) -> bool:
	var same: int = int(pc.get("min_between_same", 0))
	var other: int = int(pc.get("min_between_other", 0))
	for i in placed.size():
		if _cheb(c, placed[i] as Vector2i) < (same if str(placed_types[i]) == h_type else other):
			return false
	return true


## Open-ground rule for new hazard cells `cands`. Checks each candidate and each placed hazard next to one (a new
## hazard must not take a free neighbour an earlier hazard needs). Uses no RNG draw.
static func _open_ok(cands: Array, placed: Array, region: Dictionary, pc: Dictionary) -> bool:
	var hz: Dictionary = {}
	for h_v in placed + cands:
		hz[h_v] = true
	for h_v in hz:
		var h: Vector2i = h_v
		var touched: bool = cands.has(h)
		for c_v in cands:
			touched = touched or _cheb(h, c_v as Vector2i) == 1
		if touched and not _open_cell(h, hz, region, pc):
			return false
	return true


## A neighbour is free if it is a host-region cell and not a hazard. Passes with >= open_min_free free of 8 on
## >= open_min_sides of 4 sides; a side (N: NW,N,NE ...) is open if one of its 3 cells is free, a corner counts for 2.
static func _open_cell(h: Vector2i, hz: Dictionary, region: Dictionary, pc: Dictionary) -> bool:
	var free: int = 0
	var sides: int = 0  # bits N=1, E=2, S=4, W=8
	for dc in [-1, 0, 1]:
		for dr in [-1, 0, 1]:
			var n := Vector2i(h.x + dc, h.y + dr)
			if n == h or hz.has(n) or not region.has("%d,%d" % [n.x, n.y]):
				continue
			free += 1
			sides |= (1 if dr < 0 else 0) | (2 if dc > 0 else 0) | (4 if dr > 0 else 0) | (8 if dc < 0 else 0)
	var open_sides: int = (sides & 1) + ((sides >> 1) & 1) + ((sides >> 2) & 1) + ((sides >> 3) & 1)
	return free >= int(pc.get("open_min_free", 0)) and open_sides >= int(pc.get("open_min_sides", 0))


## G1 (D-73), with `blocked` (every hazard cell except the cut hazard) and `cand` blocked:
## - each `behind` target (node index; every route passes the cut hazard `cut`) is reachable with `cut` open;
## - each `front` target is reachable with `cut` blocked too. With no cut hazard, `cut` is -1 and `behind` is empty.
## Only hazard cells block, not a ring around them.
static func _g1_ok(adj: Array, entry: int, front: Array, behind: Array, blocked: PackedByteArray, cut: int, cand: int) -> bool:
	var b: PackedByteArray = blocked.duplicate()
	b[cand] = 1
	if not behind.is_empty() and not _GEOM.cut_free_route_exists(adj, entry, behind, b):
		return false
	if cut >= 0:
		b[cut] = 1
	return _GEOM.cut_free_route_exists(adj, entry, front, b)


## Depth band of a cell by its share of the deepest cell: near below split[0], mid below split[1], deep otherwise.
static func _band(d: int, max_depth: int, split: Array) -> String:
	var share: float = float(d) / max_depth if max_depth > 0 else 0.0
	if split.size() < 2:
		return "deep"
	return "near" if share < float(split[0]) else ("mid" if share < float(split[1]) else "deep")


## Nodes are host-region cells; edges are StageTerrain.legal_neighbors inside the region.
static func _graph(region: Dictionary, walkable: Dictionary, bounds: Dictionary) -> Dictionary:
	var keys: Array = region.keys()
	keys.sort()
	var node: Dictionary = {}
	for i in keys.size():
		node[keys[i]] = i
	var adj: Array = []
	for k in keys:
		var c: Vector2i = _cell(str(k))
		var ns := PackedInt32Array()
		for n_v in StageTerrain.legal_neighbors({ "col": c.x, "row": c.y }, walkable, bounds):
			var nk := "%d,%d" % [int((n_v as Dictionary)["col"]), int((n_v as Dictionary)["row"])]
			if node.has(nk):
				ns.append(int(node[nk]))
		adj.append(ns)
	return { "node": node, "adj": adj }


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func _cell(key: String) -> Vector2i:
	var parts: PackedStringArray = key.split(",")
	return Vector2i(int(parts[0]), int(parts[1]))


static func _cell_less(a: Vector2i, b: Vector2i) -> bool:
	return a.x < b.x or (a.x == b.x and a.y < b.y)
