# res://tests/StageHazardCombatTests.gd
# V2-STAGE-010 B7b, V2-PROG-017 step 2: a burn on the path lowers the health at the start of the next fight, and it lasts.
# Suite: `hazard_combat`. Pinned numbers: the test Echoes have max_hp 120 (ActorTests._make_test_echo).

class_name StageHazardCombatTests
extends RefCounted

const MAX_HP := 120


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardCombatTests
	runner.register_test("hazard_combat/burn_lowers_the_fight_start_min_one", Callable(t, "_t_applied"))
	runner.register_test("hazard_combat/burn_lasts_after_the_spawn", Callable(t, "_t_lasts"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


# Runs the real encounter setup once on a fresh stage. `lost` maps an Echo id to health lost before the fight.
static func _spawn(lost: Dictionary) -> Dictionary:
	var rt := HealthTests._party_runtime()
	for echo: Dictionary in rt.flow_ctx.save_data["sanctum"]["roster"]:
		HealthService.lose(echo, int(lost.get(str(echo["id"]), 0)))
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
	return {"runtime": rt, "hp": hp}


static func _t_applied() -> Dictionary:
	var hp: Dictionary = _spawn({"echo_he_0": 3, "echo_he_1": 500})["hp"]
	if str(hp) != str({"echo_he_0": 117, "echo_he_1": 1}):
		return _fail("3 lost of 120 starts at 117, and a loss above max starts at 1, never 0; got %s" % [hp])
	return {"ok": true}


static func _t_lasts() -> Dictionary:
	var second := _enter(_spawn({"echo_he_0": 3})["runtime"])
	if str(second["hp"]) != str({"echo_he_0": 117, "echo_he_1": MAX_HP}):
		return _fail("a second fight starts at the same health, got %s" % [second["hp"]])
	return {"ok": true}
