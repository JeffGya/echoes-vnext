extends SceneTree

## V2-STAGE-010 diagnostic: judges hazard placement by level geometry only. NOT a test. Writes only <out_file>.
## Run: godot --headless --path <checkout> --script res://tools/StageHazardGeometryCensus.gd -- <out_file> [seeds_csv] [realms_csv] [completed_csv]

const _GEOM := preload("res://core/realms/StageHazardGeometry.gd")
const D_SEEDS := "101,202,303,404,505,606,707,808"
const D_REALMS := "realm.01,realm.02"
const D_COMPLETED := "0,4"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("usage: -- <out_file> [seeds_csv] [realms_csv] [completed_csv]")
		quit(1)
		return
	var seeds: PackedStringArray = (args[1] if args.size() > 1 else D_SEEDS).split(",", false)
	var realm_ids: PackedStringArray = (args[2] if args.size() > 2 else D_REALMS).split(",", false)
	var completed_list: PackedStringArray = (args[3] if args.size() > 3 else D_COMPLETED).split(",", false)
	var cs := ConfigService.new()
	if not cs.load_balance() or not cs.load_realms():
		push_error("config did not load")
		quit(1)
		return
	var bal: Dictionary = cs.get_balance().get("data", {})
	var realms: Dictionary = (cs.get_realms().get("data", {}) as Dictionary).get("realms", {})
	var stages_cfg: Dictionary = (bal.get("stages", {}) as Dictionary).duplicate(true)
	var hcfg: Dictionary = stages_cfg.get("hazards", {})
	var arms: Dictionary = { "total": _new_arm() }
	for r in realm_ids:
		arms["realm " + r] = _new_arm()
	for c in completed_list:
		arms["completed " + c] = _new_arm()
	var lines: Array = []
	for realm_id in realm_ids:
		if not realms.has(realm_id):
			lines.append("skip %s: not in realms.json" % realm_id)
			continue
		var cfg: Dictionary = (realms[realm_id] as Dictionary).duplicate(true)
		for sd in seeds:
			for cp in completed_list:
				var t0: int = Time.get_ticks_usec()
				var stages: Array = _generate(realm_id, cfg, int(sd), stages_cfg, bal, int(cp))
				var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0 / maxf(stages.size(), 1.0)
				for st in stages:
					var res: Dictionary = _census(st, hcfg, str(cfg.get("virtue", "")), int(sd), int(cp), lines, realm_id == RealmService.PROLOGUE_REALM_ID, "%s seed %s completed %s" % [realm_id, sd, cp])
					res["slow_ms"] = ms
					for a in ["total", "realm " + realm_id, "completed " + cp]:
						_merge(arms[a], res)
	var out: Array = [
		"StageHazardGeometryCensus",
		"args: seeds=%s realms=%s completed=%s" % [",".join(seeds), ",".join(realm_ids), ",".join(completed_list)],
		"Level facts only: no Directive, no walk. Ranges in the notes are PROPOSED by the designer, not Jeff's.",
		"cut_chance (config) = %s | type weights (config) = %s" % [str((hcfg.get("placement", {}) as Dictionary).get("cut_chance", "none")), str(hcfg.get("type_weights", {})) + " | by virtue (config, prologue uses the global row) = " + str(hcfg.get("type_weights_by_virtue", {}))],
	]
	for a in arms:
		out.append("arm %s: %d stages%s" % [a, arms[a]["stages"], "  INVALID (0 stages)" if arms[a]["stages"] == 0 else ""])
	out.append_array(lines)
	for a in arms:
		if arms[a]["stages"] > 0:
			out.append_array(_report(a, arms[a], hcfg))
	var text: String = "\n".join(out) + "\n"
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % args[0])
		quit(1)
		return
	f.store_string(text)
	f.close()
	print(text)
	quit()


func _new_arm() -> Dictionary:
	return { "stages": 0, "expected": 0, "placed": 0, "full": 0, "dropped": 0, "g1_fail": 0, "g1_fail_nocut": 0, "cut_stage": 0,
		"on_cut": 0, "multi_cut": 0, "mixed": 0, "walkable": 0, "ring_n": 0, "ring_ok": 0, "slow_ms": 0.0,
		"cut_counts": [], "cut_ex": [], "f_cells": 0, "f_bridge": 0, "f_unreachable": 0, "f_entry": 0, "f_situation": 0, "f_near_band": 0, "f_surv": 0,
		"gated": 0, "roll_pass": 0, "roll_cut": 0, "roll_ok": 0, "patches": [], "avoid": [], "band": { "near": 0, "mid": 0, "deep": 0 }, "free": [0, 0, 0, 0, 0, 0, 0, 0, 0], "types": {}, "wexp": {} }


func _merge(arm: Dictionary, r: Dictionary) -> void:
	for k in arm:
		if k == "slow_ms":
			arm[k] = maxf(arm[k], float(r[k]))
		elif arm[k] is Array and k == "free":
			for i in 9:
				arm[k][i] += r[k][i]
		elif arm[k] is Array:
			arm[k].append_array(r[k])
		elif arm[k] is Dictionary:
			for kk in r[k]:
				arm[k][kk] = int(arm[k].get(kk, 0)) + int(r[k][kk])
		else:
			arm[k] += r[k]


## Level facts for one stage. Appends a line to `log` when G1 (placement's rule) fails or more than 1 hazard sits on a cut cell.
func _census(st: Dictionary, hcfg: Dictionary, virtue: String, sd: int, cp: int, log: Array, is_prologue: bool, tag: String) -> Dictionary:
	var r: Dictionary = _new_arm()
	var emap: Dictionary = st["explore_map"]
	var bounds := { "w": int(emap["width"]), "h": int(emap["height"]) }
	var walkable: Dictionary = StageTerrain.walkable_set(emap["terrain"])
	var region: Dictionary = GridService.largest_walkable_region(walkable, bounds)
	var hs: Array = emap.get("hidden_hazards", [])
	var drawn: Dictionary = StageHazardPlacement._draw_count(hcfg, sd, int(st["index"]), virtue, cp, is_prologue, region.size())
	var expected: int = int(drawn["base"]) + int(drawn["bonus"])
	var tw: Dictionary = StageHazardPlacement.type_weights(hcfg, virtue, is_prologue)
	var tw_sum: float = 0.0
	for k in tw:
		tw_sum += float(tw[k])
	r["stages"] = 1
	r["expected"] = expected
	r["placed"] = hs.size()
	r["full"] = 1 if hs.size() >= expected else 0
	r["dropped"] = maxi(expected - hs.size(), 0)
	r["walkable"] = walkable.size()
	var g: Dictionary = StageHazardPlacement._graph(region, walkable, bounds)
	var node: Dictionary = g["node"]
	var adj: Array = g["adj"]
	var pp: Dictionary = emap["party_pos"]
	var entry_k := "%d,%d" % [int(pp["col"]), int(pp["row"])]
	if not node.has(entry_k):
		return r
	var entry_i: int = int(node[entry_k])
	var depth: PackedInt32Array = _GEOM.depth_field(adj, entry_i)
	var max_depth: int = 0
	for d in depth:
		max_depth = maxi(max_depth, d)
	var guarded: Array = []
	for s_v in emap.get("situations", []):
		var s: Dictionary = s_v
		var sp: Dictionary = s.get("pos", s)
		var sk := "%d,%d" % [int(sp["col"]), int(sp["row"])]
		if node.has(sk) and depth[int(node[sk])] >= 0:
			guarded.append(int(node[sk]))
	var cut: PackedByteArray = _GEOM.route_cut_cells(adj, entry_i, guarded)
	_cut_availability(r, st, hcfg, sd, region, node, emap, depth, max_depth, guarded, cut, tag, int(drawn["base"]))
	var all_b := PackedByteArray()
	all_b.resize(adj.size())
	var nocut_b := all_b.duplicate()
	var ring_b := all_b.duplicate()
	var hz: Dictionary = {}
	var cut_cells: int = 0
	for h_v in hs:
		var h: Dictionary = h_v
		var key := "%d,%d" % [int(h["col"]), int(h["row"])]
		hz[Vector2i(int(h["col"]), int(h["row"]))] = str(h["type"])
		r["types"][str(h["type"])] = int(r["types"].get(str(h["type"]), 0)) + 1
		for k in tw:
			r["wexp"][k] = int(r["wexp"].get(k, 0)) + roundi(1000.0 * float(tw[k]) / maxf(tw_sum, 1.0))
		if not node.has(key):
			continue
		var i: int = int(node[key])
		all_b[i] = 1
		if cut[i] == 1:
			cut_cells += 1
		else:
			nocut_b[i] = 1
		var share: float = float(depth[i]) / max_depth if max_depth > 0 else 0.0
		r["band"]["near" if share < 1.0 / 3.0 else ("mid" if share < 2.0 / 3.0 else "deep")] += 1
		var free: int = 0
		for dc in [-1, 0, 1]:
			for dr in [-1, 0, 1]:
				var n := Vector2i(int(h["col"]) + dc, int(h["row"]) + dr)
				var nk := "%d,%d" % [n.x, n.y]
				if (dc != 0 or dr != 0) and region.has(nk):
					if not _has_hazard(hs, n):
						free += 1
					if node.has(nk) and int(node[nk]) != entry_i:
						ring_b[int(node[nk])] = 1
		r["free"][free] += 1
		if node.has(key) and int(node[key]) != entry_i:
			ring_b[i] = 1
	r["on_cut"] = cut_cells
	r["cut_stage"] = 1 if cut_cells > 0 else 0
	r["multi_cut"] = 1 if cut_cells > 1 else 0
	if not _GEOM.cut_free_route_exists(adj, entry_i, guarded, all_b):
		r["g1_fail"] = 1
	var nocut_fail: bool = not _GEOM.cut_free_route_exists(adj, entry_i, guarded, nocut_b)
	r["g1_fail_nocut"] = 1 if nocut_fail else 0
	if nocut_fail or cut_cells > 1:
		log.append("FAIL %s stage %d: g1_without_cut_hazard_fail=%s cut_cells=%d" % [tag, int(st["index"]), nocut_fail, cut_cells])
	var free_d: PackedInt32Array = depth
	var blk_d: PackedInt32Array = _GEOM._flood(adj, entry_i, all_b)
	var ring_d: PackedInt32Array = _GEOM._flood(adj, entry_i, ring_b)
	for t in guarded:
		r["ring_n"] += 1
		if ring_d[t] >= 0:
			r["ring_ok"] += 1
		if blk_d[t] >= 0 and free_d[t] > 0:
			r["avoid"].append(float(blk_d[t]) / float(free_d[t]))
	var seen: Dictionary = {}
	for c in hz:
		if seen.has(c):
			continue
		var comp: Array = [c]
		var types: Dictionary = {}
		var same: int = 0
		seen[c] = true
		var q: int = 0
		while q < comp.size():
			var cur: Vector2i = comp[q]
			q += 1
			types[hz[cur]] = true
			same += 1
			for dc in [-1, 0, 1]:
				for dr in [-1, 0, 1]:
					var n: Vector2i = cur + Vector2i(dc, dr)
					if hz.has(n) and not seen.has(n):
						seen[n] = true
						comp.append(n)
		if types.size() > 1:
			r["mixed"] += 1
			log.append("MIXED %s stage %d: touching hazards of different types near %s" % [tag, int(st["index"]), str(c)])
		r["patches"].append(_same_type_patches(comp, hz))
	var flat: Array = []
	for p in r["patches"]:
		flat.append_array(p)
	r["patches"] = flat
	return r

## Section 11. Copies placement's cut hazard step: gate, roll, base filters (bridge, unreachable, entry, situation), then near band.
func _cut_availability(r: Dictionary, st: Dictionary, hcfg: Dictionary, sd: int, region: Dictionary, node: Dictionary, emap: Dictionary, depth: PackedInt32Array, max_depth: int, guarded: Array, cut: PackedByteArray, tag: String, base_count: int) -> void:
	var pc: Dictionary = hcfg.get("placement", {})
	var bridges: Dictionary = StageTerrain.bridge_tile_cell_set(emap["terrain"])
	var entry_cell := Vector2i(int(emap["party_pos"]["col"]), int(emap["party_pos"]["row"]))
	var sit_cells: Array = emap.get("situations", []).map(func(s_v: Dictionary) -> Vector2i: return Vector2i(int(s_v.get("pos", s_v)["col"]), int(s_v.get("pos", s_v)["row"])))
	var n_cut: int = 0
	var examples: Array = []
	for key in region:
		var i: int = int(node[key])
		if cut[i] != 1:
			continue
		n_cut += 1
		var c: Vector2i = StageHazardPlacement._cell(str(key))
		var near_sit: bool = sit_cells.any(func(sc: Vector2i) -> bool: return StageHazardPlacement._cheb(c, sc) < int(pc.get("min_from_situation", 0)))
		var f := { "bridge": bridges.has(key), "unreachable": depth[i] < 0,
			"entry": StageHazardPlacement._cheb(c, entry_cell) < int(pc.get("min_from_entry", 0)), "situation": near_sit,
			"near band": depth[i] >= 0 and StageHazardPlacement._band(depth[i], max_depth, pc.get("depth_band_split", [])) == "near" }
		var why: String = "SURVIVES"
		for k in f:
			r["f_" + str(k).replace(" ", "_")] += int(f[k])
			why = "first removed by " + str(k) if f[k] and why == "SURVIVES" else why
		r["f_surv"] += int(why == "SURVIVES")
		if examples.size() < 3:
			examples.append("  cut cell (%d,%d) depth %d: %s %s" % [c.x, c.y, depth[i], why, str(f)])
	r.merge({ "f_cells": n_cut, "cut_counts": [n_cut] }, true)
	var gated: bool = base_count > 0 and not guarded.is_empty()
	var roll: bool = gated and CampaignSeed.get_rng_from(sd, (StageHazardPlacement._STREAM + ".cut") % int(st["index"])).randf() < float(pc.get("cut_chance", 0.0))
	r.merge({ "gated": int(gated), "roll_pass": int(roll), "roll_cut": int(roll and n_cut > 0), "roll_ok": int(roll and r["f_surv"] > 0) }, true)
	r["cut_ex"] = ["%s stage %d: %d cut cells, %d survive\n%s" % [tag, int(st["index"]), n_cut, r["f_surv"], "\n".join(examples)]] if n_cut > 0 else []


func _has_hazard(hs: Array, c: Vector2i) -> bool:
	for h in hs:
		if int(h["col"]) == c.x and int(h["row"]) == c.y:
			return true
	return false


## Sizes of the same-type touching groups inside one all-type touching component.
func _same_type_patches(comp: Array, hz: Dictionary) -> Array:
	var sizes: Array = []
	var seen: Dictionary = {}
	for c in comp:
		if seen.has(c):
			continue
		var group: Array = [c]
		seen[c] = true
		var q: int = 0
		while q < group.size():
			var cur: Vector2i = group[q]
			q += 1
			for dc in [-1, 0, 1]:
				for dr in [-1, 0, 1]:
					var n: Vector2i = cur + Vector2i(dc, dr)
					if hz.get(n, "") == hz[c] and not seen.has(n):
						seen[n] = true
						group.append(n)
		sizes.append(group.size())
	return sizes


func _pct(a: float, b: float) -> String:
	return "%.1f%%" % (100.0 * a / b) if b > 0.0 else "n/a"


func _q(v: Array, p: float) -> String:
	if v.is_empty():
		return "n/a"
	var s: Array = v.duplicate()
	s.sort()
	return "%.2f" % float(s[clampi(ceili(p * s.size()) - 1, 0, s.size() - 1)])


func _report(name: String, a: Dictionary, hcfg: Dictionary) -> Array:
	var n: float = a["stages"]
	var hz: float = maxf(a["placed"], 1.0)
	var w: Dictionary = hcfg.get("type_weights", {})
	var hist: Array = [0, 0, 0, 0, 0]
	for s in a["patches"]:
		hist[mini(int(s), 5) - 1] += 1
	var types: Array = []
	for k in w:
		types.append("%s %s (weight %s)" % [k, _pct(a["types"].get(k, 0), hz), _pct(float(a["wexp"].get(k, 0)), 1000.0 * hz)])
	return [
		"=== arm %s (%d stages) ===" % [name, a["stages"]],
		"1 placed %d of %d expected; fully placed %s; dropped slots %d  [PROPOSED: fully placed 99%% or more]" % [a["placed"], a["expected"], _pct(a["full"], n), a["dropped"]],
		"2 G1 (all hazard cells blocked) failed in %d stages; failed when the cut hazard is left passable (placement rule) in %d; stages with >1 cut cell %d  [PROPOSED: G1 100%%]" % [a["g1_fail"], a["g1_fail_nocut"], a["multi_cut"]],
		"3 stages with a cut hazard %s; hazards on a route cut cell %s  [PROPOSED: near cut_chance]" % [_pct(a["cut_stage"], n), _pct(a["on_cut"], hz)],
		"4 patches %d: size1 %d, size2 %d, size3 %d, size4 %d, size5+ %d; size-1 share %s; mixed-type touching components %d  [PROPOSED: size-1 50-70%%, mixed none]" % [a["patches"].size(), hist[0], hist[1], hist[2], hist[3], hist[4], _pct(hist[0], maxf(a["patches"].size(), 1.0)), a["mixed"]],
		"5 depth band near %s, mid %s, deep %s  [PROPOSED: near 15%% or less, deep 40%% or more]" % [_pct(a["band"]["near"], hz), _pct(a["band"]["mid"], hz), _pct(a["band"]["deep"], hz)],
		"6 free neighbours of 8: 4 or less %d, 5 %d, 6 %d, 7 %d, 8 %d; under 8 free %s  [no range proposed]" % [a["free"][0] + a["free"][1] + a["free"][2] + a["free"][3] + a["free"][4], a["free"][5], a["free"][6], a["free"][7], a["free"][8], _pct(hz - a["free"][8], hz)],
		"7 avoidance cost (blocked steps / free steps) median %s, p90 %s over %d situations; ring-free %s  [PROPOSED: median 1.0-1.3, p90 2.0 or less, ring-free 60-90%%]" % [_q(a["avoid"], 0.5), _q(a["avoid"], 0.9), a["avoid"].size(), _pct(a["ring_ok"], maxf(a["ring_n"], 1.0))],
		"8 type share: %s  [PROPOSED: within 5 points of weight]" % ", ".join(types),
		"9 hazards per 100 walkable cells %.2f" % (100.0 * a["placed"] / maxf(a["walkable"], 1.0)),
		"10 slowest realm generate, per stage average: %.1f ms" % a["slow_ms"],
	] + _report_cut(a)


func _report_cut(a: Dictionary) -> Array:
	var n: float = a["stages"]
	var cc: Array = a["cut_counts"]
	var total: int = cc.reduce(func(x: int, y: int) -> int: return x + y, 0)
	var mx: int = cc.max() if not cc.is_empty() else 0
	var with_cut: int = cc.filter(func(v: int) -> bool: return v > 0).size()
	return [
		"11 cut hazard availability",
		"  a stages with a route cut cell %s; mean cut cells per stage %.2f; max %d" % [_pct(with_cut, n), float(total) / maxf(n, 1.0), mx],
		"  b of %d cut cells: bridge %d, unreachable %d, within min_from_entry %d, within min_from_situation %d, near band %d; survive all filters %d  [filters overlap]" % [a["f_cells"], a["f_bridge"], a["f_unreachable"], a["f_entry"], a["f_situation"], a["f_near_band"], a["f_surv"]],
		"  c survivors in the base pool %d of %d (all: the door filter reads base cells only)" % [a["f_surv"], a["f_surv"]],
		"  d stages: gate passes %d, cut roll passes %d, roll passes and a cut cell exists %d, roll passes and survivors > 0 %d" % [a["gated"], a["roll_pass"], a["roll_cut"], a["roll_ok"]],
	] + a["cut_ex"].slice(0, 2)



## Same call as RealmService.get_or_create into RealmGenerator.generate, with hazards on and stage_count_max stages.
func _generate(realm_id: String, cfg: Dictionary, realm_seed: int, stages_cfg: Dictionary, bal: Dictionary, completed: int) -> Array:
	var explore_cfg := {
		"sit_count_min": int(cfg.get("sit_count_min", 4)), "sit_count_max": int(cfg.get("sit_count_max", 6)),
		"map_width_min": int(cfg.get("map_width_min", 30)), "map_width_max": int(cfg.get("map_width_max", 45)),
		"map_height_min": int(cfg.get("map_height_min", 30)), "map_height_max": int(cfg.get("map_height_max", 40)),
	}
	if cfg.get("objective_pool", null) is Array:
		explore_cfg["objective_pool"] = cfg["objective_pool"]
	var contact: Dictionary = (bal.get("contact", {}) as Dictionary).duplicate(true)
	contact["realm_id"] = realm_id
	contact["realm_virtue"] = str(cfg.get("virtue", ""))
	return RealmGenerator.generate(
		realm_seed, int(cfg.get("stage_count_max", 3)), int(cfg.get("obj_count_min", 1)), int(cfg.get("obj_count_max", 2)),
		explore_cfg, stages_cfg, contact, cfg, completed)
