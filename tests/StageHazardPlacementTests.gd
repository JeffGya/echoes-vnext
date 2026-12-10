# res://tests/StageHazardPlacementTests.gd
# V2-STAGE-010 step B1: hidden hazard placement. Inert: nothing reads the hazards yet.
# Suites: `hazard_place` (placement rules, determinism, streams) and `hazard_guard` (durable keys survive a session reset).
# Filter: `tests =hazard_place,hazard_guard`.
# Names marked PROPOSED are not named in the contract.

class_name StageHazardPlacementTests
extends RefCounted

const _SEEDS: Array = [101, 202, 303, 404, 505, 606]
## Tests that check routes with MovementPathService (slow on large maps) use fewer seeds.
const _OSEEDS: Array = [101, 202, 303]
const GeomScript := preload("res://core/realms/StageHazardGeometry.gd")


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardPlacementTests
	runner.register_test("hazard_place/deterministic_same_seed", Callable(t, "_t_deterministic"))
	runner.register_test("hazard_place/streams_append_only", Callable(t, "_t_streams_append_only"))
	runner.register_test("hazard_place/streams_named_as_planned", Callable(t, "_t_streams_named"))  # PROPOSED
	runner.register_test("hazard_place/count_by_virtue", Callable(t, "_t_count_by_virtue"))
	runner.register_test("hazard_place/count_realm_bonus", Callable(t, "_t_count_realm_bonus"))
	runner.register_test("hazard_place/bonus_append_only_level", Callable(t, "_t_bonus_append_only_level"))
	runner.register_test("hazard_place/level_keys_in_config", Callable(t, "_t_level_keys_config"))  # PROPOSED
	runner.register_test("hazard_place/area_scaling_arithmetic", Callable(t, "_t_area_scaling"))  # PROPOSED
	runner.register_test("hazard_place/cut_door_hazard", Callable(t, "_t_cut_door"))  # PROPOSED
	runner.register_test("hazard_place/corridor_open_ground", Callable(t, "_t_corridors"))  # PROPOSED
	runner.register_test("hazard_place/g1_patch_in_corridor", Callable(t, "_t_g1_patch"))  # PROPOSED
	runner.register_test("hazard_place/patch_one_type", Callable(t, "_t_patch_one_type"))  # PROPOSED
	runner.register_test("hazard_place/near_band_weight_zero", Callable(t, "_t_near_band_zero"))  # PROPOSED
	runner.register_test("hazard_place/leftover_slots_reseeded", Callable(t, "_t_leftover_reseeded"))  # PROPOSED, D-73
	runner.register_test("hazard_place/cut_exemption_narrowed", Callable(t, "_t_cut_narrowed"))  # PROPOSED, D-73
	runner.register_test("hazard_place/cut_doorway_skips_open_ground", Callable(t, "_t_cut_doorway"))  # PROPOSED, D-73
	runner.register_test("hazard_place/cut_two_situations_front_stays_open", Callable(t, "_t_cut_two_sits"))  # PROPOSED, D-73
	runner.register_test("hazard_place/final_scan_cap", Callable(t, "_t_scan_cap"))  # PROPOSED, D-73
	runner.register_test("hazard_place/bonus_applies_to_prologue",Callable(t, "_t_bonus_prologue"))
	runner.register_test("hazard_place/generate_picks_prologue_range_by_realm_id", Callable(t, "_t_generate_prologue_range"))
	runner.register_test("hazard_place/completed_count_rules", Callable(t, "_t_completed_count_rules"))
	runner.register_test("hazard_place/get_or_create_passes_completed_count", Callable(t, "_t_get_or_create_count"))
	runner.register_test("hazard_place/get_or_create_rerun_excludes_itself", Callable(t, "_t_get_or_create_rerun"))
	runner.register_test("hazard_place/cap_removed_places_all_slots", Callable(t, "_t_cap_removed"))  # PROPOSED
	runner.register_test("hazard_place/open_ground_fixtures", Callable(t, "_t_open_ground"))  # PROPOSED
	runner.register_test("hazard_place/open_ground_sides_rule", Callable(t, "_t_open_sides"))  # PROPOSED
	runner.register_test("hazard_place/open_ground_protects_placed", Callable(t, "_t_open_protects_placed"))  # PROPOSED
	runner.register_test("hazard_place/open_ground_holds_generated", Callable(t, "_t_open_generated"))  # PROPOSED
	runner.register_test("hazard_place/spacing_by_type", Callable(t, "_t_spacing_by_type"))  # PROPOSED
	runner.register_test("hazard_place/open_rule_deterministic", Callable(t, "_t_open_deterministic"))  # PROPOSED
	runner.register_test("hazard_place/min_from_situation_two", Callable(t, "_t_min_from_situation"))
	runner.register_test("hazard_place/count_range_missing_reported", Callable(t, "_t_count_missing"))
	runner.register_test("hazard_place/config_has_every_virtue_and_prologue", Callable(t, "_t_config_complete"))
	runner.register_test("hazard_place/type_weights_follow_seed", Callable(t, "_t_type_weights"))
	runner.register_test("hazard_place/type_weights_by_virtue_follow_seed", Callable(t, "_t_tw_follow"))
	runner.register_test("hazard_place/type_weights_every_virtue_present", Callable(t, "_t_tw_every_virtue"))
	runner.register_test("hazard_place/type_weights_missing_virtue_falls_back", Callable(t, "_t_tw_missing"))
	runner.register_test("hazard_place/type_weights_prologue_uses_global", Callable(t, "_t_tw_prologue"))
	runner.register_test("hazard_place/type_draw_count_unchanged", Callable(t, "_t_tw_draw_count"))
	runner.register_test("hazard_place/type_floor_all_types_reachable", Callable(t, "_t_tw_reachable"))
	runner.register_test("hazard_place/on_walkable_host_region", Callable(t, "_t_walkable_host"))
	runner.register_test("hazard_place/never_on_bridge", Callable(t, "_t_never_on_bridge"))
	runner.register_test("hazard_place/min_distances", Callable(t, "_t_min_distances"))
	runner.register_test("hazard_place/safe_route_to_every_situation", Callable(t, "_t_safe_route"))
	runner.register_test("hazard_place/order_independent", Callable(t, "_t_order_independent"))  # PROPOSED
	runner.register_test("hazard_place/walkable_unchanged", Callable(t, "_t_walkable_unchanged"))
	runner.register_test("hazard_place/max_map_size_runtime", Callable(t, "_t_max_map_runtime"))
	runner.register_test("hazard_place/reachability_100pct_over_N_seeds", Callable(t, "_t_reachability"))
	runner.register_test("hazard_place/none_when_cfg_absent", Callable(t, "_t_none_when_absent"))
	runner.register_test("hazard_place/locked_after_entry", Callable(t, "_t_locked_after_entry"))
	runner.register_test("hazard_place/bridge_cells_subset_of_walkable", Callable(t, "_t_bridge_subset"))  # PROPOSED
	runner.register_test("hazard_place/hidden_hazards_survive_reset_state", Callable(t, "_t_survive_reset"))  # PROPOSED
	runner.register_test("hazard_guard/session_reset_keeps_lists_and_clears_beats", Callable(t, "_t_reset_lists_and_beats"))


# ---- helpers -------------------------------------------------------------------------------------------------

static func _result(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _hazard_cfg() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return {}
	return ConfigService.get_stage_hazards_cfg(cs)


## Production balance and realm data, read once per test.
static func _load() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance() or not cs.load_realms():
		return {}
	var bal: Dictionary = cs.get_balance().get("data", {})
	var realms: Dictionary = (cs.get_realms().get("data", {}) as Dictionary).get("realms", {})
	return { "stages": bal.get("stages", {}), "contact": bal.get("contact", {}), "realms": realms }


## Mirrors RealmService.get_or_create's call into RealmGenerator.generate.
static func _gen(env: Dictionary, realm_id: String, realm_seed: int, hazards_on: bool, virtue: String = "") -> Array:
	var cfg: Dictionary = (env["realms"][realm_id] as Dictionary).duplicate(true)
	if virtue != "":
		cfg["virtue"] = virtue
	var explore_cfg := {
		"sit_count_min": int(cfg.get("sit_count_min", 4)), "sit_count_max": int(cfg.get("sit_count_max", 6)),
		"map_width_min": int(cfg.get("map_width_min", 30)), "map_width_max": int(cfg.get("map_width_max", 45)),
		"map_height_min": int(cfg.get("map_height_min", 30)), "map_height_max": int(cfg.get("map_height_max", 40)),
	}
	if cfg.get("objective_pool", null) is Array:
		explore_cfg["objective_pool"] = cfg["objective_pool"]
	var stages_cfg: Dictionary = (env["stages"] as Dictionary).duplicate(true)
	if not hazards_on:
		stages_cfg.erase("hazards")
	var contact: Dictionary = (env["contact"] as Dictionary).duplicate(true)
	contact["realm_id"] = realm_id
	contact["realm_virtue"] = str(cfg.get("virtue", ""))
	return RealmGenerator.generate(
		realm_seed, int(cfg.get("stage_count_max", 3)), int(cfg.get("obj_count_min", 1)), int(cfg.get("obj_count_max", 2)),
		explore_cfg, stages_cfg, contact, cfg
	)


static func _open(w: int, h: int) -> Dictionary:
	var walkable: Dictionary = {}
	for c in w:
		for r in h:
			walkable["%d,%d" % [c, r]] = true
	return walkable


static func _sit(c: int, r: int) -> Dictionary:
	return { "col": c, "row": r }


## Open 40x40 map, entry (0,20), five situations in column 34.
static func _open_fixture() -> Dictionary:
	return { "w": 40, "h": 40, "walkable": _open(40, 40), "entry": _sit(0, 20),
		"sits": [_sit(34, 6), _sit(34, 13), _sit(34, 20), _sit(34, 27), _sit(34, 34)] }


## Open 30x30 map for tests that place hundreds of times.
static func _small_fixture() -> Dictionary:
	return { "w": 30, "h": 30, "walkable": _open(30, 30), "entry": _sit(0, 15),
		"sits": [_sit(24, 6), _sit(24, 15), _sit(24, 24)] }


static func _place(fx: Dictionary, cfg: Dictionary, realm_seed: int, stage: int, virtue: String, mode: String = "level", bridges: Dictionary = {}, completed: int = 0, prologue: bool = false) -> Array:
	return StageHazardPlacement.place(int(fx["w"]), int(fx["h"]), fx["walkable"], bridges, fx["entry"], fx["sits"], cfg, realm_seed, stage, virtue, mode, completed, prologue)


## A generated situation keeps its cell in `pos`; fixtures use a bare cell.
static func _pos(c: Dictionary) -> Dictionary:
	return c["pos"] if c.has("pos") else c


static func _cheb(a: Dictionary, b: Dictionary) -> int:
	a = _pos(a)
	b = _pos(b)
	return maxi(absi(int(a["col"]) - int(b["col"])), absi(int(a["row"]) - int(b["row"])))


static func _path(entry: Dictionary, sit: Dictionary, walkable: Dictionary, bounds: Dictionary, blocked: Dictionary = {}) -> Dictionary:
	return MovementPathService.shortest_path(entry, sit, walkable, {}, bounds, {}, blocked)


## Cells of the hazard list per stage of a generated realm: [{stage, emap, bounds, walkable, region, bridges}].
static func _stage_views(stages: Array) -> Array:
	var out: Array = []
	for s in stages:
		var emap: Dictionary = (s as Dictionary)["explore_map"]
		var bounds := { "w": int(emap["width"]), "h": int(emap["height"]) }
		var walkable: Dictionary = StageTerrain.walkable_set(emap["terrain"])
		out.append({ "emap": emap, "bounds": bounds, "walkable": walkable,
			"region": GridService.largest_walkable_region(walkable, bounds),
			"bridges": StageTerrain.bridge_tile_cell_set(emap["terrain"]) })
	return out


static func _prologue_virtues(cfg: Dictionary) -> Array:
	var v: Array = (cfg["counts"]["by_virtue"] as Dictionary).keys()
	v.sort()
	return v


# ---- determinism and streams ---------------------------------------------------------------------------------

static func _t_deterministic() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	var first: Array = _place(fx, cfg, 777, 0, "courage")
	if first.is_empty():
		return { "ok": false, "error": "fixture placed no hazards" }
	if str(first) != str(_place(fx, cfg, 777, 0, "courage")):
		m.append("same seed gave two results")
	var differs := false
	for s in _SEEDS:
		if str(_place(fx, cfg, s, 0, "courage")) != str(first):
			differs = true
	if not differs:
		m.append("six other seeds all gave the first result")
	var env := _load()
	if str(_gen(env, "realm.01", 12345, true)) != str(_gen(env, "realm.01", 12345, true)):
		m.append("RealmGenerator.generate with hazards is not deterministic")
	return _result(m)


static func _t_streams_append_only() -> Dictionary:
	var m: Array = []
	var env := _load()
	var placed_total := 0
	for realm_id in ["realm.01", "realm.02"]:
		for s in [12345, 777]:
			var with_h: Array = _gen(env, realm_id, s, true)
			var without: Array = _gen(env, realm_id, s, false)
			if with_h.size() != without.size():
				m.append("%s/%d stage count differs" % [realm_id, s])
				continue
			for i in with_h.size():
				var a: Dictionary = (with_h[i] as Dictionary).duplicate(true)
				var b: Dictionary = (without[i] as Dictionary).duplicate(true)
				var ea: Dictionary = a["explore_map"]
				placed_total += (ea["hidden_hazards"] as Array).size()
				for key in ["hidden_hazards", "known_hazards", "stop_events_seen"]:
					(a["explore_map"] as Dictionary).erase(key)
					(b["explore_map"] as Dictionary).erase(key)
				if str(a) != str(b):
					m.append("%s/%d stage %d differs once hazards are on" % [realm_id, s, i])
	if placed_total == 0:
		m.append("no hazards were placed, so the comparison proves nothing")
	# The walk streams (.look, .slip, and the D-90 trap streams .trap, .slip.T.bias, .ambush.T) and the D-72 streams (.patch, .band, .grow, .cut) are appended: each path must give
	# its own draw, apart from every placement stream. `.pair`, `.route` and `.zone` are RETIRED: listed so no new
	# stream reuses their paths.
	var firsts: Dictionary = {}
	for tail in ["count", "0.type", "0.pick", "0.pair", "0.retry.1", "0.route", "0.zone", "0.look.1", "0.slip.1",
			"0.patch", "0.band.0", "0.grow.1", "cut", "cut.1", "0.trap", "0.slip.1.bias", "0.ambush.1"]:
		firsts[tail] = CampaignSeed.get_rng_from(12345, "stage.0.explore.hazard." + tail).randi()
	if (firsts.values() as Array).size() != _unique(firsts.values()).size():
		m.append("two hazard stream paths draw the same first value: %s" % [firsts])
	if CampaignSeed.get_rng_from(12345, "stage.0.explore.hazard.0.slip.1").randi() == CampaignSeed.get_rng_from(12345, "stage.0.explore.hazard.0.slip.2").randi():
		m.append("the slip stream must be keyed by the Advance turn")
	return _result(m)


static func _unique(values: Array) -> Array:
	var out: Array = []
	for v in values:
		if not out.has(v):
			out.append(v)
	return out


## Weighted draw by hand: keys sorted, roll in 0..total-1, first key whose running sum passes the roll.
static func _hand_draw(weights: Dictionary, path: String, realm_seed: int) -> String:
	var keys: Array = weights.keys()
	keys.sort()
	var total := 0
	for k in keys:
		total += int(weights[k])
	var roll: int = CampaignSeed.get_rng_from(realm_seed, path).randi_range(0, total - 1)
	for k in keys:
		roll -= int(weights[k])
		if roll < 0:
			return str(k)
	return ""


## Pins each stream path to its job by redrawing the value by hand. A swapped path changes the result.
## Count: the open fixture has 1600 host cells; 1600 / 250 = 6.4, capped at 3.0, so count = max(n, floor(3n + 0.5)) = 3n.
static func _t_streams_named() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	var realm_seed := 4242
	var stage := 1
	var got: Array = _place(fx, cfg, realm_seed, stage, "courage", "random")
	var range_d: Dictionary = cfg["counts"]["by_virtue"]["courage"]
	var want_count: int = 3 * CampaignSeed.get_rng_from(realm_seed, "stage.%d.explore.hazard.count" % stage).randi_range(int(range_d["min"]), int(range_d["max"]))
	if got.size() != want_count:
		m.append("count is %d, 3 x the .count stream gives %d" % [got.size(), want_count])
	if got.is_empty():
		return _result(m)
	var want_type := _hand_draw(cfg["type_weights_by_virtue"]["courage"], "stage.%d.explore.hazard.0.type" % stage, realm_seed)
	if str((got[0] as Dictionary)["type"]) != want_type:
		m.append("hazard 0 type is %s, the .type stream gives %s" % [(got[0] as Dictionary)["type"], want_type])
	# First pick: the production slot-0 pool sorted by (col, row): entry and situation distances and the open-ground
	# rule (no hazard placed yet, so spacing removes nothing; the open rule drops the 4 map corners, 3 free each).
	# Mutation: draw slot 0 from the unfiltered base, or start the attempt counter at 1 (.retry.1) -> red.
	var pool: Array = []
	var pc: Dictionary = cfg["placement"]
	for c in range(int(fx["w"])):
		for r in range(int(fx["h"])):
			var cell := _sit(c, r)
			var ok: bool = _cheb(cell, fx["entry"]) >= int(pc["min_from_entry"]) \
					and StageHazardPlacement._open_ok([Vector2i(c, r)], [], fx["walkable"], pc)
			for s in fx["sits"]:
				if _cheb(cell, s) < _min_sit(pc, want_type):
					ok = false
			if ok:
				pool.append(cell)
	var idx: int = CampaignSeed.get_rng_from(realm_seed, "stage.%d.explore.hazard.0.pick" % stage).randi_range(0, pool.size() - 1)
	var want_cell: Dictionary = pool[idx]
	if int((got[0] as Dictionary)["col"]) != int(want_cell["col"]) or int((got[0] as Dictionary)["row"]) != int(want_cell["row"]):
		m.append("hazard 0 is at %s, the .pick stream gives %s" % [str(got[0]), str(want_cell)])
	# Level mode, cut_chance 0. On the open map the depth from entry (0,20) is max(col, |row - 20|); the deepest is 39.
	# Bands: near d <= 12 (13/39 = 0.3333 is not below 0.333), mid 13..26 (26/39 = 0.6667 < 0.667), deep 27..39. All
	# three hold pool cells. Seed: band from `.0.band.0`, then `.0.pick` over the pool cells of that band. Patch size from
	# `.0.patch` (count 15+, so no cap). Every hazard of patch 0 has the `.0.type` type; the next patch reads `.<size>.type`.
	# Mutation: draw the seed from the whole pool, key the band stream by attempt 1, or read `.type` per slot -> red.
	var lcfg: Dictionary = cfg.duplicate(true)
	lcfg["placement"]["cut_chance"] = 0.0
	var lv: Array = _place(fx, lcfg, realm_seed, stage, "courage", "level")
	var band := _hand_draw(pc["depth_band_weights"], "stage.%d.explore.hazard.0.band.0" % stage, realm_seed)
	var in_band := func(c: Dictionary) -> bool:
		var d: int = maxi(int(c["col"]), absi(int(c["row"]) - 20))
		return ("near" if d <= 12 else ("mid" if d <= 26 else "deep")) == band
	var sub: Array = pool.filter(in_band)
	var want_seed: Dictionary = sub[CampaignSeed.get_rng_from(realm_seed, "stage.%d.explore.hazard.0.pick" % stage).randi_range(0, sub.size() - 1)]
	if lv.is_empty() or str(lv[0]["id"]) != "haz.0" or int(lv[0]["col"]) != int(want_seed["col"]) or int(lv[0]["row"]) != int(want_seed["row"]):
		m.append("level hazard 0 is %s, the band and pick streams give %s (band %s)" % [str(lv[0] if not lv.is_empty() else {}), str(want_seed), band])
	var size := int(_hand_draw(pc["patch_size_weights"], "stage.%d.explore.hazard.0.patch" % stage, realm_seed))
	var next_type := _hand_draw(cfg["type_weights_by_virtue"]["courage"], "stage.%d.explore.hazard.%d.type" % [stage, size], realm_seed)
	for h in lv:
		var id := int(str(h["id"]).trim_prefix("haz."))
		if id < size and str(h["type"]) != want_type:
			m.append("level %s is in patch 0 (size %d) but has type %s, not %s" % [h["id"], size, h["type"], want_type])
		if id == size and str(h["type"]) != next_type:
			m.append("level %s starts patch 1 but has type %s, the .%d.type stream gives %s" % [h["id"], h["type"], size, next_type])
	return _result(m)


static func _t_order_independent() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	var rev: Dictionary = {}
	var keys: Array = (fx["walkable"] as Dictionary).keys()
	keys.reverse()
	for k in keys:
		rev[k] = true
	var fx2: Dictionary = fx.duplicate()
	fx2["walkable"] = rev
	for mode in ["random", "level"]:
		if str(_place(fx, cfg, 31337, 0, "courage", mode)) != str(_place(fx2, cfg, 31337, 0, "courage", mode)):
			m.append("%s mode: the result depends on walkable insertion order" % mode)
	return _result(m)


# ---- counts and types ----------------------------------------------------------------------------------------

## The ten starter virtues and their approved ranges (Jeff, 2026-12-07; decisions D-64). Written out here on purpose:
## a config edit must not move the expected values with it.
const _VIRTUE_RANGES: Dictionary = {
	"courage": [5, 7], "leadership": [5, 6], "truth": [4, 6], "forgiveness": [4, 5], "compassion": [4, 5],
	"generosity": [3, 5], "acceptance": [3, 4], "empathy": [3, 4], "humility": [2, 4], "wisdom": [2, 3],
}
const _PROLOGUE_RANGE: Array = [1, 2]


## Each virtue and the prologue draw inside their own range, and over many seeds touch both ends of it.
## The open fixture has 1600 host cells: a virtue count is 3n (see _t_streams_named); the prologue does not scale.
static func _t_count_by_virtue() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	var seeds: Array = []
	for i in range(1, 41):
		seeds.append(i * 97)
	var cases: Dictionary = _VIRTUE_RANGES.duplicate()
	cases["<prologue>"] = _PROLOGUE_RANGE
	for key in cases:
		var lo: int = int(cases[key][0])
		var hi: int = int(cases[key][1])
		var is_prologue: bool = key == "<prologue>"
		var cfg_range: Dictionary = StageHazardPlacement.count_range(cfg, "" if is_prologue else str(key), is_prologue)
		if int(cfg_range.get("min", -1)) != lo or int(cfg_range.get("max", -1)) != hi:
			m.append("%s: config range %s, approved %d..%d" % [str(key), str(cfg_range), lo, hi])
		var seen_lo := 99
		var seen_hi := 0
		for s in seeds:
			var n: int = _place(fx, cfg, s, 0, "" if is_prologue else str(key), "random", {}, 0, is_prologue).size()
			seen_lo = mini(seen_lo, n)
			seen_hi = maxi(seen_hi, n)
		var scale: int = 1 if is_prologue else 3
		if seen_lo != lo * scale or seen_hi != hi * scale:
			m.append("%s: counts %d..%d over %d seeds, expected %d..%d" % [str(key), seen_lo, seen_hi, seeds.size(), lo * scale, hi * scale])
	return _result(m)


## The bonus is floor(completed / every), added after the draw: the draw is the same for every completed count.
static func _t_count_realm_bonus() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	var every: int = int(cfg["counts"]["realm_bonus_every"])
	if every != 2:
		m.append("realm_bonus_every is %d, approved 2" % every)
	for s in _SEEDS:
		for stage in [0, 3]:
			var base: int = _place(fx, cfg, s, stage, "courage", "random", {}, 0).size()
			for completed in [1, 2, 3, 4, 5, 8]:
				var n: int = _place(fx, cfg, s, stage, "courage", "random", {}, completed).size()
				if n != base + completed / 2:
					m.append("seed %d stage %d completed %d: %d hazards, expected %d" % [s, stage, completed, n, base + completed / 2])
	var pro_base: int = _place(fx, cfg, 5, 0, "courage", "random", {}, 0, true).size()
	if pro_base < 1 or pro_base > 2:
		m.append("prologue with virtue courage gave %d hazards, range is 1..2" % pro_base)
	return _result(m)


## The bonus is added to the prologue draw too: completed 4 gives the draw + 2.
static func _t_bonus_prologue() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	for s in _SEEDS:
		var base: int = _place(fx, cfg, s, 0, "", "random", {}, 0, true).size()
		var n: int = _place(fx, cfg, s, 0, "", "random", {}, 4, true).size()
		if n != base + 2:
			m.append("seed %d: prologue with completed 4 gave %d, expected %d" % [s, n, base + 2])
	return _result(m)


## The prologue range wins by realm, not by virtue: the same virtue string gives a different range.
## RealmGenerator.generate picks it from realm_cfg["id"]: realm.prologue with virtue "" places 1..2 hazards per stage,
## another realm id with virtue "" places none and reports. (The test run prints push_error lines: expected.)
static func _t_generate_prologue_range() -> Dictionary:
	var m: Array = []
	var env := _load()
	var stages_checked := 0
	for s in _OSEEDS:
		var pro_cfg: Dictionary = (env["realms"] as Dictionary).duplicate(true)
		(pro_cfg["realm.prologue"] as Dictionary)["virtue"] = ""
		var pro_env: Dictionary = env.duplicate()
		pro_env["realms"] = pro_cfg
		for st in _gen(pro_env, "realm.prologue", s, true):
			var n: int = ((st as Dictionary)["explore_map"]["hidden_hazards"] as Array).size()
			stages_checked += 1
			if n < 1 or n > 2:
				m.append("seed %d: prologue stage with virtue '' placed %d hazards, range is 1..2" % [s, n])
		var other_cfg: Dictionary = (env["realms"] as Dictionary).duplicate(true)
		(other_cfg["realm.01"] as Dictionary)["virtue"] = ""
		var other_env: Dictionary = env.duplicate()
		other_env["realms"] = other_cfg
		for st in _gen(other_env, "realm.01", s, true):
			var n2: int = ((st as Dictionary)["explore_map"]["hidden_hazards"] as Array).size()
			if n2 != 0:
				m.append("seed %d: realm.01 with virtue '' placed %d hazards, expected none" % [s, n2])
	if stages_checked == 0:
		m.append("nothing checked")
	return _result(m)


static func _done(status: String = "completed", is_completed: bool = true) -> Dictionary:
	return { "status": status, "is_completed": is_completed }


## RealmService._count_completed_realms skips the excluded id, containers (no status), realm.prologue and realms
## that are not completed. It counts the rest.
static func _t_completed_count_rules() -> Dictionary:
	var m: Array = []
	var realms: Dictionary = {
		"realm.01": _done(), "realm.02": _done(), "realm.03": _done("active", false),
		"realm.prologue": _done(), "prologue.first": { "is_completed": true },
	}
	var got: int = RealmService._count_completed_realms(realms)
	if got != 2:
		m.append("no exclusion: counted %d, expected 2 (realm.01 and realm.02)" % got)
	got = RealmService._count_completed_realms(realms, "realm.01")
	if got != 1:
		m.append("exclude realm.01: counted %d, expected 1" % got)
	got = RealmService._count_completed_realms({ "realm.prologue": _done() })
	if got != 0:
		m.append("the prologue counted: %d, expected 0" % got)
	got = RealmService._count_completed_realms({ "prologue.first": { "is_completed": true } })
	if got != 0:
		m.append("a container without status counted: %d, expected 0" % got)
	got = RealmService._count_completed_realms({ "realm.03": _done("active", false) })
	if got != 0:
		m.append("an uncompleted realm counted: %d, expected 0" % got)
	return _result(m)


static func _ctx(root_seed: int, realms: Dictionary) -> FlowContext:
	var cs := ConfigService.new()
	var ctx := FlowContext.new()
	if cs.load_balance() and cs.load_realms():
		ctx.config_service = cs
	ctx.campaign_seed = CampaignSeed.new(root_seed)
	ctx.save_data = { "realms": realms.duplicate(true) }
	var logger := StructuredLogger.new()
	logger.set_level("warn")
	ctx.logger = logger
	return ctx


static func _hazard_lists(model: Dictionary) -> Array:
	var out: Array = []
	for st in model.get("stages", []):
		out.append(((st as Dictionary)["explore_map"] as Dictionary)["hidden_hazards"])
	return out


static func _hazard_total(lists: Array) -> int:
	var n := 0
	for l in lists:
		n += (l as Array).size()
	return n


## get_or_create passes the completed count to the generator: four other completed realms add hazards at the same seed.
static func _t_get_or_create_count() -> Dictionary:
	var m: Array = []
	var others: Dictionary = { "realm.02": _done(), "realm.03": _done(), "realm.04": _done(), "realm.05": _done() }
	var grew := false
	for s in _OSEEDS:
		var ctx_a := _ctx(s, {})
		var ctx_b := _ctx(s, others)
		if ctx_a.config_service == null:
			return _result(["config did not load"])
		var base: Array = _hazard_lists(RealmService.get_or_create("realm.01", ctx_a, 1))
		var more: Array = _hazard_lists(RealmService.get_or_create("realm.01", ctx_b, 1))
		# Spacing or the open-ground rule can already bind on a seed, so equal is allowed. Fewer is never allowed (bonus only appends).
		if base.is_empty() or _hazard_total(more) < _hazard_total(base):
			m.append("seed %d: hazards with 4 completed realms %d, with none %d" % [s, _hazard_total(more), _hazard_total(base)])
			continue
		if _hazard_total(more) > _hazard_total(base):
			grew = true
		if more.size() != base.size():
			m.append("seed %d: stage count differs (%d vs %d)" % [s, more.size(), base.size()])
			continue
		for i in base.size():
			if not _is_prefix(base[i], more[i]):
				m.append("seed %d stage %d: the base hazards are not a prefix of the bonus hazards" % [s, i])
	if not grew:
		m.append("no seed gained a hazard with 4 completed realms: the count never reached the generator")
	return _result(m)


## Hazards are identified by id, type, col and row.
static func _hkey(h: Dictionary) -> String:
	return "%s:%s@%d,%d" % [str(h.get("id", "")), str(h.get("type", "")), int(h.get("col", -1)), int(h.get("row", -1))]


static func _is_prefix(head: Array, full: Array) -> bool:
	if head.size() > full.size():
		return false
	for i in head.size():
		if _hkey(head[i] as Dictionary) != _hkey(full[i] as Dictionary):
			return false
	return true


## The bonus only appends: in level mode the hazards of completed 0 are a prefix of those of completed 4. Base patch
## sizes are capped at base_count and bonus slots form their own patches, so no base patch moves.
## Mutation: place the bonus patches before the base patches -> not a prefix -> red. (Capping a patch by `count`
## instead of base_count stays green here: the extra cells land after the prefix.)
static func _t_bonus_append_only_level() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	var grew := 0
	for s in _SEEDS:
		for stage in [0, 1, 2, 3]:
			var base: Array = _place(fx, cfg, s, stage, "courage", "level", {}, 0)
			var more: Array = _place(fx, cfg, s, stage, "courage", "level", {}, 4)
			if not _is_prefix(base, more):
				m.append("seed %d stage %d: level hazards with 0 completed are not a prefix of those with 4" % [s, stage])
			if more.size() > base.size():
				grew += 1
	if grew == 0:
		m.append("no case gained hazards with 4 completed realms; the check proves nothing")
	return _result(m)


## A re-run realm does not count itself. realm.01 completed plus one other completed counts 1, so the bonus is 0 and
## the hazards equal those of realm.01 completed alone. If realm.01 counted itself the bonus would be 1.
static func _t_get_or_create_rerun() -> Dictionary:
	var m: Array = []
	var alone: Dictionary = { "realm.01": { "status": "completed", "is_completed": true, "run_count": 0 } }
	var with_other: Dictionary = alone.duplicate(true)
	with_other["realm.02"] = _done()
	for s in _OSEEDS:
		var ctx_a := _ctx(s, alone)
		var ctx_b := _ctx(s, with_other)
		if ctx_a.config_service == null:
			return _result(["config did not load"])
		var a: Array = _hazard_lists(RealmService.get_or_create("realm.01", ctx_a, 1))
		var b: Array = _hazard_lists(RealmService.get_or_create("realm.01", ctx_b, 1))
		if a.is_empty() or a != b:
			m.append("seed %d: re-run hazards changed when one other realm was completed (bonus should still be 0)" % s)
	return _result(m)


## No default range: an unknown virtue, and a missing prologue entry all place nothing and
## report, instead of using a middle value. (The test run prints one push_error line per case: expected.)
static func _t_count_missing() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	if not StageHazardPlacement.count_range(cfg, "unlisted_virtue", false).is_empty():
		m.append("an unlisted virtue got a range")
	if not StageHazardPlacement.count_range(cfg, "", false).is_empty():
		m.append("an empty virtue got a range")
	if not _place(fx, cfg, 7, 0, "unlisted_virtue").is_empty():
		m.append("an unlisted virtue placed hazards")
	var no_prologue: Dictionary = cfg.duplicate(true)
	(no_prologue["counts"] as Dictionary).erase("prologue")
	if not StageHazardPlacement.count_range(no_prologue, "courage", true).is_empty():
		m.append("the prologue fell back to a virtue range")
	if not _place(fx, no_prologue, 7, 0, "courage", "level", {}, 0, true).is_empty():
		m.append("a missing prologue entry placed hazards")
	var no_courage: Dictionary = cfg.duplicate(true)
	((no_courage["counts"] as Dictionary)["by_virtue"] as Dictionary).erase("courage")
	if not _place(fx, no_courage, 7, 0, "courage").is_empty():
		m.append("a missing courage entry placed hazards")
	return _result(m)


## Every starter virtue has its own entry in the shipped config, and so does the prologue. No other key is read.
static func _t_config_complete() -> Dictionary:
	var m: Array = []
	var counts: Dictionary = _hazard_cfg().get("counts", {})
	var by_virtue: Dictionary = counts.get("by_virtue", {})
	for v in _VIRTUE_RANGES:
		if not by_virtue.has(v):
			m.append("counts.by_virtue has no %s" % v)
	if by_virtue.size() != _VIRTUE_RANGES.size():
		m.append("counts.by_virtue has %d entries, expected %d" % [by_virtue.size(), _VIRTUE_RANGES.size()])
	if not counts.has("prologue"):
		m.append("counts has no prologue entry")
	if counts.has("default"):
		m.append("counts.default must not exist: it hides a missing virtue")
	return _result(m)


static func _t_type_weights() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _small_fixture()
	var tally: Dictionary = {}
	var total := 0
	for s in range(120):
		for h in _place(fx, cfg, s, 0, "courage", "random"):
			tally[h["type"]] = int(tally.get(h["type"], 0)) + 1
			total += 1
	var weights: Dictionary = cfg["type_weights_by_virtue"]["courage"]
	var wsum := 0
	for k in weights:
		wsum += int(weights[k])
	for k in weights:
		var want: float = float(weights[k]) / wsum
		var got: float = float(tally.get(k, 0)) / maxf(total, 1)
		if absf(got - want) > 0.06:
			m.append("%s share %.3f, weight share %.3f" % [str(k), got, want])
	var only_burning: Dictionary = cfg.duplicate(true)
	only_burning["type_weights_by_virtue"]["courage"] = { "unstable": 0, "binding": 0, "burning": 1 }
	for h in _place(fx, only_burning, 5, 0, "courage", "random"):
		if str(h["type"]) != "burning":
			m.append("weights {burning: 1} gave %s" % str(h["type"]))
	return _result(m)


## Shares of each type over many seeds on the small open map, random mode (no patches, one draw per slot).
static func _type_shares(cfg: Dictionary, virtue: String, seeds: int, prologue: bool = false) -> Dictionary:
	var fx := _small_fixture()
	var tally: Dictionary = {}
	var total := 0
	for s in range(seeds):
		for h in _place(fx, cfg, s, 0, virtue, "random", {}, 0, prologue):
			tally[h["type"]] = int(tally.get(h["type"], 0)) + 1
			total += 1
	for k in tally:
		tally[k] = float(tally[k]) / maxf(total, 1)
	return tally


## Hand arithmetic: courage 30/15/55, wisdom 20/60/20, empathy 40/50/10 (sum 100, so share = weight / 100).
## Mutation: read the global `type_weights` (40/35/25) for every virtue -> courage burning 0.25 vs 0.55 -> red.
static func _t_tw_follow() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	for v in ["courage", "wisdom", "empathy"]:
		var row: Dictionary = cfg["type_weights_by_virtue"][v]
		var got := _type_shares(cfg, v, 120)
		for k in row:
			if absf(float(got.get(k, 0.0)) - float(row[k]) / 100.0) > 0.06:
				m.append("%s %s share %.3f, row %d%%" % [v, k, float(got.get(k, 0.0)), int(row[k])])
	return _result(m)


## Reads the real balance.json. Mutation: delete one virtue row, or make a row sum 99, or set a weight to 9 -> red.
static func _t_tw_every_virtue() -> Dictionary:
	var m: Array = []
	var by_v: Dictionary = _hazard_cfg().get("type_weights_by_virtue", {})
	for v in _VIRTUE_RANGES:
		if not by_v.has(v) or not by_v[v] is Dictionary:
			m.append("no row for %s" % v)
			continue
		var row: Dictionary = by_v[v]
		var keys: Array = row.keys()
		keys.sort()
		if keys != ["binding", "burning", "unstable"]:
			m.append("%s keys are %s" % [v, str(keys)])
			continue
		var sum := 0
		for k in keys:
			if not row[k] is float or float(row[k]) != floorf(float(row[k])) or int(row[k]) < 10:
				m.append("%s %s is %s, needs a whole number of 10 or more" % [v, k, str(row[k])])
			sum += int(row[k])
		if sum != 100:
			m.append("%s sums to %d" % [v, sum])
	return _result(m)


## A virtue with no row, and a malformed row, draw exactly as the global weights do.
## Mutation: return {} or the courage row when the row is missing -> positions or types differ -> red.
static func _t_tw_missing() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var glob: Dictionary = cfg["type_weights"]
	for v in ["nonesuch", "courage"]:
		var c: Dictionary = cfg.duplicate(true)
		if v == "courage":
			c["type_weights_by_virtue"]["courage"] = { "unstable": "x", "binding": 1, "burning": 1 }
		if StageHazardPlacement.type_weights(c, v, false) != glob:
			m.append("%s did not fall back to type_weights" % v)
	var c2: Dictionary = cfg.duplicate(true)
	c2["type_weights_by_virtue"]["courage"] = { "unstable": 0, "binding": 0, "burning": 0 }
	if StageHazardPlacement.type_weights(c2, "courage", false) != glob:
		m.append("a zero-sum row did not fall back")
	# Virtue "x" has a count but no weight row.
	var fixed := _fixed_count_cfg(3)
	var bare: Dictionary = fixed.duplicate(true)
	bare.erase("type_weights_by_virtue")
	var fx := _open_fixture()
	var got: Array = _place(fx, fixed, 4242, 1, "x", "random")
	if got.is_empty() or got != _place(fx, bare, 4242, 1, "x", "random"):
		m.append("a virtue with no row places differently from a config with no rows")
	elif str(got[0]["type"]) != _hand_draw(glob, "stage.1.explore.hazard.0.type", 4242):
		m.append("hazard 0 type is not the global .type draw")
	return _result(m)


## Mutation: ignore `is_prologue` in the helper -> the prologue (virtue truth, row 55/15/30) draws from the row -> red.
static func _t_tw_prologue() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	if StageHazardPlacement.type_weights(cfg, "truth", true) != cfg["type_weights"]:
		m.append("prologue with virtue truth did not return type_weights")
	if StageHazardPlacement.type_weights(cfg, "truth", false) == cfg["type_weights"]:
		m.append("truth outside the prologue returned type_weights")
	var got := _type_shares(cfg, "truth", 120, true)
	for k in cfg["type_weights"]:
		if absf(float(got.get(k, 0.0)) - float(cfg["type_weights"][k]) / 100.0) > 0.06:
			m.append("prologue %s share %.3f, global %d%%" % [k, float(got.get(k, 0.0)), int(cfg["type_weights"][k])])
	return _result(m)


## When every row equals the global row, the result equals the result with no rows at all (same positions: no non-type
## stream moved). The type of hazard 0 matches a hand draw from the `.type` stream. Mutation: add a draw (a second
## `.type` read or a new stream) in the helper path -> positions differ -> red.
static func _t_tw_draw_count() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var same: Dictionary = cfg.duplicate(true)
	for v in same["type_weights_by_virtue"]:
		if same["type_weights_by_virtue"][v] is Dictionary:
			same["type_weights_by_virtue"][v] = (cfg["type_weights"] as Dictionary).duplicate()
	var none: Dictionary = cfg.duplicate(true)
	none.erase("type_weights_by_virtue")
	var fx := _open_fixture()
	for s in [11, 4242, 777]:
		var a: Array = _place(fx, same, s, 1, "courage")
		var b: Array = _place(fx, none, s, 1, "courage")
		if a != b or a.is_empty():
			m.append("seed %d: equal rows differ from no rows" % s)
		elif str(a[0]["type"]) != _hand_draw(cfg["type_weights"], "stage.1.explore.hazard.0.type", s):
			m.append("seed %d: hazard 0 type is not the hand draw" % s)
	return _result(m)


## Floor 10 keeps every type reachable. Mutation: a row with a 0 weight (empathy burning 0) -> that type never shows -> red.
static func _t_tw_reachable() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	for v in cfg["type_weights_by_virtue"]:
		if not cfg["type_weights_by_virtue"][v] is Dictionary:
			continue
		var got := _type_shares(cfg, v, 40)
		for k in ["unstable", "binding", "burning"]:
			if float(got.get(k, 0.0)) <= 0.0:
				m.append("%s never gave %s" % [v, k])
	return _result(m)


# ---- rules ---------------------------------------------------------------------------------------------------

static func _t_walkable_host() -> Dictionary:
	var m: Array = []
	var env := _load()
	var seen := 0
	for realm_id in ["realm.01", "realm.prologue"]:
		for s in _OSEEDS:
			for v in _stage_views(_gen(env, realm_id, s, true, "truth" if realm_id == "realm.prologue" else "")):
				for h in v["emap"]["hidden_hazards"]:
					seen += 1
					var key := "%d,%d" % [int(h["col"]), int(h["row"])]
					if not (v["walkable"] as Dictionary).has(key) or not (v["region"] as Dictionary).has(key):
						m.append("%s seed %d: hazard %s is off the walkable host region" % [realm_id, s, key])
	if seen == 0:
		m.append("no hazards seen")
	return _result(m)


static func _t_never_on_bridge() -> Dictionary:
	var m: Array = []
	var env := _load()
	var bridge_cells := 0
	var seen := 0
	for s in _OSEEDS:
		for v in _stage_views(_gen(env, "realm.01", s, true)):
			bridge_cells += (v["bridges"] as Dictionary).size()
			for h in v["emap"]["hidden_hazards"]:
				seen += 1
				if (v["bridges"] as Dictionary).has("%d,%d" % [int(h["col"]), int(h["row"])]):
					m.append("seed %d: hazard on a bridge tile" % s)
	if bridge_cells == 0 or seen == 0:
		m.append("generated maps had %d bridge tiles and %d hazards: the check is vacuous" % [bridge_cells, seen])
	# Fixture: columns 8..30 are bridge. Hazards must sit outside them.
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	var bridges: Dictionary = {}
	for c in range(8, 31):
		for r in range(40):
			bridges["%d,%d" % [c, r]] = true
	var got: Array = []
	for s in _SEEDS:
		got.append_array(_place(fx, cfg, s, 0, "courage", "random", bridges))
	if got.is_empty():
		m.append("bridge fixture placed no hazards")
	for h in got:
		if bridges.has("%d,%d" % [int(h["col"]), int(h["row"])]):
			m.append("fixture hazard on bridge cell %s" % str(h))
			break
	return _result(m)


static func _t_min_distances() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var pc: Dictionary = cfg["placement"]
	var env := _load()
	var sets: Array = []  # [{hazards, entry, sits}]
	var fx := _open_fixture()
	for s in _OSEEDS:
		sets.append({ "h": _place(fx, cfg, s, 0, "courage"), "entry": fx["entry"], "sits": fx["sits"] })
		for v in _stage_views(_gen(env, "realm.01", s, true)):
			sets.append({ "h": v["emap"]["hidden_hazards"], "entry": v["emap"]["party_pos"], "sits": v["emap"]["situations"] })
	var checked := 0
	for st in sets:
		var hs: Array = st["h"]
		for i in hs.size():
			checked += 1
			if _cheb(hs[i], st["entry"]) < int(pc["min_from_entry"]):
				m.append("hazard %s is too close to the entry" % str(hs[i]))
			for sit in st["sits"]:
				if _cheb(hs[i], sit) < _min_sit(pc, str(hs[i]["type"])):
					m.append("hazard %s is too close to a situation" % str(hs[i]))
			for j in range(i + 1, hs.size()):
				var dist := _cheb(hs[i], hs[j])
				var min_ij: int = int(pc["min_between_same"]) if str(hs[i]["type"]) == str(hs[j]["type"]) else int(pc["min_between_other"])
				if dist < min_ij:
					m.append("hazards %s and %s are %d apart" % [hs[i]["id"], hs[j]["id"], dist])
	if checked == 0:
		m.append("no hazards checked")
	return _result(m)


## G1 (D-73) on realm.01, checked by MovementPathService (see _g1_route_ok).
## Mutation: drop `_g1_ok` from the seed or the growth pick -> a route closes on some seed (likely, not proven by hand).
static func _t_safe_route() -> Dictionary:
	var m: Array = []
	var env := _load()
	var checked := 0
	for s in _OSEEDS:
		for v in _stage_views(_gen(env, "realm.01", s, true)):
			var emap: Dictionary = v["emap"]
			var cut_id := _cut_id(_view_fx(v), emap["hidden_hazards"])
			for sit in emap["situations"]:
				if not bool(_path(emap["party_pos"], _pos(sit), v["walkable"], v["bounds"])["reachable"]):
					continue
				checked += 1
				if not _g1_route_ok(_view_fx(v), emap["hidden_hazards"], sit, cut_id):
					m.append("seed %d: no hazard-free route to %s" % [s, str(sit["id"])])
	if checked == 0:
		m.append("no routes checked")
	return _result(m)


# ---- fixture helpers -----------------------------------------------------------------------------------------

static func _graph_of(fx: Dictionary) -> Dictionary:
	var bounds := { "w": int(fx["w"]), "h": int(fx["h"]) }
	var region: Dictionary = GridService.largest_walkable_region(fx["walkable"], bounds)
	var g: Dictionary = StageHazardPlacement._graph(region, fx["walkable"], bounds)
	g["region"] = region
	return g


## Marks cols c0..c1 x rows r0..r1 (inclusive) walkable.
static func _rect(walkable: Dictionary, c0: int, r0: int, c1: int, r1: int) -> void:
	for c in range(c0, c1 + 1):
		for r in range(r0, r1 + 1):
			walkable["%d,%d" % [c, r]] = true


## Fixed count `n` with no area scaling (no area_reference_cells), so a fixture places exactly n slots.
## The situation distance of one hazard type: its min_from_situation_by_type entry, else min_from_situation (D-88).
static func _min_sit(pc: Dictionary, h_type: String) -> int:
	return int((pc.get("min_from_situation_by_type", {}) as Dictionary).get(h_type, pc["min_from_situation"]))


static func _fixed_count_cfg(n: int) -> Dictionary:
	var cfg := _hazard_cfg().duplicate(true)
	cfg["counts"]["by_virtue"] = { "x": { "min": n, "max": n } }
	cfg["counts"]["realm_bonus_every"] = 0
	(cfg["counts"] as Dictionary).erase("area_reference_cells")
	return cfg


## A generated stage view as a fixture dict for _graph_of and _g1_holds.
static func _view_fx(v: Dictionary) -> Dictionary:
	return { "w": int(v["bounds"]["w"]), "h": int(v["bounds"]["h"]), "walkable": v["walkable"],
		"entry": v["emap"]["party_pos"], "sits": v["emap"]["situations"] }


## Id of the cut hazard, or "". Only haz.0 can be one (the cut patch is always first), and only when its cell is a
## route cut cell from the entry to the situations (StageHazardGeometry.route_cut_cells; hazard_geom tests that
## helper). Door fixture: the door (9,4) is the only route cut cell, so haz.0 on the door is the cut hazard and haz.0
## in a room is not.
static func _cut_id(fx: Dictionary, hazards: Array) -> String:
	var g := _graph_of(fx)
	var node: Dictionary = g["node"]
	var ek := "%d,%d" % [int(_pos(fx["entry"])["col"]), int(_pos(fx["entry"])["row"])]
	if not node.has(ek):
		return ""
	var targets: Array = []
	for s in fx["sits"]:
		var sk := "%d,%d" % [int(_pos(s)["col"]), int(_pos(s)["row"])]
		if node.has(sk):
			targets.append(int(node[sk]))
	var cut: PackedByteArray = GeomScript.route_cut_cells(g["adj"], int(node[ek]), targets)
	for h in hazards:
		var k := "%d,%d" % [int(h["col"]), int(h["row"])]
		if str(h["id"]) == "haz.0" and node.has(k) and cut[int(node[k])] == 1:
			return "haz.0"
	return ""


## G1 oracle by MovementPathService (D-73). A situation reachable on the open map must stay reachable with every hazard
## cell blocked. One exception: when `cut_id` names the cut hazard and the situation is BEHIND it (unreachable with the
## cut hazard alone blocked), the situation may pass through it, with every other hazard cell blocked.
static func _g1_route_ok(fx: Dictionary, hazards: Array, sit: Dictionary, cut_id: String) -> bool:
	var bounds := { "w": int(fx["w"]), "h": int(fx["h"]) }
	if not bool(_path(fx["entry"], _pos(sit), fx["walkable"], bounds)["reachable"]):
		return true
	var all: Dictionary = {}
	var rest: Dictionary = {}
	var h0 := ""
	for h in hazards:
		var k := "%d,%d" % [int(h["col"]), int(h["row"])]
		all[k] = true
		if cut_id != "" and str(h["id"]) == cut_id:
			h0 = k
		else:
			rest[k] = true
	if bool(_path(fx["entry"], _pos(sit), fx["walkable"], bounds, all)["reachable"]):
		return true
	if h0 == "" or bool(_path(fx["entry"], _pos(sit), fx["walkable"], bounds, { h0: true })["reachable"]):
		return false
	return bool(_path(fx["entry"], _pos(sit), fx["walkable"], bounds, rest)["reachable"])


static func _g1_holds(fx: Dictionary, hazards: Array) -> bool:
	var cut_id := _cut_id(fx, hazards)
	for s in fx["sits"]:
		if not _g1_route_ok(fx, hazards, s, cut_id):
			return false
	return true


# ---- inputs, caps, size --------------------------------------------------------------------------------------

static func _t_walkable_unchanged() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open_fixture()
	var before: String = str(fx["walkable"])
	_place(fx, cfg, 9, 0, "courage")
	if str(fx["walkable"]) != before:
		m.append("place() changed the walkable set")
	var env := _load()
	for s in [12345, 777]:
		var a: Array = _stage_views(_gen(env, "realm.01", s, true))
		var b: Array = _stage_views(_gen(env, "realm.01", s, false))
		for i in a.size():
			if str(a[i]["walkable"]) != str(b[i]["walkable"]):
				m.append("seed %d stage %d: walkable differs with hazards on" % [s, i])
	return _result(m)


## Reports the time. It asserts no wall clock.
static func _t_max_map_runtime() -> Dictionary:
	var cfg := _hazard_cfg()
	var fx := { "w": 82, "h": 77, "walkable": _open(82, 77), "entry": _sit(0, 38),
		"sits": [_sit(70, 8), _sit(75, 25), _sit(60, 40), _sit(75, 55), _sit(70, 70), _sit(40, 20)] }
	var t0 := Time.get_ticks_msec()
	var hs: Array = _place(fx, cfg, 2024, 6, "wisdom")
	var ms := Time.get_ticks_msec() - t0
	print("[hazard_place] max_map_size_runtime 82x77: %d ms, %d hazards" % [ms, hs.size()])
	# Courage worst case, print only: n 5..7 scaled x3 (6314 cells > 750) plus bonus 4 (completed 8) = up to 25 slots.
	t0 = Time.get_ticks_msec()
	var worst: Array = _place(fx, cfg, 2024, 6, "courage", "level", {}, 8)
	print("[hazard_place] max_map_size_runtime 82x77 courage+8: %d ms, %d hazards" % [Time.get_ticks_msec() - t0, worst.size()])
	return _result([] if not hs.is_empty() else ["82x77 fixture placed no hazards"])


## (i) G1 (D-73) on three generated realms (see _g1_route_ok).
static func _t_reachability() -> Dictionary:
	var m: Array = []
	var env := _load()
	var routes := 0
	for realm_id in ["realm.prologue", "realm.01", "realm.02"]:
		var virtue := "forgiveness" if realm_id == "realm.prologue" else ""
		for s in ([11] if realm_id == "realm.02" else [11, 22]):
			for v in _stage_views(_gen(env, realm_id, s, true, virtue)):
				var emap: Dictionary = v["emap"]
				var cut_id := _cut_id(_view_fx(v), emap["hidden_hazards"])
				for sit in emap["situations"]:
					if not bool(_path(emap["party_pos"], _pos(sit), v["walkable"], v["bounds"])["reachable"]):
						continue
					routes += 1
					if not _g1_route_ok(_view_fx(v), emap["hidden_hazards"], sit, cut_id):
						m.append("%s seed %d: %s is cut off" % [realm_id, s, str(sit["id"])])
	if routes == 0:
		m.append("no routes checked")
	return _result(m)


static func _t_none_when_absent() -> Dictionary:
	var m: Array = []
	var env := _load()
	for st in _gen(env, "realm.01", 12345, false):
		var emap: Dictionary = (st as Dictionary)["explore_map"]
		if not (emap.get("hidden_hazards", null) is Array) or not (emap["hidden_hazards"] as Array).is_empty():
			m.append("no hazard cfg but hidden_hazards is %s" % str(emap.get("hidden_hazards")))
		if not (emap.get("known_hazards", null) is Array) or not (emap["known_hazards"] as Array).is_empty():
			m.append("known_hazards is not []")
		if not (emap.get("stop_events_seen", null) is Dictionary) or not (emap["stop_events_seen"] as Dictionary).is_empty():
			m.append("stop_events_seen is not {}")
	for st in RealmGenerator.generate(12345, 2, 1, 2):
		if not ((st as Dictionary)["explore_map"]["hidden_hazards"] as Array).is_empty():
			m.append("a direct generate() call with no stages_cfg placed hazards")
	var fx := _open_fixture()
	if not _place(fx, {}, 1, 0, "courage").is_empty():
		m.append("empty cfg placed hazards")
	if not _place(fx, _hazard_cfg(), 1, 0, "courage", "none").is_empty():
		m.append("mode none placed hazards")
	return _result(m)


static func _t_bridge_subset() -> Dictionary:
	var m: Array = []
	var env := _load()
	var plateau_maps := 0
	var bridge_cells := 0
	for realm_id in ["realm.01", "realm.02"]:
		for s in _OSEEDS:
			for v in _stage_views(_gen(env, realm_id, s, false)):
				var terrain: Dictionary = v["emap"]["terrain"]
				if not (terrain.get("plateaus", []) as Array).is_empty():
					plateau_maps += 1
				for k in v["bridges"]:
					bridge_cells += 1
					if not (v["walkable"] as Dictionary).has(k):
						m.append("%s seed %d: bridge tile %s is not walkable" % [realm_id, s, k])
	if plateau_maps == 0:
		m.append("no generated terrain had plateaus: the subset check is vacuous")
	if bridge_cells == 0:
		m.append("no bridge tiles generated")
	return _result(m)


# ---- runtime: lock and session reset -------------------------------------------------------------------------

static func _t_locked_after_entry() -> Dictionary:
	var env: Dictionary = VentureCharacterizationTests._setup_explore_env("hazard_place_locked")
	if not bool(env.get("ok", false)):
		return env
	var runtime: FlowRuntime = env["runtime"]
	var m: Array = []
	var before: String = str(RealmService.selected_stage(runtime.flow_ctx)["explore_map"].get("hidden_hazards", []))
	if before == "[]":
		m.append("the entered stage has no hidden hazards")
	for _i in 2:
		runtime.dispatch({ "type": "stage.advance_turn" })
	var after: String = str(RealmService.selected_stage(runtime.flow_ctx)["explore_map"].get("hidden_hazards", []))
	if after != before:
		m.append("hidden_hazards changed after two Advances")
	return _result(m)


static func _t_survive_reset() -> Dictionary:
	var env: Dictionary = VentureCharacterizationTests._setup_explore_env("hazard_place_reset")
	if not bool(env.get("ok", false)):
		return env
	var runtime: FlowRuntime = env["runtime"]
	var ctx: FlowContext = runtime.flow_ctx
	var m: Array = []
	var emap: Dictionary = RealmService.selected_stage(ctx)["explore_map"]
	var before: String = str(emap.get("hidden_hazards", []))
	if before == "[]":
		return { "ok": false, "error": "the entered stage has no hidden hazards, so survival proves nothing" }
	FlowStageExploreState._reset_session_state(ctx, 1)
	var after: Dictionary = RealmService.selected_stage(ctx)["explore_map"]
	if str(after.get("hidden_hazards", [])) != before:
		m.append("hidden_hazards changed by _reset_session_state")
	for key in ["known_hazards", "stop_events_seen"]:
		if not after.has(key):
			m.append("%s was dropped by _reset_session_state" % key)
	return _result(m)


static func _t_reset_lists_and_beats() -> Dictionary:
	var env: Dictionary = VentureCharacterizationTests._setup_explore_env("hazard_guard_reset")
	if not bool(env.get("ok", false)):
		return env
	var runtime: FlowRuntime = env["runtime"]
	var ctx: FlowContext = runtime.flow_ctx
	var m: Array = []
	var stage: Dictionary = RealmService.selected_stage(ctx)
	var emap: Dictionary = stage["explore_map"]
	emap["known_hazards"] = [{ "id": "haz.0", "type": "burning", "col": 5, "row": 6, "triggered": true }]
	emap["stop_events_seen"] = { "terrain:haz.0": true }
	emap["hazard_beats"] = [{ "col": 5, "row": 6, "type": "burning", "step_index": 1, "mode": "noticed", "echo_id": "e" }]
	RealmService.write_stage_back(ctx, stage)
	var hidden_before: String = str(emap.get("hidden_hazards", []))
	FlowStageExploreState._reset_session_state(ctx, 1)
	var after: Dictionary = RealmService.selected_stage(ctx)["explore_map"]
	if str(after.get("hidden_hazards", [])) != hidden_before:
		m.append("hidden_hazards lost")
	if str(after.get("known_hazards", [])) != str([{ "id": "haz.0", "type": "burning", "col": 5, "row": 6, "triggered": true }]):
		m.append("known_hazards lost or changed: %s" % str(after.get("known_hazards")))
	if str(after.get("stop_events_seen", {})) != str({ "terrain:haz.0": true }):
		m.append("stop_events_seen lost or changed")
	if after.has("hazard_beats"):
		m.append("hazard_beats survived the reset")
	return _result(m)


# ---- D-71: spacing by type, open ground, no cover cap ---------------------------------------------------------

const _OPEN_PC: Dictionary = { "open_min_free": 4, "open_min_sides": 3 }


static func _open_alone(region: Dictionary, c: int, r: int, placed: Array = [], pc: Dictionary = _OPEN_PC) -> bool:
	return StageHazardPlacement._open_ok([Vector2i(c, r)], placed, region, pc)


## Open 18x18, entry (0,9), situations (17,3) and (17,15). 324 host cells.
static func _open18() -> Dictionary:
	return { "w": 18, "h": 18, "walkable": _open(18, 18), "entry": _sit(0, 9), "sits": [_sit(17, 3), _sit(17, 15)] }


## Shipped keys (D-71): the old keys are gone, spacing 1/2 is Jeff's, open 4/3 is PROPOSED. Fixtures use rule 4/3:
## - 9x9 room, (4,4): 8 free on 4 sides -> pass. Edge (4,0): (3,0) (5,0) (3,1) (4,1) (5,1) = 5 free, sides E S W -> pass.
## - 9x9 corner (0,0): (1,0) (0,1) (1,1) = 3 free -> fail.
## - 1-wide corridor 21x1, (10,0): (9,0) (11,0) = 2 free -> fail.
## - 2-wide passage 21x2, edge cell (10,0): (9,0) (11,0) (9,1) (10,1) (11,1) = 5 free, sides E S W -> pass.
##   Its end cell (0,0): (1,0) (0,1) (1,1) = 3 free -> fail.
## - Tight cluster in the 9x9 room: placed (3,3) (4,3) (5,3) (3,4) (5,4), new (4,4): free (3,5) (4,5) (5,5) = 3 -> fail.
##   Hazards count as non-free for each other, so a tight cluster fails. That is intended (D-71).
## Mutation: count a hazard or an off-region cell as free -> corridor or cluster passes -> red.
static func _t_open_ground() -> Dictionary:
	var m: Array = []
	var pc: Dictionary = _hazard_cfg()["placement"]
	for gone in ["min_between", "cover_max_share"]:
		if pc.has(gone):
			m.append("placement still has %s" % gone)
	if int(pc.get("min_between_same", -1)) != 1 or int(pc.get("min_between_other", -1)) != 2:
		m.append("spacing must ship 1 (same) and 2 (other), got %s" % [pc])
	if int(pc.get("open_min_free", -1)) != 4 or int(pc.get("open_min_sides", -1)) != 3:
		m.append("open ground must ship 4 and 3 (PROPOSED)")
	var room := _open(9, 9)
	var cases: Array = [
		["room centre", room, 4, 4, [], true], ["room edge", room, 4, 0, [], true], ["room corner", room, 0, 0, [], false],
		["1-wide corridor", _open(21, 1), 10, 0, [], false],
		["2-wide edge cell", _open(21, 2), 10, 0, [], true], ["2-wide end cell", _open(21, 2), 0, 0, [], false],
		["tight cluster", room, 4, 4, [Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(3, 4), Vector2i(5, 4)], false],
	]
	for c in cases:
		if _open_alone(c[1], c[2], c[3], c[4]) != bool(c[5]):
			m.append("%s (%d,%d): expected %s" % [c[0], c[2], c[3], c[5]])
	return _result(m)


## Region (5,5) (5,4) (6,4) (6,5). Cell (5,5): free N (5,4), NE (6,4), E (6,5) = 3, sides N and E = 2.
## With free 3 / sides 3 it fails on sides alone; with sides 2 it passes. Second part: over all 256 neighbour sets,
## 4 or more free neighbours always lie on 3 or more sides (two sides hold at most 3 cells without a corner of a
## third side), so with the shipped 4/3 the sides part never decides on its own.
## Mutation: count sides from N, E, S, W cells only (no corners) -> the sweep finds 4 free on 2 sides -> red.
static func _t_open_sides() -> Dictionary:
	var m: Array = []
	var region := { "5,5": true, "5,4": true, "6,4": true, "6,5": true }
	if _open_alone(region, 5, 5, [], { "open_min_free": 3, "open_min_sides": 3 }):
		m.append("3 free on 2 sides passed with sides 3")
	if not _open_alone(region, 5, 5, [], { "open_min_free": 3, "open_min_sides": 2 }):
		m.append("3 free on 2 sides failed with sides 2")
	var ring: Array = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0)]
	for mask in 256:
		var reg := { "5,5": true }
		var n := 0
		for i in 8:
			if mask & (1 << i):
				var c: Vector2i = Vector2i(5, 5) + ring[i]
				reg["%d,%d" % [c.x, c.y]] = true
				n += 1
		if n >= 4 and not _open_alone(reg, 5, 5, [], { "open_min_free": 0, "open_min_sides": 3 }):
			m.append("mask %d: %d free on fewer than 3 sides" % [mask, n])
	return _result(m)


## 2-wide passage 21x2 without (9,1). Placed H (10,0): free (9,0) (11,0) (10,1) (11,1) = 4, sides E S W -> passes.
## New C (11,1): free (11,0) (12,0) (10,1) (12,1) = 4 ((10,0) is H, row 2 is off), sides N E W -> C itself passes.
## But H with C placed: (9,0) (11,0) (10,1) = 3 -> fails, so C is rejected. Far cell (15,1) does not touch H -> accepted.
## Mutation: check only the candidates, not their placed neighbours -> C accepted -> red.
static func _t_open_protects_placed() -> Dictionary:
	var m: Array = []
	var region := _open(21, 2)
	region.erase("9,1")
	var h := Vector2i(10, 0)
	if not _open_alone(region, 10, 0):
		m.append("H alone must pass")
	if not StageHazardPlacement._open_cell(Vector2i(11, 1), { h: true, Vector2i(11, 1): true }, region, _OPEN_PC):
		m.append("C itself must pass next to H")
	if _open_alone(region, 11, 1, [h]):
		m.append("C took the last needed free neighbour of H and was accepted")
	if not _open_alone(region, 15, 1, [h]):
		m.append("far cell (15,1) must be accepted")
	return _result(m)


## The final list of a generated realm keeps the rule: each hazard passes against all others (a later hazard
## re-checks every placed neighbour, so it can never break an earlier one). The cut hazard (haz.0 on a route cut cell)
## is exempt for its own cell only (D-73); its neighbours still pass with it counted as a hazard.
## Mutation: drop _open_ok from _filter -> some hazard fails on some seed (likely, not proven by hand).
static func _t_open_generated() -> Dictionary:
	var m: Array = []
	var pc: Dictionary = _hazard_cfg()["placement"]
	var env := _load()
	var checked := 0
	for realm_id in ["realm.01", "realm.02"]:
		for s in _OSEEDS:
			for v in _stage_views(_gen(env, realm_id, s, true)):
				var hz: Dictionary = {}
				var cut_cell := Vector2i(-1, -1)
				var cut_id := _cut_id(_view_fx(v), v["emap"]["hidden_hazards"])
				for h in v["emap"]["hidden_hazards"]:
					hz[Vector2i(int(h["col"]), int(h["row"]))] = true
					if cut_id != "" and str(h["id"]) == cut_id:
						cut_cell = Vector2i(int(h["col"]), int(h["row"]))
				for c in hz:
					if c == cut_cell:
						continue
					checked += 1
					if not StageHazardPlacement._open_cell(c, hz, v["region"], pc):
						m.append("%s seed %d: hazard %s fails the open-ground rule" % [realm_id, s, c])
	if checked == 0:
		m.append("no hazards checked")
	return _result(m)


## Placed burning at (10,10), shipped spacing same 1 / other 2:
## (10,10) burning 0 < 1 refused; (11,10) and (11,11) burning 1 >= 1 accepted; (11,10) unstable 1 < 2 refused;
## (12,10) unstable 2 accepted. _filter on base (9,9) (11,10) (12,10) (14,14) in an open 20x20: unstable keeps
## (12,10) (14,14); burning keeps all 4 ((9,9) has 7 free, and (10,10) keeps 7). Input order is kept.
## Mutation: use min_between_other for every pair -> burning loses (9,9) and (11,10) -> red.
static func _t_spacing_by_type() -> Dictionary:
	var m: Array = []
	var pc: Dictionary = _hazard_cfg()["placement"]
	var placed: Array = [Vector2i(10, 10)]
	var types: Array = ["burning"]
	for c in [[10, 10, "burning", false], [11, 10, "burning", true], [11, 11, "burning", true], [11, 10, "unstable", false], [12, 10, "unstable", true]]:
		if StageHazardPlacement._spaced(Vector2i(c[0], c[1]), c[2], placed, types, pc) != bool(c[3]):
			m.append("%s at (%d,%d): expected %s" % [c[2], c[0], c[1], c[3]])
	var base: Array = [Vector2i(9, 9), Vector2i(11, 10), Vector2i(12, 10), Vector2i(14, 14)]
	var region := _open(20, 20)
	var got_u: Array = StageHazardPlacement._filter(base, placed, types, "unstable", pc, region)
	var got_b: Array = StageHazardPlacement._filter(base, placed, types, "burning", pc, region)
	if got_u != [Vector2i(12, 10), Vector2i(14, 14)]:
		m.append("unstable filter gave %s" % [got_u])
	if got_b != base:
		m.append("burning filter gave %s" % [got_b])
	return _result(m)


## _open18 with a fixed count of 7, random mode. The old cap allowed floor(0.18 * 324) = 58 cells; footprints of 9
## cells never overlapped under the old spacing 4 (> 2 * radius), so at most 6 hazards fit. Now all 7 must place.
## Mutation: restore the cap -> 6 or fewer -> red. Not proven by hand: the safe route could still refuse a seed.
static func _t_cap_removed() -> Dictionary:
	var m: Array = []
	var cfg := _fixed_count_cfg(7)
	for s in _SEEDS:
		var hs: Array = _place(_open18(), cfg, s, 0, "x", "random")
		if hs.size() != 7:
			m.append("seed %d: %d hazards, expected 7" % [s, hs.size()])
	return _result(m)


## (h) Same seed twice gives the same list; a walkable set built in reverse order gives the same list (level mode).
## Mutation: iterate `hz` or `region` order into the result -> differs -> red.
static func _t_open_deterministic() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var fx := _open18()
	var rev: Dictionary = {}
	var keys: Array = (fx["walkable"] as Dictionary).keys()
	keys.reverse()
	for k in keys:
		rev[k] = true
	var fx2: Dictionary = fx.duplicate()
	fx2["walkable"] = rev
	var a: Array = _place(fx, cfg, 4242, 0, "courage")
	if a.is_empty():
		m.append("fixture placed no hazards")
	if str(a) != str(_place(fx, cfg, 4242, 0, "courage")):
		m.append("same seed gave two results")
	if str(a) != str(_place(fx2, cfg, 4242, 0, "courage")):
		m.append("result depends on walkable insertion order")
	return _result(m)


## min_from_situation ships 2 (Jeff, D-71): Chebyshev 2 leaves one free cell between a hazard and a situation.
## D-88 option A: unstable ships its own 1 (min_from_situation_by_type), so only binding and burning keep 2.
## Mutation: drop the near_sit filter -> a hazard next to a situation on some seed (likely, not proven by hand).
static func _t_min_from_situation() -> Dictionary:
	var m: Array = []
	var cfg := _fixed_count_cfg(7)
	if int(cfg["placement"]["min_from_situation"]) != 2 or _min_sit(cfg["placement"], "unstable") != 1:
		m.append("min_from_situation must ship 2, and 1 for unstable")
	for s in _SEEDS:
		for h in _place(_open18(), cfg, s, 0, "x", "random"):
			for sit in _open18()["sits"]:
				if _cheb(h, sit) < _min_sit(cfg["placement"], str(h["type"])):
					m.append("seed %d: %s is %d from %s" % [s, str(h), _cheb(h, sit), str(sit)])
	return _result(m)


# ---- D-72: Model A (level facts only) ------------------------------------------------------------------------

## Shipped D-72 keys. Area numbers 250 and 3.0 are Jeff's; band, patch and cut values are PROPOSED. The D-70 keys are gone.
## Mutation: leave `footprint_radius` or `crossing_min_share` in balance.json -> red.
static func _t_level_keys_config() -> Dictionary:
	var m: Array = []
	var cfg := _hazard_cfg()
	var pc: Dictionary = cfg["placement"]
	for gone in ["crossing_min_share", "fork_quota_share", "fork_quota_min", "pair_distance", "min_between_pair",
			"fork_slack_floor", "fork_slack_fraction", "band_share", "band_min", "band_max", "footprint_radius"]:
		if pc.has(gone):
			m.append("placement.%s must be removed (D-72)" % gone)
	var counts: Dictionary = cfg["counts"]
	if int(counts.get("area_reference_cells", -1)) != 250 or absf(float(counts.get("area_scale_max", -1.0)) - 3.0) > 1e-9:
		m.append("counts.area_reference_cells / area_scale_max must ship 250 / 3.0 (Jeff, D-72)")
	var split: Array = pc.get("depth_band_split", [])
	if split.size() != 2 or absf(float(split[0]) - 0.333) > 1e-9 or absf(float(split[1]) - 0.667) > 1e-9:
		m.append("depth_band_split must ship [0.333, 0.667] (PROPOSED)")
	var bw: Dictionary = pc.get("depth_band_weights", {})
	if int(bw.get("near", -1)) != 30 or int(bw.get("mid", -1)) != 40 or int(bw.get("deep", -1)) != 30:
		m.append("depth_band_weights must ship near 30, mid 40, deep 30 (D-127)")
	var sw: Dictionary = pc.get("patch_size_weights", {})
	if int(sw.get("1", -1)) != 85 or int(sw.get("2", -1)) != 10 or int(sw.get("3", -1)) != 4 or int(sw.get("4", -1)) != 1 or sw.size() != 4:
		m.append("patch_size_weights must ship 1: 85, 2: 10, 3: 4, 4: 1 (D-127)")
	if absf(float(pc.get("cut_chance", -1.0)) - 0.1) > 1e-9:
		m.append("cut_chance must ship 0.10 (PROPOSED)")
	if int(pc.get("final_scan_cap", -1)) != 400:
		m.append("final_scan_cap must ship 400 (PROPOSED, D-73)")
	return _result(m)


## (a) Formula A, reference 250, cap 3.0, by hand: count = max(n, floor(n x min(area / 250, 3.0) + 0.5)).
## n=5: 150 -> 0.6 x 5 + 0.5 = 3.5 -> 3, the floor keeps 5 | 250 -> 5.5 -> 5 | 380 -> 1.52 x 5 + 0.5 = 8.1 -> 8 |
##      500 -> 10.5 -> 10 | 1000 -> 4.0 capped to 3.0 -> 15.5 -> 15 | 1180 -> 4.72 capped -> 15.
## n=3: 150 -> 2.3 -> 2, keeps 3 | 250 -> 3 | 500 -> 6 | 1000 -> 9 | 1180 -> 9.   n=7, 400: 1.6 x 7 + 0.5 = 11.7 -> 11.
## Through _draw_count at area 1180: a courage base is 3 x the raw `.count` draw (5..7); the prologue base is the raw draw
## (1..2); completed 4 gives bonus 2 and leaves the base unchanged.
## Mutation: drop the max(n, ...) floor (150 rows), the cap (1000 rows) or the + 0.5 (380 row) -> red; scale the
## prologue -> red; scale after adding the bonus -> red.
static func _t_area_scaling() -> Dictionary:
	var m: Array = []
	var counts := { "area_reference_cells": 250, "area_scale_max": 3.0 }
	var table: Array = [[5, 150, 5], [5, 250, 5], [5, 380, 8], [5, 500, 10], [5, 1000, 15], [5, 1180, 15],
		[3, 150, 3], [3, 250, 3], [3, 500, 6], [3, 1000, 9], [3, 1180, 9], [7, 400, 11]]
	for row in table:
		var got: int = StageHazardPlacement._scale_count(int(row[0]), int(row[1]), counts)
		if got != int(row[2]):
			m.append("n %d area %d: count %d, expected %d" % [row[0], row[1], got, row[2]])
	var cfg := _hazard_cfg()
	for s in _SEEDS:
		var raw_v: int = CampaignSeed.get_rng_from(s, "stage.0.explore.hazard.count").randi_range(5, 7)
		var raw_p: int = CampaignSeed.get_rng_from(s, "stage.0.explore.hazard.count").randi_range(1, 2)
		var v: Dictionary = StageHazardPlacement._draw_count(cfg, s, 0, "courage", 4, false, 1180)
		if int(v["base"]) != 3 * raw_v or int(v["bonus"]) != 2:
			m.append("seed %d courage: %s, expected base %d bonus 2" % [s, str(v), 3 * raw_v])
		var p: Dictionary = StageHazardPlacement._draw_count(cfg, s, 0, "", 4, true, 1180)
		if int(p["base"]) != raw_p or int(p["bonus"]) != 2:
			m.append("seed %d prologue: %s, expected base %d (unscaled) bonus 2" % [s, str(p), raw_p])
	return _result(m)


## Two 9x9 rooms (cols 0..8 and 10..18, rows 0..8) joined by one door (9,4) in wall column 9. Entry (0,4), situation (16,4).
static func _door_fixture() -> Dictionary:
	var w: Dictionary = {}
	_rect(w, 0, 0, 8, 8)
	_rect(w, 10, 0, 18, 8)
	w["9,4"] = true
	return { "w": 19, "h": 9, "walkable": w, "entry": _sit(0, 4), "sits": [_sit(16, 4)] }


## (b) Door fixture, fixed count 4. The door is the only route cut cell. It is Chebyshev 9 from the entry and 7 from the
## situation. Its free neighbours (8,3..5) and (10,3..5) are 6, on 4 sides, so open ground passes. Its depth is 9 of a
## maximum 18 (room B corner (18,0): 9 + 9), share 0.5 -> mid, not near.
## cut_chance 1: haz.0 sits on the door, no other hazard does, and the situation stays reachable with every other hazard
## cell blocked. cut_chance 0: no hazard on the door (blocking it cuts the situation off, so G1 rejects it). Prologue
## with cut_chance 1: no door hazard.
## Mutation: drop the cut phase -> red; drop `not is_prologue` -> prologue door hazard -> red; drop `_g1_ok` from the
## seed pick -> a door hazard at cut_chance 0 on some seed (likely, not proven by hand).
static func _t_cut_door() -> Dictionary:
	var m: Array = []
	var fx := _door_fixture()
	var on := _fixed_count_cfg(4)
	on["placement"]["cut_chance"] = 1.0
	var off := _fixed_count_cfg(4)
	off["placement"]["cut_chance"] = 0.0
	var g := _graph_of(fx)
	var node: Dictionary = g["node"]
	var cut: PackedByteArray = GeomScript.route_cut_cells(g["adj"], int(node["0,4"]), [int(node["16,4"])])
	var marked: Array = []
	for k in node:
		if cut[int(node[k])] == 1:
			marked.append(k)
	if marked != ["9,4"]:
		m.append("fixture: route cut cells are %s, expected [9,4]" % [marked])
	for s in _SEEDS:
		var hs: Array = _place(fx, on, s, 0, "x")
		var doors := 0
		for h in hs:
			doors += 1 if int(h["col"]) == 9 else 0
		if hs.is_empty() or str(hs[0]["id"]) != "haz.0" or int(hs[0]["col"]) != 9 or int(hs[0]["row"]) != 4:
			m.append("seed %d cut_chance 1: haz.0 is not on the door: %s" % [s, str(hs)])
		if doors != 1:
			m.append("seed %d cut_chance 1: %d hazards on the door, expected 1" % [s, doors])
		if not _g1_holds(fx, hs):
			m.append("seed %d cut_chance 1: the situation is cut off by a hazard other than the door" % s)
		for h in _place(fx, off, s, 0, "x"):
			if int(h["col"]) == 9:
				m.append("seed %d cut_chance 0: hazard on the door %s" % [s, str(h)])
		for h in _place(fx, on, s, 0, "x", "level", {}, 0, true):
			if int(h["col"]) == 9:
				m.append("seed %d prologue: hazard on the door %s" % [s, str(h)])
	return _result(m)


## (c) 1-wide corridor 30x1, entry (0,0), situation (29,0). A corridor cell has 2 free neighbours, below 4, so open ground
## rejects every normal hazard: random mode and level mode at cut_chance 0 place nothing. At cut_chance 1 the cut hazard
## skips open ground (D-73): exactly one hazard, haz.0, on row 0 at col 10..27 (base: col 4..27 from the distances; near
## band: depth = col, 9/29 = 0.31 is near, 10/29 = 0.345 is mid). Slots 1 and 2 find no seed and drop.
## 3-wide corridor 40x3, entry (0,1), situation (39,1). Middle cell (20,1) has 8 free neighbours, and with only it blocked
## rows 0 and 2 stay open, so open ground and G1 both accept it. Level placement keeps G1 on every seed.
## Mutation: drop `_open_ok` from `_filter` -> G1 still rejects corridor cells, so this fixture stays green; apply open
## ground to cut candidates -> no hazard at cut_chance 1 -> red.
static func _t_corridors() -> Dictionary:
	var m: Array = []
	var narrow := { "w": 30, "h": 1, "walkable": _open(30, 1), "entry": _sit(0, 0), "sits": [_sit(29, 0)] }
	var cfg := _fixed_count_cfg(3)
	cfg["placement"]["cut_chance"] = 1.0
	var cfg0 := _fixed_count_cfg(3)
	cfg0["placement"]["cut_chance"] = 0.0
	for s in _SEEDS:
		for hs in [_place(narrow, cfg, s, 0, "x", "random"), _place(narrow, cfg0, s, 0, "x")]:
			if not (hs as Array).is_empty():
				m.append("seed %d: 1-wide corridor got normal hazards %s" % [s, str(hs)])
		var cut_hs: Array = _place(narrow, cfg, s, 0, "x")
		if cut_hs.size() != 1 or str(cut_hs[0]["id"]) != "haz.0" or int(cut_hs[0]["col"]) < 10 or int(cut_hs[0]["col"]) > 27:
			m.append("seed %d cut_chance 1: expected one cut hazard haz.0 at col 10..27, got %s" % [s, str(cut_hs)])
	var wide := { "w": 40, "h": 3, "walkable": _open(40, 3), "entry": _sit(0, 1), "sits": [_sit(39, 1)] }
	var g := _graph_of(wide)
	var node: Dictionary = g["node"]
	var none := PackedByteArray()
	none.resize((g["adj"] as Array).size())
	none.fill(0)
	if not StageHazardPlacement._open_ok([Vector2i(20, 1)], [], g["region"], cfg["placement"]):
		m.append("3-wide middle cell (20,1) fails open ground")
	if not StageHazardPlacement._g1_ok(g["adj"], int(node["0,1"]), [int(node["39,1"])], [], none, -1, int(node["20,1"])):
		m.append("3-wide middle cell (20,1) fails G1")
	var off := _fixed_count_cfg(3)
	off["placement"]["cut_chance"] = 0.0
	var placed := 0
	for s in _SEEDS:
		var hs: Array = _place(wide, off, s, 0, "x")
		placed += hs.size()
		if not _g1_holds(wide, hs):
			m.append("seed %d: 3-wide corridor closed by %s" % [s, str(hs)])
	if placed == 0:
		m.append("3-wide corridor placed nothing on any seed")
	return _result(m)


## (d) Corridor cols 0..8 x rows 0..2, entry (0,1), situation (8,1), min_from_entry 4 and min_from_situation 4: the only
## candidates are column 4 ((4,r) is Chebyshev 4 from both). Fixed count 3, patch size always 3, cut_chance 0. Each
## column cell passes open ground with the other two placed ((4,0): 4 free on E S W; (4,1): 6 free on 4 sides), so only
## G1 stops the third cell, which would wall the corridor. Expected: exactly 2 hazards, both in column 4, G1 holds.
## Mutation: drop `_g1_ok` from the growth pick -> 3 hazards, corridor closed -> red.
static func _t_g1_patch() -> Dictionary:
	var m: Array = []
	var fx := { "w": 9, "h": 3, "walkable": _open(9, 3), "entry": _sit(0, 1), "sits": [_sit(8, 1)] }
	var cfg := _fixed_count_cfg(3)
	cfg["placement"]["min_from_entry"] = 4
	cfg["placement"]["min_from_situation"] = 4
	(cfg["placement"] as Dictionary).erase("min_from_situation_by_type")
	cfg["placement"]["patch_size_weights"] = { "3": 1 }
	cfg["placement"]["cut_chance"] = 0.0
	for s in _SEEDS:
		var hs: Array = _place(fx, cfg, s, 0, "x")
		if hs.size() != 2:
			m.append("seed %d: %d hazards, expected 2 (patch shortened by G1): %s" % [s, hs.size(), str(hs)])
		for h in hs:
			if int(h["col"]) != 4:
				m.append("seed %d: hazard %s outside column 4" % [s, str(h)])
		if not _g1_holds(fx, hs):
			m.append("seed %d: the patch walls the corridor: %s" % [s, str(hs)])
	return _result(m)


## (e) Open fixture, fixed count 7, cut_chance 0. Patch boundaries are redrawn by hand: from slot 0, size =
## min(`.<first>.patch` draw, 7 - first), type = `.<first>.type` draw. Every hazard must carry the type of its patch.
## This assumes every patch places in full: on the open 40x40 map a patch of 4 or fewer cells always has a free growth
## neighbour (likely, not proven by hand). A short patch would hand its slots to a new patch (D-73) and fail this test.
## Touching hazards (Chebyshev 1) share one type; different types are 2 or more apart.
## Mutation: read `.type` for every slot inside a patch -> a patch of 2+ gets two types on some seed (likely) -> red.
static func _t_patch_one_type() -> Dictionary:
	var m: Array = []
	var fx := _open_fixture()
	var cfg := _fixed_count_cfg(7)
	cfg["placement"]["cut_chance"] = 0.0
	for s in _SEEDS:
		var hs: Array = _place(fx, cfg, s, 0, "x")
		if hs.size() != 7:
			m.append("seed %d: %d hazards, expected 7" % [s, hs.size()])
		var want: Dictionary = {}  # slot -> type
		var first := 0
		while first < 7:
			var size: int = mini(int(_hand_draw(cfg["placement"]["patch_size_weights"], "stage.0.explore.hazard.%d.patch" % first, s)), 7 - first)
			var t := _hand_draw(cfg["type_weights"], "stage.0.explore.hazard.%d.type" % first, s)
			for i in size:
				want[first + i] = t
			first += size
		for i in hs.size():
			var id := int(str(hs[i]["id"]).trim_prefix("haz."))
			if str(hs[i]["type"]) != str(want.get(id, "")):
				m.append("seed %d: %s has type %s, its patch type is %s" % [s, hs[i]["id"], hs[i]["type"], want.get(id, "")])
			for j in range(i + 1, hs.size()):
				var d := _cheb(hs[i], hs[j])
				if str(hs[i]["type"]) != str(hs[j]["type"]) and d < 2:
					m.append("seed %d: %s and %s differ in type and are %d apart" % [s, hs[i]["id"], hs[j]["id"], d])
	return _result(m)


## (f) Open fixture, fixed count 7, cut_chance 0, patch size always 1 (so every hazard is a seed cell; growth cells do
## not check the band). Depth from entry (0,20) is max(col, |row - 20|), deepest 39; near is depth 12 or less.
## Weights near 0: no hazard at depth 12 or less. Weights near only: every hazard at depth 12 or less.
## Near-only map: corridor 30x3, entry (0,1), situation (29,1), min_from_situation 20, count 2. Candidates are cols 4..9
## (4 from the entry, 29 - c >= 20 from the situation); depth = col, deepest 29, 9/29 = 0.31, so every candidate is near.
## Near weight 0 there: nothing is placed (no slot finds a seed). Near-only weights: 2 hazards.
## Mutation: put zero-weight bands into `avail` (pool not filtered) -> _draw_type returns "near" at total 0 -> a near
## hazard on the near-only map -> red. Draw the seed from the whole pool -> a wrong-band hazard on the open map (likely).
static func _t_near_band_zero() -> Dictionary:
	var m: Array = []
	var fx := _open_fixture()
	var no_near := _fixed_count_cfg(7)
	no_near["placement"]["cut_chance"] = 0.0
	no_near["placement"]["patch_size_weights"] = { "1": 1 }
	no_near["placement"]["depth_band_weights"] = { "near": 0, "mid": 35, "deep": 50 }
	var only_near: Dictionary = no_near.duplicate(true)
	only_near["placement"]["depth_band_weights"] = { "near": 1, "mid": 0, "deep": 0 }
	for s in _SEEDS:
		for h in _place(fx, no_near, s, 0, "x"):
			if maxi(int(h["col"]), absi(int(h["row"]) - 20)) <= 12:
				m.append("seed %d near weight 0: %s is in the near band" % [s, str(h)])
		var hs: Array = _place(fx, only_near, s, 0, "x")
		if hs.size() != 7:
			m.append("seed %d near only: %d hazards, expected 7" % [s, hs.size()])
		for h in hs:
			if maxi(int(h["col"]), absi(int(h["row"]) - 20)) > 12:
				m.append("seed %d near only: %s is outside the near band" % [s, str(h)])
	var strip := { "w": 30, "h": 3, "walkable": _open(30, 3), "entry": _sit(0, 1), "sits": [_sit(29, 1)] }
	var strip_no := _fixed_count_cfg(2)
	strip_no["placement"]["cut_chance"] = 0.0
	strip_no["placement"]["patch_size_weights"] = { "1": 1 }
	strip_no["placement"]["min_from_situation"] = 20
	(strip_no["placement"] as Dictionary).erase("min_from_situation_by_type")
	strip_no["placement"]["depth_band_weights"] = { "near": 0, "mid": 35, "deep": 50 }
	var strip_near: Dictionary = strip_no.duplicate(true)
	strip_near["placement"]["depth_band_weights"] = { "near": 1, "mid": 0, "deep": 0 }
	for s in _SEEDS:
		var none_hs: Array = _place(strip, strip_no, s, 0, "x")
		if not none_hs.is_empty():
			m.append("seed %d near-only map, near weight 0: placed %s" % [s, str(none_hs)])
		if _place(strip, strip_near, s, 0, "x").size() != 2:
			m.append("seed %d near-only map, near weights only: expected 2 hazards" % s)
	return _result(m)


## D-73 (1). Open 20x20, entry (0,10), situation (19,10). Every cell is a bridge except the lattice c % 3 == 0 and
## r % 3 == 0, so base cells are lattice cells, 3 apart: no base cell has a base neighbour and no patch can grow. Lattice
## cells have 8 free neighbours (bridges are free host cells), and one cell never walls an open map. Fixed count 3,
## patch size always 3, cut_chance 0. Each patch places its seed, stops, and hands the rest to a new patch at the next
## slot, so all 3 slots place: haz.0, haz.1, haz.2, each on a lattice cell. Before D-73 only haz.0 placed.
## Mutation: advance by the drawn size instead of the placed size (`slot = first + size`) -> 1 hazard -> red.
static func _t_leftover_reseeded() -> Dictionary:
	var m: Array = []
	var fx := { "w": 20, "h": 20, "walkable": _open(20, 20), "entry": _sit(0, 10), "sits": [_sit(19, 10)] }
	var bridges: Dictionary = {}
	for c in 20:
		for r in 20:
			if c % 3 != 0 or r % 3 != 0:
				bridges["%d,%d" % [c, r]] = true
	var cfg := _fixed_count_cfg(3)
	cfg["placement"]["patch_size_weights"] = { "3": 1 }
	cfg["placement"]["cut_chance"] = 0.0
	for s in _SEEDS:
		var hs: Array = _place(fx, cfg, s, 0, "x", "level", bridges)
		var ids: Array = []
		for h in hs:
			ids.append(str(h["id"]))
			if int(h["col"]) % 3 != 0 or int(h["row"]) % 3 != 0:
				m.append("seed %d: %s is not a lattice cell" % [s, str(h)])
		if ids != ["haz.0", "haz.1", "haz.2"]:
			m.append("seed %d: ids %s, expected haz.0..haz.2 (left-over slots re-seeded)" % [s, ids])
	return _result(m)


## D-73 (2), unit check of _g1_ok. Room A cols 0..8 x rows 0..8, door D (9,4), room B cols 10..18 x rows 0..8.
## Entry (0,0). S1 (16,4) is behind D. S2 (0,8) is in front (in room A). Hazards (0,4)..(7,4) are placed; candidate (8,4)
## would close row 4. Then the only link from the north half to the south half is (8,3) -> D -> (8,5).
## Narrowed rule: S1 is reachable with D open (north half -> D -> room B), but S2 is not reachable with D blocked ->
## reject. Old broad rule (D passable for every target): S2 is reachable through D -> accept, so the fixture tells the
## rules apart. Control: candidate (2,2) leaves (8,4) open -> S2 reachable with D blocked -> accept.
## Mutation: check `front` with the cut hazard open -> (8,4) accepted -> red.
static func _t_cut_narrowed() -> Dictionary:
	var m: Array = []
	var fx := _door_fixture()
	fx["entry"] = _sit(0, 0)
	var g := _graph_of(fx)
	var node: Dictionary = g["node"]
	var adj: Array = g["adj"]
	var blocked := PackedByteArray()
	blocked.resize(adj.size())
	blocked.fill(0)
	for c in range(0, 8):
		blocked[int(node["%d,4" % c])] = 1
	var entry: int = int(node["0,0"])
	var s1: int = int(node["16,4"])
	var s2: int = int(node["0,8"])
	var door: int = int(node["9,4"])
	if StageHazardPlacement._g1_ok(adj, entry, [s2], [s1], blocked, door, int(node["8,4"])):
		m.append("(8,4) accepted: S2 relies on passing the cut hazard")
	if not StageHazardPlacement._g1_ok(adj, entry, [s1, s2], [], blocked, -1, int(node["8,4"])):
		m.append("fixture: the broad rule (door passable for all) must accept (8,4)")
	if not StageHazardPlacement._g1_ok(adj, entry, [s2], [s1], blocked, door, int(node["2,2"])):
		m.append("control (2,2) rejected")
	return _result(m)


## D-73 (3). Room A cols 0..8 x rows 0..8, corridor cols 9..15 on row 4, room B cols 16..24 x rows 0..8. Entry (0,4),
## situation (22,4). min_from_entry 10 and min_from_situation 8 leave only corridor cells (10..14, 4) as base cells
## (room A is 8 or less from the entry; room B is 6 or less from the situation). Each is a route cut cell with 2 free
## neighbours, so open ground fails for all of them. Depth: (10,4) is 10 and (14,4) is 14 of a deepest 24 ((24,0): 15 + 9),
## shares 0.42..0.58 -> mid. cut_chance 1, count 3: haz.0 sits on (10..14, 4); slots 1 and 2 find no seed (open ground).
## Mutation: apply `_open_ok` to the cut candidates -> no hazard -> red.
static func _t_cut_doorway() -> Dictionary:
	var m: Array = []
	var w: Dictionary = {}
	_rect(w, 0, 0, 8, 8)
	_rect(w, 9, 4, 15, 4)
	_rect(w, 16, 0, 24, 8)
	var fx := { "w": 25, "h": 9, "walkable": w, "entry": _sit(0, 4), "sits": [_sit(22, 4)] }
	var cfg := _fixed_count_cfg(3)
	cfg["placement"]["cut_chance"] = 1.0
	cfg["placement"]["min_from_entry"] = 10
	cfg["placement"]["min_from_situation"] = 8
	(cfg["placement"] as Dictionary).erase("min_from_situation_by_type")
	var region: Dictionary = _graph_of(fx)["region"]
	for c in range(10, 15):
		if StageHazardPlacement._open_ok([Vector2i(c, 4)], [], region, cfg["placement"]):
			m.append("fixture: corridor cell (%d,4) passes open ground, so the exemption is not tested" % c)
	for s in _SEEDS:
		var hs: Array = _place(fx, cfg, s, 0, "x")
		if hs.size() != 1 or str(hs[0]["id"]) != "haz.0" or int(hs[0]["row"]) != 4 or int(hs[0]["col"]) < 10 or int(hs[0]["col"]) > 14:
			m.append("seed %d: expected one cut hazard on (10..14, 4), got %s" % [s, str(hs)])
		elif not _g1_holds(fx, hs):
			m.append("seed %d: G1 fails" % s)
	return _result(m)



## Bridges on every walkable cell of `fx` except `keep`: bridges stay walkable, so only the base cells change.
static func _bridges_except(fx: Dictionary, keep: Array) -> Dictionary:
	var out: Dictionary = {}
	for k in fx["walkable"]:
		if not keep.has(k):
			out[k] = true
	return out


## D-73 (2) through place(). North room cols 0..8 x rows 0..3, south room cols 0..8 x rows 5..8, link (8,4), door D (9,4),
## room B cols 10..18 x rows 0..8. Entry (0,0); S1 (16,4) in room B is behind D; S2 (0,8) in the south room is in front.
## D is the only route cut cell ((8,4) can be bypassed by (8,3) -> D -> (8,5)). Bridges leave base cells D, (8,4), (13,1)
## (distances: entry 9 / 8 / 13; situations 7 / 8 / 3, all pass). Depth: (8,4) 8, D 9, (13,1) 13 of max 18 -> mid, mid,
## deep. One type (burning), patch size 1, count 2, cut_chance 1: haz.0 is D. Slot 1 tries (8,4) and/or (13,1). With D
## and (8,4) blocked the north and south rooms have no link, so G1 rejects (8,4); (13,1) is accepted. Expected on every
## seed: haz.0 at (9,4), haz.1 at (13,1); S2 reachable with every hazard cell blocked, D included.
## Mutation: `behind = guarded, front = []` -> S2 may pass D -> (8,4) accepted on a seed whose `.1.band.0` draws mid
## (the test checks one exists) -> red. `blocked[cut_i] = 1` -> S1 cut off for every candidate -> 1 hazard -> red.
static func _t_cut_two_sits() -> Dictionary:
	var m: Array = []
	var w: Dictionary = {}
	_rect(w, 0, 0, 8, 3)
	_rect(w, 0, 5, 8, 8)
	_rect(w, 8, 4, 9, 4)
	_rect(w, 10, 0, 18, 8)
	var fx := { "w": 19, "h": 9, "walkable": w, "entry": _sit(0, 0), "sits": [_sit(16, 4), _sit(0, 8)] }
	var bridges := _bridges_except(fx, ["9,4", "8,4", "13,1"])
	var cfg := _fixed_count_cfg(2)
	cfg["type_weights"] = { "burning": 1 }
	cfg["placement"]["patch_size_weights"] = { "1": 1 }
	cfg["placement"]["cut_chance"] = 1.0
	cfg["placement"]["depth_band_weights"] = { "near": 0, "mid": 35, "deep": 50 }
	var bounds := { "w": 19, "h": 9 }
	var mid_first := 0
	for s in range(1, 13):
		if _hand_draw({ "mid": 35, "deep": 50 }, "stage.0.explore.hazard.1.band.0", s) == "mid":
			mid_first += 1
		var hs: Array = _place(fx, cfg, s, 0, "x", "level", bridges)
		var got: Array = []
		var all: Dictionary = {}
		for h in hs:
			got.append("%s@%d,%d" % [h["id"], int(h["col"]), int(h["row"])])
			all["%d,%d" % [int(h["col"]), int(h["row"])]] = true
		if got != ["haz.0@9,4", "haz.1@13,1"]:
			m.append("seed %d: got %s, expected haz.0@9,4 and haz.1@13,1" % [s, got])
		if not bool(_path(fx["entry"], _sit(0, 8), w, bounds, all)["reachable"]):
			m.append("seed %d: the front situation needs the cut hazard" % s)
	if mid_first == 0:
		m.append("fixture: no seed tries (8,4) first, so the front rule is not exercised")
	return _result(m)


## D-73 final scan cap. Door fixture (entry (0,4), situation (16,4)); bridges leave base cells door (9,4) and (13,1).
## Door depth 9 of 18 -> mid; (13,1) depth 13 -> deep. Count 1, patch size 1, one type, cut_chance 0, max_attempts 1.
## On a seed whose `.0.band.0` draws mid (weights mid 35, deep 50), attempt 0 picks the door, G1 rejects it (it is the
## only route to the situation), and the draw budget is spent. The scan then sees (13,1) first: cap 1 places it,
## cap 0 examines nothing and the slot drops.
## Mutation: ignore the cap (scan the whole pool) -> cap 0 places (13,1) -> red.
static func _t_scan_cap() -> Dictionary:
	var m: Array = []
	var fx := _door_fixture()
	var bridges := _bridges_except(fx, ["9,4", "13,1"])
	var cfg := _fixed_count_cfg(1)
	cfg["type_weights"] = { "burning": 1 }
	cfg["placement"]["patch_size_weights"] = { "1": 1 }
	cfg["placement"]["cut_chance"] = 0.0
	cfg["placement"]["depth_band_weights"] = { "near": 0, "mid": 35, "deep": 50 }
	cfg["retry"]["max_attempts"] = 1
	var cap0: Dictionary = cfg.duplicate(true)
	cap0["placement"]["final_scan_cap"] = 0
	var cap1: Dictionary = cfg.duplicate(true)
	cap1["placement"]["final_scan_cap"] = 1
	var hit := 0
	for s in range(1, 13):
		if _hand_draw({ "mid": 35, "deep": 50 }, "stage.0.explore.hazard.0.band.0", s) != "mid":
			continue
		hit += 1
		var a: Array = _place(fx, cap0, s, 0, "x", "level", bridges)
		if not a.is_empty():
			m.append("seed %d cap 0: expected the slot to drop, got %s" % [s, str(a)])
		var b: Array = _place(fx, cap1, s, 0, "x", "level", bridges)
		if b.size() != 1 or int(b[0]["col"]) != 13 or int(b[0]["row"]) != 1:
			m.append("seed %d cap 1: expected (13,1), got %s" % [s, str(b)])
	if hit == 0:
		m.append("fixture: no seed draws the mid band first, so the cap is not exercised")
	return _result(m)
