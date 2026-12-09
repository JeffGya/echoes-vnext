# res://tests/StageHazardGuardTests.gd
# V2-STAGE-010 step B8: ten no-leak tests, the grep guards, the bark silence tests and the working-title guard.
# Suite: `hazard_guard` (shared with B1, B5 and B6). Filter: `tests =hazard_guard`.
# A sentinel hidden hazard is placed in a real stage; each place that must not show it is built and its JSON scanned.

class_name StageHazardGuardTests
extends RefCounted

const SENTINEL := "haz.sentinel_91357"
const WORKING_TITLE_MARKER := "WORKING TITLE (not approved by Jeff)"
const HAZARD_FILES := [
	"res://core/movement/StageHazardPerception.gd",
	"res://core/realms/StageHazardGeometry.gd",
	"res://core/realms/StageHazardPlacement.gd",
	"res://core/realms/StageHazardService.gd",
]
const HIDDEN_READERS := [
	"res://core/realms/StageHazardPlacement.gd",
	"res://core/realms/RealmGenerator.gd",
	"res://core/realms/StageExploreModel.gd",
	"res://core/state/flow/states/venture/FlowStageExploreState.gd",
	"res://core/realms/StageHazardService.gd",
]
const BARK_SLOTS := [
	"anchor_held_back", "anchor_missed", "anchor_noticed", "anchor_shaken",
	"edge_held_back", "edge_missed", "edge_noticed", "edge_shaken",
	"sight_held_back", "sight_missed", "sight_noticed", "sight_shaken",
]


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardGuardTests
	runner.register_test("hazard_guard/no_leak_stage_explore_snapshot", Callable(t, "_t_leak_explore"))
	runner.register_test("hazard_guard/no_leak_encounter_snapshots", Callable(t, "_t_leak_encounter"))
	runner.register_test("hazard_guard/no_leak_resolve_pickup_snapshots", Callable(t, "_t_leak_resolve_pickup"))
	runner.register_test("hazard_guard/no_leak_stop_why_bark", Callable(t, "_t_leak_stop_why_bark"))
	runner.register_test("hazard_guard/no_leak_encounter_approach", Callable(t, "_t_leak_approach"))
	runner.register_test("hazard_guard/no_leak_logger_data", Callable(t, "_t_leak_logger"))
	runner.register_test("hazard_guard/no_leak_movement_result", Callable(t, "_t_leak_result"))
	runner.register_test("hazard_guard/no_leak_terrain_dict", Callable(t, "_t_leak_terrain"))
	runner.register_test("hazard_guard/no_leak_save_json", Callable(t, "_t_leak_save"))
	runner.register_test("hazard_guard/only_service_reads_hidden", Callable(t, "_t_only_service"))
	runner.register_test("hazard_guard/no_directive_literal", Callable(t, "_t_no_directive"))
	runner.register_test("hazard_guard/placement_reads_level_facts_only", Callable(t, "_t_level_facts_only"))  # PROPOSED, D-72
	runner.register_test("hazard_guard/no_wallclock_or_unseeded_rng", Callable(t, "_t_no_rng"))
	runner.register_test("hazard_guard/no_tunable_literal", Callable(t, "_t_no_tunable"))
	runner.register_test("hazard_guard/no_working_title_marker_in_playtest_build", Callable(t, "_t_no_marker"))  # PROPOSED name, D-63
	runner.register_test("hazard_guard/bark_bank_has_twelve_empty_slots", Callable(t, "_t_bank_slots"))
	runner.register_test("hazard_guard/hazard_bark_silent_for_all_twelve_slots", Callable(t, "_t_bark_silent"))
	runner.register_test("hazard_guard/has_expression_line_false_when_missing", Callable(t, "_t_has_line"))
	runner.register_test("hazard_guard/has_expression_line_checks_exact_variation_entry", Callable(t, "_t_has_line_exact"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


# Hand check: no real stage is 4713 wide or 3817 high, so the col/row strings cannot come from a real cell.
# Mutation: log {type, col, row} of a hidden hazard in advance_turn -> the logger test, and any test that sees it, goes red.
const SENTINEL_TYPE := "sentinel_kind_91357"
const SENTINEL_COL := 4713
const SENTINEL_ROW := 3817


static func _sentinel_hazard() -> Dictionary:
	return StageHazardRevealTests._hz(SENTINEL, SENTINEL_TYPE, SENTINEL_COL, SENTINEL_ROW)


static func _leaks(text: String) -> bool:
	return text.contains(SENTINEL) or text.contains("hidden_hazards") or text.contains(SENTINEL_TYPE) \
		or text.contains('"col":%d' % SENTINEL_COL) or text.contains('"row":%d' % SENTINEL_ROW) \
		or text.contains("%d,%d" % [SENTINEL_COL, SENTINEL_ROW])


# The stage a hidden sentinel hazard sits in. Far from the party, so it stays hidden through one Advance.
static func _with_sentinel(runtime: FlowRuntime) -> Dictionary:
	var em := StageHazardRevealTests._em(runtime)
	em["hidden_hazards"] = [_sentinel_hazard()]
	return em


static func _advanced() -> Dictionary:
	var runtime := StageHazardSnapshotTests._runtime()
	var em := _with_sentinel(runtime)
	em["explored_cells"] = {"29,10": true}
	runtime.logger.set_level("debug")
	var svc := TraversalModelTests._adv_service(runtime)
	var verdict := svc.advance_turn(runtime.directive_service, 0)
	return {"runtime": runtime, "svc": svc, "verdict": verdict}


static func _t_leak_explore() -> Dictionary:
	var runtime := StageHazardSnapshotTests._runtime()
	_with_sentinel(runtime)
	var text := JSON.stringify(StageHazardSnapshotTests._snap(runtime))
	if _leaks(text):
		return _fail("the stage_explore snapshot leaks the sentinel hazard")
	return {"ok": true}


static func _t_leak_encounter() -> Dictionary:
	var env := StageHazardCombatTests._spawn({})
	if env.is_empty():
		return _fail("fixture: no encounter could be set up")
	var rt: FlowRuntime = env["runtime"]
	var em: Dictionary = RealmService.selected_stage(rt.flow_ctx).get("explore_map", {})
	em["hidden_hazards"] = [_sentinel_hazard()]
	StageHazardCombatTests._enter(rt)
	var ectx: EncounterContext = rt.flow_ctx.encounter_ctx
	if ectx == null:
		return _fail("fixture: no encounter context after setup")
	var text := JSON.stringify(EncounterSnapshotBuilder.build_round_snapshot(rt.flow_ctx, 1)) \
		+ JSON.stringify(ectx.terrain) + JSON.stringify(ectx.actors)
	if _leaks(text):
		return _fail("an encounter snapshot, its terrain or its actors leak the sentinel hazard")
	return {"ok": true}


static func _t_leak_resolve_pickup() -> Dictionary:
	var runtime := StageHazardSnapshotTests._runtime()
	_with_sentinel(runtime)
	var ctx: FlowContext = runtime.flow_ctx
	var text := JSON.stringify(VentureResolveSnapshotBuilder.build_scout_return_snapshot(ctx, 1)) \
		+ JSON.stringify(PickupSnapshotBuilder.build(ctx, 1)) + JSON.stringify(ResolveSnapshotBuilder.build(1, {}))
	if _leaks(text):
		return _fail("a resolve or pickup snapshot leaks the sentinel hazard")
	return {"ok": true}


static func _t_leak_stop_why_bark() -> Dictionary:
	var run := _advanced()
	if run["verdict"] != "advanced":
		return _fail("fixture: the Advance gave '%s'" % run["verdict"])
	var em := StageHazardRevealTests._em(run["runtime"])
	var text := JSON.stringify(em.get("last_stop", {})) + JSON.stringify(em.get("travel_why", {})) + JSON.stringify(em.get("travel_bark", {}))
	if text == "{}{}{}" or _leaks(text):
		return _fail("last_stop, travel_why or travel_bark is empty or leaks the sentinel: %s" % text)
	return {"ok": true}


static func _t_leak_approach() -> Dictionary:
	var bak: Dictionary = ConversationRepairTests._capture_save()
	var env: Dictionary = DirectiveCharacterizationTests._make_env(DirectiveCharacterizationTests.SEEK, "combat")
	var runtime: FlowRuntime = env["runtime"]
	var em_v: Variant = RealmService.selected_stage(runtime.flow_ctx).get("explore_map", null)
	var err := ""
	if not em_v is Dictionary:
		err = "fixture: the engage stage has no explore_map"
	else:
		(em_v as Dictionary)["hidden_hazards"] = [_sentinel_hazard()]
		runtime.dispatch({"type": "stage.engage_situation", "situation_id": "sit.t1"})
		var approach: Variant = runtime.flow_ctx.save_data.get("stage_context", {}).get("encounter_approach", null)
		if not approach is Dictionary:
			err = "fixture: the engage wrote no encounter_approach"
		elif _leaks(JSON.stringify(approach)):
			err = "encounter_approach leaks the sentinel hazard"
	ConversationRepairTests._restore_save(bak)
	return {"ok": err == ""} if err == "" else _fail(err)


static func _t_leak_logger() -> Dictionary:
	var run := _advanced()
	if run["verdict"] != "advanced":
		return _fail("fixture: the Advance gave '%s'" % run["verdict"])
	var logs: Array = run["runtime"].logger.get_logs()
	var saw_advance := false
	for e_v in logs:
		if str((e_v as Dictionary).get("type", "")) == "stage.advance_turn":
			saw_advance = true
	if not saw_advance:
		return _fail("fixture: no stage.advance_turn log event")
	if _leaks(JSON.stringify(logs)):
		return _fail("a log event leaks the sentinel hazard")
	return {"ok": true}


static func _t_leak_result() -> Dictionary:
	var run := _advanced()
	if run["verdict"] != "advanced":
		return _fail("fixture: the Advance gave '%s'" % run["verdict"])
	var result: Dictionary = run["svc"].get_last_result()
	if result.is_empty():
		return _fail("fixture: no MovementResult kept")
	if _leaks(JSON.stringify(result)):
		return _fail("the MovementResult leaks the sentinel hazard")
	return {"ok": true}


static func _t_leak_terrain() -> Dictionary:
	var run := _advanced()
	if run["verdict"] != "advanced":
		return _fail("fixture: the Advance gave '%s'" % run["verdict"])
	var em := StageHazardRevealTests._em(run["runtime"])
	var terrain: Variant = em.get("terrain", null)
	if not terrain is Dictionary or (terrain as Dictionary).is_empty():
		return _fail("fixture: the stage has no terrain dict")
	if _leaks(JSON.stringify(terrain)):
		return _fail("the terrain dict leaks the sentinel hazard")
	return {"ok": true}


# The save keeps `explore_map.hidden_hazards` on purpose (D-04). Every other place in the save must not hold the sentinel.
static func _t_leak_save() -> Dictionary:
	var run := _advanced()
	if run["verdict"] != "advanced":
		return _fail("fixture: the Advance gave '%s'" % run["verdict"])
	var save: Dictionary = (run["runtime"].flow_ctx.save_data as Dictionary).duplicate(true)
	if not JSON.stringify(save).contains(SENTINEL) or not JSON.stringify(save).contains(SENTINEL_TYPE):
		return _fail("fixture: the sentinel is not in the save, so the scan proves nothing")
	var realms: Dictionary = save.get("realms", {})
	for realm_id in realms:
		for stage_v in (realms[realm_id] as Dictionary).get("stages", []):
			var em_v: Variant = (stage_v as Dictionary).get("explore_map", null)
			if em_v is Dictionary:
				(em_v as Dictionary).erase("hidden_hazards")
	var text := JSON.stringify(save)
	if text.contains(SENTINEL) or _leaks(text.replace("hidden_hazards", "")):
		return _fail("the sentinel hazard is in the save outside explore_map.hidden_hazards")
	return {"ok": true}


# ---- grep guards ----

static func _collect(dir: String, exts: Array, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in exts:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), exts, out)


# Code only: text after the first '#' on each line is a comment.
static func _code_lines(path: String) -> Array:
	var out: Array = []
	for line in FileAccess.get_file_as_string(path).split("\n"):
		out.append(line.split("#")[0])
	return out


static func _t_only_service() -> Dictionary:
	var files: Array = []
	_collect("res://core", ["gd"], files)
	_collect("res://ui", ["gd"], files)
	var bad: Array = []
	var service_hits := 0
	for path in files:
		for line in _code_lines(path):
			if "hidden_hazards" in line:
				if path == "res://core/realms/StageHazardService.gd":
					service_hits += 1
				if not path in HIDDEN_READERS:
					bad.append(path)
				break
	if service_hits == 0:
		return _fail("fixture: StageHazardService no longer reads hidden_hazards, the guard proves nothing")
	if not bad.is_empty():
		return _fail("hidden_hazards in code outside the allowed files: %s" % [bad])
	return {"ok": true}


static func _hits(needles: Array) -> Array:
	var hits: Array = []
	for path in HAZARD_FILES:
		var lines := _code_lines(path)
		if lines.size() < 20:
			hits.append("fixture: %s is too short" % path)
		for line in lines:
			for n in needles:
				if n in line:
					hits.append("%s: %s" % [path, n])
	return hits


static func _t_no_directive() -> Dictionary:
	var hits := _hits(['"directive.', "scout", "seek"])
	return {"ok": true} if hits.is_empty() else _fail("directive-specific code in the hazard files: %s" % [hits])


# D-72: placement reads level facts only. The whole source of StageHazardPlacement.gd and of the geometry helper it
# calls (StageHazardGeometry.gd), comments included, names no
# Directive ("directive", any case), no stop policy ("Stop", case kept so "stops" in prose passes) and no walk model
# ("StagePartyMovement"). `place` takes exactly the level inputs below. Mutation: add a `directive` parameter to place(),
# or call StageStopPolicy or StagePartyMovementAdapter from placement -> red.
static func _t_level_facts_only() -> Dictionary:
	var path := "res://core/realms/StageHazardPlacement.gd"
	var hits: Array = []
	for file in [path, "res://core/realms/StageHazardGeometry.gd"]:
		var text := FileAccess.get_file_as_string(file)
		if text.length() < 1000:
			return _fail("fixture: %s is too short" % file)
		if "directive" in text.to_lower():
			hits.append("%s: directive" % file)
		for needle in ["Stop", "StagePartyMovement"]:
			if needle in text:
				hits.append("%s: %s" % [file, needle])
	var want: Array = ["width", "height", "walkable", "bridge_tiles", "entry", "situations", "hazard_cfg", "realm_seed",
		"stage_index", "virtue", "mode", "completed_realms", "is_prologue"]
	var args: Array = []
	for meth in (load(path) as Script).get_script_method_list():
		if str(meth.get("name", "")) == "place":
			for a in meth.get("args", []):
				args.append(str((a as Dictionary).get("name", "")))
	if args != want:
		hits.append("place() args %s, expected %s" % [args, want])
	return {"ok": true} if hits.is_empty() else _fail("placement reads more than level facts: %s" % [hits])


static func _t_no_rng() -> Dictionary:
	var hits := _hits(["randomize(", "OS.get_unix_time", "Time.get_unix"])
	# A call on a seeded RandomNumberGenerator (`rng.randf(`) is allowed; a bare `randf()` is not. Mutation: add `randf()` to a hazard file.
	for path in HAZARD_FILES:
		for line in _code_lines(path):
			for needle in ["randf(", "randi("]:
				var from := 0
				var at: int = line.find(needle, from)
				while at >= 0:
					if at == 0 or line[at - 1] != ".":
						hits.append("%s: bare %s" % [path, needle])
					from = at + 1
					at = line.find(needle, from)
	return {"ok": true} if hits.is_empty() else _fail("wall-clock or unseeded random in the hazard files: %s" % [hits])


# Spot check: numbers shipped in data.stages.hazards must not appear as literals in the hazard code.
static func _t_no_tunable() -> Dictionary:
	var hits := _hits(["0.45", "0.35", "0.04", "0.25", "0.18", "0.85"])
	return {"ok": true} if hits.is_empty() else _fail("a tunable literal in the hazard files: %s" % [hits])


static func _t_no_marker() -> Dictionary:
	var files: Array = []
	for dir in ["res://core", "res://ui", "res://data/ui", "res://data/shouts", "res://data/bark"]:
		_collect(dir, ["gd", "json", "tscn", "tres", "cfg", "txt"], files)
	if files.size() < 50:
		return _fail("fixture: only %d files scanned" % files.size())
	var hits: Array = []
	for path in files:
		if WORKING_TITLE_MARKER in FileAccess.get_file_as_string(path):
			hits.append(path)
	if not hits.is_empty():
		return _fail("working-title marker left in the playtest build: %s" % [hits])
	return {"ok": true}


# ---- barks: no line means silence (F-6) ----

static func _t_bank_slots() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/shouts/journey.json"))
	var block: Variant = (parsed as Dictionary).get("tier_shouts", {}).get("journey.hazard", null) if parsed is Dictionary else null
	if not block is Dictionary:
		return _fail("journey.json has no journey.hazard block")
	var keys: Array = (block as Dictionary).keys()
	keys.sort()
	if keys != BARK_SLOTS:
		return _fail("journey.hazard slots are %s" % [keys])
	for k in keys:
		if str(block[k]) != str({"nascent": []}):
			return _fail("slot %s holds text or another shape: %s" % [k, block[k]])
	return {"ok": true}


static func _t_bark_silent() -> Dictionary:
	for slot in BARK_SLOTS:
		var parts: PackedStringArray = slot.split("_", true, 1)
		for band in ["nascent", "forming", "grounded", "whole"]:
			var line := NarrativeVoiceService.hazard_bark_line(parts[0], parts[1], band, 3)
			if line != "":
				return _fail("slot %s band %s spoke: '%s'" % [slot, band, line])
	if NarrativeVoiceService.hazard_bark_line("sight", "no_such_kind", "whole", 0) != "":
		return _fail("an unknown kind must be silent")
	return {"ok": true}


static func _t_has_line() -> Dictionary:
	if ShoutBank.has_expression_line("journey.hazard", "sight_noticed", "whole"):
		return _fail("an empty slot counts as a line")
	if ShoutBank.has_expression_line("journey.hazard", "no_such_slot", "whole"):
		return _fail("a missing key counts as a line")
	if ShoutBank.has_expression_line("no.such.context", "loyal", "whole"):
		return _fail("a missing context counts as a line")
	if not ShoutBank.has_expression_line("journey.travel", "loyal", "nascent"):
		return _fail("positive control: journey.travel loyal nascent must hold a line")
	if ShoutBank.get_expression_shout("journey.hazard", "sight_noticed", "whole") != "I'll do my part.":
		return _fail("fixture: ShoutBank no longer returns the fallback for an empty slot, so the has-key check may be needless")
	return {"ok": true}


# A bank of ["x", ""]: key 0 picks "x", key 1 picks the empty entry and must read as silence, never the fallback.
static func _t_has_line_exact() -> Dictionary:
	var bank := {"c": {"k": {"nascent": ["x", ""]}}}
	if not ShoutBank.has_expression_line_in(bank, "c", "k", "nascent", 0):
		return _fail("positive control: key 0 holds the line x")
	if ShoutBank.has_expression_line_in(bank, "c", "k", "nascent", 1):
		return _fail("key 1 is an empty entry and must count as no line")
	if ShoutBank.has_expression_line_in(bank, "c", "k", "nascent", 3):
		return _fail("key 3 wraps to the empty entry and must count as no line")
	return {"ok": true}
