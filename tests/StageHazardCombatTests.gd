# res://tests/StageHazardCombatTests.gd
# V2-STAGE-010 steps B7b and B7c: stage damage applied at combat spawn, and cleared on every Sanctum entry.
# Suites: `hazard_combat` (spawn) and `hazard_effects` (Sanctum clear). Filter: `tests =hazard_combat,hazard_effects`.
# Pinned numbers: the test Echoes have max_hp 120 (ActorTests._make_test_echo). A counter of 3 leaves 117; 500 leaves 1.

class_name StageHazardCombatTests
extends RefCounted

const Hazards := preload("res://core/realms/StageHazardService.gd")
const MAX_HP := 120


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardCombatTests
	runner.register_test("hazard_combat/stage_damage_applied_at_combat_spawn_min_one", Callable(t, "_t_applied"))
	runner.register_test("hazard_combat/stage_damage_spawn_hp_30_minus_3", Callable(t, "_t_hp_30"))
	runner.register_test("hazard_combat/stage_damage_resets_after_spawn", Callable(t, "_t_resets"))
	runner.register_test("hazard_combat/stage_damage_unknown_echo_ignored", Callable(t, "_t_unknown"))
	runner.register_test("hazard_combat/stage_damage_not_applied_to_keeper_intro", Callable(t, "_t_keeper_source"))
	runner.register_test("hazard_effects/stage_damage_cleared_on_sanctum_return", Callable(t, "_t_clear_all"))
	runner.register_test("hazard_effects/stage_damage_cleared_via_go_state", Callable(t, "_t_via_go_state"))
	runner.register_test("hazard_effects/stage_damage_cleared_via_flow_advance", Callable(t, "_t_via_advance"))
	runner.register_test("hazard_effects/stage_damage_cleared_via_flow_continue", Callable(t, "_t_via_continue"))
	runner.register_test("hazard_effects/stage_damage_cleared_via_controller_transitions", Callable(t, "_t_via_reasons"))
	runner.register_test("hazard_effects/stage_damage_cleared_with_empty_realm_context", Callable(t, "_t_empty_context"))
	runner.register_test("hazard_effects/stage_damage_clear_requests_save_only_when_changed", Callable(t, "_t_save_request"))
	runner.register_test("hazard_effects/stage_damage_clear_leaves_other_explore_map_keys", Callable(t, "_t_other_keys"))
	runner.register_test("hazard_effects/stage_damage_cleared_via_go_state_from_resolve_with_save", Callable(t, "_t_resolve_go_state_save"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


# ---- B7b: spawn ----

# Runs the real encounter setup once on a fresh stage whose explore_map carries `counter`.
static func _spawn(counter: Dictionary, runtime: FlowRuntime = null) -> Dictionary:
	var rt := runtime
	if rt == null:
		var logger := StructuredLogger.new()
		logger.set_level("off")
		rt = FlowRuntime.new(logger, ConfigService.new(), TestSaveHarness.fresh_save_path("hazard_combat_spawn.json", "hazard_combat"))
		rt.boot()
	var ctx: FlowContext = rt.flow_ctx
	ctx.save_data["sanctum"] = StageHazardEffectsTests._roster(0, 70)
	ctx.realm_id = "realm.01"
	var realm: Dictionary = RealmService.get_or_create("realm.01", ctx, 0)
	ctx.stage_id = "stage.0"
	ctx.encounter_id = "realm.01.stage.0.hazard_combat"
	var stage: Dictionary = RealmService.selected_stage(ctx)
	if realm.is_empty() or stage.is_empty():
		return {}
	if not (stage.get("explore_map", null) is Dictionary):
		stage["explore_map"] = {}
	(stage["explore_map"] as Dictionary)["stage_damage"] = counter.duplicate(true)
	return _enter(rt)


static func _enter(rt: FlowRuntime) -> Dictionary:
	var ctx: FlowContext = rt.flow_ctx
	ctx.dev_combat_objective = EncounterResolutionModes.COMBAT
	ctx.encounter_ctx = null
	ctx.encounter_machine = null
	FlowEncounterState.new().enter(ctx, 0)
	var hp: Dictionary = {}
	for a_v in ctx.encounter_ctx.actors:
		var a: Dictionary = a_v if a_v is Dictionary else {}
		if str(a.get("faction", "")) == "echo":
			hp[str(a.get("id", ""))] = int(a.get("current_hp", -1))
	var map: Dictionary = RealmService.selected_stage(ctx).get("explore_map", {})
	return {"runtime": rt, "hp": hp, "counter": map.get("stage_damage", {})}


static func _t_applied() -> Dictionary:
	var r := _spawn({"echo_he_0": 3, "echo_he_1": 500})
	if r.is_empty():
		return _fail("fixture: no stage")
	var hp: Dictionary = r["hp"]
	if int(hp.get("echo_he_0", -1)) != 117:
		return _fail("counter 3 on max_hp 120 starts at 117, got %s" % [hp])
	if int(hp.get("echo_he_1", -1)) != 1:
		return _fail("a counter above max_hp starts at 1, never 0, got %s" % [hp])
	return {"ok": true}


# Hand: max_hp 30, counter 3 -> 30 - 3 = 27, entry erased; counter 29 -> 1 (the cap max_hp - 1 leaves 1).
# Mutation: replace `max_hp - counter` with `max_hp` in consume_spawn_damage -> 27 fails.
static func _t_hp_30() -> Dictionary:
	var map := {"stage_damage": {"a": 3, "b": 29}}
	var a := {"id": "a", "current_hp": 30, "stats": {"max_hp": 30}}
	var b := {"id": "b", "current_hp": 30, "stats": {"max_hp": 30}}
	var used: bool = StageHazardEffectsTests.Hazards.consume_spawn_damage(map, a) and StageHazardEffectsTests.Hazards.consume_spawn_damage(map, b)
	if not used or int(a["current_hp"]) != 27 or int(b["current_hp"]) != 1 or not (map["stage_damage"] as Dictionary).is_empty():
		return _fail("30 - 3 = 27 and 30 - 29 = 1, entries erased; got %s %s %s" % [a["current_hp"], b["current_hp"], map])
	return {"ok": true}


static func _t_resets() -> Dictionary:
	var r := _spawn({"echo_he_0": 3})
	if r.is_empty():
		return _fail("fixture: no stage")
	if not (r["counter"] as Dictionary).is_empty():
		return _fail("the entry must be erased after the spawn: %s" % [r["counter"]])
	var second := _enter(r["runtime"])
	if int((second["hp"] as Dictionary).get("echo_he_0", -1)) != MAX_HP:
		return _fail("a second fight starts at full health (120), got %s" % [second["hp"]])
	return {"ok": true}


static func _t_unknown() -> Dictionary:
	var r := _spawn({"ghost": 9})
	if r.is_empty():
		return _fail("fixture: no stage")
	for id in (r["hp"] as Dictionary):
		if int(r["hp"][id]) != MAX_HP:
			return _fail("an entry for an unknown Echo must not touch the party: %s" % [r["hp"]])
	if int((r["counter"] as Dictionary).get("ghost", 0)) != 9:
		return _fail("the unknown entry stays until the Sanctum clears it: %s" % [r["counter"]])
	return {"ok": true}


# Source guard only: the Keeper intro builds its own actor and never calls EncounterSetupService.setup (plan F-1).
static func _t_keeper_source() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://core/onboarding/KeeperIntroService.gd")
	if src.contains("stage_damage") or src.contains("consume_spawn_damage"):
		return _fail("KeeperIntroService must not read stage damage")
	return {"ok": true}


# ---- B7c: Sanctum clear ----

static func _stage(counter: Dictionary) -> Dictionary:
	return {"index": 0, "explore_map": {"stage_damage": counter.duplicate(true), "party_pos": {"col": 4, "row": 2}}}


# Two realms, two stages each; every stage holds a counter.
static func _seed_counters(rt: FlowRuntime) -> void:
	var realms: Dictionary = {}
	for rid in ["realm.01", "realm.02"]:
		realms[rid] = {"stages": [_stage({"echo_he_0": 6}), _stage({"echo_he_1": 9})]}
	rt.flow_ctx.save_data["realms"] = realms


static func _remaining(rt: FlowRuntime) -> int:
	var n := 0
	for realm_v in (rt.flow_ctx.save_data["realms"] as Dictionary).values():
		for stage_v in (realm_v as Dictionary)["stages"]:
			n += ((stage_v as Dictionary)["explore_map"]["stage_damage"] as Dictionary).size()
	return n


static func _t_clear_all() -> Dictionary:
	var rt := TraversalModelTests._make_runtime()
	_seed_counters(rt)
	FlowSanctumState.new().enter(rt.flow_ctx, 0)
	if _remaining(rt) != 0:
		return _fail("counters in 2 realms x 2 stages must all be gone, %d remain" % _remaining(rt))
	return {"ok": true}


static func _t_via_go_state() -> Dictionary:
	var rt := TraversalModelTests._make_runtime()
	_seed_counters(rt)
	rt.dispatch({"type": "flow.go_state", "to": FlowStateIds.SANCTUM})
	return {"ok": true} if _remaining(rt) == 0 else _fail("flow.go_state to Sanctum kept a counter")


static func _t_via_advance() -> Dictionary:
	var rt := TraversalModelTests._make_runtime()
	_seed_counters(rt)
	rt.dispatch({"type": "flow.advance", "to": FlowStateIds.SANCTUM})
	return {"ok": true} if _remaining(rt) == 0 else _fail("flow.advance to Sanctum kept a counter")


static func _t_via_continue() -> Dictionary:
	var rt := TraversalModelTests._make_runtime()
	var ob: Dictionary = rt.flow_ctx.save_data.get("onboarding", {})
	ob["chapter_one_complete"] = true
	ob["chapter_one_step"] = OnboardingService.STEP_COMPLETE
	ob["keeper_intro_complete"] = true
	ob["keeper_intro_step"] = "complete"
	rt.flow_ctx.save_data["onboarding"] = ob
	_seed_counters(rt)
	rt.dispatch({"type": "flow.continue"})
	return {"ok": true} if _remaining(rt) == 0 else _fail("flow.continue (quit then Continue) kept a counter")


# complete_stage, contact "Return to Sanctum" and Weaving Rite confirm all end in this same transition call
# (FlowRuntime._apply_action_outcome). This test does not drive their controllers.
static func _t_via_reasons() -> Dictionary:
	for reason in ["ui.flow.complete_stage", "ui.contact.return_sanctum", "ui.weave.confirm"]:
		var rt := TraversalModelTests._make_runtime()
		_seed_counters(rt)
		rt.flow_machine.transition(FlowStateIds.SANCTUM, rt.flow_ctx, rt.logger, 0, reason)
		if _remaining(rt) != 0:
			return _fail("transition with reason %s kept a counter" % reason)
	return {"ok": true}


static func _t_empty_context() -> Dictionary:
	var rt := TraversalModelTests._make_runtime()
	_seed_counters(rt)
	rt.flow_ctx.realm_id = ""
	rt.flow_ctx.stage_id = ""
	FlowSanctumState.new().enter(rt.flow_ctx, 0)
	return {"ok": true} if _remaining(rt) == 0 else _fail("empty realm_id and stage_id: counters must still clear")


static func _t_save_request() -> Dictionary:
	var rt := TraversalModelTests._make_runtime()
	_seed_counters(rt)
	rt.flow_ctx.save_request_reason = ""
	FlowSanctumState.new().enter(rt.flow_ctx, 0)
	if not rt.flow_ctx.save_request_reason.contains("stage.damage_cleared"):
		return _fail("a real clear must request a save, reason was '%s'" % rt.flow_ctx.save_request_reason)
	rt.flow_ctx.save_request_reason = ""
	FlowSanctumState.new().enter(rt.flow_ctx, 0)
	if rt.flow_ctx.save_request_reason.contains("stage.damage_cleared"):
		return _fail("a second enter changed nothing and must not request a save")
	return {"ok": true}


static func _t_other_keys() -> Dictionary:
	var rt := TraversalModelTests._make_runtime()
	_seed_counters(rt)
	FlowSanctumState.new().enter(rt.flow_ctx, 0)
	var map: Dictionary = rt.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
	if str(map.get("party_pos")) != str({"col": 4, "row": 2}) or map.keys().size() != 2:
		return _fail("only stage_damage may change in explore_map, got %s" % [map])
	return {"ok": true}


static func _flush_reasons(rt: FlowRuntime) -> String:
	var out := ""
	for e_v in rt.logger.get_logs():
		var e: Dictionary = e_v
		if str(e.get("type", "")) == "save.flush":
			out += str((e.get("data", {}) as Dictionary).get("reason", "")) + ";"
	return out


# The real controller path: RESOLVE to SANCTUM through flow.go_state. The flush log carries the save reason.
static func _t_resolve_go_state_save() -> Dictionary:
	var rt := TraversalModelTests._make_runtime()
	rt.logger.set_level("debug")
	rt.flow_ctx.save_data["realms"] = {"realm.01": {"stages": [_stage({"e1": 5})]}}
	rt.flow_ctx.realm_id = "realm.01"
	rt.flow_ctx.stage_id = "stage.0"
	rt.flow_machine.transition(FlowStateIds.RESOLVE, rt.flow_ctx, rt.logger, 0, "test.resolve")
	if str(rt.flow_machine._current_state_id) != FlowStateIds.RESOLVE:
		return _fail("fixture: the machine is in '%s', not RESOLVE" % str(rt.flow_machine._current_state_id))
	rt.logger.clear()
	rt.dispatch({"type": "flow.go_state", "to": FlowStateIds.SANCTUM})
	if _remaining(rt) != 0:
		return _fail("RESOLVE to SANCTUM kept the counter")
	if not _flush_reasons(rt).contains("stage.damage_cleared"):
		return _fail("a real clear must flush a save with reason stage.damage_cleared, flushes: '%s'" % _flush_reasons(rt))
	rt.flow_machine.transition(FlowStateIds.RESOLVE, rt.flow_ctx, rt.logger, 1, "test.resolve")
	rt.logger.clear()
	rt.dispatch({"type": "flow.go_state", "to": FlowStateIds.SANCTUM})
	if _flush_reasons(rt).contains("stage.damage_cleared"):
		return _fail("an empty counter must not request a save, flushes: '%s'" % _flush_reasons(rt))
	return {"ok": true}
