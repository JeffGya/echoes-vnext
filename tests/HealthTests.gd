class_name HealthTests
extends RefCounted
## V2-PROG-017: lasting Echo health. Suite `health`. Filter: `tests =health`.
## The test Echoes have max_hp 120 (ActorTests._make_test_echo).

const MAX_HP := 120


static func register(runner: CoreTestRunner) -> void:
	for name: String in [
		"full_echo_stores_nothing",
		"lose_gain_restore_limits",
		"step_adds_its_points",
		"config_reads_balance_and_ase_curve",
		"hurt_echo_starts_the_fight_hurt",
		"burn_on_the_path_then_fight",
		"path_losses_count_from_the_path_start",
		"stage_entry_stores_the_path_start",
		"every_sanctum_entry_ends_the_path",
		"sanctum_return_asks_for_one_save",
	]:
		runner.register_test("health/" + name, Callable(HealthTests, "_t_" + name))


static func _result(errs: Array) -> Dictionary:
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


static func _eq(errs: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		errs.append("%s: got %s, want %s" % [label, str(got), str(want)])


static func _echo(lost: int = 0) -> Dictionary:
	var echo := ActorTests._make_test_echo("echo_h", "Ama")
	if lost > 0:
		echo["health_lost"] = lost
	return echo


# ---- Step 1: one stored value ----

static func _t_full_echo_stores_nothing() -> Dictionary:
	var errs: Array = []
	var echo := _echo()
	var before := JSON.stringify(echo)
	_eq(errs, "current", HealthService.current_of(echo), MAX_HP)
	_eq(errs, "lose 5", HealthService.lose(echo, 5), 5)
	_eq(errs, "gain 9 stops at max", HealthService.gain(echo, 9), 5)
	_eq(errs, "a full Echo saves the same record as before", JSON.stringify(echo), before)
	return _result(errs)


static func _t_lose_gain_restore_limits() -> Dictionary:
	var errs: Array = []
	var echo := _echo()
	_eq(errs, "a big loss leaves 1", [HealthService.lose(echo, 999), HealthService.current_of(echo)], [119, 1])
	_eq(errs, "no loss below 1", HealthService.lose(echo, 3), 0)
	_eq(errs, "gain", [HealthService.gain(echo, 20), HealthService.current_of(echo)], [20, 21])
	_eq(errs, "negative amounts do nothing", [HealthService.lose(echo, -4), HealthService.gain(echo, -4)], [0, 0])
	_eq(errs, "restore", [HealthService.restore_full(echo), HealthService.current_of(echo)], [99, MAX_HP])
	_eq(errs, "a stored loss above max reads 1", HealthService.current_of(_echo(5000)), 1)
	_eq(errs, "no max health reads 0", HealthService.current_of({ "id": "x" }), 0)
	var tiny := { "id": "x", "stats": { "max_hp": 1 } }
	_eq(errs, "max 1 cannot lose", [HealthService.lose(tiny, 1), HealthService.current_of(tiny)], [0, 1])
	return _result(errs)


## D-11: a Step raises max health, and current health rises by the same points.
static func _t_step_adds_its_points() -> Dictionary:
	var errs: Array = []
	var echo := _echo(50)
	echo["stats"]["max_hp"] = MAX_HP + 8
	_eq(errs, "70 of 120 becomes 78 of 128", HealthService.current_of(echo), 78)
	return _result(errs)


static func _t_config_reads_balance_and_ase_curve() -> Dictionary:
	var errs: Array = []
	var cfg := ConfigService.get_health_cfg(_party_runtime().config_service)
	_eq(errs, "open rate", float(cfg.get("open_share_per_min", -1)), 0.02)
	_eq(errs, "fallen share", float(cfg.get("fallen_share", -1)), 0.10)
	_eq(errs, "closed start", float(cfg.get("offline_start_factor", -1)), 0.06)
	_eq(errs, "closed cap", int(cfg.get("offline_cap_seconds", -1)), 151200)
	return _result(errs)


## The real encounter setup: the stored health is the health at the start of the fight, and a full Echo is full.
static func _t_hurt_echo_starts_the_fight_hurt() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	_party_echo(rt, 0)["health_lost"] = 50
	_eq(errs, "spawn health", _spawn_health(rt), { "echo_he_0": 70, "echo_he_1": MAX_HP })
	_eq(errs, "the fight setup does not change the stored value", int(_party_echo(rt, 0).get("health_lost", 0)), 50)
	return _result(errs)


# ---- Step 2: burns write the stored value, and a path knows what was lost on it ----

## A real Advance over a burning cell (5% of 120 = 6), then the real encounter setup.
static func _t_burn_on_the_path_then_fight() -> Dictionary:
	var errs: Array = []
	var rt: FlowRuntime = StageHazardEffectsTests._walk([StageHazardEffectsTests._hz("haz.0", "burning", 14, 5)])["runtime"]
	rt.flow_ctx.encounter_id = "realm.01.stage.0.health_burn"
	_eq(errs, "stored loss", int(_party_echo(rt, 0).get("health_lost", 0)), 6)
	_eq(errs, "fight start", _spawn_health(rt), { "echo_he_0": 114, "echo_he_1": 114 })
	return _result(errs)


static func _t_path_losses_count_from_the_path_start() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	var save := rt.flow_ctx.save_data
	HealthService.lose(_party_echo(rt, 0), 50)
	HealthService.depart(save, "a")
	_eq(errs, "an old wound is no loss on this path", HealthService.path_losses(save), {})
	HealthService.lose(_party_echo(rt, 0), 30)
	_eq(errs, "a new wound is", HealthService.path_losses(save), { "echo_he_0": 30 })
	HealthService.depart(save, "a")
	_eq(errs, "a re-entry of the same path keeps the start", HealthService.path_losses(save), { "echo_he_0": 30 })
	HealthService.depart(save, "b")
	_eq(errs, "a new path starts from the health she has", HealthService.path_losses(save), {})
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(save))
	HealthService.lose(loaded["sanctum"]["roster"][0], 3)
	_eq(errs, "after a save and a load", HealthService.path_losses(loaded), { "echo_he_0": 3 })
	return _result(errs)


## An Echo sent out hurt is not in distress because of the old wound (41% of max is missing here, the stop line is 25%).
static func _t_stage_entry_stores_the_path_start() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	HealthService.lose(_party_echo(rt, 0), 50)
	rt.flow_machine.transition(FlowStateIds.STAGE_EXPLORE, rt.flow_ctx, rt.logger, 0, "test.enter")
	var save := rt.flow_ctx.save_data
	var party: Array = save["sanctum"]["roster"]
	var cfg := ConfigService.get_balance_data(rt.config_service)
	_eq(errs, "sent out hurt: no distress", BondService.distressed_ids(party, HealthService.path_losses(save), cfg), [])
	HealthService.lose(_party_echo(rt, 0), 30)
	_eq(errs, "a quarter lost on the path: distress", BondService.distressed_ids(party, HealthService.path_losses(save), cfg), ["echo_he_0"])
	return _result(errs)


static func _on_a_path() -> FlowRuntime:
	var rt := _party_runtime()
	HealthService.depart(rt.flow_ctx.save_data, "a")
	return rt


static func _is_away(rt: FlowRuntime) -> bool:
	return (rt.flow_ctx.save_data["sanctum"] as Dictionary).has("health_away")


## complete_stage, the contact return and the Weaving Rite confirm all end in the transition call of the last loop.
static func _t_every_sanctum_entry_ends_the_path() -> Dictionary:
	var errs: Array = []
	for action: Dictionary in [{ "type": "flow.go_state", "to": FlowStateIds.SANCTUM }, { "type": "flow.advance", "to": FlowStateIds.SANCTUM },
			{ "type": "flow.continue" }]:
		var rt := _on_a_path()
		_skip_onboarding(rt)
		rt.dispatch(action)
		_eq(errs, "%s reached the Sanctum" % action["type"], str(rt.flow_machine._current_state_id), FlowStateIds.SANCTUM)
		_eq(errs, "%s ends the path" % action["type"], _is_away(rt), false)
	for reason: String in ["ui.flow.complete_stage", "ui.contact.return_sanctum", "ui.weave.confirm"]:
		var rt := _on_a_path()
		rt.flow_ctx.realm_id = ""
		rt.flow_ctx.stage_id = ""
		rt.flow_machine.transition(FlowStateIds.SANCTUM, rt.flow_ctx, rt.logger, 0, reason)
		_eq(errs, "%s ends the path" % reason, _is_away(rt), false)
	return _result(errs)


static func _t_sanctum_return_asks_for_one_save() -> Dictionary:
	var errs: Array = []
	var rt := _on_a_path()
	rt.flow_ctx.save_request_reason = ""
	FlowSanctumState.new().enter(rt.flow_ctx, 0)
	_eq(errs, "the return is saved", rt.flow_ctx.save_request_reason.contains("sanctum.health_return"), true)
	rt.flow_ctx.save_request_reason = ""
	FlowSanctumState.new().enter(rt.flow_ctx, 0)
	_eq(errs, "a second entry changes nothing", rt.flow_ctx.save_request_reason.contains("sanctum.health_return"), false)
	return _result(errs)


# ---- Fixtures ----

static func _skip_onboarding(rt: FlowRuntime) -> void:
	var ob: Dictionary = rt.flow_ctx.save_data.get("onboarding", {})
	ob.merge({ "chapter_one_complete": true, "chapter_one_step": OnboardingService.STEP_COMPLETE,
		"keeper_intro_complete": true, "keeper_intro_step": "complete" }, true)
	rt.flow_ctx.save_data["onboarding"] = ob


## A booted runtime with the two-Echo roster of the hazard tests on realm.01 stage.0.
static func _party_runtime() -> FlowRuntime:
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var rt := FlowRuntime.new(logger, ConfigService.new(), TestSaveHarness.fresh_save_path("health.json", "health"))
	rt.boot()
	var ctx := rt.flow_ctx
	ctx.save_data["sanctum"] = StageHazardEffectsTests._roster(0, 70)
	ctx.realm_id = "realm.01"
	RealmService.get_or_create("realm.01", ctx, 0)
	ctx.stage_id = "stage.0"
	ctx.encounter_id = "realm.01.stage.0.health"
	return rt


static func _party_echo(rt: FlowRuntime, index: int) -> Dictionary:
	return rt.flow_ctx.save_data["sanctum"]["roster"][index]


## Runs the real encounter setup and returns { echo_id: health at spawn }.
static func _spawn_health(rt: FlowRuntime) -> Dictionary:
	return StageHazardCombatTests._enter(rt)["hp"]
