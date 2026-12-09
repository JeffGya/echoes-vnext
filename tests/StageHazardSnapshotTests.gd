# res://tests/StageHazardSnapshotTests.gd
# V2-STAGE-010 step B6: known_hazards, hazard_beats and travel_why.hazard_note in the stage snapshot.
# Suite: `hazard_snap`. Filter: `tests =hazard_snap`. Expected values are pinned literals.

class_name StageHazardSnapshotTests
extends RefCounted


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
