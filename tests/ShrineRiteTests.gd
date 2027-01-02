# res://tests/ShrineRiteTests.gd
# The rite of PURIFY_SHRINE: count, waves, both wins, the Echo at the shrine, pace, snapshot, config.
# Registered in the objective_combat suite. Expected numbers are the shipped design values, written out by hand.

extends RefCounted
class_name ShrineRiteTests

const T = preload("res://tests/ObjectiveCombatTests.gd")
const G = preload("res://tests/RealmGrowthTests.gd")
const PURIFY := EncounterResolutionModes.PURIFY_SHRINE
const CombatScene = preload("res://ui/screens/combat/CombatBoardScreen.tscn")
const ResolveScene = preload("res://ui/screens/venture/ResolveScreen.tscn")
const GOLEM := "enemy.hollow_golem"


static func register(runner: CoreTestRunner) -> void:
	for name: String in [
		"count_and_morale", "drain_and_purify_expiry_off", "counts_party_echoes_only", "ends", "last_step_and_fall", "early_kills_keep_the_schedule",
		"lengths_and_wave_sizes", "live_start_cells", "strong_units", "golem_comes_once", "anchor_choice", "anchor_stays_and_line_goes",
		"enemies_go_to_the_shrine", "contact_rule", "anchor_attacks_at_the_shrine", "purify_only_when_contested", "full_fight_wins", "pace", "warnings_in_snapshot", "banner",
		"rounds_are_progress", "config", "off_has_no_rite", "opening_realm_keeps_recorded_fight",
	]:
		runner.register_test("objective_combat/shrine_rite_" + name, Callable(ShrineRiteTests, "_t_" + name))


# ─── Helpers ────────────────────────────────────────────────────────────────

static func _block() -> Dictionary:
	return ConfigService.get_objective_modes_cfg(T._live_config())["purify_shrine"]


## The block that the fights of ctx read, for changes.
static func _live_block(ctx: FlowContext) -> Dictionary:
	return ctx.config_service._balance["data"]["combat"]["objective_modes"]["purify_shrine"]


## The objective_params of a rite, with waves of 2 and a last wave of 4.
static func _params(position: int = 1, t: float = 0.0) -> Dictionary:
	var params: Dictionary = G._params("purify_shrine", position, t)
	params["enemy_level"] = 1
	params["arrivals"] = CombatRoundSpawnService.shrine_schedule(params, 2, 4)
	return params


static func _shrine(hp: int = 200) -> Dictionary:
	return T._at(T._structure("shrine"), 5, 5).merged({ "current_hp": hp, "max_hp": 200, "purify_stacks": [] }, true)


static func _round_service() -> CombatRoundShrineService:
	var spawn: CombatRoundSpawnService = T._spawn_service()
	return CombatRoundShrineService.new(spawn.flow_ctx, spawn.config_service, spawn.logger)


## Plays round ends. One letter per round: f = Echo at the shrine, c = also one enemy, p = c with a purify
## action, o = no Echo. Returns [[hold_counter, hold_contest_rounds, morale of the Echo] per round, ectx].
static func _rounds(rounds: String, change: Dictionary = {}) -> Array:
	var echo: Dictionary = T._at(T._echo("e1"), 4, 5).merged({ "morale": 50 })
	var enemy: Dictionary = T._at(T._enemy("n1"), 6, 5)
	var shrine := _shrine()
	var ectx: EncounterContext = T._fight(PURIFY, _params().merged(change, true), [shrine, echo, enemy])
	var service := _round_service()
	var got: Array = []
	for i in range(rounds.length()):
		T._at(echo, 12 if rounds[i] == "o" else 4, 5)
		T._at(enemy, 6 if rounds[i] in "cp" else 14, 5)
		if rounds[i] == "p":
			ShrineService.apply_purify_stack(shrine, echo, ConfigService.get_shrine_cfg(service.config_service))
		service.apply_shrine_drain_round(ectx, i + 1, {}, 0)
		got.append([int(ectx.combat_state.get("hold_counter", 0)), int(ectx.combat_state.get("hold_contest_rounds", 0)), echo["morale"]])
	return [got, ectx]


## A real rite in realm.01 on the open 10x10 board, shrine at (5,5), after combat.init. Names as in
## ObjectiveCombatTests._line_fight; "p" = the purifier.
static func _live(cells: Dictionary) -> Dictionary:
	var env: Dictionary = G._enter(PURIFY, 1, 0, "rite_live")
	var ectx: EncounterContext = env["ectx"]
	ectx.terrain = {}
	(env["runtime"] as FlowRuntime).dispatch({ "type": "combat.init" })
	var count := { "e": 0, "n": 0 }
	for actor: Dictionary in ectx.actors:
		if bool(actor.get("is_structure", false)):
			env["object"] = T._at(actor, 5, 5)
			continue
		var kind: String = "e" if str(actor["faction"]) == "echo" else "n"
		var name: String = "p"
		if str(actor["id"]) != ectx.purifier_id:
			name = "%s%d" % [kind, count[kind]]
			count[kind] += 1
		actor["is_dead"] = not cells.has(name)
		if cells.has(name):
			env[name] = T._at(actor, cells[name][0], cells[name][1])
	return env


static func _play_round(runtime: FlowRuntime, ectx: EncounterContext) -> void:
	runtime.dispatch({ "type": "combat.confirm_round" })
	while str(ectx.combat_state["round_phase"]) == "in_round":
		runtime.dispatch({ "type": "combat.next_actor" })


static func _distance(env: Dictionary, name: String, other: String) -> int:
	return GridService.chebyshev_distance(env[name]["grid_pos"], env[other]["grid_pos"])


static func _state(ectx: EncounterContext) -> Dictionary:
	return EncounterSnapshotBuilder._build_objective_state(ectx, ectx.combat_state)


# ─── Count and ends ─────────────────────────────────────────────────────────

static func _t_count_and_morale() -> Dictionary:
	var error := ""
	for case: Array in [
		["ff", {}, [[1, 0, 50], [2, 0, 50]]],
		# Half speed, never a reset, 2 morale in each contested round.
		["ccfcoc", {}, [[0, 1, 48], [1, 0, 46], [2, 0, 46], [2, 1, 44], [2, 1, 44], [3, 0, 42]]],
		["cpc", {}, [[0, 1, 48], [1, 1, 48], [2, 0, 46]]],
		["p", { "purify_clears_contest": false }, [[0, 1, 48]]],
		["ccc", { "contest_rounds_per_point": 3 }, [[0, 1, 48], [0, 2, 46], [1, 0, 44]]],
	]:
		error += T._differs(case[0] + str(case[1]), _rounds(case[0], case[1])[0], case[2])
	var facts := _state(_rounds("fc")[1])
	error += T._differs("facts", [facts["hold_progress"], facts["hold_required"], facts["hold_contested"], facts["hold_contest_rounds"],
		facts["contest_rounds_per_point"]], [1, 6, true, 1, 2])
	return T._verdict(error)


static func _t_drain_and_purify_expiry_off() -> Dictionary:
	# A purify stack lasts 2 rounds; the old rule takes 2 health when it ends and 5 in each round.
	var ectx: EncounterContext = _rounds("pfff")[1]
	var error: String = T._differs("shrine health", ectx.actors[0]["current_hp"], 200)
	error += T._differs("fixed values from the config",
		_rounds("ff", { "drain_per_round": 3, "morale_loss_per_round": 1 })[0], [[1, 0, 49], [2, 0, 48]])
	return T._verdict(error)


static func _t_counts_party_echoes_only() -> Dictionary:
	var error := ""
	# [other actor, counted, contested with one enemy]
	for case: Array in [["party", 1, false], ["is_ally", 0, false], ["is_spirit", 0, false], ["is_dead", 0, false]]:
		var other: Dictionary = T._at(T._echo("x"), 4, 4)
		if case[0] != "party":
			other[case[0]] = true
		var ectx: EncounterContext = T._fight(PURIFY, _params(), [_shrine(), other])
		_round_service().apply_shrine_drain_round(ectx, 1, {}, 0)
		error += T._differs(case[0], int(ectx.combat_state.get("hold_counter", 0)), case[1])
	# Two Echoes and one enemy: not contested. Two and two: contested.
	for enemies: int in [1, 2]:
		var actors: Array = [_shrine(), T._at(T._echo("e1"), 4, 4), T._at(T._echo("e2"), 4, 5)]
		for n in range(enemies):
			actors.append(T._at(T._enemy("n%d" % n), 6, 4 + n))
		var ectx: EncounterContext = T._fight(PURIFY, _params(), actors)
		_round_service().apply_shrine_drain_round(ectx, 1, {}, 0)
		error += T._differs("%d enemies" % enemies, ectx.combat_state["hold_contested"], enemies == 2)
	return T._verdict(error)


static func _t_ends() -> Dictionary:
	var error := ""
	# [shrine, Echo, enemy alive, hold_counter, last wave came, over, reason]
	for case: Array in [
		[true, true, true, 5, true, false, ""],
		[true, true, true, 6, false, true, "rite_complete"],
		[true, true, false, 5, false, false, ""],
		[true, true, false, 5, true, true, "all_enemies_defeated"],
		[false, true, true, 6, true, true, "shrine_destroyed"],
		[false, true, false, 5, true, true, "shrine_destroyed"],
		[true, false, true, 6, false, true, "all_echoes_dead"],
	]:
		var actors: Array = [T._structure("s") if case[0] else T._structure_dead("s"),
			T._echo("e") if case[1] else T._echo_dead("e"), T._enemy("n") if case[2] else T._enemy_dead("n")]
		var state := { "objective_params": _params(), "hold_counter": case[3], "all_waves_spawned": case[4], "round_counter": 7 }
		var end := CombatState.check_end_condition(actors, PURIFY, state)
		error += T._differs(str(case), [end["over"], str(end.get("reason", ""))], [case[5], case[6]])
		if case[5]:
			error += T._differs(str(case), end["victory"], case[6] in ["rite_complete", "all_enemies_defeated"])
	# The old rule: a kill of all enemies wins at once, a full count means nothing.
	var old := { "objective_params": {}, "hold_counter": 9, "all_waves_spawned": false, "round_counter": 7 }
	error += T._differs("old rule, count", CombatState.check_end_condition([T._structure("s"), T._echo("e"), T._enemy("n")], PURIFY, old)["over"], false)
	error += T._differs("old rule, kill", CombatState.check_end_condition([T._structure("s"), T._echo("e"), T._enemy_dead("n")], PURIFY, old)["over"], true)
	return T._verdict(error)


## A real last round: the count is one step short and an enemy next to the shrine strikes it.
static func _t_last_step_and_fall() -> Dictionary:
	var error := ""
	for hp: int in [1, 200]:
		var env := _live({ "p": [4, 5], "e0": [4, 4], "e1": [4, 6], "n0": [6, 5] })
		var ectx: EncounterContext = env["ectx"]
		env["object"]["current_hp"] = hp
		ectx.combat_state["hold_counter"] = 5
		var ids: Array = [env["n0"], env["p"], env["e0"], env["e1"]].map(func(a: Dictionary) -> Dictionary: return { "id": a["id"], "name": a["name"] })
		ectx.combat_state["initiative_order"] = ids
		_play_round(env["runtime"], ectx)
		error += T._differs("shrine health %d" % hp, [ectx.combat_result.get("victory"), ectx.combat_result.get("reason")],
			[false, "shrine_destroyed"] if hp == 1 else [true, "rite_complete"])
	return T._verdict(error)


# ─── Waves ──────────────────────────────────────────────────────────────────

static func _t_early_kills_keep_the_schedule() -> Dictionary:
	var error := ""
	for clear: bool in [false, true]:
		var service: CombatRoundSpawnService = T._spawn_service()
		var ectx: EncounterContext = T._fight(PURIFY, _params(10, 1.0), [_shrine(), T._at(T._echo("e1"), 4, 5)])
		var got: Array = []
		var order := 0
		for round_no in range(1, 20):
			ectx.combat_state["round_counter"] = round_no
			var before := ectx.actors.size()
			service.apply_shrine_wave_spawn(ectx, 0)
			if ectx.actors.size() > before:
				got.append([round_no, ectx.actors.size() - before, bool(ectx.combat_state.get("all_waves_spawned", false))])
				order += ectx.actors.size() - before
			error += T._differs("initiative, round %d" % round_no, ectx.combat_state["initiative_order"].size(), order)
			for actor: Dictionary in ectx.actors:
				if clear and actor["faction"] == "enemy":
					actor["is_dead"] = true
		error += T._differs("waves, enemies killed at once %s" % clear, got, [[4, 2, false], [8, 2, false], [13, 4, true]])
	return T._verdict(error)


static func _t_lengths_and_wave_sizes() -> Dictionary:
	var error := ""
	# Rite length per position, first stage and last stage.
	for c: Array in [[0.0, [6, 6, 7, 7, 8, 8, 9, 9, 10, 10]], [1.0, [6, 7, 7, 8, 8, 9, 9, 10, 10, 11]]]:
		error += T._differs("length at t %.0f" % c[0], range(1, 11).map(func(p: int) -> int: return _params(p, c[0])["hold_rounds"]), c[1])
	error += T._differs("waves at length 6", _params()["arrivals"], [{ "round": 4, "count": 2, "last": false }, { "round": 8, "count": 4, "last": true }])
	# The real setup. Last waves of the 1st and the 10th position for parties 1 to 5, from the design formulas.
	var health: Array = [200, 210, 220, 230, 240, 295, 350, 410, 465, 520]
	var last_waves: Dictionary = { 1: [2, 2, 3, 4, 5], 10: [2, 3, 4, 5, 7] }
	var env: Dictionary = FlowFingerprintTests._setup_encounter(PURIFY, "rite_sizes")
	var ctx: FlowContext = env["flow_ctx"]
	for position in range(1, 11):
		RealmService.get_active(ctx)["difficulty_position"] = position
		for party in range(1, 6):
			ctx.save_data["sanctum"]["active_party_ids"] = (env["party_ids"] as Array).slice(0, party)
			var ectx: EncounterContext = G._enter_realm(env, "realm.01", 0, -1, PURIFY)
			var arrivals: Array = ectx.objective_params["arrivals"]
			var tag := "position %d party %d" % [position, party]
			var shrine: Dictionary = ectx.actors.filter(func(a: Dictionary) -> bool: return a.get("is_structure", false))[0]
			error += T._differs(tag + " shrine health", [shrine["current_hp"], shrine["stats"]["max_hp"]], [health[position - 1], health[position - 1]])
			var last: Dictionary = arrivals.back()
			for wave: Dictionary in arrivals.slice(0, -1):
				error += T._differs(tag + " normal wave", wave["count"], [1, 1, 2, 2, 3][party - 1])
				if int(wave["count"]) >= int(last["count"]):
					error += "%s: the last wave is not the largest. " % tag
			if last_waves.has(position):
				error += T._differs(tag + " last wave", last["count"], last_waves[position][party - 1])
			error += T._differs(tag + " units", (ectx.objective_params["strong_units"] as Array).size(), last["count"])
	# Only a party of more than 5 reaches the shipped limit of 3, so the limit is lowered here. Party of 5.
	_live_block(ctx)["wave_max"] = 2
	error += T._differs("wave_max", G._enter_realm(env, "realm.01", 0, -1, PURIFY).objective_params["arrivals"][0]["count"], 2)
	return T._verdict(error)


static func _t_live_start_cells() -> Dictionary:
	var error := ""
	for party in range(1, 6):
		var env: Dictionary = G._enter(PURIFY, 1 if party % 2 == 1 else 10, 0, "rite_start", {}, "", party)
		var ectx: EncounterContext = env["ectx"]
		var walkable: Dictionary = StageTerrain.walkable_set(ectx.terrain)
		var cells: Dictionary = {}
		var echoes := 0
		var purifier: Dictionary = EncounterContext.find_actor_by_id(ectx.actors, ectx.purifier_id)
		var shrine: Dictionary = ectx.actors.filter(func(a: Dictionary) -> bool: return a.get("is_structure", false))[0]
		for actor: Dictionary in ectx.actors:
			var cell := "%d,%d" % [actor["grid_pos"]["col"], actor["grid_pos"]["row"]]
			if cells.has(cell) or not walkable.has(cell):
				error += "party %d: %s on a bad cell %s. " % [party, actor["id"], cell]
			cells[cell] = true
			echoes += int(actor["faction"] == "echo")
			var distance: int = GridService.chebyshev_distance(actor["grid_pos"], shrine["grid_pos"])
			if actor["faction"] == "enemy":
				error += T._differs("party %d: %s to shrine" % [party, actor["id"]], distance, 5)
			elif distance > 5:
				error += "party %d: %s starts %d cells from the shrine. " % [party, actor["id"], distance]
		error += T._differs("party %d: purifier to shrine" % party, GridService.chebyshev_distance(shrine["grid_pos"], purifier["grid_pos"]), 1)
		error += T._differs("party", echoes, party)
	return T._verdict(error)


## start_keeps_strong_units true: the start group is composed as in COMBAT and the last wave has its own
## Brutes. false: only the last wave has them.
static func _t_strong_units() -> Dictionary:
	var error := ""
	var env: Dictionary = FlowFingerprintTests._setup_encounter(PURIFY, "rite_strong")
	var ctx: FlowContext = env["flow_ctx"]
	RealmService.get_active(ctx)["difficulty_position"] = 7
	var block: Dictionary = _live_block(ctx)
	var enemies := func(ectx: EncounterContext) -> Array:
		return ectx.actors.filter(func(a: Dictionary) -> bool: return a["faction"] == "enemy").map(
			func(a: Dictionary) -> Array: return [a["name"], a["level"], a["current_hp"]])
	var combat: Array = enemies.call(G._enter_realm(env, "realm.01", 0, -1, EncounterResolutionModes.COMBAT))
	for keeps: bool in [true, false]:
		block["start_keeps_strong_units"] = keeps
		var ectx: EncounterContext = G._enter_realm(env, "realm.01", 0, -1, PURIFY)
		error += T._differs("start is the COMBAT force, key %s" % keeps, enemies.call(ectx) == combat, keeps)
		error += T._differs("Brutes at the start, key %s" % keeps, not G._strong_ids(ectx.actors, "enemy.vale_brute").is_empty(), keeps)
		var params: Dictionary = ectx.objective_params
		ectx.combat_state = { "objective": PURIFY, "objective_params": params, "round_counter": 4, "initiative_order": [] }
		var service := CombatRoundSpawnService.new(ctx, ctx.config_service, ctx.logger)
		var before := ectx.actors.size()
		service.apply_shrine_wave_spawn(ectx, 0)
		var normal: Array = ectx.actors.slice(before)
		error += T._differs("normal wave", normal.map(func(a: Dictionary) -> Array: return [a["name"], a["level"]]),
			range(3).map(func(_n: int) -> Array: return ["Dust Wanderer", roundi(params["enemy_level"])]))
		ectx.combat_state["round_counter"] = int(params["arrivals"].back()["round"])
		before = ectx.actors.size()
		service.apply_shrine_wave_spawn(ectx, 0)
		var last: Array = ectx.actors.slice(before)
		error += T._differs("last wave levels", G._enemy_levels(last), params["strong_units"].map(func(u: Dictionary) -> int: return roundi(u["level"])))
		if not last.any(func(a: Dictionary) -> bool: return a["name"] == "Vale Brute"):
			error += "the last wave has no Brute, key %s. " % keeps
	return T._verdict(error)


## The Golem fight as a Shrine: the Golem stands in the start group, or with the key false in the last wave.
static func _t_golem_comes_once() -> Dictionary:
	var error := ""
	var env: Dictionary = FlowFingerprintTests._setup_encounter(PURIFY, "rite_golem")
	var ctx: FlowContext = env["flow_ctx"]
	for campaign_seed in range(1, 9):
		var model: Dictionary = G._golem_model(env, campaign_seed)
		var count := int(model["stage_count"])
		var boss := EnemyForceService.boss_objective_index(model["stages"], count)
		if boss < 0:
			continue
		var block: Dictionary = _live_block(ctx)
		for keeps: bool in [true, false]:
			block["start_keeps_strong_units"] = keeps
			var ectx: EncounterContext = G._enter_realm(env, "realm.02", count - 1, boss, PURIFY)
			var units: Array = ectx.objective_params["strong_units"]
			var in_wave: int = units.filter(func(u: Dictionary) -> bool: return u["template_id"] == GOLEM).size()
			error += T._differs("key %s: start, last wave" % keeps, [G._strong_ids(ectx.actors, GOLEM).size(), in_wave], [1, 0] if keeps else [0, 1])
			if keeps:
				error += T._differs("plain last wave", units.all(func(u: Dictionary) -> bool:
					return u["template_id"] == "enemy.dust_wanderer" and int(u["level"]) == int(ectx.objective_params["enemy_level"])), true)
		return T._verdict(error)
	return T._verdict("no seed has a Golem objective")


# ─── Movement and purify ────────────────────────────────────────────────────

static func _t_anchor_choice() -> Dictionary:
	var e1: Dictionary = T._at(T._echo("e1"), 5, 6)
	var e2: Dictionary = T._at(T._echo("e2"), 9, 9)
	var ectx: EncounterContext = T._fight(PURIFY, _params(), [_shrine(), e1, e2])
	ectx.purifier_id = "e2"
	var pick := func() -> String:
		ProtectLineRules.refresh_anchor(ectx)
		return str(ectx.combat_state.get("protect_anchor_id", "none"))
	var error: String = T._differs("the purifier, not the nearest", pick.call(), "e2")
	error += T._differs("fact", _state(ectx)["anchor_id"], "e2")
	e2["_refusal_cycle"] = 1
	error += T._differs("the purifier refuses", pick.call(), "e1")
	e2.erase("_refusal_cycle")
	error += T._differs("the replacement keeps the role", pick.call(), "e1")
	e1["is_dead"] = true
	error += T._differs("the replacement falls", pick.call(), "e2")
	var old: EncounterContext = T._fight(PURIFY, {}, ectx.actors)
	ProtectLineRules.refresh_anchor(old)
	error += T._differs("old rule", old.combat_state.has("protect_anchor_id"), false)
	return T._verdict(error)


static func _t_anchor_stays_and_line_goes() -> Dictionary:
	var error := ""
	var env := _live({ "p": [4, 5], "e0": [6, 6], "n0": [9, 5] })
	T._act(env, "p")
	error += T._differs("anchor cell", env["p"]["grid_pos"], { "col": 4, "row": 5 })
	var before := _distance(env, "e0", "n0")
	T._act(env, "e0")
	if _distance(env, "e0", "n0") >= before:
		error += "the other Echo did not go to the enemy: %s. " % str(env["e0"]["grid_pos"])
	# The purifier falls: the other Echo goes back to the shrine, past an enemy that is not next to it.
	env = _live({ "p": [4, 5], "e0": [9, 9], "n0": [0, 0] })
	env["p"]["is_dead"] = true
	before = _distance(env, "e0", "object")
	T._act(env, "e0")
	if _distance(env, "e0", "object") >= before:
		error += "the replacement did not go to the shrine: %s. " % str(env["e0"]["grid_pos"])
	return T._verdict(error)


## Full shrine health. An enemy goes to the shrine and strikes it from its cell, also with an Echo nearer.
static func _t_enemies_go_to_the_shrine() -> Dictionary:
	var error := ""
	var env := _live({ "p": [4, 5], "e0": [9, 0], "n0": [6, 5], "n1": [9, 9] })
	error += T._differs("next to the shrine", T._act(env, "n0"), ["melee_attack", env["object"]["id"]])
	error += T._differs("keeps its cell", env["n0"]["grid_pos"], { "col": 6, "row": 5 })
	var before := _distance(env, "n1", "object")
	T._act(env, "n1")
	if _distance(env, "n1", "object") >= before:
		error += "the far enemy did not go to the shrine: %s. " % str(env["n1"]["grid_pos"])
	return T._verdict(error)


## Two enemies next to the shrine and to one Echo: the Echo holds one, the other strikes the shrine.
static func _t_contact_rule() -> Dictionary:
	var env := _live({ "p": [4, 4], "e0": [7, 5], "n0": [6, 5], "n1": [6, 6] })
	var held: String = "n0" if str(env["n0"]["id"]) < str(env["n1"]["id"]) else "n1"
	var error: String = T._differs("fact", _state(env["ectx"]).get("held_enemies"), { env[held]["id"]: env["e0"]["id"] })
	for name: String in ["n0", "n1"]:
		error += T._differs(name, T._act(env, name), ["melee_attack", env["e0" if name == held else "object"]["id"]])
	return T._verdict(error)


## The enemy is next to the shrine and not next to the Echo there. Purify is not ready.
static func _t_anchor_attacks_at_the_shrine() -> Dictionary:
	var env := _live({ "p": [4, 5], "e0": [0, 9], "n0": [6, 4] })
	env["p"]["purify_cooldown"] = 3
	ProtectLineRules.refresh_anchor(env["ectx"])
	var error: String = T._differs("facts", ProtectLineRules.turn_facts(env["p"], env["ectx"]), { "anchor_attacks": true })
	error += T._differs("attack", T._act(env, "p"), ["melee_attack", env["n0"]["id"]])
	error += T._differs("stays at the shrine", _distance(env, "p", "object"), 1)
	return T._verdict(error)


static func _t_purify_only_when_contested() -> Dictionary:
	var error := ""
	for contested: bool in [true, false]:
		var env := _live({ "p": [4, 5], "e0": [0, 9], "n0": [6, 5] if contested else [9, 0] })
		env["p"]["purify_cooldown"] = 0
		var action: Array = T._act(env, "p")
		error += T._differs("contested %s" % contested, action[0] == "actor.purify_shrine", contested)
		error += T._differs("stack", (env["object"]["purify_stacks"] as Array).size(), int(contested))
	error += T._differs("no key = open", ShrineService.purify_ready({ "is_purifier": true, "shrine_alive": true }, {}), true)
	error += T._differs("cooldown", ShrineService.purify_ready({ "is_purifier": true, "shrine_alive": true }, { "purify_cooldown": 1 }), false)
	return T._verdict(error)


## Real fights to the end. The enemies never act in the first one, and start dead in the second one.
static func _t_full_fight_wins() -> Dictionary:
	var error := ""
	for kills: bool in [false, true]:
		var env: Dictionary = G._enter(PURIFY, 1, 0, "rite_full", {}, "", 2)
		var ectx: EncounterContext = env["ectx"]
		var runtime: FlowRuntime = env["runtime"]
		runtime.dispatch({ "type": "combat.init" })
		var last_round := int(ectx.objective_params["arrivals"].back()["round"])
		if kills:
			# The rite cannot end, and each enemy dies at the end of its round.
			ectx.combat_state["objective_params"]["hold_rounds"] = 99
		for round_no in range(1, last_round + 2):
			ectx.combat_state["initiative_order"] = (ectx.combat_state["initiative_order"] as Array).filter(
				func(entry: Dictionary) -> bool: return str(entry["id"]).begins_with("echo"))
			_play_round(runtime, ectx)
			if bool(ectx.combat_state.get("combat_over", false)):
				break
			for actor: Dictionary in ectx.actors:
				if kills and actor["faction"] == "enemy":
					actor["is_dead"] = true
		var want: Array = [true, "all_enemies_defeated", last_round + 1] if kills else [true, "rite_complete", 6]
		error += T._differs("kills %s" % kills, [ectx.combat_result.get("victory"), ectx.combat_result.get("reason"), ectx.combat_result.get("round_ended")], want)
	return T._verdict(error)


# ─── Pace, snapshot, screen ─────────────────────────────────────────────────

static func _t_pace() -> Dictionary:
	var error := ""
	for position: int in [1, 10]:
		var ectx: EncounterContext = G._enter(PURIFY, position, 0, "rite_pace")["ectx"]
		error += T._differs("par", ectx.pace_cfg.get("par_rounds"), float(ectx.objective_params["hold_rounds"]))
	# Only a reached enemy counts for the rank.
	var actors: Array = [T._at(T._echo("e1"), 4, 5), T._at(T._enemy("near"), 4, 6), T._at(T._enemy("far"), 15, 15)]
	for params: Dictionary in [_params(), {}]:
		var ectx: EncounterContext = T._fight(PURIFY, params, actors)
		PaceService.record_reached_enemies(ectx.actors, ectx.combat_state)
		error += T._differs("reached, rite %s" % (not params.is_empty()),
			ectx.combat_state.get("reached_enemy_ids", []), [] if params.is_empty() else ["near"])
	return T._verdict(error)


## The flag of round R tells the wave at the end of round R + 1. Rite length 6: waves at 4 and 8 (last).
static func _t_warnings_in_snapshot() -> Dictionary:
	var ectx: EncounterContext = T._fight(PURIFY, _params(), [_shrine(), T._at(T._echo("e1"), 4, 5)])
	var service: CombatRoundSpawnService = T._spawn_service()
	var got: Array = []
	for round_no in range(1, 10):
		ectx.combat_state["round_counter"] = round_no
		service.apply_shrine_wave_spawn(ectx, 0)
		var state := _state(ectx)
		if state["arrivals_next_round"] or state["last_wave_next_round"]:
			got.append([round_no, state["arrivals_next_round"], state["last_wave_next_round"], state["last_wave_arrived"]])
	var error: String = T._differs("warnings", got, [[3, true, false, false], [7, true, true, false]])
	error += T._differs("last wave came", _state(ectx)["last_wave_arrived"], true)
	ectx.combat_state["round_counter"] = 7
	ectx.combat_state["combat_over"] = true
	error += T._differs("finished fight", [_state(ectx)["arrivals_next_round"], _state(ectx)["last_wave_next_round"]], [false, false])
	var old := _state(T._fight(PURIFY, {}, ectx.actors))
	error += T._differs("keys with the old rule", ["anchor_id", "held_enemies", "arrivals_next_round", "last_wave_next_round", "last_wave_arrived", "hold_contested"].filter(
		func(key: String) -> bool: return old.has(key)), [])
	return T._verdict(error)


static func _t_banner() -> Dictionary:
	var mounted: Array = PaceUITests._mount(CombatScene)
	var screen := mounted[1] as CombatBoardScreen
	var error := ""
	var rite := { "type": PURIFY, "shrine_hp": 150, "hold_progress": 2, "hold_required": 6 }
	for c: Array in [
		[rite.merged({ "arrivals_next_round": true }), "More enemies are coming.", "Rite 2/6 · Shrine Health 150", false],
		[rite.merged({ "arrivals_next_round": true, "last_wave_next_round": true }), "The last enemies are coming.", "Rite 2/6 · Shrine Health 150", true],
		[rite, "", "Rite 2/6 · Shrine Health 150", false],
		[{ "type": PURIFY, "shrine_hp": 150 }, "", "Shrine Health 150", false],
	]:
		screen._render_objective_banner(c[0], PURIFY)
		error += T._differs(str(c[0]), [screen._banner_warning.text, screen._banner_progress.text,
			screen._objective_banner.modulate == CombatBoardScreen._BANNER_MODULATE_URGENT], c.slice(1))
		error += T._differs("warning shown", screen._banner_warning.visible, not (c[1] as String).is_empty())
	var resolve: Node = ResolveScene.instantiate()
	for text: String in [screen._format_result_reason("rite_complete"), resolve._format_reason("rite_complete")]:
		error += T._differs("win text", text, "They purified the shrine.")
	resolve.free()
	(mounted[0] as Node).queue_free()
	return T._verdict(error)


## A still board: the countdown to the last wave and the count are progress, so no forced retreat.
static func _t_rounds_are_progress() -> Dictionary:
	var ectx: EncounterContext = T._fight(PURIFY, _params(), [_shrine(), T._at(T._echo("e1"), 15, 15), T._at(T._enemy("n1"), 1, 1)])
	var fresh: Array = []
	for round_no in range(1, 11):
		ectx.combat_state["round_counter"] = round_no
		fresh.append(CombatState.record_progress_watch(ectx.combat_state,
			CombatState.get_progress_watch(ectx.actors, PURIFY, ectx.combat_state)))
	return T._verdict(T._differs("new states until the last wave", fresh, [true, true, true, true, true, true, true, true, false, false]))


# ─── Config ─────────────────────────────────────────────────────────────────

static func _t_config() -> Dictionary:
	var block := _block()
	var shipped := { "rite_enabled": true, "contest_rounds_per_point": 2, "wave_interval": 4, "wave_pct": 50, "wave_max": 3,
		"wave_group": "group.vale_patrol_sm", "arrival_distance": 6, "arrival_spread_distance": 5, "arrival_spread_penalty": 2,
		"last_wave_delay": 2, "last_wave_extra_min": 1, "start_keeps_strong_units": true, "contested_morale_loss": 2,
		"purify_clears_contest": true, "drain_per_round": 0, "morale_loss_per_round": 0,
		"start_distance": 5, "enemies_held_per_echo": 1, "line_start_distance": 5, "anchor_guards_object": true }
	var params: Dictionary = G._params("purify_shrine", 1, 0.0)
	var error := ""
	for key: String in shipped:
		error += T._differs(key, params.get(key), shipped[key])
	error += T._differs("start cell", params["anchor_starts_at_object"], true)
	error += T._differs("shipped problems", ConfigValidator.validate_purify_shrine(block), [])
	error += T._differs("without the rite", ConfigValidator.validate_purify_shrine({ "directive_intent_weights": {} }), [])
	error += T._differs("rite switched off", ConfigValidator.validate_purify_shrine({ "rite_enabled": false }), [])
	for key: String in shipped.keys() + ["anchor_starts_at_shrine"]:
		var bad: Dictionary = block.duplicate()
		if key != "rite_enabled":
			bad.erase(key)
			error += T._differs(key + " absent", ConfigValidator.validate_purify_shrine(bad).size(), 1)
		bad[key] = "" if key == "wave_group" else "x"
		error += T._differs(key + " broken", ConfigValidator.validate_purify_shrine(bad).size(), 1)
	for key: String in ["shrine_rite_base", "shrine_rite_max"]:
		var growth: Dictionary = G._cfg().duplicate(true)
		growth["objectives"].erase(key)
		error += T._differs(key + " absent", ConfigValidator.validate_realm_growth(growth).size(), 1)
	for row: Variant in [null, [200], [200, 210, 220, 230, 240, 295, 350, 410, 465, 464], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]]:
		var growth: Dictionary = G._cfg().duplicate(true)
		growth["objectives"]["shrine_hp_by_position"] = row
		error += T._differs("shrine health %s" % str(row), ConfigValidator.validate_realm_growth(growth).size(), 1)
	return T._verdict(error)


## rite_enabled false or absent at position 5: no rite value reaches the fight.
static func _t_off_has_no_rite() -> Dictionary:
	var error := ""
	var env: Dictionary = FlowFingerprintTests._setup_encounter(PURIFY, "rite_off")
	var ctx: FlowContext = env["flow_ctx"]
	RealmService.get_active(ctx)["difficulty_position"] = 5
	var block: Dictionary = _live_block(ctx)
	for value: Variant in [false, null]:
		block["rite_enabled"] = value
		if value == null:
			for key: String in block.keys():
				if key != "directive_intent_weights":
					block.erase(key)
		var ectx: EncounterContext = G._enter_realm(env, "realm.01", 0, -1, PURIFY)
		error += T._differs("params", ectx.objective_params, {})
		error += T._differs("strong units at the start", G._strong_ids(ectx.actors, "enemy.vale_brute").is_empty(), false)
		(env["runtime"] as FlowRuntime).dispatch({ "type": "combat.init" })
		_play_round(env["runtime"], ectx)
		var shrine: Dictionary = ectx.actors.filter(func(a: Dictionary) -> bool: return bool(a.get("is_structure", false)))[0]
		error += T._differs("fixed drain", int(shrine["current_hp"]) <= 197, true)
		error += T._differs("count", int(ectx.combat_state.get("hold_counter", 0)), 0)
	return T._verdict(error)


## Position 0 has no rite. Own copies of the hashes that fingerprint_purify_shrine held before the growth: a
## later re-record of that suite must not change what "no rite" means.
## Balance core A: recorded again. The idle-fighter repair and step A change the fight also with no rite.
static func _t_opening_realm_keeps_recorded_fight() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(PURIFY, "fp_purify_shrine", "", "", 30, "", true)
	return FlowFingerprintTests._assert_hashes("PURIFY_SHRINE, growth off", r,
		"0bc958738f523dfc685201044461620d6431892a83a06a9518fa5bc0f1902af2",
		"f99aa300006ccf93d0d0ddf254f76e140b92264fe4f4fc9910020c5da51638fd",
		"93d003fa5ccdf5e33f87973206dff18f869124a9b71161c5b50a7a0a5841de6a")
