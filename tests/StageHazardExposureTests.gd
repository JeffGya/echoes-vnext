# res://tests/StageHazardExposureTests.gd
# V2-STAGE-010 step B2: typed hazard stamp and bridge baseline in StageExposureMap.
# Suite: `hazard_exposure`. Filter: `tests =hazard_exposure`.
# The turn service merges these maps for the price. The pause map stays hostile only.

class_name StageHazardExposureTests
extends RefCounted

const Exposure := preload("res://core/movement/StageExposureMap.gd")
const SituationModelScript := preload("res://core/realms/SituationModel.gd")


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardExposureTests
	runner.register_test("hazard_exposure/typed_stamp_per_type", Callable(t, "_t_typed_stamp"))
	runner.register_test("hazard_exposure/ring_is_half", Callable(t, "_t_ring_half"))
	runner.register_test("hazard_exposure/ring_factor_from_config", Callable(t, "_t_ring_factor"))
	runner.register_test("hazard_exposure/known_only_hidden_never_counts", Callable(t, "_t_known_only"))
	runner.register_test("hazard_exposure/bridge_baseline_price_only", Callable(t, "_t_bridge_price"))
	runner.register_test("hazard_exposure/bridge_not_in_pause_map", Callable(t, "_t_bridge_not_pause"))
	runner.register_test("hazard_exposure/price_scale_unchanged", Callable(t, "_t_price_scale"))
	runner.register_test("hazard_exposure/costs_int_ge_1", Callable(t, "_t_costs"))
	runner.register_test("hazard_exposure/walk_pause_map_is_hostile_only", Callable(t, "_t_walk_pause"))
	runner.register_test("hazard_exposure/legacy_untyped_hazard_skipped", Callable(t, "_t_legacy_skipped"))


static func _cfg() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return {}
	return ConfigService.get_stage_hazards_cfg(cs)


static func _hz(type: String, col: int, row: int) -> Dictionary:
	return {"id": "h.%d.%d" % [col, row], "type": type, "col": col, "row": row, "triggered": false}


static func _bridge_map() -> Dictionary:
	return {"terrain": {"bridges": [{"col": 10, "row": 4, "w": 3, "h": 1}], "plateaus": []}}


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


static func _t_typed_stamp() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	# Pinned literals: the shipped peaks. A config or code change must turn this red.
	var want := {"unstable": 0.85, "binding": 0.70, "burning": 1.00}
	for type: String in want:
		var got := Exposure.hazard_exposure({"known_hazards": [_hz(type, 6, 6)]}, cfg)
		if not is_equal_approx(float(got.get("6,6", -1.0)), float(want[type])):
			return _fail("%s tile must hold %s, got %s" % [type, want[type], got.get("6,6")])
	return {"ok": true}

static func _t_ring_half() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var got := Exposure.hazard_exposure({"known_hazards": [_hz("burning", 6, 6)]}, cfg)
	# Pinned literal: burning peak 1.00, ring 0.5.
	for key in ["5,5", "6,5", "7,7", "5,6"]:
		if not is_equal_approx(float(got.get(key, -1.0)), 0.5):
			return _fail("ring cell %s must be 0.5, got %s" % [key, got.get(key)])
	if got.has("8,6") or got.size() != 9:
		return _fail("stamp radius 1 must give exactly 9 cells, got %d" % got.size())
	return {"ok": true}


static func _t_ring_factor() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	cfg = cfg.duplicate(true)
	(cfg["stamp"] as Dictionary)["ring_factor"] = 0.25
	var got := Exposure.hazard_exposure({"known_hazards": [_hz("burning", 6, 6)]}, cfg)
	if not is_equal_approx(float(got.get("5,5", -1.0)), 0.25) or not is_equal_approx(float(got.get("6,6", -1.0)), 1.0):
		return _fail("ring_factor 0.25 must give ring 0.25 and tile 1.0: %s / %s" % [got.get("5,5"), got.get("6,6")])
	(cfg["stamp"] as Dictionary)["ring_factor"] = 0.0
	got = Exposure.hazard_exposure({"known_hazards": [_hz("burning", 6, 6)]}, cfg)
	return {"ok": true} if got.size() == 1 else _fail("ring_factor 0 must stamp the tile only, got %d cells" % got.size())

static func _t_known_only() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var got := Exposure.hazard_exposure({"hidden_hazards": [_hz("burning", 3, 3)], "known_hazards": []}, cfg)
	return {"ok": true} if got.is_empty() else _fail("a hidden hazard must not stamp: %s" % str(got.keys()))


static func _t_bridge_price() -> Dictionary:
	var cfg := _cfg()
	var cs := ConfigService.new()
	if cfg.is_empty() or not cs.load_balance():
		return _fail("could not load production balance.json")
	var got := Exposure.bridge_exposure(_bridge_map(), cfg)
	# Pinned literal: bridge_exposure 0.35, price_scale 4.
	if got.size() != 3 or not is_equal_approx(float(got.get("11,4", -1.0)), 0.35):
		return _fail("every bridge cell must hold 0.35: %s" % str(got))
	var dirs := StagePartyMovementTests._shipped_directives(cs)
	var seek := Exposure.to_terrain_costs(got, float((dirs[StagePartyMovementTests.SEEK_ID] as Dictionary)["exposure_tolerance"]), 4)
	if not seek.is_empty():
		return _fail("calm Seek must pay no extra on a bridge (0.35 x 0.2 x 4 rounds to 0): %s" % str(seek))
	var scout := Exposure.to_terrain_costs(got, float((dirs[StagePartyMovementTests.SCOUT_ID] as Dictionary)["exposure_tolerance"]), 4)
	return {"ok": true} if int(scout.get("11,4", 0)) == 2 else _fail("Scout must pay cost 2 on a bridge (0.35 x 0.7 x 4 rounds to 1): %s" % str(scout))

static func _t_bridge_not_pause() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var hostile := Exposure.build(_bridge_map(), {}, cfg_exposure())
	var hazard := Exposure.hazard_exposure(_bridge_map(), cfg)
	return {"ok": true} if hostile.is_empty() and hazard.is_empty() else _fail("build and hazard_exposure must hold no bridge cell")


static func _t_price_scale() -> Dictionary:
	var ex := cfg_exposure()
	# Pinned literal: price_scale 4.
	if ex.is_empty() or int(ex["price_scale"]) != 4:
		return _fail("price_scale must stay 4")
	var costs := Exposure.to_terrain_costs({"1,1": 1.0}, 0.3, 4)
	return {"ok": true} if int(costs.get("1,1", 0)) == 4 else _fail("1 + round(1.0 * 0.7 * 4) must be 4: %s" % str(costs))

static func _t_costs() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var map := _bridge_map()
	map["known_hazards"] = [_hz("burning", 11, 4)]
	var merged := Exposure.merge_max([Exposure.hazard_exposure(map, cfg), Exposure.bridge_exposure(map, cfg)])
	if not is_equal_approx(float(merged.get("11,4", 0.0)), 1.0):
		return _fail("the merge must keep the larger value on a shared cell: %s" % str(merged.get("11,4")))
	var costs := Exposure.to_terrain_costs(merged, 0.3, 4)
	# Pinned literals: burning tile 1 + round(1.0 x 0.7 x 4) = 4. Bridge cell 1 + round(0.35 x 0.7 x 4) = 2.
	# Hazard ring on the bridge: 0.5 x 0.7 x 4 = 1.4, rounds to 1, so cost 2 too.
	if int(costs.get("11,4", 0)) != 4 or int(costs.get("10,4", 0)) != 2:
		return _fail("expected cost 4 on the hazard tile and 2 on the bridge cell: %s" % str(costs))
	for key in costs:
		if not costs[key] is int or int(costs[key]) < 1:
			return _fail("cost at %s must be an int >= 1: %s" % [key, str(costs[key])])
	var plain := Exposure.to_terrain_costs({"1,1": 0.1}, 0.3, 4)
	return {"ok": true} if plain.is_empty() else _fail("a cell that rounds to +0 must stay out of the map (cost 1): %s" % str(plain))

static func _t_legacy_skipped() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var got := Exposure.hazard_exposure({"known_hazards": [{"col": 3, "row": 3}, {"type": "nonsense", "col": 4, "row": 4}, "junk"]}, cfg)
	return {"ok": true} if got.is_empty() else _fail("an untyped or unknown-type entry must be skipped: %s" % str(got.keys()))


static func cfg_exposure() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return {}
	var v: Variant = ConfigService.get_party_stance_cfg(cs).get("exposure", {})
	return v if v is Dictionary else {}


## Walk wiring: a known burning hazard sits on a bridge cell of a one-lane corridor. The price map
## sees it. The pause map must NOT, so the Scout party walks on and is not stopped "paused_to_read".
## Mutation: build `pause_exposure` from `price_map` (or `hazard_exposure`) and the party stops at (1,5).
static func _t_walk_pause() -> Dictionary:
	var runtime := TraversalModelTests._stance_runtime("directive.scout_carefully", 0, 70)
	var cells: Array = [[0, 5], [1, 5]]
	for c in range(6, 14):
		cells.append([c, 5])
	var terrain := { "bounds": { "w": 14, "h": 6 }, "islands": [],
		"bridges": [{ "col": 2, "row": 5, "w": 4, "h": 1 }],
		"plateaus": [{ "col": 0, "row": 5, "w": 14, "h": 1, "cells": cells }] }
	var goal: Dictionary = SituationModelScript.make("goal", SituationModelScript.TYPE_NPC, 11, 5, 901, true)
	goal["revealed"] = true
	TraversalModelTests._inject_stage_with_terrain(runtime, terrain, [goal], { "col": 0, "row": 5 }, 900, 0)
	var em: Dictionary = runtime.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
	em["known_hazards"] = [_hz("burning", 2, 5)]
	# B4: a known hazard can now hold the party back (held_up, once per hazard). Mark it as already seen, so this
	# test still checks only the PAUSE map: the pause map must not see the hazard.
	em["stop_events_seen"] = { "terrain:h.2.5": true }
	var verdict := TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0)
	var stop: Dictionary = TraversalModelTests._read_em(runtime, "last_stop")
	var steps := TraversalModelTests._steps_taken(runtime)
	if str(stop.get("kind", "")) == "paused_to_read":
		return _fail("a known hazard must not pause the walk (pause map is hostile only): %s / %d steps" % [verdict, steps])
	return {"ok": true} if steps >= 2 else _fail("the party must walk through the hazard cell, got %d steps / %s" % [steps, stop])
