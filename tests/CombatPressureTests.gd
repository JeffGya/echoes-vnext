# res://tests/CombatPressureTests.gd
# V2-COMBAT-002 Slice 2: dormant seven-mode perceived-pressure goals.

class_name CombatPressureTests
extends RefCounted

const NO_NEAR_ENGAGE := {"objective_engage_radius": 0}
const Service = preload("res://core/movement/CombatPressureService.gd")
const ContextContract = preload("res://core/movement/contracts/MovementContext.gd")
const PressureContract = preload("res://core/movement/contracts/CombatPressureSnapshot.gd")
const GoalContract = preload("res://core/movement/contracts/MovementGoal.gd")
const V = preload("res://core/movement/contracts/MovementContractValidation.gd")


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("movement/pressure/all_modes_party_hostile", Callable(CombatPressureTests, "_t_all_modes_party_hostile"))
	runner.register_test("movement/pressure/objective_actor_modes", Callable(CombatPressureTests, "_t_objective_actor_modes"))
	runner.register_test("movement/pressure/unknown_objective_search_only", Callable(CombatPressureTests, "_t_unknown_objective_search_only"))
	runner.register_test("movement/pressure/purify_threshold_and_plans", Callable(CombatPressureTests, "_t_purify_threshold_and_plans"))
	runner.register_test("movement/pressure/recover_roles_and_relic_safety", Callable(CombatPressureTests, "_t_recover_roles_and_relic_safety"))
	runner.register_test("movement/pressure/protect_stolen_carrier", Callable(CombatPressureTests, "_t_protect_stolen_carrier"))
	runner.register_test("movement/pressure/pursue_far_end", Callable(CombatPressureTests, "_t_pursue_far_end"))
	runner.register_test("movement/pressure/guide_join_boundary", Callable(CombatPressureTests, "_t_guide_join_boundary"))
	runner.register_test("movement/pressure/canonical_reversal", Callable(CombatPressureTests, "_t_canonical_reversal"))
	runner.register_test("movement/pressure/numeric_region_order", Callable(CombatPressureTests, "_t_numeric_region_order"))
	runner.register_test("movement/pressure/perceived_truth_and_sources", Callable(CombatPressureTests, "_t_perceived_truth_and_sources"))
	runner.register_test("movement/pressure/factual_role_crosschecks", Callable(CombatPressureTests, "_t_factual_role_crosschecks"))
	runner.register_test("movement/pressure/cap_complete_and_progress", Callable(CombatPressureTests, "_t_cap_complete_and_progress"))
	runner.register_test("movement/pressure/objective_alignment_gate", Callable(CombatPressureTests, "_t_objective_alignment_gate"))
	runner.register_test("movement/pressure/all_hostiles_blocked_first", Callable(CombatPressureTests, "_t_all_hostiles_blocked_first"))
	runner.register_test("movement/pressure/guide_authoritative_spirit_id", Callable(CombatPressureTests, "_t_guide_authoritative_spirit_id"))
	runner.register_test("movement/pressure/unknown_and_pursue_engage", Callable(CombatPressureTests, "_t_unknown_and_pursue_engage"))
	runner.register_test("movement/pressure/hostile_carrier_ordinary_only", Callable(CombatPressureTests, "_t_hostile_carrier_ordinary_only"))
	runner.register_test("movement/pressure/adjacent_combat_direct_engage", Callable(CombatPressureTests, "_t_adjacent_combat_direct_engage"))
	runner.register_test("movement/pressure/exact_goal_semantics", Callable(CombatPressureTests, "_t_exact_goal_semantics"))
	runner.register_test("movement/pressure/exact_mode_alignment_matrix", Callable(CombatPressureTests, "_t_exact_mode_alignment_matrix"))
	runner.register_test("movement/pressure/pursue_fallback_intercept_and_reverse", Callable(CombatPressureTests, "_t_pursue_fallback_intercept_and_reverse"))
	runner.register_test("movement/pressure/guide_dead_ko", Callable(CombatPressureTests, "_t_guide_dead_ko"))
	runner.register_test("movement/pressure/pressure_covariance", Callable(CombatPressureTests, "_t_pressure_covariance"))
	runner.register_test("movement/pressure/near_objective_engage_radius", Callable(CombatPressureTests, "_t_near_objective_engage_radius"))
	runner.register_test("movement/pressure/recover_holder_leash_live_radius", Callable(CombatPressureTests, "_t_recover_holder_leash_live_radius"))
	runner.register_test("movement/pressure/two_near_enemies_one_engage", Callable(CombatPressureTests, "_t_two_near_enemies_one_engage"))
	runner.register_test("movement/pressure/guide_escort_company_leash", Callable(CombatPressureTests, "_t_guide_escort_company_leash"))
	runner.register_test("movement/pressure/unreachable_enemy_takes_no_bucket", Callable(CombatPressureTests, "_t_unreachable_enemy_takes_no_bucket"))
	runner.register_test("movement/pressure/attack_now_leaves_only_for_duty", Callable(CombatPressureTests, "_t_attack_now_leaves_only_for_duty"))
	runner.register_test("movement/pressure/near_goal_takes_no_old_options", Callable(CombatPressureTests, "_t_near_goal_takes_no_old_options"))
	runner.register_test("movement/pressure/tried_goal_keeps_side_data_apart", Callable(CombatPressureTests, "_t_tried_goal_keeps_side_data_apart"))
	runner.register_test("movement/pressure/protect_line_goals", Callable(CombatPressureTests, "_t_protect_line_goals"))
	runner.register_test("movement/pressure/protect_enemy_strikes_object", Callable(CombatPressureTests, "_t_protect_enemy_strikes_object"))
	runner.register_test("movement/pressure/move_up", Callable(CombatPressureTests, "_t_move_up"))
	runner.register_test("movement/pressure/protect_ally_left_out", Callable(CombatPressureTests, "_t_protect_ally_left_out"))
	runner.register_test("movement/pressure/protect_chase_carrier", Callable(CombatPressureTests, "_t_protect_chase_carrier"))
	runner.register_test("movement/pressure/recover_holder_no_way_no_leash", Callable(CombatPressureTests, "_t_recover_holder_no_way_no_leash"))
	runner.register_test("movement/pressure/recover_only_adjacent_echo_keeps_relic", Callable(CombatPressureTests, "_t_recover_only_adjacent_echo_keeps_relic"))
	# V2-COMBAT-002 Slice 6 Phase 6A — data.combat.movement.pressure config seam.
	runner.register_test("movement/pressure/config_defaults_match_constants", Callable(CombatPressureTests, "_t_config_defaults_match_constants"))
	runner.register_test("movement/pressure/config_collapse_health_seam", Callable(CombatPressureTests, "_t_config_collapse_health_seam"))
	runner.register_test("movement/pressure/config_fallback_radius_seam", Callable(CombatPressureTests, "_t_config_fallback_radius_seam"))
	runner.register_test("movement/pressure/config_intercept_lane_seam", Callable(CombatPressureTests, "_t_config_intercept_lane_seam"))
	runner.register_test("movement/pressure/config_degenerate_values_safe", Callable(CombatPressureTests, "_t_config_degenerate_values_safe"))
	runner.register_test("movement/pressure/config_balance_wired", Callable(CombatPressureTests, "_t_config_balance_wired"))
	# V2-COMBAT-002 Slice 6 Phase 6E — cross-bucket goal-id collision.
	runner.register_test("movement/pressure/shared_anchor_goal_ids_unique", Callable(CombatPressureTests, "_t_shared_anchor_goal_ids_unique"))


static func _t_all_modes_party_hostile() -> Dictionary:
	for mode_value: Variant in PressureContract.MODES:
		var mode: String = str(mode_value)
		for alignment: String in ["party", "hostile"]:
			var context: Dictionary = _context(mode, alignment)
			var result: Dictionary = Service.build_goals(context)
			if not bool(result["valid"]):
				return _fail("%s/%s rejected: %s" % [mode, alignment, str(result)])
			if (result["goals"] as Array).size() > 3:
				return _fail("%s/%s exceeded goal cap" % [mode, alignment])
			for goal_value: Variant in result["goals"] as Array:
				var goal: Dictionary = goal_value as Dictionary
				if not bool(GoalContract.validate(goal, context["origin"] as Dictionary)["valid"]):
					return _fail("%s/%s emitted invalid goal" % [mode, alignment])
	return _pass()


static func _t_objective_actor_modes() -> Dictionary:
	var quarry_context: Dictionary = _context("pursue", "objective", "quarry")
	var quarry_result: Dictionary = Service.build_goals(quarry_context)
	if not bool(quarry_result["valid"]):
		return _fail("objective quarry rejected: %s" % str(quarry_result))
	if not _has_goal(quarry_result, "withdraw", "quarry"):
		return _fail("objective quarry did not receive factual withdraw")
	var spirit_context: Dictionary = _context("guide_spirit", "objective", "spirit")
	var spirit_result: Dictionary = Service.build_goals(spirit_context)
	if not bool(spirit_result["valid"]):
		return _fail("nonjoining objective spirit rejected: %s" % str(spirit_result))
	if not _has_goal(spirit_result, "advance", "spirit"):
		return _fail("nonjoining spirit did not receive dormant advance")
	return _pass()


static func _t_unknown_objective_search_only() -> Dictionary:
	var context: Dictionary = _context("purify_shrine", "party")
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	pressure["objective_known"] = false
	pressure["objective_position"] = {}
	pressure["destination_region"] = []
	pressure["approach_region"] = []
	pressure["fallback_region"] = []
	pressure["search_region"] = [{"col": 2, "row": 1}, {"col": 3, "row": 1}]
	pressure["objective_health_ratio"] = -1.0
	(context["perceived_actors"] as Array).remove_at(2)
	(context["occupancy"] as Dictionary).erase("3,3")
	(context["relationships"] as Dictionary).erase("objective.relic")
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("unknown shrine search rejected: %s" % str(result))
	var goals: Array = result["goals"] as Array
	if not _has_goal(result, "read", "baseline") or not _has_goal(result, "engage", "baseline"):
		return _fail("unknown shrine did not retain both search and truthful engage: %s" % str(goals))
	if float(_goal(result, "read")["urgency"]) != 0.25:
		return _fail("unknown search did not use low urgency")
	return _pass()


static func _t_purify_threshold_and_plans() -> Dictionary:
	var purifier: Dictionary = _context("purify_shrine", "party", "purifier")
	var pressure: Dictionary = purifier["objective_pressure"] as Dictionary
	pressure["objective_health_ratio"] = 0.49
	var result: Dictionary = Service.build_goals(purifier)
	if not bool(result["valid"]):
		return _fail("low-shrine purifier rejected: %s" % str(result))
	var advance: Dictionary = _goal(result, "advance")
	if advance.is_empty() or str((advance["planned_primary"] as Dictionary)["type"]) != "actor.purify_shrine":
		return _fail("low-shrine purifier did not carry explicit purify plan")
	var healthy: Dictionary = _context("purify_shrine", "party")
	(healthy["objective_pressure"] as Dictionary)["objective_health_ratio"] = 0.5
	var healthy_result: Dictionary = Service.build_goals(healthy)
	if not bool(healthy_result["valid"]) or _has_goal(healthy_result, "protect", "protector"):
		return _fail("healthy shrine produced low-health protection pressure")
	return _pass()


static func _t_recover_roles_and_relic_safety() -> Dictionary:
	var holder: Dictionary = _context("recover", "party", "holder")
	(holder["origin"] as Dictionary).assign({"col": 2, "row": 2})
	var mover: Dictionary = (holder["perceived_actors"] as Array)[0] as Dictionary
	mover["position"] = {"col": 2, "row": 2}
	(holder["occupancy"] as Dictionary).erase("1,2")
	(holder["occupancy"] as Dictionary)["2,2"] = "echo.mover"
	var holder_result: Dictionary = Service.build_goals(holder, NO_NEAR_ENGAGE)
	if not bool(holder_result["valid"]) or not _has_goal(holder_result, "hold", "holder"):
		return _fail("adjacent authoritative holder did not hold")
	var live: Dictionary = Service.build_goals(holder)
	if not _has_goal(live, "hold", "holder") or not _has_goal(live, "engage", "breaker"):
		return _fail("live radius: holder lost its hold or its engage: %s" % str(live))
	var hostile: Dictionary = _context("recover", "hostile")
	var hostile_result: Dictionary = Service.build_goals(hostile)
	if not bool(hostile_result["valid"]):
		return _fail("hostile recover pressure rejected")
	for goal_value: Variant in hostile_result["goals"] as Array:
		var plan: Dictionary = (goal_value as Dictionary)["planned_primary"] as Dictionary
		if str(plan["type"]) == "melee_attack" and str(plan["target_id"]) == "objective.relic":
			return _fail("RECOVER hostile planned damage against invulnerable relic")
	var holder_pressure: Dictionary = _goal(hostile_result, "advance")
	if holder_pressure.is_empty() or str((holder_pressure["planned_primary"] as Dictionary)["target_id"]) != "echo.1":
		return _fail("RECOVER hostile did not explicitly pressure perceived holder")
	return _pass()


static func _t_protect_stolen_carrier() -> Dictionary:
	var context: Dictionary = _context("protect", "party")
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	pressure["totem_stolen"] = true
	pressure["carrier_id"] = "enemy.1"
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("stolen carrier pressure rejected: %s" % str(result))
	var pursue: Dictionary = _goal(result, "pursue")
	if pursue.is_empty() or str((pursue["planned_primary"] as Dictionary)["target_id"]) != "enemy.1":
		return _fail("stolen carrier was not exact pursuit target")
	if not str(pursue["goal_id"]).contains(".hunter."):
		return _fail("carrier pursuit lacked hunter candidate semantics")
	return _pass()


static func _t_pursue_far_end() -> Dictionary:
	var context: Dictionary = _context("pursue", "objective", "quarry")
	(context["objective_pressure"] as Dictionary)["destination_region"] = [{"col": 5, "row": 2}]
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("quarry pressure rejected")
	var withdraw: Dictionary = _goal(result, "withdraw")
	if withdraw.is_empty():
		return _fail("quarry withdraw missing")
	if (withdraw["destination_region"] as Array).has(context["origin"]):
		return _fail("quarry far-end region included current cell")
	if (withdraw["destination_region"] as Array) != [{"col": 5, "row": 2}]:
		return _fail("quarry did not use caller-supplied far-end region")
	return _pass()


static func _t_guide_join_boundary() -> Dictionary:
	var nonjoining: Dictionary = _context("guide_spirit", "objective", "spirit")
	var nonjoining_result: Dictionary = Service.build_goals(nonjoining)
	if not _has_goal(nonjoining_result, "advance", "spirit"):
		return _fail("nonjoining spirit missing dormant objective-phase plan")
	var joined: Dictionary = _context("guide_spirit", "party", "spirit")
	(joined["objective_pressure"] as Dictionary)["spirit_joins_battle"] = true
	var joined_result: Dictionary = Service.build_goals(joined)
	if not bool(joined_result["valid"]):
		return _fail("joined spirit rejected: %s" % str(joined_result))
	for goal_value: Variant in joined_result["goals"] as Array:
		if str((goal_value as Dictionary)["purpose"]) == "escort":
			return _fail("joined spirit self-escorted")
	var escort_party: Dictionary = _context("guide_spirit", "party")
	var escort_result: Dictionary = Service.build_goals(escort_party, NO_NEAR_ENGAGE)
	if not _has_goal(escort_result, "escort", "protector"):
		return _fail("escort party did not receive escort purpose")
	if not _has_goal(Service.build_goals(escort_party), "engage", "breaker"):
		return _fail("live radius: escort party did not receive the near engage")
	return _pass()


## A mover already in melee range must not receive a competing `advance` goal, and
## its engage region must KEEP the mover's own cell, so the option generator can
## publish the zero-step stay: in range is in range, with or without a step.
static func _t_adjacent_combat_direct_engage() -> Dictionary:
	for alignment: String in ["party", "hostile"]:
		var context: Dictionary = _context("combat", alignment)
		var mover_id: String = str(context["mover_id"])
		var hostile_id: String = "enemy.1" if alignment == "party" else "echo.1"
		var origin := {"col": 3, "row": 2}
		var mover: Dictionary = _actor_ref(context, mover_id)
		mover["position"] = origin
		context["origin"] = origin
		var occupancy: Dictionary = context["occupancy"] as Dictionary
		occupancy.erase("1,2")
		occupancy["3,2"] = mover_id

		var result: Dictionary = Service.build_goals(context)
		if not bool(result["valid"]):
			return _fail("adjacent combat %s rejected: %s" % [alignment, str(result)])
		var goals: Array = result["goals"] as Array
		if goals.size() != 1:
			return _fail("adjacent combat %s retained non-direct goals: %s" % [alignment, str(goals)])
		var engage: Dictionary = goals[0] as Dictionary
		var plan: Dictionary = engage["planned_primary"] as Dictionary
		if str(engage["purpose"]) != "engage" \
				or float(engage["urgency"]) != 0.5 \
				or not (engage["destination_region"] as Array).has(origin) \
				or str(plan["type"]) != "melee_attack" \
				or str(plan["target_id"]) != hostile_id:
			return _fail("adjacent combat %s did not select direct melee engage: %s" % [alignment, str(engage)])
	return _pass()


static func _t_canonical_reversal() -> Dictionary:
	var context_a: Dictionary = _context("recover", "party")
	var context_b: Dictionary = _reverse_dictionary(context_a)
	var pressure_a: Dictionary = context_a["objective_pressure"] as Dictionary
	var reversed_region: Array = (pressure_a["destination_region"] as Array).duplicate(true)
	reversed_region.reverse()
	context_b["objective_pressure"] = _rebuild_pressure(pressure_a, reversed_region)
	(context_b["perceived_actors"] as Array).reverse()
	var result_a: Dictionary = Service.build_goals(context_a)
	context_b["relationships"] = _reverse_dictionary(context_a["relationships"] as Dictionary)
	context_b["occupancy"] = _reverse_dictionary(context_a["occupancy"] as Dictionary)
	var reversed_actors: Array = []
	for actor_value: Variant in context_b["perceived_actors"] as Array:
		reversed_actors.append(_reverse_dictionary(actor_value as Dictionary))
	context_b["perceived_actors"] = reversed_actors
	var result_b: Dictionary = Service.build_goals(context_b)
	if result_a != result_b:
		return _fail("reversed insertion order changed pressure result:\n%s\n%s" % [str(result_a), str(result_b)])
	return _pass()


static func _t_numeric_region_order() -> Dictionary:
	var plan := {"type": "actor.guard", "target_id": "", "payload": {}}
	var fallback := {"type": "actor.idle", "target_id": "", "payload": {}}
	var goal_10: Dictionary = GoalContract.build(
		"goal.protect.intercept.blocker.c10r0", "intercept", [{"col": 10, "row": 0}],
		0.75, 0.0, [], ["mode.protect", "role.blocker"], plan, fallback
	)
	var goal_2: Dictionary = GoalContract.build(
		"goal.protect.intercept.blocker.c2r0", "intercept", [{"col": 2, "row": 0}],
		0.75, 0.0, [], ["mode.protect", "role.blocker"], plan, fallback
	)
	var forward: Array = [{"bucket": "tactical", "goal": goal_10}, {"bucket": "tactical", "goal": goal_2}]
	var reversed: Array = forward.duplicate(true)
	reversed.reverse()
	forward.sort_custom(Callable(Service, "_candidate_before"))
	reversed.sort_custom(Callable(Service, "_candidate_before"))
	if forward != reversed:
		return _fail("numeric region sort changed under reversed insertion")
	if str(((forward[0] as Dictionary)["goal"] as Dictionary)["goal_id"]) != "goal.protect.intercept.blocker.c2r0":
		return _fail("numeric region comparator placed c10 before c2")
	return _pass()


static func _t_perceived_truth_and_sources() -> Dictionary:
	var context: Dictionary = _context("protect", "party")
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	pressure["pressure_sources"] = ["state.authored_fixture"]
	(context["perceived_planning_cells"] as Dictionary)["2,3"] = false
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("truth filtering rejected context: %s" % str(result))
	for goal_value: Variant in result["goals"] as Array:
		var goal: Dictionary = goal_value as Dictionary
		if (goal["destination_region"] as Array).has({"col": 2, "row": 3}):
			return _fail("goal retained unperceived destination cell")
		if not (goal["pressure_sources"] as Array).has("state.authored_fixture"):
			return _fail("valid authored pressure source was dropped")
	var invalid: Dictionary = _context("combat", "party")
	(invalid["objective_pressure"] as Dictionary)["pressure_sources"] = ["hidden.omniscient"]
	var invalid_result: Dictionary = Service.build_goals(invalid)
	if bool(invalid_result["valid"]) or str(invalid_result["reason"]) != "invalid_pressure_source":
		return _fail("non-grammar pressure source was not rejected")
	return _pass()


static func _t_factual_role_crosschecks() -> Dictionary:
	var mismatch: Dictionary = _context("recover", "party", "holder")
	(mismatch["objective_pressure"] as Dictionary)["holder_id"] = "echo.someone_else"
	var mismatch_result: Dictionary = Service.build_goals(mismatch)
	if bool(mismatch_result["valid"]) or str(mismatch_result["reason"]) != "factual_role_mover_mismatch":
		return _fail("factual holder role accepted for another mover")
	var contradictory: Dictionary = _context("protect", "party", "holder")
	(contradictory["objective_pressure"] as Dictionary)["carrier_id"] = "echo.mover"
	var contradictory_result: Dictionary = Service.build_goals(contradictory)
	if bool(contradictory_result["valid"]) or str(contradictory_result["reason"]) != "contradictory_factual_roles":
		return _fail("multiple factual roles for mover were accepted")
	return _pass()


static func _t_cap_complete_and_progress() -> Dictionary:
	var context: Dictionary = _context("protect", "party")
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	pressure["progress_current"] = 3
	pressure["progress_required"] = 2
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("complete candidate fixture rejected")
	var goals: Array = result["goals"] as Array
	if goals.size() > 3:
		return _fail("goal cap exceeded")
	for goal_value: Variant in goals:
		var goal: Dictionary = goal_value as Dictionary
		if float(goal["objective_progress"]) != 1.0:
			return _fail("objective progress did not clamp")
		if (goal["planned_primary"] as Dictionary).is_empty():
			return _fail("incomplete primary plan emitted")
		if not str(goal["goal_id"]).begins_with("goal.protect."):
			return _fail("unstable goal ID emitted")
	return _pass()


static func _t_objective_alignment_gate() -> Dictionary:
	for mode: String in ["combat", "purify_shrine", "recover", "protect", "endure"]:
		var context: Dictionary = _context(mode, "objective")
		var result: Dictionary = Service.build_goals(context)
		if not bool(result["valid"]) or not (result["goals"] as Array).is_empty():
			return _fail("unauthored objective mover received %s goals: %s" % [mode, str(result)])
	var joined_objective: Dictionary = _context("guide_spirit", "objective", "spirit")
	(joined_objective["objective_pressure"] as Dictionary)["spirit_joins_battle"] = true
	var joined_objective_result: Dictionary = Service.build_goals(joined_objective)
	if not bool(joined_objective_result["valid"]) or not (joined_objective_result["goals"] as Array).is_empty():
		return _fail("joined spirit remained objective-aligned")
	return _pass()


static func _t_all_hostiles_blocked_first() -> Dictionary:
	var context: Dictionary = _context("combat", "party")
	var blocked: Dictionary = _actor("enemy.0", {"col": 0, "row": 0}, "enemy")
	(context["perceived_actors"] as Array).append(blocked)
	(context["relationships"] as Dictionary)["enemy.0"] = "hostile"
	(context["occupancy"] as Dictionary)["0,0"] = "enemy.0"
	for key: String in ["0,1", "1,0", "1,1"]:
		(context["perceived_planning_cells"] as Dictionary)[key] = false
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("blocked-first hostile fixture rejected: %s" % str(result))
	var engage: Dictionary = _goal(result, "engage")
	if engage.is_empty() or str((engage["planned_primary"] as Dictionary)["target_id"]) != "enemy.1":
		return _fail("blocked first hostile suppressed later truthful hostile")
	return _pass()


static func _t_guide_authoritative_spirit_id() -> Dictionary:
	var context: Dictionary = _context("guide_spirit", "hostile")
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	if str(pressure["objective_id"]) == str(pressure["spirit_id"]):
		return _fail("fixture failed to separate objective and spirit IDs")
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("GUIDE hostile fixture rejected: %s" % str(result))
	for purpose: String in ["advance", "engage"]:
		var goal: Dictionary = _goal(result, purpose)
		if not goal.is_empty() and str((goal["planned_primary"] as Dictionary)["target_id"]) == "objective.relic":
			return _fail("GUIDE hostile targeted objective_id instead of spirit_id")
	var advance: Dictionary = _goal(result, "advance")
	if advance.is_empty() or str((advance["planned_primary"] as Dictionary)["target_id"]) != "guide.spirit":
		return _fail("GUIDE hostile advance did not target authoritative spirit")
	return _pass()


static func _t_unknown_and_pursue_engage() -> Dictionary:
	var context: Dictionary = _context("pursue", "party")
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	pressure["objective_known"] = false
	pressure["objective_position"] = {}
	pressure["destination_region"] = []
	pressure["approach_region"] = []
	pressure["fallback_region"] = []
	pressure["quarry_id"] = ""
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]) or not _has_goal(result, "engage", "baseline"):
		return _fail("unknown PURSUE did not retain truthful combat-safety engage")
	return _pass()


static func _t_hostile_carrier_ordinary_only() -> Dictionary:
	var context: Dictionary = _context("protect", "hostile", "carrier")
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	pressure["totem_stolen"] = true
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("hostile carrier fixture rejected: %s" % str(result))
	for goal_value: Variant in result["goals"] as Array:
		var goal: Dictionary = goal_value as Dictionary
		if not str(goal["goal_id"]).contains(".baseline.") or str(goal["goal_id"]).contains("custody_threat"):
			return _fail("hostile carrier received deferred custody/carry semantics")
		if not str(goal["purpose"]) in ["advance", "engage"]:
			return _fail("hostile carrier received non-ordinary purpose")
	return _pass()


static func _t_exact_goal_semantics() -> Dictionary:
	var context: Dictionary = _context("protect", "party")
	var live: Dictionary = Service.build_goals(context)
	if not _has_goal(live, "engage", "breaker") or not _has_goal(live, "intercept", "blocker") \
			or _has_goal(live, "protect", "protector"):
		return _fail("live radius: the near engage did not take the DIRECT bucket: %s" % str(live))
	var result: Dictionary = Service.build_goals(context, NO_NEAR_ENGAGE)
	if not bool(result["valid"]):
		return _fail("exact semantics fixture rejected")
	var protect: Dictionary = _goal(result, "protect")
	if protect.is_empty() or float(protect["urgency"]) != 0.75:
		return _fail("protect role/urgency missing")
	if str(protect["goal_id"]) != "goal.protect.protect.protector.c2r3":
		return _fail("protect stable ID mismatch: %s" % str(protect.get("goal_id", "")))
	var primary: Dictionary = protect["planned_primary"] as Dictionary
	var fallback: Dictionary = protect["declared_fallback"] as Dictionary
	if primary != {"type": "actor.guard", "target_id": "", "payload": {}}:
		return _fail("structure protection did not use exact guard plan")
	if fallback != {"type": "actor.idle", "target_id": "", "payload": {}}:
		return _fail("protect fallback was not explicit idle")
	for source: String in ["mode.protect", "objective.objective.relic", "role.protector"]:
		if not (protect["pressure_sources"] as Array).has(source):
			return _fail("protect source missing: %s" % source)
	return _pass()


static func _t_exact_mode_alignment_matrix() -> Dictionary:
	var enemy_region: Array = [
		{"col": 3, "row": 1}, {"col": 3, "row": 2}, {"col": 4, "row": 1},
		{"col": 4, "row": 3}, {"col": 5, "row": 1}, {"col": 5, "row": 2},
		{"col": 5, "row": 3},
	]
	var objective_region: Array = [
		{"col": 2, "row": 2}, {"col": 2, "row": 3}, {"col": 2, "row": 4},
		{"col": 3, "row": 2}, {"col": 3, "row": 4}, {"col": 4, "row": 3},
		{"col": 4, "row": 4},
	]
	var spirit_region: Array = [
		{"col": 2, "row": 3}, {"col": 2, "row": 4}, {"col": 2, "row": 5},
		{"col": 3, "row": 5}, {"col": 4, "row": 3}, {"col": 4, "row": 4},
		{"col": 4, "row": 5},
	]
	var destination_region: Array = [{"col": 2, "row": 3}, {"col": 3, "row": 2}, {"col": 4, "row": 3}]
	var approach_region: Array = [{"col": 2, "row": 2}, {"col": 3, "row": 1}]
	# V2-COMBAT-002 Slice 4 (§13.6): PURSUE cutoff TARGETING is now projected from
	# the quarry's traversable escape graph, so the authored fallback_region
	# ([{0,2}]) no longer describes the cut_off destination. This is the corridor
	# the quarry must actually cross to reach the escape BAND, filtered to the
	# cells this mover can reach no later than the quarry.
	#
	# Board 6x6 (square -> band = rows 4 and 5). Quarry (4,2), mover (1,2),
	# structure blocker (3,3). The quarry reaches the band in 2 steps, so the
	# corridor is {(4,3),(5,3),(3,4),(4,4),(5,4)}; of those only (3,4) is reachable
	# by the mover in <= 2 steps ((1,2)->(2,3)->(3,4)), so it is the sole
	# interception cell.
	#
	# This SHRANK when escape targeting was corrected from the far-end LINE to the
	# `>= max-1` BAND that `is_escaped` actually wins on. The old expectation
	# ([{2,5},{3,4},{3,5},{4,5}]) projected routes to row 5 — one row deeper than
	# the quarry ever needs to travel — so it named cells that are irrelevant to
	# the real race.
	var pursue_cutoff_corridor: Array = [{"col": 3, "row": 4}]
	var matrix: Array = [
		# A non-adjacent hostile now yields ONE goal, not two. The second was a purpose-
		# `advance` duplicate over the identical region that could only plan actor.move,
		# and it outranked the engage on urgency — so a mover that closed to melee range
		# could not attack. `engage` inherits the TACTICAL/HIGH slot it vacated.
		["combat", "party", [["engage", "baseline", "enemy.1", 0.75, enemy_region, ["enemy.1"]]]],
		["combat", "hostile", [["engage", "baseline", "echo.1", 0.75, enemy_region, ["echo.1"]]]],
		["purify_shrine", "party", [["intercept", "blocker", "", 0.75, approach_region, ["objective.relic"]], ["protect", "protector", "", 0.75, destination_region, ["objective.relic"]], ["engage", "baseline", "enemy.1", 0.50, enemy_region, ["enemy.1"]]]],
		["purify_shrine", "hostile", [["advance", "breaker", "objective.relic", 0.75, approach_region, ["objective.relic"]], ["engage", "baseline", "echo.1", 0.50, enemy_region, ["echo.1"]], ["engage", "breaker", "objective.relic", 0.50, objective_region, ["objective.relic"]]]],
		["recover", "party", [["engage", "breaker", "enemy.1", 1.0, enemy_region, ["enemy.1"]], ["intercept", "screener", "", 0.75, approach_region, ["objective.relic"]]]],
		["recover", "hostile", [["advance", "breaker", "echo.1", 1.0, enemy_region, ["echo.1"]], ["intercept", "blocker", "", 0.75, approach_region, ["objective.relic"]], ["engage", "baseline", "echo.1", 0.50, enemy_region, ["echo.1"]]]],
		["protect", "party", [["engage", "breaker", "enemy.1", 1.0, enemy_region, ["enemy.1"]], ["intercept", "blocker", "", 0.75, approach_region, ["objective.relic"]]]],
		["protect", "hostile", [["advance", "custody_threat", "objective.relic", 1.0, destination_region, ["objective.relic"]], ["engage", "baseline", "echo.1", 0.50, enemy_region, ["echo.1"]], ["engage", "breaker", "objective.relic", 0.50, objective_region, ["objective.relic"]]]],
		["endure", "party", [["engage", "baseline", "enemy.1", 0.75, enemy_region, ["enemy.1"]]]],
		["endure", "hostile", [["engage", "baseline", "echo.1", 0.75, enemy_region, ["echo.1"]]]],
		["pursue", "party", [["pursue", "hunter", "enemy.1", 1.0, enemy_region, ["enemy.1"]], ["cut_off", "blocker", "", 0.75, pursue_cutoff_corridor, ["enemy.1"]]]],
		["pursue", "hostile", []],
		["guide_spirit", "party", [["engage", "breaker", "enemy.1", 1.0, enemy_region, ["enemy.1"]], ["intercept", "rear_guard", "", 0.75, approach_region, ["guide.spirit"]]]],
		["guide_spirit", "hostile", [["advance", "escort_threat", "guide.spirit", 1.0, destination_region, ["guide.spirit"]], ["engage", "baseline", "echo.1", 0.50, enemy_region, ["echo.1"]], ["engage", "breaker", "guide.spirit", 0.50, spirit_region, ["guide.spirit"]]]],
	]
	for case_value: Variant in matrix:
		var case: Array = case_value as Array
		var context: Dictionary = _context(str(case[0]), str(case[1]))
		var result: Dictionary = Service.build_goals(context)
		if not bool(result["valid"]):
			return _fail("matrix case rejected %s/%s: %s" % [str(case[0]), str(case[1]), str(result)])
		var expected: Array = case[2] as Array
		var goals: Array = result["goals"] as Array
		if goals.size() != expected.size():
			return _fail("matrix size mismatch %s/%s: %s" % [str(case[0]), str(case[1]), str(goals)])
		for index: int in range(expected.size()):
			var goal: Dictionary = goals[index] as Dictionary
			var semantic: Array = expected[index] as Array
			var role: String = str(goal["goal_id"]).split(".")[3]
			var plan: Dictionary = goal["planned_primary"] as Dictionary
			if [str(goal["purpose"]), role, str(plan["target_id"]), float(goal["urgency"])] != semantic.slice(0, 4):
				return _fail("matrix projection mismatch %s/%s[%d]: %s" % [str(case[0]), str(case[1]), index, str(goal)])
			var exact_result: Dictionary = _assert_exact_goal(context, goal, semantic[4] as Array, semantic[5] as Array)
			if not bool(exact_result["ok"]):
				return exact_result
	var quarry_result: Dictionary = Service.build_goals(_context("pursue", "objective", "quarry"))
	if not _has_goal(quarry_result, "withdraw", "quarry") or (quarry_result["goals"] as Array).size() != 1:
		return _fail("matrix objective quarry missing")
	var quarry_context: Dictionary = _context("pursue", "objective", "quarry")
	var quarry_exact: Dictionary = _assert_exact_goal(quarry_context, (quarry_result["goals"] as Array)[0] as Dictionary, destination_region, [])
	if not bool(quarry_exact["ok"]):
		return quarry_exact
	var spirit_context: Dictionary = _context("guide_spirit", "objective", "spirit")
	var spirit_result: Dictionary = Service.build_goals(spirit_context)
	if not _has_goal(spirit_result, "advance", "spirit") or (spirit_result["goals"] as Array).size() != 1:
		return _fail("matrix objective spirit missing")
	var spirit_exact: Dictionary = _assert_exact_goal(spirit_context, (spirit_result["goals"] as Array)[0] as Dictionary, destination_region, ["objective.relic"])
	if not bool(spirit_exact["ok"]):
		return spirit_exact
	return _pass()


static func _t_pursue_fallback_intercept_and_reverse() -> Dictionary:
	var fallback_context: Dictionary = _context("pursue", "party")
	_add_second_hostile(fallback_context)
	var fallback_result: Dictionary = Service.build_goals(fallback_context)
	if not bool(fallback_result["valid"]) or not _has_goal(fallback_result, "cut_off", "blocker"):
		return _fail("PURSUE fallback region did not emit cut_off")
	if _has_goal(fallback_result, "intercept", "blocker"):
		return _fail("PURSUE fallback region also emitted intercept")
	var safety: Dictionary = _goal(fallback_result, "engage")
	if safety.is_empty() or str((safety["planned_primary"] as Dictionary)["target_id"]) != "enemy.2":
		return _fail("PURSUE did not retain separate-hostile safety engage")
	# V2-COMBAT-002 Slice 4 (§13.6): with a live quarry the escape-graph corridor is
	# the cutoff target whether or not the authority authored a fallback_region, so
	# removing that region no longer demotes cut_off to a geometric intercept.
	var no_fallback: Dictionary = _context("pursue", "party")
	_add_second_hostile(no_fallback)
	(no_fallback["objective_pressure"] as Dictionary)["fallback_region"] = []
	var no_fallback_result: Dictionary = Service.build_goals(no_fallback)
	if not bool(no_fallback_result["valid"]) or not _has_goal(no_fallback_result, "cut_off", "blocker"):
		return _fail("PURSUE without fallback did not emit projected cut_off")
	if _has_goal(no_fallback_result, "intercept", "blocker"):
		return _fail("PURSUE with a projectable corridor fell back to geometric intercept")
	# The geometric approach lane remains the last resort: with no quarry left to
	# project a corridor from, PURSUE still emits the authored intercept.
	var no_corridor: Dictionary = _context("pursue", "party")
	_add_second_hostile(no_corridor)
	(no_corridor["objective_pressure"] as Dictionary)["fallback_region"] = []
	for actor_value: Variant in no_corridor["perceived_actors"] as Array:
		var actor: Dictionary = actor_value as Dictionary
		if str(actor["id"]) == "enemy.1":
			actor["is_dead"] = true
	var no_corridor_result: Dictionary = Service.build_goals(no_corridor)
	if not bool(no_corridor_result["valid"]) or not _has_goal(no_corridor_result, "intercept", "blocker"):
		return _fail("PURSUE without a projectable corridor did not emit intercept")
	if _has_goal(no_corridor_result, "cut_off", "blocker"):
		return _fail("PURSUE without a projectable corridor emitted cut_off")
	var reversed: Dictionary = no_fallback.duplicate(true)
	(reversed["perceived_actors"] as Array).reverse()
	reversed["relationships"] = _reverse_dictionary(no_fallback["relationships"] as Dictionary)
	reversed["occupancy"] = _reverse_dictionary(no_fallback["occupancy"] as Dictionary)
	if Service.build_goals(reversed) != no_fallback_result:
		return _fail("reversed PURSUE facts changed cutoff/intercept result")
	return _pass()


static func _t_guide_dead_ko() -> Dictionary:
	for alignment: String in ["party", "hostile"]:
		for state_field: String in ["is_dead", "is_ko"]:
			var context: Dictionary = _context("guide_spirit", alignment)
			_actor_ref(context, "guide.spirit")[state_field] = true
			var result: Dictionary = Service.build_goals(context)
			if not bool(result["valid"]):
				return _fail("GUIDE %s %s spirit rejected context" % [alignment, state_field])
			for goal_value: Variant in result["goals"] as Array:
				var goal: Dictionary = goal_value as Dictionary
				if (goal["relevant_actors"] as Array).has("guide.spirit"):
					return _fail("GUIDE %s %s targeted inactive spirit" % [alignment, state_field])
			if not _has_goal(result, "engage", "baseline"):
				return _fail("GUIDE %s %s lost unrelated truthful engage" % [alignment, state_field])
	for state_field: String in ["is_dead", "is_ko"]:
		var objective: Dictionary = _context("guide_spirit", "objective", "spirit")
		_actor_ref(objective, "objective.mover")[state_field] = true
		var objective_result: Dictionary = Service.build_goals(objective)
		if not bool(objective_result["valid"]) or not (objective_result["goals"] as Array).is_empty():
			return _fail("inactive objective spirit mover did not return authored empty")
	return _pass()


## A party mover gets the CRITICAL breaker engage when a hostile is 2 cells from the relic,
## object or spirit, and not at 3. The board stays valid: the same hostile gets no baseline twin.
static func _t_near_objective_engage_radius() -> Dictionary:
	for mode: String in ["recover", "protect", "guide_spirit"]:
		for distance: int in [2, 3]:
			var context: Dictionary = _context(mode, "party")
			# The fixture relic is at (3,3) and the spirit at (3,4). Both measure from row.
			var anchor_row: int = 4 if mode == "guide_spirit" else 3
			var hostile_cell := {"col": 3, "row": anchor_row - distance}
			_actor_ref(context, "enemy.1")["position"] = hostile_cell
			(context["occupancy"] as Dictionary).erase("4,2")
			(context["occupancy"] as Dictionary)["%d,%d" % [hostile_cell["col"], hostile_cell["row"]]] = "enemy.1"
			var result: Dictionary = Service.build_goals(context)
			if not bool(result["valid"]):
				return _fail("%s@%d rejected: %s" % [mode, distance, str(result)])
			var near: bool = _has_goal(result, "engage", "breaker")
			if near != (distance == 2):
				return _fail("%s: hostile at %d gave breaker engage=%s: %s" % [mode, distance, str(near), str(result["goals"])])
			if near and float(_goal(result, "engage")["urgency"]) != Service.CRITICAL:
				return _fail("%s: near engage was not CRITICAL" % mode)
	return _pass()


## RECOVER holder, live radius: the hold goal stays, and each engage ends next to the relic.
static func _t_recover_holder_leash_live_radius() -> Dictionary:
	var relic := {"col": 3, "row": 3}
	for allies: int in [0, 1]:
		var holder: Dictionary = _context("recover", "party", "holder")
		_move(holder, "echo.mover", {"col": 2, "row": 2})
		holder["origin"] = {"col": 2, "row": 2}
		if allies == 1:
			_add_friend(holder, {"col": 0, "row": 0})
		_move(holder, "enemy.1", {"col": 3, "row": 1})  # 2 cells from the relic
		var result: Dictionary = Service.build_goals(holder)
		var engage: Dictionary = _goal(result, "engage")
		if not _has_goal(result, "hold", "holder") or engage.is_empty():
			return _fail("%d allies: holder goals %s" % [allies, str(result)])
		for cell: Dictionary in engage["destination_region"] as Array:
			if Service._chebyshev(cell, relic) > 1:
				return _fail("holder engage cell %s is not next to the relic" % str(cell))
		if result["bound_goal_ids"] != [str(engage["goal_id"])]:
			return _fail("holder engage is not bound: %s" % str(result["bound_goal_ids"]))
		_move(holder, "enemy.1", {"col": 3, "row": 0})  # no cell next to the relic can reach it
		var far: Dictionary = Service.build_goals(holder)
		if not _goal(far, "engage").is_empty() or not _has_goal(far, "hold", "holder"):
			return _fail("holder engaged an enemy it must leave the relic to hit: %s" % str(far))
	var runner: Dictionary = _context("recover", "party")
	if not (Service.build_goals(runner)["bound_goal_ids"] as Array).is_empty():
		return _fail("a runner was leashed")
	return _pass()


## PROTECT, line held. Fixture: mover (1,2), enemy (4,2), object (3,3).
static func _t_protect_line_goals() -> Dictionary:
	var line := {"hold_line": true, "objective_engage_radius": 6}
	var member: Dictionary = _context("protect", "party")
	var met: Dictionary = Service.build_goals(member, line)
	if not _has_goal(met, "engage", "breaker") or _has_goal(met, "protect", "protector") or _has_goal(met, "intercept", "blocker"):
		return _fail("line member near an enemy: %s" % str(met["goals"]))
	var far: Dictionary = Service.build_goals(member, {"hold_line": true, "objective_engage_radius": 0})
	if not _has_goal(far, "engage", "baseline") or _has_goal(far, "protect", "protector"):
		return _fail("line member with no enemy in the radius did not go to stop it: %s" % str(far["goals"]))
	# The anchor, low health (no fall back), away from the object: it returns or attacks from a duty cell.
	var anchor: Dictionary = _context("protect", "party", "holder")
	_actor_ref(anchor, "echo.mover")["health_ratio"] = 0.1
	var result: Dictionary = Service.build_goals(anchor, line)
	var engage: Dictionary = _goal(result, "engage")
	if not _has_goal(result, "advance", "holder") or _has_goal(result, "withdraw", "baseline") or engage.is_empty() \
			or result["bound_goal_ids"] != [str(engage["goal_id"])]:
		return _fail("anchor goals: %s" % str(result))
	for cell: Dictionary in engage["destination_region"] as Array:
		if Service._chebyshev(cell, {"col": 3, "row": 3}) > 1:
			return _fail("anchor engage cell %s is not next to the object" % str(cell))
	_move(anchor, "echo.mover", {"col": 2, "row": 3})
	anchor["origin"] = {"col": 2, "row": 3}
	_move(anchor, "enemy.1", {"col": 5, "row": 0})
	var idle: Dictionary = Service.build_goals(anchor, line)
	if not _has_goal(idle, "hold", "holder") or not _goal(idle, "engage").is_empty():
		return _fail("anchor at the object with a far enemy: %s" % str(idle))
	# No open way to the object: the anchor fights as a line member.
	var cut: Dictionary = _context("protect", "party", "holder")
	_block(cut, [{"col": 2, "row": 3}, {"col": 3, "row": 2}, {"col": 4, "row": 3}])
	var free: Dictionary = Service.build_goals(cut, line)
	if not (free["bound_goal_ids"] as Array).is_empty() or _goal(free, "engage").is_empty():
		return _fail("anchor with no open way did not fight: %s" % str(free))
	return _pass()


## A badly hurt enemy next to the object: with the key it only attacks from its cell; it does not advance or
## fall back. Without the key, away from the object, or as the carrier, the goals stay as they were.
static func _t_protect_enemy_strikes_object() -> Dictionary:
	var on := {"enemy_strikes_object": true}
	for next_to: bool in [true, false]:
		var context: Dictionary = _context("protect", "hostile")
		_actor_ref(context, "enemy.mover")["health_ratio"] = 0.1
		var cell: Dictionary = {"col": 2, "row": 3} if next_to else {"col": 1, "row": 2}
		_move(context, "enemy.mover", cell)
		context["origin"] = cell
		var plain: Dictionary = Service.build_goals(context)
		var result: Dictionary = Service.build_goals(context, on)
		if not _has_goal(plain, "advance", "custody_threat") or not _has_goal(plain, "withdraw", "baseline"):
			return _fail("key absent: %s" % str(plain))
		if not next_to:
			if result != plain:
				return _fail("away from the object the key changed the goals: %s" % str(result))
			continue
		var engage: Dictionary = (result["goals"] as Array)[0]
		if (result["goals"] as Array).size() != 2 or engage["destination_region"] != [cell] or float(engage["urgency"]) != 1.0 \
				or engage["relevant_actors"] != ["objective.relic"] or _has_goal(result, "withdraw", "baseline"):
			return _fail("next to the object: %s" % str(result))
		var carrier: Dictionary = _context("protect", "hostile", "carrier")
		(carrier["objective_pressure"] as Dictionary)["totem_stolen"] = true
		_actor_ref(carrier, "enemy.mover")["health_ratio"] = 0.1
		_move(carrier, "enemy.mover", cell)
		carrier["origin"] = cell
		if not _has_goal(Service.build_goals(carrier, on), "withdraw", "baseline") \
				or Service.build_goals(carrier, on) != Service.build_goals(carrier):
			return _fail("the key changed the carrier: %s" % str(Service.build_goals(carrier, on)))
	return _pass()


static func _t_protect_chase_carrier() -> Dictionary:
	var context: Dictionary = _context("protect", "party")
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	pressure["totem_stolen"] = true
	pressure["carrier_id"] = "enemy.1"
	var on := {"chase_carrier": true, "hold_line": true}
	for case: Array in [[{}, true, true], [on, true, false], [on, false, true]]:  # [config, carrier lives, cut-off]
		_actor_ref(context, "enemy.1")["is_dead"] = not case[1]
		var result: Dictionary = Service.build_goals(context, case[0])
		if not bool(result["valid"]) or _has_goal(result, "pursue", "hunter") != case[1] \
				or _has_goal(result, "cut_off", "blocker") != case[2]:
			return _fail("%s: %s" % [str(case), str(result)])
	return _pass()


static func _t_two_near_enemies_one_engage() -> Dictionary:
	for mode: String in ["recover", "protect", "guide_spirit"]:
		var context: Dictionary = _context(mode, "party")
		_move(context, "enemy.1", {"col": 3, "row": 2})
		_add_second_hostile(context)
		_move(context, "enemy.2", {"col": 5, "row": 4})
		var result: Dictionary = Service.build_goals(context)
		if not bool(result["valid"]) or (result["goals"] as Array).is_empty():
			return _fail("%s: two near enemies gave no goals: %s" % [mode, str(result)])
		var breakers: int = 0
		for goal: Dictionary in result["goals"] as Array:
			if str(goal["goal_id"]).contains(".engage.breaker."):
				breakers += 1
		if breakers != 1:
			return _fail("%s: %d near engages: %s" % [mode, breakers, str(result["goals"])])
	return _pass()


## Escort started: the only Echo inside escort_radius attacks only from inside it.
static func _t_guide_escort_company_leash() -> Dictionary:
	for company: bool in [false, true]:
		var context: Dictionary = _context("guide_spirit", "party")
		(context["objective_pressure"] as Dictionary)["escort_started"] = true
		if company:
			_add_friend(context, {"col": 2, "row": 4})
		var result: Dictionary = Service.build_goals(context, {}, null, 2)
		if not bool(result["valid"]):
			return _fail("escort context rejected: %s" % str(result))
		if (result["bound_goal_ids"] as Array).is_empty() != company:
			return _fail("company=%s: bound goals %s" % [str(company), str(result["bound_goal_ids"])])
		if _has_goal(result, "escort", "protector") == company:
			return _fail("company=%s: escort goal in DIRECT is wrong: %s" % [str(company), str(result["goals"])])
		if company:
			continue
		for goal: Dictionary in result["goals"] as Array:
			for cell: Dictionary in goal["destination_region"] as Array:
				if Service._chebyshev(cell, {"col": 3, "row": 4}) > 2:
					return _fail("the only company may leave the radius: %s" % str(goal))
	return _pass()


## With the switch the same goals keep their ids and cells and plan a guard, also the goal of an
## escort that already stands beside its spirit.
static func _t_protect_ally_left_out() -> Dictionary:
	var context: Dictionary = _context("guide_spirit", "party")
	(context["objective_pressure"] as Dictionary)["escort_started"] = true
	_move(context, "guide.spirit", {"col": 2, "row": 2})
	(context["objective_pressure"] as Dictionary)["destination_region"] = [{"col": 1, "row": 2}]
	var with_action: Dictionary = Service.build_goals(context, {}, null, 2)
	var without: Dictionary = Service.build_goals(context, {Service.CFG_PROTECT_ALLY_OFF: true}, null, 2)
	if not bool(with_action["valid"]) or not bool(without["valid"]):
		return _fail("context rejected: %s / %s" % [with_action, without])
	var protects: int = 0
	var stays: bool = false
	var before: Array = with_action["goals"]
	var after: Array = without["goals"]
	if before.size() != after.size():
		return _fail("goal count changed: %s / %s" % [before, after])
	for index: int in range(before.size()):
		var old_goal: Dictionary = before[index]
		var new_goal: Dictionary = after[index]
		if old_goal["goal_id"] != new_goal["goal_id"] or old_goal["destination_region"] != new_goal["destination_region"]:
			return _fail("goal moved: %s / %s" % [old_goal, new_goal])
		if str((old_goal["planned_primary"] as Dictionary)["type"]) != "protect_ally":
			continue
		protects += 1
		stays = stays or (new_goal["destination_region"] as Array).has(context["origin"])
		if str((new_goal["planned_primary"] as Dictionary)["type"]) != "actor.guard":
			return _fail("no guard in place of protect_ally: %s" % str(new_goal))
	if protects == 0 or not stays:
		return _fail("fixture has no protect_ally goal that may stay: %s" % str(before))
	return _pass()


## A passage along row 2, the mover at col 0, an enemy at col 5 and friends that close the way.
static func _t_move_up() -> Dictionary:
	var passage: Array = ["0,2", "1,2", "2,2", "3,2", "4,2", "5,2"]
	var wide: Array = passage + ["0,3", "1,3", "2,3", "3,3", "4,3", "5,3"]
	# [name, cells, mover col, friends, steps, led spirit cell or {}, expected cell or ""]
	var cases: Array = [
		["closed way", passage, 0, ["3,2"], 3, {}, "2,2"],
		["walking range", passage, 0, ["3,2"], 1, {}, "1,2"],
		["through free cells only", passage, 0, ["2,2"], 5, {}, "1,2"],
		["open way", passage, 0, [], 3, {}, ""],
		["no nearer cell", passage, 2, ["3,2"], 3, {}, ""],
		["can strike", passage, 4, ["1,2"], 3, {}, ""],
		["led spirit", passage + ["3,1"], 0, ["4,2"], 3, {"col": 3, "row": 1}, "1,2"],
		["tie by cell", wide, 0, ["3,2", "3,3"], 2, {}, "2,2"],
		["no enemy ahead without fighters", ["0,2", "1,2", "2,2", "5,2"], 0, ["2,2"], 3, {}, ""],
	]
	for case_value: Variant in cases:
		var spirit_cell: Dictionary = case_value[5]
		var context: Dictionary = _context("guide_spirit" if not spirit_cell.is_empty() else "combat", "party")
		var cells: Dictionary = {}
		for key: String in case_value[1]:
			cells[key] = true
		context["authoritative_walkable"] = cells
		context["perceived_planning_cells"] = cells.duplicate()
		context["origin"] = {"col": int(case_value[2]), "row": 2}
		var occupancy: Dictionary = context["occupancy"]
		occupancy.clear()
		_actor_ref(context, "echo.mover")["position"] = context["origin"]
		_actor_ref(context, "enemy.1")["position"] = {"col": 5, "row": 2}
		occupancy["%d,2" % int(case_value[2])] = "echo.mover"
		occupancy["5,2"] = "enemy.1"
		(context["perceived_actors"] as Array).assign((context["perceived_actors"] as Array).filter(
			func(actor: Dictionary) -> bool: return str(actor["id"]) != "objective.relic"))
		var index: int = 0
		for key: String in case_value[3]:
			var friend_id: String = "echo.friend%d" % index
			var at: PackedStringArray = key.split(",")
			(context["perceived_actors"] as Array).append(_actor(friend_id, {"col": int(at[0]), "row": int(at[1])}, "echo"))
			(context["relationships"] as Dictionary)[friend_id] = "friendly"
			occupancy[key] = friend_id
			index += 1
		if not spirit_cell.is_empty():
			(context["objective_pressure"] as Dictionary)["escort_started"] = true
			_actor_ref(context, "guide.spirit")["position"] = spirit_cell
			occupancy["3,1"] = "guide.spirit"
		var goal: Dictionary = Service.move_up_goal(context, int(case_value[4]))
		var got: String = "" if goal.is_empty() else "%d,%d" % [
			int(goal["destination_region"][0]["col"]), int(goal["destination_region"][0]["row"])]
		if got != str(case_value[6]):
			return _fail("%s: expected '%s', got '%s'" % [case_value[0], case_value[6], got])
	return _pass()


## The lower-id enemy has free cells next to it, but a wall cuts them off: the engage goes to the
## other enemy. When no enemy has an open way, an engage goal stays.
static func _t_unreachable_enemy_takes_no_bucket() -> Dictionary:
	for mode: String in ["recover", "protect", "guide_spirit"]:
		var context: Dictionary = _context(mode, "party")
		_move(context, "enemy.1", {"col": 5, "row": 0})
		_block(context, [{"col": 3, "row": 0}, {"col": 3, "row": 1}, {"col": 3, "row": 2},
			{"col": 4, "row": 2}, {"col": 5, "row": 2}])
		_add_second_hostile(context)
		_move(context, "enemy.2", {"col": 0, "row": 5})
		var goal: Dictionary = _goal(Service.build_goals(context, NO_NEAR_ENGAGE), "engage")
		if goal.is_empty() or goal["relevant_actors"] != ["enemy.2"]:
			return _fail("%s: engage did not go to the reachable enemy: %s" % [mode, str(goal)])
		# Now close the mover in: no enemy has an open way.
		_block(context, [{"col": 0, "row": 1}, {"col": 1, "row": 1}, {"col": 2, "row": 1},
			{"col": 0, "row": 2}, {"col": 2, "row": 2}, {"col": 0, "row": 3}, {"col": 1, "row": 3},
			{"col": 2, "row": 3}])
		var shut: Dictionary = Service.build_goals(context, NO_NEAR_ENGAGE)
		if _goal(shut, "engage").is_empty():
			return _fail("%s: no enemy reachable gave no engage: %s" % [mode, str(shut)])
	return _pass()


## PROTECT, the Echo at (1,2) can attack enemy.1 at (0,2). enemy.2 stands near the object (3,3), then next to it.
static func _t_attack_now_leaves_only_for_duty() -> Dictionary:
	for case: Array in [[{"col": 5, "row": 4}, []], [{"col": 4, "row": 4}, ["enemy.2"]]]:
		var context: Dictionary = _context("protect", "party")
		_move(context, "enemy.1", {"col": 0, "row": 2})
		_add_second_hostile(context)
		_move(context, "enemy.2", case[0])
		var far: Array = (Service.build_goals(context)["goals"] as Array).filter(func(goal: Dictionary) -> bool:
			return str(goal["purpose"]) == "engage" and goal["relevant_actors"] == ["enemy.2"])
		if far.is_empty() != (case[1] as Array).is_empty():
			return _fail("enemy.2 at %s: goals toward it %s" % [str(case[0]), str(far)])
		# The same rule for goals whose way is known: enemy.1 can be attacked in this activation, enemy.2 not.
		var goals: Array = []
		for id: String in ["enemy.1", "enemy.2"]:
			var candidates: Array = []
			Service._add_actor_engage(candidates, "direct", context, context["objective_pressure"], "breaker", 1.0, id)
			goals.append(candidates[0]["goal"])
		var options: Array = [{"goal_id": goals[0]["goal_id"], "destination": goals[0]["destination_region"][0]},
			{"goal_id": goals[1]["goal_id"], "destination": {"col": 2, "row": 2}}]
		var dropped: Array = Service.far_engage_goal_ids(context, goals, options)
		if dropped.is_empty() == (case[1] as Array).is_empty():
			return _fail("enemy.2 at %s: dropped goals %s" % [str(case[0]), str(dropped)])
		if Service.far_engage_goal_ids(context, goals, options.slice(1)) != []:
			return _fail("no enemy can be attacked now, but a goal was dropped")
	return _pass()


## A near goal can have the id of the far goal that it replaces, because the id names a cell.
static func _t_near_goal_takes_no_old_options() -> Dictionary:
	var goals: Array = [{"goal_id": "goal.a"}, {"goal_id": "goal.b"}]
	var options: Array = [{"goal_id": "goal.a", "target": "far"}, {"goal_id": "goal.b", "target": "kept"}]
	var out: Array = Service.options_with_near(goals, options, ["goal.a"], [{"goal_id": "goal.a", "target": "near"}])
	var targets: Array = out.map(func(option: Dictionary) -> String: return str(option["target"]))
	return _pass() if targets == ["near", "kept"] else _fail("options after the near goal: %s" % str(targets))


## A goal that is tried and not accepted must not leave its stop-short data under the id of another goal.
static func _t_tried_goal_keeps_side_data_apart() -> Dictionary:
	var live: Dictionary = {"entries": {"goal.a": "own", "goal.b": "other"}}
	var trial: Dictionary = LiveMovementContextService._trial_stop_search(live)
	(trial["entries"] as Dictionary)["goal.a"] = "tried"
	if live["entries"]["goal.a"] != "own":
		return _fail("a tried goal changed the data: %s" % str(live["entries"]))
	LiveMovementContextService._take_stop_entries(live, ["goal.a", "goal.b"], trial)
	return _pass() if live["entries"] == {"goal.a": "tried"} else _fail("after accept: %s" % str(live["entries"]))


static func _t_recover_holder_no_way_no_leash() -> Dictionary:
	var holder: Dictionary = _context("recover", "party", "holder")
	_move(holder, "enemy.1", {"col": 1, "row": 0})
	var leashed: Dictionary = Service.build_goals(holder, NO_NEAR_ENGAGE)
	if not _goal(leashed, "engage").is_empty():
		return _fail("holder with an open way to the relic was not leashed: %s" % str(leashed))
	# The fixture relic's authored destination cells.
	_block(holder, [{"col": 2, "row": 3}, {"col": 3, "row": 2}, {"col": 4, "row": 3}])
	var free: Dictionary = Service.build_goals(holder, NO_NEAR_ENGAGE)
	if _goal(free, "engage").is_empty() or not (free["bound_goal_ids"] as Array).is_empty():
		return _fail("holder with no open way to the relic did not fight: %s" % str(free))
	return _pass()


static func _t_recover_only_adjacent_echo_keeps_relic() -> Dictionary:
	for company: bool in [false, true]:
		var context: Dictionary = _context("recover", "party")
		_move(context, "echo.mover", {"col": 2, "row": 2})
		context["origin"] = {"col": 2, "row": 2}
		if company:
			_add_friend(context, {"col": 4, "row": 4})
		var result: Dictionary = Service.build_goals(context)
		if _has_goal(result, "hold", "holder") == company:
			return _fail("company=%s: %s" % [str(company), str(result)])
		var engage: Dictionary = _goal(result, "engage")
		if not company and (engage.is_empty() or result["bound_goal_ids"] != [str(engage["goal_id"])]):
			return _fail("the only Echo next to the relic was not leashed: %s" % str(result))
	return _pass()


## Puts one structure on each cell, so no actor can walk through it.
static func _block(context: Dictionary, cells: Array) -> void:
	for cell: Dictionary in cells:
		var id: String = "wall.c%dr%d" % [int(cell["col"]), int(cell["row"])]
		(context["perceived_actors"] as Array).append(_actor(id, cell, "structure", true))
		(context["relationships"] as Dictionary)[id] = "neutral"
		(context["occupancy"] as Dictionary)["%d,%d" % [int(cell["col"]), int(cell["row"])]] = id


static func _move(context: Dictionary, actor_id: String, cell: Dictionary) -> void:
	var actor: Dictionary = _actor_ref(context, actor_id)
	var occupancy: Dictionary = context["occupancy"] as Dictionary
	occupancy.erase("%d,%d" % [int(actor["position"]["col"]), int(actor["position"]["row"])])
	actor["position"] = cell
	occupancy["%d,%d" % [int(cell["col"]), int(cell["row"])]] = actor_id


static func _add_friend(context: Dictionary, cell: Dictionary) -> void:
	(context["perceived_actors"] as Array).append(_actor("echo.friend", cell, "echo"))
	(context["relationships"] as Dictionary)["echo.friend"] = "friendly"
	(context["occupancy"] as Dictionary)["%d,%d" % [int(cell["col"]), int(cell["row"])]] = "echo.friend"


static func _t_pressure_covariance() -> Dictionary:
	var original: Dictionary = _context("protect", "party")
	var original_result: Dictionary = Service.build_goals(original)
	for transform_name: String in ["horizontal", "vertical", "transpose"]:
		var transformed: Dictionary = _transform_context(original, transform_name)
		var transformed_result: Dictionary = Service.build_goals(transformed)
		if not bool(transformed_result["valid"]):
			return _fail("%s pressure transform rejected: %s" % [transform_name, str(transformed_result)])
		var covariance: Dictionary = _assert_covariant(original_result, transformed_result, transform_name)
		if not bool(covariance["ok"]):
			return covariance
	return _pass()


# ---------------------------------------------------------------------------
# V2-COMBAT-002 Slice 6 Phase 6A — `data.combat.movement.pressure` config seam.
#
# The seam is an OPTIONAL trailing argument on `build_goals`. These tests pin
# three separate properties, because they can fail independently:
#   1. an ABSENT block reproduces the frozen Slice 4 constants exactly;
#   2. a PRESENT block is actually read (each key changes observable output);
#   3. a DEGENERATE block neither crashes nor silently empties a region.
# ---------------------------------------------------------------------------


## The full block, stated explicitly at the frozen constant values. Passing this
## must be indistinguishable from passing nothing.
static func _explicit_default_cfg() -> Dictionary:
	return {
		"collapse_health": Service.COLLAPSE_HEALTH,
		"fallback_radius": Service.FALLBACK_RADIUS,
		"intercept_lane_inner_band": Service.INTERCEPT_LANE_INNER_BAND,
		"intercept_lane_radius": Service.INTERCEPT_LANE_RADIUS,
		"objective_engage_radius": Service.OBJECTIVE_ENGAGE_RADIUS,
	}


## Property 1 — an absent block is exactly today's behaviour, across every mode
## and alignment, and matches the block stated explicitly at the constants.
static func _t_config_defaults_match_constants() -> Dictionary:
	var explicit: Dictionary = _explicit_default_cfg()
	for mode_value: Variant in PressureContract.MODES:
		var mode: String = str(mode_value)
		for alignment: String in ["party", "hostile"]:
			var absent: Dictionary = Service.build_goals(_context(mode, alignment))
			var empty_block: Dictionary = Service.build_goals(_context(mode, alignment), {})
			var stated: Dictionary = Service.build_goals(_context(mode, alignment), explicit)
			if absent != empty_block:
				return _fail("%s/%s: empty config block diverged from omitted argument" % [mode, alignment])
			if absent != stated:
				return _fail("%s/%s: explicit constants diverged from defaults" % [mode, alignment])
	# Same claim on the collapse path, which the healthy fixture above never reaches.
	var collapsing: Dictionary = _collapsing_context(Service.COLLAPSE_HEALTH)
	if Service.build_goals(collapsing) != Service.build_goals(_collapsing_context(Service.COLLAPSE_HEALTH), explicit):
		return _fail("collapse path: explicit constants diverged from defaults")
	return _pass()


## Property 2a — `collapse_health` gates the board fall-back and is read from config.
## A mover at 0.6 health is ABOVE the frozen 0.5 band, so it must not fall back by
## default, and must fall back once config raises the band past it.
static func _t_config_collapse_health_seam() -> Dictionary:
	if not _goal(Service.build_goals(_collapsing_context(0.6)), "withdraw").is_empty():
		return _fail("0.6 health fell back under the default 0.5 collapse band")
	var raised: Dictionary = Service.build_goals(_collapsing_context(0.6), {"collapse_health": 0.75})
	if _goal(raised, "withdraw").is_empty():
		return _fail("config collapse_health 0.75 was not read: no withdraw at 0.6 health")
	# ...and lowering it below a collapsing mover suppresses the fall-back.
	var lowered: Dictionary = Service.build_goals(_collapsing_context(0.4), {"collapse_health": 0.25})
	if not _goal(lowered, "withdraw").is_empty():
		return _fail("config collapse_health 0.25 was not read: withdraw at 0.4 health")
	# A collapsing mover DOES fall back by default — otherwise the two checks
	# above would pass vacuously on a fixture that can never produce a withdraw.
	if _goal(Service.build_goals(_collapsing_context(0.4)), "withdraw").is_empty():
		return _fail("fixture cannot produce a withdraw at all; seam checks are vacuous")
	var endure_default: Dictionary = Service.build_goals(_collapsing_context(0.4, "endure"))
	if _goal(endure_default, "withdraw").is_empty():
		return _fail("ENDURE did not keep the generic board fallback under collapse health")
	# The ordinary combat approach path is `engage` (it plans melee_attack, so a mover
	# that closes to range attacks). It replaced a purpose-`advance` duplicate that could
	# only plan actor.move. The invariant under test is unchanged: adding the board
	# fallback must NOT cost a collapsing mover its combat path. `engage` now sits in
	# TACTICAL precisely so the SAFETY withdraw cannot evict it.
	if _goal(endure_default, "engage").is_empty():
		return _fail("ENDURE lost the ordinary combat approach path while adding board fallback")
	return _pass()


## Property 2b — `fallback_radius` bounds the search for safer ground. A tighter
## radius must yield a strictly smaller, non-empty region that is a subset of the
## default one.
static func _t_config_fallback_radius_seam() -> Dictionary:
	var default_region: Array = _withdraw_region(Service.build_goals(_collapsing_context(0.4)))
	if default_region.is_empty():
		return _fail("default fallback region empty; seam check would be vacuous")
	var tight_region: Array = _withdraw_region(
		Service.build_goals(_collapsing_context(0.4), {"fallback_radius": 1})
	)
	if tight_region.is_empty():
		return _fail("fallback_radius 1 silently emptied the region")
	if tight_region.size() >= default_region.size():
		return _fail("fallback_radius 1 did not narrow the region: %s" % str(tight_region))
	for cell_value: Variant in tight_region:
		if not default_region.has(cell_value):
			return _fail("tight region left the default region: %s" % str(cell_value))
	return _pass()


## Property 2c — the interception-lane band. BOTH ends are seamed: the outer
## radius (already named) and the inner band (previously an unnamed literal 2 at
## the `_lane_or_authored` call site).
static func _t_config_intercept_lane_seam() -> Dictionary:
	var default_lane: Array = _lane_region(_lane_context())
	if default_lane.is_empty():
		return _fail("default derived lane empty; seam check would be vacuous")
	# Inner band 1 turns the lane into a close screen — a different band, so a
	# different region. This is the literal the carry-forward list missed.
	var inner_lane: Array = _lane_region(_lane_context(), {"intercept_lane_inner_band": 1})
	if inner_lane.is_empty():
		return _fail("intercept_lane_inner_band 1 silently emptied the lane")
	if inner_lane == default_lane:
		return _fail("intercept_lane_inner_band was not read: lane unchanged")
	# Widening the outer radius can only add cells, never remove them.
	var wide_lane: Array = _lane_region(_lane_context(), {"intercept_lane_radius": 5})
	if wide_lane.size() < default_lane.size():
		return _fail("intercept_lane_radius 5 narrowed the lane")
	for cell_value: Variant in default_lane:
		if not wide_lane.has(cell_value):
			return _fail("widened lane lost a default cell: %s" % str(cell_value))
	return _pass()


## Property 3 — a degenerate block must degrade to a safe value, never crash and
## never silently produce an empty region. Zero and negative radii are the real
## hazard: they would make every derived region vanish while every call still
## reported `valid`.
static func _t_config_degenerate_values_safe() -> Dictionary:
	var degenerate: Array = [
		{},
		{"fallback_radius": 0},
		{"fallback_radius": -4},
		{"intercept_lane_radius": 0},
		{"intercept_lane_radius": -1},
		{"intercept_lane_inner_band": 0},
		{"intercept_lane_inner_band": -3},
		# Inner band above the outer band would make every membership test fail.
		{"intercept_lane_inner_band": 9, "intercept_lane_radius": 2},
		# Wrong-typed values are config typos, not tuning.
		{"fallback_radius": "3", "collapse_health": "0.5"},
		{"fallback_radius": null, "intercept_lane_radius": null},
		{"collapse_health": 2.5},
		{"collapse_health": -1.0},
		# Unknown keys must be ignored rather than disturbing anything.
		{"not_a_real_key": 99},
	]
	for cfg_value: Variant in degenerate:
		var cfg: Dictionary = cfg_value as Dictionary
		var fallback_result: Dictionary = Service.build_goals(_collapsing_context(0.4), cfg)
		if not bool(fallback_result["valid"]):
			return _fail("degenerate cfg %s rejected a valid context" % str(cfg))
		# `collapse_health` 0 legitimately disables the fall-back; every OTHER
		# degenerate value must still produce a region.
		if float(cfg.get("collapse_health", 1.0)) > 0.0:
			if _withdraw_region(fallback_result).is_empty():
				return _fail("degenerate cfg %s silently emptied the fallback region" % str(cfg))
		var lane: Array = _lane_region(_lane_context(), cfg)
		if lane.is_empty():
			return _fail("degenerate cfg %s silently emptied the lane region" % str(cfg))
	return _pass()


## The block must exist in the live balance.json at the documented values —
## otherwise the seam is real but unreachable. House `_t_balance_config_wired`
## idiom, matching MovementProfileTests / MovementHazardTests.
static func _t_config_balance_wired() -> Dictionary:
	var config := ConfigService.new()
	config.load_balance()
	var movement_cfg: Dictionary = config.get_balance() \
		.get("data", {}) \
		.get("combat", {}) \
		.get("movement", {})
	var pressure_cfg: Dictionary = movement_cfg.get("pressure", {})
	if pressure_cfg.is_empty():
		return _fail("data.combat.movement.pressure missing from balance.json")
	var expected: Dictionary = _explicit_default_cfg()
	for key: String in expected:
		if not pressure_cfg.has(key):
			return _fail("pressure config missing key '%s'" % key)
		if not is_equal_approx(float(pressure_cfg[key]), float(expected[key])):
			return _fail("pressure config '%s' differs from the frozen constant" % key)
	# The authored block must be behaviourally identical to the defaults it seams.
	if Service.build_goals(_collapsing_context(0.4), pressure_cfg) != Service.build_goals(_collapsing_context(0.4)):
		return _fail("balance.json pressure block is not behaviourally identical to defaults")
	# Slack seam (decision 5): the keys must exist for the adapter to read in a
	# later unit, and must not WIDEN the MovementOption contract floor of 2 / 0.25.
	var slack_cfg: Dictionary = movement_cfg.get("slack", {})
	if slack_cfg.is_empty():
		return _fail("data.combat.movement.slack missing from balance.json")
	for key: String in ["floor", "fraction"]:
		if not slack_cfg.has(key):
			return _fail("slack config missing key '%s'" % key)
	if int(slack_cfg["floor"]) > 2 or float(slack_cfg["fraction"]) > 0.25:
		return _fail("slack config widens past the MovementOption contract floor (2 / 0.25)")
	return _pass()


# ---------------------------------------------------------------------------
# V2-COMBAT-002 Slice 6 Phase 6E — cross-bucket goal-id collision.
#
# `goal_id` is "goal.<mode>.<purpose>.<role>.c<col>r<row>". It names the mode,
# purpose, role and REGION ANCHOR, but nothing about WHICH hostile the goal
# concerns, and `_add_ordinary_combat` gives every hostile the role `baseline`.
# Two hostiles whose adjacency regions share a first cell therefore produce two
# `engage` goals with byte-identical ids but different targets, regions and plans.
#
# Those two goals landed in DIFFERENT buckets (an ADJACENT hostile engages from
# `direct`, a distant one from `tactical`), and the shortlist used to take each
# bucket's best with no cross-bucket uniqueness check — so both were published.
# Now a mover that can attack a hostile gets no goal toward a distant one
# (`_can_strike_now`), so this pair does not occur. The id check stays as a net.
# BehaviorArbiter rejects the WHOLE board on `duplicate_goal_id`, which cost the
# mover all three goals over one collision. This pins the producer-side fix.
# ---------------------------------------------------------------------------


## Mover at (1,2) with three hostiles:
##   enemy.1 @ (2,2) — ADJACENT, so it engages from the `direct` bucket. Its
##                     adjacency region anchors at (1,1).
##   enemy.2 @ (0,0) — distant. (0,1) and (1,0) are unperceived, so its adjacency
##                     region is exactly [(1,1)] — the SAME anchor as enemy.1.
##   enemy.3 @ (4,4) — distant, anchoring at (3,4). This is the next-best `safety`
##                     candidate the shortlist must fall through to.
static func _shared_anchor_context() -> Dictionary:
	var context: Dictionary = _context("endure", "party")
	var occupancy: Dictionary = context["occupancy"] as Dictionary
	var near: Dictionary = _actor_ref(context, "enemy.1")
	near["position"] = {"col": 2, "row": 2}
	occupancy.erase("4,2")
	occupancy["2,2"] = "enemy.1"
	for spec: Array in [["enemy.2", 0, 0], ["enemy.3", 4, 4]]:
		var position := {"col": int(spec[1]), "row": int(spec[2])}
		(context["perceived_actors"] as Array).append(_actor(str(spec[0]), position, "enemy"))
		(context["relationships"] as Dictionary)[str(spec[0])] = "hostile"
		occupancy["%d,%d" % [int(spec[1]), int(spec[2])]] = str(spec[0])
	for key: String in ["0,1", "1,0"]:
		(context["perceived_planning_cells"] as Dictionary)[key] = false
	return context


## The goal whose plan targets `target_id`, or {} — goals are keyed by purpose
## elsewhere in this file, but a collision is precisely two goals sharing a
## purpose, so this test must address them by target.
static func _goal_for_target(result: Dictionary, purpose: String, target_id: String) -> Dictionary:
	for goal_value: Variant in result["goals"] as Array:
		var goal: Dictionary = goal_value as Dictionary
		if str(goal["purpose"]) != purpose:
			continue
		if str((goal["planned_primary"] as Dictionary)["target_id"]) == target_id:
			return goal
	return {}


static func _t_shared_anchor_goal_ids_unique() -> Dictionary:
	var context: Dictionary = _shared_anchor_context()
	var result: Dictionary = Service.build_goals(context)
	if not bool(result["valid"]):
		return _fail("shared-anchor fixture rejected: %s" % str(result))
	var goals: Array = result["goals"] as Array

	# 1. The published board must satisfy the arbiter's `duplicate_goal_id` guard.
	var seen: Dictionary = {}
	for goal_value: Variant in goals:
		var goal_id: String = str((goal_value as Dictionary)["goal_id"])
		if seen.has(goal_id):
			return _fail("duplicate goal_id published: %s in %s" % [goal_id, str(goals)])
		seen[goal_id] = true

	# 2. The fixture must really collide, or 1 passes vacuously: the regions of the adjacent enemy.1 and of
	#    the distant enemy.2 have the same first cell, c1r1.
	var near_engage: Dictionary = _goal_for_target(result, "engage", "enemy.1")
	if near_engage.is_empty():
		return _fail("shared-anchor fixture lost its adjacent engage: %s" % str(goals))
	if not str(near_engage["goal_id"]).ends_with(".c1r1"):
		return _fail("adjacent engage did not anchor at c1r1: %s" % str(near_engage["goal_id"]))
	var far_first: Dictionary = Service._adjacent_region(context, {"col": 0, "row": 0}, true)[0] as Dictionary
	if far_first != {"col": 1, "row": 1}:
		return _fail("the region of enemy.2 does not start at c1r1: %s" % str(far_first))

	# 3. The mover can attack enemy.1 now, so no goal leads to a distant hostile and no id can collide.
	#    When it can attack nobody, the best distant hostile takes the one TACTICAL place.
	if goals.size() != 1:
		return _fail("a mover that can attack now has a goal toward a distant hostile: %s" % str(goals))
	var apart: Dictionary = context.duplicate(true)
	_actor_ref(apart, "enemy.1")["position"] = {"col": 4, "row": 2}
	(apart["occupancy"] as Dictionary).erase("2,2")
	(apart["occupancy"] as Dictionary)["4,2"] = "enemy.1"
	var far_goals: Array = Service.build_goals(apart)["goals"] as Array
	if far_goals.size() != 1 or str((far_goals[0] as Dictionary)["purpose"]) != "engage":
		return _fail("a mover that can attack nobody needs one engage goal: %s" % str(far_goals))

	# 4. The skip must be order-stable — the shortlist is deterministic input to a
	#    deterministic sim, so reversed fact order must not change what is dropped.
	var reversed: Dictionary = context.duplicate(true)
	(reversed["perceived_actors"] as Array).reverse()
	reversed["relationships"] = _reverse_dictionary(context["relationships"] as Dictionary)
	reversed["occupancy"] = _reverse_dictionary(context["occupancy"] as Dictionary)
	if Service.build_goals(reversed) != result:
		return _fail("reversed fact order changed the deduplicated shortlist")
	return _pass()


## A `combat`/`party` context whose mover carries the given health ratio, so the
## board fall-back path is reachable. Everything else matches `_context`.
static func _collapsing_context(health_ratio: float, mode: String = "combat") -> Dictionary:
	var context: Dictionary = _context(mode, "party")
	var mover: Dictionary = _actor_ref(context, "echo.mover")
	mover["health_ratio"] = health_ratio
	return context


## A `protect`/`party` context with the authored approach region REMOVED, which is
## the only condition under which `_lane_or_authored` derives a lane at all. The
## hostile is moved far enough from the protected actor that the default inner
## band of 2 still has a geodesic to stand on.
static func _lane_context() -> Dictionary:
	var context: Dictionary = _context("protect", "party")
	(context["objective_pressure"] as Dictionary)["approach_region"] = []
	var hostile: Dictionary = _actor_ref(context, "enemy.1")
	hostile["position"] = {"col": 0, "row": 0}
	var occupancy: Dictionary = context["occupancy"] as Dictionary
	occupancy.erase("4,2")
	occupancy["0,0"] = "enemy.1"
	return context


## The derived interception lane published for the given context/config, or [] if
## no intercept goal survived.
static func _lane_region(context: Dictionary, pressure_cfg: Dictionary = {}) -> Array:
	var intercept: Dictionary = _goal(Service.build_goals(context, pressure_cfg), "intercept")
	return [] if intercept.is_empty() else intercept["destination_region"] as Array


static func _withdraw_region(result: Dictionary) -> Array:
	var withdraw: Dictionary = _goal(result, "withdraw")
	return [] if withdraw.is_empty() else withdraw["destination_region"] as Array


static func _context(mode: String, alignment: String, role: String = "baseline") -> Dictionary:
	var mover_id: String = "echo.mover" if alignment == "party" else ("enemy.mover" if alignment == "hostile" else "objective.mover")
	var hostile_id: String = "enemy.1" if alignment == "party" else "echo.1"
	var mover_kind: String = "echo" if alignment == "party" else ("enemy" if alignment == "hostile" else "objective")
	var mover := _actor(mover_id, {"col": 1, "row": 2}, mover_kind)
	var enemy_kind: String = "enemy" if alignment == "party" else "echo"
	var enemy := _actor(hostile_id, {"col": 4, "row": 2}, enemy_kind)
	var objective_kind: String = "structure"
	var objective := _actor("objective.relic", {"col": 3, "row": 3}, objective_kind, true)
	var spirit := _actor("guide.spirit", {"col": 3, "row": 4}, "spirit")
	spirit["is_spirit"] = true
	if role == "quarry":
		mover["is_quarry"] = true
	if role == "spirit":
		mover["is_spirit"] = true
	if mode == "pursue" and role != "quarry":
		enemy["is_quarry"] = true
	var cells: Dictionary = {}
	for col: int in range(6):
		for row: int in range(6):
			cells["%d,%d" % [col, row]] = true
	var pressure: Dictionary = _pressure(mode, alignment, role, mover_id, hostile_id)
	var relationships := {
		mover_id: "friendly",
		hostile_id: "hostile",
		"objective.relic": "hostile" if alignment == "hostile" else "neutral",
	}
	var occupancy := {"1,2": mover_id, "4,2": hostile_id, "3,3": "objective.relic"}
	var actors: Array = [mover, enemy, objective]
	if mode == "guide_spirit":
		relationships["guide.spirit"] = "hostile" if alignment == "hostile" else "friendly"
		occupancy["3,4"] = "guide.spirit"
		actors.append(spirit)
	return ContextContract.build(
		mover_id, "activation.1", {"col": 1, "row": 2}, {"w": 6, "h": 6},
		cells, cells, occupancy, actors, relationships, {}, [], pressure, []
	)


static func _pressure(
	mode: String, alignment: String, role: String, mover_id: String, hostile_id: String
) -> Dictionary:
	var guide_mode: String = "escort" if mode == "guide_spirit" else ""
	var ids := {"purifier": "", "holder": "", "carrier": "", "quarry": "", "spirit": ""}
	if role != "baseline":
		ids[role] = mover_id
	if mode == "pursue" and role != "quarry":
		ids["quarry"] = hostile_id
	if mode == "guide_spirit" and role != "spirit":
		ids["spirit"] = "guide.spirit"
	if mode == "recover" and alignment == "hostile":
		ids["holder"] = hostile_id
	return PressureContract.build(
		mode, guide_mode, alignment, role, true, "objective.relic", {"col": 3, "row": 3},
		[{"col": 2, "row": 3}, {"col": 3, "row": 2}, {"col": 4, "row": 3}],
		[{"col": 2, "row": 2}, {"col": 3, "row": 1}],
		[{"col": 0, "row": 2}],
		[], str(ids["purifier"]), str(ids["holder"]), str(ids["carrier"]),
		str(ids["quarry"]), str(ids["spirit"]), 0.4, 1, 4, false, false, false, []
	)


static func _actor(id: String, position: Dictionary, kind: String, structure: bool = false) -> Dictionary:
	return {
		"id": id, "position": position, "kind": kind,
		"is_dead": false, "is_ko": false, "is_structure": structure,
		"is_spirit": false, "is_quarry": false, "controlling_state": false,
		"health_ratio": 1.0,
	}


static func _goal(result: Dictionary, purpose: String) -> Dictionary:
	for goal_value: Variant in result["goals"] as Array:
		var goal: Dictionary = goal_value as Dictionary
		if str(goal["purpose"]) == purpose:
			return goal
	return {}


static func _has_goal(result: Dictionary, purpose: String, role: String) -> bool:
	if not bool(result.get("valid", false)):
		return false
	for goal_value: Variant in result["goals"] as Array:
		var goal: Dictionary = goal_value as Dictionary
		if str(goal["purpose"]) == purpose and str(goal["goal_id"]).contains(".%s." % role):
			return true
	return false


static func _reverse_dictionary(value: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	var keys: Array = value.keys()
	keys.reverse()
	for key_value: Variant in keys:
		result[key_value] = value[key_value]
	return result


static func _rebuild_pressure(value: Dictionary, destination_region: Array) -> Dictionary:
	return PressureContract.build(
		str(value["mode"]), str(value["guide_mode"]), str(value["mover_alignment"]),
		str(value["factual_role"]), bool(value["objective_known"]), str(value["objective_id"]),
		value["objective_position"] as Dictionary, destination_region,
		value["approach_region"] as Array, value["fallback_region"] as Array,
		value["search_region"] as Array, str(value["purifier_id"]), str(value["holder_id"]),
		str(value["carrier_id"]), str(value["quarry_id"]), str(value["spirit_id"]),
		float(value["objective_health_ratio"]), int(value["progress_current"]),
		int(value["progress_required"]), bool(value["escort_started"]),
		bool(value["spirit_joins_battle"]), bool(value["totem_stolen"]),
		value["pressure_sources"] as Array
	)


static func _assert_exact_goal(
	context: Dictionary, goal: Dictionary, expected_region: Array, expected_relevant_actors: Array
) -> Dictionary:
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	var parts: PackedStringArray = str(goal["goal_id"]).split(".")
	if parts.size() != 5:
		return _fail("goal ID segment count invalid: %s" % str(goal["goal_id"]))
	if goal["destination_region"] != expected_region:
		return _fail("goal destination region mismatch: %s" % str(goal))
	if goal["relevant_actors"] != expected_relevant_actors:
		return _fail("goal relevant actors mismatch: %s" % str(goal))
	var anchor: Dictionary = expected_region[0] as Dictionary
	var expected_id := "goal.%s.%s.%s.c%dr%d" % [
		str(pressure["mode"]), str(goal["purpose"]), str(parts[3]),
		int(anchor["col"]), int(anchor["row"]),
	]
	if str(goal["goal_id"]) != expected_id:
		return _fail("goal anchor ID mismatch: %s != %s" % [str(goal["goal_id"]), expected_id])
	var plan: Dictionary = goal["planned_primary"] as Dictionary
	var target_id: String = str(plan["target_id"])
	var expected_type: String = ""
	match str(goal["purpose"]):
		"advance", "reposition", "regroup", "withdraw": expected_type = "actor.move"
		"engage", "pursue": expected_type = "melee_attack"
		"intercept", "hold", "cut_off": expected_type = "actor.guard"
		"protect":
			var target: Dictionary = _actor_ref(context, str(expected_relevant_actors[0])) if not expected_relevant_actors.is_empty() else {}
			expected_type = "actor.guard" if target.is_empty() or bool(target.get("is_structure", false)) else "protect_ally"
		"read": expected_type = "actor.idle"
		"escort": expected_type = "protect_ally"
	if str(plan["type"]) != expected_type or not (plan["payload"] as Dictionary).is_empty():
		return _fail("goal exact primary plan mismatch: %s" % str(goal))
	if expected_type in ["actor.guard", "actor.idle"] and not target_id.is_empty():
		return _fail("targetless plan carried target ID")
	var fallback: Dictionary = goal["declared_fallback"] as Dictionary
	var expected_fallback: Dictionary = {} if expected_type == "actor.idle" else {"type": "actor.idle", "target_id": "", "payload": {}}
	if fallback != expected_fallback:
		return _fail("goal exact fallback mismatch: %s" % str(goal))
	var expected_sources: Array = (pressure["pressure_sources"] as Array).duplicate()
	expected_sources.append("mode.%s" % str(pressure["mode"]))
	expected_sources.append("role.%s" % str(parts[3]))
	for actor_id: Variant in expected_relevant_actors:
		expected_sources.append("actor.%s" % str(actor_id))
	if _expected_objective_source(pressure, str(parts[3]), expected_relevant_actors, str(goal["purpose"])):
		expected_sources.append("objective.%s" % str(pressure["objective_id"]))
	if not bool(pressure["objective_known"]):
		expected_sources.append("state.objective_unknown")
	elif float(pressure["objective_health_ratio"]) >= 0.0 and float(pressure["objective_health_ratio"]) < 0.5:
		expected_sources.append("state.objective_low")
	if bool(pressure["totem_stolen"]):
		expected_sources.append("state.totem_stolen")
	if bool(pressure["escort_started"]):
		expected_sources.append("state.escort_started")
	if str(pressure["mode"]) == "guide_spirit":
		expected_sources.append("state.spirit_joined" if bool(pressure["spirit_joins_battle"]) else "state.spirit_nonjoining")
	if goal["pressure_sources"] != V.canonical_string_array(expected_sources):
		return _fail("goal exact sources mismatch: %s" % str(goal))
	return _pass()


static func _add_second_hostile(context: Dictionary) -> void:
	var actor: Dictionary = _actor("enemy.2", {"col": 5, "row": 4}, "enemy")
	(context["perceived_actors"] as Array).append(actor)
	(context["relationships"] as Dictionary)["enemy.2"] = "hostile"
	(context["occupancy"] as Dictionary)["5,4"] = "enemy.2"


static func _expected_objective_source(pressure: Dictionary, role: String,
		relevant: Array, purpose: String) -> bool:
	var objective_id: String = str(pressure["objective_id"])
	if objective_id.is_empty():
		return false
	if relevant.has(objective_id):
		return true
	if role in ["purifier", "protector", "holder", "runner", "breaker", "custody_threat", "spirit"]:
		return true
	var mode: String = str(pressure["mode"])
	if purpose in ["protect", "escort"] and mode in ["purify_shrine", "recover", "protect", "guide_spirit"]:
		return true
	if purpose in ["advance", "hold", "intercept"] and role in ["blocker", "screener"]:
		return mode in ["purify_shrine", "recover", "protect"]
	return false


static func _actor_ref(context: Dictionary, actor_id: String) -> Dictionary:
	for actor_value: Variant in context["perceived_actors"] as Array:
		var actor: Dictionary = actor_value as Dictionary
		if str(actor["id"]) == actor_id:
			return actor
	return {}


static func _transform_context(context: Dictionary, transform_name: String) -> Dictionary:
	var transformed: Dictionary = context.duplicate(true)
	var original_bounds: Dictionary = context["bounds"] as Dictionary
	var transformed_bounds: Dictionary = original_bounds.duplicate(true)
	if transform_name == "transpose":
		transformed_bounds = {"w": int(original_bounds["h"]), "h": int(original_bounds["w"])}
	transformed["bounds"] = transformed_bounds
	transformed["origin"] = _transform_position(context["origin"] as Dictionary, transform_name, original_bounds)
	for actor_value: Variant in transformed["perceived_actors"] as Array:
		var actor: Dictionary = actor_value as Dictionary
		actor["position"] = _transform_position(actor["position"] as Dictionary, transform_name, original_bounds)
	var occupancy: Dictionary = {}
	for actor_value: Variant in transformed["perceived_actors"] as Array:
		var actor: Dictionary = actor_value as Dictionary
		occupancy[V.canonical_cell_key(actor["position"] as Dictionary)] = str(actor["id"])
	transformed["occupancy"] = occupancy
	for field: String in ["authoritative_walkable", "perceived_planning_cells", "terrain_costs"]:
		var transformed_map: Dictionary = {}
		for key_value: Variant in (context[field] as Dictionary).keys():
			var position: Dictionary = V.parse_canonical_cell_key(str(key_value))
			var transformed_position: Dictionary = _transform_position(position, transform_name, original_bounds)
			transformed_map[V.canonical_cell_key(transformed_position)] = (context[field] as Dictionary)[key_value]
		transformed[field] = transformed_map
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	var objective_position: Dictionary = {}
	if bool(pressure["objective_known"]):
		objective_position = _transform_position(pressure["objective_position"] as Dictionary, transform_name, original_bounds)
	transformed["objective_pressure"] = PressureContract.build(
		str(pressure["mode"]), str(pressure["guide_mode"]), str(pressure["mover_alignment"]),
		str(pressure["factual_role"]), bool(pressure["objective_known"]), str(pressure["objective_id"]),
		objective_position, _transform_region(pressure["destination_region"] as Array, transform_name, original_bounds),
		_transform_region(pressure["approach_region"] as Array, transform_name, original_bounds),
		_transform_region(pressure["fallback_region"] as Array, transform_name, original_bounds),
		_transform_region(pressure["search_region"] as Array, transform_name, original_bounds),
		str(pressure["purifier_id"]), str(pressure["holder_id"]), str(pressure["carrier_id"]),
		str(pressure["quarry_id"]), str(pressure["spirit_id"]), float(pressure["objective_health_ratio"]),
		int(pressure["progress_current"]), int(pressure["progress_required"]), bool(pressure["escort_started"]),
		bool(pressure["spirit_joins_battle"]), bool(pressure["totem_stolen"]), pressure["pressure_sources"] as Array
	)
	return transformed


static func _transform_position(position: Dictionary, transform_name: String, bounds: Dictionary) -> Dictionary:
	match transform_name:
		"horizontal": return {"col": int(bounds["w"]) - 1 - int(position["col"]), "row": int(position["row"])}
		"vertical": return {"col": int(position["col"]), "row": int(bounds["h"]) - 1 - int(position["row"])}
		"transpose": return {"col": int(position["row"]), "row": int(position["col"])}
	return position.duplicate(true)


static func _transform_region(region: Array, transform_name: String, bounds: Dictionary) -> Array:
	var result: Array = []
	for position_value: Variant in region:
		result.append(_transform_position(position_value as Dictionary, transform_name, bounds))
	return V.canonical_position_array(result)


static func _assert_covariant(
	original_result: Dictionary, transformed_result: Dictionary, transform_name: String
) -> Dictionary:
	var original_goals: Array = original_result["goals"] as Array
	var transformed_goals: Array = transformed_result["goals"] as Array
	if original_goals.size() != transformed_goals.size():
		return _fail("%s transform changed goal count" % transform_name)
	var bounds := {"w": 6, "h": 6}
	for original_value: Variant in original_goals:
		var original: Dictionary = original_value as Dictionary
		var original_parts: PackedStringArray = str(original["goal_id"]).split(".")
		var match_goal: Dictionary = {}
		for transformed_value: Variant in transformed_goals:
			var candidate: Dictionary = transformed_value as Dictionary
			var candidate_parts: PackedStringArray = str(candidate["goal_id"]).split(".")
			if str(candidate["purpose"]) == str(original["purpose"]) and str(candidate_parts[3]) == str(original_parts[3]) and candidate["planned_primary"] == original["planned_primary"]:
				match_goal = candidate
				break
		if match_goal.is_empty():
			return _fail("%s transform lost semantic goal %s" % [transform_name, str(original["goal_id"])])
		var expected_region: Array = _transform_region(original["destination_region"] as Array, transform_name, bounds)
		if match_goal["destination_region"] != expected_region:
			return _fail("%s region was not covariant" % transform_name)
		var expected_anchor: Dictionary = expected_region[0] as Dictionary
		var expected_id := "goal.%s.%s.%s.c%dr%d" % [
			str(original_parts[1]), str(original["purpose"]), str(original_parts[3]),
			int(expected_anchor["col"]), int(expected_anchor["row"]),
		]
		if str(match_goal["goal_id"]) != expected_id:
			return _fail("%s anchor ID was not covariant" % transform_name)
		var original_noncoordinate: Dictionary = original.duplicate(true)
		var transformed_noncoordinate: Dictionary = match_goal.duplicate(true)
		for field: String in ["goal_id", "destination_region"]:
			original_noncoordinate.erase(field)
			transformed_noncoordinate.erase(field)
		if original_noncoordinate != transformed_noncoordinate:
			return _fail("%s changed noncoordinate goal facts" % transform_name)
	return _pass()


static func _pass() -> Dictionary:
	return {"ok": true}


static func _fail(message: String) -> Dictionary:
	return {"ok": false, "error": message}
