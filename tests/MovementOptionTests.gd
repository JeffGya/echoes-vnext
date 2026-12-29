class_name MovementOptionTests
extends RefCounted

const PathService = preload("res://core/movement/MovementPathService.gd")
const OptionService = preload("res://core/movement/MovementOptionService.gd")
const ActionPlan = preload("res://core/movement/contracts/MovementActionPlan.gd")
const ActorFact = preload("res://core/movement/contracts/MovementPerceivedActorFact.gd")
const HazardFact = preload("res://core/movement/contracts/MovementKnownHazardFact.gd")
const MovementGoal = preload("res://core/movement/contracts/MovementGoal.gd")
const MovementProfile = preload("res://core/movement/contracts/MovementProfile.gd")
const LiveMovement = preload("res://core/movement/LiveMovementContextService.gd")


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("movement_option/edge_costs_all_public_apis", Callable(MovementOptionTests, "_t_edge_costs_all_public_apis"))
	runner.register_test("movement_option/edge_cost_direction_and_order", Callable(MovementOptionTests, "_t_edge_cost_direction_and_order"))
	runner.register_test("movement_option/edge_cost_invalid_envelopes", Callable(MovementOptionTests, "_t_edge_cost_invalid_envelopes"))
	runner.register_test("movement_option/primary_control_metrics", Callable(MovementOptionTests, "_t_primary_control_metrics"))
	runner.register_test("movement_option/safe_strictly_improves", Callable(MovementOptionTests, "_t_safe_strictly_improves"))
	runner.register_test("movement_option/cohesive_strictly_improves", Callable(MovementOptionTests, "_t_cohesive_strictly_improves"))
	runner.register_test("movement_option/conservative_prefix", Callable(MovementOptionTests, "_t_conservative_prefix"))
	runner.register_test("movement_option/purpose_primary_styles", Callable(MovementOptionTests, "_t_purpose_primary_styles"))
	runner.register_test("movement_option/truthful_hold", Callable(MovementOptionTests, "_t_truthful_hold"))
	runner.register_test("movement_option/truncated_attack_keeps_primary", Callable(MovementOptionTests, "_t_truncated_attack_keeps_primary"))
	runner.register_test("movement_option/hold_in_place_no_endpoints", Callable(MovementOptionTests, "_t_hold_in_place_no_endpoints"))
	runner.register_test("movement_option/perceived_intersection_and_occupancy", Callable(MovementOptionTests, "_t_perceived_intersection_and_occupancy"))
	runner.register_test("movement_option/reversed_inputs_stable", Callable(MovementOptionTests, "_t_reversed_inputs_stable"))
	runner.register_test("movement_option/mirrored_metrics_covary", Callable(MovementOptionTests, "_t_mirrored_metrics_covary"))
	runner.register_test("movement_option/invalid_inputs_before_generation", Callable(MovementOptionTests, "_t_invalid_inputs_before_generation"))
	runner.register_test("movement_option/withdraw_uses_retreating_style", Callable(MovementOptionTests, "_t_withdraw_uses_retreating_style"))
	runner.register_test("movement_option/lateral_flanks_around_threat", Callable(MovementOptionTests, "_t_lateral_flanks_around_threat"))
	runner.register_test("movement_option/lateral_distance_one_falls_back_to_baseline", Callable(MovementOptionTests, "_t_lateral_distance_one_falls_back_to_baseline"))
	runner.register_test("movement_option/forceful_pays_control_cost_for_fewer_steps", Callable(MovementOptionTests, "_t_forceful_pays_control_cost_for_fewer_steps"))
	runner.register_test("movement_option/overcommitted_spends_toward_capacity", Callable(MovementOptionTests, "_t_overcommitted_spends_toward_capacity"))
	runner.register_test("movement_option/low_exposure_diverges_from_safe", Callable(MovementOptionTests, "_t_low_exposure_diverges_from_safe"))
	runner.register_test("movement_option/forceful_overcommitted_low_exposure_reachable_end_to_end", Callable(MovementOptionTests, "_t_forceful_overcommitted_low_exposure_reachable_end_to_end"))
	runner.register_test("movement_option/lateral_extra_for_non_lateral_purposes", Callable(MovementOptionTests, "_t_lateral_extra_for_non_lateral_purposes"))
	runner.register_test("movement_option/low_exposure_distinct_from_safe_without_hazards", Callable(MovementOptionTests, "_t_low_exposure_distinct_from_safe_without_hazards"))
	runner.register_test("movement_option/lateral_extra_never_renames_primary", Callable(MovementOptionTests, "_t_lateral_extra_never_renames_primary"))
	runner.register_test("movement_option/lateral_extra_never_renames_other_candidate", Callable(MovementOptionTests, "_t_lateral_extra_never_renames_other_candidate"))
	runner.register_test("movement_option/low_exposure_hazards_outrank_threat_distance", Callable(MovementOptionTests, "_t_low_exposure_hazards_outrank_threat_distance"))
	runner.register_test("movement_option/generate_options_guards_lateral_against_full_candidate_set", Callable(MovementOptionTests, "_t_generate_options_guards_lateral_against_full_candidate_set"))
	runner.register_test("movement_option/live_options_logs_unreachable_destination_region", Callable(MovementOptionTests, "_t_live_options_logs_unreachable_destination_region"))
	runner.register_test("movement_option/live_options_logs_perception_narrowing", Callable(MovementOptionTests, "_t_live_options_logs_perception_narrowing"))
	runner.register_test("movement_option/live_options_silent_when_perceived_matches_walkable", Callable(MovementOptionTests, "_t_live_options_silent_when_perceived_matches_walkable"))

	runner.register_test("movement_option/detour_round_water_starts", Callable(MovementOptionTests, "_t_detour_round_water_starts"))
	runner.register_test("movement_option/cul_de_sac_is_left", Callable(MovementOptionTests, "_t_cul_de_sac_is_left"))
	runner.register_test("movement_option/detour_walk_never_returns", Callable(MovementOptionTests, "_t_detour_walk_never_returns"))
	runner.register_test("movement_option/open_ground_unchanged", Callable(MovementOptionTests, "_t_open_ground_unchanged"))
	runner.register_test("movement_option/structure_closes_the_short_lane", Callable(MovementOptionTests, "_t_structure_closes_the_short_lane"))
	runner.register_test("movement_option/structure_seals_the_region", Callable(MovementOptionTests, "_t_structure_seals_the_region"))
	runner.register_test("movement_option/living_blocker_keeps_the_detour_option", Callable(MovementOptionTests, "_t_living_blocker_keeps_the_detour_option"))
	runner.register_test("movement_option/living_blocker_in_long_corridor", Callable(MovementOptionTests, "_t_living_blocker_in_long_corridor"))
	runner.register_test("movement_option/unreachable_region_gives_no_option", Callable(MovementOptionTests, "_t_unreachable_region_gives_no_option"))
	runner.register_test("movement_option/withdraw_round_water", Callable(MovementOptionTests, "_t_withdraw_round_water"))
	runner.register_test("movement_option/route_field_stays_private", Callable(MovementOptionTests, "_t_route_field_stays_private"))
	runner.register_test("movement_option/route_field_ignores_dictionary_order", Callable(MovementOptionTests, "_t_route_field_ignores_dictionary_order"))
	runner.register_test("movement_option/two_movers_reach_each_other", Callable(MovementOptionTests, "_t_two_movers_reach_each_other"))

static func _t_edge_costs_all_public_apis() -> Dictionary:
	var origin: Dictionary = _cell(0, 0)
	var destination: Dictionary = _cell(2, 0)
	var walkable: Dictionary = _walkable([origin, _cell(1, 0), destination])
	var edges: Dictionary = {"0,0>1,0": 2, "1,0>2,0": 1}
	var shortest: Dictionary = PathService.shortest_path(origin, destination, walkable, {}, {"w": 3, "h": 1}, edges)
	if not bool(shortest["reachable"]) or int(shortest["cost"]) != 5:
		return _fail("Directed surcharges must be included in shortest cost: %s" % str(shortest))
	var region: Dictionary = PathService.reachable_cost_region(origin, 4, walkable, {}, {"w": 3, "h": 1}, edges)
	if int((region["costs"] as Dictionary).get("1,0", -1)) != 3 or (region["costs"] as Dictionary).has("2,0"):
		return _fail("Reachable region did not use complete edge-cost model: %s" % str(region))
	var route: Dictionary = PathService.validate_route(origin, [_cell(1, 0), destination], walkable, {}, {"w": 3, "h": 1}, edges)
	if not bool(route["valid"]) or int(route["cost"]) != 5:
		return _fail("Route validation did not use complete edge-cost model: %s" % str(route))
	return _pass()


static func _t_edge_cost_direction_and_order() -> Dictionary:
	var origin: Dictionary = _cell(0, 0)
	var destination: Dictionary = _cell(1, 0)
	var walkable: Dictionary = _walkable([origin, destination])
	var forward: Dictionary = PathService.shortest_path(origin, destination, walkable, {}, {}, {"0,0>1,0": 2})
	var reverse: Dictionary = PathService.shortest_path(destination, origin, walkable, {}, {}, {"0,0>1,0": 2})
	if int(forward["cost"]) != 3 or int(reverse["cost"]) != 1:
		return _fail("Edge costs must remain directed: %s / %s" % [forward, reverse])
	var ordered_a: Dictionary = {"0,0>1,0": 2, "1,0>0,0": 4}
	var ordered_b: Dictionary = {"1,0>0,0": 4, "0,0>1,0": 2}
	if PathService.shortest_path(origin, destination, walkable, {}, {}, ordered_a) != PathService.shortest_path(origin, destination, walkable, {}, {}, ordered_b):
		return _fail("Edge-cost insertion order changed path output")
	return _pass()


static func _t_edge_cost_invalid_envelopes() -> Dictionary:
	var origin: Dictionary = _cell(0, 0)
	var destination: Dictionary = _cell(1, 0)
	var walkable: Dictionary = _walkable([origin, destination])
	var cases: Array = [
		[{"00,0>1,0": 1}, "invalid_edge_cost_key"],
		[{"0,0>1,0": 1, 7: 2}, "invalid_edge_cost_key"],
		[{"0,0>2,0": 1}, "invalid_edge_cost_edge"],
		[{"0,0>1,0": -1}, "invalid_edge_cost"],
		[{"0,0>1,0": 1.0}, "invalid_edge_cost"],
	]
	for case_value: Variant in cases:
		var case: Array = case_value as Array
		var edge_costs: Dictionary = case[0] as Dictionary
		var expected: String = str(case[1])
		var shortest: Dictionary = PathService.shortest_path(origin, destination, walkable, {}, {}, edge_costs)
		var region: Dictionary = PathService.reachable_cost_region(origin, 2, walkable, {}, {}, edge_costs)
		var route: Dictionary = PathService.validate_route(origin, [destination], walkable, {}, {}, edge_costs)
		if bool(shortest["reachable"]) or str(shortest["reason"]) != expected:
			return _fail("Shortest path accepted invalid edge map: %s" % str(shortest))
		if bool(region["reachable"]) or str(region["reason"]) != expected:
			return _fail("Reachable region accepted invalid edge map: %s" % str(region))
		if bool(route["valid"]) or str(route["reason"]) != expected:
			return _fail("Route validation accepted invalid edge map: %s" % str(route))
	var upfront: Dictionary = PathService.shortest_path({}, destination, walkable, {}, {}, {"bad": 1})
	if str(upfront["reason"]) != "invalid_edge_cost_key":
		return _fail("Whole edge map must validate before origin: %s" % str(upfront))
	return _pass()


static func _t_primary_control_metrics() -> Dictionary:
	var cells: Array = [_cell(0, 0), _cell(1, 0), _cell(2, 0), _cell(0, 1), _cell(1, 1), _cell(2, 1)]
	var active_a: Dictionary = _actor("enemy.a", _cell(0, 1), "enemy", false, false, false, false, false, true)
	var active_z: Dictionary = _actor("enemy.z", _cell(1, 1), "enemy", false, false, false, false, false, true)
	var context: Dictionary = _context(cells, [active_z, active_a], {"enemy.z": "hostile", "enemy.a": "hostile"})
	var result: Dictionary = OptionService.generate_options(context, _profile(2), _goal("advance", [_cell(1, 0)]))
	if not bool(result["valid"]):
		return _fail("Expected valid controlled route: %s" % str(result))
	var primary: Dictionary = _find_style(result["options"] as Array, "direct")
	if primary.is_empty() or int(primary["route_cost"]) != 2:
		return _fail("Overlapping controllers must charge +1 once, not per source: %s" % str(primary))
	if float(primary["exposure"]) != 1.0:
		return _fail("Expected the single traversed edge to be controlled: %s" % str(primary))
	if primary["hostile_control_sources"] != ["enemy.a", "enemy.z"]:
		return _fail("Expected every overlapping controller sorted exactly: %s" % str(primary))

	var excluded: Array = [
		_actor("enemy.dead", _cell(0, 1), "enemy", true),
		_actor("enemy.ko", _cell(0, 1), "enemy", false, true),
		_actor("enemy.structure", _cell(0, 1), "structure", false, false, true),
		_actor("enemy.passive", _cell(0, 1)),
	]
	for actor_value: Variant in excluded:
		var actor: Dictionary = actor_value as Dictionary
		var actor_id: String = str(actor["id"])
		var excluded_context: Dictionary = _context(cells, [actor], {actor_id: "hostile"})
		var excluded_result: Dictionary = OptionService.generate_options(
			excluded_context, _profile(2), _goal("advance", [_cell(1, 0)])
		)
		var excluded_primary: Dictionary = _find_style(excluded_result["options"] as Array, "direct")
		if int(excluded_primary.get("route_cost", -1)) != 1 \
			or excluded_primary.get("hostile_control_sources", [actor_id]) != []:
			return _fail("Ineligible controller projected control: %s / %s" % [actor_id, excluded_primary])
	return _pass()


static func _t_safe_strictly_improves() -> Dictionary:
	var cells: Array = []
	for col in range(4):
		for row in range(2):
			cells.append(_cell(col, row))
	var hazards: Array = [
		HazardFact.build("hazard.z", _cell(1, 0), "binding"),
		HazardFact.build("hazard.a", _cell(1, 0), "unstable"),
	]
	var context: Dictionary = _context(cells, [], {}, {}, hazards)
	var result: Dictionary = OptionService.generate_options(context, _profile(4), _goal("advance", [_cell(3, 0)]))
	var primary: Dictionary = _find_style(result["options"] as Array, "direct")
	var safe: Dictionary = _find_style(result["options"] as Array, "safe")
	if safe.is_empty():
		return _fail("Expected truthful hazard-improving safe endpoint: %s" % str(result))
	if int((safe["hazard_summary"] as Dictionary)["known_count"]) >= int((primary["hazard_summary"] as Dictionary)["known_count"]):
		return _fail("Safe option did not strictly improve hazard count")
	if (primary["hazard_summary"] as Dictionary)["known_ids"] != ["hazard.a", "hazard.z"]:
		return _fail("Known hazard IDs must be sorted and unique: %s" % str(primary["hazard_summary"]))
	var no_hazard_context: Dictionary = _context(cells)
	var no_hazard_result: Dictionary = OptionService.generate_options(
		no_hazard_context, _profile(4), _goal("advance", [_cell(3, 0)])
	)
	var no_hazard_primary: Dictionary = _find_style(no_hazard_result["options"] as Array, "direct")
	if int(primary["route_cost"]) != int(no_hazard_primary["route_cost"]):
		return _fail("Known hazards must not consume movement capacity")
	return _pass()


static func _t_cohesive_strictly_improves() -> Dictionary:
	var cells: Array = []
	for col in range(5):
		for row in range(4):
			cells.append(_cell(col, row))
	var friends: Array = [
		_actor("ally.close", _cell(3, 1)),
		_actor("ally.ko", _cell(4, 1), "echo", false, true),
		_actor("ally.far", _cell(0, 3)),
		_actor("ally.dead", _cell(4, 2), "echo", true),
		_actor("ally.structure", _cell(3, 2), "structure", false, false, true),
	]
	var relationships: Dictionary = {
		"ally.close": "friendly", "ally.ko": "friendly", "ally.far": "friendly",
		"ally.dead": "friendly", "ally.structure": "friendly",
	}
	var context: Dictionary = _context(cells, friends, relationships)
	var result: Dictionary = OptionService.generate_options(context, _profile(4), _goal("advance", [_cell(4, 0)]))
	var primary: Dictionary = _find_style(result["options"] as Array, "direct")
	var cohesive: Dictionary = _find_style(result["options"] as Array, "cohesive")
	if not is_equal_approx(float(primary["congestion"]), 0.25):
		return _fail("Congestion must use occupied neighboring cells divided by exact 8: %s" % str(primary))
	if not is_equal_approx(float(primary["cohesion"]), 2.0 / 3.0):
		return _fail("Cohesion denominator must include every living nonstructure friend, including KO: %s" % str(primary))
	if cohesive.is_empty() or float(cohesive["cohesion"]) <= float(primary["cohesion"]):
		return _fail("Cohesive option must strictly improve friend proximity: %s" % str(result))
	return _pass()


static func _t_conservative_prefix() -> Dictionary:
	var context: Dictionary = _context(_line_cells(0, 5, 0))
	context["terrain_costs"] = {"1,0": 2}
	var result: Dictionary = OptionService.generate_options(context, _profile(4), _goal("advance", [_cell(5, 0)]))
	var primary: Dictionary = _find_style(result["options"] as Array, "direct")
	var conservative: Dictionary = _find_style(result["options"] as Array, "conservative")
	if primary["path"] != [_cell(1, 0), _cell(2, 0), _cell(3, 0)] \
		or int(primary["route_cost"]) != 4 \
		or int(primary["shortest_cost"]) != 4 \
		or int(primary["slack"]) != 0:
		return _fail("Primary must use longest weighted-terrain capacity prefix with exact costs: %s" % str(primary))
	if conservative.is_empty() or int(conservative["route_cost"]) != 2:
		return _fail("Conservative must be longest primary prefix at half capacity: %s" % str(result))
	if (conservative["path"] as Array) != (primary["path"] as Array).slice(0, 1):
		return _fail("Conservative option must preserve the primary route prefix")

	var diagonal_cells: Array = []
	for col in range(5):
		for row in range(3):
			diagonal_cells.append(_cell(col, row))
	var diagonal_result: Dictionary = OptionService.generate_options(
		_context(diagonal_cells), _profile(2), _goal("advance", [_cell(4, 2)])
	)
	var diagonal_primary: Dictionary = _find_style(diagonal_result["options"] as Array, "direct")
	if diagonal_primary["destination"] != _cell(2, 1) \
		or not is_equal_approx(float(diagonal_primary["objective_progress"]), 0.5):
		return _fail("Objective progress must use minimum Chebyshev distance to region: %s" % str(diagonal_primary))
	return _pass()


static func _t_purpose_primary_styles() -> Dictionary:
	var context: Dictionary = _context(_line_cells(0, 2, 0))
	var cases: Dictionary = {
		"advance": "direct",
		"reposition": "lateral",
		"regroup": "lateral",
		"protect": "screen",
		"escort": "screen",
		"intercept": "intercept",
		"cut_off": "intercept",
	}
	var purposes: Array = cases.keys()
	purposes.sort()
	for purpose_value: Variant in purposes:
		var purpose: String = str(purpose_value)
		var result: Dictionary = OptionService.generate_options(context, _profile(2), _goal(purpose, [_cell(2, 0)]))
		if _find_style(result["options"] as Array, str(cases[purpose])).is_empty():
			return _fail("Purpose %s did not emit primary style %s: %s" % [purpose, cases[purpose], result])

	var cap_cells: Array = []
	for col in range(7):
		for row in range(4):
			cap_cells.append(_cell(col, row))
	var cap_friend: Dictionary = _actor("ally.cap", _cell(4, 3))
	var cap_hazards: Array = [HazardFact.build("hazard.cap", _cell(1, 0), "unstable")]
	var cap_context: Dictionary = _context(
		cap_cells, [cap_friend], {"ally.cap": "friendly"}, {}, cap_hazards
	)
	var cap_result: Dictionary = OptionService.generate_options(
		cap_context, _profile(6), _goal("advance", [_cell(6, 0)])
	)
	# The cap tracks STYLE_ORDER.size() (11). This board has no reachable forceful or
	# overcommitted candidate and no hostile for a lateral extra. low_exposure shares
	# safe's eligible set here but picks the furthest-progress cell, so it survives as a
	# fifth, distinct route. Global style order is still exact.
	var cap_options: Array = cap_result["options"] as Array
	if cap_options.size() != 5 \
		or _styles(cap_options) != ["direct", "safe", "cohesive", "conservative"] \
		or not str((cap_options[4] as Dictionary)["option_id"]).contains(".low_exposure.d"):
		return _fail("Option cap and global style order must be exact: %s" % str(cap_result))

	var direct: Dictionary = (cap_options[0] as Dictionary).duplicate(true)
	var same_safe: Dictionary = direct.duplicate(true)
	same_safe["option_id"] = str(same_safe["option_id"]).replace(".direct.d", ".safe.d")
	var earliest: Dictionary = OptionService._deduplicate_candidates([direct, same_safe])
	if not bool(earliest["valid"]) \
		or (earliest["options"] as Array).size() != 1 \
		or str(((earliest["options"] as Array)[0] as Dictionary)["option_id"]) != str(direct["option_id"]):
		return _fail("Duplicate mechanics must retain the earliest frozen style: %s" % str(earliest))
	var conflicting: Dictionary = same_safe.duplicate(true)
	conflicting["exposure"] = 1.0 if float(direct["exposure"]) < 1.0 else 0.0
	var conflict_result: Dictionary = OptionService._deduplicate_candidates([direct, conflicting])
	if bool(conflict_result["valid"]) \
		or str(conflict_result["reason"]) != "conflicting_duplicate_mechanics":
		return _fail("Conflicting duplicate mechanics must reject deterministically: %s" % str(conflict_result))
	return _pass()


static func _t_truthful_hold() -> Dictionary:
	var origin: Dictionary = _cell(0, 0)
	var context: Dictionary = _context([origin])
	var result: Dictionary = OptionService.generate_options(context, _profile(2), _goal("hold", [origin]))
	if not bool(result["valid"]) or (result["options"] as Array).size() != 1:
		return _fail("Truthful hold should produce one stay option: %s" % str(result))
	var option: Dictionary = (result["options"] as Array)[0] as Dictionary
	if option["path"] != [] or int(option["route_cost"]) != 0 or float(option["objective_progress"]) != 1.0:
		return _fail("Stay mechanics were not truthful: %s" % str(option))
	if not str(option["option_id"]).ends_with(".pstay"):
		return _fail("Stationary option must use pstay ID")
	return _pass()


# A far engage target whose route exceeds capacity keeps `planned_primary` VERBATIM on
# every option, in range or not.
#
# INVERTED by V2-COMBAT-003.5 Phase 3c, which made this generator the live per-turn
# producer. The recorded pre-change fact was the opposite: an option ending outside the
# goal region rewrote a range-bound primary into a bare `actor.move`. Live, that rewrite
# is destructive — `BehaviorArbiter._validate_movement_inputs` demands planned_action ==
# planned_primary and answers a mismatch by discarding the WHOLE board, and the rewrite
# also drops `target_id`, so a truncated approach stops naming who it is closing on.
# It protected nothing: `CombatActivationService` revalidates the primary at the final
# cell and takes the declared fallback when it is out of range.
static func _t_truncated_attack_keeps_primary() -> Dictionary:
	var context: Dictionary = _context(_line_cells(0, 5, 0))
	var goal: Dictionary = MovementGoal.build(
		"goal.combat.engage.hunter.c5r0",
		"engage",
		[_cell(5, 0)],
		0.5,
		0.0,
		["enemy.a"],
		["mode.combat"],
		ActionPlan.build("melee_attack", "enemy.a"),
		ActionPlan.build("actor.idle")
	)
	var result: Dictionary = OptionService.generate_options(context, _profile(2), goal)
	if not bool(result["valid"]):
		return _fail("Truncated engage generation must succeed: %s" % str(result))
	var options: Array = result["options"] as Array
	if options.is_empty():
		return _fail("Truncated engage must still emit a movement option: %s" % str(result))
	var out_of_range_seen: bool = false
	for option_value: Variant in options:
		var option: Dictionary = option_value as Dictionary
		if not (goal["destination_region"] as Array).has(option["destination"] as Dictionary):
			out_of_range_seen = true
		if (option["planned_action"] as Dictionary) != (goal["planned_primary"] as Dictionary):
			return _fail("Every endpoint must carry planned_primary verbatim: %s" % str(option))
	if not out_of_range_seen:
		return _fail("Fixture produced no out-of-range endpoint — the assertion is vacuous")
	var primary: Dictionary = _find_style(options, "direct")
	if primary.is_empty() or primary["destination"] != _cell(2, 0):
		return _fail("Primary must truncate to capacity endpoint (2,0): %s" % str(primary))
	if str((primary["planned_action"] as Dictionary)["type"]) != "melee_attack":
		return _fail("Truncated primary must keep the melee plan: %s" % str(primary))
	if str((primary["planned_action"] as Dictionary)["target_id"]) != "enemy.a":
		return _fail("Truncated primary must keep naming its target: %s" % str(primary))
	return _pass()


# A holder already on the objective must stay put even when a nearby cell would improve
# cohesion: endpoint alternatives are suppressed so it cannot walk off the objective.
static func _t_hold_in_place_no_endpoints() -> Dictionary:
	var origin: Dictionary = _cell(0, 0)
	var friend: Dictionary = _actor("ally.f", _cell(3, 0))
	var context: Dictionary = _context(_line_cells(0, 3, 0), [friend], {"ally.f": "friendly"})
	var result: Dictionary = OptionService.generate_options(context, _profile(2), _goal("hold", [origin]))
	if not bool(result["valid"]) or (result["options"] as Array).size() != 1:
		return _fail("Holder on objective must emit exactly the stay option: %s" % str(result))
	var option: Dictionary = (result["options"] as Array)[0] as Dictionary
	if option["path"] != [] or int(option["route_cost"]) != 0 or float(option["objective_progress"]) != 1.0:
		return _fail("Stay mechanics were not truthful: %s" % str(option))
	if not str(option["option_id"]).ends_with(".pstay"):
		return _fail("Stationary hold must use pstay ID")
	return _pass()


static func _t_perceived_intersection_and_occupancy() -> Dictionary:
	var cells: Array = _line_cells(0, 3, 0)
	var perceived: Dictionary = _walkable(cells)
	perceived["1,0"] = false
	var hidden_context: Dictionary = _context(cells, [], {}, perceived)
	var hidden: Dictionary = OptionService.generate_options(hidden_context, _profile(3), _goal("advance", [_cell(3, 0)]))
	if not bool(hidden["valid"]) or not (hidden["options"] as Array).is_empty():
		return _fail("Unperceived authoritative cell must not enter planning: %s" % str(hidden))

	var blocker: Dictionary = _actor("ally.blocker", _cell(1, 0))
	var occupied_context: Dictionary = _context(cells, [blocker], {"ally.blocker": "friendly"})
	var occupied: Dictionary = OptionService.generate_options(occupied_context, _profile(3), _goal("advance", [_cell(3, 0)]))
	if not bool(occupied["valid"]) or not (occupied["options"] as Array).is_empty():
		return _fail("Occupied cells must be removed from option planning: %s" % str(occupied))
	var dead_blocker: Dictionary = _actor("ally.dead_blocker", _cell(1, 0), "echo", true)
	var dead_context: Dictionary = _context(cells, [dead_blocker], {"ally.dead_blocker": "friendly"})
	var dead_occupied: Dictionary = OptionService.generate_options(
		dead_context, _profile(3), _goal("advance", [_cell(3, 0)])
	)
	if not bool(dead_occupied["valid"]) or not (dead_occupied["options"] as Array).is_empty():
		return _fail("A dead actor retained in canonical occupancy must still block traversal: %s" % str(dead_occupied))
	return _pass()


## Follow-up #8. generate_options() can legally return {valid: true, options: []} when a
## goal's whole destination region is unreachable — the same fixture as
## _t_perceived_intersection_and_occupancy's "hidden" case above. The live per-turn caller,
## LiveMovementContextService._movement_live_options(), must not let that shape pass
## through silently: it must log movement.options_rejected so a stalled Echo is
## explainable, per the docstring guarantee at LiveMovementContextService.gd:269-270.
static func _t_live_options_logs_unreachable_destination_region() -> Dictionary:
	var cells: Array = _line_cells(0, 3, 0)
	var perceived: Dictionary = _walkable(cells)
	perceived["1,0"] = false
	var context: Dictionary = _context(cells, [], {}, perceived)
	var goal: Dictionary = _goal("advance", [_cell(3, 0)])
	var logger := StructuredLogger.new()
	var service := LiveMovement.new(FlowContext.new(), logger)
	var options: Array = service._movement_live_options(context, _profile(3), [goal], 5)
	if not options.is_empty():
		return _fail("Unreachable destination region must still publish zero options: %s" % str(options))
	var found: Dictionary = {}
	for entry_value: Variant in logger.get_logs():
		var entry: Dictionary = entry_value as Dictionary
		if str(entry.get("type", "")) == "movement.options_rejected":
			found = entry
			break
	if found.is_empty():
		return _fail("No movement.options_rejected log entry — a stalled Echo would be silent")
	var data: Dictionary = found.get("data", {}) as Dictionary
	if str(data.get("reason", "")) != "no_viable_option":
		return _fail("Wrong rejection reason: %s" % str(data))
	if str(data.get("mover_id", "")) != "mover.a":
		return _fail("Wrong mover_id logged: %s" % str(data))
	if str(data.get("goal_id", "")) != str(goal.get("goal_id", "")):
		return _fail("Wrong goal_id logged: %s" % str(data))
	return _pass()


## `perceived_planning_cells` is a DORMANT contract field (LiveMovementContextService.gd:310-315):
## no live call site can currently make it differ from `authoritative_walkable`. This proves the
## defensive log fires the day it does, using a cell OFF the chosen route so the goal still
## succeeds — narrowing must be reported even when it does not block movement this turn.
static func _t_live_options_logs_perception_narrowing() -> Dictionary:
	var cells: Array = []
	for col in range(4):
		for row in range(2):
			cells.append(_cell(col, row))
	var walkable: Dictionary = _walkable(cells)
	var perceived: Dictionary = walkable.duplicate(true)
	perceived["0,1"] = false
	var context: Dictionary = _context(cells, [], {}, perceived)
	var goal: Dictionary = _goal("advance", [_cell(3, 0)])
	var logger := StructuredLogger.new()
	var service := LiveMovement.new(FlowContext.new(), logger)
	var options: Array = service._movement_live_options(context, _profile(3), [goal], 5)
	if options.is_empty():
		return _fail("Route stays reachable off the narrowed cell; options must not be empty: %s" % str(options))
	var found: Dictionary = {}
	for entry_value: Variant in logger.get_logs():
		var entry: Dictionary = entry_value as Dictionary
		if str(entry.get("type", "")) == "movement.options_rejected":
			found = entry
			break
	if found.is_empty():
		return _fail("No movement.options_rejected log entry for a narrowed planning graph")
	var data: Dictionary = found.get("data", {}) as Dictionary
	if str(data.get("reason", "")) != "perception_narrowed_planning_graph":
		return _fail("Wrong rejection reason: %s" % str(data))
	if str(data.get("field", "")) != "perceived_planning_cells":
		return _fail("Wrong field logged: %s" % str(data))
	if str(data.get("mover_id", "")) != "mover.a":
		return _fail("Wrong mover_id logged: %s" % str(data))
	return _pass()


## Regression guard: every live call site today passes the same dictionary for both
## `authoritative_walkable` and `perceived_planning_cells` (LiveMovementContextService.gd:147-148,
## :600-601). This proves that real shape stays silent — no false alarm on any board in play.
static func _t_live_options_silent_when_perceived_matches_walkable() -> Dictionary:
	var cells: Array = _line_cells(0, 3, 0)
	var context: Dictionary = _context(cells)
	var goal: Dictionary = _goal("advance", [_cell(3, 0)])
	var logger := StructuredLogger.new()
	var service := LiveMovement.new(FlowContext.new(), logger)
	var options: Array = service._movement_live_options(context, _profile(3), [goal], 5)
	if options.is_empty():
		return _fail("Baseline reachable goal must still publish options: %s" % str(options))
	for entry_value: Variant in logger.get_logs():
		var entry: Dictionary = entry_value as Dictionary
		if str(entry.get("type", "")) == "movement.options_rejected":
			return _fail("Unexpected movement.options_rejected log when perceived matches walkable: %s" % str(entry))
	return _pass()


static func _t_reversed_inputs_stable() -> Dictionary:
	var cells: Array = []
	for col in range(4):
		for row in range(3):
			cells.append(_cell(col, row))
	var actors: Array = [
		_actor("enemy.b", _cell(2, 2), "enemy", false, false, false, false, false, true),
		_actor("ally.a", _cell(0, 2)),
	]
	var relationships: Dictionary = {"enemy.b": "hostile", "ally.a": "friendly"}
	var hazards: Array = [
		HazardFact.build("hazard.z", _cell(2, 0), "binding"),
		HazardFact.build("hazard.a", _cell(1, 1), "unstable"),
	]
	var context_a: Dictionary = _context(cells, actors, relationships, {}, hazards)
	context_a["terrain_costs"] = {"1,0": 2, "2,1": 2}
	context_a["objective_pressure"] = {"outer": {"alpha": 1, "omega": 2}}
	var reversed_cells: Array = cells.duplicate(true)
	reversed_cells.reverse()
	var reversed_actors: Array = actors.duplicate(true)
	reversed_actors.reverse()
	var reversed_hazards: Array = hazards.duplicate(true)
	reversed_hazards.reverse()
	var context_b: Dictionary = _context(
		reversed_cells,
		reversed_actors,
		{"ally.a": "friendly", "enemy.b": "hostile"},
		{},
		reversed_hazards
	)
	context_b["terrain_costs"] = {"2,1": 2, "1,0": 2}
	context_b["objective_pressure"] = {"outer": {"omega": 2, "alpha": 1}}
	var goal: Dictionary = _goal("advance", [_cell(3, 1), _cell(3, 0)])
	if OptionService.generate_options(context_a, _profile(4), goal) != OptionService.generate_options(context_b, _profile(4), goal):
		return _fail("Reversing input insertion order changed exact options")
	return _pass()


static func _t_mirrored_metrics_covary() -> Dictionary:
	var cells: Array = [
		_cell(0, 1), _cell(1, 1), _cell(2, 1), _cell(3, 1), _cell(4, 1),
		_cell(4, 2), _cell(3, 2),
	]
	var friend: Dictionary = _actor("ally.mirror", _cell(3, 2))
	var hazards: Array = [HazardFact.build("hazard.mirror", _cell(2, 1), "binding")]
	var origin: Dictionary = _cell(0, 1)
	var goal_cell: Dictionary = _cell(4, 2)
	var context: Dictionary = _context(cells, [friend], {"ally.mirror": "friendly"}, {}, hazards, origin)
	var goal: Dictionary = _goal("advance", [goal_cell])
	var base_result: Dictionary = OptionService.generate_options(context, _profile(5), goal)
	var base: Dictionary = _find_style(base_result["options"] as Array, "direct")
	var transforms: Array = [
		{"name": "horizontal", "call": func(cell: Dictionary) -> Dictionary: return _cell(4 - int(cell["col"]), int(cell["row"]))},
		{"name": "vertical", "call": func(cell: Dictionary) -> Dictionary: return _cell(int(cell["col"]), 2 - int(cell["row"]))},
		{"name": "transpose", "call": func(cell: Dictionary) -> Dictionary: return _cell(int(cell["row"]), int(cell["col"]))},
	]
	for transform_value: Variant in transforms:
		var transform: Dictionary = transform_value as Dictionary
		var transform_cell: Callable = transform["call"] as Callable
		var transformed_cells: Array = []
		for cell_value: Variant in cells:
			transformed_cells.append(transform_cell.call(cell_value as Dictionary))
		var transformed_friend: Dictionary = _actor(
			"ally.mirror", transform_cell.call(friend["position"] as Dictionary)
		)
		var transformed_hazards: Array = [
			HazardFact.build(
				"hazard.mirror",
				transform_cell.call((hazards[0] as Dictionary)["position"] as Dictionary),
				"binding"
			),
		]
		var transformed_origin: Dictionary = transform_cell.call(origin)
		var transformed_goal: Dictionary = transform_cell.call(goal_cell)
		var transformed_context: Dictionary = _context(
			transformed_cells,
			[transformed_friend],
			{"ally.mirror": "friendly"},
			{},
			transformed_hazards,
			transformed_origin
		)
		var transformed_goal_contract: Dictionary = _goal("advance", [transformed_goal])
		var transformed_result: Dictionary = OptionService.generate_options(
			transformed_context, _profile(5), transformed_goal_contract
		)
		var candidate: Dictionary = _find_style(transformed_result["options"] as Array, "direct")
		var expected_path: Array = []
		for path_value: Variant in base["path"] as Array:
			expected_path.append(transform_cell.call(path_value as Dictionary))
		var expected_destination: Dictionary = transform_cell.call(base["destination"] as Dictionary)
		var expected_id: String = _expected_option_id(
			transformed_goal_contract, "direct", expected_destination, expected_path
		)
		if candidate["destination"] != expected_destination \
			or candidate["path"] != expected_path \
			or str(candidate["option_id"]) != expected_id:
			return _fail("%s transform drifted option ID/path: %s" % [transform["name"], candidate])
		for field: String in [
			"route_cost", "shortest_cost", "slack", "capacity", "commitment",
			"exposure", "congestion", "cohesion", "hostile_control_sources",
			"hazard_summary", "objective_progress", "planned_action", "fallback",
		]:
			if candidate[field] != base[field]:
				return _fail("%s transform drifted %s: %s / %s" % [transform["name"], field, base[field], candidate[field]])
	return _pass()


static func _t_invalid_inputs_before_generation() -> Dictionary:
	var context: Dictionary = _context(_line_cells(0, 2, 0))
	var invalid_context: Dictionary = context.duplicate(true)
	invalid_context["unexpected"] = true
	var result: Dictionary = OptionService.generate_options(invalid_context, _profile(2), _goal("advance", [_cell(2, 0)]))
	if bool(result["valid"]) or not str(result["reason"]).begins_with("invalid_context."):
		return _fail("Invalid context must fail before generation: %s" % str(result))
	var invalid_goal: Dictionary = _goal("advance", [_cell(2, 0)])
	invalid_goal["goal_id"] = "not_goal_prefixed"
	result = OptionService.generate_options(context, _profile(2), invalid_goal)
	if bool(result["valid"]) or str(result["reason"]) != "invalid_goal.invalid_goal_id":
		return _fail("Invalid stable goal ID must fail before generation: %s" % str(result))
	var origin_goal: Dictionary = _goal("advance", [_cell(0, 0)])
	result = OptionService.generate_options(context, _profile(2), origin_goal)
	if bool(result["valid"]) \
		or str(result["reason"]) != "invalid_goal.goal_region_contains_origin":
		return _fail("Non-hold origin goal must fail before generation: %s" % str(result))
	return _pass()


## V2-COMBAT-003.5 Phase 3a gap 4 — withdraw must no longer fall through to the
## "direct" route-shape label; it gets its own "retreating" token.
static func _t_withdraw_uses_retreating_style() -> Dictionary:
	var context: Dictionary = _context(_line_cells(0, 2, 0))
	var result: Dictionary = OptionService.generate_options(context, _profile(2), _goal("withdraw", [_cell(2, 0)]))
	if not bool(result["valid"]):
		return _fail("Expected valid withdraw generation: %s" % str(result))
	if _find_style(result["options"] as Array, "retreating").is_empty():
		return _fail("Withdraw purpose must emit the retreating route-shape: %s" % str(result))
	if not _find_style(result["options"] as Array, "direct").is_empty():
		return _fail("Withdraw purpose must not also emit direct: %s" % str(result))
	return _pass()


## Gap 3 — lateral must genuinely flank around a perceived threat rather than
## retrace `_build_primary`'s straight line under a different label.
static func _t_lateral_flanks_around_threat() -> Dictionary:
	var cells: Array = []
	for col in range(6):
		for row in range(3):
			cells.append(_cell(col, row))
	var origin: Dictionary = _cell(0, 1)
	var hostile: Dictionary = _actor("enemy.flank", _cell(0, 0), "enemy")
	var context: Dictionary = _context(cells, [hostile], {"enemy.flank": "hostile"}, {}, [], origin)
	var goal: Dictionary = _goal("reposition", [_cell(4, 1)])
	var result: Dictionary = OptionService.generate_options(context, _profile(4), goal)
	if not bool(result["valid"]):
		return _fail("Expected valid reposition generation: %s" % str(result))
	var lateral: Dictionary = _find_style(result["options"] as Array, "lateral")
	if lateral.is_empty():
		return _fail("Reposition purpose must emit a lateral option: %s" % str(result))
	if lateral["destination"] != _cell(3, 2):
		return _fail("Lateral must offset off the straight line toward the threat: %s" % str(lateral))

	var advance_result: Dictionary = OptionService.generate_options(
		context, _profile(4), _goal("advance", [_cell(4, 1)])
	)
	var straight: Dictionary = _find_style(advance_result["options"] as Array, "direct")
	if straight["destination"] == lateral["destination"] or straight["path"] == lateral["path"]:
		return _fail("Lateral route must genuinely differ from the straight route: %s / %s" % [straight, lateral])
	return _pass()


## Blocker 1 (QA fix pass) — a flank destination is always exactly 1 Chebyshev step off
## the baseline destination, so when the origin is already 1 step from the destination
## region, the flank option always scores objective_progress 0.0. This must fall back to
## the unoffset baseline route rather than returning zero options.
static func _t_lateral_distance_one_falls_back_to_baseline() -> Dictionary:
	var cells: Array = []
	for col in range(6):
		for row in range(3):
			cells.append(_cell(col, row))
	var origin: Dictionary = _cell(3, 1)
	var hostile: Dictionary = _actor("enemy.near", _cell(3, 0), "enemy")
	var context: Dictionary = _context(cells, [hostile], {"enemy.near": "hostile"}, {}, [], origin)
	var goal: Dictionary = _goal("regroup", [_cell(4, 1)])
	var result: Dictionary = OptionService.generate_options(context, _profile(2), goal)
	if not bool(result["valid"]):
		return _fail("Expected valid regroup generation at distance 1: %s" % str(result))
	if (result["options"] as Array).is_empty():
		return _fail("Distance-1 regroup must fall back to the baseline route, not zero options: %s" % str(result))
	var lateral: Dictionary = _find_style(result["options"] as Array, "lateral")
	if lateral.is_empty():
		return _fail("Expected a lateral primary even after falling back to baseline: %s" % str(result))
	return _pass()


## Gap 1 — forceful must be willing to pay hostile-control surcharges to take a
## route `_build_primary` (cost-optimal) avoids, producing a distinct path to
## the same destination.
static func _t_forceful_pays_control_cost_for_fewer_steps() -> Dictionary:
	var cells: Array = [
		_cell(0, 0), _cell(1, 0), _cell(2, 0), _cell(3, 0), _cell(4, 0),
		_cell(0, 1), _cell(2, 1), _cell(4, 1),
	]
	var origin: Dictionary = _cell(0, 0)
	var context: Dictionary = _context(cells, [], {}, {}, [], origin)
	var planning_walkable: Dictionary = OptionService._planning_walkable(context)
	var edge_costs: Dictionary = {
		"0,0>1,0": 1, "1,0>2,0": 1, "2,0>3,0": 1, "3,0>4,0": 1,
	}
	var goal: Dictionary = _goal("advance", [_cell(4, 0)])
	var profile: Dictionary = _profile(8)
	var primary: Dictionary = OptionService._build_primary(
		context, profile, goal, planning_walkable, edge_costs, {}, "direct"
	)
	var forceful: Dictionary = OptionService._build_forceful(
		context, profile, goal, planning_walkable, edge_costs, {}
	)
	if primary.is_empty() or forceful.is_empty():
		return _fail("Expected both routes to be viable: %s / %s" % [primary, forceful])
	if primary["destination"] != _cell(4, 0) or forceful["destination"] != _cell(4, 0):
		return _fail("Both routes must reach the same destination: %s / %s" % [primary, forceful])
	if primary["path"] == forceful["path"]:
		return _fail("Forceful must diverge from the cost-optimal primary path: %s" % str(forceful))
	if int(forceful["route_cost"]) <= int(primary["route_cost"]):
		return _fail("Forceful's control-tolerant route must cost more than the avoiding one: %s / %s" % [primary, forceful])
	return _pass()


## Gap 1 — overcommitted spends toward capacity instead of taking the cheapest
## affordable destination in the region.
static func _t_overcommitted_spends_toward_capacity() -> Dictionary:
	var context: Dictionary = _context(_line_cells(0, 5, 0))
	var planning_walkable: Dictionary = OptionService._planning_walkable(context)
	var goal: Dictionary = _goal("advance", [_cell(2, 0), _cell(5, 0)])
	var profile: Dictionary = _profile(5)
	var primary: Dictionary = OptionService._build_primary(
		context, profile, goal, planning_walkable, {}, {}, "direct"
	)
	var overcommitted: Dictionary = OptionService._build_overcommitted(
		context, profile, goal, planning_walkable, {}, {}
	)
	if primary.is_empty() or overcommitted.is_empty():
		return _fail("Expected both routes to be viable: %s / %s" % [primary, overcommitted])
	if primary["destination"] != _cell(2, 0):
		return _fail("Primary must take the cheapest destination: %s" % str(primary))
	if overcommitted["destination"] != _cell(5, 0):
		return _fail("Overcommitted must spend toward capacity: %s" % str(overcommitted))
	if int(overcommitted["route_cost"]) <= int(primary["route_cost"]):
		return _fail("Overcommitted must cost more than the cheapest primary: %s / %s" % [primary, overcommitted])
	return _pass()


## Gap 2 — low-exposure reorders the safe selector's two metrics, so it can
## pick a genuinely different candidate than `_select_safe` does.
static func _t_low_exposure_diverges_from_safe() -> Dictionary:
	var primary: Dictionary = {
		"option_id": "option.combat.advance.baseline.c9r9.d0r0.pstay",
		"destination": _cell(0, 0), "path": [], "route_cost": 3,
		"exposure": 0.5, "hazard_summary": {"known_count": 2, "known_ids": ["hazard.a", "hazard.b"]},
	}
	var fewer_hazards_worse_exposure: Dictionary = primary.duplicate(true)
	fewer_hazards_worse_exposure["destination"] = _cell(1, 0)
	fewer_hazards_worse_exposure["path"] = [_cell(1, 0)]
	fewer_hazards_worse_exposure["route_cost"] = 1
	fewer_hazards_worse_exposure["exposure"] = 0.6
	fewer_hazards_worse_exposure["hazard_summary"] = {"known_count": 1, "known_ids": ["hazard.a"]}
	var lower_exposure_same_hazards: Dictionary = primary.duplicate(true)
	lower_exposure_same_hazards["destination"] = _cell(2, 0)
	lower_exposure_same_hazards["path"] = [_cell(2, 0)]
	lower_exposure_same_hazards["route_cost"] = 2
	lower_exposure_same_hazards["exposure"] = 0.3
	lower_exposure_same_hazards["hazard_summary"] = {"known_count": 2, "known_ids": ["hazard.a", "hazard.b"]}
	var candidates: Array = [fewer_hazards_worse_exposure, lower_exposure_same_hazards]

	var safe: Dictionary = OptionService._select_safe(candidates, primary)
	var low_exposure: Dictionary = OptionService._select_low_exposure(candidates, primary, [])
	if safe.is_empty() or low_exposure.is_empty():
		return _fail("Expected both selectors to find an improving candidate: %s / %s" % [safe, low_exposure])
	if safe["destination"] != _cell(1, 0):
		return _fail("Safe must prioritise fewer known hazards: %s" % str(safe))
	if low_exposure["destination"] != _cell(2, 0):
		return _fail("Low-exposure must prioritise lower exposure: %s" % str(low_exposure))
	if safe["destination"] == low_exposure["destination"]:
		return _fail("Safe and low-exposure must diverge on this board: %s / %s" % [safe, low_exposure])
	return _pass()


## Phase 6 fix — live combat never builds reposition/regroup goals, so `lateral` only
## reached a live board once it became an extra candidate for every other purpose.
## It flanks a perceived hostile only: with just an ally on the board there is none.
static func _t_lateral_extra_for_non_lateral_purposes() -> Dictionary:
	var cells: Array = []
	for col in range(6):
		for row in range(3):
			cells.append(_cell(col, row))
	var origin: Dictionary = _cell(0, 1)
	var hostile: Dictionary = _actor("enemy.flank", _cell(0, 0), "enemy")
	var context: Dictionary = _context(cells, [hostile], {"enemy.flank": "hostile"}, {}, [], origin)
	for purpose: String in ["advance", "intercept", "cut_off"]:
		var result: Dictionary = OptionService.generate_options(context, _profile(4), _goal(purpose, [_cell(4, 1)]))
		if not bool(result["valid"]):
			return _fail("Expected valid %s generation: %s" % [purpose, str(result)])
		var lateral: Dictionary = _find_style(result["options"] as Array, "lateral")
		if lateral.is_empty() or lateral["destination"] != _cell(3, 2):
			return _fail("%s must carry the flanking lateral extra: %s" % [purpose, str(result)])
	var ally: Dictionary = _actor("ally.only", _cell(0, 0))
	var ally_context: Dictionary = _context(cells, [ally], {"ally.only": "friendly"}, {}, [], origin)
	var ally_result: Dictionary = OptionService.generate_options(ally_context, _profile(4), _goal("advance", [_cell(4, 1)]))
	if not _find_style(ally_result["options"] as Array, "lateral").is_empty():
		return _fail("No perceived hostile means no lateral extra: %s" % str(ally_result))
	return _pass()


## Phase 6 fix — with no known hazards `_select_safe` and `_select_low_exposure` shared
## an eligible set and a pick, so dedup always dropped low_exposure. Threat distance
## at the destination now separates them.
static func _t_low_exposure_distinct_from_safe_without_hazards() -> Dictionary:
	var no_hazards: Dictionary = {"known_count": 0, "known_ids": []}
	var primary: Dictionary = {
		"option_id": "option.combat.advance.baseline.c9r9.direct.d1r0.pc1r0",
		"destination": _cell(1, 0), "path": [_cell(1, 0)], "route_cost": 1,
		"exposure": 1.0, "hazard_summary": no_hazards, "objective_progress": 0.2,
	}
	var near_threat: Dictionary = primary.duplicate(true)
	near_threat["destination"] = _cell(1, 1)
	near_threat["path"] = [_cell(1, 1)]
	near_threat["exposure"] = 0.0
	var far_from_threat: Dictionary = primary.duplicate(true)
	far_from_threat["destination"] = _cell(1, 3)
	far_from_threat["path"] = [_cell(1, 2), _cell(1, 3)]
	far_from_threat["route_cost"] = 2
	far_from_threat["exposure"] = 0.0
	var candidates: Array = [near_threat, far_from_threat]
	var hostiles: Array = [_cell(2, 0)]
	var safe: Dictionary = OptionService._select_safe(candidates, primary)
	var low_exposure: Dictionary = OptionService._select_low_exposure(candidates, primary, hostiles)
	if safe.is_empty() or safe["destination"] != _cell(1, 1):
		return _fail("Safe must keep its cheapest improving pick: %s" % str(safe))
	if low_exposure.is_empty() or low_exposure["destination"] != _cell(1, 3):
		return _fail("Low-exposure must end farthest from the hostile: %s" % str(low_exposure))

	# End to end: a hazard-free board where the control-free cells are also the ones
	# closest to the hostile's side. Both styles must survive dedup as different routes.
	var cells: Array = []
	for col in range(6):
		for row in range(5):
			cells.append(_cell(col, row))
	var controller: Dictionary = _actor(
		"enemy.ctl", _cell(3, 1), "enemy", false, false, false, false, false, true
	)
	var context: Dictionary = _context(cells, [controller], {"enemy.ctl": "hostile"}, {}, [], _cell(0, 1))
	var result: Dictionary = OptionService.generate_options(context, _profile(4), _goal("advance", [_cell(5, 1)]))
	if not bool(result["valid"]):
		return _fail("Expected valid hazard-free generation: %s" % str(result))
	var e2e_low: Dictionary = _find_style(result["options"] as Array, "low_exposure")
	var e2e_safe: Dictionary = _find_style(result["options"] as Array, "safe")
	if e2e_low.is_empty():
		return _fail("low_exposure must survive dedup on a hazard-free board: %s" % str(result))
	if not e2e_safe.is_empty() and e2e_safe["destination"] == e2e_low["destination"]:
		return _fail("safe and low_exposure must not collapse to one cell: %s" % str(result))
	return _pass()


## Decision #51 — a far target lets capacity cut the flank short onto the primary's own
## cell. That lateral used to win dedup (STYLE_ORDER) and rename the intercept route.
static func _t_lateral_extra_never_renames_primary() -> Dictionary:
	var cells: Array = []
	for col in range(10):
		for row in range(3):
			cells.append(_cell(col, row))
	var hostile: Dictionary = _actor("enemy.far", _cell(0, 0), "enemy")
	var context: Dictionary = _context(cells, [hostile], {"enemy.far": "hostile"}, {}, [], _cell(0, 1))
	var goal: Dictionary = _goal("intercept", [_cell(9, 1)])
	var profile: Dictionary = _profile(2)

	var result: Dictionary = OptionService.generate_options(context, profile, goal)
	if not bool(result["valid"]):
		return _fail("Expected valid intercept generation: %s" % str(result))
	var options: Array = result["options"] as Array
	var intercept: Dictionary = _find_style(options, "intercept")
	if intercept.is_empty():
		return _fail("The intercept primary must keep its own name: %s" % str(result))

	# Proves the board reaches the collapse: the unguarded flank ends on the primary's cell.
	var walkable: Dictionary = OptionService._planning_walkable(context)
	walkable.erase(_key(_cell(0, 0)))
	var control: Dictionary = OptionService._build_control(context, walkable)
	var unguarded: Dictionary = OptionService._build_lateral_extra(
		context, profile, goal, walkable, control["edge_costs"] as Dictionary,
		control["edge_sources"] as Dictionary, []
	)
	if unguarded.is_empty() or unguarded["destination"] != intercept["destination"]:
		return _fail("Fixture must shorten the flank onto the primary cell: %s vs %s" % [unguarded, intercept])
	var guarded: Dictionary = OptionService._build_lateral_extra(
		context, profile, goal, walkable, control["edge_costs"] as Dictionary,
		control["edge_sources"] as Dictionary, [intercept["destination"] as Dictionary]
	)
	if not guarded.is_empty():
		return _fail("A lateral ending on the primary cell must not be built: %s" % str(guarded))
	for option_value: Variant in options:
		var option: Dictionary = option_value as Dictionary
		if str(option["option_id"]).contains(".lateral.d") and option["destination"] == intercept["destination"]:
			return _fail("No lateral may share the primary destination: %s" % str(result))
	return _pass()


## Decision #53 — the guard from #51 only excluded the primary's own cell. Reuses the
## same collapse fixture, but proves the guard scans the full `taken_destinations` list:
## the flank's shortened endpoint matches an entry at index 1, not index 0, so a guard
## that only checked the first (primary-shaped) entry would miss it.
static func _t_lateral_extra_never_renames_other_candidate() -> Dictionary:
	var cells: Array = []
	for col in range(10):
		for row in range(3):
			cells.append(_cell(col, row))
	var hostile: Dictionary = _actor("enemy.far", _cell(0, 0), "enemy")
	var context: Dictionary = _context(cells, [hostile], {"enemy.far": "hostile"}, {}, [], _cell(0, 1))
	var goal: Dictionary = _goal("intercept", [_cell(9, 1)])
	var profile: Dictionary = _profile(2)

	var walkable: Dictionary = OptionService._planning_walkable(context)
	walkable.erase(_key(_cell(0, 0)))
	var control: Dictionary = OptionService._build_control(context, walkable)
	var unguarded: Dictionary = OptionService._build_lateral_extra(
		context, profile, goal, walkable, control["edge_costs"] as Dictionary,
		control["edge_sources"] as Dictionary, []
	)
	if unguarded.is_empty():
		return _fail("Fixture must still shorten the flank without a guard: %s" % str(unguarded))
	var other_candidate_cell: Dictionary = unguarded["destination"] as Dictionary
	var unrelated_primary_cell: Dictionary = _cell(0, 2)
	var guarded: Dictionary = OptionService._build_lateral_extra(
		context, profile, goal, walkable, control["edge_costs"] as Dictionary,
		control["edge_sources"] as Dictionary, [unrelated_primary_cell, other_candidate_cell]
	)
	if not guarded.is_empty():
		return _fail(
			"A lateral colliding with any non-primary candidate must not be built: %s" % str(guarded)
		)
	return _pass()


## Decision #53's own gap, closed: the two tests above prove `_build_lateral_extra`'s
## internal loop scans whatever `taken_destinations` it is given — they do NOT prove
## `generate_options()`'s call site actually passes the full candidate list, not just the
## primary's. This fixture collides the unguarded flank with `forceful` (destination 5,1),
## a genuinely non-primary candidate (primary/"direct" lands on 5,2) — so a call site
## regressed to primary-only would let `lateral` steal `forceful`'s cell here, where the two
## tests above cannot see it. Calls the real public `generate_options()` entry point.
static func _t_generate_options_guards_lateral_against_full_candidate_set() -> Dictionary:
	var cells: Array = []
	for col in range(7):
		for row in range(3):
			cells.append(_cell(col, row))
	var hostile: Dictionary = _actor(
		"enemy.far", _cell(6, 0), "enemy", false, false, false, false, false, true
	)
	var context: Dictionary = _context(cells, [hostile], {"enemy.far": "hostile"}, {}, [], _cell(0, 1))
	var goal: Dictionary = _goal("advance", [_cell(6, 1)])
	var profile: Dictionary = _profile(6)

	var result: Dictionary = OptionService.generate_options(context, profile, goal)
	if not bool(result["valid"]):
		return _fail("Expected valid advance generation: %s" % str(result))
	var options: Array = result["options"] as Array
	var direct: Dictionary = _find_style(options, "direct")
	var forceful: Dictionary = _find_style(options, "forceful")

	# Computed early so a missing `forceful` can be diagnosed below: this is the flank
	# destination an unguarded dedup would produce, independent of `options`.
	var walkable: Dictionary = OptionService._planning_walkable(context)
	var control: Dictionary = OptionService._build_control(context, walkable)
	var unguarded: Dictionary = OptionService._build_lateral_extra(
		context, profile, goal, walkable, control["edge_costs"] as Dictionary,
		control["edge_sources"] as Dictionary, []
	)

	if direct.is_empty() or forceful.is_empty():
		if forceful.is_empty() and not unguarded.is_empty():
			for option_value: Variant in options:
				var stolen_check: Dictionary = option_value as Dictionary
				if str(stolen_check["option_id"]).contains(".lateral.d") \
						and stolen_check["destination"] == unguarded["destination"]:
					return _fail(
						("forceful is missing — a lateral option now occupies its expected " +
						"destination (%s), meaning the dedup guard let lateral steal forceful's " +
						"cell: %s") % [str(unguarded["destination"]), str(result)]
					)
		return _fail("Fixture must reach both direct and forceful: %s" % str(result))
	if direct["destination"] == forceful["destination"]:
		return _fail("Fixture requires forceful to be a genuinely non-primary destination: %s" % str(result))

	# Proves the board reaches the collision: the unguarded flank lands on forceful's cell,
	# not the primary's.
	if unguarded.is_empty() or unguarded["destination"] != forceful["destination"]:
		return _fail("Fixture must collide the flank with forceful's cell: %s vs %s" % [unguarded, forceful])

	for option_value: Variant in options:
		var option: Dictionary = option_value as Dictionary
		if str(option["option_id"]).contains(".lateral.d") and option["destination"] == forceful["destination"]:
			return _fail(
				"generate_options() let lateral steal a non-primary candidate's cell: %s" % str(result)
			)
	return _pass()


## Decision #52 — at equal exposure, known hazards outrank distance from a hostile.
static func _t_low_exposure_hazards_outrank_threat_distance() -> Dictionary:
	var primary: Dictionary = {
		"option_id": "option.combat.advance.baseline.c9r9.direct.d1r0.pc1r0",
		"destination": _cell(1, 0), "path": [_cell(1, 0)], "route_cost": 1,
		"exposure": 1.0, "hazard_summary": {"known_count": 1, "known_ids": ["hazard.a"]},
		"objective_progress": 0.2,
	}
	var hostiles: Array = [_cell(2, 0)]
	# Same exposure and farther from the hostile, but through two hazards: never eligible.
	var far_but_hazardous: Dictionary = primary.duplicate(true)
	far_but_hazardous["destination"] = _cell(1, 4)
	far_but_hazardous["path"] = [_cell(1, 1), _cell(1, 2), _cell(1, 3), _cell(1, 4)]
	far_but_hazardous["hazard_summary"] = {"known_count": 2, "known_ids": ["hazard.a", "hazard.b"]}
	if not OptionService._select_low_exposure([far_but_hazardous], primary, hostiles).is_empty():
		return _fail("More hazards than the primary must never qualify on threat distance")

	# Both qualify; the hazard-free cell wins although the other is farther from the hostile.
	var far_same_hazards: Dictionary = far_but_hazardous.duplicate(true)
	far_same_hazards["hazard_summary"] = primary["hazard_summary"]
	var near_no_hazards: Dictionary = primary.duplicate(true)
	near_no_hazards["destination"] = _cell(1, 1)
	near_no_hazards["path"] = [_cell(1, 1)]
	near_no_hazards["hazard_summary"] = {"known_count": 0, "known_ids": []}
	var picked: Dictionary = OptionService._select_low_exposure(
		[far_same_hazards, near_no_hazards, far_but_hazardous], primary, hostiles
	)
	if picked.is_empty() or picked["destination"] != _cell(1, 1):
		return _fail("Fewer hazards must outrank threat distance in the sort: %s" % str(picked))
	return _pass()


static func _context(
	cells: Array,
	additional_actors: Array = [],
	relationships: Dictionary = {},
	perceived_override: Dictionary = {},
	hazards: Array = [],
	origin: Dictionary = {}
) -> Dictionary:
	var actual_origin: Dictionary = _cell(0, 0) if origin.is_empty() else origin
	var mover: Dictionary = _actor("mover.a", actual_origin)
	var actors: Array = [mover]
	actors.append_array(additional_actors)
	var occupancy: Dictionary = {_key(actual_origin): "mover.a"}
	for actor_value: Variant in additional_actors:
		var actor: Dictionary = actor_value as Dictionary
		occupancy[_key(actor["position"] as Dictionary)] = str(actor["id"])
	var all_relationships: Dictionary = {"mover.a": "friendly"}
	for id_value: Variant in relationships:
		all_relationships[str(id_value)] = relationships[id_value]
	var walkable: Dictionary = _walkable(cells)
	var perceived: Dictionary = walkable.duplicate(true) if perceived_override.is_empty() else perceived_override.duplicate(true)
	return {
		"mover_id": "mover.a",
		"activation_id": "activation.a",
		"origin": actual_origin.duplicate(true),
		"bounds": _bounds(cells),
		"authoritative_walkable": walkable,
		"perceived_planning_cells": perceived,
		"occupancy": occupancy,
		"perceived_actors": actors,
		"relationships": all_relationships,
		"terrain_costs": {},
		"known_hazards": hazards,
		"objective_pressure": {},
		"movement_history": [],
	}


static func _profile(capacity: int) -> Dictionary:
	return MovementProfile.build(capacity, [], false, "echo", {})


static func _goal(purpose: String, region: Array) -> Dictionary:
	var target_id: String = "objective.a"
	var action_type: String = "actor.move"
	if purpose in ["intercept", "cut_off", "hold"]:
		action_type = "actor.guard"
		target_id = ""
	elif purpose in ["protect", "escort"]:
		action_type = "protect_ally"
		target_id = "ally.a"
	var relevant: Array = [] if target_id.is_empty() else [target_id]
	var fallback: Dictionary = {} if action_type == "actor.idle" else ActionPlan.build("actor.idle")
	return MovementGoal.build(
		"goal.combat.%s.baseline.c%dr%d" % [purpose, int((region[0] as Dictionary)["col"]), int((region[0] as Dictionary)["row"])],
		purpose,
		region,
		0.5,
		0.0,
		relevant,
		["mode.combat"],
		ActionPlan.build(action_type, target_id),
		fallback
	)


static func _actor(
	id: String,
	position: Dictionary,
	kind: String = "echo",
	is_dead: bool = false,
	is_ko: bool = false,
	is_structure: bool = false,
	is_spirit: bool = false,
	is_quarry: bool = false,
	controlling: bool = false
) -> Dictionary:
	return ActorFact.build(id, position, kind, is_dead, is_ko, is_structure, is_spirit, is_quarry, controlling, 1.0)


static func _find_style(options: Array, style: String) -> Dictionary:
	for option_value: Variant in options:
		var option: Dictionary = option_value as Dictionary
		if str(option["option_id"]).contains(".%s.d" % style):
			return option
	return {}


static func _styles(options: Array) -> Array:
	var styles: Array = []
	for style: String in ["direct", "safe", "cohesive", "lateral", "screen", "intercept", "conservative"]:
		if not _find_style(options, style).is_empty():
			styles.append(style)
	return styles


static func _walkable(cells: Array) -> Dictionary:
	var result: Dictionary = {}
	for cell_value: Variant in cells:
		result[_key(cell_value as Dictionary)] = true
	return result


static func _bounds(cells: Array) -> Dictionary:
	var max_col: int = 0
	var max_row: int = 0
	for cell_value: Variant in cells:
		var cell: Dictionary = cell_value as Dictionary
		max_col = maxi(max_col, int(cell["col"]))
		max_row = maxi(max_row, int(cell["row"]))
	return {"w": max_col + 1, "h": max_row + 1}


static func _line_cells(from_col: int, to_col: int, row: int) -> Array:
	var cells: Array = []
	for col in range(from_col, to_col + 1):
		cells.append(_cell(col, row))
	return cells


static func _cell(col: int, row: int) -> Dictionary:
	return {"col": col, "row": row}


static func _key(cell: Dictionary) -> String:
	return "%d,%d" % [int(cell["col"]), int(cell["row"])]


static func _mirror(cell: Dictionary, max_col: int) -> Dictionary:
	return _cell(max_col - int(cell["col"]), int(cell["row"]))


static func _expected_option_id(
	goal: Dictionary,
	style: String,
	destination: Dictionary,
	path: Array
) -> String:
	var token: String = "pstay"
	if not path.is_empty():
		var cells: Array = []
		for cell_value: Variant in path:
			var cell: Dictionary = cell_value as Dictionary
			cells.append("c%dr%d" % [int(cell["col"]), int(cell["row"])])
		token = "p%s" % "-".join(cells)
	return "option.%s.%s.d%dr%d.%s" % [
		str(goal["goal_id"]).trim_prefix("goal."), style,
		int(destination["col"]), int(destination["row"]), token,
	]


## Follow-up to the dedup-cap fix (V2-COMBAT-003.5 Phase 3a cleanup): `forceful`,
## `overcommitted` and `low_exposure` are allowlisted styles, but with the cap frozen at 4
## kept options and sorted by STYLE_ORDER, they were structurally excluded from
## `generate_options()`'s real output on almost any board. This proves each is reachable
## through the full pipeline (not just its builder function called directly, which the
## other tests in this file already cover) once the cap tracks the true style count.
static func _t_forceful_overcommitted_low_exposure_reachable_end_to_end() -> Dictionary:
	# forceful: a 2-step controlled route beats a cheaper-but-longer 3-step clean route on
	# step count, even though it costs more once repriced — see _build_forceful's doc comment.
	var forceful_cells: Array = [_cell(0, 0), _cell(1, 0), _cell(2, 0), _cell(0, 1), _cell(0, 2), _cell(0, 3)]
	var forceful_controller: Dictionary = _actor(
		"enemy.forceful", _cell(2, -1), "enemy", false, false, false, false, false, true
	)
	var forceful_context: Dictionary = _context(
		forceful_cells, [forceful_controller], {"enemy.forceful": "hostile"}
	)
	var forceful_goal: Dictionary = _goal("advance", [_cell(0, 3), _cell(2, 0)])
	var forceful_result: Dictionary = OptionService.generate_options(
		forceful_context, _profile(4), forceful_goal
	)
	if not bool(forceful_result["valid"]):
		return _fail("Expected valid forceful-reachable generation: %s" % str(forceful_result))
	var direct: Dictionary = _find_style(forceful_result["options"] as Array, "direct")
	var forceful: Dictionary = _find_style(forceful_result["options"] as Array, "forceful")
	if direct.is_empty() or forceful.is_empty():
		return _fail("Expected both direct and forceful in real output: %s" % str(forceful_result))
	if direct["destination"] == forceful["destination"] \
			or int(forceful["route_cost"]) <= int(direct["route_cost"]):
		return _fail("Forceful must diverge from and cost more than direct: %s" % str(forceful_result))

	# overcommitted: goal region spans a cheap-near and an expensive-far destination;
	# overcommitted spends toward capacity where direct takes the cheapest.
	var overcommitted_context: Dictionary = _context(_line_cells(0, 5, 0))
	var overcommitted_goal: Dictionary = _goal("advance", [_cell(2, 0), _cell(5, 0)])
	var overcommitted_result: Dictionary = OptionService.generate_options(
		overcommitted_context, _profile(5), overcommitted_goal
	)
	if not bool(overcommitted_result["valid"]):
		return _fail("Expected valid overcommitted-reachable generation: %s" % str(overcommitted_result))
	var overcommitted: Dictionary = _find_style(overcommitted_result["options"] as Array, "overcommitted")
	if overcommitted.is_empty() or overcommitted["destination"] != _cell(5, 0):
		return _fail("Expected overcommitted to spend toward capacity: %s" % str(overcommitted_result))

	# low_exposure: a controlled first two cells make hazard count monotonic in path length,
	# so safe prefers the shortest viable prefix, while a longer same-hazard route dilutes
	# the fixed controlled-edge count and wins on exposure instead — genuine divergence.
	var exposure_cells: Array = _line_cells(0, 6, 0)
	var exposure_controller: Dictionary = _actor(
		"enemy.exposure", _cell(0, -1), "enemy", false, false, false, false, false, true
	)
	var exposure_hazards: Array = [
		HazardFact.build("hazard.e1", _cell(1, 0), "unstable"),
		HazardFact.build("hazard.e2", _cell(2, 0), "unstable"),
	]
	var exposure_context: Dictionary = _context(
		exposure_cells, [exposure_controller], {"enemy.exposure": "hostile"}, {}, exposure_hazards
	)
	var exposure_goal: Dictionary = _goal("advance", [_cell(3, 0)])
	var exposure_result: Dictionary = OptionService.generate_options(exposure_context, _profile(6), exposure_goal)
	if not bool(exposure_result["valid"]):
		return _fail("Expected valid low_exposure-reachable generation: %s" % str(exposure_result))
	var safe: Dictionary = _find_style(exposure_result["options"] as Array, "safe")
	var low_exposure: Dictionary = _find_style(exposure_result["options"] as Array, "low_exposure")
	if safe.is_empty() or low_exposure.is_empty():
		return _fail("Expected both safe and low_exposure in real output: %s" % str(exposure_result))
	if safe["destination"] == low_exposure["destination"] \
			or int((safe["hazard_summary"] as Dictionary)["known_count"]) \
				>= int((low_exposure["hazard_summary"] as Dictionary)["known_count"]) \
			or float(low_exposure["exposure"]) >= float(safe["exposure"]):
		return _fail("Safe and low_exposure must genuinely diverge: %s" % str(exposure_result))
	return _pass()


const WATER_BOARD: Array = ["...........", ".~~~~~~~~~.", "..........."]
const CUL_DE_SAC: Array = ["..........", ".~~~~~~~..", ".......~..", ".~~~~~~~..", ".........."]
const SHORT_LANE: Array = ["......", "~.~~.~", "~....~"]
const LONG_CORRIDOR: Array = ["..........", ".~~~~~~~~.", ".........."]


## `rows`: `.` is ground, `~` is water. `others` are actor facts beside the mover.
static func _board(rows: Array, origin: Dictionary, others: Array = [], relationships: Dictionary = {}) -> Dictionary:
	var cells: Array = []
	for row in range(rows.size()):
		for col in range(str(rows[row]).length()):
			if str(rows[row])[col] == ".":
				cells.append(_cell(col, row))
	return _context(cells, others, relationships, {}, [], origin)


static func _structure(position: Dictionary) -> Dictionary:
	return _actor("structure.a", position, "structure", false, false, true)


static func _options(context: Dictionary, capacity: int, region: Array, purpose: String = "advance") -> Array:
	var result: Dictionary = OptionService.generate_options(context, _profile(capacity), _goal(purpose, region))
	return result["options"] as Array if bool(result["valid"]) else [{"option_id": "invalid", "result": result}]


static func _expect(option: Dictionary, destination: Dictionary, progress: float, distance: int = -1) -> Dictionary:
	if option.is_empty() or option.get("destination", {}) != destination \
			or not is_equal_approx(float(option["objective_progress"]), progress) \
			or (distance >= 0 and int(option["progress_origin_distance"]) != distance):
		return _fail("Expected %s progress %f distance %d: %s" % [destination, progress, distance, option])
	return _pass()


static func _t_detour_round_water_starts() -> Dictionary:
	var options: Array = _options(_board(WATER_BOARD, _cell(5, 2)), 3, [_cell(5, 0)])
	var direct: Dictionary = _expect(_find_style(options, "direct"), _cell(2, 2), 0.3, 10)
	if not bool(direct["ok"]):
		return direct
	return _expect(_find_style(options, "conservative"), _cell(4, 2), 0.1)


static func _t_cul_de_sac_is_left() -> Dictionary:
	var options: Array = _options(_board(CUL_DE_SAC, _cell(6, 2)), 2, [_cell(8, 2)])
	return _expect(_find_style(options, "direct"), _cell(4, 2), 2.0 / 15.0, 15)


static func _t_detour_walk_never_returns() -> Dictionary:
	var goal_cell: Dictionary = _cell(8, 2)
	var walk: Array = [_cell(6, 2)]
	var distance: int = 2147483647
	while walk.back() != goal_cell and walk.size() < 20:
		var primary: Dictionary = _find_style(_options(_board(CUL_DE_SAC, walk.back()), 2, [goal_cell]), "direct")
		if primary.is_empty() or walk.has(primary["destination"]) \
				or int(primary["progress_origin_distance"]) >= distance:
			return _fail("Walk stalled or returned after %s: %s" % [walk, primary])
		distance = int(primary["progress_origin_distance"])
		walk.append(primary["destination"])
	var expected: Array = [
		_cell(6, 2), _cell(4, 2), _cell(2, 2), _cell(0, 1), _cell(2, 0), _cell(4, 0), _cell(6, 0), _cell(8, 1), goal_cell,
	]
	return _pass() if walk == expected else _fail("Unexpected walk: %s" % str(walk))


static func _t_open_ground_unchanged() -> Dictionary:
	var rows: Array = [".......", ".......", "......."]
	var options: Array = _options(_board(rows, _cell(0, 1)), 2, [_cell(5, 1)])
	var direct: Dictionary = _expect(_find_style(options, "direct"), _cell(2, 1), 0.4, 5)
	if not bool(direct["ok"]):
		return direct
	return _expect(_find_style(options, "conservative"), _cell(1, 1), 0.2)


static func _t_structure_closes_the_short_lane() -> Dictionary:
	var context: Dictionary = _board(SHORT_LANE, _cell(1, 0), [_structure(_cell(3, 0))])
	return _expect(_find_style(_options(context, 2, [_cell(4, 0)]), "direct"), _cell(2, 2), 0.4, 5)


static func _t_structure_seals_the_region() -> Dictionary:
	var context: Dictionary = _board(["......"], _cell(0, 0), [_structure(_cell(2, 0))])
	var options: Array = _options(context, 2, [_cell(4, 0)])
	return _pass() if options.is_empty() else _fail("Sealed region must give no option: %s" % str(options))


static func _t_living_blocker_keeps_the_detour_option() -> Dictionary:
	var context: Dictionary = _board(SHORT_LANE, _cell(1, 0), [_actor("ally.b", _cell(3, 0))], {"ally.b": "friendly"})
	var options: Array = _options(context, 2, [_cell(4, 0)])
	for option_value: Variant in options:
		if (option_value as Dictionary).get("destination", {}) == _cell(2, 2):
			return _pass()
	return _fail("Expected an option that ends at (2,2): %s" % str(options))


static func _t_living_blocker_in_long_corridor() -> Dictionary:
	var region: Array = [_cell(8, 2)]
	var walled: Dictionary = _board(LONG_CORRIDOR, _cell(1, 2), [_structure(_cell(4, 2))])
	var around: Dictionary = _expect(_find_style(_options(walled, 2, region), "direct"), _cell(1, 0), 2.0 / 11.0)
	if not bool(around["ok"]):
		return around
	var blocked: Dictionary = _board(LONG_CORRIDOR, _cell(1, 2), [_actor("ally.b", _cell(4, 2))], {"ally.b": "friendly"})
	var detour: Dictionary = _expect(_find_style(_options(blocked, 2, region), "direct"), _cell(1, 0), 2.0 / 11.0)
	if not bool(detour["ok"]):
		return detour
	# The walk round the ally must arrive and never go back to a cell it left.
	var walk: Array = [_cell(1, 2)]
	while walk.back() != _cell(8, 2) and walk.size() < 20:
		var board: Dictionary = _board(LONG_CORRIDOR, walk.back(), [_actor("ally.b", _cell(4, 2))], {"ally.b": "friendly"})
		var primary: Dictionary = _find_style(_options(board, 2, region), "direct")
		if primary.is_empty() or walk.has(primary["destination"]):
			return _fail("Walk round the ally stalled or returned after %s: %s" % [walk, primary])
		walk.append(primary["destination"])
	return _pass() if walk.back() == _cell(8, 2) else _fail("Walk round the ally did not arrive: %s" % str(walk))


static func _t_unreachable_region_gives_no_option() -> Dictionary:
	var options: Array = _options(_board(["..~~.."], _cell(0, 0)), 2, [_cell(5, 0)])
	return _pass() if options.is_empty() else _fail("Unreachable region must give no option: %s" % str(options))


static func _t_withdraw_round_water() -> Dictionary:
	var options: Array = _options(_board(WATER_BOARD, _cell(5, 2)), 3, [_cell(5, 0), _cell(6, 0)], "withdraw")
	return _expect(_find_style(options, "retreating"), _cell(8, 2), 1.0 / 3.0, 9)


static func _t_route_field_stays_private() -> Dictionary:
	var goal: Dictionary = _goal("advance", [_cell(5, 0)])
	var before: Dictionary = goal.duplicate(true)
	var result: Dictionary = OptionService.generate_options(_board(WATER_BOARD, _cell(5, 2)), _profile(3), goal)
	if goal != before or str(result).contains("_route_field"):
		return _fail("Route field leaked: %s / %s" % [goal, result])
	return _pass()


static func _t_route_field_ignores_dictionary_order() -> Dictionary:
	var cases: Array = [
		[_board(WATER_BOARD, _cell(5, 2)), 3, [_cell(5, 0)]],
		[_board(SHORT_LANE, _cell(1, 0), [_structure(_cell(3, 0))]), 2, [_cell(4, 0)]],
	]
	for case_value: Variant in cases:
		var case: Array = case_value as Array
		var reversed: Dictionary = (case[0] as Dictionary).duplicate(true)
		for field: String in ["authoritative_walkable", "perceived_planning_cells", "occupancy"]:
			var source: Dictionary = reversed[field] as Dictionary
			var keys: Array = source.keys()
			keys.reverse()
			var target: Dictionary = {}
			for key: Variant in keys:
				target[key] = source[key]
			reversed[field] = target
		if _options(case[0], case[1], case[2]) != _options(reversed, case[1], case[2]):
			return _fail("Dictionary order changed options")
	return _pass()


## Two hostile movers take turns; each moves its primary towards a cell beside the other.
static func _t_two_movers_reach_each_other() -> Dictionary:
	var ground: Dictionary = _board(CUL_DE_SAC, _cell(0, 0))["authoritative_walkable"]
	var positions: Array = [_cell(6, 2), _cell(8, 2)]
	var seen: Dictionary = {}
	for turn in range(80):
		var mover: int = turn % 2
		var state: String = "%d %s" % [mover, positions]
		if seen.has(state):
			return _fail("Repeated state at turn %d: %s" % [turn, state])
		seen[state] = true
		var other: Dictionary = positions[1 - mover]
		var context: Dictionary = _board(
			CUL_DE_SAC, positions[mover], [_actor("enemy.a", other, "enemy")], {"enemy.a": "hostile"})
		var region: Array = StageTerrain.legal_neighbors(other, ground, context["bounds"])
		var primary: Dictionary = _find_style(_options(context, 2, region), "direct")
		if primary.is_empty():
			return _fail("No primary at turn %d: %s" % [turn, state])
		positions[mover] = primary["destination"]
		if region.has(positions[mover]):
			return _pass()
	return _fail("Movers never met: %s" % str(positions))


static func _pass() -> Dictionary:
	return {"ok": true, "error": ""}


static func _fail(error: String) -> Dictionary:
	return {"ok": false, "error": error}
