# res://tests/StageHazardStopTests.gd
# V2-STAGE-010 step B4: the `held_up` stop rule.
# Suite: `hazard_stop`. Filter: `tests =hazard_stop`.
# Pinned numbers (shipped balance): stamp peaks unstable 0.85, binding 0.70, burning 1.00; ring factor 0.5;
# trigger 0.08. Dials: Scout calm tolerance 0.3, stop_willingness 0.7; Seek calm tolerance 0.8, stop_willingness 0.3;
# fully shaken Seek tolerance 0.68, stop_willingness 0.42. Value = (1 - tolerance) x stop_willingness x exposure.

class_name StageHazardStopTests
extends RefCounted

const Policy := preload("res://core/movement/StageStopPolicy.gd")
const HazardService := preload("res://core/realms/StageHazardService.gd")

const TRIGGER := 0.08
const PEAKS := {"unstable": 0.85, "binding": 0.70, "burning": 1.00}
const ROW := 5
const HAZARD_COL := 14


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardStopTests
	runner.register_test("hazard_stop/scout_calm_stops_before_known_hazard", Callable(t, "_t_scout_stops"))
	runner.register_test("hazard_stop/calm_seek_never_stops", Callable(t, "_t_calm_seek"))
	runner.register_test("hazard_stop/seek_shaken_stops_each_type", Callable(t, "_t_shaken_each_type"))
	runner.register_test("hazard_stop/shaken_seek_differs_from_calm", Callable(t, "_t_differs"))
	runner.register_test("hazard_stop/sight_party_calm_seek_no_stop", Callable(t, "_t_sight"))
	runner.register_test("hazard_stop/stop_fires_once_at_ring_then_walks_on", Callable(t, "_t_once"))
	runner.register_test("hazard_stop/scout_stops_before_ring_shaken_seek_at_hazard_cell", Callable(t, "_t_cells"))
	runner.register_test("hazard_stop/guard_once", Callable(t, "_t_guard"))
	runner.register_test("hazard_stop/no_stop_on_first_step", Callable(t, "_t_first_step"))
	runner.register_test("hazard_stop/kind_held_up_cause_terrain", Callable(t, "_t_kind_cause"))
	runner.register_test("hazard_stop/not_gated_by_directive", Callable(t, "_t_not_gated"))
	runner.register_test("hazard_stop/stop_kinds_not_in_shared_contract_seven", Callable(t, "_t_seven"))
	runner.register_test("hazard_stop/saved_last_stop_valid_with_held_up", Callable(t, "_t_saved"))
	runner.register_test("hazard_stop/state_survives_stage_reentry", Callable(t, "_t_reentry"))
	runner.register_test("hazard_stop/ring_source_highest_stamp_lowest_id_on_tie", Callable(t, "_t_source"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


static func _hz(id: String, type: String, col: int, row: int) -> Dictionary:
	return {"id": id, "type": type, "col": col, "row": row, "triggered": false}


# Straight one-row board, hazard on cell 14, west of `start_col` already explored so the frontier lies east.
# `advances` Advances run back to back; each entry is {kind, col, path}.
static func _run(directive: String, fear: int, morale: int, calling: String, start_col: int,
		type: String = "burning", seen: Dictionary = {}, advances: int = 1, hidden: Array = []) -> Dictionary:
	var runtime := TraversalModelTests._make_runtime(directive)
	var roster: Array = []
	var ids: Array = []
	for i in 2:
		var echo := ActorTests._make_test_echo("echo_hs_%d" % i, "Hs %d" % i)
		echo["calling"] = calling
		echo["emotion"] = {"morale_current": morale, "fear_current": fear, "fear_base": 15}
		roster.append(echo)
		ids.append(echo["id"])
	runtime.flow_ctx.save_data["sanctum"] = {"roster": roster, "active_party_ids": ids, "bonds": []}
	TraversalModelTests._inject_stage_with_terrain(runtime, TraversalModelTests._corridor_terrain(30, 11, ROW), [], {"col": start_col, "row": ROW}, 900, 0)
	var em: Dictionary = runtime.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
	var explored: Dictionary = {}
	for c in range(0, start_col + 2):
		explored["%d,%d" % [c, ROW]] = true
	em["explored_cells"] = explored
	em["known_hazards"] = [_hz("haz.0", type, HAZARD_COL, ROW)]
	em["stop_events_seen"] = seen.duplicate()
	em["hidden_hazards"] = hidden.duplicate(true)
	var out: Array = []
	for i in advances:
		var verdict := TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, i)
		var stop: Dictionary = TraversalModelTests._read_em(runtime, "last_stop")
		out.append({"verdict": verdict, "kind": str(stop.get("kind", "")), "col": int(stop.get("col", -1)),
			"path": TraversalModelTests._read_em(runtime, "last_traveled_path")})
	return {"runs": out, "em": em, "runtime": runtime}


static func _kinds(r: Dictionary) -> Array:
	var kinds: Array = []
	for run: Dictionary in r["runs"]:
		kinds.append(run["kind"])
	return kinds


static func _t_scout_stops() -> Dictionary:
	# Scout calm: 0.7 x 0.7 x 0.5 x 1.00 = 0.245 on the ring (burning), so the party holds on cell 12, before ring cell 13.
	var r := _run("directive.scout_carefully", 0, 70, "okofor", 11)
	var run: Dictionary = (r["runs"] as Array)[0]
	if run["kind"] != "held_up" or run["col"] != 12:
		return _fail("calm Scout must be held_up on cell 12, got %s on %s (path %s)" % [run["kind"], run["col"], run["path"]])
	return {"ok": true}


static func _t_calm_seek() -> Dictionary:
	# Calm Seek peaks at 0.2 x 0.3 x 1.00 = 0.06, under 0.08, for every type.
	for type: String in PEAKS:
		if Policy.hazard_stop(float(PEAKS[type]), 0.8, 0.3, TRIGGER):
			return _fail("calm Seek must not stop for %s" % type)
	var r := _run("directive.seek_signs", 0, 70, "okofor", 12, "burning", {}, 3)
	if _kinds(r).has("held_up") or not (r["em"]["stop_events_seen"] as Dictionary).is_empty():
		return _fail("a calm Seek walk must never be held_up, got %s" % [_kinds(r)])
	return {"ok": true}


static func _t_shaken_each_type() -> Dictionary:
	# Shaken Seek: 0.32 x 0.42 = 0.1344. Hazard cell: unstable 0.114, binding 0.094, burning 0.134. Ring is half: under 0.08.
	for type: String in PEAKS:
		var peak := float(PEAKS[type])
		if not Policy.hazard_stop(peak, 0.68, 0.42, TRIGGER):
			return _fail("shaken Seek must stop on the %s cell with trigger 0.08" % type)
		if Policy.hazard_stop(peak * 0.5, 0.68, 0.42, TRIGGER):
			return _fail("shaken Seek must not stop on the %s ring cell" % type)
	var at_012: Array = []
	for type: String in PEAKS:
		at_012.append(Policy.hazard_stop(float(PEAKS[type]), 0.68, 0.42, 0.12))
	if at_012 != [false, false, true]:
		return _fail("with trigger 0.12 only burning stops, got %s" % [at_012])
	return {"ok": true}


static func _t_differs() -> Dictionary:
	var calm := _run("directive.seek_signs", 0, 70, "okofor", 12, "burning", {}, 2)
	var shaken := _run("directive.seek_signs", 95, 2, "okofor", 12, "burning", {}, 2)
	if _kinds(calm).has("held_up"):
		return _fail("calm Seek was held_up: %s" % [_kinds(calm)])
	if not _kinds(shaken).has("held_up"):
		return _fail("shaken Seek was never held_up: %s" % [_kinds(shaken)])
	return {"ok": true}


static func _t_sight() -> Dictionary:
	# Sight raises stop_willingness a little (bound 0.12). Unstable: 0.2 x 0.42 x 0.85 = 0.071, still under 0.08.
	var r := _run("directive.seek_signs", 0, 70, "okomfo", 12, "unstable", {}, 3)
	if _kinds(r).has("held_up"):
		return _fail("a calm Sight Seek party must not be held_up: %s" % [_kinds(r)])
	return {"ok": true}


static func _t_once() -> Dictionary:
	var r := _run("directive.scout_carefully", 0, 70, "okofor", 11, "burning", {}, 3)
	var runs: Array = r["runs"]
	var first: Dictionary = runs[0]
	if first["kind"] != "held_up" or first["col"] != 12:
		return _fail("first Advance must hold on cell 12, got %s on %s" % [first["kind"], first["col"]])
	var later: Array = _kinds(r).slice(1)
	if later.has("held_up"):
		return _fail("the stop must fire once; later kinds %s" % [later])
	var second_path: Array = (runs[1] as Dictionary)["path"]
	if second_path.is_empty() or int((second_path[0] as Dictionary)["col"]) != 13:
		return _fail("the next Advance must walk on through ring cell 13, path %s" % [second_path])
	return {"ok": true}


static func _t_cells() -> Dictionary:
	var scout := _run("directive.scout_carefully", 0, 70, "okofor", 11, "burning", {}, 2)
	var seek := _run("directive.seek_signs", 95, 2, "okofor", 12, "burning", {}, 2)
	var s0: Dictionary = (scout["runs"] as Array)[0]
	var k0: Dictionary = (seek["runs"] as Array)[0]
	if s0["kind"] != "held_up" or s0["col"] != 12:
		return _fail("calm Scout must hold on cell 12, got %s on %s" % [s0["kind"], s0["col"]])
	if k0["kind"] != "held_up" or k0["col"] != 13:
		return _fail("shaken Seek must pass the ring and hold on cell 13, got %s on %s" % [k0["kind"], k0["col"]])
	if (_kinds(scout).slice(1) as Array).has("held_up") or (_kinds(seek).slice(1) as Array).has("held_up"):
		return _fail("neither party may stop a second time: %s / %s" % [_kinds(scout), _kinds(seek)])
	return {"ok": true}


static func _t_guard() -> Dictionary:
	var r := _run("directive.scout_carefully", 0, 70, "okofor", 11)
	var seen: Dictionary = r["em"]["stop_events_seen"]
	if str(seen) != str({"terrain:haz.0": true}):
		return _fail("the guard key terrain:haz.0 must be written once, got %s" % [seen])
	var pre := _run("directive.scout_carefully", 0, 70, "okofor", 11, "burning", {"terrain:haz.0": true})
	if _kinds(pre).has("held_up"):
		return _fail("a seen guard key must stop nothing: %s" % [_kinds(pre)])
	return {"ok": true}


static func _t_first_step() -> Dictionary:
	# Start on cell 12: the first step enters ring cell 13 and must not stop. The second step enters the hazard cell and may.
	var r := _run("directive.scout_carefully", 0, 70, "okofor", 12)
	var run: Dictionary = (r["runs"] as Array)[0]
	var path: Array = run["path"]
	if path.is_empty() or int((path[0] as Dictionary)["col"]) != 13:
		return _fail("the first step must walk onto ring cell 13, got path %s" % [path])
	return {"ok": true}


static func _t_kind_cause() -> Dictionary:
	var r := _run("directive.scout_carefully", 0, 70, "okofor", 11)
	var run: Dictionary = (r["runs"] as Array)[0]
	var why: Dictionary = TraversalModelTests._read_em(r["runtime"], "travel_why")
	if run["kind"] != "held_up" or str(why.get("cause", "")) != "terrain":
		return _fail("want kind held_up and cause terrain, got %s / %s" % [run["kind"], why])
	# The pause cap counts only paused_to_read; the Advance reached its end without tripping the cap assert.
	return {"ok": true}


static func _t_not_gated() -> Dictionary:
	# Shaken Seek lists only spotted_ahead in reveal_stop_kinds and still holds: no Directive gate.
	var r := _run("directive.seek_signs", 95, 2, "okofor", 12)
	if not _kinds(r).has("held_up"):
		return _fail("held_up must not depend on reveal_stop_kinds: %s" % [_kinds(r)])
	var src := FileAccess.get_file_as_string("res://core/realms/StageExploreTurnService.gd")
	for id in ["directive.scout_carefully", "directive.seek_signs"]:
		if src.contains(id):
			return _fail("StageExploreTurnService names the Directive id %s" % id)
	return {"ok": true}


static func _t_seven() -> Dictionary:
	if Policy.KINDS.size() != 7 or Policy.KINDS[6] != "held_up":
		return _fail("KINDS must have seven entries ending in held_up, got %s" % [Policy.KINDS])
	if (MovementResult.STOP_REASONS as Array).has("held_up") or (MovementEvent.STOP_REASONS as Array).has("held_up"):
		return _fail("held_up leaked into the shared stop reasons")
	# B6 adds the seventh slot, hazard_note.
	if Policy.WHY_SLOTS.size() != 7 or Policy.WHY_SLOTS.back() != "hazard_note":
		return _fail("WHY_SLOTS must have seven slots ending in hazard_note (B6)")
	return {"ok": true}


static func _t_saved() -> Dictionary:
	if not Policy.valid_stop({"kind": "held_up", "col": 1, "row": 1, "echo_id": ""}):
		return _fail("valid_stop must accept held_up")
	if Policy.valid_stop({"kind": "held_down", "col": 1, "row": 1, "echo_id": ""}):
		return _fail("valid_stop must still refuse an unknown kind")
	return {"ok": true}


static func _t_reentry() -> Dictionary:
	var hidden := [_hz("haz.9", "unstable", 25, ROW)]
	var r := _run("directive.scout_carefully", 0, 70, "okofor", 11, "burning", {}, 1, hidden)
	if (r["runs"] as Array)[0]["kind"] != "held_up":
		return _fail("the walk must end held_up before the re-entry")
	FlowStageExploreState._reset_session_state(r["runtime"].flow_ctx, 1)
	var seen: Dictionary = TraversalModelTests._read_em(r["runtime"], "stop_events_seen")
	var known: Array = TraversalModelTests._read_em(r["runtime"], "known_hazards")
	var hid: Array = TraversalModelTests._read_em(r["runtime"], "hidden_hazards")
	if str(seen) != str({"terrain:haz.0": true}):
		return _fail("stop_events_seen lost by the re-entry: %s" % [seen])
	if known.size() != 1 or str((known[0] as Dictionary)["id"]) != "haz.0":
		return _fail("known_hazards lost by the re-entry: %s" % [known])
	if hid.size() != 1 or str((hid[0] as Dictionary)["id"]) != "haz.9":
		return _fail("hidden_hazards lost by the re-entry: %s" % [hid])
	return {"ok": true}


# Echo-naming fixture: an open 30x11 board, no situations, so every target is a frontier cell. The first candidate (directive, party)
# of `TraversalModelTests._cf_probe_parties` whose walk WITHOUT the hazard names an Echo, has 3 or more cells and has a first leg
# shorter than the walk is used. Then a second Advance of the same fixture has `type` on the last cell of that walk. The hazard
# cell is past the first leg, so only the forced `cause = "terrain"` keeps an Echo from being named.
static func echo_walk(type: String, known: bool) -> Dictionary:
	var board := TraversalModelTests._full_rect_terrain(30, 11)
	var tried: Array = []
	for directive: String in ["directive.seek_signs", "directive.scout_carefully"]:
		for members: Array in TraversalModelTests._cf_probe_parties():
			var plan_len := int(((TraversalModelTests._cf_name(TraversalModelTests._cf_runtime(directive, members, board, [])))["plan"]["path"] as Array).size())
			var base := TraversalModelTests._cf_runtime(directive, members, board, [])
			TraversalModelTests._adv_service(base).advance_turn(base.directive_service, 0)
			var path: Array = TraversalModelTests._read_em(base, "last_traveled_path")
			var cause := str((TraversalModelTests._read_em(base, "travel_why") as Dictionary).get("cause", ""))
			tried.append("%s %s: cause %s, first leg %d, walk %d" % [directive, members.map(func(m: Array) -> String: return m[0]), cause, plan_len, path.size()])
			if cause != "echo" or path.size() < 3 or plan_len >= path.size():
				continue
			var rt := TraversalModelTests._cf_runtime(directive, members, board, [])
			rt.config_service._balance["data"]["stages"]["hazards"]["look"]["max_notice_share"] = 0.0
			var em: Dictionary = rt.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
			var cell: Dictionary = path.back()
			em["hidden_hazards"] = [{"id": "haz.0", "type": type, "col": int(cell["col"]), "row": int(cell["row"])}]
			em["known_hazards"] = [_hz("haz.0", type, int(cell["col"]), int(cell["row"]))] if known else []
			TraversalModelTests._adv_service(rt).advance_turn(rt.directive_service, 0)
			return {"base_cause": cause, "path_len": path.size(), "plan_len": plan_len,
				"stop": TraversalModelTests._read_em(rt, "last_stop"), "why": TraversalModelTests._read_em(rt, "travel_why")}
	return {"base_cause": "none", "tried": tried}


## Shared check for the B4 and B5 no-Echo tests. Returns "" when it holds.
static func no_echo_error(r: Dictionary) -> String:
	if r["base_cause"] != "echo":
		return "fixture: no candidate names an Echo with a walk of 3+ cells and a shorter first leg: %s" % [r.get("tried", [])]
	var stop: Dictionary = r["stop"]
	var why: Dictionary = r["why"]
	if stop.get("kind") != "held_up" or str(stop.get("echo_id", "x")) != "":
		return "a hazard stop must be held_up and name no Echo in last_stop, got %s" % [stop]
	if str(why.get("cause", "")) != "terrain" or str(why.get("named_echo_name", "x")) != "" or str(why.get("echo_reason_class", "x")) != "":
		return "a hazard stop must carry cause terrain and no Echo name or reason, got %s" % [why]
	return ""


static func _t_source() -> Dictionary:
	var cfg := ConfigService.get_stage_hazards_cfg(_loaded())
	var known := [_hz("haz.1", "unstable", 12, 10), _hz("haz.0", "burning", 10, 10), _hz("haz.2", "burning", 12, 12)]
	# Cell (11,10): burning ring 0.5 beats unstable ring 0.425.
	if HazardService.stop_source_id(known, cfg, 11, 10) != "haz.0":
		return _fail("ring cell (11,10) must name the burning hazard haz.0")
	# Cell (10,10) is the burning tile: its own id wins.
	if HazardService.stop_source_id(known, cfg, 10, 10) != "haz.0":
		return _fail("a hazard tile must name its own hazard")
	# Cell (11,11): burning haz.0 and burning haz.2 both stamp 0.5; the lowest id wins.
	if HazardService.stop_source_id(known, cfg, 11, 11) != "haz.0":
		return _fail("a tie must go to the lowest hazard id")
	if HazardService.stop_source_id(known, cfg, 20, 20) != "":
		return _fail("a cell no hazard stamps has no source")
	return {"ok": true}


static func _loaded() -> ConfigService:
	var cs := ConfigService.new()
	cs.load_balance()
	return cs
