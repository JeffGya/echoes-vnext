# res://tests/StageHazardSnapshotTests.gd
# V2-STAGE-010 step B6: known_hazards, hazard_beats and travel_why.hazard_note in the stage snapshot.
# Suite: `hazard_snap`. Filter: `tests =hazard_snap`. Expected values are pinned literals.

class_name StageHazardSnapshotTests
extends RefCounted

const StageStopPolicy := preload("res://core/movement/StageStopPolicy.gd")


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardSnapshotTests
	runner.register_test("hazard_snap/known_flat_no_id_sorted", Callable(t, "_t_known_flat"))
	runner.register_test("hazard_snap/known_subset_of_explored", Callable(t, "_t_subset"))
	runner.register_test("hazard_snap/known_triggered_flag", Callable(t, "_t_triggered"))
	runner.register_test("hazard_snap/triggered_survives_reset_and_save", Callable(t, "_t_triggered_persist"))
	runner.register_test("hazard_snap/beats_shape", Callable(t, "_t_beats_shape"))
	runner.register_test("hazard_snap/beats_cleared_each_advance", Callable(t, "_t_beats_cleared"))
	runner.register_test("hazard_snap/beats_persist_until_next_advance", Callable(t, "_t_beats_persist"))
	runner.register_test("hazard_snap/hazard_note_in_why", Callable(t, "_t_note"))
	runner.register_test("hazard_snap/actions_slot_keyed_unchanged", Callable(t, "_t_actions"))
	runner.register_test("hazard_snap/hidden_never_in_snapshot_json", Callable(t, "_t_hidden"))
	runner.register_test("hazard_snap/stage_damage_counter_not_in_snapshot", Callable(t, "_t_damage"))
	runner.register_test("hazard_snap/snapshot_pure_no_write", Callable(t, "_t_pure"))
	runner.register_test("hazard_snap/hazard_log_missed_by_type", Callable(t, "_t_log_missed_by_type"))
	runner.register_test("hazard_snap/hazard_log_missed_burning_needs_burned_note", Callable(t, "_t_log_burning_note"))
	runner.register_test("hazard_snap/hazard_log_noticed_avoided", Callable(t, "_t_log_avoided"))
	runner.register_test("hazard_snap/hazard_log_pass_rule_pure", Callable(t, "_t_log_pass_pure"))
	runner.register_test("hazard_snap/hazard_log_chained_slip_latest_first", Callable(t, "_t_log_chained"))
	runner.register_test("hazard_snap/hazard_log_noticed_then_entered_is_silent", Callable(t, "_t_log_entered_silent"))
	runner.register_test("hazard_snap/hazard_log_empty_by_default", Callable(t, "_t_log_default"))
	runner.register_test("hazard_snap/hazard_log_ring_stop_gives_no_token", Callable(t, "_t_log_ring_stop"))
	runner.register_test("hazard_snap/hazard_log_echo_id_matches_avoided_beat", Callable(t, "_t_echo_id_matches"))
	runner.register_test("hazard_snap/hazard_log_echo_id_empty_unless_avoided", Callable(t, "_t_echo_id_empty"))
	runner.register_test("hazard_snap/known_slowing_only_approach_stop", Callable(t, "_t_slowing"))
	runner.register_test("hazard_snap/travel_why_keys_always_present", Callable(t, "_t_why_keys"))
	runner.register_test("hazard_guard/no_leak_stage_overview_snapshot", Callable(t, "_t_overview_leak"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


static func _runtime() -> FlowRuntime:
	var runtime := StageHazardRevealTests._hazard_runtime("directive.scout_carefully")
	if runtime.flow_ctx.config_service == null:
		runtime.flow_ctx.config_service = runtime.config_service
	return runtime


static func _snap(runtime: FlowRuntime) -> Dictionary:
	return StageExploreSnapshotBuilder.build(runtime.flow_ctx, 1)


static func _kh(id: String, type: String, col: int, row: int, triggered: bool) -> Dictionary:
	return {"id": id, "type": type, "col": col, "row": row, "triggered": triggered}


static func _t_known_flat() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["known_hazards"] = [_kh("haz.0", "burning", 9, 4, false), _kh("haz.1", "binding", 3, 8, true), _kh("haz.2", "unstable", 3, 2, false)]
	var got: Array = _snap(runtime)["data"]["known_hazards"]
	var want := [{"type": "unstable", "col": 3, "row": 2, "triggered": false}, {"type": "binding", "col": 3, "row": 8, "triggered": true},
		{"type": "burning", "col": 9, "row": 4, "triggered": false}]
	if str(got) != str(want):
		return _fail("known_hazards must be flat, sorted by (col,row), with no id; got %s" % str(got))
	return {"ok": true}


static func _t_subset() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["hidden_hazards"] = [StageHazardRevealTests._hz("haz.0", "burning", 2, 5)]
	em["explored_cells"] = {"29,10": true}
	if TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0) != "advanced":
		return _fail("the Advance did not move")
	var data: Dictionary = _snap(runtime)["data"]
	if (data["known_hazards"] as Array).size() != 1:
		return _fail("expected one known hazard after the origin lift, got %s" % str(data["known_hazards"]))
	for h: Dictionary in data["known_hazards"]:
		if not (data["explored_cells"] as Dictionary).has("%d,%d" % [int(h["col"]), int(h["row"])]):
			return _fail("known hazard %s is not in explored_cells" % str(h))
	return {"ok": true}


static func _t_triggered() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["known_hazards"] = [_kh("haz.0", "burning", 1, 1, false), _kh("haz.1", "binding", 2, 2, true)]
	var got: Array = _snap(runtime)["data"]["known_hazards"]
	if got.size() != 2 or not (got[0]["triggered"] is bool) or not (got[1]["triggered"] is bool):
		return _fail("every entry needs a bool triggered; got %s" % str(got))
	if bool(got[0]["triggered"]) or not bool(got[1]["triggered"]):
		return _fail("triggered must mirror the stored flag (false, true); got %s" % str(got))
	em["known_hazards"] = [{"id": "haz.0", "type": "burning", "col": 1, "row": 1}]
	if _snap(runtime)["data"]["known_hazards"][0]["triggered"] != false:
		return _fail("an entry without the key must read false")
	return {"ok": true}


static func _t_triggered_persist() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["known_hazards"] = [_kh("haz.0", "binding", 4, 4, true)]
	FlowStageExploreState._reset_session_state(runtime.flow_ctx, 1)
	var stage: Dictionary = RealmService.selected_stage(runtime.flow_ctx)
	var after: Array = _snap(runtime)["data"]["known_hazards"]
	if after.size() != 1 or after[0]["triggered"] != true:
		return _fail("triggered lost by the session reset: %s" % str(after))
	var copy: Variant = JSON.parse_string(JSON.stringify(stage["explore_map"]["known_hazards"]))
	if not copy is Array or (copy as Array).size() != 1 or (copy[0] as Dictionary).get("triggered", false) != true:
		return _fail("triggered lost by a save round trip (JSON): %s" % str(copy))
	return {"ok": true}


static func _t_beats_shape() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["hidden_hazards"] = [StageHazardRevealTests._hz("haz.0", "burning", 2, 5)]
	em["explored_cells"] = {"29,10": true}
	TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0)
	var beats: Array = _snap(runtime)["data"]["hazard_beats"]
	if beats.size() != 1:
		return _fail("expected one beat, got %s" % str(beats))
	var b: Dictionary = beats[0]
	var keys: Array = b.keys()
	keys.sort()
	if keys != ["col", "echo_id", "mode", "row", "step_index", "trapped", "type"]:
		return _fail("beat keys wrong: %s" % str(keys))
	if b["mode"] != "noticed" or b["type"] != "burning" or int(b["col"]) != 2 or int(b["row"]) != 5 or int(b["step_index"]) != 0 or str(b["echo_id"]) == "":
		return _fail("noticed beat wrong: %s" % str(b))
	em["hazard_beats"] = [{"col": 7, "row": 7, "type": "unstable", "step_index": 2, "mode": "missed", "echo_id": ""}]
	var missed: Dictionary = _snap(runtime)["data"]["hazard_beats"][0]
	return {"ok": true} if missed["mode"] == "missed" and missed["echo_id"] == "" else _fail("missed beat wrong: %s" % str(missed))


static func _sentinel() -> Array:
	return [{"col": 99, "row": 99, "type": "burning", "step_index": 1, "mode": "noticed", "echo_id": "x"}]


static func _t_beats_cleared() -> Dictionary:
	var runtime := _runtime()
	StageHazardRevealTests._em(runtime)["hazard_beats"] = _sentinel()
	if TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0) != "advanced":
		return _fail("the Advance did not move")
	var beats: Array = _snap(runtime)["data"]["hazard_beats"]
	return {"ok": true} if beats.is_empty() else _fail("the next Advance must clear the old beats; got %s" % str(beats))


static func _t_beats_persist() -> Dictionary:
	var runtime := _runtime()
	StageHazardRevealTests._em(runtime)["hazard_beats"] = _sentinel()
	var first: Array = _snap(runtime)["data"]["hazard_beats"]
	var second: Array = _snap(runtime)["data"]["hazard_beats"]
	return {"ok": true} if first.size() == 1 and str(first) == str(second) else _fail("a non-Advance refresh must keep the beats; got %s / %s" % [str(first), str(second)])


static func _t_note() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	var why: Dictionary = _snap(runtime)["data"]["travel_why"]
	if not why.has("hazard_note") or why["hazard_note"] != "":
		return _fail("hazard_note must be present and empty by default; got %s" % str(why))
	for note in ["noticed", "missed", "slipped", "held", "burned"]:
		em["travel_why"] = {"hazard_note": note}
		if _snap(runtime)["data"]["travel_why"]["hazard_note"] != note:
			return _fail("note %s was dropped" % note)
	em["travel_why"] = {"hazard_note": "haz.3 exploded"}
	if _snap(runtime)["data"]["travel_why"]["hazard_note"] != "":
		return _fail("a free-text note must be dropped by sanitise_why")
	return {"ok": true}


static func _t_actions() -> Dictionary:
	var runtime := _runtime()
	StageHazardRevealTests._em(runtime)["known_hazards"] = [_kh("haz.0", "burning", 1, 1, false)]
	var actions: Variant = _snap(runtime)["actions"]
	if not actions is Dictionary:
		return _fail("snapshot.actions must be a Dictionary")
	for slot in actions:
		if not slot is String or not (actions[slot] is Dictionary):
			return _fail("action slot %s is not a String key with a Dictionary value" % str(slot))
	return {"ok": true}


## Deep scan: no `hidden_hazards` key and no hidden {type,col,row} triple anywhere in the snapshot JSON.
static func _t_hidden() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["hidden_hazards"] = [StageHazardRevealTests._hz("haz.77", "unstable", 11, 3), StageHazardRevealTests._hz("haz.78", "binding", 12, 6)]
	em["known_hazards"] = [_kh("haz.0", "burning", 5, 5, false)]
	var text := JSON.stringify(_snap(runtime))
	if text.contains("hidden_hazards") or text.contains("haz.77") or text.contains("haz.78") or text.contains("\"haz."):
		return _fail("hidden hazard data or an id appears in the snapshot JSON")
	for h in em["hidden_hazards"]:
		var triple := '"type":"%s"' % h["type"]
		if text.contains(triple) and text.contains('"col":%d,' % int(h["col"])) and text.contains('"row":%d' % int(h["row"])) and h["type"] != "burning":
			return _fail("hidden triple %s appears in the snapshot" % str(h))
	return {"ok": true}


static func _t_damage() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["stage_damage"] = {"echo_st_0": 7351, "echo_st_1": 4242}
	var text := JSON.stringify(_snap(runtime))
	for needle in ["stage_damage", "7351", "4242"]:
		if text.contains(needle):
			return _fail("stage damage leaks into the snapshot: %s" % needle)
	return {"ok": true}


static func _t_pure() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["known_hazards"] = [_kh("haz.1", "binding", 3, 8, true), _kh("haz.0", "burning", 1, 1, false)]
	em["hazard_beats"] = _sentinel()
	var before := var_to_str(runtime.flow_ctx.save_data)
	_snap(runtime)
	_snap(runtime)
	return {"ok": true} if var_to_str(runtime.flow_ctx.save_data) == before else _fail("building the snapshot changed save_data")


static func _t_overview_leak() -> Dictionary:
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	em["hidden_hazards"] = [StageHazardRevealTests._hz("haz.77", "unstable", 11, 3)]
	em["known_hazards"] = [_kh("haz.5", "burning", 5, 5, false)]
	var text := JSON.stringify(FlowStageState.build_snapshot(runtime.flow_ctx, 1))
	if text.contains("hidden_hazards") or text.contains("haz.77") or text.contains("haz.5"):
		return _fail("the stage overview snapshot leaks hazard data")
	return {"ok": true}


# --- hazard_log and known_slowing (D-101, D-102). Corridor row 5, party starts col 12, walks east. ---

## `seen` false: blind party, every hazard is missed. `seen` true: pinned look, hazards can be noticed.
## `no_stop` switches the D-18 approach stop off, so the walk goes past a known hazard.
static func _walk(hazards: Array, pockets: Array, seen: bool, burn_stops: bool = true, no_stop: bool = false) -> Dictionary:
	var runtime := TraversalModelTests._make_runtime("directive.scout_carefully" if seen else "directive.seek_signs")
	var cfg: Dictionary = runtime.config_service._balance["data"]["stages"]["hazards"]
	if seen:
		StageHazardRevealTests.pin_look(cfg)
	else:
		cfg["look"]["max_notice_share"] = 0.0
	cfg["burning_ends_advance"] = burn_stops
	if no_stop:
		cfg["stop"] = {"pause_trigger": 0.0}
	runtime.flow_ctx.save_data["sanctum"] = StageHazardEffectsTests._roster(0, 70)
	if no_stop:
		var profile: Dictionary = runtime.config_service._balance["data"]["stages"]["party_stance"]["directive_profile"]["directive.scout_carefully"]
		profile["commitment_fraction"] = 1.0
	runtime.flow_ctx.config_service = runtime.config_service
	var cells: Array = []
	for c in 30:
		cells.append([c, 5])
	cells.append_array(pockets)
	var terrain := {"bounds": {"w": 30, "h": 11}, "plateaus": [{"col": 0, "row": 0, "w": 30, "h": 11, "cells": cells}], "bridges": [], "islands": []}
	TraversalModelTests._inject_stage_with_terrain(runtime, terrain, [], {"col": 12, "row": 5}, 900, 0)
	var em := StageHazardRevealTests._em(runtime)
	var explored: Dictionary = {}
	for cell: Array in cells:
		if cell[0] < 17:
			explored["%d,%d" % [cell[0], cell[1]]] = true
	em["explored_cells"] = explored
	em["hidden_hazards"] = hazards.duplicate(true)
	TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 1)
	return {"runtime": runtime, "why": _snap(runtime)["data"]["travel_why"], "data": _snap(runtime)["data"]}


static func _hz(id: String, type: String, col: int, row: int) -> Dictionary:
	return StageHazardEffectsTests._hz(id, type, col, row)


static func _t_log_missed_by_type() -> Dictionary:
	var want := {"unstable": "missed_triggered", "binding": "missed_binding", "burning": "missed_burning"}
	for type in want:
		var w := _walk([_hz("haz.0", type, 14, 5)], [[14, 6]], false)
		var why: Dictionary = w["why"]
		if why["hazard_log"] != want[type]:
			return _fail("%s: want %s, got %s (beats %s)" % [type, want[type], why["hazard_log"], w["data"]["hazard_beats"]])
	return {"ok": true}


## Two burning cells in one Advance (the stop is off): the second has a missed beat and no damage.
static func _t_log_burning_note() -> Dictionary:
	var w := _walk([_hz("haz.0", "burning", 14, 5), _hz("haz.1", "burning", 15, 5)], [], false, false)
	var beats: Array = w["data"]["hazard_beats"]
	if beats.size() != 2 or beats[1]["mode"] != "missed" or (w["data"]["hazard_damage"] as Array).is_empty():
		return _fail("fixture: want two missed beats and a burn; beats %s damage %s" % [beats, w["data"]["hazard_damage"]])
	var damage_cell: Dictionary = (w["data"]["hazard_damage"] as Array)[0]
	if int(damage_cell["col"]) != 14:
		return _fail("fixture: the burn must sit on the first cell; got %s" % str(damage_cell))
	# The burn row sits on the FIRST cell, so only the first beat may give the token; the second must not.
	var snap_why := StageStopPolicy.hazard_log([beats[1]], [], "burned", w["data"]["hazard_damage"])
	if snap_why != "":
		return _fail("a burning beat without damage on its cell gave %s" % snap_why)
	if StageStopPolicy.hazard_log([beats[0]], [], "", w["data"]["hazard_damage"]) != "":
		return _fail("a burning beat gave a token without the burned note")
	if w["why"]["hazard_log"] != "missed_burning":
		return _fail("the first burning cell was missed and burned; got %s" % w["why"]["hazard_log"])
	return {"ok": true}


## D-107, D-108 on the production path. Hazard on a pocket cell beside the corridor, noticed at the origin lift, never entered. The approach-stop case uses pocket (14,6).
## Approach stop: held up at (13,5), one cell from it, so no token and the slowing line shows. No stop: the walk passes it, so a token.
## Distance 2 (pocket (14,7), corridor row 5): no ring cell, no token.
static func _t_log_avoided() -> Dictionary:
	var near := _walk([_hz("haz.0", "burning", 14, 6)], [[14, 6]], true)
	var path: Array = near["data"]["traveled_path"]
	var beats: Array = near["data"]["hazard_beats"]
	if beats.size() != 1 or beats[0]["mode"] != "noticed" or str(path) != str([{"col": 13, "row": 5}]):
		return _fail("fixture near: want one noticed beat and path [13,5]; got %s / %s" % [beats, path])
	if near["why"]["hazard_log"] != "" or near["why"]["known_slowing"] != true:
		return _fail("an approach stop beside the hazard must give no token and a slowing row; got %s" % str(near["why"]))
	var passed := _walk([_hz("haz.0", "burning", 13, 6)], [[13, 6]], true, true, true)
	var p_path: Array = passed["data"]["traveled_path"]
	var p_beats: Array = passed["data"]["hazard_beats"]
	if p_beats.size() != 1 or p_beats[0]["mode"] != "noticed" or p_path.size() != 3 or p_path.any(func(c: Dictionary) -> bool: return c["col"] == 13 and c["row"] == 6):
		return _fail("fixture passed: want one noticed beat and a long path off the hazard; got %s / %s / %s" % [p_beats, p_path, passed["data"]["stop"]])
	if passed["why"]["hazard_log"] != "noticed_avoided" or passed["why"]["known_slowing"] != false:
		return _fail("a passed hazard must give noticed_avoided; got %s" % str(passed["why"]))
	var far := _walk([_hz("haz.0", "burning", 14, 7)], [[14, 7]], true, true, true)
	var far_beats: Array = far["data"]["hazard_beats"]
	if far_beats.size() != 1 or far_beats[0]["mode"] != "noticed" or (far["data"]["traveled_path"] as Array).size() != 3:
		return _fail("fixture far: want one noticed beat and a long path; got %s / %s" % [far_beats, far["data"]["traveled_path"]])
	if far["why"]["hazard_log"] != "":
		return _fail("a hazard 2 away from every path cell must give no token; got %s" % far["why"]["hazard_log"])
	return {"ok": true}


static func _pc(col: int, row: int) -> Dictionary:
	return {"col": col, "row": row}


static func _nb(col: int, row: int, step: int, echo: String = "") -> Dictionary:
	return {"col": col, "row": row, "type": "unstable", "step_index": step, "mode": "noticed", "echo_id": echo, "trapped": false}


## The pass rule on plain data (D-108: a later cell must leave the ring). Mutations: (a) loop start at step_index instead of step_index - 1; (c) first qualifying beat instead of last.
static func _t_log_pass_pure() -> Dictionary:
	var h := _nb(10, 10, 0)
	var cases := [
		["stopped beside it (last cell is the first ring cell)", [h], [_pc(8, 10), _pc(9, 10)], ""],
		["passed along it", [h], [_pc(8, 10), _pc(9, 10), _pc(10, 9), _pc(11, 10), _pc(12, 10)], "noticed_avoided"],
		["left the ring after one ring cell", [h], [_pc(9, 10), _pc(12, 10)], "noticed_avoided"],
		["two ring cells, stopped on the second (D-108)", [h], [_pc(9, 10), _pc(9, 9)], ""],
		["two ring cells, then left the ring", [h], [_pc(9, 10), _pc(9, 9), _pc(9, 8)], "noticed_avoided"],
		["skirted at distance 2", [h], [_pc(8, 8), _pc(9, 8), _pc(10, 8), _pc(11, 8)], ""],
		["entered", [h], [_pc(9, 10), _pc(10, 10), _pc(11, 10)], ""],
		["entered after the ring", [h], [_pc(9, 10), _pc(11, 10), _pc(10, 10)], ""],
		["no path", [h], [], ""],
		# Step 2 reads path[1]. The ring cell is index 1 only; a loop that starts at index 2 misses it.
		["beat at step 2, ring cell is its own step", [_nb(10, 10, 2)], [_pc(5, 5), _pc(9, 10), _pc(15, 15)], "noticed_avoided"],
		# A ring cell walked BEFORE the beat does not count, even with a later ring cell.
		["ring cell before the beat step only", [_nb(10, 10, 3)], [_pc(9, 10), _pc(5, 5), _pc(15, 15), _pc(20, 20)], ""],
	]
	for c in cases:
		var got := StageStopPolicy.hazard_log(c[1], c[2], "", [])
		if got != c[3]:
			return _fail("%s: want '%s', got '%s'" % [c[0], c[3], got])
	var two := [_nb(10, 10, 0, "e_a"), _nb(20, 20, 0, "e_b")]
	var path := [_pc(9, 10), _pc(11, 10), _pc(19, 20), _pc(21, 20), _pc(23, 20)]
	if StageStopPolicy.avoided_beat(two, path).get("echo_id", "") != "e_b":
		return _fail("with two passed hazards the LAST noticed beat must be the avoided one; got %s" % str(StageStopPolicy.avoided_beat(two, path)))
	if StageStopPolicy.avoided_beat(two, [_pc(9, 10), _pc(11, 10), _pc(13, 10)]).get("echo_id", "") != "e_a":
		return _fail("only the first hazard was passed: it must be the avoided one")
	return {"ok": true}


## Chained slip: an unstable cell then a binding cell, both missed. The LATER beat names the log row. Mutation: loop earliest first.
static func _t_log_chained() -> Dictionary:
	var unstable := {"col": 5, "row": 5, "type": "unstable", "step_index": 1, "mode": "missed", "echo_id": "", "trapped": false}
	var binding := {"col": 6, "row": 5, "type": "binding", "step_index": 2, "mode": "missed", "echo_id": "", "trapped": false}
	if StageStopPolicy.hazard_log([unstable, binding], [], "", []) != "missed_binding":
		return _fail("unstable then binding must give missed_binding")
	if StageStopPolicy.hazard_log([binding, unstable], [], "", []) != "missed_triggered":
		return _fail("binding then unstable must give missed_triggered")
	return {"ok": true}


static func _t_log_entered_silent() -> Dictionary:
	var w := _walk([_hz("haz.0", "burning", 13, 5)], [], true)
	var beats: Array = w["data"]["hazard_beats"]
	if beats.size() != 1 or beats[0]["mode"] != "noticed" or w["why"]["hazard_note"] != "burned":
		return _fail("fixture: want a noticed beat and a burn on it; got %s / %s" % [beats, w["why"]])
	if w["why"]["hazard_log"] != "":
		return _fail("a noticed hazard that was entered must be silent; got %s" % w["why"]["hazard_log"])
	return {"ok": true}


static func _t_log_default() -> Dictionary:
	var runtime := _runtime()
	var why: Dictionary = _snap(runtime)["data"]["travel_why"]
	if why["hazard_log"] != "" or why["known_slowing"] != false:
		return _fail("defaults must be empty and false; got %s" % str(why))
	var plain := _walk([], [], true)
	if plain["why"]["hazard_log"] != "":
		return _fail("an Advance with no hazard must give no token; got %s" % plain["why"]["hazard_log"])
	return {"ok": true}


## Production path, D-108. Hazard pocket (15,6), ring cols 14..16 rows 5..7. No approach stop: the path is (13,5), (14,5), (15,5).
## Two ring cells (14,5) and (15,5), and the walk ends on the second. No token, no echo id.
static func _t_log_ring_stop() -> Dictionary:
	var w := _walk([_hz("haz.0", "burning", 15, 6)], [[15, 6]], true, true, true)
	var path: Array = w["data"]["traveled_path"]
	var beats: Array = w["data"]["hazard_beats"]
	if beats.size() != 1 or beats[0]["mode"] != "noticed" or str(path) != str([_pc(13, 5), _pc(14, 5), _pc(15, 5)]):
		return _fail("fixture: want one noticed beat and path (13,5) (14,5) (15,5); got %s / %s" % [beats, path])
	if w["why"]["hazard_log"] != "" or w["why"]["hazard_log_echo_id"] != "":
		return _fail("a stop on the second ring cell must give no token; got %s" % str(w["why"]))
	return {"ok": true}


## The key names the Echo of the beat `avoided_beat` picks. Pure part: two beats by two Echoes, the LAST qualifying one wins.
## Production part: the walk that passes a hazard gives the id of its noticed beat.
static func _t_echo_id_matches() -> Dictionary:
	var two := [_nb(10, 10, 0, "e_a"), _nb(20, 20, 0, "e_b")]
	var path := [_pc(9, 10), _pc(13, 10), _pc(19, 20), _pc(23, 20)]
	var picked := str(StageStopPolicy.avoided_beat(two, path).get("echo_id", ""))
	if picked != "e_b":
		return _fail("pure: the last qualifying beat must win; got '%s'" % picked)
	var w := _walk([_hz("haz.0", "burning", 13, 6)], [[13, 6]], true, true, true)
	var beats: Array = w["data"]["hazard_beats"]
	if w["why"]["hazard_log"] != "noticed_avoided" or beats.size() != 1 or str(beats[0]["echo_id"]) == "":
		return _fail("fixture: want a passed hazard noticed by an Echo; got %s / %s" % [beats, w["why"]])
	if w["why"]["hazard_log_echo_id"] != beats[0]["echo_id"]:
		return _fail("hazard_log_echo_id must be the beat's echo_id '%s'; got '%s'" % [beats[0]["echo_id"], w["why"]["hazard_log_echo_id"]])
	return {"ok": true}


## "" in every state without the token: default, missed, approach stop, entered, passed at distance 2.
## A missed beat beside a passed noticed beat gives the missed token and "" (the key follows the token, not the beat).
static func _t_echo_id_empty() -> Dictionary:
	var runtime := _runtime()
	if _snap(runtime)["data"]["travel_why"]["hazard_log_echo_id"] != "":
		return _fail("default must be empty")
	var cases := {
		"missed": _walk([_hz("haz.0", "binding", 14, 5)], [[14, 6]], false),
		"approach stop": _walk([_hz("haz.0", "burning", 14, 6)], [[14, 6]], true),
		"entered": _walk([_hz("haz.0", "burning", 13, 5)], [], true),
		"distance 2": _walk([_hz("haz.0", "burning", 14, 7)], [[14, 7]], true, true, true),
	}
	for name in cases:
		var why: Dictionary = cases[name]["why"]
		if why["hazard_log_echo_id"] != "" or why["hazard_log"] == "noticed_avoided":
			return _fail("%s: want empty echo id; got %s" % [name, str(why)])
	var w := _walk([_hz("haz.0", "burning", 13, 6)], [[13, 6]], true, true, true)
	var em := StageHazardRevealTests._em(w["runtime"])
	var beats: Array = (em["hazard_beats"] as Array).duplicate(true)
	beats.append({"col": 99, "row": 99, "type": "binding", "step_index": 2, "mode": "missed", "echo_id": "", "trapped": false})
	em["hazard_beats"] = beats
	var why2: Dictionary = _snap(w["runtime"])["data"]["travel_why"]
	if why2["hazard_log"] != "missed_binding" or why2["hazard_log_echo_id"] != "":
		return _fail("a missed token must give an empty echo id; got %s" % str(why2))
	return {"ok": true}


static func _t_slowing() -> Dictionary:
	var w := _walk([_hz("haz.0", "burning", 14, 6)], [[14, 6]], true)
	if w["data"]["stop"]["kind"] != "held_up" or w["why"]["hazard_note"] != "" or w["why"]["known_slowing"] != true:
		return _fail("the approach stop must be known_slowing; got %s / %s" % [w["data"]["stop"], w["why"]])
	var runtime: FlowRuntime = w["runtime"]
	var em := StageHazardRevealTests._em(runtime)
	em["travel_why"] = {"hazard_note": "burned"}
	if _snap(runtime)["data"]["travel_why"]["known_slowing"] != false:
		return _fail("a held_up stop with an effect note must not be known_slowing")
	for kind in ["arrived_at", "capacity_spent", "interrupted", "spotted_ahead", "paused_to_read", "no_route", ""]:
		em["last_stop"] = {"kind": kind, "col": 1, "row": 1, "echo_id": ""}
		em["travel_why"] = {}
		if _snap(runtime)["data"]["travel_why"]["known_slowing"] != false:
			return _fail("stop kind %s must not be known_slowing" % kind)
	return {"ok": true}


static func _t_why_keys() -> Dictionary:
	var keys: Array = StageStopPolicy.WHY_SLOTS + ["hazard_log", "known_slowing", "hazard_log_echo_id"]
	var runtime := _runtime()
	var em := StageHazardRevealTests._em(runtime)
	for why_in in [{}, {"hazard_log": "missed_binding", "known_slowing": true, "hazard_log_echo_id": "e_x"}, {"cause": "echo"}]:
		em["travel_why"] = why_in
		var why: Dictionary = _snap(runtime)["data"]["travel_why"]
		if why.keys() != keys or not (why["hazard_log"] is String) or not (why["known_slowing"] is bool) or not (why["hazard_log_echo_id"] is String):
			return _fail("travel_why keys or types wrong for %s: %s" % [str(why_in), str(why)])
		if why["hazard_log"] != "" or why["known_slowing"] != false or why["hazard_log_echo_id"] != "":
			return _fail("a stored hazard_log, known_slowing or hazard_log_echo_id must not be read back: %s" % str(why))
	if not StageStopPolicy.HAZARD_LOGS.has(_walk([_hz("haz.0", "binding", 14, 5)], [[14, 6]], false)["why"]["hazard_log"]):
		return _fail("a token must come from HAZARD_LOGS")
	return {"ok": true}
