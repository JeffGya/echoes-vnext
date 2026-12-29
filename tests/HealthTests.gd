class_name HealthTests
extends RefCounted
## V2-PROG-017: lasting Echo health. Suite `health`. Filter: `tests =health`.
## The test Echoes have max_hp 120 (ActorTests._make_test_echo).

const OutScript := preload("res://core/realms/StageBondInterrupt.gd")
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
		"open_rate_two_percent_per_minute",
		"closed_curve_starts_low_and_ends_at_42_hours",
		"parts_of_a_point_are_not_lost",
		"only_time_moves_the_clock",
		"stayers_heal_while_the_party_is_away",
		"no_second_counts_twice_on_leave_and_return",
		"continue_pays_the_closed_time_once",
		"bank_update_heals_and_the_sanctum_shows_it",
		"a_reload_keeps_the_last_finished_round",
		"won_lost_and_standoff_write_health",
		"back_writes_only_a_running_fight",
		"the_trial_leaves_no_damage",
		"a_fallen_echo_is_out_until_the_sanctum",
		"an_out_echo_does_not_burn",
		"a_fight_in_which_all_fell_is_a_loss",
		"a_spirit_that_arrives_without_the_party_is_a_loss",
		"a_standing_rise_heals_fully",
		"only_an_accepted_rite_heals",
		"the_trial_recovery_is_sent_once",
		"closed_time_moves_the_path_start",
		"a_fighter_who_is_not_in_the_roster_is_skipped",
		"the_return_from_a_result_writes_the_file",
		"pay_counts_a_stayer_with_the_name_of_a_fallen_echo",
		"health_fields_exist_only_while_they_mean_something",
		"every_screen_gets_health_and_the_low_flag",
		"every_screen_says_why_she_is_out",
		"the_fight_flags_low_health_on_both_sides",
		"the_result_card_shows_the_health_she_keeps",
		"the_rite_screen_and_the_party_rows_get_health",
		"no_health_bar_in_the_rite_or_on_the_standing_card",
		"debug_health_sets_a_share_within_limits",
		"debug_health_is_refused_in_a_fight",
		"debug_health_lowered_on_a_path_is_a_new_loss",
		"the_console_health_command_is_gated_to_debug_builds",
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
	HealthService.depart(save, "a", {}, 0)
	_eq(errs, "an old wound is no loss on this path", HealthService.path_losses(save), {})
	HealthService.lose(_party_echo(rt, 0), 30)
	_eq(errs, "a new wound is", HealthService.path_losses(save), { "echo_he_0": 30 })
	HealthService.depart(save, "a", {}, 0)
	_eq(errs, "a re-entry of the same path keeps the start", HealthService.path_losses(save), { "echo_he_0": 30 })
	HealthService.depart(save, "b", {}, 0)
	_eq(errs, "a new path starts from the health she has", HealthService.path_losses(save), {})
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(save))
	HealthService.lose(loaded["sanctum"]["roster"][0], 3)
	_eq(errs, "after a save and a load", HealthService.path_losses(loaded), { "echo_he_0": 3 })
	return _result(errs)


## An Echo sent out hurt is not in distress because of the old wound, only after a new loss.
static func _t_stage_entry_stores_the_path_start() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	HealthService.lose(_party_echo(rt, 0), HealthService.max_of(_party_echo(rt, 0)) - 5)
	rt.flow_machine.transition(FlowStateIds.STAGE_EXPLORE, rt.flow_ctx, rt.logger, 0, "test.enter")
	var save := rt.flow_ctx.save_data
	var party: Array = save["sanctum"]["roster"]
	var cfg := ConfigService.get_balance_data(rt.config_service)
	_eq(errs, "sent out hurt: no distress", BondService.distressed_ids(party, HealthService.path_losses(save), cfg), [])
	HealthService.lose(_party_echo(rt, 0), 1)
	_eq(errs, "one more point lost on the path: distress", BondService.distressed_ids(party, HealthService.path_losses(save), cfg), ["echo_he_0"])
	return _result(errs)


static func _on_a_path() -> FlowRuntime:
	var rt := _party_runtime()
	HealthService.depart(rt.flow_ctx.save_data, "a", {}, 0)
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


# ---- Step 3: healing ----

const T0 := 1_800_000_000


static func _cfg() -> Dictionary:
	return { "open_share_per_min": 0.02, "open_cap_seconds": 3600, "offline_start_factor": 0.06, "offline_cap_seconds": 151200 }


## One Echo, `lost` points down, with the clock at T0.
static func _save_with(lost: int) -> Dictionary:
	return { "sanctum": { "roster": [_echo(lost)], "active_party_ids": ["echo_h"], "health_clock_unix": T0 } }


static func _lost_after(save: Dictionary) -> int:
	return HealthService.missing_of(save["sanctum"]["roster"][0])


## 4 minutes x 2% x 120 = 9.6. The second update pays 9.6 + 0.6 = 10.2.
static func _t_open_rate_two_percent_per_minute() -> Dictionary:
	var errs: Array = []
	var save := _save_with(100)
	_eq(errs, "one update", HealthService.heal_elapsed(save, _cfg(), T0 + 240), [{ "echo_id": "echo_h", "gained": 9, "became_full": false }])
	_eq(errs, "the next update", HealthService.heal_elapsed(save, _cfg(), T0 + 480)[0]["gained"], 10)
	_eq(errs, "a payment covers one hour at most", HealthService.open_share(999999, _cfg()), HealthService.open_share(3600, _cfg()))
	var last := _save_with(3)
	_eq(errs, "never above max", HealthService.heal_elapsed(last, _cfg(), T0 + 240), [{ "echo_id": "echo_h", "gained": 3, "became_full": true }])
	_eq(errs, "a healed Echo saves the record of a full one", JSON.stringify(last["sanctum"]["roster"][0]), JSON.stringify(_echo()))
	var doubled := _save_with(100)
	_eq(errs, "the rate seam", HealthService.heal_elapsed(doubled, _cfg(), T0 + 240, false, 2.0)[0]["gained"], 19)
	return _result(errs)


## The Ase curve: 0.0012 per minute x (e - e^2 / (2 x cap)). 8 h = 52.1%, 42 h = 151.2%, and nothing after that.
static func _t_closed_curve_starts_low_and_ends_at_42_hours() -> Dictionary:
	var errs: Array = []
	_eq(errs, "8 hours", snappedf(HealthService.closed_share(8 * 3600, _cfg()), 0.001), 0.521)
	_eq(errs, "42 hours", snappedf(HealthService.closed_share(151200, _cfg()), 0.001), 1.512)
	_eq(errs, "nothing after the cap", HealthService.closed_share(9999999, _cfg()), HealthService.closed_share(151200, _cfg()))
	var ase := EconomyAccrualService.compute_offline_gain(8 * 3600, 1000.0, 1.0, 0.06, 151200)
	_eq(errs, "the same curve as Ase", int(floor(HealthService.closed_share(8 * 3600, _cfg()) / 0.02 * 60.0 * 1000.0 + 0.001)), ase)
	var save := _save_with(100)
	_eq(errs, "8 hours heal 62 of 120", HealthService.heal_elapsed(save, _cfg(), T0 + 8 * 3600, true)[0]["gained"], 62)
	return _result(errs)


## Max 20: one update owes 1.6 points. Ten updates pay 16, not 10.
static func _t_parts_of_a_point_are_not_lost() -> Dictionary:
	var errs: Array = []
	var save := _save_with(0)
	save["sanctum"]["roster"][0]["stats"]["max_hp"] = 20
	save["sanctum"]["roster"][0]["health_lost"] = 19
	for i in 10:
		HealthService.heal_elapsed(save, _cfg(), T0 + 240 * (i + 1))
	_eq(errs, "ten updates", _lost_after(save), 3)
	return _result(errs)


static func _t_only_time_moves_the_clock() -> Dictionary:
	var errs: Array = []
	var save := _save_with(100)
	HealthService.heal_elapsed(save, _cfg(), 0)
	_eq(errs, "no time given: nothing", [_lost_after(save), save["sanctum"]["health_clock_unix"]], [100, T0])
	_eq(errs, "time went backwards: heals nothing", HealthService.heal_elapsed(save, _cfg(), T0 - 500), [])
	_eq(errs, "and the clock follows", save["sanctum"]["health_clock_unix"], T0 - 500)
	(save["sanctum"] as Dictionary).erase("health_clock_unix")
	_eq(errs, "a first clock pays nothing", HealthService.heal_elapsed(save, _cfg(), T0 + 9999), [])
	return _result(errs)


## The party is Echo 0 only. Echo 1 stays.
static func _heal_runtime(now: Dictionary) -> FlowRuntime:
	var rt := _party_runtime()
	_skip_onboarding(rt)
	rt.clock = func() -> int: return int(now["t"])
	var sanctum: Dictionary = rt.flow_ctx.save_data["sanctum"]
	sanctum["active_party_ids"] = ["echo_he_0"]
	sanctum["health_clock_unix"] = int(now["t"])
	for i in 2:
		HealthService.lose(_party_echo(rt, i), 100)
	return rt


static func _missing(rt: FlowRuntime) -> Array:
	return [HealthService.missing_of(_party_echo(rt, 0)), HealthService.missing_of(_party_echo(rt, 1))]


static func _tick(rt: FlowRuntime, now: Dictionary) -> void:
	rt.dispatch({ "type": "economy.settle_time", "now_unix": int(now["t"]), "source": "bank.interval" })


static func _go(rt: FlowRuntime, to: String) -> void:
	rt.dispatch({ "type": "flow.go_state", "to": to })


static func _t_stayers_heal_while_the_party_is_away() -> Dictionary:
	var errs: Array = []
	var now := { "t": T0 }
	var rt := _heal_runtime(now)
	_go(rt, FlowStateIds.STAGE_EXPLORE)
	for i in 5:
		now["t"] += 240
		_tick(rt, now)
	_eq(errs, "20 minutes: the party 0, the others 48", _missing(rt), [100, 52])
	_go(rt, FlowStateIds.STAGE_MAP)
	now["t"] += 240
	_tick(rt, now)
	_eq(errs, "the screens between two paths heal nobody of the party", _missing(rt), [100, 43])
	return _result(errs)


## 100 s in the Sanctum, 1000 s on the path, 100 s in the Sanctum, with an update in the middle of each part.
## Party: 200 s = 8 points. The other Echo: 1200 s = 48 points.
static func _t_no_second_counts_twice_on_leave_and_return() -> Dictionary:
	var errs: Array = []
	var now := { "t": T0 }
	var rt := _heal_runtime(now)
	for part: Array in [[50, 50, FlowStateIds.STAGE_EXPLORE], [500, 500, FlowStateIds.SANCTUM], [50, 50, FlowStateIds.SANCTUM]]:
		now["t"] += int(part[0])
		_tick(rt, now)
		now["t"] += int(part[1])
		_go(rt, str(part[2]))
	_tick(rt, now)
	_eq(errs, "missing health", _missing(rt), [92, 52])
	_go(rt, FlowStateIds.STAGE_EXPLORE)
	_go(rt, FlowStateIds.SANCTUM)
	_eq(errs, "leave and return in the same second pays nothing", _missing(rt), [92, 52])
	return _result(errs)


## Closed on a path for 8 hours: Continue opens the Sanctum and everyone gets the closed rate (62 points), once.
static func _t_continue_pays_the_closed_time_once() -> Dictionary:
	var errs: Array = []
	var now := { "t": T0 }
	var rt := _heal_runtime(now)
	_go(rt, FlowStateIds.STAGE_EXPLORE)
	now["t"] += 8 * 3600
	rt.dispatch({ "type": "flow.continue" })
	_eq(errs, "in the Sanctum", str(rt.flow_machine._current_state_id), FlowStateIds.SANCTUM)
	_eq(errs, "closed rate for everyone", _missing(rt), [38, 38])
	rt.dispatch({ "type": "flow.continue" })
	_eq(errs, "a second Continue pays nothing", _missing(rt), [38, 38])
	var saved: Dictionary = SaveService.load_from_file(rt.save_path, rt.logger, 0)["data"]
	_eq(errs, "the healing is in the save file", int(saved["sanctum"]["roster"][0].get("health_lost", 0)), 38)
	_eq(errs, "with its clock", int(saved["sanctum"]["health_clock_unix"]), int(now["t"]))
	return _result(errs)


## Health does not wait for the Ase flame (it is dark in this fixture).
static func _t_bank_update_heals_and_the_sanctum_shows_it() -> Dictionary:
	var errs: Array = []
	var now := { "t": T0 }
	var rt := _heal_runtime(now)
	_go(rt, FlowStateIds.SANCTUM)
	now["t"] += 240
	_tick(rt, now)
	_eq(errs, "one update", _missing(rt), [91, 91])
	_eq(errs, "an actor reads it at once", int(SanctumService.get_party_actors_static(rt.flow_ctx.save_data)[0]["current_hp"]), 29)
	return _result(errs)


# ---- Step 4: fights write health ----

## A real fight on the path, started through stage.engage_situation. The clock stands still at T0.
static func _fight(tag: String, start: bool = true) -> FlowRuntime:
	var env := CombatRoundtripIntegrationTests._setup_two_combat_situations("health_" + tag)
	var rt: FlowRuntime = env["runtime"]
	_skip_onboarding(rt)
	rt.clock = func() -> int: return T0
	_engage(rt, str(env["sit_ids"][0]))
	if start:
		rt.dispatch({ "type": "combat.init" })
	return rt


## The walk writes last_situation_id; a direct engage must do it too, or the win settles nothing.
static func _engage(rt: FlowRuntime, situation_id: String) -> void:
	var stage := RealmService.selected_stage(rt.flow_ctx)
	stage["explore_map"]["last_situation_id"] = situation_id
	RealmService.write_stage_back(rt.flow_ctx, stage)
	rt.dispatch({ "type": "stage.engage_situation", "situation_id": situation_id })


static func _fighters(rt: FlowRuntime, faction: String = "echo") -> Array:
	return rt.flow_ctx.encounter_ctx.actors.filter(func(a: Dictionary) -> bool: return str(a.get("faction", "")) == faction)


static func _kill(actor: Dictionary) -> void:
	actor["current_hp"] = 0
	actor["is_dead"] = true


static func _play_round(rt: FlowRuntime) -> void:
	rt.dispatch({ "type": "combat.confirm_round" })
	for _i in 60:
		var ectx := rt.flow_ctx.encounter_ctx
		if ectx == null or str(ectx.combat_state.get("round_phase", "")) != "in_round":
			return
		rt.dispatch({ "type": "combat.next_actor" })


## { id: health } the roster should hold after the fight's current state: a fallen Echo has 10% of max, rounded down.
static func _expected(rt: FlowRuntime) -> Dictionary:
	var out: Dictionary = {}
	for a: Dictionary in _fighters(rt):
		out[str(a["id"])] = int(floor(int(a["stats"]["max_hp"]) * 0.1)) if bool(a["is_dead"]) else int(a["current_hp"])
	return out


static func _roster_health(save: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for echo: Dictionary in save["sanctum"]["roster"]:
		out[str(echo["id"])] = HealthService.current_of(echo)
	return out


static func _saved(rt: FlowRuntime) -> Dictionary:
	return SaveService.load_from_file(rt.save_path, rt.logger, 0)["data"]


static func _t_a_reload_keeps_the_last_finished_round() -> Dictionary:
	var errs: Array = []
	var rt := _fight("reload")
	for enemy: Dictionary in _fighters(rt, "enemy"):
		enemy["current_hp"] = 100000
	_fighters(rt)[0]["current_hp"] = 9
	_kill(_fighters(rt)[1])
	_play_round(rt)
	_eq(errs, "the fight goes on", bool(rt.flow_ctx.encounter_ctx.combat_state.get("combat_over", false)), false)
	var want := _expected(rt)
	_eq(errs, "health in the save file", _roster_health(_saved(rt)), want)
	rt.dispatch({ "type": "combat.confirm_round" })
	_fighters(rt)[2]["current_hp"] = 1
	var again := FlowRuntime.new(rt.logger, ConfigService.new(), rt.save_path)
	again.boot()
	again.clock = func() -> int: return T0
	again.dispatch({ "type": "flow.continue" })
	_eq(errs, "opens in the Sanctum", str(again.flow_machine._current_state_id), FlowStateIds.SANCTUM)
	_eq(errs, "health after the game was closed in the next round", _roster_health(again.flow_ctx.save_data), want)
	return _result(errs)


static func _t_won_lost_and_standoff_write_health() -> Dictionary:
	var errs: Array = []
	for how: String in ["won", "lost"]:
		var rt := _fight(how)
		_fighters(rt)[0]["current_hp"] = 9
		for a: Dictionary in _fighters(rt, "enemy" if how == "won" else "echo"):
			_kill(a)
		_play_round(rt)
		var ectx := rt.flow_ctx.encounter_ctx
		_eq(errs, how + ": over, victory", [ectx.combat_state["combat_over"], ectx.combat_result.get("victory")], [true, how == "won"])
		_eq(errs, how + ": health in the save file", _roster_health(_saved(rt)), _expected(rt))
	var still := _fight("standoff")
	_fighters(still)[0]["current_hp"] = 9
	var want := _expected(still)
	still._resolve_forced_retreat(9)
	_eq(errs, "standoff", _roster_health(still.flow_ctx.save_data), want)
	return _result(errs)


static func _t_back_writes_only_a_running_fight() -> Dictionary:
	var errs: Array = []
	var before := _fight("back_before", false)
	_fighters(before)[0]["current_hp"] = 9
	var full := _roster_health(before.flow_ctx.save_data)
	_go(before, FlowStateIds.SANCTUM)
	_eq(errs, "Back before the fight starts writes nothing", _roster_health(before.flow_ctx.save_data), full)
	var rt := _fight("back")
	rt.dispatch({ "type": "combat.confirm_round" })
	_fighters(rt)[0]["current_hp"] = 9
	var want := _expected(rt)
	_go(rt, FlowStateIds.SANCTUM)
	_eq(errs, "Back in the middle of a round, in the save file", _roster_health(_saved(rt)), want)
	var over := _fight("back_over")
	for enemy: Dictionary in _fighters(over, "enemy"):
		_kill(enemy)
	_play_round(over)
	want = _roster_health(over.flow_ctx.save_data)
	_fighters(over)[0]["current_hp"] = 9
	_go(over, FlowStateIds.SANCTUM)
	_eq(errs, "an ended fight is not written again", _roster_health(over.flow_ctx.save_data), want)
	return _result(errs)


## A trial round, and Back out of the trial: the first Echo stays full (D-10).
static func _t_the_trial_leaves_no_damage() -> Dictionary:
	var errs: Array = []
	for how: String in ["round", "back"]:
		var rt := OnboardingTests._prepare_named_runtime()
		rt.dispatch({ "type": "keeper_intro.call.answer" })
		rt.dispatch({ "type": "combat.init" })
		_eq(errs, how + ": the trial runs", KeeperIntroService.is_trial_active(rt.flow_ctx), true)
		_fighters(rt)[0]["current_hp"] = int(_fighters(rt)[0]["stats"]["max_hp"]) - 5
		if how == "round":
			for enemy: Dictionary in _fighters(rt, "enemy"):
				enemy["current_hp"] = 100000
				enemy["stats"]["atk"] = 1  # a fall would rewind the trial
			_play_round(rt)
			_eq(errs, "a round was played", int(rt.flow_ctx.encounter_ctx.combat_state.get("round_counter", 0)) > 0, true)
		else:
			rt._write_fight_health()
		_eq(errs, how + ": no health is missing", HealthService.missing_of(_party_echo(rt, 0)), 0)
	return _result(errs)


# ---- Step 5: a fallen Echo is Out ----

## Wins the running fight with `fallen` party Echoes dead.
static func _win(rt: FlowRuntime, fallen: Array) -> void:
	for i: int in fallen:
		_kill(_fighters(rt)[i])
	for enemy: Dictionary in _fighters(rt, "enemy"):
		_kill(enemy)
	_play_round(rt)


## The second fight of the same path.
static func _engage_next(rt: FlowRuntime) -> void:
	_go(rt, FlowStateIds.STAGE_EXPLORE)
	for sit: Dictionary in RealmService.selected_stage(rt.flow_ctx)["explore_map"]["situations"]:
		if str(sit["type"]) == SituationModel.TYPE_COMBAT and not bool(sit.get("resolved", false)):
			_engage(rt, str(sit["id"]))
			return


static func _ids(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return str(r["id"]))


static func _party_is_out(rt: FlowRuntime) -> bool:
	return OutScript.party_is_out(rt.flow_ctx.save_data, RealmService.selected_stage(rt.flow_ctx))


static func _t_a_fallen_echo_is_out_until_the_sanctum() -> Dictionary:
	var errs: Array = []
	var rt := _fight("fallen")
	var first := str(_fighters(rt)[0]["id"])
	for enemy: Dictionary in _fighters(rt, "enemy"):
		enemy["current_hp"] = 100000
	_kill(_fighters(rt)[0])
	_play_round(rt)
	_eq(errs, "she has a seat in this fight, so no Out card", (rt.flow_ctx.last_snapshot["data"] as Dictionary).has("benched"), false)
	_win(rt, [])
	var card: Dictionary = rt.flow_ctx.encounter_ctx.final_snapshot["data"]
	_eq(errs, "this fight: 4 of 5 home", int(card["echoes_survived"]), 4)
	_eq(errs, "this card: no row twice, no Out mark", (card["actors"] as Array).filter(func(a: Dictionary) -> bool:
		return str(a["id"]) == first and not a.has("out")).size(), 1)
	_engage_next(rt)
	_eq(errs, "the next fight has 4 seats", _ids(_fighters(rt)).size(), 4)
	_eq(errs, "without her", _ids(_fighters(rt)).has(first), false)
	_eq(errs, "she is an Out card with 10%", (rt.flow_ctx.last_snapshot["data"].get("benched", []) as Array).map(func(c: Dictionary) -> Array:
		return [c["id"], c["hp"]]), [[first, int(floor(HealthService.max_of(_party_echo(rt, 0)) * 0.1))]])
	rt.dispatch({ "type": "combat.init" })
	_win(rt, [])
	var service := StageSettlementService.new(rt.flow_ctx, rt.config_service, null, null)
	var realm := RealmService.get_active(rt.flow_ctx)
	var rewards := ConfigService.get_rewards_cfg(rt.config_service)
	var with_fight := service._echo_home(realm, rewards, null, 0)
	_go(rt, FlowStateIds.STAGE_EXPLORE)
	var without := service._echo_home(realm, rewards, null, 0)
	_eq(errs, "home count: 4 of 5", [with_fight["alive"], with_fight["started"]], [4, 5])
	_eq(errs, "the same without a fight", [without["alive"], without["started"]], [4, 5])
	_eq(errs, "Out on the path", _ids((rt.flow_ctx.last_snapshot["data"]["party_preview"] as Array).filter(
		func(r: Dictionary) -> bool: return r.get("benched", false))), [first])
	_eq(errs, "Out on another path too", OutScript.out_ids(_saved(rt), {}), [first])
	_go(rt, FlowStateIds.SANCTUM)
	_eq(errs, "the Sanctum ends it", OutScript.out_ids(rt.flow_ctx.save_data, {}), [])
	_eq(errs, "and keeps no key", _party_echo(rt, 0).has("fallen"), false)
	return _result(errs)


static func _t_an_out_echo_does_not_burn() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	var fx := StageHazardEffectsTests._fx(StageHazardEffectsTests._grid(5, 5), 1, rt)
	HealthService.apply_fall(_party_echo(rt, 0), { "fallen_share": 0.1 })
	var em := StageHazardEffectsTests._map([StageHazardEffectsTests._hz("haz.0", "burning", 2, 2)])
	StageHazardEffectsTests._step(em, fx, { "col": 2, "row": 2 }, { "col": 1, "row": 2 })
	_eq(errs, "missing health", _missing(rt), [MAX_HP - 12, 6])
	return _result(errs)


## D-29: nobody stands at the end of the round, so the last enemy's death in that round is no win.
static func _t_a_fight_in_which_all_fell_is_a_loss() -> Dictionary:
	var errs: Array = []
	for killer: String in ["ally", "hazard"]:
		var rt := _fight("all_fell_" + killer)
		if killer == "ally":
			var ally: Dictionary = _fighters(rt)[0].duplicate(true)
			ally.merge({ "id": "ally_01", "is_ally": true }, true)
			rt.flow_ctx.encounter_ctx.actors.append(ally)
		_win(rt, [0, 1, 2, 3, 4])
		var ectx := rt.flow_ctx.encounter_ctx
		_eq(errs, killer + " kills the last enemy", [ectx.combat_result.get("victory"), ectx.combat_result.get("reason")], [false, "all_echoes_dead"])
		var next: Dictionary = ectx.final_snapshot["actions"]["cta.continue"]
		_eq(errs, "the card leads to the Sanctum", next.get("to"), FlowStateIds.SANCTUM)
		_eq(errs, "the saved result", _saved(rt)["flow"]["pending_result"].get("outcome"), "defeat")
		rt.dispatch(next)
		_eq(errs, "in the Sanctum, nobody Out", [str(rt.flow_machine._current_state_id), _party_is_out(rt)], [FlowStateIds.SANCTUM, false])
	return _result(errs)


static func _t_a_spirit_that_arrives_without_the_party_is_a_loss() -> Dictionary:
	var errs: Array = []
	var spirit := { "id": "guide_spirit_01", "faction": "echo", "is_spirit": true, "is_dead": false }
	var enemy := { "id": "enemy_01", "faction": "enemy", "is_dead": false }
	var state := { "guide_mode": "escort", "destination_reached": true }
	for fallen: bool in [true, false]:
		var got := CombatState.check_end_condition([{ "id": "echo_0001", "faction": "echo", "is_dead": fallen }, spirit, enemy],
			EncounterResolutionModes.GUIDE_SPIRIT, state)
		_eq(errs, "all fell: %s" % fallen, [got["over"], got["victory"], got["reason"]],
			[true, not fallen, "all_echoes_dead" if fallen else "spirit_escorted"])
	return _result(errs)


# ---- Step 6: full heals and the trial recovery ----

static func _t_a_standing_rise_heals_fully() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	var echo := _party_echo(rt, 0)
	HealthService.lose(echo, 100)
	var data := ConfigService.get_balance_data(rt.config_service)
	var event := ProgressionService.execute_rank_up(echo, rt.flow_ctx.campaign_seed, data["progression"], data["summoning"], {}, null, 0)
	_eq(errs, "full", [HealthService.missing_of(echo), echo.has("health_lost")], [0, false])
	_eq(errs, "the event says it healed", event["health_restored"], true)
	var again := ProgressionService.execute_rank_up(echo, rt.flow_ctx.campaign_seed, data["progression"], data["summoning"], {}, null, 0)
	_eq(errs, "a full Echo is not healed", again["health_restored"], false)
	return _result(errs)


## The three outcomes of a rite: accept needs a fitting Thread and a calm Echo, defer a fearful one, reject an opposite Thread.
static func _t_only_an_accepted_rite_heals() -> Dictionary:
	var errs: Array = []
	const Rite := preload("res://tests/WeaveThreadCharacterizationTests.gd")
	for row: Array in [["accept", "courage", 80, 5], ["defer", "courage", 5, 95], ["reject", "acceptance", 80, 5]]:
		var rt: FlowRuntime = Rite._env("health_rite_" + str(row[0]))["runtime"]
		rt.clock = func() -> int: return T0
		Rite._fill_seven(rt)
		var echo: Dictionary = Rite._starter_echo(rt)
		echo["dominant_vector"] = "vanguard"
		echo["emotion"].merge({ "morale_current": row[2], "fear_current": row[3] }, true)
		HealthService.lose(echo, 10)
		var before := HealthService.current_of(echo)
		var threads: Dictionary = Rite._threads(rt)
		var chosen := str(ThreadService.ordered_ids(threads)[3])
		threads[chosen]["virtue"] = row[1]
		rt.flow_ctx.last_snapshot = { "type": FlowStateIds.SANCTUM, "meta": { "t": 0 }, "data": {}, "actions": {} }
		rt.dispatch({ "type": Rite.RITE_START, "echo_id": str(echo["id"]) })
		rt.dispatch({ "type": "weave.select_thread", "thread_id": chosen })
		rt.dispatch({ "type": "weave.begin_rite" })
		var got := rt.flow_ctx.weave_resolution
		_eq(errs, "outcome", got.get("outcome"), row[0])
		var heals := str(row[0]) == "accept"
		_eq(errs, str(row[0]) + ": missing health", HealthService.missing_of(echo), 0 if heals else 10)
		_eq(errs, str(row[0]) + ": numbers in the result", [got.get("health_before"), got.get("health_max")],
			[before, HealthService.max_of(echo)] if heals else [null, null])
		var data: Dictionary = rt.flow_ctx.last_snapshot["data"]
		_eq(errs, str(row[0]) + ": the screen is told", data.get("health_restored", false), heals)
	return _result(errs)


static func _t_the_trial_recovery_is_sent_once() -> Dictionary:
	var errs: Array = []
	for hurt: bool in [true, false]:
		var rt := OnboardingTests._prepare_named_runtime()
		rt.dispatch({ "type": "keeper_intro.call.answer" })
		OnboardingTests._defeat_trial_wound(rt)
		var actor: Dictionary = _fighters(rt)[0]
		var max_hp := int(actor["stats"]["max_hp"])
		if hurt:
			actor["current_hp"] = 7
		rt.dispatch({ "type": "keeper_intro.trial.finish" })
		_eq(errs, "the stored health is full", HealthService.missing_of(_party_echo(rt, 0)), 0)
		for action: Dictionary in [{ "type": "keeper_intro.thread.continue" }, { "type": "keeper_intro.awakening.choose", "choice": "guard" },
				{ "type": "keeper_intro.weave.complete" }]:
			rt.dispatch(action)
		var first: Dictionary = rt.dispatch({ "type": "keeper_intro.complete" })
		_eq(errs, "first Sanctum visit", first["type"], FlowStateIds.SANCTUM)
		_eq(errs, "hurt %s: the recovery" % hurt, first["data"].get("health_recovery"),
			{ "echo_id": str(_party_echo(rt, 0)["id"]), "from": 7, "to": max_hp, "max": max_hp } if hurt else null)
		_eq(errs, "not kept for a rebuild", rt.flow_ctx.last_snapshot["data"].has("health_recovery"), false)
		_go(rt, FlowStateIds.ECHO_PARTY)
		var second: Dictionary = rt.dispatch({ "type": "flow.go_state", "to": FlowStateIds.SANCTUM })
		_eq(errs, "not on the second visit", [second["type"], second["data"].has("health_recovery")], [FlowStateIds.SANCTUM, false])
	return _result(errs)


# ---- Repairs after the check of steps 1 to 5 ----

## Closed with a result card open: everybody heals and the path goes on. A loss after that counts in full.
static func _t_closed_time_moves_the_path_start() -> Dictionary:
	var errs: Array = []
	# [missing at the start of the path, lost on the path before the close, lost after it, loss on the path at the end]
	for row: Array in [[50, 0, 45, 45], [90, 0, 10, 10], [20, 90, 0, 48]]:
		var save := _save_with(row[0])
		var echo: Dictionary = save["sanctum"]["roster"][0]
		HealthService.depart(save, "path", _cfg(), T0)
		HealthService.lose(echo, row[1])
		HealthService.heal_elapsed(save, _cfg(), T0 + 8 * 3600, true)
		HealthService.lose(echo, row[2])
		_eq(errs, str(row), HealthService.path_losses(save).get("echo_h", 0), row[3])
	return _result(errs)


static func _t_a_fighter_who_is_not_in_the_roster_is_skipped() -> Dictionary:
	var errs: Array = []
	var save := _save_with(10)
	var before := save.duplicate(true)
	HealthService.write_fight(save, [{ "id": "echo_gone", "faction": "echo", "current_hp": 1 },
		{ "id": "echo_gone_too", "faction": "echo", "is_dead": true }], { "fallen_share": 0.1 })
	_eq(errs, "nothing written", save, before)
	return _result(errs)


static func _t_the_return_from_a_result_writes_the_file() -> Dictionary:
	var errs: Array = []
	var rt := _fight("return_file")
	_win(rt, [0])
	_go(rt, FlowStateIds.STAGE_EXPLORE)
	rt.dispatch({ "type": "stage.return_home" })
	_eq(errs, "on the result card", str(rt.flow_machine._current_state_id), FlowStateIds.RESOLVE)
	var marks := func() -> Array:
		var sanctum: Dictionary = _saved(rt)["sanctum"]
		return [sanctum.has("health_away"), (sanctum["roster"] as Array).any(func(e: Dictionary) -> bool: return e.has("fallen"))]
	_eq(errs, "the file before: away, one fallen", marks.call(), [true, true])
	_go(rt, FlowStateIds.SANCTUM)
	_eq(errs, "the file after: home, nobody fallen", marks.call(), [false, false])
	return _result(errs)


static func _t_pay_counts_a_stayer_with_the_name_of_a_fallen_echo() -> Dictionary:
	var errs: Array = []
	var rt := _fight("same_name")
	_win(rt, [0])
	_go(rt, FlowStateIds.STAGE_EXPLORE)
	var fallen := _party_echo(rt, 0)
	var stayer := _party_echo(rt, 1)
	stayer["name"] = fallen["name"]
	var stage := RealmService.selected_stage(rt.flow_ctx)
	OutScript.bench(stage["explore_map"], rt.flow_ctx.save_data, str(stayer["id"]))
	RealmService.write_stage_back(rt.flow_ctx, stage)
	_engage_next(rt)
	_eq(errs, "3 seats", _fighters(rt).size(), 3)
	var service := StageSettlementService.new(rt.flow_ctx, rt.config_service, null, null)
	var home := service._echo_home(RealmService.get_active(rt.flow_ctx), ConfigService.get_rewards_cfg(rt.config_service), null, 0)
	_eq(errs, "only the fallen one is lost", [home["alive"], home["started"]], [4, 5])
	return _result(errs)


static func _t_the_rite_screen_and_the_party_rows_get_health() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	var echo := _party_echo(rt, 0)
	HealthService.apply_fall(echo, ConfigService.get_health_cfg(rt.config_service))
	var data: Dictionary = SanctumSnapshotBuilder.build(rt.flow_ctx, 1)["data"]
	var row: Dictionary = data["party_slots"][0]
	_eq(errs, "the row", [row.get("id"), row.get("hp"), row.get("max_hp"), row.get("health_low"), row.get("out_reason")],
		[str(echo["id"]), MAX_HP / 10, MAX_HP, true, "fell"])
	_eq(errs, "the motion numbers", data.get("health_presentation", {}).get("heal_rise_seconds"), 0.8)
	return _result(errs)


## D-36: neither scene holds a bar, so no step of the rite and no Standing card can show one. One line says the heal, only
## after a heal: not at full health and not after Reject (those send no flag, see only_an_accepted_rite_heals).
static func _t_no_health_bar_in_the_rite_or_on_the_standing_card() -> Dictionary:
	var errs: Array = []
	for path: String in ["res://ui/screens/sanctum/WeavingRiteScreen.tscn", "res://ui/overlays/RankUpOverlay.tscn"]:
		var m := StageStopUITests._mount(load(path))
		var screen := m[1] as Control
		_eq(errs, path, screen.find_children("*", "ProgressBar", true, false).filter(func(n: Node) -> bool: return n is HealthBar).size(), 0)
		var line := screen.get_node("%HealthRestoredLabel") as Label
		for healed: bool in [true, false]:
			if screen.has_method("show_reveal"):
				screen.call("show_reveal", { "echo_name": "Efua", "new_standing": 2, "health_restored": healed })
			else:
				var data := { "phase": "aftermath", "selected_echo": { "name": "Efua" } }
				if healed:
					data["health_restored"] = true
				screen.call("set_snapshot", { "type": "flow.weaving_rite", "data": data, "actions": {} })
			_eq(errs, "%s, healed %s" % [path, healed], [line.visible, line.text if healed else ""],
				[healed, "Efua is back to full Health." if healed else ""])
		m[0].free()
	return _result(errs)


# ---- The debug command `health` ----

static func _t_debug_health_sets_a_share_within_limits() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	rt.dispatch({ "type": "debug.health.set", "party": true, "percent": 40 })
	_eq(errs, "party at 40", [HealthService.current_of(_party_echo(rt, 0)), HealthService.current_of(_party_echo(rt, 1))],
		[roundi(HealthService.max_of(_party_echo(rt, 0)) * 0.4), roundi(HealthService.max_of(_party_echo(rt, 1)) * 0.4)])
	rt.dispatch({ "type": "debug.health.set", "echo": str(_party_echo(rt, 0)["id"]), "percent": 1 })
	_eq(errs, "one Echo, at least 1", HealthService.current_of(_party_echo(rt, 0)) >= 1, true)
	var other := HealthService.current_of(_party_echo(rt, 1))
	for bad: int in [0, 101, -5]:
		rt.dispatch({ "type": "debug.health.set", "party": true, "percent": bad })
	_eq(errs, "out of range writes nothing", HealthService.current_of(_party_echo(rt, 1)), other)
	rt.dispatch({ "type": "debug.health.set", "party": true, "percent": 100 })
	_eq(errs, "full again", HealthService.missing_of(_party_echo(rt, 0)) + HealthService.missing_of(_party_echo(rt, 1)), 0)
	_eq(errs, "nobody fell", HealthService.is_fallen(_party_echo(rt, 0)), false)
	return _result(errs)


static func _t_debug_health_is_refused_in_a_fight() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	rt.flow_ctx.last_snapshot = { "type": FlowStateIds.ENCOUNTER, "data": {} }
	rt.dispatch({ "type": "debug.health.set", "party": true, "percent": 10 })
	_eq(errs, "unchanged", HealthService.missing_of(_party_echo(rt, 0)), 0)
	return _result(errs)


static func _t_debug_health_lowered_on_a_path_is_a_new_loss() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	var save: Dictionary = rt.flow_ctx.save_data
	var echo := _party_echo(rt, 0)
	var max_hp := HealthService.max_of(echo)
	HealthService.lose(echo, max_hp / 2)
	HealthService.depart(save, "path", _cfg(), 0)
	_eq(errs, "no loss at the start", HealthService.path_losses(save), {})
	rt.dispatch({ "type": "debug.health.set", "echo": str(echo["id"]), "percent": 10 })
	echo = _party_echo(rt, 0)
	_eq(errs, "the points taken away", int(HealthService.path_losses(save).get(str(echo["id"]), 0)),
		(max_hp - max_hp / 2) - roundi(max_hp * 0.1))
	return _result(errs)


## The F1 `health` command (set and show) refuses outside a debug build, before the dispatch. core/ holds no build gate.
static func _t_the_console_health_command_is_gated_to_debug_builds() -> Dictionary:
	var errs: Array = []
	var src := FileAccess.get_file_as_string("res://ui/AppRoot.gd")
	var start := src.find("func _run_health_command(")
	if start < 0:
		return { "ok": false, "error": "_run_health_command not found" }
	var end := src.find("\nfunc ", start + 10)
	var body := src.substr(start, end - start if end > 0 else src.length() - start)
	var gate := body.find("OS.is_debug_build()")
	var dispatch := body.find("runtime.dispatch")
	_eq(errs, "the debug-build check comes before runtime.dispatch", gate >= 0 and dispatch >= 0 and gate < dispatch, true)
	var core := FileAccess.get_file_as_string("res://core/runtime/controllers/DebugController.gd")
	_eq(errs, "no build gate in core/", core.contains("is_debug_build"), false)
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


# ---- Step 9: health on every screen ----

static func _t_health_fields_exist_only_while_they_mean_something() -> Dictionary:
	var errs: Array = []
	var cfg := _cfg()
	_eq(errs, "full", HealthService.view(_echo(), cfg), { "hp": 120, "max_hp": 120 })
	_eq(errs, "35 percent is not low", HealthService.view(_echo(78), cfg), { "hp": 42, "max_hp": 120 })
	_eq(errs, "one point less is low", HealthService.view(_echo(79), cfg), { "hp": 41, "max_hp": 120, "health_low": true })
	var fallen := _echo()
	HealthService.apply_fall(fallen, { "fallen_share": 0.1 })
	_eq(errs, "fallen", HealthService.view(fallen, cfg), { "hp": 12, "max_hp": 120, "health_low": true, "out_reason": "fell" })
	_eq(errs, "0 is not low", HealthService.is_low(0, 120, cfg), false)
	return _result(errs)


## The health fields of the row called `name`.
static func _row_health(rows: Array, name: String) -> Dictionary:
	for row: Dictionary in rows:
		if str(row.get("name", "")) == name:
			var out: Dictionary = {}
			for key: String in ["hp", "max_hp", "health_low", "out_reason", "benched"]:
				if row.has(key):
					out[key] = row[key]
			return out
	return { "missing": name }


## { screen: rows } of the five screens with a party list outside a fight.
static func _screens(rt: FlowRuntime) -> Dictionary:
	var out: Dictionary = {}
	for row: Array in [[FlowStateIds.STAGE_MAP, "party_preview"], [FlowStateIds.STAGE, "party_preview"], [FlowStateIds.STAGE_EXPLORE, "party_preview"],
			[FlowStateIds.ECHO_PARTY, "echoes"], [FlowStateIds.SANCTUM, "echo_detail_roster"]]:
		rt.flow_machine.transition(str(row[0]), rt.flow_ctx, rt.logger, 0, "test.screen")
		var snap := rt.flow_ctx.last_snapshot
		out[row[0]] = (snap["data"] as Dictionary).get(row[1], []) if str(snap.get("type", "")) == str(row[0]) else []
	return out


static func _t_every_screen_gets_health_and_the_low_flag() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	var low := _party_echo(rt, 0)
	var well := _party_echo(rt, 1)
	var max_hp := HealthService.max_of(low)
	HealthService.lose(low, max_hp - 3)
	HealthService.lose(well, 1)
	var screens := _screens(rt)
	for screen: String in screens:
		_eq(errs, screen + ": low", _row_health(screens[screen], str(low["name"])), { "hp": 3, "max_hp": max_hp, "health_low": true })
		_eq(errs, screen + ": one point down", _row_health(screens[screen], str(well["name"])), { "hp": HealthService.max_of(well) - 1, "max_hp": HealthService.max_of(well) })
	return _result(errs)


static func _t_every_screen_says_why_she_is_out() -> Dictionary:
	var errs: Array = []
	var rt := _party_runtime()
	var fell := _party_echo(rt, 0)
	var stayed := _party_echo(rt, 1)
	HealthService.apply_fall(fell, _cfg())
	for to: String in [FlowStateIds.STAGE_MAP, FlowStateIds.STAGE]:
		rt.flow_machine.transition(to, rt.flow_ctx, rt.logger, 0, "test.screen")
		_eq(errs, to + ": fell", _row_health(rt.flow_ctx.last_snapshot["data"]["party_preview"], str(fell["name"])).get("out_reason"), "fell")
	rt.flow_machine.transition(FlowStateIds.STAGE_EXPLORE, rt.flow_ctx, rt.logger, 0, "test.screen")
	var stage := RealmService.selected_stage(rt.flow_ctx)
	stage["explore_map"][OutScript.BENCH_KEY] = [str(fell["id"]), str(stayed["id"])]
	RealmService.write_stage_back(rt.flow_ctx, stage)
	var path: Array = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)["data"]["party_preview"]
	_eq(errs, "path: a fall wins over staying", [_row_health(path, str(fell["name"])).get("out_reason"), _row_health(path, str(fell["name"])).get("benched")], ["fell", true])
	_eq(errs, "path: stayed", [_row_health(path, str(stayed["name"])).get("out_reason"), _row_health(path, str(stayed["name"])).get("benched")], ["stayed", true])
	var home: Array = VentureResolveSnapshotBuilder.build_scout_return_snapshot(rt.flow_ctx, 1)["data"]["actors"]
	_eq(errs, "the way home: both reasons", [_row_health(home, str(fell["name"])).get("out_reason"), _row_health(home, str(stayed["name"])).get("out_reason")], ["fell", "stayed"])
	_eq(errs, "the way home: each has a bar", home.all(func(r: Dictionary) -> bool: return r.has("hp") and r.has("max_hp")), true)
	return _result(errs)


static func _t_the_fight_flags_low_health_on_both_sides() -> Dictionary:
	var errs: Array = []
	var rt := _fight("flags")
	var foe: Dictionary = _fighters(rt, "enemy")[0]
	foe["current_hp"] = 1
	foe["stats"]["max_hp"] = 100
	_fighters(rt)[0]["current_hp"] = 1
	_kill(_fighters(rt)[1])
	var rows: Array = EncounterSnapshotBuilder.build_round_snapshot(rt.flow_ctx, 1)["data"]["actors"]
	var flag := func(id: String) -> Array:
		var row: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r["id"] == id)[0]
		return [row["hp"], row.has("health_low"), row.has("out_reason")]
	_eq(errs, "an enemy", flag.call(str(foe["id"])), [1, true, false])
	_eq(errs, "an Echo", flag.call(str(_fighters(rt)[0]["id"])), [1, true, false])
	_eq(errs, "she fell: 0 while the fight is shown", flag.call(str(_fighters(rt)[1]["id"])), [0, false, false])
	_eq(errs, "unhurt", flag.call(str(_fighters(rt)[2]["id"]))[1], false)
	return _result(errs)


## The fight showed 0. The card shows the 10 percent she keeps.
static func _t_the_result_card_shows_the_health_she_keeps() -> Dictionary:
	var errs: Array = []
	var rt := _fight("card")
	_win(rt, [0])
	var rows: Array = rt.flow_ctx.last_snapshot["data"]["actors"]
	var fell := _party_echo(rt, 0)
	_eq(errs, "fixture: the result card", str(rt.flow_ctx.last_snapshot["type"]), FlowStateIds.RESOLVE)
	_eq(errs, "she fell", _row_health(rows, str(fell["name"])), { "hp": HealthService.max_of(fell) / 10, "max_hp": HealthService.max_of(fell), "health_low": true, "out_reason": "fell" })
	var other := _party_echo(rt, 1)
	_eq(errs, "another fighter", _row_health(rows, str(other["name"]))["hp"], HealthService.current_of(other))
	return _result(errs)
