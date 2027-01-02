# res://tests/RealmGrowthTests.gd
# Realm growth: position (RealmService), RealmGrowthRules, its config block, and the wiring in
# EncounterSetupService and CombatRoundSpawnService.
# Expected numbers are the shipped design values of data.combat.realm_growth, written out by hand.

extends RefCounted
class_name RealmGrowthTests

const Rules = preload("res://core/combat/RealmGrowthRules.gd")


static func register(runner: CoreTestRunner) -> void:
	for name: String in [
		"position_counts_finished_realms", "position_stored_at_creation", "position_survives_save",
		"position_absent_is_computed_not_written", "replay_keeps_position", "enemy_level_table", "party_never_changes_enemies",
		"enemy_strength_table", "number_factor_table", "specials_are_paid_in_strength", "health_draw", "later_arrivals_have_start_level", "quarry_keeps_level",
		"enemy_count_by_stage_share", "enemy_count_follows_party", "ally_is_not_counted",
		"one_addition_at_two_enemies", "seven_enemies_have_start_cells", "objective_values", "objective_stage_override_wins",
		"neighbour_positions_differ", "setup_uses_position", "opening_realm_has_no_growth",
		"form_blends_traits", "brute_budget_table", "strong_steps_differ_and_repeat", "guest_rule",
		"one_golem_per_realm", "setup_replay_guest_and_intro",
		"invalid_block_refused_and_ids_sorted", "endure_last_attack_carries_the_force",
		"realm_order_is_equal", "config_validator", "block_absent_keeps_recorded_fight",
		"guide_spirit_switch",
	]:
		runner.register_test("realm_growth/" + name, Callable(RealmGrowthTests, "_t_" + name))


# ─── Helpers ────────────────────────────────────────────────────────────────

static func _result(errors: Array) -> Dictionary:
	return { "ok": errors.is_empty(), "error": "; ".join(PackedStringArray(errors)) }


static func _eq(errors: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		errors.append("%s: got %s, expected %s" % [label, str(got), str(want)])


static func _config() -> ConfigService:
	var config := ConfigService.new()
	config.load_balance()
	config.load_actors()
	config.load_realms()
	return config


static func _cfg() -> Dictionary:
	return ConfigService.get_realm_growth_cfg(_config())


static func _run(completed: bool, run_count: int = 0) -> Dictionary:
	return { "status": "completed" if completed else "active", "is_completed": completed, "run_count": run_count }


static func _ctx(realms: Dictionary) -> FlowContext:
	var ctx := FlowContext.new()
	ctx.config_service = _config()
	ctx.campaign_seed = CampaignSeed.new(42)
	ctx.logger = StructuredLogger.new()
	ctx.logger.set_level("off")
	ctx.save_data = { "realms": realms }
	return ctx


static func _growth(position: int, t: float) -> Dictionary:
	return { "position": position, "t": t, "cfg": _cfg() }


static func _params(mode: String, position: int, t: float, stage_params: Dictionary = {}) -> Dictionary:
	var modes: Dictionary = ConfigService.get_objective_modes_cfg(_config())
	return EncounterSetupService.resolve_objective_params(mode, modes[mode], position, stage_params, _growth(position, t))


## A real fight setup in realm.01 at the given position and stage.
static func _enter(mode: String, position: int, stage: int, tag: String, model: Dictionary = {},
		encounter_id: String = "", party: int = 5) -> Dictionary:
	var env: Dictionary = FlowFingerprintTests._setup_encounter(mode, "growth_" + tag)
	var ctx: FlowContext = env["flow_ctx"]
	ctx.save_data["sanctum"]["active_party_ids"] = (env["party_ids"] as Array).slice(0, party)
	RealmService.get_active(ctx)["difficulty_position"] = position
	RealmService.get_active(ctx).merge(model, true)
	if not encounter_id.is_empty():
		ctx.encounter_id = encounter_id
	ctx.stage_id = "stage.%d" % stage
	ctx.encounter_ctx = null
	ctx.encounter_machine = null
	FlowEncounterState.new().enter(ctx, 0)
	env["ectx"] = ctx.encounter_ctx
	return env


static func _enemy_levels(actors: Array) -> Array:
	var levels: Array = []
	for a: Dictionary in actors:
		if str(a.get("faction", "")) == "enemy":
			levels.append(int(a["level"]))
	return levels


# ─── Position ───────────────────────────────────────────────────────────────

static func _t_position_counts_finished_realms() -> Dictionary:
	var errors: Array = []
	var others: Dictionary = {}
	for n in range(10):
		others["other.%d" % n] = _run(true)
	# [label, realms, realm_id, position]
	for c: Array in [
		["first", {}, "realm.01", 1],
		["second", { "realm.01": _run(true) }, "realm.02", 2],
		["second, other order", { "realm.02": _run(true) }, "realm.01", 2],
		["first not finished", { "realm.01": _run(false) }, "realm.02", 1],
		["replay, second not done", { "realm.01": _run(true) }, "realm.01", 1],
		["replay, second done", { "realm.01": _run(true), "realm.02": _run(true) }, "realm.01", 2],
		["other Realm in replay", { "realm.01": _run(false, 1) }, "realm.02", 2],
		["opening Realm", { "realm.01": _run(true) }, "realm.prologue", 0],
		["opening Realm and intro container do not count",
			{ "realm.prologue": _run(true), "prologue.first": { "id": "prologue.first", "run_index": 0 } }, "realm.01", 1],
		["ten others", others, "realm.01", 10],
	]:
		_eq(errors, c[0], RealmService.compute_position(c[1], c[2]), c[3])
	return _result(errors)


static func _t_position_stored_at_creation() -> Dictionary:
	var errors: Array = []
	var ctx := _ctx({ "realm.02": _run(true) })
	var model := RealmService.get_or_create("realm.01", ctx, 1)
	_eq(errors, "second Realm", model.get("difficulty_position"), 2)
	# Realm 02 leaves the finished set while Realm 01 is in progress: the stored value stays.
	ctx.save_data["realms"].erase("realm.02")
	_eq(errors, "in progress", RealmService.difficulty_position(
		RealmService.get_or_create("realm.01", ctx, 2), ctx.save_data["realms"]), 2)
	_eq(errors, "opening Realm", RealmService.get_or_create("realm.prologue", ctx, 3).get("difficulty_position"), 0)
	return _result(errors)


static func _t_position_survives_save() -> Dictionary:
	var errors: Array = []
	var path := TestSaveHarness.fresh_save_path("realm_growth_position.json")
	var save := SaveService.make_new_save(12346)
	var ctx := _ctx({ "realm.02": _run(true) })
	save["realms"] = { "realm.01": RealmService.get_or_create("realm.01", ctx, 1) }
	if not SaveService.save_to_file(path, save):
		return { "ok": false, "error": "save refused" }
	var loaded: Dictionary = SaveService.load_from_file(path)["data"]
	# The computed value for this save is 1, so 2 can only come from the stored field.
	_eq(errors, "after load", RealmService.difficulty_position(loaded["realms"]["realm.01"], loaded["realms"]), 2)
	return _result(errors)


static func _t_position_absent_is_computed_not_written() -> Dictionary:
	var errors: Array = []
	var model := RealmModel.make("realm.01", "n", "courage", "d", 1, 3, 0, 0)
	_eq(errors, "make() default", model["difficulty_position"], -1)
	model.erase("difficulty_position")
	var realms := { "realm.01": model, "realm.02": _run(true) }
	var before := realms.duplicate(true)
	_eq(errors, "old model", RealmService.difficulty_position(model, realms), 2)
	_eq(errors, "save data", realms, before)
	_eq(errors, "old model is valid", RealmModel.validate(model), true)
	return _result(errors)


static func _t_replay_keeps_position() -> Dictionary:
	var errors: Array = []
	var ctx := _ctx({})
	var model := RealmService.get_or_create("realm.01", ctx, 1)
	_eq(errors, "first entry", model.get("difficulty_position"), 1)
	model["status"] = "completed"
	model["is_completed"] = true
	ctx.save_data["realms"]["realm.02"] = _run(true)
	ctx.save_data["realms"]["realm.03"] = _run(true)
	var replay := RealmService.get_or_create("realm.01", ctx, 2)
	_eq(errors, "replay", [replay.get("run_count"), replay.get("difficulty_position")], [1, 1])
	return _result(errors)


# ─── Enemy level ────────────────────────────────────────────────────────────

static func _t_enemy_level_table() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	var want: Array = [[1.0, 2.5], [2.5, 4.0], [4.0, 5.5], [5.5, 7.0], [7.0, 8.5], [8.5, 10.0], [10.0, 11.5],
		[11.5, 13.0], [13.0, 14.5], [15.0, 16.5]]
	for p in range(1, 11):
		_eq(errors, "position %d" % p, [Rules.enemy_level(cfg, p, 0.0, 0)["level"],
			Rules.enemy_level(cfg, p, 1.0, 0)["level"]], want[p - 1])
	# A replay adds nothing until step B.
	_eq(errors, "replay", Rules.enemy_level(cfg, 5, 0.0, 3)["level"], 7.0)
	return _result(errors)

static func _t_party_never_changes_enemies() -> Dictionary:
	var errors: Array = []
	var rows: Array = []
	for standing: int in [1, 9]:
		var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "growth_party")
		var ctx: FlowContext = env["flow_ctx"]
		for echo: Dictionary in ctx.save_data["sanctum"]["roster"]:
			echo["rank"] = standing
			echo["level"] = 5 if standing > 1 else 1
			echo["stats"]["atk"] = 10 * standing
		RealmService.get_active(ctx)["difficulty_position"] = 5
		var ectx := _enter_realm(env, "realm.01", 0, 0, EncounterResolutionModes.COMBAT)
		rows.append(ectx.actors.filter(func(a: Dictionary) -> bool: return a.get("faction", "") == "enemy").map(
			func(a: Dictionary) -> Array: return [a["id"], a["level"], a["stats"]]))
	_eq(errors, "strong party against weak party", rows[1], rows[0])
	_eq(errors, "enemies present", rows[0].is_empty(), false)
	return _result(errors)

static func _strength_cfg() -> Dictionary:
	return _config().get_balance()["data"]["combat"]["enemy_strength"]


## The approved tables of balance core point 7: basic enemy, Brute (first stage) and Golem (last stage).
## One difference: defence 6.5 rounds up to 7 here (the Golem at level 2.5); the design table shows 6.
static func _t_enemy_strength_table() -> Dictionary:
	var errors: Array = []
	var birth: Dictionary = _config().get_balance()["data"]["summoning"]["birth_stats"]
	# [type, level, form, health, attack, defence, speed]
	for c: Array in [
		["dust_wanderer", 1.0, 1.0, 76, 12, 5, 6], ["dust_wanderer", 2.5, 1.0, 83, 13, 5, 7],
		["dust_wanderer", 15.0, 1.0, 181, 39, 8, 11], ["dust_wanderer", 16.5, 1.0, 199, 44, 8, 11],
		["vale_brute", 1.0, 0.4, 79, 15, 5, 6], ["vale_brute", 7.0, 0.9, 120, 30, 7, 7],
		["vale_brute", 15.0, 1.0, 199, 62, 9, 10], ["hollow_golem", 2.5, 0.4, 89, 19, 7, 6],
		["hollow_golem", 8.5, 0.67, 135, 38, 9, 7], ["hollow_golem", 16.5, 1.0, 232, 93, 11, 9],
	]:
		var got: Dictionary = EnemyStrengthRules.stats(_strength_cfg(), birth, c[0], c[1], c[2])
		_eq(errors, "%s level %.1f" % [c[0], c[1]], [got["max_hp"], got["atk"], got["def"], got["speed"]],
			[c[3], c[4], c[5], c[6]])
	return _result(errors)


static func _t_number_factor_table() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	var spawn: Dictionary = _config().get_balance()["data"]["combat"]["enemy_spawn_config"]
	# [position, t, party, weight, count, factor]
	for c: Array in [
		[1, 0.0, 4, 0.75, 2, 1.2], [5, 0.0, 4, 0.75, 3, 0.92], [5, 0.0, 4, 1.0, 4, 0.92],
		[1, 0.0, 1, 0.5, 1, 0.75], [10, 1.0, 9, 1.0, 7, 1.0], [1, 1.0, 2, 0.75, 2, 0.7875],
	]:
		_eq(errors, "%s count" % str(c), Rules.enemy_count(cfg, spawn, c[0], c[1], c[2], c[3]), c[4])
		var factor: float = Rules.number_factor(cfg, c[0], c[1], c[2], c[3])
		if not is_equal_approx(factor, c[5]):
			errors.append("%s factor %f" % [str(c), factor])
	return _result(errors)


static func _t_specials_are_paid_in_strength() -> Dictionary:
	var errors: Array = []
	var w := "enemy.dust_wanderer"
	var b := "enemy.vale_brute"
	var g := "enemy.hollow_golem"
	# [units as [template, form], expected scales]
	for c: Array in [
		[[[b, 1.0], [w, 1.0], [w, 1.0], [w, 1.0]], [1.0, 0.891, 0.891, 0.891]],
		[[[g, 1.0], [w, 1.0]], [1.0, 0.433]],
		[[[b, 1.0], [b, 1.0]], [0.754, 0.754]],
		[[[g, 1.0]], [0.638]],
		[[[w, 1.0], [w, 1.0]], [1.0, 1.0]],
	]:
		var units: Array = c[0].map(func(u: Array) -> Dictionary: return { "template_id": u[0], "form": u[1] })
		EnemyStrengthRules.balance_group(_strength_cfg(), units)
		_eq(errors, str(c[0]), units.map(func(u: Dictionary) -> float: return snappedf(u["scale"], 0.001)), c[1])
		var total := 0.0
		for unit: Dictionary in units:
			total += EnemyStrengthRules.strength(_strength_cfg(), unit) * float(unit["scale"])
		if not is_equal_approx(total, float(units.size())):
			errors.append("%s total strength %f" % [str(c[0]), total])
	return _result(errors)


## Each enemy has its own health, fixed by the campaign, the fight and its id.
static func _t_health_draw() -> Dictionary:
	var errors: Array = []
	var cfg := _strength_cfg()
	var seed_42 := CampaignSeed.new(42)
	var seen: Dictionary = {}
	for n in range(40):
		var mul := EnemyStrengthRules.health_mul(cfg, seed_42, "fight", "enemy_%d" % n)
		if mul < 0.92 or mul > 1.08:
			errors.append("draw %f outside the limits" % mul)
		_eq(errors, "same input", EnemyStrengthRules.health_mul(cfg, seed_42, "fight", "enemy_%d" % n), mul)
		seen[snappedf(mul, 0.001)] = true
	_eq(errors, "draws differ", seen.size() > 20, true)
	var env := _enter(EncounterResolutionModes.COMBAT, 10, 0, "draw")
	var health: Array = (env["ectx"] as EncounterContext).actors.filter(
		func(a: Dictionary) -> bool: return a.get("faction", "") == "enemy" and a["name"] == "Dust Wanderer").map(
		func(a: Dictionary) -> int: return a["stats"]["max_hp"])
	_eq(errors, "enemies of one fight differ", health.size() > 1 and health.min() < health.max(), true)
	return _result(errors)

static func _t_later_arrivals_have_start_level() -> Dictionary:
	var errors: Array = []
	# Position 5, first stage: level 7.
	var env := _enter(EncounterResolutionModes.RECOVER, 5, 0, "recover")
	var ectx: EncounterContext = env["ectx"]
	var start := _enemy_levels(ectx.actors)
	_eq(errors, "RECOVER start levels", start, [7, 7, 7])
	(env["runtime"] as FlowRuntime).dispatch({ "type": "combat.init" })
	ectx.combat_state["round_counter"] = 2
	var before := ectx.actors.size()
	var service := CombatRoundSpawnService.new(env["flow_ctx"], env["runtime"].config_service, env["runtime"].logger)
	service.apply_reinforcement_round(ectx, 0)
	_eq(errors, "reinforcement", _enemy_levels(ectx.actors.slice(before)), [7])

	env = _enter(EncounterResolutionModes.ENDURE, 5, 0, "endure")
	ectx = env["ectx"]
	start = _enemy_levels(ectx.actors)
	if start.is_empty() or start.any(func(l: int) -> bool: return l != 7):
		errors.append("ENDURE first half levels %s" % str(start))
	service = CombatRoundSpawnService.new(env["flow_ctx"], env["runtime"].config_service, env["runtime"].logger)
	_eq(errors, "ENDURE arrival", _enemy_levels(service.spawn_endure_arrival(ectx, ectx.objective_params, 1, 2, 0)), [7, 7])
	return _result(errors)


static func _t_quarry_keeps_level() -> Dictionary:
	var errors: Array = []
	var env := _enter(EncounterResolutionModes.PURSUE, 5, 0, "pursue")
	_eq(errors, "quarry", _enemy_levels((env["ectx"] as EncounterContext).actors), [1])
	return _result(errors)


# ─── Count and objectives ───────────────────────────────────────────────────

static func _t_enemy_count_by_stage_share() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	cfg.erase("party_enemy_ratio")
	var spawn: Dictionary = _config().get_balance()["data"]["combat"]["enemy_spawn_config"]
	# No party_enemy_ratio: the count before the party rule, for any party size.
	# Position 1. Position 2 and later start with one more enemy, cap 4.
	var want := {
		1: [2], 3: [2, 3, 4], 4: [2, 2, 3, 4], 5: [2, 2, 3, 4, 4], 6: [2, 2, 2, 3, 4, 4], 7: [2, 2, 2, 3, 3, 4, 4],
	}
	for stages: int in want:
		var first: Array = []
		var later: Array = []
		for s in range(stages):
			var t := Rules.stage_share(s, stages)
			first.append(Rules.enemy_count(cfg, spawn, 1, t, 5))
			later.append(Rules.enemy_count(cfg, spawn, 7, t, 2))
		_eq(errors, "%d stages" % stages, first, want[stages])
		_eq(errors, "%d stages, position 7" % stages, later, want[stages].map(func(n: int) -> int: return mini(n + 1, 4)))
	return _result(errors)


static func _t_enemy_count_follows_party() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	var spawn: Dictionary = _config().get_balance()["data"]["combat"]["enemy_spawn_config"]
	# party -> [first stage, last stage] at positions 1, 5 and 10
	var want := {
		1: [[1, 1], [1, 1], [1, 1]], 2: [[2, 2], [2, 2], [2, 3]], 3: [[2, 3], [3, 4], [3, 4]],
		4: [[3, 4], [4, 5], [4, 5]], 5: [[4, 5], [5, 6], [5, 7]],
	}
	for party: int in want:
		var got: Array = []
		for position: int in [1, 5, 10]:
			got.append([Rules.enemy_count(cfg, spawn, position, 0.0, party),
				Rules.enemy_count(cfg, spawn, position, 1.0, party)])
		_eq(errors, "party %d" % party, got, want[party])
	_eq(errors, "no party, cap", [Rules.enemy_count(cfg, spawn, 1, 0.0, 0),
		Rules.enemy_count(cfg, spawn, 10, 1.0, 9)], [1, 7])
	# The wiring: 2 and 5 Echoes in the same fight.
	for c: Array in [[2, 1], [5, 3]]:
		var env := _enter(EncounterResolutionModes.RECOVER, 5, 0, "party", {}, "", c[0])
		_eq(errors, "setup with %d Echoes" % c[0], _enemy_levels((env["ectx"] as EncounterContext).actors).size(), c[1])
	return _result(errors)


static func _t_ally_is_not_counted() -> Dictionary:
	var errors: Array = []
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "growth_ally")
	var ctx: FlowContext = env["flow_ctx"]
	ctx.save_data["sanctum"]["active_party_ids"] = (env["party_ids"] as Array).slice(0, 3)
	RealmService.get_active(ctx)["difficulty_position"] = 5
	var stage: Dictionary = RealmService.selected_stage(ctx)
	stage["explore_map"]["ally_contact"] = { "id": "contact.ally.count", "name": "Test Ally" }
	stage["explore_map"]["ally_consumed_in_encounter"] = false
	RealmService.write_stage_back(ctx, stage)
	var ectx := _enter_realm(env, "realm.01", 0, 0, EncounterResolutionModes.COMBAT)
	_eq(errors, "ally in the fight", ectx.actors.filter(func(a: Dictionary) -> bool: return a.get("is_ally", false)).size(), 1)
	# 3 Echoes at position 5, first stage, weight 0.75: 2. With the ally as a 4th it would be 3.
	_eq(errors, "enemies", _enemy_levels(ectx.actors).size(), 2)
	return _result(errors)


static func _t_one_addition_at_two_enemies() -> Dictionary:
	var errors: Array = []
	for p in range(7, 11):
		var two := _force(p, "courage", {}, 2)
		var brutes: Array = two["units"].filter(func(u: Dictionary) -> bool: return u["template_id"] == "enemy.vale_brute")
		_eq(errors, "position %d, 2 enemies" % p, [brutes.size(), two["units"].size()], [1, 2])
		_eq(errors, "position %d, 3 enemies" % p, _force(p, "courage", {}, 3)["units"].filter(
			func(u: Dictionary) -> bool: return u["template_id"] == "enemy.vale_brute").size(), 2)
	return _result(errors)


## The most enemies the shipped values give (5 Echoes, last stage): legal and separate start cells, on the
## board of position 10 and on the smallest board with growth (position 1).
static func _t_seven_enemies_have_start_cells() -> Dictionary:
	var errors: Array = []
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "growth_cells")
	var ctx: FlowContext = env["flow_ctx"]
	for campaign_seed in range(1, 4):
		for realm_id: String in ["realm.01", "realm.02"]:
			ctx.campaign_seed = CampaignSeed.new(campaign_seed)
			ctx.save_data["realms"].erase(realm_id)
			var model: Dictionary = RealmService.get_or_create(realm_id, ctx, 0)
			var last := int(model["stage_count"]) - 1
			# The last fight of the last stage has the full weight.
			var boss := EnemyForceService.boss_objective_index(model["stages"], last + 1)
			for c: Array in [[10, 7], [1, 5]]:
				model["difficulty_position"] = c[0]
				# PROTECT moves the start enemies after the seeded placement.
				for mode: String in [EncounterResolutionModes.COMBAT, EncounterResolutionModes.PROTECT]:
					var ectx := _enter_realm(env, realm_id, last, boss, mode)
					var tag := "seed %d %s position %d %s" % [campaign_seed, realm_id, c[0], mode]
					var walkable: Dictionary = StageTerrain.walkable_set(ectx.terrain)
					var cells: Dictionary = {}
					var ids: Dictionary = {}
					for a: Dictionary in ectx.actors:
						var cell := "%d,%d" % [a["grid_pos"]["col"], a["grid_pos"]["row"]]
						if not walkable.has(cell) or cells.has(cell):
							errors.append("%s: %s on a bad cell %s" % [tag, a["id"], cell])
						cells[cell] = true
						ids[a["id"]] = true
					_eq(errors, tag + " enemies, ids", [_enemy_levels(ectx.actors).size(), ids.size()], [c[1], ectx.actors.size()])
	return _result(errors)


static func _t_objective_values() -> Dictionary:
	var errors: Array = []
	# position -> [t, hold, guard, object health, interval, total, enemies per Echo, relief]
	for c: Array in [
		[1, 0.0, 6, 7, 100, 2, 4, 0.9, 15], [1, 1.0, 6, 7, 100, 2, 4, 1.1, 15],
		[5, 0.0, 8, 9, 164, 2, 4, 1.18, 13], [2, 1.0, 7, 8, 116, 2, 4, 1.17, 15],
		[8, 0.0, 8, 9, 212, 1, 6, 1.39, 12], [10, 0.0, 8, 9, 244, 1, 6, 1.53, 11], [10, 1.0, 8, 9, 244, 1, 6, 1.73, 11],
	]:
		var recover := _params("recover", c[0], c[1])
		var protect := _params("protect", c[0], c[1])
		var endure := _params("endure", c[0], c[1])
		var tag := "position %d t %.1f" % [c[0], c[1]]
		_eq(errors, tag, [recover["hold_rounds"], protect["duration_turns"], protect["entity_max_hp"]], [c[2], c[3], c[4]])
		for params: Dictionary in [recover, protect]:
			_eq(errors, tag + " arrivals", [params["reinforce_interval"], params["reinforce_max_total"]], [c[5], c[6]])
		if not is_equal_approx(endure["enemies_per_echo"], c[7]):
			errors.append("%s: enemies per Echo %s" % [tag, str(endure["enemies_per_echo"])])
		_eq(errors, tag + " relief", [endure["phase_fear_relief"], endure["enemies_base"], endure["duration_turns"]], [c[8], 1.0, 12])
	return _result(errors)


static func _t_objective_stage_override_wins() -> Dictionary:
	var errors: Array = []
	_eq(errors, "hold", _params("recover", 10, 1.0, { "hold_rounds": 3 })["hold_rounds"], 3)
	_eq(errors, "endure length", _params("endure", 10, 1.0, { "attack_count": 4 })["duration_turns"], 16)
	return _result(errors)


static func _t_neighbour_positions_differ() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	for t: float in [0.0, 1.0]:
		var last: Array = []
		for p in range(1, 11):
			var row: Array = [Rules.enemy_level(cfg, p, t, 0)["level"]]
			for mode: String in ["recover", "protect", "endure"]:
				row.append(Rules.objective_params(cfg, mode, p, t))
			if row == last:
				errors.append("positions %d and %d are equal at t %.0f" % [p - 1, p, t])
			if not last.is_empty() and float(row[0]) <= float(last[0]):
				errors.append("enemy level does not rise at position %d, t %.0f" % [p, t])
			last = row
	return _result(errors)


static func _t_setup_uses_position() -> Dictionary:
	var errors: Array = []
	var env := _enter(EncounterResolutionModes.PROTECT, 4, 0, "protect")
	var ectx: EncounterContext = env["ectx"]
	_eq(errors, "board", ectx.terrain["bounds"], { "w": 20, "h": 16 })
	_eq(errors, "guard, health", [ectx.objective_params["duration_turns"], ectx.objective_params["entity_max_hp"]], [8, 148])
	var last := int(RealmService.get_active(env["flow_ctx"])["stage_count"]) - 1
	env = _enter(EncounterResolutionModes.PROTECT, 4, last, "protect_last")
	# 5.5 at position 4, + 1.5 for the last stage.
	_eq(errors, "last stage level", (env["ectx"] as EncounterContext).objective_params["enemy_level"], 7.0)
	return _result(errors)


## guide_spirit_growth false: enemy_spawn_config decides (0 finished Realms: 2 plain enemies of level 1), at every position.
static func _t_guide_spirit_switch() -> Dictionary:
	var errors: Array = []
	var env := _enter(EncounterResolutionModes.GUIDE_SPIRIT, 4, 0, "guide_off")
	var ectx: EncounterContext = env["ectx"]
	var spawn: Dictionary = (env["flow_ctx"] as FlowContext).config_service._balance["data"]["combat"]["enemy_spawn_config"]
	_eq(errors, "off, enemies", _enemy_levels(ectx.actors), [1, 1].slice(0, int(spawn["base_count_by_completion_index"]["0"])))
	_eq(errors, "off, enemy_level key", ectx.objective_params.has("enemy_level"), false)
	var growth: Dictionary = (env["flow_ctx"] as FlowContext).config_service._balance["data"]["combat"]["realm_growth"]
	_eq(errors, "shipped value", growth["guide_spirit_growth"], false)
	growth["guide_spirit_growth"] = true
	ectx = _enter_realm(env, "realm.01", 0, 0, EncounterResolutionModes.GUIDE_SPIRIT)
	_eq(errors, "on, level", _enemy_levels(ectx.actors).max() > 1, true)
	_eq(errors, "on, more enemies", _enemy_levels(ectx.actors).size() > 2, true)
	_eq(errors, "on, enemy_level key", ectx.objective_params.has("enemy_level"), true)
	return _result(errors)


static func _t_opening_realm_has_no_growth() -> Dictionary:
	var errors: Array = []
	var env := _enter(EncounterResolutionModes.RECOVER, 0, 2, "opening")
	var ectx: EncounterContext = env["ectx"]
	_eq(errors, "enemy_level key", ectx.objective_params.has("enemy_level"), false)
	_eq(errors, "hold", ectx.objective_params["hold_rounds"], 5)
	_eq(errors, "board", ectx.terrain["bounds"], { "w": 14, "h": 12 })
	_eq(errors, "levels", _enemy_levels(ectx.actors).max(), 1)
	return _result(errors)


# ─── Strength budget ────────────────────────────────────────────────────────

static func _strong_ids(actors: Array, template_id: String) -> Array:
	return actors.filter(func(a: Dictionary) -> bool:
		return str(a.get("id", "")).begins_with(template_id)).map(func(a: Dictionary) -> String: return str(a["id"]))


static func _force(position: int, virtue: String, stage: Dictionary, n: int, level: float = 9.0, met: Array = []) -> Dictionary:
	return EnemyForceService.plan(_cfg(), position, virtue, stage, n, level, met)


static func _boss_stage(index: int, count: int) -> Dictionary:
	return { "index": index, "count": count, "has_boss": true, "is_boss_fight": index == count - 1 }


## Enters one fight of `realm_id` with the saved `realms` and lets the stage objective choose the mode.
static func _enter_realm(env: Dictionary, realm_id: String, stage: int, objective: int, mode: String = "") -> EncounterContext:
	var ctx: FlowContext = env["flow_ctx"]
	ctx.realm_id = realm_id
	ctx.stage_id = "stage.%d" % stage
	ctx.encounter_id = "%s.stage.%d.obj%d" % [realm_id, stage, objective]
	ctx.active_encounter_objective_index = objective
	ctx.dev_combat_objective = mode
	ctx.encounter_ctx = null
	ctx.encounter_machine = null
	FlowEncounterState.new().enter(ctx, 0)
	return ctx.encounter_ctx


static func _t_form_blends_traits() -> Dictionary:
	var errors: Array = []
	var actor_cfg: Dictionary = ConfigService.get_enemy_actor_cfg(_config())
	var plain := { "id": "a", "name": "n", "type": "vale_brute", "level": 3 }
	var full := plain.merged({ "form": 1.0, "form_base_type": "dust_wanderer" })
	_eq(errors, "form 1", EnemyActor.from_definition(full, 0, actor_cfg), EnemyActor.from_definition(plain, 0, actor_cfg))
	# [type, form, level 1 health, attack, defence]
	for c: Array in [["dust_wanderer", 1.0, 91, 11, 5], ["vale_brute", 0.4, 94, 14, 6], ["vale_brute", 1.0, 99, 18, 6],
			["hollow_golem", 0.4, 96, 16, 7], ["hollow_golem", 1.0, 105, 23, 8]]:
		var stats: Dictionary = EnemyActor.from_definition({ "id": "a", "name": "n", "type": c[0], "level": 1,
			"form": c[1], "form_base_type": "dust_wanderer" }, 0, actor_cfg)["stats"]
		_eq(errors, "%s %.1f" % [c[0], c[1]], [stats["max_hp"], stats["atk"], stats["def"]], [c[2], c[3], c[4]])
	return _result(errors)


static func _t_brute_budget_table() -> Dictionary:
	var errors: Array = []
	# position -> for n = 1 to 4: cost
	var want: Array = [
		[3.2, 3.2, 3.2, 3.2],
		[4.0, 4.0, 4.0, 4.0],
		[4.8, 4.8, 4.8, 4.8],
		[6.0, 6.0, 6.0, 6.0],
		[7.2, 7.2, 7.2, 7.2],
		[8.0, 8.0, 8.0, 8.0],
		[8.0, 8.0, 10.0, 10.0],
		[8.0, 8.0, 12.0, 12.0],
		[8.0, 8.0, 14.0, 14.0],
		[8.0, 8.0, 16.0, 16.0],
	]
	for p in range(1, 11):
		for n in range(1, 5):
			var plan := _force(p, "courage", { "index": 0, "count": 4 }, n)
			var tag := "position %d n %d" % [p, n]
			_eq(errors, tag, snappedf(plan["cost"], 0.01), want[p - 1][n - 1])
			_eq(errors, tag + " count", plan["units"].size(), n)
	return _result(errors)


static func _t_strong_steps_differ_and_repeat() -> Dictionary:
	var errors: Array = []
	var brutes: Array = []
	var golems: Array = []
	for p in range(1, 11):
		var strong := func(u: Dictionary) -> bool: return u["template_id"] != "enemy.dust_wanderer"
		var forms := func(u: Dictionary) -> float: return u["form"]
		var brute: Array = _force(p, "courage", {}, 4)["units"].filter(strong).map(forms)
		var golem: Array = _force(p, "wisdom", _boss_stage(4, 5), 4)["units"].filter(strong).map(forms)
		if brutes.has(brute) or golems.has(golem):
			errors.append("position %d repeats a step" % p)
		brutes.append(brute)
		golems.append(golem)
		_eq(errors, "same input", _force(p, "wisdom", _boss_stage(1, 5), 4), _force(p, "wisdom", _boss_stage(1, 5), 4))
	return _result(errors)


static func _t_guest_rule() -> Dictionary:
	var errors: Array = []
	var types: Array = EnemyForceService.guest_types(_cfg(), ["wisdom", "courage", "faith", "courage"])
	_eq(errors, "guest types", types.map(func(a: Dictionary) -> String: return a["template_id"]), ["enemy.vale_brute"])
	# Position 2, last stage without the Golem: allowance 3.2 buys a Brute at 0.4.
	var stage := { "index": 4, "count": 5, "has_boss": true, "is_boss_fight": false }
	var plan := _force(2, "wisdom", stage, 4, 5, types)
	_eq(errors, "guest", [plan["units"][0]["template_id"], snappedf(plan["units"][0]["form"], 0.01)],
		["enemy.vale_brute", 0.4])
	# Points that buy less than guest_min_form bring no guest.
	var high := _cfg()
	high["guest_min_form"] = 0.5
	_eq(errors, "too small", EnemyForceService.plan(high, 2, "wisdom", stage, 4, 5.0, types)["units"][0]["template_id"],
		"enemy.dust_wanderer")
	return _result(errors)


## A new unmodified generated realm.02 (position 1) for `campaign_seed` in the campaign of `env`.
static func _golem_model(env: Dictionary, campaign_seed: int) -> Dictionary:
	var ctx: FlowContext = env["flow_ctx"]
	ctx.campaign_seed = CampaignSeed.new(campaign_seed)
	ctx.save_data["realms"].erase("realm.02")
	return RealmService.get_or_create("realm.02", ctx, 0)


static func _t_one_golem_per_realm() -> Dictionary:
	var errors: Array = []
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "growth_golem")
	var ctx: FlowContext = env["flow_ctx"]
	ctx.dev_combat_objective = ""
	var with_golem: Array = []
	for campaign_seed in range(1, 9):
		var model := _golem_model(env, campaign_seed)
		var count := int(model["stage_count"])
		var stage: Dictionary = RealmService.stage_by_index(model, count - 1)
		# The highest objective that the map carries and that is not PURSUE.
		var want := -1
		for sit: Dictionary in stage["explore_map"]["situations"]:
			var index := int(sit.get("objective_index", -1))
			if index >= 0 and str(stage["objectives"][index]["type"]) != ObjectiveModel.TYPE_PURSUE:
				want = maxi(want, index)
		_eq(errors, "seed %d carrier" % campaign_seed, EnemyForceService.boss_objective_index(model["stages"], count), want)
		if want >= 0:
			with_golem.append(campaign_seed)
	if with_golem.is_empty():
		return { "ok": false, "error": "no seed has a Golem objective" }
	# The real engage path, every situation of the last stage that starts a fight; a forced retreat between them.
	var model := _golem_model(env, with_golem[0])
	var last := int(model["stage_count"]) - 1
	ctx.realm_id = "realm.02"
	ctx.stage_id = "stage.%d" % last
	ctx.encounter_ctx = null
	ctx.encounter_machine = null
	var golems := 0
	var fights := 0
	for sit: Dictionary in RealmService.stage_by_index(model, last)["explore_map"]["situations"]:
		if SituationResolutionService.route(str(sit["type"]), bool(sit.get("is_objective", false))) != "async":
			continue
		(env["runtime"] as FlowRuntime).dispatch({ "type": "stage.engage_situation", "situation_id": str(sit["id"]) })
		if ctx.encounter_ctx == null:
			errors.append("%s did not start a fight" % str(sit["id"]))
			continue
		fights += 1
		golems += _strong_ids(ctx.encounter_ctx.actors, "enemy.hollow_golem").size()
		golems += (ctx.encounter_ctx.objective_params.get("strong_units", []) as Array).filter(
			func(u: Dictionary) -> bool: return u["template_id"] == "enemy.hollow_golem").size()
		ctx.save_data["economy"]["ase"] = 500
		RetreatTests.force_chance(ctx, 100)
		(env["runtime"] as FlowRuntime).dispatch({ "type": "encounter.retreat" })
	_eq(errors, "Golems in the %d last-stage fights" % fights, golems, 1)
	# An ambush never has the Golem, also with the objective index set.
	var boss := EnemyForceService.boss_objective_index(model["stages"], last + 1)
	model["stages"][last]["explore_map"]["situations"].append({ "id": "obj%d" % boss, "ambush": true })
	_eq(errors, "ambush", _strong_ids(_enter_realm(env, "realm.02", last, boss).actors, "enemy.hollow_golem"), [])
	return _result(errors)


static func _t_setup_replay_guest_and_intro() -> Dictionary:
	var errors: Array = []
	# Replay: position 5, first stage, the same level as the first run.
	var replay := _enter(EncounterResolutionModes.RECOVER, 5, 0, "replay", { "run_count": 1 })
	_eq(errors, "replay level", (replay["ectx"] as EncounterContext).objective_params["enemy_level"], 7.0)
	# Keeper intro: an active Realm, but no growth.
	var intro := _enter(EncounterResolutionModes.COMBAT, 5, 2, "intro", {}, "keeper_intro.first_trial")
	_eq(errors, "keeper intro", [(intro["ectx"] as EncounterContext).objective_params.has("enemy_level"),
		_enemy_levels((intro["ectx"] as EncounterContext).actors).max()], [false, 1])
	# Guest: realm.01 is finished, so its Brute comes into a fight of realm.02.
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "growth_guest")
	var ctx: FlowContext = env["flow_ctx"]
	ctx.save_data["realms"]["realm.01"]["is_completed"] = true
	var model: Dictionary = RealmService.get_or_create("realm.02", ctx, 0)
	var last := int(model["stage_count"]) - 1
	_eq(errors, "guest", _strong_ids(_enter_realm(env, "realm.02", last, -1,
		EncounterResolutionModes.COMBAT).actors, "enemy.vale_brute").size(), 1)
	return _result(errors)


static func _t_invalid_block_refused_and_ids_sorted() -> Dictionary:
	var errors: Array = []
	var root: Dictionary = _config().get_balance().duplicate(true)
	var path := TestSaveHarness.fresh_save_path("realm_growth_balance.json")
	for case: Array in [[1.5, false], [0.5, true]]:
		root["data"]["combat"]["realm_growth"]["count_mid_share"] = case[0]
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(root))
		file.close()
		_eq(errors, "load with count_mid_share %s" % str(case[0]), ConfigService.new().load_balance(null, -1, path), case[1])
	# Inserted in reverse order.
	_eq(errors, "sorted ids", RealmService.other_finished_realm_ids(
		{ "realm.09": _run(true), "realm.03": _run(true), "realm.05": _run(true) }, "realm.01"),
		["realm.03", "realm.05", "realm.09"])
	return _result(errors)


static func _t_endure_last_attack_carries_the_force() -> Dictionary:
	var errors: Array = []
	var env := _enter(EncounterResolutionModes.ENDURE, 7, 0, "endure_force")
	var ectx: EncounterContext = env["ectx"]
	var params: Dictionary = ectx.objective_params
	var units: Array = params["strong_units"]
	_eq(errors, "one unit per enemy of an attack", units.size(), int(params["attack_size"]))
	var service := CombatRoundSpawnService.new(env["flow_ctx"], env["runtime"].config_service, env["runtime"].logger)
	var brutes: Array = []
	var levels: Array = []
	for arrival: Dictionary in params["arrivals"]:
		var composed := CombatRoundSpawnService.endure_units(params, arrival)
		var placed: Array = service.spawn_endure_arrival(ectx, params, 100 + int(arrival["round"]), int(arrival["count"]), 0, composed)
		brutes.append(placed.filter(func(a: Dictionary) -> bool: return a["name"] == "Vale Brute").size())
		if int(arrival["attack"]) == 2:
			levels.append_array(_enemy_levels(placed))
	_eq(errors, "Brutes per half", brutes, [0, 0, 0, 0, 2, 0])
	_eq(errors, "levels of the last attack", levels, units.map(func(u: Dictionary) -> int: return roundi(u["level"])))
	return _result(errors)


static func _t_realm_order_is_equal() -> Dictionary:
	var errors: Array = []
	var rows: Dictionary = {}
	for order: Array in [["realm.01", "realm.02"], ["realm.02", "realm.01"]]:
		var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "growth_order")
		var ctx: FlowContext = env["flow_ctx"]
		ctx.save_data["realms"].erase("realm.01")
		for position in [1, 2]:
			var realm_id: String = order[position - 1]
			var model: Dictionary = RealmService.get_or_create(realm_id, ctx, 0)
			# First stage: t = 0. The last stage: t = 1.
			for stage: int in [0, int(model["stage_count"]) - 1]:
				var row: Array = []
				for mode: String in [EncounterResolutionModes.RECOVER, EncounterResolutionModes.PROTECT, EncounterResolutionModes.ENDURE]:
					var ectx := _enter_realm(env, realm_id, stage, -1, mode)
					var p: Dictionary = ectx.objective_params
					# The side follows the position. The Realm design only shapes the board.
					var board: Dictionary = ctx.config_service.get_balance()["data"]["combat"]["board"]
					var size := CombatBoardRules.size_for(board, str(model["virtue"]), [13, 15][position - 1])
					_eq(errors, "%s position %d board" % [realm_id, position], ectx.terrain["bounds"], { "w": size.x, "h": size.y })
					var count := _enemy_levels(ectx.actors).size()
					row.append([count, count * int(p["enemy_level"]), p["enemy_level"], p.get("hold_rounds"), p.get("duration_turns"),
						p.get("entity_max_hp"), p.get("phase_fear_relief"), p.get("attack_size"),
						EnemyForceService.allowance(_cfg(), position, count)])
				var key := "position %d, last stage %s" % [position, str(stage > 0)]
				if rows.has(key):
					_eq(errors, key, row, rows[key])
				rows[key] = row
			model["is_completed"] = true
	return _result(errors)


# ─── Config ─────────────────────────────────────────────────────────────────

static func _t_config_validator() -> Dictionary:
	var errors: Array = []
	var block := _cfg()
	_eq(errors, "shipped block", ConfigValidator.validate_realm_growth(block), [])
	var broken := block.duplicate(true)
	broken["count_mid_share"] = 1.5
	broken.erase("level_per_position")
	broken["objectives"]["recover_hold_max"] = 7.5
	broken["objectives"].erase("endure_ratio_step")
	broken["strong_share"][0] = -0.1
	broken["min_points"] = 0
	broken["guest_min_form"] = "x"
	broken["base_template"] = ""
	broken["additions_by_virtue"]["courage"].merge({ "price": 0, "kind": "x", "guest": 1 }, true)
	broken["additions_by_virtue"]["wisdom"]["forms"][3] = []
	broken["party_enemy_ratio"]["max"] = 0
	_eq(errors, "problems in a broken block", ConfigValidator.validate_realm_growth(broken).size(), 13)
	_eq(errors, "guide_spirit_growth is not a bool", ConfigValidator.validate_realm_growth(block.merged({ "guide_spirit_growth": 0 }, true)).size(), 1)
	_eq(errors, "not a Dictionary", ConfigValidator.validate_realm_growth([]).size(), 1)
	var strength := _strength_cfg()
	_eq(errors, "shipped strength", ConfigValidator.validate_enemy_strength(strength), [])
	var bad := strength.duplicate(true)
	bad["health"] = 0
	bad["health_spread"] = 1.0
	bad["types"]["vale_brute"]["attack_mul"] = "x"
	_eq(errors, "broken strength", ConfigValidator.validate_enemy_strength(bad).size(), 3)
	return _result(errors)


## Own copies of the hashes that fingerprint_combat held before the growth: a later re-record of that
## suite must not change what "growth off" means.
## Balance core A: recorded again. The idle-fighter repair and step A change the fight also with growth off.
static func _t_block_absent_keeps_recorded_fight() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.COMBAT, "fp_combat", "", "", 30, "", true)
	return FlowFingerprintTests._assert_hashes("COMBAT, growth off", r,
		"f249e4a1a46ad7fbd83b145d4f072ebc948c34f92df5674684771692e8f1b229",
		"b92ae41305084949d8ad5a607db8413961525cab62502a391ee54118273f6681",
		"626515149e1b204ff3734ca31108fed67d196c9a7c75f20036e0fc59a5f1c410")
