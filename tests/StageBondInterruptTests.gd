# res://tests/StageBondInterruptTests.gd
# V2-BOND-004 C1 (D-01): the distress reader, BondService.distress_of and distressed_ids.
# Real Echoes from EchoFactory, real data/balance.json, no bonds anywhere in the fixtures.

class_name StageBondInterruptTests
extends RefCounted

const _TESTS: Array = [
	"config_key_and_range",
	"fear_below_at_above_every_band",
	"damage_below_at_above_share",
	"health_line_parts_and_clamps",
	"health_chance_between_line_and_low",
	"cause_both_and_none",
	"same_number_as_combat",
	"nascent_echo",
	"calling_offset_and_trait",
	"share_config_is_read_and_clamped",
	"party_scan_order_and_small_parties",
	"reader_has_no_pair_walk",
	"deterministic_and_pure",
	"pull_config_and_lean_dial",
	"pull_worked_examples",
	"pull_real_echoes",
	"pull_reluctance",
	"pull_band_edges",
	"pull_no_double_count",
	"pulls_for_order_and_scope",
	"pull_reader_has_no_pair_walk",
	"strongest_distress_tie_rules",
	"pull_deterministic_and_pure",
	"stop_config_keys",
	"stop_fires_with_friend_bond",
	"no_stop_unbonded_rival_or_neutral",
	"health_stop_needs_no_friend",
	"an_out_friend_still_counts",
	"health_stop_only_after_a_new_loss",
	"health_roll_is_seeded_and_survives_a_reload",
	"no_stop_when_disabled",
	"no_distress_changes_nothing",
	"two_distresses_fold_to_strongest",
	"guard_one_stop_per_echo_per_path",
	"cooldown_three_walking_advances",
	"tending_advance_does_not_count",
	"advance_rejected_while_pending",
	"snapshot_bond_interrupt_only_while_pending",
	"session_reset_keeps_pending",
	"order_engagement_popup_waits",
	"order_ambush_waits",
	"stop_deterministic_double_run",
	"escape_seed_unchanged",
	"resolve_each_choice_ends_the_stop",
	"resolve_gives_back_the_deferred_popup",
	"resolve_with_nothing_pending_is_refused",
	"resolve_unknown_choice_is_refused",
	"resolve_routes_through_dispatch",
	"gated_actions_refused_while_pending",
	"gated_actions_pass_when_idle",
	"bond_slots_only_while_pending",
	"no_second_stop_after_resolve",
	"dispatch_count_and_action_listed",
	"c5_config_block",
	"c5_rescue_friend_and_neutral_gain",
	"c5_forced_rescue_drop_morale_and_p",
	"c5_split_chance_values",
	"c5_split_reaches_every_wanting_echo",
	"c5_floor_near_minus_60",
	"c5_gain_limit_across_two_stops",
	"c5_abandon_by_type_and_witnesses",
	"c5_left_behind_mark_survives_save",
	"c5_visible_keys_show_unmet_pair",
	"c5_shared_budget",
	"c5_deterministic_and_seed_path",
	"c5_no_echofactory_and_one_stream",
	"c5_disabled_flow_changes_nothing",
	"c5_outcome_info_shape",
	"c5_gains_key_carried_and_dropped",
	"c6_cost_config_block",
	"c6_loss_table_and_rounding",
	"c6_handler_loss_by_band",
	"c6_empty_pack_still_rescues",
	"c6_rescue_costs_no_health",
	"c6_band_and_discount",
	"c6_tending_advance_is_a_pause",
	"c6_turn_count_and_escape_seed",
	"c6_loss_through_the_choke_point",
	"c6_deterministic_double_run",
	"c6_abandon_takes_no_cost",
	"c6_flag_off_changes_nothing",
	"c6_outcome_info_cost",
	"c6_tending_key_carried_and_dropped",
	"c7_weak_obeys",
	"c7_medium_overrides_as_go_back",
	"c7_strong_writes_break_away",
	"c7_reluctant_medium_does_not_override",
	"c7_ceiling_one_per_echo_per_path",
	"c7_pick_order_and_ceiling",
	"c7_tie_break_through_the_handler",
	"c7_go_back_is_never_overridden",
	"c7_no_rng_and_no_party_write",
	"c7b_config_block",
	"c7b_medium_price",
	"c7b_strong_price_keeps_break_away",
	"c7b_party_of_two_has_no_obeyer",
	"c7b_obeyer_without_pair_skipped",
	"c7b_reluctant_candidate_obeys_on_override",
	"c7b_floor_binds",
	"c7b_cap_shares_the_budget",
	"c7b_visible_key_shows_pair",
	"c7b_go_back_and_weak_obey_carry_no_price",
	"c7b_flag_off_changes_nothing",
	"c7b_deterministic_double_run",
	"c7b_fear_can_cross_refusal",
	"c8_abandon_benches_only_that_echo",
	"c8_rescue_and_override_bench_nobody",
	"c8_benched_echo_is_no_candidate",
	"c8_spawn_skips_benched_echo",
	"c8_round_snapshot_benched_only_while_benched",
	"c8_stipend_and_rank_count_benched_home",
	"c8_pickup_chooser_skips_benched",
	"c8_burn_skips_out_and_stance_reads_all",
	"c8_bench_carried_and_dropped",
	"c8_bench_cleared_at_sanctum_entry",
	"c8_bench_survives_save",
	"c8_partial_bench_keeps_the_path",
	"c8_all_benched_forced_leave",
	"d162_forced_leave_rows_carry_health",
	"d3b1_out_mark_only_on_the_benched_echo",
	"d3b1_victory_card_adds_the_benched_echo_out_row",
	"d3b1_no_bench_no_out_key",
	"d3b1_thread_marked_read_from_the_segment",
	"d3b1_out_and_thread_marked_double_build_stable",
	"d3b5_memo_row_equals_the_bar_number",
	"d3b5_memo_equals_the_bar_at_other_scales",
	"d3b5_memo_row_changes_no_total",
	"d3b5_no_memo_without_a_loss_or_on_abandon",
	"d3b5_override_rescue_carries_the_memo",
	"d3b5_memo_survives_a_quit",
	"d3b5_rounding_difference_example",
	"d3b5_two_rescues_sum_the_bar_numbers",
	"d3b5_missing_field_and_settled_row_give_no_memo",
	"c8_all_benched_packs_match_player_leave",
	"c8_all_benched_deterministic_double_run",
	"c8_flag_off_changes_nothing",
	"c8_no_rng_in_bench_code",
	"d0e_no_bench_no_key_and_byte_equal",
	"d0e_key_on_exactly_the_benched_echo_after_abandon",
	"d0e_key_absent_after_the_bench_clears",
	"d0e_second_echo_benched_and_deterministic",
	"d0e_no_rng_in_the_party_preview_bench_code",
	"c9_guards_reset_after_return_home",
	"c9_guards_reset_on_sanctum_entry",
	"c9_stale_stop_dropped",
	"c9_replay_loss_row_base_and_paid",
	"d3a_card_number_equals_the_bar_number",
	"c9_defeat_marks_rescue_loss_row_lost",
	"d2_costs_absent_without_a_stop_and_built_only_while_pending",
	"d2_rescue_costs_equal_the_real_rescue",
	"d2_replay_costs_are_scaled_and_equal_the_real_loss",
	"d2_discount_shows_the_lower_band",
	"d2_empty_pack_shows_zero",
	"d2_abandon_costs_benched_and_thinner",
	"d2_costs_deterministic_pure_and_no_rng",
	"d2_tending_flag_follows_the_rescue",
	"d2_tending_flag_pure_and_no_rng",
	"d3c1_only_an_abandon_writes_the_mark",
	"d3c1_nothing_clears_the_mark",
	"d3c1_no_new_key_without_a_mark",
	"d3c1_mark_and_lines_survive_save_and_load_then_show",
	"d4_cell_before_the_present_cell",
	"d4_step_back_after_a_walk",
	"d4_step_back_one_cell_walk",
	"d4_step_back_stays_after_a_slip",
	"d4_step_back_stays_on_a_blocked_target",
	"d4_step_back_stays_with_a_held_popup",
	"d4_abandon_moves_nobody",
	"d4_override_steps_back",
	"d4_advance_after_the_tending_one_has_no_backward_heading",
	"d4_reload_keeps_the_cell_and_drops_the_answer",
	"d4_bond_answer_only_on_the_answer",
	"d4_answer_cost_equals_the_preview",
	"d4_answer_names_reluctant_and_bond_change",
	"d4_lines_rescue_both_genders",
	"d4_lines_abandon_both_genders",
	"d5_left_behind_line_by_cause",
	"d5_a_fallen_echo_is_out",
	"d5_last_echo_stops_without_a_friend",
	"d5_last_echo_go_back_reload_without_sanctum",
	"d5_last_echo_reload_through_sanctum",
	"d5_friend_line_only_from_a_candidate",
	"d5_scout_return_rows_carry_faction",
	"d5_last_echo_go_back_costs_as_a_normal_rescue",
	"d5_last_echo_keep_going_ends_the_path",
	"d4_lines_no_friend_and_benched_friend",
	"d4_lines_one_reluctant_echo_speaks",
	"d4_lines_reluctant_strongest_friend",
	"d4_lines_friend_is_read_before_the_answer",
	"d4_lines_turn_back",
	"d4_lines_reload_then_advance",
	"d4_lines_all_benched_writes_none",
]

const StageBondInterruptScript := preload("res://core/realms/StageBondInterrupt.gd")
const StageExploreStateScript := preload("res://core/state/flow/states/venture/FlowStageExploreState.gd")

const StagePartyStanceScript := preload("res://core/movement/StagePartyStance.gd")

const _BAND_RANK: Dictionary = { "nascent": 1, "forming": 3, "grounded": 6, "whole": 9 }


static func register(runner: CoreTestRunner) -> void:
	for name: String in _TESTS:
		runner.register_test("stage_bond_interrupt/%s" % name, Callable(StageBondInterruptTests, "_t_%s" % name))


# ── helpers ─────────────────────────────────────────────────────────────────

static func _data() -> Dictionary:
	var cs := ConfigService.new()
	cs.load_balance()
	return (cs.get_balance().get("data", {}) as Dictionary).duplicate(true)


static func _res(errs: Array) -> Dictionary:
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


static func _eq(errs: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		errs.append("%s: got %s, want %s" % [label, str(got), str(want)])


## A real Echo of the given rank, no bonds, fear and max health set.
static func _echo(data: Dictionary, idx: int, rank: int, fear: int, max_hp: int = 100, calling: String = "", traits: Array = []) -> Dictionary:
	var lg := StructuredLogger.new()
	lg.set_level("off")
	var e: Dictionary = EchoFactory.generate("stage_bond_interrupt", "echo.%d" % idx, idx, "summon",
		data.get("summoning", {}) as Dictionary, data.get("maturity_expression", {}) as Dictionary)
	e["id"] = "echo_%04d" % (idx + 1)
	EmotionService.init_echo(e, lg, 0)
	e["rank"] = rank
	e["calling"] = calling
	e["calling_origin"] = calling
	e["resilience_traits"] = traits.duplicate()
	(e["emotion"] as Dictionary)["fear_current"] = fear
	(e["stats"] as Dictionary)["max_hp"] = max_hp
	return e


static func _combat_threshold(echo: Dictionary, data: Dictionary) -> int:
	var expr: Dictionary = data["maturity_expression"]
	var actor: Dictionary = EchoActor.from_echo(echo)
	var res: Dictionary = MaturityExpressionService.derive_expression(actor, {}, expr)
	return MaturityExpressionService.refusal_threshold(str(res["expression_band"]), res["calling_behavior"] as Dictionary,
		actor.get("resilience_traits", []) as Array, false, data)


## A pair record for two Echoes at one strength.
static func _edge(a: Dictionary, b: Dictionary, strength: int) -> Dictionary:
	var ids: Array = BondService.canonical_pair(str(a["id"]), str(b["id"]))
	var edge: Dictionary = BondService.new_pair_record(str(ids[0]), str(ids[1]))
	edge["strength"] = strength
	return edge


## The bond cfg the pull reader reads, built from the shipped balance data.
static func _cfg(d: Dictionary) -> Dictionary:
	return { "pull": ((d["sanctum"] as Dictionary)["bond_pull"] as Dictionary).duplicate(true) }


static func _ctx(d: Dictionary, party: Array, bonds: Array) -> Dictionary:
	return { "party": party, "bonds": bonds, "cfg_data": d }


# ── tests ───────────────────────────────────────────────────────────────────

static func _t_config_key_and_range() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var h: Dictionary = d["stages"]["bond_interrupt"]["health"]
	_eq(errs, "base, floor, exponent, fear, high spirits", [h["base"], h["floor"], h["chance_exponent"], h["afraid_points"], h["bold_points"]], [25.0, 12.0, 2.0, 10.0, 6.0])
	_eq(errs, "low share", d["sanctum"]["health"]["low_share"], 0.35)
	_eq(errs, "every combat bias has points", PersonalityArchetype.ARCHETYPES.all(func(a: String) -> bool: return (h["by_temperament"] as Dictionary).has(PersonalityArchetype.combat_bias(a))), true)
	_eq(errs, "every Calling has points", (d["calling"]["definitions"] as Dictionary).keys().filter(func(c: String) -> bool: return not (h["by_calling"] as Dictionary).has(c)), [])
	_eq(errs, "the old burn share is gone", (d["stages"]["bond_interrupt"] as Dictionary).has("distress"), false)
	return _res(errs)


## An Echo at `health` of `max_hp` whose line has only the given parts. The birth values are the ones that add 0.
static func _worn(d: Dictionary, health: int, vector: String = "nurturer", archetype: String = "empathic", calling: String = "", max_hp: int = 100) -> Dictionary:
	var e := _echo(d, 0, 6, 0, max_hp, calling)
	e["dominant_vector"] = vector
	e["archetype_birth"] = archetype
	e["emotion"] = { "morale_current": 60, "fear_current": 0, "fear_base": 0 }
	HealthService.lose(e, max_hp - health)
	return e


## Low health alone: does she stop with this roll? One point was lost on this path.
static func _worn_stops(d: Dictionary, e: Dictionary, roll: int = 9999) -> bool:
	return bool(BondService.distress_of(e, { str(e["id"]): 1 }, d, { str(e["id"]): roll })["in_distress"])


static func _t_health_line_parts_and_clamps() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var line := func(vector: String, archetype: String, calling: String, emotion: Array) -> int:
		var e := _worn(d, 100, vector, archetype, calling)
		e["emotion"] = { "morale_current": emotion[0], "fear_current": emotion[1], "fear_base": 0 }
		return BondService.health_line(e, d)
	var calm := [60, 0]
	_eq(errs, "base", line.call("nurturer", "empathic", "", calm), 25)
	for row: Array in [["vanguard", 17], ["protector", 19], ["devoted", 20], ["pillar", 22], ["mediator", 27], ["seeker", 29], ["strategist", 31], ["opportunist", 31], ["skeptic", 33]]:
		_eq(errs, row[0], line.call(row[0], "empathic", "", calm), row[1])
	for row: Array in [["aduro", 17], ["okofor", 19], ["onyamesu", 21], ["okomfo", 29], ["sum_okwanfo", 29], ["kra_soro", 31]]:
		_eq(errs, "%s replaces the vector" % row[0], line.call("skeptic", "empathic", row[0], calm), row[1])
	for row: Array in [["valiant", 19], ["stoic", 21], ["canny", 25], ["reflective", 31]]:
		_eq(errs, row[0], line.call("nurturer", row[0], "", calm), row[1])
	_eq(errs, "cap", line.call("skeptic", "reflective", "", calm), 35)
	_eq(errs, "floor", line.call("vanguard", "valiant", "", calm), 12)
	var table: Dictionary = d["combat"]["movement"]["felt_state"]["band_lean"]
	for mood: Array in [[100, 0], [60, 40], [30, 60], [5, 95]]:
		var lean := EmotionStatusLean.lean(EmotionStatusLean.status_from(mood[0], mood[1], 0), table)
		_eq(errs, "mood %s" % str(mood), line.call("nurturer", "empathic", "", mood), clampi(roundi(25.0 + 10.0 * maxf(0.0, -lean) - 6.0 * maxf(0.0, lean)), 12, 35))
	_eq(errs, "deep fear raises it", line.call("nurturer", "empathic", "", [5, 95]) >= 34, true)
	_eq(errs, "high spirits lower it", line.call("nurturer", "empathic", "", [100, 0]), 21)
	return _res(errs)


## Line 25: at it always, at 35 percent never, between them ((35 - h) / 10)^2 of the rolls.
static func _t_health_chance_between_line_and_low() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	_eq(errs, "on the line, worst roll", _worn_stops(d, _worn(d, 25)), true)
	_eq(errs, "at 35 percent, best roll", _worn_stops(d, _worn(d, 35), 0), false)
	_eq(errs, "full health", _worn_stops(d, _worn(d, 100), 0), false)
	for row: Array in [[34, 100], [30, 2500], [26, 8100]]:
		_eq(errs, "%d: last roll that stops" % row[0], _worn_stops(d, _worn(d, row[0]), row[1] - 1), true)
		_eq(errs, "%d: first roll that does not" % row[0], _worn_stops(d, _worn(d, row[0]), row[1]), false)
	_eq(errs, "line 35 leaves no gap", [_worn_stops(d, _worn(d, 34, "skeptic", "reflective")), _worn_stops(d, _worn(d, 35, "skeptic", "reflective"), 0)], [true, false])
	_eq(errs, "line 12: a proud Echo walks on at 13", _worn_stops(d, _worn(d, 13, "vanguard", "valiant")), false)
	_eq(errs, "line 12: and stops at 12", _worn_stops(d, _worn(d, 12, "vanguard", "valiant")), true)
	_eq(errs, "no roll given: only the line stops her", BondService.distress_of(_worn(d, 26), { "echo_0001": 1 }, d)["in_distress"], false)
	return _res(errs)


static func _t_fear_below_at_above_every_band() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var i := 0
	for band: String in _BAND_RANK:
		var e: Dictionary = _echo(d, i, int(_BAND_RANK[band]), 0)
		var th: int = int(BondService.distress_of(e, {}, d)["threshold"])
		for delta: int in [-1, 0, 1]:
			(e["emotion"] as Dictionary)["fear_current"] = th + delta
			var r: Dictionary = BondService.distress_of(e, {}, d)
			_eq(errs, "%s fear %d in_distress" % [band, th + delta], r["in_distress"], delta >= 0)
			_eq(errs, "%s fear %d cause" % [band, th + delta], r["cause"], "fear" if delta >= 0 else "")
			_eq(errs, "%s fear read" % band, r["fear"], th + delta)
		i += 1
	return _res(errs)


static func _t_damage_below_at_above_share() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var r: Dictionary = BondService.distress_of(_worn(d, 20), { "echo_0001": 1 }, d)
	_eq(errs, "low health", [r["in_distress"], r["cause"], r["health_share"]], [true, "damage", 0.2])
	_eq(errs, "low, but nothing lost on this path", BondService.distress_of(_worn(d, 20), {}, d)["in_distress"], false)
	_eq(errs, "another Echo's loss", BondService.distress_of(_worn(d, 20), { "echo_9999": 99 }, d)["in_distress"], false)
	_eq(errs, "90 health, 22 left", _worn_stops(d, _worn(d, 22, "nurturer", "empathic", "", 90)), true)
	_eq(errs, "90 health, 23 left", _worn_stops(d, _worn(d, 23, "nurturer", "empathic", "", 90)), false)
	var zero: Dictionary = _echo(d, 2, 6, 0, 0)
	_eq(errs, "zero max hp", BondService.distress_of(zero, { str(zero["id"]): 5 }, d)["in_distress"], false)
	return _res(errs)


static func _t_cause_both_and_none() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var e: Dictionary = _echo(d, 0, 3, 0, 100)
	var th: int = int(BondService.distress_of(e, {}, d)["threshold"])
	(e["emotion"] as Dictionary)["fear_current"] = th
	var dmg := { str(e["id"]): 90 }
	HealthService.lose(e, 90)
	var r: Dictionary = BondService.distress_of(e, dmg, d)
	_eq(errs, "both", r["cause"], "both")
	_eq(errs, "both in_distress", r["in_distress"], true)
	_eq(errs, "health_share", r["health_share"], 0.1)
	(e["emotion"] as Dictionary)["fear_current"] = 0
	_eq(errs, "neither", BondService.distress_of(e, {}, d)["cause"], "")
	return _res(errs)


## Same inputs, same number as the combat path (derive_expression then refusal_threshold), 4 bands x callings x traits.
static func _t_same_number_as_combat() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var callings: Array = ((d["maturity_expression"] as Dictionary)["calling_behavior"] as Dictionary).keys()
	callings = callings.filter(func(k: Variant) -> bool: return not str(k).begins_with("_"))
	var i := 0
	for rank in range(1, 10):
		for calling: String in callings:
			for traits: Array in [[], ["suppress_panic_spiral"]]:
				var e: Dictionary = _echo(d, i, rank, 0, 100, calling, traits)
				i += 1
				var got: int = int(BondService.distress_of(e, {}, d)["threshold"])
				var want: int = _combat_threshold(e, d)
				if got != want:
					errs.append("rank %d %s %s: got %d, combat %d" % [rank, calling, str(traits), got, want])
	return _res(errs)


static func _t_nascent_echo() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var base: int = int((((d["maturity_expression"] as Dictionary)["refusal_thresholds_by_band"]) as Dictionary)["nascent"])
	var e: Dictionary = _echo(d, 0, 1, 0, 100, "", ["suppress_panic_spiral"])
	var plain: Dictionary = _echo(d, 1, 1, 0, 100, "", [])
	_eq(errs, "trait adds 0 at nascent", BondService.distress_of(e, {}, d)["threshold"], BondService.distress_of(plain, {}, d)["threshold"])
	var off: int = int(((d["maturity_expression"] as Dictionary)["calling_behavior"] as Dictionary).get("uncalled", {}).get("absolute_fear_offset", 0))
	_eq(errs, "nascent base plus uncalled offset", BondService.distress_of(plain, {}, d)["threshold"], clampi(base + off, 0, 100))
	return _res(errs)


static func _t_calling_offset_and_trait() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var cb: Dictionary = (d["maturity_expression"] as Dictionary)["calling_behavior"]
	var base: int = int((((d["maturity_expression"] as Dictionary)["refusal_thresholds_by_band"]) as Dictionary)["grounded"])
	for calling: String in ["aduro", "sum_okwanfo", "okomfo"]:
		var off: int = int((cb[calling] as Dictionary)["absolute_fear_offset"])
		var e: Dictionary = _echo(d, 0, 6, 0, 100, calling)
		_eq(errs, calling + " offset", BondService.distress_of(e, {}, d)["threshold"], clampi(base + off, 0, 100))
		var steady: Dictionary = _echo(d, 1, 6, 0, 100, calling, ["suppress_panic_spiral"])
		_eq(errs, calling + " steadied", BondService.distress_of(steady, {}, d)["threshold"], mini(clampi(base + off, 0, 100) + 5, 100))
	return _res(errs)


static func _t_share_config_is_read_and_clamped() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var h: Dictionary = d["stages"]["bond_interrupt"]["health"]
	h["base"] = 30.0
	_eq(errs, "base is read", BondService.health_line(_worn(d, 20), d), 30)
	h["floor"] = 33.0
	_eq(errs, "floor is read", BondService.health_line(_worn(d, 20), d), 33)
	h["floor"] = 12.0
	h["base"] = 25.0
	d["sanctum"]["health"]["low_share"] = 0.20
	_eq(errs, "low_share caps the line", BondService.health_line(_worn(d, 20), d), 20)
	d["sanctum"]["health"]["low_share"] = 0.35
	h["chance_exponent"] = 1.0
	_eq(errs, "exponent 1 at 30: half", [_worn_stops(d, _worn(d, 30), 4999), _worn_stops(d, _worn(d, 30), 5000)], [true, false])
	(d["stages"] as Dictionary).erase("bond_interrupt")
	_eq(errs, "missing block reads 25", BondService.health_line(_worn(d, 20, "skeptic", "valiant"), d), 25)
	return _res(errs)


static func _t_party_scan_order_and_small_parties() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var a: Dictionary = _echo(d, 0, 6, 0)
	var b: Dictionary = _echo(d, 1, 6, 99)
	var c: Dictionary = _echo(d, 2, 6, 0)
	var e2: Dictionary = _echo(d, 3, 6, 0)
	var dmg := { str(c["id"]): 90, str(e2["id"]): 90 }
	HealthService.lose(c, 90)
	HealthService.lose(e2, 90)
	_eq(errs, "party order", BondService.distressed_ids([a, b, c, e2], dmg, d), [b["id"], c["id"], e2["id"]])
	_eq(errs, "reversed party order", BondService.distressed_ids([e2, c, b, a], dmg, d), [e2["id"], c["id"], b["id"]])
	_eq(errs, "none distressed", BondService.distressed_ids([a, c], {}, d), [])
	_eq(errs, "empty party", BondService.distressed_ids([], dmg, d), [])
	_eq(errs, "one Echo, distressed", BondService.distressed_ids([b], dmg, d), [])
	return _res(errs)


## The scan takes no bonds argument, and the reader's source names no bond query that walks pairs.
static func _t_reader_has_no_pair_walk() -> Dictionary:
	var errs: Array = []
	var src: String = FileAccess.get_file_as_string("res://core/sanctum/BondService.gd")
	var from: int = src.find("static func distress_of(")
	var to: int = src.find("# Resolve face:")
	if from < 0 or to < from:
		return { "ok": false, "error": "reader source not found" }
	var body: String = src.substr(from, to - from)
	for banned: String in ["web(", "near(", "rival_count(", "support_and_density", "entries_for(", "pairs_in_party(", "get_bonds_for_actor(", "get_edge(", "bonds"]:
		if body.contains(banned):
			errs.append("reader source contains " + banned)
	var d: Dictionary = _data()
	var party: Array = [_echo(d, 0, 6, 99), _echo(d, 1, 6, 0)]
	for e: Dictionary in party:
		_eq(errs, "fixture carries no bonds", e.has("bonds"), false)
	_eq(errs, "scan works with no bonds anywhere", BondService.distressed_ids(party, {}, d), [party[0]["id"]])
	return _res(errs)


static func _t_deterministic_and_pure() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var party: Array = [_echo(d, 0, 3, 90), _echo(d, 1, 6, 0), _echo(d, 2, 9, 0)]
	var dmg := { str(party[1]["id"]): 90 }
	HealthService.lose(party[1], 90)
	var before: String = JSON.stringify([party, dmg, d])
	var first: Variant = [BondService.distressed_ids(party, dmg, d), BondService.distress_of(party[0], dmg, d), BondService.distress_of(party[1], dmg, d)]
	var second: Variant = [BondService.distressed_ids(party, dmg, d), BondService.distress_of(party[0], dmg, d), BondService.distress_of(party[1], dmg, d)]
	_eq(errs, "double run", JSON.stringify(first), JSON.stringify(second))
	_eq(errs, "inputs unchanged", JSON.stringify([party, dmg, d]), before)
	return _res(errs)



static func _t_pull_config_and_lean_dial() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var pull: Dictionary = (d["sanctum"] as Dictionary)["bond_pull"]
	var w: Dictionary = pull["weights"]
	_eq(errs, "weights sum to 1.0", is_equal_approx(float(w["bond"]) + float(w["lean"]) + float(w["emotion"]) + float(w["judgment"]), 1.0), true)
	_eq(errs, "weights", [w["bond"], w["lean"], w["emotion"], w["judgment"]], [0.45, 0.20, 0.15, 0.20])
	_eq(errs, "edges", [pull["band_weak_below"], pull["band_strong_from"]], [0.40, 0.70])
	_eq(errs, "override ceiling and reluctance", [int(pull["override_max_per_echo"]), int(pull["reluctant_strength_below"])], [1, 15])
	var stance: Dictionary = (d["stages"] as Dictionary)["party_stance"]
	var rw: Dictionary = (stance["leans"] as Dictionary)["rescue_willingness"]
	_eq(errs, "lean dial", [rw["calling_anchor"], rw["calling_sight"], rw["calling_edge"], rw["morale"]], [1.0, 0.5, -0.5, 0.25])
	_eq(errs, "dial bound", (stance["bounds"] as Dictionary)["rescue_willingness"], 1.0)
	_eq(errs, "not a stance dial", StagePartyStanceScript.DIALS.has("rescue_willingness"), false)
	var cs := ConfigService.new()
	cs.load_balance()
	_eq(errs, "bond cfg carries the block", (ConfigService.get_bond_cfg(cs)["pull"] as Dictionary)["weights"], w)
	return _res(errs)


## Inputs are stated per example: the p1-numbers rows give the pair strength only, so the other terms are chosen to match its totals.
static func _t_pull_worked_examples() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = _cfg(_data())
	var rows: Array = [
		["S1 friend 35", { "bond": 0.35, "lean": 0.50, "emotion": 0.50, "judgment": 0.1875 }, 0.37, "weak"],
		["S6 friend 70", { "bond": 0.70, "lean": 0.75, "emotion": 0.50, "judgment": 0.60 }, 0.66, "medium"],
		["S9 friend 95", { "bond": 0.95, "lean": 1.00, "emotion": 0.85, "judgment": 0.65 }, 0.885, "strong"],
	]
	for row: Array in rows:
		var got: float = BondService.pull_from_parts(row[1] as Dictionary, cfg)
		if absf(got - float(row[2])) > 0.0005:
			errs.append("%s: pull %s, want %s" % [row[0], str(got), str(row[2])])
		_eq(errs, str(row[0]) + " band", BondService.pull_band(got, cfg), row[3])
	return _res(errs)


## Real Echoes, real lean table. Morale is set to 50 (grounded, emotion term 0.5). Measured pulls: about 0.33, 0.61, 0.74.
static func _t_pull_real_echoes() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var cfg: Dictionary = _cfg(d)
	var rows: Array = [[1, "", 35, "weak"], [6, "okofor", 70, "medium"], [9, "okofor", 95, "strong"]]
	for row: Array in rows:
		var a: Dictionary = _echo(d, 0, int(row[0]), 0, 100, str(row[1]))
		var b: Dictionary = _echo(d, 1, 6, 0)
		(a["emotion"] as Dictionary)["morale_current"] = 50
		var r: Dictionary = BondService.pull_of(str(a["id"]), str(b["id"]), _ctx(d, [a, b], [_edge(a, b, int(row[2]))]), cfg)
		_eq(errs, "rank %d band" % int(row[0]), r["band"], row[3])
		_eq(errs, "rank %d reluctant" % int(row[0]), r["reluctant"], false)
		_eq(errs, "rank %d strength" % int(row[0]), r["strength"], row[2])
		_eq(errs, "rank %d bond term" % int(row[0]), is_equal_approx(float(r["parts"]["bond"]), float(row[2]) / 100.0), true)
	var anchor: Dictionary = _echo(d, 0, 6, 0, 100, "okofor")
	var sight: Dictionary = _echo(d, 1, 6, 0, 100, "okomfo")
	var edge: Dictionary = _echo(d, 2, 6, 0, 100, "aduro")
	var friend: Dictionary = _echo(d, 3, 6, 0)
	var party: Array = [anchor, sight, edge, friend]
	var bonds: Array = [_edge(anchor, friend, 70), _edge(sight, friend, 70), _edge(edge, friend, 70)]
	var rows2: Array = BondService.pulls_for(str(friend["id"]), party, _ctx(d, party, bonds), cfg)
	var lean: Array = []
	for r: Dictionary in rows2:
		lean.append(float((r["parts"] as Dictionary)["lean"]))
	_eq(errs, "anchor leans above sight above edge", lean[0] > lean[1] and lean[1] > lean[2], true)
	return _res(errs)


static func _t_pull_reluctance() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var cfg: Dictionary = _cfg(d)
	var a: Dictionary = _echo(d, 0, 6, 0)
	var b: Dictionary = _echo(d, 1, 6, 0)
	var rows: Array = [[-60, true, 0.0], [-30, true, 0.0], [0, true, 0.0], [14, true, 0.0], [15, false, 0.0], [29, false, 0.0], [30, false, 0.30], [95, false, 0.95]]
	for row: Array in rows:
		var r: Dictionary = BondService.pull_of(str(a["id"]), str(b["id"]), _ctx(d, [a, b], [_edge(a, b, int(row[0]))]), cfg)
		_eq(errs, "strength %d reluctant" % int(row[0]), r["reluctant"], row[1])
		_eq(errs, "strength %d bond term" % int(row[0]), is_equal_approx(float(r["parts"]["bond"]), float(row[2])), true)
	_eq(errs, "no pair at all", BondService.pull_of(str(a["id"]), str(b["id"]), _ctx(d, [a, b], []), cfg)["reluctant"], true)
	var th: int = int(BondService.distress_of(a, {}, d)["threshold"])
	var edge: Array = [_edge(a, b, 95)]
	for delta: int in [-1, 0, 1]:
		(a["emotion"] as Dictionary)["fear_current"] = th + delta
		_eq(errs, "own fear %+d vs refusal level" % delta, BondService.pull_of(str(a["id"]), str(b["id"]), _ctx(d, [a, b], edge), cfg)["reluctant"], delta >= 0)
	(a["emotion"] as Dictionary)["fear_current"] = 0
	(b["emotion"] as Dictionary)["fear_current"] = 100
	_eq(errs, "the rescued Echo's fear does not make the rescuer reluctant", BondService.pull_of(str(a["id"]), str(b["id"]), _ctx(d, [a, b], edge), cfg)["reluctant"], false)
	_eq(errs, "unknown rescuer", [BondService.pull_of("echo_9999", str(b["id"]), _ctx(d, [a, b], edge), cfg)["pull"], BondService.pull_of("echo_9999", str(b["id"]), _ctx(d, [a, b], edge), cfg)["reluctant"]], [0.0, true])
	return _res(errs)


static func _t_pull_band_edges() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = _cfg(_data())
	var rows: Array = [[0.0, "weak"], [0.39, "weak"], [0.3999999, "medium"], [0.40, "medium"], [0.45 * 0.5 + 0.15 * 1.0 + 0.20 * 0.125, "medium"], [0.69, "medium"], [0.70, "strong"], [0.45 * 1.0 + 0.2 * 1.0 + 0.15 * 0.5 + 0.2 * 0.375, "strong"], [1.0, "strong"]]
	for row: Array in rows:
		_eq(errs, "pull %s" % str(row[0]), BondService.pull_band(float(row[0]), cfg), row[1])
	var moved: Dictionary = { "pull": { "band_weak_below": 0.10, "band_strong_from": 0.99 } }
	_eq(errs, "weak floor 0.25", BondService.pull_band(0.24, moved), "weak")
	_eq(errs, "weak floor, 0.25 is medium", BondService.pull_band(0.25, moved), "medium")
	_eq(errs, "strong cap 0.90", BondService.pull_band(0.90, moved), "strong")
	var crowded: Dictionary = { "pull": { "band_weak_below": 0.55, "band_strong_from": 0.55 } }
	_eq(errs, "strong stays 0.10 above weak", [BondService.pull_band(0.64, crowded), BondService.pull_band(0.65, crowded)], ["medium", "strong"])
	_eq(errs, "empty cfg reads the defaults", [BondService.pull_band(0.39, {}), BondService.pull_band(0.40, {}), BondService.pull_band(0.70, {})], ["weak", "medium", "strong"])
	return _res(errs)


## A bonded pair lifts the combat Judgment; the pull reads Judgment with no bonds, so the bond enters once.
static func _t_pull_no_double_count() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var cfg: Dictionary = _cfg(d)
	var a: Dictionary = _echo(d, 0, 6, 0, 100, "okofor")
	var b: Dictionary = _echo(d, 1, 6, 0)
	var actor: Dictionary = EchoActor.from_echo(a)
	var living: Dictionary = { str(a["id"]): true, str(b["id"]): true }
	var strong: Array = [_edge(a, b, 95)]
	var with_bond: float = float(StagePartyStanceScript.read_echo(actor, strong, living, d)["width"])
	var without: float = float(StagePartyStanceScript.read_echo(actor, [], living, d)["width"])
	_eq(errs, "a bonded pair lifts stage Judgment", with_bond > without, true)
	var weak_pair: float = float(BondService.pull_of(str(a["id"]), str(b["id"]), _ctx(d, [a, b], [_edge(a, b, 5)]), cfg)["parts"]["judgment"])
	var strong_pair: float = float(BondService.pull_of(str(a["id"]), str(b["id"]), _ctx(d, [a, b], strong), cfg)["parts"]["judgment"])
	_eq(errs, "pull Judgment equals Judgment with no bonds", [weak_pair, strong_pair], [without, without])
	var other: Dictionary = _echo(d, 2, 6, 0)
	var crowd: Array = [_edge(a, other, 95), _edge(a, b, 95)]
	_eq(errs, "other bonds do not reach the pull Judgment", BondService.pull_of(str(a["id"]), str(b["id"]), _ctx(d, [a, b, other], crowd), cfg)["parts"]["judgment"], without)
	return _res(errs)


static func _t_pulls_for_order_and_scope() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var cfg: Dictionary = _cfg(d)
	var p: Array = [_echo(d, 0, 6, 0, 100, "okofor"), _echo(d, 1, 3, 0), _echo(d, 2, 9, 0, 100, "okomfo"), _echo(d, 3, 6, 0)]
	var ids: Array = []
	for e: Dictionary in p:
		ids.append(str(e["id"]))
	var bonds: Array = [_edge(p[0], p[2], 80), _edge(p[1], p[2], -40), _edge(p[0], p[1], 90), _edge(p[1], p[3], -90)]
	var rows: Array = BondService.pulls_for(ids[2], p, _ctx(d, p, bonds), cfg)
	var got: Array = []
	for r: Dictionary in rows:
		got.append(r["rescuer_id"])
		_eq(errs, "rescued id", r["rescued_id"], ids[2])
	_eq(errs, "party order, rescued Echo left out", got, [ids[0], ids[1], ids[3]])
	_eq(errs, "reversed party", BondService.pulls_for(ids[2], [p[3], p[2], p[1], p[0]], _ctx(d, p, bonds), cfg).map(func(r: Dictionary) -> String: return str(r["rescuer_id"])), [ids[3], ids[1], ids[0]])
	_eq(errs, "friend, rival, none", [rows[0]["parts"]["bond"], rows[1]["parts"]["bond"], rows[2]["parts"]["bond"]], [0.8, 0.0, 0.0])
	_eq(errs, "reluctant per rescuer", [rows[0]["reluctant"], rows[1]["reluctant"], rows[2]["reluctant"]], [false, true, true])
	var other_pairs: Array = [_edge(p[0], p[2], 80), _edge(p[1], p[2], -40), _edge(p[0], p[1], -90), _edge(p[1], p[3], 90), _edge(p[0], p[3], 70)]
	_eq(errs, "pairs without the rescued Echo change nothing", JSON.stringify(BondService.pulls_for(ids[2], p, _ctx(d, p, other_pairs), cfg)), JSON.stringify(rows))
	_eq(errs, "one Echo alone", BondService.pulls_for(ids[0], [p[0]], _ctx(d, p, bonds), cfg), [])
	var one: Dictionary = BondService.pull_of(ids[0], ids[2], _ctx(d, p, bonds), cfg)
	_eq(errs, "pull_of equals the pulls_for row", JSON.stringify(one), JSON.stringify(rows[0]))
	return _res(errs)


static func _t_pull_reader_has_no_pair_walk() -> Dictionary:
	var errs: Array = []
	var src: String = FileAccess.get_file_as_string("res://core/sanctum/BondService.gd")
	var from: int = src.find("static func pull_of(")
	var to: int = src.find("## Distress on the path")
	if from < 0 or to < from:
		return { "ok": false, "error": "pull reader source not found" }
	var body: String = src.substr(from, to - from)
	for fn: String in ["static func pulls_for(", "static func strongest_distress(", "static func _pull_from_echo("]:
		if not body.contains(fn):
			errs.append("source lacks " + fn)
	for banned: String in ["web(", "near(", "rival_count(", "pairs_in_party(", "support_and_density", "entries_for(", "get_bonds_for_actor(", "randf", "randi", "Time."]:
		if body.contains(banned):
			errs.append("pull reader source contains " + banned)
	return _res(errs)


static func _t_strongest_distress_tie_rules() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var cfg: Dictionary = _cfg(d)
	var p: Array = [_echo(d, 0, 6, 0), _echo(d, 1, 6, 0), _echo(d, 2, 6, 0), _echo(d, 3, 6, 0)]
	var ids: Array = []
	for e: Dictionary in p:
		ids.append(str(e["id"]))
	var pick := func(who: Array, lost: Dictionary) -> String:
		for e: Dictionary in p:
			HealthService.restore_full(e)
			HealthService.lose(e, int(lost.get(str(e["id"]), 0)))
		return BondService.strongest_distress(who, p, _ctx(d, p, []), cfg)
	var th: int = int(BondService.distress_of(p[0], {}, d)["threshold"])
	_eq(errs, "none distressed", pick.call([], {}), "")
	_eq(errs, "one distressed", pick.call([ids[2]], { ids[2]: 30 }), ids[2])
	_eq(errs, "lowest health wins", pick.call([ids[0], ids[1], ids[3]], { ids[0]: 30, ids[1]: 60, ids[3]: 45 }), ids[1])
	_eq(errs, "health beats fear", pick.call([ids[0], ids[1]], { ids[0]: 25, ids[1]: 40 }), ids[1])
	(p[3]["emotion"] as Dictionary)["fear_current"] = th
	(p[2]["emotion"] as Dictionary)["fear_current"] = th
	_eq(errs, "equal share: fear at the refusal level wins", pick.call([ids[0], ids[1], ids[3]], { ids[0]: 30, ids[1]: 30, ids[3]: 30 }), ids[3])
	_eq(errs, "equal share, equal fear: lowest id", pick.call([ids[3], ids[2]], { ids[3]: 30, ids[2]: 30 }), ids[2])
	_eq(errs, "no damage anywhere: fear first, then lowest id", pick.call([ids[3], ids[2], ids[0]], {}), ids[2])
	_eq(errs, "no damage, no fear: lowest id", pick.call([ids[1], ids[0]], {}), ids[0])
	pick.call([], { ids[0]: 30, ids[1]: 30 })
	_eq(errs, "list order does not matter", BondService.strongest_distress([ids[0], ids[1]], p, _ctx(d, p, []), cfg), BondService.strongest_distress([ids[1], ids[0]], [p[1], p[0]], _ctx(d, p, []), cfg))
	_eq(errs, "an id outside the party", pick.call(["echo_9999"], {}), "")
	return _res(errs)


static func _t_pull_deterministic_and_pure() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var cfg: Dictionary = _cfg(d)
	var p: Array = [_echo(d, 0, 3, 90, 100, "aduro"), _echo(d, 1, 6, 0, 100, "okofor"), _echo(d, 2, 9, 0)]
	var bonds: Array = [_edge(p[0], p[2], 60), _edge(p[1], p[2], 95)]
	HealthService.lose(p[2], 40)
	var ctx: Dictionary = _ctx(d, p, bonds)
	var before: String = JSON.stringify([p, ctx, cfg])
	var ids: Array = [str(p[0]["id"]), str(p[2]["id"])]
	var first: String = JSON.stringify([BondService.pulls_for(ids[1], p, ctx, cfg), BondService.pull_of(ids[0], ids[1], ctx, cfg), BondService.strongest_distress(ids, p, ctx, cfg)])
	var second: String = JSON.stringify([BondService.pulls_for(ids[1], p, ctx, cfg), BondService.pull_of(ids[0], ids[1], ctx, cfg), BondService.strongest_distress(ids, p, ctx, cfg)])
	_eq(errs, "double run", first, second)
	_eq(errs, "inputs unchanged", JSON.stringify([p, ctx, cfg]), before)
	return _res(errs)


# ── C3: the bond stop on the path (D-12, D-26, D-42, D-43) ───────────────────
# Real EchoFactory Echoes, real bond records, the shipped balance with `enabled` switched on in the runtime's own config copy.

## A party of `n` rank-6 Echoes on an open 30x11 board from (0,5). `bonds` holds [i, j, strength] rows; `damage` maps index to stage damage.
static func _rt(n: int, bonds: Array, damage: Dictionary, enabled: bool = true, terrain: Dictionary = {}, sits: Array = [],
		entry: Dictionary = { "col": 0, "row": 5 }, directive: String = "directive.scout_carefully") -> FlowRuntime:
	var runtime := TraversalModelTests._make_runtime(directive)
	if runtime.flow_ctx.config_service == null:
		runtime.flow_ctx.config_service = runtime.config_service
	var d: Dictionary = _data()
	var party: Array = []
	var ids: Array = []
	for i in n:
		var e: Dictionary = _echo(d, i, 6, 0, 100)
		(e["emotion"] as Dictionary)["morale_current"] = 60
		party.append(e)
		ids.append(str(e["id"]))
	var edges: Array = []
	for b: Array in bonds:
		edges.append(_edge(party[int(b[0])], party[int(b[1])], int(b[2])))
	runtime.flow_ctx.save_data["sanctum"] = { "roster": party, "active_party_ids": ids, "bonds": edges }
	TraversalModelTests._inject_stage_with_terrain(runtime, terrain if not terrain.is_empty() else TraversalModelTests._full_rect_terrain(30, 11),
		sits, entry, 900, 0)
	for k in damage:
		_set_lost(runtime, int(k), int(damage[k]))
	(runtime.config_service._balance["data"]["stages"]["bond_interrupt"] as Dictionary)["enabled"] = enabled
	return runtime


## Party Echo `i` has lost `points` health on this path (no path start is stored in this fixture, so it counts from full).
static func _set_lost(runtime: FlowRuntime, i: int, points: int) -> void:
	var echo: Dictionary = runtime.flow_ctx.save_data["sanctum"]["roster"][i]
	HealthService.restore_full(echo)
	HealthService.lose(echo, points)


static func _lost(runtime: FlowRuntime, i: int) -> int:
	return HealthService.missing_of(runtime.flow_ctx.save_data["sanctum"]["roster"][i])


static func _map(runtime: FlowRuntime) -> Dictionary:
	return runtime.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]


static func _id(runtime: FlowRuntime, i: int) -> String:
	return str(runtime.flow_ctx.save_data["sanctum"]["active_party_ids"][i])


static func _adv(runtime: FlowRuntime, t: int = 0) -> String:
	return TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, t)


static func _pending(runtime: FlowRuntime) -> Dictionary:
	return _map(runtime).get(StageBondInterruptScript.PENDING_KEY, {})


static func _set_fear_at_refusal(runtime: FlowRuntime, i: int) -> void:
	var e: Dictionary = runtime.flow_ctx.save_data["sanctum"]["roster"][i]
	(e["emotion"] as Dictionary)["fear_current"] = int(BondService.distress_of(e, {}, _data())["threshold"])


static func _t_stop_config_keys() -> Dictionary:
	var errs: Array = []
	var bi: Dictionary = (_data()["stages"] as Dictionary)["bond_interrupt"]
	_eq(errs, "enabled ships true (D5)", bi["enabled"], true)
	_eq(errs, "cooldown_advances", int(bi["cooldown_advances"]), 3)
	var cs := ConfigService.new()
	cs.load_balance()
	_eq(errs, "getter", ConfigService.get_stage_bond_interrupt_cfg(cs)["cooldown_advances"], bi["cooldown_advances"])
	return _res(errs)


static func _t_stop_fires_with_friend_bond() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [[0, 1, 50], [0, 2, -50]], { 0: 90 })
	_eq(errs, "verdict", _adv(rt), "advanced")
	var em := _map(rt)
	var p := _pending(rt)
	_eq(errs, "echo", p.get("echo_id", ""), _id(rt, 0))
	_eq(errs, "cause", p.get("cause", ""), "damage")
	var cands: Array = p.get("candidates", [])
	_eq(errs, "candidates in party order", cands.map(func(c: Dictionary) -> String: return str(c["echo_id"])), [_id(rt, 1), _id(rt, 2)])
	_eq(errs, "rival is reluctant, friend is not", cands.map(func(c: Dictionary) -> bool: return bool(c["reluctant"])), [false, true])
	_eq(errs, "bands are pull bands", cands.all(func(c: Dictionary) -> bool: return str(c["band"]) in ["weak", "medium", "strong"]), true)
	_eq(errs, "cell", [p.get("col"), p.get("row")], [int(em["party_pos"]["col"]), int(em["party_pos"]["row"])])
	_eq(errs, "turn", p.get("turn"), int(em["turn_count"]))
	_eq(errs, "guard", (em["stop_events_seen"] as Dictionary).has("party:" + _id(rt, 0)), true)
	_eq(errs, "stop kind", em["last_stop"]["kind"], "held_up")
	_eq(errs, "stop echo", em["last_stop"]["echo_id"], _id(rt, 0))
	_eq(errs, "cause party", em["travel_why"]["cause"], "party")
	_eq(errs, "the walk still happened", (em["last_traveled_path"] as Array).size() > 0, true)
	return _res(errs)


## Unbonded, rival-only and neutral-only frightened Echoes make no stop and write no bond key.
static func _t_no_stop_unbonded_rival_or_neutral() -> Dictionary:
	var errs: Array = []
	for row: Array in [["unbonded", []], ["rival", [[0, 1, -50]]], ["neutral", [[0, 1, 20]]], ["friend of another Echo only", [[1, 2, 80]]]]:
		var rt := _rt(3, row[1], {})
		_set_fear_at_refusal(rt, 0)
		_adv(rt)
		var em := _map(rt)
		_eq(errs, "%s: no pending" % row[0], em.has(StageBondInterruptScript.PENDING_KEY), false)
		_eq(errs, "%s: no guard" % row[0], (em["stop_events_seen"] as Dictionary).has("party:" + _id(rt, 0)), false)
		_eq(errs, "%s: cause not party" % row[0], em["travel_why"]["cause"] != "party", true)
	return _res(errs)


## V2-PROG-017 D-18: low health stops the party without a friend, and then nobody helps. Keep going still has its witnesses (D-17).
static func _t_health_stop_needs_no_friend() -> Dictionary:
	var errs: Array = []
	for row: Array in [["unbonded", []], ["rival", [[0, 1, -50]]], ["neutral", [[0, 1, 20]]], ["friend of another Echo only", [[1, 2, 80]]]]:
		var rt := _rt(3, row[1], { 0: 90 })
		_adv(rt)
		_eq(errs, "%s: she stops" % row[0], [_pending(rt).get("echo_id"), _pending(rt).get("cause"), _pending(rt).get("no_helper")], [_id(rt, 0), "damage", true])
		rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
		var before := JSON.stringify(rt.flow_ctx.save_data["sanctum"]["bonds"])
		_eq(errs, "%s: she speaks alone" % row[0], _spoken(rt, "rescue"), [_line(rt, 0, "I need to rest.")])
		_eq(errs, "%s: no bond moves" % row[0], JSON.stringify(rt.flow_ctx.save_data["sanctum"]["bonds"]), before)
		var stay := _rt(3, row[1], { 0: 90 })
		_adv(stay)
		stay.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(stay.flow_ctx, 1)
		var info: Dictionary = _answer_info(stay, "abandon")["info"]
		_eq(errs, "%s: nobody acts against Keep going" % row[0], info.has("override"), false)
		_eq(errs, "%s: two saw her stay behind" % row[0], (info["others"] as Array).size(), 2)
	var friend := _rt(3, [[0, 1, 50]], { 0: 90 })
	_adv(friend)
	_eq(errs, "with a friend there is help", _pending(friend).has("no_helper"), false)
	return _res(errs)


## D-31: the only friend fell and a third Echo is there. The friend still counts, so the third helps, reluctantly, at a cost.
static func _t_an_out_friend_still_counts() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [[0, 1, 50]], { 0: 90 })
	var friend: Dictionary = rt.flow_ctx.save_data["sanctum"]["roster"][1]
	HealthService.apply_fall(friend, ConfigService.get_health_cfg(rt.config_service))
	_adv(rt)
	var p := _pending(rt)
	_eq(errs, "she stops with help", [p.get("echo_id"), p.has("no_helper")], [_id(rt, 0), false])
	_eq(errs, "the third helps, reluctant", (p.get("candidates", []) as Array).map(func(c: Dictionary) -> Array: return [c["echo_id"], c["reluctant"]]),
		[[_id(rt, 2), true]])
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	var before := JSON.stringify(rt.flow_ctx.save_data["sanctum"]["bonds"])
	var lines := _spoken(rt, "rescue")
	_eq(errs, "the reluctant line", lines.has(_line(rt, 2, _said("reluctant"))), true)
	_eq(errs, "the bond pays", JSON.stringify(rt.flow_ctx.save_data["sanctum"]["bonds"]) != before, true)
	return _res(errs)


static func _t_health_stop_only_after_a_new_loss() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [], { 0: 90 })
	HealthService.depart(rt.flow_ctx.save_data, "next", {}, 0)
	_adv(rt)
	_eq(errs, "sent out hurt: she walks", _pending(rt), {})
	HealthService.lose(rt.flow_ctx.save_data["sanctum"]["roster"][0], 1)
	_adv(rt, 1)
	_eq(errs, "one more point: she stops", _pending(rt).get("echo_id"), _id(rt, 0))
	return _res(errs)


## Twelve Echoes between their line and 35 percent: some stop and some do not, each the same way after a save and a load.
static func _t_health_roll_is_seeded_and_survives_a_reload() -> Dictionary:
	var errs: Array = []
	var losses: Dictionary = {}
	for i in 12:
		losses["echo_%04d" % i] = 1
	var rolls := HealthService.stop_rolls(losses, 77, "stage.01")
	_eq(errs, "same seed, same rolls", HealthService.stop_rolls(losses, 77, "stage.01"), rolls)
	_eq(errs, "another stage, other rolls", HealthService.stop_rolls(losses, 77, "stage.02") == rolls, false)
	_eq(errs, "another Realm, other rolls", HealthService.stop_rolls(losses, 78, "stage.01") == rolls, false)
	_eq(errs, "0 to 9999", rolls.values().all(func(r: int) -> bool: return r >= 0 and r < 10000), true)
	var stopped := 0
	for i in 12:
		var rt := _rt(2, [], {})
		var e: Dictionary = rt.flow_ctx.save_data["sanctum"]["roster"][0]
		e["id"] = "echo_r%02d" % i
		rt.flow_ctx.save_data["sanctum"]["active_party_ids"][0] = e["id"]
		e["dominant_vector"] = "nurturer"
		e["archetype_birth"] = "empathic"
		_set_lost(rt, 0, 72)
		var loaded := _rt(2, [], {})
		loaded.flow_ctx.save_data = JSON.parse_string(JSON.stringify(rt.flow_ctx.save_data))
		_adv(rt)
		_adv(loaded)
		_eq(errs, "Echo %d after a reload" % i, _pending(loaded).is_empty(), _pending(rt).is_empty())
		if not _pending(rt).is_empty():
			stopped += 1
	_eq(errs, "some stop, some walk on (%d of 12)" % stopped, stopped > 0 and stopped < 12, true)
	return _res(errs)


static func _t_no_stop_when_disabled() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 90]], { 0: 90, 1: 90 }, false)
	_set_fear_at_refusal(rt, 0)
	_adv(rt)
	_eq(errs, "no pending", _map(rt).has(StageBondInterruptScript.PENDING_KEY), false)
	_eq(errs, "no guard", JSON.stringify(_map(rt)["stop_events_seen"]), "{}")
	return _res(errs)


## With no distress, switching the stop on changes no saved byte and no snapshot byte (bonds are real friend pairs).
static func _t_no_distress_changes_nothing() -> Dictionary:
	var errs: Array = []
	var out: Array = []
	for enabled: bool in [false, true]:
		var rt := _rt(3, [[0, 1, 90], [1, 2, 60]], { 0: 10 }, enabled)
		var r: Array = []
		for t in 3:
			r.append(_adv(rt, t))
		var snap := StageExploreSnapshotBuilder.build(rt.flow_ctx, 7)
		r.append(JSON.stringify(rt.flow_ctx.save_data))
		r.append(JSON.stringify(snap))
		_eq(errs, "no bond_interrupt key", (snap["data"] as Dictionary).has("bond_interrupt"), false)
		_eq(errs, "no saved bond keys", _map(rt).has(StageBondInterruptScript.PENDING_KEY) or _map(rt).has(StageBondInterruptScript.COOLDOWN_KEY), false)
		out.append(r)
	_eq(errs, "on equals off", JSON.stringify(out[1]) == JSON.stringify(out[0]), true)
	return _res(errs)


static func _t_two_distresses_fold_to_strongest() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [[0, 2, 50], [1, 2, 50]], { 0: 90, 1: 95 })
	_adv(rt)
	_eq(errs, "bigger share wins", _pending(rt).get("echo_id", ""), _id(rt, 1))
	_eq(errs, "one guard only", (_map(rt)["stop_events_seen"] as Dictionary).keys().filter(func(k: String) -> bool: return k.begins_with("party:")).size(), 1)
	var rt2 := _rt(3, [[0, 2, 50]], { 0: 90, 1: 95 })
	_adv(rt2)
	_eq(errs, "low health needs no friend", _pending(rt2).get("echo_id", ""), _id(rt2, 1))
	var rt3 := _rt(3, [[0, 2, 50]], { 0: 90 })
	_set_fear_at_refusal(rt3, 1)
	HealthService.lose(rt3.flow_ctx.save_data["sanctum"]["roster"][1], 60)
	HealthService.depart(rt3.flow_ctx.save_data, "p", {}, 0)
	HealthService.lose(rt3.flow_ctx.save_data["sanctum"]["roster"][0], 1)
	_adv(rt3)
	_eq(errs, "a frightened Echo without a friend hides nobody", _pending(rt3).get("echo_id", ""), _id(rt3, 0))
	return _res(errs)


## Runs walking Advances with the stop ended at once each time. Returns the echo id per Advance ("" = no stop).
static func _walk_and_finish(rt: FlowRuntime, n: int) -> Array:
	var fired: Array = []
	for t in n:
		_adv(rt, t)
		var p := _pending(rt)
		fired.append(str(p.get("echo_id", "")))
		if not p.is_empty():
			StageBondInterruptScript.finish(_map(rt), rt.config_service)
	return fired


static func _t_guard_one_stop_per_echo_per_path() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], { 0: 90 })
	var fired := _walk_and_finish(rt, 6)
	_eq(errs, "one stop in six Advances", fired, [_id(rt, 0), "", "", "", "", ""])
	_set_lost(rt, 1, 90)
	_eq(errs, "another Echo may still stop", _walk_and_finish(rt, 1), [_id(rt, 1)])
	return _res(errs)


## Two bonded Echoes in fear distress: the second stop waits for three walking Advances after the first ends.
static func _t_cooldown_three_walking_advances() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], {})
	_set_fear_at_refusal(rt, 0)
	_set_fear_at_refusal(rt, 1)
	var fired: Array = []
	var cooldown: Array = []
	for t in 5:
		_adv(rt, t)
		_eq(errs, "Advance %d walked" % t, (_map(rt)["last_traveled_path"] as Array).size() > 0, true)
		var p := _pending(rt)
		fired.append(str(p.get("echo_id", "")))
		if not p.is_empty():
			StageBondInterruptScript.finish(_map(rt), rt.config_service)
		cooldown.append(int(_map(rt).get(StageBondInterruptScript.COOLDOWN_KEY, 0)))
	_eq(errs, "stops", fired, [_id(rt, 0), "", "", "", _id(rt, 1)])
	_eq(errs, "cooldown after each Advance", cooldown, [3, 2, 1, 0, 3])
	_eq(errs, "cause fear", _map(rt)["travel_why"]["cause"], "party")
	return _res(errs)


## An Advance with no step (the D-43 tending Advance has commit depth 0) does not count down and fires no stop.
static func _t_tending_advance_does_not_count() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], { 0: 90, 1: 90 })
	var lg := StructuredLogger.new()
	lg.set_level("off")
	var em := _map(rt)
	em[StageBondInterruptScript.COOLDOWN_KEY] = 3
	for i in 4:
		_eq(errs, "still paused %d" % i, StageBondInterruptScript.after_walk(em, rt.flow_ctx.save_data, rt.config_service, false, lg, 0, 1, "s"), {})
	_eq(errs, "no step, no count", em[StageBondInterruptScript.COOLDOWN_KEY], 3)
	StageBondInterruptScript.after_walk(em, rt.flow_ctx.save_data, rt.config_service, true, lg, 0, 1, "s")
	_eq(errs, "a step counts", em[StageBondInterruptScript.COOLDOWN_KEY], 2)
	return _res(errs)


## The handler refuses: same save bytes, no save request, no stance built (so no party read and no bond read), bare refresh.
static func _t_advance_rejected_while_pending() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], { 0: 90, 1: 90 })
	_adv(rt)
	if _pending(rt).is_empty():
		return { "ok": false, "error": "fixture: no stop" }
	rt.flow_ctx.save_request = false
	var before := JSON.stringify(rt.flow_ctx.save_data)
	var builds: int = StagePartyStanceScript.builds
	var outcome: FlowActionOutcome = rt._venture_controller().handle_advance_turn({ "type": "stage.advance_turn" }, 5)
	_eq(errs, "bare refresh", [outcome.requires_refresh, outcome.has_replacement_snapshot], [true, false])
	_eq(errs, "save bytes", JSON.stringify(rt.flow_ctx.save_data) == before, true)
	_eq(errs, "no save request", rt.flow_ctx.save_request, false)
	_eq(errs, "no stance built", StagePartyStanceScript.builds, builds)
	_eq(errs, "service verdict", _adv(rt), "bond_pending")
	return _res(errs)


static func _t_snapshot_bond_interrupt_only_while_pending() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [[0, 1, 50], [0, 2, -50]], { 0: 90 })
	var idle := StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	_eq(errs, "idle: no key", (idle["data"] as Dictionary).has("bond_interrupt"), false)
	_adv(rt)
	var snap := StageExploreSnapshotBuilder.build(rt.flow_ctx, 2)
	var bi: Dictionary = snap["data"].get("bond_interrupt", {})
	var roster: Array = rt.flow_ctx.save_data["sanctum"]["roster"]
	_eq(errs, "echo", [bi.get("echo_id"), bi.get("name"), bi.get("cause")], [_id(rt, 0), roster[0]["name"], "damage"])
	var cands: Array = bi.get("candidates", [])
	_eq(errs, "candidate rows", cands.map(func(c: Dictionary) -> Array: return [c["echo_id"], c["name"], c["reluctant"]]),
		[[_id(rt, 1), roster[1]["name"], false], [_id(rt, 2), roster[2]["name"], true]])
	_eq(errs, "candidate keys", (cands[0] as Dictionary).keys(), ["echo_id", "name", "band", "reluctant"])
	_eq(errs, "Advance disabled", snap["actions"]["cta.advance_turn"]["disabled"], true)
	_eq(errs, "Return Home disabled", snap["actions"]["cta.return_home"]["disabled"], true)
	_eq(errs, "not read as a known hazard", snap["data"]["travel_why"]["known_slowing"], false)
	_eq(errs, "stop kind", snap["data"]["stop"]["kind"], "held_up")
	StageBondInterruptScript.finish(_map(rt), rt.config_service)
	var after := StageExploreSnapshotBuilder.build(rt.flow_ctx, 3)
	_eq(errs, "ended: no key", (after["data"] as Dictionary).has("bond_interrupt"), false)
	_eq(errs, "ended: Advance enabled", after["actions"]["cta.advance_turn"]["disabled"], false)
	_eq(errs, "same key set as idle", (after["data"] as Dictionary).keys(), (idle["data"] as Dictionary).keys())
	return _res(errs)


static func _t_session_reset_keeps_pending() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], { 0: 90, 1: 90 })
	_adv(rt)
	var want := JSON.stringify(_pending(rt))
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 3)
	_eq(errs, "pending survives a re-entry", JSON.stringify(_pending(rt)), want)
	_eq(errs, "Advance still refused", _adv(rt), "bond_pending")
	StageBondInterruptScript.finish(_map(rt), rt.config_service)
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 4)
	_eq(errs, "cooldown survives a re-entry", _map(rt).get(StageBondInterruptScript.COOLDOWN_KEY, 0), 3)
	_eq(errs, "guard survives", (_map(rt)["stop_events_seen"] as Dictionary).has("party:" + _id(rt, 0)), true)
	_map(rt)["party_state"] = StageExploreModel.STATE_ESCAPED
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 5)
	_eq(errs, "a return home ends the cooldown", _map(rt).has(StageBondInterruptScript.COOLDOWN_KEY), false)
	_eq(errs, "a return home resets the guard (D-82)", (_map(rt)["stop_events_seen"] as Dictionary).has("party:" + _id(rt, 0)), false)
	var plain := _rt(2, [], {})
	StageExploreStateScript._reset_session_state(plain.flow_ctx, 1)
	_eq(errs, "no keys added to a plain map", _map(plain).has(StageBondInterruptScript.PENDING_KEY) or _map(plain).has(StageBondInterruptScript.COOLDOWN_KEY), false)
	return _res(errs)


## D-42: the popup this Advance queued waits inside the bond stop, then comes back once when the stop ends.
static func _t_order_engagement_popup_waits() -> Dictionary:
	var errs: Array = []
	var ids: Array = []
	for distress: bool in [false, true]:
		var sit: Dictionary = SituationModel.make("sit.npc", SituationModel.TYPE_NPC, 2, 5, 901, false)
		sit["revealed"] = true
		var rt := _rt(2, [[0, 1, 50]], { 0: 90 } if distress else {}, true, TraversalModelTests._corridor_terrain(30, 11, 5), [sit])
		_adv(rt)
		var em := _map(rt)
		ids.append([str(em.get("pending_situation_id", "")), str(_pending(rt).get("deferred_situation_id", "-"))])
		if distress:
			StageBondInterruptScript.finish(em, rt.config_service)
			_eq(errs, "popup back after the stop", em["pending_situation_id"], "sit.npc")
			_eq(errs, "no second stop", _adv(rt) != "bond_pending" and _pending(rt).is_empty(), true)
	_eq(errs, "control arrives, stop defers", ids, [["sit.npc", "-"], ["", "sit.npc"]])
	return _res(errs)


## The same order for a trap ambush (the StageHazardTrapTests F1 walk: trap at (14,5), slip to (14,6), ambush.0.1).
static func _t_order_ambush_waits() -> Dictionary:
	var errs: Array = []
	var got: Array = []
	for distress: bool in [false, true]:
		var cells: Array = [[14, 6]]
		for c in 30:
			cells.append([c, 5])
		var terrain := { "bounds": { "w": 30, "h": 11 }, "plateaus": [{ "col": 0, "row": 0, "w": 30, "h": 11, "cells": cells }], "bridges": [], "islands": [] }
		var rt := _rt(2, [[0, 1, 50]], { 0: 90 } if distress else {}, true, terrain, [], { "col": 12, "row": 5 }, "directive.seek_signs")
		(rt.config_service._balance["data"]["stages"]["hazards"]["look"] as Dictionary)["max_notice_share"] = 0.0
		var realm: Dictionary = rt.flow_ctx.save_data["realms"]["realm.01"]
		realm["run_index"] = 1
		var em := _map(rt)
		var explored: Dictionary = {}
		for cell: Array in cells:
			if int(cell[0]) <= 16:
				explored["%d,%d" % [cell[0], cell[1]]] = true
		em["explored_cells"] = explored
		em["hidden_hazards"] = [StageHazardTrapTests._hz("haz.0", "unstable", 14, 5, true)]
		em["known_hazards"] = []
		_adv(rt, 1)
		em = _map(rt)
		var amb: Array = (em["situations"] as Array).filter(func(s: Dictionary) -> bool: return bool(s.get("ambush", false)))
		got.append([amb.size(), str(em.get("pending_situation_id", "")), str(_pending(rt).get("deferred_situation_id", "-"))])
		if distress:
			StageBondInterruptScript.finish(em, rt.config_service)
			_eq(errs, "ambush back after the stop", em["pending_situation_id"], "ambush.0.1")
	_eq(errs, "control queues the ambush, stop defers it", got, [[1, "ambush.0.1", "-"], [1, "", "ambush.0.1"]])
	return _res(errs)


static func _t_stop_deterministic_double_run() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for i in 2:
		var rt := _rt(3, [[0, 1, 50], [1, 2, 70], [0, 2, 40]], { 0: 90, 2: 90 })
		_set_fear_at_refusal(rt, 1)
		runs.append(JSON.stringify([_walk_and_finish(rt, 6), rt.flow_ctx.save_data["realms"]]))
	_eq(errs, "same save, same result", runs[0] == runs[1], true)
	return _res(errs)


## The escape roll seeds on "stage.escape.<stage>.<turn_count>": a stop leaves turn_count where the same walk without it puts it.
static func _t_escape_seed_unchanged() -> Dictionary:
	var errs: Array = []
	var seeds: Array = []
	for enabled: bool in [false, true]:
		var rt := _rt(2, [[0, 1, 50]], { 0: 90 }, enabled)
		_adv(rt)
		seeds.append("stage.escape.%s.%d" % [rt.flow_ctx.stage_id, int(_map(rt)["turn_count"])])
		_eq(errs, "stop only when on", _pending(rt).is_empty(), not enabled)
	_eq(errs, "same seed path", seeds[0], seeds[1])
	_eq(errs, "one turn", seeds[0], "stage.escape.stage.0.1")
	return _res(errs)


# ── C4: the answer to a bond stop (stage.bond_interrupt.resolve; D-74 f) ─────

## A runtime whose first Advance raised a bond stop for Echo 0 (friend Echo 1), with the snapshot on the path.
static func _rt_stopped(sits: Array = [], terrain: Dictionary = {}) -> FlowRuntime:
	var rt := _rt(2, [[0, 1, 50]], { 0: 90 }, true, terrain, sits)
	_adv(rt)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	rt.flow_ctx.save_request = false
	return rt


static func _resolve(rt: FlowRuntime, choice: Variant, t: int = 5) -> FlowActionOutcome:
	return rt._venture_controller().handle_bond_interrupt_resolve({ "type": "stage.bond_interrupt.resolve", "choice": choice }, t)


static func _t_resolve_each_choice_ends_the_stop() -> Dictionary:
	var errs: Array = []
	for choice: String in ["rescue", "abandon"]:
		var rt := _rt_stopped()
		if _pending(rt).is_empty():
			return { "ok": false, "error": "fixture: no stop" }
		_obey(rt)
		var outcome := _resolve(rt, choice)
		_eq(errs, "%s: no error" % choice, outcome.error_code, "")
		_eq(errs, "%s: record cleared" % choice, _map(rt).has(StageBondInterruptScript.PENDING_KEY), false)
		_eq(errs, "%s: cooldown started" % choice, _map(rt).get(StageBondInterruptScript.COOLDOWN_KEY, 0), 3)
		_eq(errs, "%s: save requested" % choice, rt.flow_ctx.save_request, true)
		var snap: Dictionary = outcome.replacement_snapshot
		_eq(errs, "%s: rebuilt snapshot" % choice, outcome.has_replacement_snapshot, true)
		_eq(errs, "%s: no bond key" % choice, (snap["data"] as Dictionary).has("bond_interrupt"), false)
		_eq(errs, "%s: Advance enabled" % choice, snap["actions"]["cta.advance_turn"]["disabled"], false)
		# A rescue spends the next Advance tending (D-43): it takes no step; the one after it walks.
		if choice == "rescue":
			_eq(errs, "rescue: tending Advance", [_adv(rt, 6), (_map(rt)["last_traveled_path"] as Array).size()], ["advanced", 0])
		_eq(errs, "%s: Advance walks again" % choice, _adv(rt, 7), "advanced")
		_eq(errs, "%s: Advance moved the party" % choice, (_map(rt)["last_traveled_path"] as Array).size() > 0, true)
	return _res(errs)


static func _t_resolve_gives_back_the_deferred_popup() -> Dictionary:
	var errs: Array = []
	var sit: Dictionary = SituationModel.make("sit.npc", SituationModel.TYPE_NPC, 2, 5, 901, false)
	sit["revealed"] = true
	var rt := _rt_stopped([sit], TraversalModelTests._corridor_terrain(30, 11, 5))
	_eq(errs, "popup held in the record", _pending(rt).get("deferred_situation_id", ""), "sit.npc")
	var outcome := _resolve(rt, "abandon")
	_eq(errs, "popup back", _map(rt)["pending_situation_id"], "sit.npc")
	_eq(errs, "engage slot back", (outcome.replacement_snapshot["actions"] as Dictionary).has("cta.engage_situation"), true)
	return _res(errs)


static func _t_resolve_with_nothing_pending_is_refused() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], {})
	_adv(rt)
	rt.flow_ctx.save_request = false
	var before := JSON.stringify(rt.flow_ctx.save_data)
	for choice: String in ["rescue", "abandon"]:
		var outcome := _resolve(rt, choice)
		_eq(errs, "%s: refused" % choice, outcome.error_code, "no_bond_stop")
		_eq(errs, "%s: no snapshot" % choice, [outcome.has_replacement_snapshot, outcome.transition_to], [false, ""])
	_eq(errs, "save bytes", JSON.stringify(rt.flow_ctx.save_data) == before, true)
	_eq(errs, "no save request", rt.flow_ctx.save_request, false)
	_eq(errs, "no cooldown started", _map(rt).has(StageBondInterruptScript.COOLDOWN_KEY), false)
	return _res(errs)


static func _t_resolve_unknown_choice_is_refused() -> Dictionary:
	var errs: Array = []
	var rt := _rt_stopped()
	var before := JSON.stringify(rt.flow_ctx.save_data)
	for choice: Variant in ["", "flee", "Rescue", null]:
		_eq(errs, "%s: refused" % [choice], _resolve(rt, choice).error_code, "unknown_choice")
	rt.flow_ctx.last_snapshot = { "type": FlowStateIds.STAGE_MAP, "data": {}, "actions": {}, "meta": {} }
	_eq(errs, "off the path: refused", _resolve(rt, "rescue").error_code, "not_on_path")
	_eq(errs, "save bytes", JSON.stringify(rt.flow_ctx.save_data) == before, true)
	_eq(errs, "no save request", rt.flow_ctx.save_request, false)
	_eq(errs, "stop still waits", _pending(rt).is_empty(), false)
	return _res(errs)


## The real dispatch path: the action reaches VentureController and the stop ends.
static func _t_resolve_routes_through_dispatch() -> Dictionary:
	var errs: Array = []
	var rt := _rt_stopped()
	var echo_id := str(_pending(rt)["echo_id"])
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "rescue" })
	_eq(errs, "record cleared", _map(rt).has(StageBondInterruptScript.PENDING_KEY), false)
	_eq(errs, "snapshot has no bond slots", (rt.flow_ctx.last_snapshot["actions"] as Dictionary).has("cta.bond_rescue"), false)
	_eq(errs, "guard kept", (_map(rt)["stop_events_seen"] as Dictionary).has("party:" + echo_id), true)
	return _res(errs)


## Every handler that moves the party or leaves the path. [label, call].
static func _gated_calls(rt: FlowRuntime) -> Array:
	var vc := rt._venture_controller()
	return [
		["stage.return_home", func() -> FlowActionOutcome: return vc.handle_return_home({ "type": "stage.return_home" }, 9)],
		["stage.engage_situation", func() -> FlowActionOutcome: return vc.handle_engage_situation({ "type": "stage.engage_situation", "situation_id": "sit.npc" }, 9)],
		["stage.resolve_situation_choice", func() -> FlowActionOutcome: return vc.handle_resolve_situation_choice(
			{ "type": "stage.resolve_situation_choice", "situation_id": "sit.npc", "choice_id": "x" }, 9)],
		["stage.ignore_situation", func() -> FlowActionOutcome: return vc.handle_ignore_situation({ "type": "stage.ignore_situation" }, 9)],
		["flow.complete_stage", func() -> FlowActionOutcome: return vc.handle_complete_stage({ "type": "flow.complete_stage" }, 9)],
	]


static func _npc() -> Dictionary:
	var sit: Dictionary = SituationModel.make("sit.npc", SituationModel.TYPE_NPC, 20, 5, 901, false)
	sit["revealed"] = true
	return sit


static func _t_gated_actions_refused_while_pending() -> Dictionary:
	var errs: Array = []
	var rt := _rt_stopped([_npc()])
	if _pending(rt).is_empty():
		return { "ok": false, "error": "fixture: no stop" }
	var before := JSON.stringify(rt.flow_ctx.save_data)
	var snap_before := JSON.stringify(rt.flow_ctx.last_snapshot)
	for row: Array in _gated_calls(rt):
		var outcome: FlowActionOutcome = (row[1] as Callable).call()
		_eq(errs, "%s: refused" % row[0], outcome.error_code, "bond_pending")
		_eq(errs, "%s: no snapshot, no transition" % row[0], [outcome.has_replacement_snapshot, outcome.transition_to, outcome.save_reasons.size()], [false, "", 0])
	_eq(errs, "save bytes", JSON.stringify(rt.flow_ctx.save_data) == before, true)
	_eq(errs, "no save request", rt.flow_ctx.save_request, false)
	_eq(errs, "snapshot untouched", JSON.stringify(rt.flow_ctx.last_snapshot) == snap_before, true)
	return _res(errs)


## With nothing pending each of the five gated handlers runs its own body: none refuses with bond_pending.
static func _t_gated_actions_pass_when_idle() -> Dictionary:
	var errs: Array = []
	var acted: Array = []
	for i in 5:
		var rt := _rt(2, [], {}, true, {}, [_npc()])
		_map(rt)["pending_situation_id"] = "sit.npc"
		rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
		rt.flow_ctx.save_request = false
		var before := JSON.stringify(rt.flow_ctx.save_data)
		var row: Array = _gated_calls(rt)[i]
		var outcome: FlowActionOutcome = (row[1] as Callable).call()
		_eq(errs, "%s: not refused" % row[0], outcome.error_code != "bond_pending", true)
		# An unknown choice id makes resolve_situation_choice a no-op by its own rules; the other four must act.
		if row[0] != "stage.resolve_situation_choice":
			acted.append([row[0], JSON.stringify(rt.flow_ctx.save_data) != before or outcome.has_replacement_snapshot or outcome.transition_to != ""])
	_eq(errs, "each handler acted", acted.filter(func(a: Array) -> bool: return not a[1]), [])
	return _res(errs)


static func _t_bond_slots_only_while_pending() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], { 0: 90 })
	var idle: Array = (StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)["actions"] as Dictionary).keys()
	idle.sort()
	_adv(rt)
	var acts: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 2)["actions"]
	var extra: Array = acts.keys().filter(func(k: String) -> bool: return not idle.has(k))
	extra.sort()
	_eq(errs, "pending adds the two slots only", extra, ["cta.bond_abandon", "cta.bond_rescue"])
	for choice: String in ["rescue", "abandon"]:
		var a: Dictionary = acts["cta.bond_" + choice]
		_eq(errs, "%s slot" % choice, [a["type"], a["choice"], a["slot"], a.get("disabled", false)],
			["stage.bond_interrupt.resolve", choice, "cta.bond_" + choice, false])
	_resolve(rt, "rescue")
	var after: Array = (StageExploreSnapshotBuilder.build(rt.flow_ctx, 3)["actions"] as Dictionary).keys()
	after.sort()
	_eq(errs, "after resolve: idle key set", after, idle)
	return _res(errs)


## The guard still holds after a resolve: the same Echo, still burnt, raises no second stop on this path.
static func _t_no_second_stop_after_resolve() -> Dictionary:
	var errs: Array = []
	var rt := _rt_stopped()
	_resolve(rt, "abandon")
	var verdicts: Array = []
	for t in 6:
		verdicts.append(_adv(rt, 10 + t))
	_eq(errs, "no stop again", _map(rt).has(StageBondInterruptScript.PENDING_KEY), false)
	_eq(errs, "never bond_pending", verdicts.has("bond_pending"), false)
	return _res(errs)


static func _t_dispatch_count_and_action_listed() -> Dictionary:
	var errs: Array = []
	var labels: Array = FlowTransactionTests._dispatch_action_labels()
	_eq(errs, "count", [labels.size(), FlowTransactionTests.EXPECTED_ACTION_COUNT], [101, 101])
	_eq(errs, "listed once", labels.count("stage.bond_interrupt.resolve"), 1)
	return _res(errs)


# ── C5: the rescue and abandon situations (D-04, D-21, D-26, D-31, D-34, D-45, D-46) ─────
# Real Echoes, real bond records, the shipped numbers. The stop is raised by the real Advance, then answered by the handler.

## A runtime stopped for Echo 0 (stage damage 30, fear `fear0`). `bonds` rows as in _rt; Echo 0 needs a friend.
static func _rt_c5(n: int, bonds: Array, fear0: int = 20) -> FlowRuntime:
	var rt := _rt(n, bonds, { 0: 90 })
	for i in n:
		(rt.flow_ctx.save_data["sanctum"]["roster"][i]["emotion"] as Dictionary)["fear_current"] = fear0 if i == 0 else 20
	_adv(rt)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	return rt


static func _str(rt: FlowRuntime, i: int, j: int) -> int:
	return int(BondService.get_edge(rt.flow_ctx.save_data["sanctum"]["bonds"], _id(rt, i), _id(rt, j)).get("strength", 0))


static func _edge_of(rt: FlowRuntime, i: int, j: int) -> Dictionary:
	return BondService.get_edge(rt.flow_ctx.save_data["sanctum"]["bonds"], _id(rt, i), _id(rt, j))


static func _emo(rt: FlowRuntime, i: int) -> Array:
	var e: Dictionary = rt.flow_ctx.save_data["sanctum"]["roster"][i]["emotion"]
	return [int(e["morale_current"]), int(e["fear_current"])]


static func _last_event(rt: FlowRuntime, i: int, j: int) -> Dictionary:
	var ev: Array = _edge_of(rt, i, j).get("events", [])
	return ev.back() if not ev.is_empty() else {}


## The real handler (stage.bond_interrupt.resolve) with the given choice.
static func _answer(rt: FlowRuntime, choice: String, t: int = 5) -> FlowActionOutcome:
	return _resolve(rt, choice, t)


## Every candidate of the pending stop reads the weak band, so Keep going is obeyed (no override, C7). Abandon tests
## from C4 to C6 use it: their rank-6 friend at strength 50 reads medium and would override.
static func _obey(rt: FlowRuntime) -> void:
	for c_v in _pending(rt).get("candidates", []):
		(c_v as Dictionary)["band"] = "weak"


static func _pull(rt: FlowRuntime, i: int, rescued: int) -> Dictionary:
	var ctx := { "party": StageBondInterruptScript.party_of(rt.flow_ctx.save_data), "bonds": rt.flow_ctx.save_data["sanctum"]["bonds"],
		"cfg_data": ConfigService.get_balance_data(rt.config_service) }
	return BondService.pull_of(_id(rt, i), _id(rt, rescued), ctx, ConfigService.get_bond_cfg(rt.config_service))


static func _t_c5_config_block() -> Dictionary:
	var errs: Array = []
	var cs := ConfigService.new()
	cs.load_balance()
	var cfg := ConfigService.get_bond_cfg(cs)
	_eq(errs, "rescue", BondService.situation_numbers(cfg, "rescue"), { "friend_gain": 8, "neutral_gain": 3, "gain_limit_per_pair_per_path": 16,
		"rescued_morale": 6, "rescued_fear": -8, "witness_friend_morale": 3, "witness_friend_fear": -2 })
	_eq(errs, "forced", BondService.situation_numbers(cfg, "forced_rescue"), { "bond_drop": -3, "morale_drop": -3, "split_drop": -2 })
	_eq(errs, "abandon", BondService.situation_numbers(cfg, "abandon"), { "friend": -10, "neutral": -2, "rival": 0, "abandoned_morale": -10,
		"abandoned_fear": 10, "witness_friend_morale": -5, "witness_friend_fear": 4, "witness_other_morale": -1, "witness_other_fear": 1 })
	_eq(errs, "relief stub ships off", cfg["situations"]["relief"]["enabled"], false)
	_eq(errs, "missing block reads defaults", BondService.situation_numbers({}, "rescue")["friend_gain"], 8)
	var wild := { "situations": { "rescue": { "friend_gain": 99, "neutral_gain": -5, "gain_limit_per_pair_per_path": 1 },
		"forced_rescue": { "bond_drop": -50, "split_drop": 4 } } }
	_eq(errs, "rescue clamps", [BondService.situation_numbers(wild, "rescue")["friend_gain"], BondService.situation_numbers(wild, "rescue")["neutral_gain"],
		BondService.situation_numbers(wild, "rescue")["gain_limit_per_pair_per_path"]], [15, 0, 8])
	_eq(errs, "forced clamps", [BondService.situation_numbers(wild, "forced_rescue")["bond_drop"], BondService.situation_numbers(wild, "forced_rescue")["split_drop"]], [-8, 0])
	return _res(errs)


static func _t_c5_rescue_friend_and_neutral_gain() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, 20]])
	var cands: Array = _pending(rt).get("candidates", [])
	_eq(errs, "fixture: both willing", cands.map(func(c: Dictionary) -> bool: return bool(c["reluctant"])), [false, false])
	_eq(errs, "no error", _answer(rt, "rescue").error_code, "")
	_eq(errs, "friend +8", _str(rt, 0, 1), 58)
	_eq(errs, "willing neutral +3", _str(rt, 0, 2), 23)
	var ev := _last_event(rt, 0, 1)
	_eq(errs, "event", [ev.get("event_key"), ev.get("reason"), ev.get("delta"), ev.get("t")], ["bond.rescue", "rescue", 8, 5])
	_eq(errs, "rescued +6 / -8", _emo(rt, 0), [66, 12])
	_eq(errs, "friend witness +3 / -2", _emo(rt, 1), [63, 18])
	_eq(errs, "neutral is no witness", _emo(rt, 2), [60, 20])
	var drift: Dictionary = rt.flow_ctx.save_data["sanctum"]["roster"][0]["emotion"].get("_last_drift", {})
	_eq(errs, "written by EmotionService", drift.get("cause", ""), "bond.rescue.rescued")
	_eq(errs, "gains saved", _map(rt).get(StageBondInterruptScript.GAINS_KEY, {}),
		{ "|".join(BondService.canonical_pair(_id(rt, 0), _id(rt, 1))): 8, "|".join(BondService.canonical_pair(_id(rt, 0), _id(rt, 2))): 3 })
	_eq(errs, "no mark on a rescue", _edge_of(rt, 0, 1)["marks"], [])
	return _res(errs)


static func _t_c5_forced_rescue_drop_morale_and_p() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, -40]])
	var pull := _pull(rt, 2, 0)
	var want_p := BondService.split_chance(-40, float(pull["parts"]["emotion"]))
	var rec := _pending(rt).duplicate(true)
	_eq(errs, "fixture: rival reluctant", (rec["candidates"] as Array)[1]["reluctant"], true)
	var out := BondService.resolve("distress_rescue", { "record": rec, "party": StageBondInterruptScript.party_of(rt.flow_ctx.save_data),
		"cfg_data": ConfigService.get_balance_data(rt.config_service), "seed_root": 900, "stage_id": rt.flow_ctx.stage_id, "gains": {} },
		rt.flow_ctx.save_data["sanctum"]["bonds"], ConfigService.get_bond_cfg(rt.config_service))
	var row: Dictionary = out["info"]["rescuers"][1]
	_eq(errs, "row", [row["result"], row["type"], row["gain"]], ["forced", "rival", -3])
	_eq(errs, "p from the formula", is_equal_approx(float(row["p"]), want_p), true)
	_answer(rt, "rescue")
	_eq(errs, "forced drop -3", _str(rt, 0, 2), -43)
	_eq(errs, "forced event", [_last_event(rt, 0, 2).get("event_key"), _last_event(rt, 0, 2).get("reason")], ["bond.rescue_forced", "rescue_forced"])
	_eq(errs, "reluctant morale -3, fear same", _emo(rt, 2), [57, 20])
	_eq(errs, "split follows the row", _str(rt, 1, 2), -2 if bool(row["split"]) else 0)
	_eq(errs, "no gain recorded for a forced pair", (_map(rt).get(StageBondInterruptScript.GAINS_KEY, {}) as Dictionary).has(
		"|".join(BondService.canonical_pair(_id(rt, 0), _id(rt, 2)))), false)
	return _res(errs)


static func _t_c5_split_chance_values() -> Dictionary:
	var errs: Array = []
	var cases: Array = [[15, 1.0, 0.0], [15, 0.0, 0.1], [0, 0.5, 0.08], [-60, 1.0, 0.9], [-60, 0.0, 1.0], [90, 0.0, 0.0], [-100, 1.0, 1.0], [14, 0.8, 0.0]]
	for c: Array in cases:
		var p := BondService.split_chance(int(c[0]), float(c[1]))
		_eq(errs, "p(%d, %.2f)" % [c[0], c[1]], is_equal_approx(p, float(c[2])), true)
	_eq(errs, "exact 0 is exact", BondService.split_chance(15, 1.0) == 0.0, true)
	_eq(errs, "exact 1 is exact", BondService.split_chance(-60, 0.0) == 1.0, true)
	_eq(errs, "p 0 never splits", BondService.split_roll(0.0, 1, "x"), false)
	_eq(errs, "p 1 always splits", BondService.split_roll(1.0, 1, "x"), true)
	var hits: int = 0
	for i in 200:
		if BondService.split_roll(0.5, 77, "bond.rescue_split.s.%d.a.b" % i):
			hits += 1
	_eq(errs, "p 0.5 splits some, not all", hits > 60 and hits < 140, true)
	return _res(errs)


## Strength -90 gives p 1 (no draw): the split reaches each willing rescuer; the floor keeps the -90 pair where it is.
static func _t_c5_split_reaches_every_wanting_echo() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(4, [[0, 1, 50], [0, 2, 60], [0, 3, -90], [1, 3, 10]])
	_answer(rt, "rescue")
	_eq(errs, "split -2 toward each willing", [_str(rt, 1, 3), _str(rt, 2, 3)], [8, -2])
	_eq(errs, "split event", [_last_event(rt, 1, 3).get("event_key"), _last_event(rt, 1, 3).get("reason")], ["bond.rescue_forced", "rescue_split"])
	_eq(errs, "gains", [_str(rt, 0, 1), _str(rt, 0, 2)], [58, 68])
	_eq(errs, "below the floor: no lower", _str(rt, 0, 3), -90)
	_eq(errs, "floor event", _last_event(rt, 0, 3).get("clamped", {}), { "reason": "floor", "requested": -3, "applied": 0 })
	return _res(errs)


static func _t_c5_floor_near_minus_60() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, -59]])
	_answer(rt, "rescue")
	_eq(errs, "stops at -60", _str(rt, 0, 2), -60)
	_eq(errs, "clamped", _last_event(rt, 0, 2).get("clamped", {}), { "reason": "floor", "requested": -3, "applied": -1 })
	var rt3 := _rt_c5(2, [[0, 1, 100]])
	_answer(rt3, "rescue")
	_eq(errs, "strength cap 100", _str(rt3, 0, 1), 100)
	return _res(errs)


## friend_gain 15: the first stop gives +15, the second stop on the same pair (roles swapped) only +1 (limit 16 per path).
static func _t_c5_gain_limit_across_two_stops() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	(rt.config_service._balance["data"]["sanctum"]["bond_situations"]["rescue"] as Dictionary)["friend_gain"] = 15
	_answer(rt, "rescue", 5)
	_eq(errs, "first +15", _str(rt, 0, 1), 65)
	_set_lost(rt, 1, 90)
	var fired: Array = []
	for t in 5:
		_adv(rt, 10 + t)
		fired.append(str(_pending(rt).get("echo_id", "")))
	# The first Advance after the rescue is the tending one; the cooldown counts only the three walks after it (D-43).
	_eq(errs, "second stop for Echo 1", fired, ["", "", "", "", _id(rt, 1)])
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 20)
	_answer(rt, "rescue", 21)
	_eq(errs, "second limited to +1", _str(rt, 0, 1), 66)
	_eq(errs, "gains at limit", _map(rt)[StageBondInterruptScript.GAINS_KEY], { "|".join(BondService.canonical_pair(_id(rt, 0), _id(rt, 1))): 16 })
	var rt2 := _rt_c5(2, [[0, 1, 50]])
	_map(rt2)[StageBondInterruptScript.GAINS_KEY] = { "|".join(BondService.canonical_pair(_id(rt2, 0), _id(rt2, 1))): 16 }
	_answer(rt2, "rescue")
	_eq(errs, "spent limit: no gain, no event", [_str(rt2, 0, 1), (_edge_of(rt2, 0, 1)["events"] as Array).size()], [50, 0])
	return _res(errs)


static func _t_c5_abandon_by_type_and_witnesses() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(4, [[0, 1, 50], [0, 2, 20], [0, 3, -40]])
	_obey(rt)
	_answer(rt, "abandon")
	_eq(errs, "friend -10, neutral -2, rival 0", [_str(rt, 0, 1), _str(rt, 0, 2), _str(rt, 0, 3)], [40, 18, -40])
	_eq(errs, "event", [_last_event(rt, 0, 1).get("event_key"), _last_event(rt, 0, 1).get("reason")], ["bond.abandon", "abandon_friend"])
	_eq(errs, "rival pair: no event", (_edge_of(rt, 0, 3)["events"] as Array).size(), 0)
	_eq(errs, "abandoned -10 / +10", _emo(rt, 0), [50, 30])
	_eq(errs, "friend witness -5 / +4", _emo(rt, 1), [55, 24])
	_eq(errs, "other witnesses -1 / +1", [_emo(rt, 2), _emo(rt, 3)], [[59, 21], [59, 21]])
	_eq(errs, "marks on every pair with the abandoned Echo", [_edge_of(rt, 0, 1)["marks"], _edge_of(rt, 0, 2)["marks"], _edge_of(rt, 0, 3)["marks"]],
		[[BondService.left_behind_mark(_id(rt, 0))], [BondService.left_behind_mark(_id(rt, 0))], [BondService.left_behind_mark(_id(rt, 0))]])
	_eq(errs, "no mark between the others", _edge_of(rt, 1, 2).get("marks", []), [])
	_eq(errs, "no gains key on abandon", _map(rt).has(StageBondInterruptScript.GAINS_KEY), false)
	return _res(errs)


static func _t_c5_left_behind_mark_survives_save() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	_obey(rt)
	_answer(rt, "abandon")
	var path: String = TestSaveHarness.fresh_save_path("c5_left_behind.json")
	if not SaveService.save_to_file(path, rt.flow_ctx.save_data, null, 0):
		return { "ok": false, "error": "save refused" }
	var loaded: Dictionary = SaveService.load_from_file(path, null, 0)["data"]
	TestSaveHarness.remove_save_artifacts(path)
	var edge := BondService.get_edge(loaded["sanctum"]["bonds"], _id(rt, 0), _id(rt, 1))
	_eq(errs, "mark after reload", edge.get("marks", []), [BondService.left_behind_mark(_id(rt, 0))])
	# Later bond writes leave the mark alone: a rescue, a combat-style change, a vow break.
	var bonds: Array = loaded["sanctum"]["bonds"]
	var cfg := ConfigService.get_bond_cfg(rt.config_service)
	BondService.apply_pair_changes(bonds, [{ "a": _id(rt, 0), "b": _id(rt, 1), "delta": 20, "reason": "x", "event_key": "combat.triggers" }], cfg)
	BondService.apply_pair_changes(bonds, BondService.resolve("vow_break", { "bond_delta": -30 }, bonds, cfg)["pair_changes"], cfg)
	var mark_key: String = BondService.left_behind_mark(_id(rt, 0))
	var stamp_before: Variant = BondService.get_edge(bonds, _id(rt, 0), _id(rt, 1))["mark_seq"][mark_key]
	BondService.apply_marks(bonds, [{ "a": _id(rt, 1), "b": _id(rt, 0), "mark": mark_key }])
	_eq(errs, "mark kept once", BondService.get_edge(bonds, _id(rt, 0), _id(rt, 1))["marks"], [mark_key])
	_eq(errs, "stamp written once, not moved", BondService.get_edge(bonds, _id(rt, 0), _id(rt, 1))["mark_seq"][mark_key], stamp_before)
	return _res(errs)


## An abandon on a pair that never met (strength 20, no `met`) shows it on the party screen.
static func _t_c5_visible_keys_show_unmet_pair() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, 20]])
	var bonds: Array = rt.flow_ctx.save_data["sanctum"]["bonds"]
	_eq(errs, "before: not shown", BondService.shown_partners(bonds, _id(rt, 2)), [])
	_obey(rt)
	_answer(rt, "abandon")
	_eq(errs, "after: shown", BondService.shown_partners(rt.flow_ctx.save_data["sanctum"]["bonds"], _id(rt, 2)), [_id(rt, 0)])
	_eq(errs, "still not met", BondService.has_met(_edge_of(rt, 0, 2)), false)
	for key: String in ["bond.rescue", "bond.rescue_forced", "bond.abandon"]:
		_eq(errs, "%s visible" % key, key in BondService.VISIBLE_EVENT_KEYS, true)
	return _res(errs)


## A combat change earlier in the same dispatch has used the pair's cap: the rescue gain applies 0 and records the cap.
static func _t_c5_shared_budget() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	var rec := _pending(rt).duplicate(true)
	var key := "|".join(BondService.canonical_pair(_id(rt, 0), _id(rt, 1)))
	var budget := { key: 25 }
	var lg := StructuredLogger.new()
	lg.set_level("off")
	BondConsequenceService.new(rt.flow_ctx, rt.config_service, lg).apply_bond_interrupt(rec, "rescue", _map(rt), budget, 5)
	_eq(errs, "no gain past the cap", _str(rt, 0, 1), 50)
	_eq(errs, "cap recorded", _last_event(rt, 0, 1).get("clamped", {}), { "reason": "cap", "requested": 8, "applied": 0 })
	_eq(errs, "budget shared", budget[key], 33)
	return _res(errs)


static func _t_c5_deterministic_and_seed_path() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for i in 2:
		var rt := _rt_c5(4, [[0, 1, 50], [0, 2, 40], [0, 3, 0]])
		_answer(rt, "rescue")
		runs.append(JSON.stringify([rt.flow_ctx.save_data["sanctum"], _map(rt)]))
	_eq(errs, "same save, same result", runs[0] == runs[1], true)
	var a := BondService.split_seed_path("stage.0", 1, "echo_0004", "echo_0001")
	var b := BondService.split_seed_path("stage.0", 5, "echo_0004", "echo_0001")
	_eq(errs, "path string", a, "bond.rescue_split.stage.0.1.echo_0004.echo_0001")
	_eq(errs, "another stop, another path", a != b, true)
	_eq(errs, "another stop, another seed", CampaignSeed.derive_from(900, a) != CampaignSeed.derive_from(900, b), true)
	_eq(errs, "not the escape path", a.begins_with("stage.escape"), false)
	return _res(errs)


## The draw is CampaignSeed.get_rng_from on its own path: BondService names no EchoFactory and makes one stream.
## The turn count is not touched by an answer.
static func _t_c5_no_echofactory_and_one_stream() -> Dictionary:
	var errs: Array = []
	var src := FileAccess.get_file_as_string("res://core/sanctum/BondService.gd")
	_eq(errs, "no EchoFactory", src.contains("EchoFactory"), false)
	_eq(errs, "one seeded stream", src.count("get_rng_from("), 1)
	_eq(errs, "no unseeded RNG", src.contains("randomize(") or src.contains("RandomNumberGenerator.new("), false)
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, -20]])
	var turn := int(_map(rt)["turn_count"])
	_answer(rt, "rescue")
	_eq(errs, "turn_count unchanged", int(_map(rt)["turn_count"]), turn)
	return _res(errs)


## With the flag off a burnt, bonded party walks on: no stop, no bond write, no mark, no gains key, no emotion write.
static func _t_c5_disabled_flow_changes_nothing() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [[0, 1, 50], [0, 2, -40]], { 0: 90, 1: 90 }, false)
	var bonds_before := JSON.stringify(rt.flow_ctx.save_data["sanctum"])
	for t in 4:
		_adv(rt, t)
	_eq(errs, "sanctum bytes unchanged", JSON.stringify(rt.flow_ctx.save_data["sanctum"]) == bonds_before, true)
	_eq(errs, "no gains key", _map(rt).has(StageBondInterruptScript.GAINS_KEY), false)
	_eq(errs, "answer refused", _resolve(rt, "rescue").error_code != "", true)
	return _res(errs)


static func _t_c5_outcome_info_shape() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, -40]])
	var cfg := ConfigService.get_bond_cfg(rt.config_service)
	var base := { "record": _pending(rt), "party": StageBondInterruptScript.party_of(rt.flow_ctx.save_data),
		"cfg_data": ConfigService.get_balance_data(rt.config_service), "seed_root": 900, "stage_id": "stage.0", "gains": {} }
	var bonds: Array = rt.flow_ctx.save_data["sanctum"]["bonds"]
	var before := JSON.stringify(bonds)
	var r := BondService.resolve("distress_rescue", base, bonds, cfg)
	var keys: Array = (r["info"] as Dictionary).keys()
	keys.sort()
	_eq(errs, "rescue info keys", keys, ["gains_after", "relief_enabled", "rescued_id", "rescuers", "situation", "split_pairs", "witness_friend_ids"])
	var rk: Array = (r["info"]["rescuers"][0] as Dictionary).keys()
	rk.sort()
	_eq(errs, "rescuer row keys", rk, ["echo_id", "gain", "gain_limited", "p", "reluctant", "result", "split", "strength", "type"])
	_eq(errs, "rescue slots", [r["event_key"], r["recovery_modifiers"], r["marks_add"], r["health_delta"]], ["bond.rescue", [], [], 0])
	_eq(errs, "relief not written", r["info"]["relief_enabled"], false)
	var a := BondService.resolve("distress_abandon", base, bonds, cfg)
	keys = (a["info"] as Dictionary).keys()
	keys.sort()
	_eq(errs, "abandon info keys", keys, ["abandoned_id", "marks_added", "others", "situation"])
	_eq(errs, "abandon slots", [a["event_key"], a["recovery_modifiers"], a["health_delta"], (a["marks_add"] as Array).size()], ["bond.abandon", [], 0, 2])
	_eq(errs, "resolve writes nothing", JSON.stringify(bonds) == before, true)
	return _res(errs)


static func _t_c5_gains_key_carried_and_dropped() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	_answer(rt, "rescue")
	var want: Dictionary = _map(rt)[StageBondInterruptScript.GAINS_KEY].duplicate()
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 6)
	_eq(errs, "kept on re-entry", _map(rt).get(StageBondInterruptScript.GAINS_KEY, {}), want)
	_map(rt)["party_state"] = StageExploreModel.STATE_ESCAPED
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 7)
	_eq(errs, "dropped by a return home", _map(rt).has(StageBondInterruptScript.GAINS_KEY), false)
	return _res(errs)


# ── C6: the rescue cost (D-18, D-20, D-38, D-43, D-47) ───────────────────────
# Real Echoes, a real stop raised by the Advance, the real handler, the shipped cost numbers.

static func _stage(rt: FlowRuntime) -> Dictionary:
	return rt.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]


## A runtime stopped for Echo 0 (friend Echo 1), packs of `ase` / `ekwan` base units in one found row, the record's
## cause set to `cause`. `traits` switches each discount trait on (anchor: Echo 1 is okofor; steady: the others at
## morale 60; standing: every Echo rank 6); off is rank 1, no Calling, morale 30 (hesitant).
static func _rt_c6(ase: int, ekwan: int, cause: String = "damage", traits: Dictionary = {}) -> FlowRuntime:
	var rt := _rt_c5(2, [[0, 1, 50]])
	_stage(rt)["earnings"] = [EarningsService.make_row("found:c6", EarningsService.SOURCE_FOUND, "money", ase, ekwan)] if ase > 0 or ekwan > 0 else []
	(_map(rt)[StageBondInterruptScript.PENDING_KEY] as Dictionary)["cause"] = cause
	_set_traits(rt.flow_ctx.save_data["sanctum"]["roster"], traits)
	return rt


static func _set_traits(roster: Array, traits: Dictionary) -> void:
	for i in roster.size():
		var e: Dictionary = roster[i]
		e["rank"] = 6 if bool(traits.get("standing", false)) else 1
		e["calling"] = "okofor" if bool(traits.get("anchor", false)) and i == 1 else ""
		e["calling_origin"] = e["calling"]
		(e["emotion"] as Dictionary)["morale_current"] = 60 if bool(traits.get("steady", false)) else 30


static func _packs(rt: FlowRuntime) -> Array:
	var p := EarningsService.plan(_stage(rt), ConfigService.get_rewards_cfg(rt.config_service))
	return [int(p["scaled_ase"]), int(p["scaled_ekwan"])]


static func _max_hp(rt: FlowRuntime, i: int) -> int:
	for a in SanctumService.get_party_actors_static(rt.flow_ctx.save_data):
		if str(a.get("id", "")) == _id(rt, i):
			return int((a["stats"] as Dictionary)["max_hp"])
	return -1


static func _t_c6_cost_config_block() -> Dictionary:
	var errs: Array = []
	var d := _data()
	var c := StageBondInterruptScript.cost_cfg(d)
	_eq(errs, "shares", c["pack_share"], { "light": 0.10, "heavy": 0.15, "severe": 0.25 })
	_eq(errs, "tending", c["tending_advances"], 1)
	_eq(errs, "discount", [c["traits_needed"], c["anchor_family"], c["steady_statuses"], c["standing_min"]], [2, "anchor", ["grounded", "whole", "radiant"], 6])
	_eq(errs, "flag on since D5", d["stages"]["bond_interrupt"]["enabled"], true)
	var wild := { "stages": { "bond_interrupt": { "cost": { "pack_share": { "light": -1, "severe": 4 }, "tending_advances": 9,
		"discount": { "traits_needed": 0 } } } } }
	var w := StageBondInterruptScript.cost_cfg(wild)
	_eq(errs, "clamps", [w["pack_share"]["light"], w["pack_share"]["heavy"], w["pack_share"]["severe"], w["tending_advances"], w["traits_needed"]],
		[0.0, 0.15, 1.0, 3, 1])
	_eq(errs, "missing block reads p1 defaults", StageBondInterruptScript.cost_cfg({}), c)
	return _res(errs)


## p1 group 6 loss table (S1 22/2, S6 156/18, S9 408/48), Ase up with at least 1, Ekwan down (D-20, D-47).
static func _t_c6_loss_table_and_rounding() -> Dictionary:
	var errs: Array = []
	var table: Array = [[22, 2, [3, 0], [4, 0], [6, 0]], [156, 18, [16, 1], [24, 2], [39, 4]], [408, 48, [41, 4], [62, 7], [102, 12]]]
	for row: Array in table:
		var got: Array = []
		for s: float in [0.10, 0.15, 0.25]:
			got.append([EarningsService.lost_share(int(row[0]), s, true), EarningsService.lost_share(int(row[1]), s, false)])
		_eq(errs, "pack %d/%d" % [row[0], row[1]], got, [row[2], row[3], row[4]])
	_eq(errs, "Ase at least 1 when held", [EarningsService.lost_share(1, 0.10, true), EarningsService.lost_share(3, 0.10, true)], [1, 1])
	_eq(errs, "Ekwan rounds down to 0", [EarningsService.lost_share(9, 0.10, false), EarningsService.lost_share(3, 0.25, false)], [0, 0])
	_eq(errs, "exact products do not round up", [EarningsService.lost_share(20, 0.15, true), EarningsService.lost_share(40, 0.10, true)], [3, 4])
	_eq(errs, "none held loses 0", [EarningsService.lost_share(0, 0.25, true), EarningsService.lost_share(-5, 0.25, true)], [0, 0])
	_eq(errs, "never more than held", EarningsService.lost_share(2, 1.0, true), 2)
	return _res(errs)


## Five loss-table cells through the real handler: band by cause with no trait, the row written, the packs lower.
static func _t_c6_handler_loss_by_band() -> Dictionary:
	var errs: Array = []
	var cases: Array = [[22, 2, "fear", [3, 0]], [156, 18, "damage", [24, 2]], [408, 48, "both", [102, 12]], [156, 18, "both", [39, 4]], [408, 48, "fear", [41, 4]]]
	for c: Array in cases:
		var rt := _rt_c6(int(c[0]), int(c[1]), str(c[2]))
		var turn := int(_pending(rt)["turn"])
		_eq(errs, "%s: no error" % str(c), _answer(rt, "rescue").error_code, "")
		var row: Dictionary = (_stage(rt)["earnings"] as Array).back()
		_eq(errs, "%s: loss row" % str(c), [row["id"], row["source"], row["kind"], row["ase"], row["ekwan"], row["scaled"], row["keep_on_defeat"]],
			["rescue:%d:%s" % [turn, _id(rt, 0)], "loss", "rescue", -int(c[3][0]), -int(c[3][1]), true, false])
		_eq(errs, "%s: packs" % str(c), _packs(rt), [int(c[0]) - int(c[3][0]), int(c[1]) - int(c[3][1])])
	return _res(errs)


## An empty pack loses 0 and writes no row; the rescue still goes through, with the tending.
static func _t_c6_empty_pack_still_rescues() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(0, 0, "both")
	_eq(errs, "no error", _answer(rt, "rescue").error_code, "")
	_eq(errs, "no row", _stage(rt)["earnings"], [])
	_eq(errs, "stop ended", _map(rt).has(StageBondInterruptScript.PENDING_KEY), false)
	_eq(errs, "no health cost", _lost(rt, 0), 90)
	_eq(errs, "tending still armed", _map(rt).get(StageBondInterruptScript.TENDING_KEY, 0), 1)
	var rt2 := _rt_c6(0, 5, "fear")
	_answer(rt2, "rescue")
	_eq(errs, "Ase missing, Ekwan rounds to 0: no row", _stage(rt2)["earnings"].size(), 1)
	return _res(errs)


## A rescue costs no health (D-152), for each cause; the pack share and the tending Advance still apply.
static func _t_c6_rescue_costs_no_health() -> Dictionary:
	var errs: Array = []
	for row: Array in [["fear", [16, 1]], ["damage", [24, 2]], ["both", [39, 4]]]:
		var cause := str(row[0])
		var rt := _rt_c6(156, 18, cause)
		var before := _health(rt)
		_eq(errs, "%s: no error" % cause, _answer(rt, "rescue").error_code, "")
		_eq(errs, "%s: stage damage and health" % cause, _health(rt), before)
		_eq(errs, "%s: pack share" % cause, _packs(rt), [156 - int(row[1][0]), 18 - int(row[1][1])])
		_eq(errs, "%s: tending armed" % cause, _map(rt).get(StageBondInterruptScript.TENDING_KEY, 0), 1)
		var pos := JSON.stringify(_map(rt)["party_pos"])
		_adv(rt, 6)
		_eq(errs, "%s: the tending Advance takes no step" % cause, JSON.stringify(_map(rt)["party_pos"]), pos)
		_eq(errs, "%s: health after the tending Advance" % cause, _health(rt), before)
	return _res(errs)


## Each party Echo's spawn health as one string.
static func _health(rt: FlowRuntime) -> String:
	var actors := SanctumService.get_party_actors_static(rt.flow_ctx.save_data).map(
		func(a: Dictionary) -> Array: return [a["id"], a["current_hp"], a["stats"]["max_hp"]])
	return JSON.stringify(actors)


## Band by cause, and the discount: two of three traits drop one band; light is the floor; the rescued Echo is not
## part of "steady". Pure plan on real Echoes.
static func _t_c6_band_and_discount() -> Dictionary:
	var errs: Array = []
	var d := _data()
	var roster: Array = [_echo(d, 0, 1, 0), _echo(d, 1, 1, 0), _echo(d, 2, 1, 0)]
	var save := { "sanctum": { "roster": roster, "active_party_ids": roster.map(func(e: Dictionary) -> String: return str(e["id"])) } }
	var rec := { "echo_id": str(roster[0]["id"]) }
	var plan := func(cause: String, traits: Dictionary) -> String:
		_set_traits(roster, traits)
		rec["cause"] = cause
		return str(StageBondInterruptScript.rescue_cost_plan(rec, save, d)["band"])
	_eq(errs, "by cause", [plan.call("fear", {}), plan.call("damage", {}), plan.call("both", {}), plan.call("", {})], ["light", "heavy", "severe", "light"])
	var sets: Array = [{}, { "anchor": true }, { "steady": true }, { "standing": true }, { "anchor": true, "steady": true },
		{ "anchor": true, "standing": true }, { "steady": true, "standing": true }, { "anchor": true, "steady": true, "standing": true }]
	_eq(errs, "heavy with 0, 1, 2, 3 traits", sets.map(func(s: Dictionary) -> String: return plan.call("damage", s)),
		["heavy", "heavy", "heavy", "heavy", "light", "light", "light", "light"])
	_eq(errs, "severe drops one step only", [plan.call("both", sets[4]), plan.call("both", sets[7])], ["heavy", "heavy"])
	_eq(errs, "light is the floor", plan.call("fear", sets[7]), "light")
	_set_traits(roster, { "steady": true })
	var traits: Dictionary = StageBondInterruptScript.cost_traits(str(roster[0]["id"]), roster, d, StageBondInterruptScript.cost_cfg(d))
	_eq(errs, "traits read", traits, { "anchor": false, "steady": true, "standing": false })
	(roster[0]["emotion"] as Dictionary)["morale_current"] = 5
	_eq(errs, "a hollow rescued Echo keeps the party steady", StageBondInterruptScript.cost_traits(str(roster[0]["id"]), roster, d,
		StageBondInterruptScript.cost_cfg(d))["steady"], true)
	(roster[2]["emotion"] as Dictionary)["morale_current"] = 30
	_eq(errs, "one unsteady other: not steady", StageBondInterruptScript.cost_traits(str(roster[0]["id"]), roster, d,
		StageBondInterruptScript.cost_cfg(d))["steady"], false)
	var rt := _rt_c6(156, 18, "damage", { "anchor": true, "standing": true })
	_answer(rt, "rescue")
	_eq(errs, "handler: discounted heavy pays light", _packs(rt), [156 - 16, 18 - 1])
	return _res(errs)


## The tending Advance: no step, turn_count rises, the cooldown does not count it; the next Advance walks.
static func _t_c6_tending_advance_is_a_pause() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(10, 0)
	_answer(rt, "rescue")
	var em := _map(rt)
	_eq(errs, "armed", [em.get(StageBondInterruptScript.TENDING_KEY, 0), em.get(StageBondInterruptScript.COOLDOWN_KEY, 0)], [1, 3])
	var turn := int(em["turn_count"])
	var pos: Dictionary = (em["party_pos"] as Dictionary).duplicate()
	_eq(errs, "tending verdict", _adv(rt, 6), "advanced")
	em = _map(rt)
	_eq(errs, "no step", [(em["last_traveled_path"] as Array).size(), em["party_pos"], int(em["last_commitment_depth"])], [0, pos, 0])
	_eq(errs, "turn_count rises normally", int(em["turn_count"]), turn + 1)
	_eq(errs, "cooldown not counted", em.get(StageBondInterruptScript.COOLDOWN_KEY, 0), 3)
	_eq(errs, "tending spent", em.has(StageBondInterruptScript.TENDING_KEY), false)
	_adv(rt, 7)
	em = _map(rt)
	_eq(errs, "next Advance walks", (em["last_traveled_path"] as Array).size() > 0, true)
	_eq(errs, "and counts", em.get(StageBondInterruptScript.COOLDOWN_KEY, 0), 2)
	return _res(errs)


## The cost writes no turn_count and leaves the escape-roll seed path as it was; the read site is unchanged.
static func _t_c6_turn_count_and_escape_seed() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(156, 18, "both")
	var before := "stage.escape.%s.%d" % [rt.flow_ctx.stage_id, int(_map(rt)["turn_count"])]
	_answer(rt, "rescue")
	_eq(errs, "seed path unchanged by the cost", "stage.escape.%s.%d" % [rt.flow_ctx.stage_id, int(_map(rt)["turn_count"])], before)
	var src := FileAccess.get_file_as_string("res://core/runtime/controllers/VentureController.gd")
	_eq(errs, "escape seed read site", src.contains("\"stage.escape.%s.%d\" % [flow_ctx.stage_id, turn_count]"), true)
	var cost_src := FileAccess.get_file_as_string("res://core/realms/StageBondInterrupt.gd")
	_eq(errs, "cost code writes no turn_count", cost_src.contains("[\"turn_count\"] ="), false)
	return _res(errs)


## The pack number changes only in EarningsService: the cost code names no earnings key, no Ase writer and no RNG.
static func _t_c6_loss_through_the_choke_point() -> Dictionary:
	var errs: Array = []
	for path: String in ["res://core/realms/StageBondInterrupt.gd", "res://core/runtime/controllers/VentureController.gd"]:
		var src := FileAccess.get_file_as_string(path)
		var bads: Array = ["\"earnings\"", "add_ase(", "add_ekwan("]
		if path.ends_with("StageBondInterrupt.gd"):
			bads.append_array(["randf(", "randi(", "get_rng_from(", "Time."])
		for bad: String in bads:
			_eq(errs, "%s names %s" % [path.get_file(), bad], src.contains(bad), false)
	var e_src := FileAccess.get_file_as_string("res://core/economy/EarningsService.gd")
	_eq(errs, "the writer logs a loss", e_src.contains("\"earnings.pack_lost\""), true)
	var lg := StructuredLogger.new()
	lg.set_level("off")
	var stage := { "earnings": [EarningsService.make_row("found:x", EarningsService.SOURCE_FOUND, "money", 22, 2)] }
	var out := EarningsService.lose_pack_share(stage, "rescue:1:e", "rescue", 0.10, 0.10, {}, lg, 0)
	_eq(errs, "writer result", out, { "ase": 3, "ekwan": 0, "ase_held": 22, "ekwan_held": 2 })
	var again := EarningsService.lose_pack_share(stage, "rescue:1:e", "rescue", 0.10, 0.10, {}, lg, 0)
	_eq(errs, "same id writes once", [(stage["earnings"] as Array).size(), again["ase"]], [2, 0])
	_eq(errs, "plan source map has no loss part", EarningsService.plan(stage, {})["sources"].has(EarningsService.SOURCE_LOSS), false)
	_eq(errs, "leave settles the loss row", EarningsService.plan(stage, {})["ids"], ["found:x", "rescue:1:e"])
	_eq(errs, "defeat marks the loss row lost", [EarningsService.mark_lost(stage), EarningsService.sums(EarningsService.unsettled(stage["earnings"]))["scaled_ase"]], [2, 0])
	return _res(errs)


static func _t_c6_deterministic_double_run() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for i in 2:
		var rt := _rt_c6(408, 48, "both", { "steady": true })
		_answer(rt, "rescue")
		_adv(rt, 6)
		runs.append(JSON.stringify([rt.flow_ctx.save_data["realms"], rt.flow_ctx.save_data["sanctum"]]))
	_eq(errs, "same save, same result", runs[0] == runs[1], true)
	return _res(errs)


## Abandon takes no cost: same packs, same stage damage, no tending (its price is the bond loss and the bench, C8).
static func _t_c6_abandon_takes_no_cost() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(156, 18, "both")
	_obey(rt)
	var damage := JSON.stringify(HealthService.path_losses(rt.flow_ctx.save_data))
	var earnings := JSON.stringify(_stage(rt)["earnings"])
	_answer(rt, "abandon")
	_eq(errs, "packs", JSON.stringify(_stage(rt)["earnings"]), earnings)
	_eq(errs, "damage", JSON.stringify(HealthService.path_losses(rt.flow_ctx.save_data)), damage)
	_eq(errs, "no tending", _map(rt).has(StageBondInterruptScript.TENDING_KEY), false)
	_eq(errs, "next Advance walks", [_adv(rt, 6), (_map(rt)["last_traveled_path"] as Array).size() > 0], ["advanced", true])
	return _res(errs)


## Flag off: a burnt bonded party with packs walks on; packs, damage beyond the walk, and the tending key stay untouched.
static func _t_c6_flag_off_changes_nothing() -> Dictionary:
	var errs: Array = []
	var out: Array = []
	for with_cost: bool in [false, true]:
		var rt := _rt(2, [[0, 1, 50]], { 0: 90 }, false)
		_stage(rt)["earnings"] = [EarningsService.make_row("found:c6", EarningsService.SOURCE_FOUND, "money", 156, 18)]
		for t in 3:
			_adv(rt, t)
		if with_cost:
			_eq(errs, "answer refused", _resolve(rt, "rescue").error_code != "", true)
		_eq(errs, "no tending key", _map(rt).has(StageBondInterruptScript.TENDING_KEY), false)
		out.append(JSON.stringify(rt.flow_ctx.save_data["realms"]))
	_eq(errs, "a refused answer writes nothing", out[0] == out[1], true)
	return _res(errs)


## The Resolve card numbers ride on the outcome info (Phase D reads them).
static func _t_c6_outcome_info_cost() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(156, 18, "damage")
	_obey(rt)
	var rec := _pending(rt).duplicate(true)
	var stage := _stage(rt)
	StageBondInterruptScript.finish(_map(rt), rt.config_service)
	var out: Dictionary = rt._venture_controller()._bond_interrupt_outcome(rec, "rescue", stage, _map(rt), 5)
	var cost: Dictionary = out["info"].get("cost", {})
	var keys: Array = cost.keys()
	keys.sort()
	_eq(errs, "keys", keys, ["ase_held", "ase_lost", "band", "base_band", "discounted", "ekwan_held", "ekwan_lost", "tending", "traits"])
	_eq(errs, "numbers", [cost["band"], cost["ase_lost"], cost["ekwan_lost"], cost["tending"]], ["heavy", 24, 2, 1])
	var ab: Dictionary = rt._venture_controller()._bond_interrupt_outcome(rec, "abandon", stage, _map(rt), 6)
	_eq(errs, "abandon has no cost info", (ab["info"] as Dictionary).has("cost"), false)
	return _res(errs)


static func _t_c6_tending_key_carried_and_dropped() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(10, 0)
	_answer(rt, "rescue")
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 6)
	_eq(errs, "kept on re-entry", _map(rt).get(StageBondInterruptScript.TENDING_KEY, 0), 1)
	_map(rt)["party_state"] = StageExploreModel.STATE_ESCAPED
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 7)
	_eq(errs, "dropped by a return home", _map(rt).has(StageBondInterruptScript.TENDING_KEY), false)
	return _res(errs)


# ── C7: override and break-away (D-09, D-21, D-26, D-46) ─────────────────────
# Real Echoes, real bonds; the record bands come from the real pull at stop time. Threshold only, no draw.

const _WEAK: Array = [1, "", 35]
const _MEDIUM: Array = [6, "okofor", 70]
const _STRONG: Array = [9, "okofor", 95]


## A runtime stopped for Echo 0 (rank 6, stage damage 30). specs[k] = [rank, calling, strength to Echo 0] for Echo k+1.
## `extra` holds more [i, j, strength] rows. Every Echo has morale 50 and fear 20; `fear` maps index to another fear.
## A negative value n reads as the Echo's refusal threshold + n + 1 (-1 is the threshold).
static func _rt_c7(specs: Array, extra: Array = [], fear: Dictionary = {}) -> FlowRuntime:
	var bonds: Array = extra.duplicate()
	for k in specs.size():
		bonds.append([0, k + 1, int(specs[k][2])])
	var rt := _rt(specs.size() + 1, bonds, { 0: 90 })
	var roster: Array = rt.flow_ctx.save_data["sanctum"]["roster"]
	for i in roster.size():
		var e: Dictionary = roster[i]
		if i > 0:
			e["rank"] = int(specs[i - 1][0])
			e["calling"] = str(specs[i - 1][1])
			e["calling_origin"] = e["calling"]
		(e["emotion"] as Dictionary)["morale_current"] = 50
		(e["emotion"] as Dictionary)["fear_current"] = 20
	for i in fear:
		(roster[int(i)]["emotion"] as Dictionary)["fear_current"] = int(BondService.distress_of(roster[int(i)], {}, _data())["threshold"]) + int(fear[i]) + 1 if int(fear[i]) < 0 else int(fear[i])
	_adv(rt)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	return rt


static func _bands(rt: FlowRuntime) -> Array:
	return (_pending(rt).get("candidates", []) as Array).map(func(c: Dictionary) -> Array: return [str(c["band"]), bool(c["reluctant"])])


## The outcome the handler builds, read directly (the handler returns only the snapshot).
static func _answer_info(rt: FlowRuntime, choice: String, t: int = 5) -> Dictionary:
	var rec := _pending(rt).duplicate(true)
	StageBondInterruptScript.finish(_map(rt), rt.config_service)
	return rt._venture_controller()._bond_interrupt_outcome(rec, choice, _stage(rt), _map(rt), t)


static func _override_keys(rt: FlowRuntime) -> Dictionary:
	var out: Dictionary = {}
	var seen: Dictionary = _map(rt).get("stop_events_seen", {})
	for k: String in seen.keys():
		if k.begins_with(StageBondInterruptScript.OVERRIDE_PREFIX):
			out[k] = seen[k]
	return out


static func _all_marks(rt: FlowRuntime) -> Array:
	var out: Array = []
	for e_v in rt.flow_ctx.save_data["sanctum"]["bonds"]:
		out.append_array((e_v as Dictionary).get("marks", []))
	return out


static func _t_c7_weak_obeys() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_WEAK])
	_eq(errs, "fixture: weak, willing", _bands(rt), [["weak", false]])
	_stage(rt)["earnings"] = [EarningsService.make_row("found:c7", EarningsService.SOURCE_FOUND, "money", 156, 18)]
	_eq(errs, "no error", _answer(rt, "abandon").error_code, "")
	_eq(errs, "abandon: friend -10", _str(rt, 0, 1), 25)
	_eq(errs, "left_behind mark", _edge_of(rt, 0, 1)["marks"], [BondService.left_behind_mark(_id(rt, 0))])
	_eq(errs, "no override spent", _override_keys(rt), {})
	_eq(errs, "no cost", [_packs(rt), _map(rt).has(StageBondInterruptScript.TENDING_KEY)], [[156, 18], false])
	var info: Dictionary = _answer_info(_rt_c7([_WEAK]), "abandon")["info"]
	_eq(errs, "info: abandon, no override", [info["situation"], info.has("override"), info.has("cost")], ["distress_abandon", false, false])
	return _res(errs)


## Medium: Keep going becomes the full Go back (situation and cost). The save equals a Go back save, apart from the ceiling
## key and the overrider's emotion (C7b: fear +4, compared separately).
static func _t_c7_medium_overrides_as_go_back() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	var fears: Array = []
	for choice: String in ["abandon", "rescue"]:
		var rt := _rt_c7([_MEDIUM])
		_eq(errs, "%s fixture: medium, willing" % choice, _bands(rt), [["medium", false]])
		_stage(rt)["earnings"] = [EarningsService.make_row("found:c7", EarningsService.SOURCE_FOUND, "money", 156, 18)]
		var ids_before: Array = (rt.flow_ctx.save_data["sanctum"]["active_party_ids"] as Array).duplicate()
		var turn := int(_map(rt)["turn_count"])
		_eq(errs, "%s: no error" % choice, _answer(rt, choice).error_code, "")
		_eq(errs, "%s: party unchanged" % choice, [rt.flow_ctx.save_data["sanctum"]["active_party_ids"], (rt.flow_ctx.save_data["sanctum"]["roster"] as Array).size()], [ids_before, 2])
		_eq(errs, "%s: turn_count unchanged" % choice, int(_map(rt)["turn_count"]), turn)
		if choice == "abandon":
			_eq(errs, "ceiling key spent", _override_keys(rt), { StageBondInterruptScript.OVERRIDE_PREFIX + _id(rt, 1): 1 })
			(_map(rt)["stop_events_seen"] as Dictionary).erase(StageBondInterruptScript.OVERRIDE_PREFIX + _id(rt, 1))
			_eq(errs, "rescue gain, no abandon loss", _str(rt, 0, 1), 78)
			_eq(errs, "no mark", _all_marks(rt), [])
			_eq(errs, "rescue cost taken", [_packs(rt)[0] < 156, _map(rt).get(StageBondInterruptScript.TENDING_KEY, 0)], [true, 1])
		fears.append(_emo(rt, 1)[1])
		var sanctum: Dictionary = (rt.flow_ctx.save_data["sanctum"] as Dictionary).duplicate(true)
		(sanctum["roster"][1] as Dictionary).erase("emotion")
		runs.append(JSON.stringify([sanctum, rt.flow_ctx.save_data["realms"]]))
	_eq(errs, "override save equals the Go back save, overrider emotion aside", runs[0] == runs[1], true)
	_eq(errs, "overrider fear: Go back +4", fears[0], int(fears[1]) + 4)
	var info: Dictionary = _answer_info(_rt_c7([_MEDIUM]), "abandon")["info"]
	_eq(errs, "info: rescue with override", [info["situation"], info["override"], info.has("cost")],
		["distress_rescue", { "echo_id": "echo_0002", "band": "medium", "break_away": false, "fear_delta": 4, "obeyers": [] }, true])
	return _res(errs)


static func _t_c7_strong_writes_break_away() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_STRONG])
	_eq(errs, "fixture: strong, willing", _bands(rt), [["strong", false]])
	var ids_before: Array = (rt.flow_ctx.save_data["sanctum"]["active_party_ids"] as Array).duplicate()
	_answer(rt, "abandon")
	var mark := "break_away:" + _id(rt, 1)
	_eq(errs, "break-away mark names the Echo who acted", _edge_of(rt, 0, 1)["marks"], [mark])
	_eq(errs, "mark helper", BondService.break_away_mark(_id(rt, 1)), mark)
	_eq(errs, "rescue, not abandon", _last_event(rt, 0, 1).get("event_key"), "bond.rescue")
	_eq(errs, "party unchanged", [rt.flow_ctx.save_data["sanctum"]["active_party_ids"], (rt.flow_ctx.save_data["sanctum"]["roster"] as Array).size()], [ids_before, 2])
	var path: String = TestSaveHarness.fresh_save_path("c7_break_away.json")
	if not SaveService.save_to_file(path, rt.flow_ctx.save_data, null, 0):
		return { "ok": false, "error": "save refused" }
	var loaded: Dictionary = SaveService.load_from_file(path, null, 0)["data"]
	TestSaveHarness.remove_save_artifacts(path)
	_eq(errs, "mark after reload", BondService.get_edge(loaded["sanctum"]["bonds"], _id(rt, 0), _id(rt, 1)).get("marks", []), [mark])
	var seen: Dictionary = loaded["realms"]["realm.01"]["stages"][0]["explore_map"]["stop_events_seen"]
	_eq(errs, "ceiling key after reload", int(seen.get(StageBondInterruptScript.OVERRIDE_PREFIX + _id(rt, 1), 0)), 1)
	var out: Dictionary = _answer_info(_rt_c7([_STRONG]), "abandon")
	_eq(errs, "info override", out["info"]["override"], { "echo_id": "echo_0002", "band": "strong", "break_away": true, "fear_delta": 8, "obeyers": [] })
	_eq(errs, "one mark in the outcome", (out["marks_add"] as Array).size(), 1)
	return _res(errs)


## Own fear at the refusal level makes the medium friend reluctant: Keep going is obeyed.
static func _t_c7_reluctant_medium_does_not_override() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_STRONG], [], { 1: -1 })
	var bands := _bands(rt)
	_eq(errs, "fixture: reluctant, band medium or strong", [bool(bands[0][1]), str(bands[0][0]) in ["medium", "strong"]], [true, true])
	_eq(errs, "stop is for Echo 0", _pending(rt).get("echo_id", ""), _id(rt, 0))
	_answer(rt, "abandon")
	_eq(errs, "abandon went through", [_str(rt, 0, 1), _edge_of(rt, 0, 1)["marks"]], [85, [BondService.left_behind_mark(_id(rt, 0))]])
	_eq(errs, "no override spent", _override_keys(rt), {})
	return _res(errs)


## Advances until a bond stop waits (at most 6). Returns the stopped Echo id or "".
static func _until_stop(rt: FlowRuntime, t0: int) -> String:
	for k in 6:
		_adv(rt, t0 + k)
		if not _pending(rt).is_empty():
			rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, t0 + 10)
			return str(_pending(rt)["echo_id"])
	return ""


## One override per Echo per path: Echo 1 overrides at the first stop; at a second stop on the same path it obeys,
## while Echo 3, who has not overridden, still can. A return home resets the count (D-82).
static func _t_c7_ceiling_one_per_echo_per_path() -> Dictionary:
	var errs: Array = []
	for with_third: bool in [false, true]:
		var specs: Array = [_MEDIUM, [6, "", 0]]
		var extra: Array = [[1, 2, 70]]
		if with_third:
			specs.append([6, "okofor", 0])
			extra.append([3, 2, 70])
		var rt := _rt_c7(specs, extra)
		var tag := "third" if with_third else "two"
		_eq(errs, "%s: first stop overridden by Echo 1" % tag, _answer_info(rt, "abandon")["info"].get("override", {}).get("echo_id", ""), _id(rt, 1))
		_set_lost(rt, 2, 90)
		_eq(errs, "%s: second stop for Echo 2" % tag, _until_stop(rt, 10), _id(rt, 2))
		var cands: Array = _pending(rt).get("candidates", [])
		_eq(errs, "%s: Echo 1 still medium and willing" % tag, [str(cands[1]["band"]), bool(cands[1]["reluctant"])], ["medium", false])
		var info: Dictionary = _answer_info(rt, "abandon", 30)["info"]
		if with_third:
			_eq(errs, "third: Echo 3 overrides", info.get("override", {}).get("echo_id", ""), _id(rt, 3))
			_eq(errs, "third: keys", _override_keys(rt), { "override:" + _id(rt, 1): 1, "override:" + _id(rt, 3): 1 })
		else:
			_eq(errs, "two: abandon goes through (70, -2 obeyer price at stop 1, -10)", [info["situation"], info.has("override"), _str(rt, 1, 2), _edge_of(rt, 1, 2)["marks"]],
				["distress_abandon", false, 58, [BondService.left_behind_mark(_id(rt, 2))]])
			_map(rt)["party_state"] = StageExploreModel.STATE_ESCAPED
			StageExploreStateScript._reset_session_state(rt.flow_ctx, 40)
			_eq(errs, "two: ceiling reset by a return home", _override_keys(rt), {})
	return _res(errs)


## Pure pick on real Echoes and bonds: band first, then strength, then the lower id; reluctant, weak, spent, absent skipped.
static func _t_c7_pick_order_and_ceiling() -> Dictionary:
	var errs: Array = []
	var d := _data()
	var party: Array = [_echo(d, 0, 6, 0), _echo(d, 1, 6, 0), _echo(d, 2, 6, 0), _echo(d, 3, 6, 0)]
	var ids: Array = party.map(func(e: Dictionary) -> String: return str(e["id"]))
	var bonds: Array = [_edge(party[1], party[0], 70), _edge(party[2], party[0], 75), _edge(party[3], party[0], 70)]
	var cfg := _cfg(d)
	var pick := func(rows: Array, used: Dictionary = {}, c: Dictionary = cfg) -> String:
		var cands: Array = []
		for r: Array in rows:
			cands.append({ "echo_id": ids[int(r[0])] if int(r[0]) >= 0 else "echo_9999", "band": r[1], "reluctant": r[2] })
		return str(BondService.override_pick({ "echo_id": ids[0], "candidates": cands }, party, bonds, c, used).get("echo_id", ""))
	_eq(errs, "higher strength", pick.call([[1, "medium", false], [2, "medium", false], [3, "medium", false]]), ids[2])
	_eq(errs, "strong before strength", pick.call([[1, "strong", false], [2, "medium", false]]), ids[1])
	_eq(errs, "tie: lower id", pick.call([[3, "medium", false], [1, "medium", false]]), ids[1])
	_eq(errs, "spent skipped", pick.call([[1, "medium", false], [2, "medium", false], [3, "medium", false]], { ids[2]: 1 }), ids[1])
	_eq(errs, "reluctant skipped", pick.call([[2, "strong", true], [3, "medium", false]]), ids[3])
	_eq(errs, "weak never", pick.call([[1, "weak", false]]), "")
	_eq(errs, "not in party", pick.call([[-1, "strong", false]]), "")
	var c0 := cfg.duplicate(true)
	(c0["pull"] as Dictionary)["override_max_per_echo"] = 0
	_eq(errs, "ceiling 0: none", pick.call([[1, "strong", false]], {}, c0), "")
	var c2 := cfg.duplicate(true)
	(c2["pull"] as Dictionary)["override_max_per_echo"] = 2
	_eq(errs, "ceiling 2: second override", pick.call([[2, "medium", false]], { ids[2]: 1 }, c2), ids[2])
	_eq(errs, "result shape", BondService.override_pick({ "echo_id": ids[0], "candidates": [{ "echo_id": ids[1], "band": "strong", "reluctant": false }] }, party, bonds, cfg, {}),
		{ "echo_id": ids[1], "band": "strong", "break_away": true })
	return _res(errs)


## Two medium friends through the real handler: equal strength gives the lower id, higher strength wins; twice the same.
static func _t_c7_tie_break_through_the_handler() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for i in 2:
		var rt := _rt_c7([_MEDIUM, _MEDIUM])
		_eq(errs, "fixture: two medium", _bands(rt), [["medium", false], ["medium", false]])
		_eq(errs, "equal strength: lower id", _answer_info(rt, "abandon")["info"]["override"]["echo_id"], _id(rt, 1))
		runs.append(JSON.stringify([rt.flow_ctx.save_data["sanctum"], _map(rt)]))
	_eq(errs, "deterministic", runs[0] == runs[1], true)
	var rt2 := _rt_c7([_MEDIUM, [6, "okofor", 75]])
	_eq(errs, "fixture: 75 also medium", _bands(rt2), [["medium", false], ["medium", false]])
	_eq(errs, "higher strength wins", _answer_info(rt2, "abandon")["info"]["override"]["echo_id"], _id(rt2, 2))
	return _res(errs)


## D-21: no Echo acts against Go back. No override record, no break-away mark, the normal rescue.
static func _t_c7_go_back_is_never_overridden() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_MEDIUM, _STRONG])
	_eq(errs, "fixture: medium and strong", _bands(rt), [["medium", false], ["strong", false]])
	var info: Dictionary = _answer_info(rt, "rescue")["info"]
	_eq(errs, "plain rescue", [info["situation"], info.has("override")], ["distress_rescue", false])
	_eq(errs, "no ceiling key", _override_keys(rt), {})
	_eq(errs, "no mark", _all_marks(rt), [])
	return _res(errs)


# ── C7b: the override price (D-79, D-78, D-09, D-21) ─────────────────────────
# Real Echoes and bonds. Echo 1 overrides; Echo 2 (rank 1, strength 35 to Echo 0) obeys with band weak.

const _OBEYER_PAIR := 20


## Echo 1 = o_spec, Echo 2 = _WEAK. `g_to_o` is the Echo 2 / Echo 1 strength, or null for no pair record.
static func _rt_c7b(o_spec: Array = _MEDIUM, g_to_o: Variant = _OBEYER_PAIR, fear: Dictionary = {}) -> FlowRuntime:
	return _rt_c7([o_spec, _WEAK], [] if g_to_o == null else [[1, 2, int(g_to_o)]], fear)


static func _drift_cause(rt: FlowRuntime, i: int) -> String:
	return str((rt.flow_ctx.save_data["sanctum"]["roster"][i]["emotion"] as Dictionary).get("_last_drift", {}).get("cause", ""))


static func _keys_on(rt: FlowRuntime, i: int, j: int) -> Array:
	return (_edge_of(rt, i, j).get("events", []) as Array).map(func(e: Dictionary) -> String: return str(e.get("event_key", "")))


static func _t_c7b_config_block() -> Dictionary:
	var errs: Array = []
	var cs := ConfigService.new()
	cs.load_balance()
	var cfg := ConfigService.get_bond_cfg(cs)
	_eq(errs, "shipped", BondService.situation_numbers(cfg, "override"),
		{ "fear_medium": 4, "fear_strong": 8, "obeyer_drop_medium": -2, "obeyer_drop_strong": -4 })
	_eq(errs, "missing block reads defaults", BondService.situation_numbers({}, "override")["fear_strong"], 8)
	var wild := { "situations": { "override": { "fear_medium": 99, "fear_strong": -3, "obeyer_drop_medium": -50, "obeyer_drop_strong": 5 } } }
	_eq(errs, "clamps", BondService.situation_numbers(wild, "override"),
		{ "fear_medium": 12, "fear_strong": 0, "obeyer_drop_medium": -6, "obeyer_drop_strong": 0 })
	_eq(errs, "not exempt", "bond.override" in (_data()["sanctum"]["bond_limits"]["exempt_events"] as Array), false)
	_eq(errs, "visible", "bond.override" in BondService.VISIBLE_EVENT_KEYS, true)
	return _res(errs)


static func _t_c7b_medium_price() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7b()
	_eq(errs, "fixture: medium overrider, weak obeyer", _bands(rt), [["medium", false], ["weak", false]])
	var ids_before: Array = (rt.flow_ctx.save_data["sanctum"]["active_party_ids"] as Array).duplicate()
	var turn := int(_map(rt)["turn_count"])
	_eq(errs, "no error", _answer(rt, "abandon").error_code, "")
	_eq(errs, "obeyer pair -2", _str(rt, 1, 2), _OBEYER_PAIR - 2)
	var ev := _last_event(rt, 1, 2)
	_eq(errs, "obeyer event", [ev.get("event_key"), ev.get("reason"), ev.get("delta"), ev.has("clamped")], ["bond.override", "override", -2, false])
	_eq(errs, "overrider fear 20 - 2 witness + 4", _emo(rt, 1)[1], 22)
	_eq(errs, "fear written by EmotionService", _drift_cause(rt, 1), "bond.override")
	_eq(errs, "rescue still applied", _last_event(rt, 0, 1).get("event_key"), "bond.rescue")
	_eq(errs, "turn_count unchanged", int(_map(rt)["turn_count"]), turn)
	_eq(errs, "party unchanged", [rt.flow_ctx.save_data["sanctum"]["active_party_ids"], (rt.flow_ctx.save_data["sanctum"]["roster"] as Array).size()], [ids_before, 3])
	_eq(errs, "no mark", _all_marks(rt), [])
	var info: Dictionary = _answer_info(_rt_c7b(), "abandon")["info"]
	_eq(errs, "info override", info["override"], { "echo_id": "echo_0002", "band": "medium", "break_away": false, "fear_delta": 4,
		"obeyers": [{ "echo_id": "echo_0003", "delta": -2 }] })
	return _res(errs)


static func _t_c7b_strong_price_keeps_break_away() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7b(_STRONG)
	_eq(errs, "fixture: strong overrider, weak obeyer", _bands(rt), [["strong", false], ["weak", false]])
	_answer(rt, "abandon")
	_eq(errs, "obeyer pair -4", _str(rt, 1, 2), _OBEYER_PAIR - 4)
	_eq(errs, "obeyer event", [_last_event(rt, 1, 2).get("event_key"), _last_event(rt, 1, 2).get("delta")], ["bond.override", -4])
	_eq(errs, "overrider fear 20 - 2 + 8", _emo(rt, 1)[1], 26)
	_eq(errs, "fear cause", _drift_cause(rt, 1), "bond.override")
	_eq(errs, "break-away mark still written", _edge_of(rt, 0, 1)["marks"], ["break_away:" + _id(rt, 1)])
	_eq(errs, "info", _answer_info(_rt_c7b(_STRONG), "abandon")["info"]["override"]["obeyers"], [{ "echo_id": "echo_0003", "delta": -4 }])
	return _res(errs)


static func _t_c7b_party_of_two_has_no_obeyer() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_MEDIUM])
	var bonds_n := (rt.flow_ctx.save_data["sanctum"]["bonds"] as Array).size()
	_eq(errs, "no error", _answer(rt, "abandon").error_code, "")
	_eq(errs, "fear +4 still applies", [_emo(rt, 1)[1], _drift_cause(rt, 1)], [22, "bond.override"])
	_eq(errs, "no pair created", (rt.flow_ctx.save_data["sanctum"]["bonds"] as Array).size(), bonds_n)
	_eq(errs, "no bond.override event", _keys_on(rt, 0, 1).has("bond.override"), false)
	return _res(errs)


static func _t_c7b_obeyer_without_pair_skipped() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7b(_MEDIUM, null)
	_eq(errs, "fixture", _bands(rt), [["medium", false], ["weak", false]])
	_answer(rt, "abandon")
	_eq(errs, "no pair record created", _edge_of(rt, 1, 2).is_empty(), true)
	_eq(errs, "fear +4", _emo(rt, 1)[1], 22)
	_eq(errs, "info: no obeyer", _answer_info(_rt_c7b(_MEDIUM, null), "abandon")["info"]["override"]["obeyers"], [])
	return _res(errs)


## D-78, D-79: on an override the Keeper forced nobody. A reluctant candidate takes no forced drop, no morale drop and
## no split roll. With band weak it is an obeyer and takes the override drop.
static func _t_c7b_reluctant_candidate_obeys_on_override() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_MEDIUM, [6, "", 0]], [[1, 2, _OBEYER_PAIR]])
	_eq(errs, "fixture: second candidate reluctant and weak", _bands(rt), [["medium", false], ["weak", true]])
	var morale: int = _emo(rt, 2)[0]
	_answer(rt, "abandon")
	_eq(errs, "no forced drop toward the rescued Echo", [_str(rt, 0, 2), _keys_on(rt, 0, 2)], [0, []])
	_eq(errs, "no forced morale drop", _emo(rt, 2)[0], morale)
	_eq(errs, "obeyer drop toward the overrider", _str(rt, 1, 2), _OBEYER_PAIR - 2)
	var out: Dictionary = _answer_info(_rt_c7([_MEDIUM, [6, "", 0]], [[1, 2, _OBEYER_PAIR]]), "abandon")
	var row: Dictionary = (out["info"]["rescuers"] as Array)[1]
	_eq(errs, "row obeyed, no split", [row["result"], row["gain"], row["p"], row["split"]], ["obeyed", 0, 0.0, false])
	_eq(errs, "no split pairs", out["info"]["split_pairs"], [])
	var rt2 := _rt_c7([_MEDIUM, [6, "", 0]], [[1, 2, _OBEYER_PAIR]])
	_answer(rt2, "rescue")
	_eq(errs, "Go back still forces the reluctant Echo", [_str(rt2, 0, 2), _str(rt2, 1, 2)], [-3, _OBEYER_PAIR])
	return _res(errs)


static func _t_c7b_floor_binds() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7b(_MEDIUM, -59)
	_eq(errs, "fixture", _bands(rt), [["medium", false], ["weak", false]])
	_answer(rt, "abandon")
	_eq(errs, "stops at the floor", _str(rt, 1, 2), -60)
	var ev := _last_event(rt, 1, 2)
	_eq(errs, "floor recorded", [ev.get("event_key"), ev.get("delta"), ev.get("clamped")], ["bond.override", -1, { "reason": "floor", "requested": -2, "applied": -1 }])
	return _res(errs)


## The bond answer and the price use the caller's one budget. A pair with -25 already requested in this dispatch takes 0.
static func _t_c7b_cap_shares_the_budget() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7b()
	var rec := _pending(rt).duplicate(true)
	StageBondInterruptScript.finish(_map(rt), rt.config_service)
	var ov := StageBondInterruptScript.claim_override(rec, _map(rt), rt.flow_ctx.save_data, rt.config_service)
	_eq(errs, "override claimed", str(ov.get("echo_id", "")), _id(rt, 1))
	var g_o := "|".join(BondService.canonical_pair(_id(rt, 1), _id(rt, 2)))
	var r_o := "|".join(BondService.canonical_pair(_id(rt, 0), _id(rt, 1)))
	var budget := { g_o: -25 }
	var lg := StructuredLogger.new()
	lg.set_level("off")
	BondConsequenceService.new(rt.flow_ctx, rt.config_service, lg).apply_bond_interrupt(rec, "rescue", _map(rt), budget, 5, ov)
	_eq(errs, "pair unchanged", _str(rt, 1, 2), _OBEYER_PAIR)
	var ev := _last_event(rt, 1, 2)
	_eq(errs, "cap event at 0", [ev.get("event_key"), ev.get("delta"), ev.get("clamped")], ["bond.override", 0, { "reason": "cap", "requested": -2, "applied": 0 }])
	_eq(errs, "budget shared", [budget[g_o], budget[r_o]], [-27, 8])
	return _res(errs)


static func _t_c7b_visible_key_shows_pair() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7b()
	var before: Array = BondService.shown_partners(rt.flow_ctx.save_data["sanctum"]["bonds"], _id(rt, 2))
	_eq(errs, "fixture: pair never met, hidden", [BondService.has_met(_edge_of(rt, 1, 2)), _id(rt, 1) in before], [false, false])
	_answer(rt, "abandon")
	_eq(errs, "shown after the override", _id(rt, 1) in BondService.shown_partners(rt.flow_ctx.save_data["sanctum"]["bonds"], _id(rt, 2)), true)
	return _res(errs)


static func _t_c7b_go_back_and_weak_obey_carry_no_price() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7b()
	_answer(rt, "rescue")
	_eq(errs, "Go back: obeyer pair unchanged", [_str(rt, 1, 2), _keys_on(rt, 1, 2)], [_OBEYER_PAIR, []])
	_eq(errs, "Go back: witness only", [_emo(rt, 1)[1], _drift_cause(rt, 1)], [18, "bond.rescue.witness"])
	var rt2 := _rt_c7b(_WEAK)
	_eq(errs, "fixture: both weak", _bands(rt2), [["weak", false], ["weak", false]])
	_answer(rt2, "abandon")
	_eq(errs, "weak obey: no override", _override_keys(rt2), {})
	_eq(errs, "weak obey: no bond.override", [_str(rt2, 1, 2), _keys_on(rt2, 1, 2)], [_OBEYER_PAIR, []])
	return _res(errs)


static func _t_c7b_flag_off_changes_nothing() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [[0, 1, 70], [0, 2, 35], [1, 2, _OBEYER_PAIR]], { 0: 90 }, false)
	var before := JSON.stringify(rt.flow_ctx.save_data["sanctum"])
	for k in 4:
		_adv(rt, k)
	_eq(errs, "no stop", _pending(rt).is_empty(), true)
	_eq(errs, "no override key", _override_keys(rt), {})
	_eq(errs, "sanctum unchanged", JSON.stringify(rt.flow_ctx.save_data["sanctum"]) == before, true)
	return _res(errs)


static func _t_c7b_deterministic_double_run() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for i in 2:
		var rt := _rt_c7b(_STRONG)
		_answer(rt, "abandon")
		runs.append(JSON.stringify([rt.flow_ctx.save_data["sanctum"], _map(rt)]))
	_eq(errs, "same save twice", runs[0] == runs[1], true)
	return _res(errs)


## The price can push the overrider to its refusal level. The guard `party:<id>` is set only for the Echo a stop fires
## for, so the overrider is not guarded: after the cooldown a stop may fire for it.
static func _t_c7b_fear_can_cross_refusal() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7b(_MEDIUM, _OBEYER_PAIR, { 1: -3 })
	_eq(errs, "fixture: overrider willing", _bands(rt)[0][1], false)
	var o: Dictionary = rt.flow_ctx.save_data["sanctum"]["roster"][1]
	var threshold := int(BondService.distress_of(o, {}, _data())["threshold"])
	_eq(errs, "fixture: fear 2 below refusal", _emo(rt, 1)[1], threshold - 2)
	_answer(rt, "abandon")
	_eq(errs, "overrider overrode", _override_keys(rt).has(StageBondInterruptScript.OVERRIDE_PREFIX + _id(rt, 1)), true)
	_eq(errs, "fear now at refusal", _emo(rt, 1)[1] >= threshold, true)
	_eq(errs, "overrider in distress by fear", bool(BondService.distress_of(o, {}, _data())["in_distress"]), true)
	var seen: Dictionary = _map(rt).get("stop_events_seen", {})
	_eq(errs, "guards: rescued only", [seen.has("party:" + _id(rt, 0)), seen.has("party:" + _id(rt, 1))], [true, false])
	_eq(errs, "next stop is for the overrider", _until_stop(rt, 10), _id(rt, 1))
	return _res(errs)


## The text of one function: from its head to the two blank lines that end it.
static func _fn_body(src: String, head: String) -> String:
	var from := src.find(head)
	if from < 0:
		return ""
	var to := src.find("\n\n\n", from)
	return src.substr(from, (to - from) if to > 0 else -1)


## The override code is threshold only and never writes the party.
static func _t_c7_no_rng_and_no_party_write() -> Dictionary:
	var errs: Array = []
	var parts: Array = [
		["res://core/sanctum/BondService.gd", "static func override_pick("],
		["res://core/realms/StageBondInterrupt.gd", "static func claim_override("],
		["res://core/runtime/controllers/VentureController.gd", "func _bond_interrupt_outcome("],
		["res://core/sanctum/BondService.gd", "static func _add_override_price("],
	]
	for p: Array in parts:
		var body := _fn_body(FileAccess.get_file_as_string(str(p[0])), str(p[1]))
		_eq(errs, "%s found" % p[1], body.length() > 100, true)
		for bad: String in ["randf", "randi", "EchoFactory", "CampaignSeed", "get_rng_from", "RandomNumberGenerator", "active_party_ids", "\"roster\""]:
			_eq(errs, "%s names %s" % [p[1], bad], body.contains(bad), false)
	return _res(errs)


# ── C8: the benched state (D-26, D-27, D-35, D-36, D-41, D-54) ───────────────
# Real Echoes, real stops raised by the Advance, the real handler and dispatch.

## A party of `n` rank-6 Echoes, every pair friends at 50, stopped for Echo 0 with every candidate weak (no override).
static func _rt_c8(n: int) -> FlowRuntime:
	var bonds: Array = []
	for i in n:
		for j in range(i + 1, n):
			bonds.append([i, j, 50])
	var rt := _rt_c5(n, bonds)
	_obey(rt)
	return rt


static func _bench(rt: FlowRuntime) -> Array:
	return _map(rt).get(StageBondInterruptScript.BENCH_KEY, [])


## Echo 0 abandoned and benched, then a second stop raised for Echo `next`.
static func _rt_second_stop(n: int, next: int) -> FlowRuntime:
	var rt := _rt_c8(n)
	_answer(rt, "abandon")
	_set_lost(rt, next, 90)
	_until_stop(rt, 10)
	_obey(rt)
	return rt


static func _setup_fight(rt: FlowRuntime) -> EncounterContext:
	rt.flow_ctx.encounter_ctx = null
	rt.flow_ctx.encounter_machine = null
	rt.flow_ctx.encounter_id = "realm.01.stage.0"
	var lg := StructuredLogger.new()
	lg.set_level("off")
	EncounterSetupService.new(rt.flow_ctx, rt.config_service, lg).setup(3)
	return rt.flow_ctx.encounter_ctx


static func _spawn_rows(ectx: EncounterContext, faction: String) -> Array:
	var out: Array = []
	for a: Dictionary in ectx.actors:
		if str(a.get("faction", "")) == faction:
			out.append([str(a["id"]), a.get("grid_pos", {}), int(a.get("current_hp", 0))])
	return out


static func _t_c8_abandon_benches_only_that_echo() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(3)
	var roster_ids: Array = (rt.flow_ctx.save_data["sanctum"]["roster"] as Array).map(func(e: Dictionary) -> String: return str(e["id"]))
	var party_before: Array = (rt.flow_ctx.save_data["sanctum"]["active_party_ids"] as Array).duplicate()
	var info: Dictionary = _answer_info(rt, "abandon")["info"]
	_eq(errs, "bench holds Echo 0", _bench(rt), [_id(rt, 0)])
	_eq(errs, "info", [info.get("benched_id"), info.get("all_benched"), info.has("soft_defeat")], [_id(rt, 0), false, false])
	_eq(errs, "party seats unchanged", rt.flow_ctx.save_data["sanctum"]["active_party_ids"], party_before)
	_eq(errs, "roster unchanged", (rt.flow_ctx.save_data["sanctum"]["roster"] as Array).map(func(e: Dictionary) -> String: return str(e["id"])), roster_ids)
	var rt2 := _rt_c8(3)
	_answer(rt2, "abandon")
	_eq(errs, "handler benches too", _bench(rt2), [_id(rt2, 0)])
	_eq(errs, "handler stays on the path", str(rt2.flow_ctx.last_snapshot.get("type", "")), FlowStateIds.STAGE_EXPLORE)
	return _res(errs)


static func _t_c8_rescue_and_override_bench_nobody() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(2)
	var info: Dictionary = _answer_info(rt, "rescue")["info"]
	_eq(errs, "rescue: no bench key", _map(rt).has(StageBondInterruptScript.BENCH_KEY), false)
	_eq(errs, "rescue: no bench info", [info.has("benched_id"), info.has("all_benched")], [false, false])
	var rt2 := _rt_c7([_MEDIUM])
	var info2: Dictionary = _answer_info(rt2, "abandon")["info"]
	_eq(errs, "fixture: override", info2.has("override"), true)
	_eq(errs, "override: no bench key", _map(rt2).has(StageBondInterruptScript.BENCH_KEY), false)
	return _res(errs)


## D-78 note and D-26: a benched Echo is no rescuer and no overrider. A benched friend still lets the stop fire.
## The benched Echo raises no second stop: its guard `party:<id>` holds for the path.
static func _t_c8_benched_echo_is_no_candidate() -> Dictionary:
	var errs: Array = []
	var rt := _rt_second_stop(3, 1)
	_eq(errs, "second stop for Echo 1", str(_pending(rt).get("echo_id", "")), _id(rt, 1))
	_eq(errs, "candidates skip the benched Echo", (_pending(rt)["candidates"] as Array).map(func(c: Dictionary) -> String: return str(c["echo_id"])), [_id(rt, 2)])
	var rt2 := _rt_second_stop(2, 1)
	_eq(errs, "benched friend still lets the stop fire", str(_pending(rt2).get("echo_id", "")), _id(rt2, 1))
	_eq(errs, "no candidate left", _pending(rt2)["candidates"], [])
	var rt3 := _rt_c8(2)
	_answer(rt3, "abandon")
	_eq(errs, "benched Echo still burnt", _lost(rt3, 0) > 0, true)
	_eq(errs, "benched Echo raises no second stop", _until_stop(rt3, 10), "")
	# Override with a medium friend benched: no override, the abandon goes through.
	var rt4 := _rt_c7([_MEDIUM, [6, "", 0]], [[1, 2, 50]])
	StageBondInterruptScript.finish(_map(rt4), rt4.config_service)
	_map(rt4)[StageBondInterruptScript.BENCH_KEY] = [_id(rt4, 1)]
	_map(rt4).erase(StageBondInterruptScript.COOLDOWN_KEY)
	_set_lost(rt4, 2, 90)
	_until_stop(rt4, 10)
	_eq(errs, "fixture: stop for Echo 2", str(_pending(rt4).get("echo_id", "")), _id(rt4, 2))
	_eq(errs, "benched medium friend is no candidate", (_pending(rt4)["candidates"] as Array).map(func(c: Dictionary) -> String: return str(c["echo_id"])).has(_id(rt4, 1)), false)
	return _res(errs)


## The benched Echo has no actor. The others spawn as for a party without her: same ids, cells, health, seeds, terrain.
static func _t_c8_spawn_skips_benched_echo() -> Dictionary:
	var errs: Array = []
	var a := _rt(3, [], {})
	_map(a)[StageBondInterruptScript.BENCH_KEY] = [_id(a, 0)]
	var b := _rt(3, [], {})
	b.flow_ctx.save_data["sanctum"]["active_party_ids"] = [_id(b, 1), _id(b, 2)]
	var c := _rt(3, [], {})
	var ea := _setup_fight(a)
	var eb := _setup_fight(b)
	var ec := _setup_fight(c)
	_eq(errs, "fixture: full party spawns 3", _spawn_rows(ec, "echo").size(), 3)
	_eq(errs, "benched: echoes as the party without her", _spawn_rows(ea, "echo"), _spawn_rows(eb, "echo"))
	_eq(errs, "benched: no actor for her", _spawn_rows(ea, "echo").map(func(r: Array) -> String: return str(r[0])).has(_id(a, 0)), false)
	_eq(errs, "enemies as without her", _spawn_rows(ea, "enemy"), _spawn_rows(eb, "enemy"))
	_eq(errs, "enemies as the full party", _spawn_rows(ea, "enemy"), _spawn_rows(ec, "enemy"))
	_eq(errs, "placement seed", [ea.placement_seed, eb.placement_seed], [ec.placement_seed, ec.placement_seed])
	_eq(errs, "terrain", JSON.stringify(ea.terrain) == JSON.stringify(ec.terrain), true)
	_eq(errs, "pre-fight morale skips her", ea.pre_encounter_morale.keys().has(_id(a, 0)), false)
	return _res(errs)


static func _t_c8_round_snapshot_benched_only_while_benched() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [], { 0: 30 })
	_setup_fight(rt)
	_eq(errs, "no key without a bench", (EncounterSnapshotBuilder.build_round_snapshot(rt.flow_ctx, 4)["data"] as Dictionary).has("benched"), false)
	var a := _rt(3, [], { 1: 30 })
	_map(a)[StageBondInterruptScript.BENCH_KEY] = [_id(a, 1)]
	_setup_fight(a)
	var rows: Array = EncounterSnapshotBuilder.build_round_snapshot(a.flow_ctx, 4)["data"].get("benched", [])
	var max_hp := _max_hp(a, 1)
	# D-162: the out card shows the status word, from the reader the other rows use.
	_eq(errs, "one out card", rows, [{ "id": _id(a, 1), "name": str(a.flow_ctx.save_data["sanctum"]["roster"][1]["name"]),
		"calling_origin": "", "seat": 1, "emotional_status": EmotionStatusLean.status_of(EchoActor.from_echo(a.flow_ctx.save_data["sanctum"]["roster"][1])),
		"hp": max_hp - 30, "max_hp": max_hp, "out_reason": "stayed" }])
	return _res(errs)


## D-41: a benched Echo counts in both started and alive, for the stipend and for the rank.
static func _t_c8_stipend_and_rank_count_benched_home() -> Dictionary:
	var errs: Array = []
	var got: Array = []
	for benched: bool in [false, true]:
		var rt := _rt(3, [], {})
		if benched:
			_map(rt)[StageBondInterruptScript.BENCH_KEY] = [_id(rt, 0)]
		var ectx := _setup_fight(rt)
		var lg := StructuredLogger.new()
		lg.set_level("off")
		var home: Dictionary = StageSettlementService.new(rt.flow_ctx, rt.config_service, rt.econ, lg)._echo_home(
			RealmService.get_active(rt.flow_ctx), ConfigService.get_rewards_cfg(rt.config_service), lg, 3)
		ectx.combat_result = { "victory": true }
		var card: Dictionary = FlowEncounterState.build_final_snapshot(rt.flow_ctx, 6)["data"]
		got.append([int(home["started"]), int(home["alive"]), int(card.get("echoes_survived", -1)), str(card.get("rank", ""))])
	_eq(errs, "no bench: 3 actors", got[0].slice(0, 3), [3, 3, 3])
	_eq(errs, "bench: 2 actors + 1 benched home", got[1].slice(0, 3), [3, 3, 3])
	_eq(errs, "same rank as all home", got[1][3], got[0][3])
	return _res(errs)


## D-41: not a pickup chooser. The debug chooser must stand: the benched Echo opens nothing, another Echo does.
static func _t_c8_pickup_chooser_skips_benched() -> Dictionary:
	var errs: Array = []
	var got: Array = []
	for who: int in [0, 1]:
		var rt := _rt(2, [], {})
		_map(rt)[StageBondInterruptScript.BENCH_KEY] = [_id(rt, 0)]
		var rec := PickupEventService.open_after_win(rt.flow_ctx, "sit.c8", "S", [], FlowStateIds.STAGE_EXPLORE,
			PickupStateTests._finds(PickupDebugTests._IDS4), 5, { "count": 1, "chooser_id": _id(rt, who) })
		got.append(rec.is_empty())
		if who == 1 and not rec.is_empty():
			_eq(errs, "standing list skips her", rec.get("standing_ids", []), [_id(rt, 1)])
	_eq(errs, "benched chooser refused, other opens", got, [true, false])
	return _res(errs)


## D-41: the bench changes neither the party the burn reads nor the party the stance reads.
static func _t_c8_burn_skips_out_and_stance_reads_all() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(2)
	_answer(rt, "abandon")
	var burnable: Array = preload("res://core/realms/StageHazardService.gd")._burnable(rt.flow_ctx.save_data, _map(rt))
	_eq(errs, "only the Echo that is not Out can burn", burnable.map(func(e: Dictionary) -> String: return str(e["id"])), [_id(rt, 1)])
	var stance_ids: Array = TraversalModelTests._adv_service(rt).read_party_echoes().map(func(e: Dictionary) -> String: return str(e.get("id", "")))
	_eq(errs, "stance reads the benched Echo", stance_ids.has(_id(rt, 0)), true)
	return _res(errs)


static func _t_c8_bench_carried_and_dropped() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(2)
	_answer(rt, "abandon")
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 6)
	_eq(errs, "kept on re-entry", _bench(rt), [_id(rt, 0)])
	_map(rt)["party_state"] = StageExploreModel.STATE_ESCAPED
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 7)
	_eq(errs, "dropped by a return home", _map(rt).has(StageBondInterruptScript.BENCH_KEY), false)
	_eq(errs, "next path: a fresh map has no bench", StageExploreModel.make(30, 11, []).has(StageBondInterruptScript.BENCH_KEY), false)
	return _res(errs)


static func _t_c8_bench_cleared_at_sanctum_entry() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(2)
	_answer(rt, "abandon")
	_eq(errs, "benched before the Sanctum", _bench(rt), [_id(rt, 0)])
	_eq(errs, "one stage changed", StageBondInterruptScript.clear_path_state(rt.flow_ctx.save_data), 1)
	_eq(errs, "bench gone", _map(rt).has(StageBondInterruptScript.BENCH_KEY), false)
	_eq(errs, "idempotent", StageBondInterruptScript.clear_path_state(rt.flow_ctx.save_data), 0)
	# The real entry point: benched again, then FlowSanctumState.enter runs the clear and asks for a save.
	var rt2 := _rt_c8(2)
	_answer(rt2, "abandon")
	var state := FlowSanctumState.new()
	state.enter(rt2.flow_ctx, 8)
	_eq(errs, "bench gone after Sanctum enter", _map(rt2).has(StageBondInterruptScript.BENCH_KEY), false)
	_eq(errs, "roster party unchanged", rt2.flow_ctx.save_data["sanctum"]["active_party_ids"].size(), 2)
	return _res(errs)


static func _t_c8_bench_survives_save() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(2)
	_answer(rt, "abandon")
	var path: String = TestSaveHarness.fresh_save_path("c8_bench.json")
	if not SaveService.save_to_file(path, rt.flow_ctx.save_data, null, 0):
		return { "ok": false, "error": "save refused" }
	var loaded: Dictionary = SaveService.load_from_file(path, null, 0)["data"]
	TestSaveHarness.remove_save_artifacts(path)
	_eq(errs, "bench after reload", loaded["realms"]["realm.01"]["stages"][0]["explore_map"].get(StageBondInterruptScript.BENCH_KEY, []), [_id(rt, 0)])
	# D-81: the next Sanctum entry lifts the reloaded bench.
	rt.flow_ctx.save_data = loaded
	FlowSanctumState.new().enter(rt.flow_ctx, 8)
	_eq(errs, "bench gone after Sanctum enter", loaded["realms"]["realm.01"]["stages"][0]["explore_map"].has(StageBondInterruptScript.BENCH_KEY), false)
	return _res(errs)


static func _t_c8_partial_bench_keeps_the_path() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(2)
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	_eq(errs, "party of 2, one benched: still on the path", str(rt.flow_ctx.last_snapshot.get("type", "")), FlowStateIds.STAGE_EXPLORE)
	_eq(errs, "not escaped", str(_map(rt)["party_state"]), StageExploreModel.STATE_EXPLORING)
	_eq(errs, "no pending result", PendingResultService.has_pending(rt.flow_ctx.save_data), false)
	return _res(errs)


## D-27, D-35: every Echo benched ends the path as a forced early leave and a soft defeat.
static func _t_c8_all_benched_forced_leave() -> Dictionary:
	var errs: Array = []
	var rt := _rt_second_stop(2, 1)
	var str_before := _str(rt, 0, 1)
	var turn := int(_map(rt)["turn_count"])
	var shared := int((ConfigService.get_bond_cfg(rt.config_service)["triggers"] as Dictionary)["stage_defeat_shared"])
	var abandon_delta := int(BondService.situation_numbers(ConfigService.get_bond_cfg(rt.config_service), "abandon")["friend"])
	_eq(errs, "fixture: stop for Echo 1, no candidate", [str(_pending(rt).get("echo_id", "")), _pending(rt)["candidates"]], [_id(rt, 1), []])
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	var snap: Dictionary = rt.flow_ctx.last_snapshot
	_eq(errs, "card", [str(snap.get("type", "")), str(snap["data"].get("run_type", ""))], [FlowStateIds.RESOLVE, "all_benched"])
	_eq(errs, "classified as a defeat", PendingResultService.classify(snap), PendingResultService.OUTCOME_DEFEAT)
	var pr := PendingResultService.read(rt.flow_ctx.save_data)
	_eq(errs, "durable result", [pr.get("outcome"), pr.get("source"), pr.get("stage_complete")], ["defeat", "all_benched", false])
	_eq(errs, "bond outcome recorded", (pr.get("bond_outcome", {}) as Dictionary).has("soft_defeat"), true)
	_eq(errs, "shared-defeat trigger on the pair (no abandon change: no candidate)", _str(rt, 0, 1), str_before + shared)
	_eq(errs, "fixture: abandon delta not applied twice", abandon_delta != shared, true)
	var seg: Dictionary = (pr.get("thread_outcome", {}) as Dictionary).get("segment", {})
	_eq(errs, "compromised Thread segment", str(seg.get("quality_tier", "")), "compromised")
	_eq(errs, "no rank on the card", str(snap["data"].get("rank", "x")), "")
	_eq(errs, "path not cleared, party out", [str(_map(rt)["party_state"]), int(_map(rt)["objectives_found"])], [StageExploreModel.STATE_ESCAPED, 0])
	_eq(errs, "turn_count unchanged", int(_map(rt)["turn_count"]), turn)
	_eq(errs, "both benched until the path ends", _bench(rt), [_id(rt, 0), _id(rt, 1)])
	_eq(errs, "one-shot fields cleared after publish", [rt.flow_ctx.pending_scout_return_ase, rt.flow_ctx.pending_scout_return_settle_outcome], [0, ""])
	_eq(errs, "both Echoes out on the card", _out_ids(snap["data"]), [_id(rt, 0), _id(rt, 1)])
	_eq(errs, "thread_marked read from the compromised segment", snap["data"].get("thread_marked"), true)
	return _res(errs)


## D-162: the forced-leave rows carry the health the fight bar would show, and a reload gives it back as int.
## A player leave carries it too (V2-PROG-017 step 9).
static func _t_d162_forced_leave_rows_carry_health() -> Dictionary:
	var errs: Array = []
	var rt := _rt_second_stop(2, 1)
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	var want: Array = []
	for i in 2:
		var max_hp := _max_hp(rt, i)
		var hp := max_hp - _lost(rt, i)
		want.append([hp, max_hp])
	_eq(errs, "fixture: an Echo is hurt", want[0][0] < want[0][1], true)
	_eq(errs, "live card", _row_health(rt.flow_ctx.last_snapshot["data"]), want)
	rt.flow_ctx.save_data["flow"]["pending_result"] = JSON.parse_string(JSON.stringify(PendingResultService.read(rt.flow_ctx.save_data)))
	var replay: Dictionary = PendingResultService.build_snapshot(rt.flow_ctx, 9)["data"]
	_eq(errs, "replayed card", _row_health(replay), want)
	for row: Dictionary in replay["actors"]:
		for key: String in ["hp", "max_hp"]:
			_eq(errs, "replayed %s is int" % key, typeof(row.get(key)), TYPE_INT)
	var leave: Dictionary = VentureResolveSnapshotBuilder.build_scout_return_snapshot(_rt_out_mixed().flow_ctx, 6)["data"]
	_eq(errs, "a player leave card has health", (leave["actors"] as Array).all(func(a: Dictionary) -> bool: return a.has("hp")), true)
	return _res(errs)


static func _row_health(card_data: Dictionary) -> Array:
	return (card_data.get("actors", []) as Array).map(func(a: Dictionary) -> Array:
		return [a.get("hp"), a.get("max_hp")])


static func _out_ids(card_data: Dictionary) -> Array:
	var ids: Array = []
	for a_v in card_data.get("actors", []):
		if (a_v as Dictionary).has("out"):
			ids.append(str((a_v as Dictionary)["id"]))
	return ids


## A 3-Echo path where Echo 0 is benched, then a player leave. Friend pair (0,1) and rival pairs (0,2), (1,2).
static func _rt_out_mixed() -> FlowRuntime:
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, -50], [1, 2, -50]])
	_obey(rt)
	_answer(rt, "abandon")
	return rt


## D-110: the leave card marks the benched Echo out; the others carry no `out` key; no `thread_marked` off the forced leave.
static func _t_d3b1_out_mark_only_on_the_benched_echo() -> Dictionary:
	var errs: Array = []
	var rt := _rt_out_mixed()
	_eq(errs, "fixture: Echo 0 benched", _bench(rt), [_id(rt, 0)])
	StageBondInterruptScript.finish(_map(rt), rt.config_service)
	(rt.config_service._balance["data"]["stages"] as Dictionary)["escape_base_threshold"] = 0
	var data: Dictionary = rt._venture_controller().handle_return_home({}, 30).replacement_snapshot.get("data", {})
	_eq(errs, "player leave card", str(data.get("run_type", "")), "scout_return")
	_eq(errs, "three party rows", (data["actors"] as Array).size(), 3)
	_eq(errs, "only the benched Echo is out", _out_ids(data), [_id(rt, 0)])
	_eq(errs, "out is true", ((data["actors"] as Array)[0] as Dictionary).get("out"), true)
	_eq(errs, "no thread_marked on a player leave", data.has("thread_marked"), false)
	return _res(errs)


## D-110: a fight gives a benched Echo no seat, so the fight card has no row for her (EncounterSetupService.gd:219-234;
## the actors are projected from the fight actors). The builder adds a row with the party-preview fields plus `out`.
static func _t_d3b1_victory_card_adds_the_benched_echo_out_row() -> Dictionary:
	var errs: Array = []
	var rt := _rt_out_mixed()
	_eq(errs, "fixture: Echo 0 benched", _bench(rt), [_id(rt, 0)])
	var ectx := _setup_fight(rt)
	_eq(errs, "fixture: the fight has no actor for her", ectx.actors.any(func(a: Dictionary) -> bool: return str(a.get("id", "")) == _id(rt, 0)), false)
	ectx.combat_result = { "victory": true }
	var card: Dictionary = FlowEncounterState.build_final_snapshot(rt.flow_ctx, 6)["data"]
	_eq(errs, "only the benched Echo is out", _out_ids(card), [_id(rt, 0)])
	for a_v in card["actors"]:
		var a: Dictionary = a_v
		if str(a["id"]) == _id(rt, 0):
			var keys: Array = a.keys()
			keys.sort()
			_eq(errs, "added row fields", keys, ["calling_origin", "emotional_status", "health_low", "hp", "id", "max_hp", "name", "out", "out_reason"])
		else:
			_eq(errs, "fighter %s has no out key" % str(a["id"]), a.has("out"), false)
	_eq(errs, "fighters unchanged: two echo rows with a faction", (card["actors"] as Array).filter(
		func(a: Dictionary) -> bool: return str(a.get("faction", "")) == "echo").size(), 2)
	_eq(errs, "survivor count unchanged (benched counts home)", int(card.get("echoes_survived", -1)), 3)
	return _res(errs)


static func _t_d3b1_no_bench_no_out_key() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [[0, 1, 50], [0, 2, -50]], {})
	var ectx := _setup_fight(rt)
	ectx.combat_result = { "victory": true }
	var card: Dictionary = FlowEncounterState.build_final_snapshot(rt.flow_ctx, 6)["data"]
	_eq(errs, "fight card: no out key", _out_ids(card), [])
	var leave: Dictionary = VentureResolveSnapshotBuilder.build_scout_return_snapshot(rt.flow_ctx, 6)["data"]
	_eq(errs, "leave card: no out key", _out_ids(leave), [])
	_eq(errs, "leave card: no thread_marked", leave.has("thread_marked"), false)
	return _res(errs)


## D-110: `thread_marked` follows the stored segment. A replayed earlier path writes no segment, so it is false.
static func _t_d3b1_thread_marked_read_from_the_segment() -> Dictionary:
	var errs: Array = []
	var rt := _rt_second_stop(2, 1)
	rt.flow_ctx.save_data["realms"]["realm.01"]["current_stage_index"] = 1
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	var data: Dictionary = rt.flow_ctx.last_snapshot["data"]
	var pr := PendingResultService.read(rt.flow_ctx.save_data)
	_eq(errs, "forced leave card", str(data.get("run_type", "")), "all_benched")
	_eq(errs, "fixture: no segment written for the skipped stage", (pr.get("thread_outcome", {}) as Dictionary).get("segment", {}), {})
	_eq(errs, "thread_marked present and false", data.get("thread_marked", "absent"), false)
	var rt2 := _rt_second_stop(2, 1)
	rt2.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	_eq(errs, "compromised segment: true", rt2.flow_ctx.last_snapshot["data"].get("thread_marked", "absent"), true)
	return _res(errs)


## The leave builder is pure: two builds of the forced-leave card are byte-equal, and the party stays unmarked.
static func _t_d3b1_out_and_thread_marked_double_build_stable() -> Dictionary:
	var errs: Array = []
	var rt := _rt_second_stop(2, 1)
	var a := JSON.stringify(VentureResolveSnapshotBuilder.build_scout_return_snapshot(rt.flow_ctx, 9, "all_benched", true), "", true)
	var b := JSON.stringify(VentureResolveSnapshotBuilder.build_scout_return_snapshot(rt.flow_ctx, 9, "all_benched", true), "", true)
	_eq(errs, "double build", a == b, true)
	_eq(errs, "no mark leaked into the party", JSON.stringify(rt.flow_ctx.save_data["sanctum"]).contains("\"out\""), false)
	return _res(errs)


## ANSWERS #87: the packs settle by the usual early-leave roll. The player leave on a twin path gives the same result.
static func _t_c8_all_benched_packs_match_player_leave() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for forced: bool in [true, false]:
		var rt := _rt_c8(2)
		_stage(rt)["earnings"] = [EarningsService.make_row("found:c8", EarningsService.SOURCE_FOUND, "money", 40, 6)]
		_answer(rt, "abandon")
		_set_lost(rt, 1, 90)
		_until_stop(rt, 10)
		var out: FlowActionOutcome
		if forced:
			out = _answer(rt, "abandon", 30)
		else:
			StageBondInterruptScript.finish(_map(rt), rt.config_service)
			(rt.config_service._balance["data"]["stages"] as Dictionary)["escape_base_threshold"] = 0
			out = rt._venture_controller().handle_return_home({}, 30)
		var data: Dictionary = out.replacement_snapshot.get("data", {})
		runs.append([out.transition_to, str(data.get("settle_outcome", "")), int(rt.flow_ctx.save_data["economy"].get("ase", 0)),
			int(rt.flow_ctx.save_data["economy"].get("ekwan", 0)), int(_stage(rt).get("settled_ase", 0)), int(_stage(rt).get("settle_count", 0))])
	_eq(errs, "a roll happened", ["none", "some", "all"].has(runs[0][1]), true)
	_eq(errs, "forced leave = player leave", runs[0], runs[1])
	return _res(errs)


static func _t_c8_all_benched_deterministic_double_run() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for i in 2:
		var rt := _rt_second_stop(2, 1)
		rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
		var sd: Dictionary = rt.flow_ctx.save_data.duplicate(true)
		(sd.get("meta", {}) as Dictionary).erase("last_saved_at_unix")
		(sd.get("meta", {}) as Dictionary).erase("save_generation")
		runs.append(JSON.stringify([sd["sanctum"], sd["realms"], sd["economy"], (sd["flow"] as Dictionary).get("pending_result", {})]))
	_eq(errs, "same save twice", runs[0] == runs[1], true)
	return _res(errs)


static func _t_c8_flag_off_changes_nothing() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], { 0: 90 }, false)
	for k in 4:
		_adv(rt, k)
	_eq(errs, "no bench key", _map(rt).has(StageBondInterruptScript.BENCH_KEY), false)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 4)
	var before := JSON.stringify(rt.flow_ctx.save_data)
	_eq(errs, "abandon refused with the flag off", _resolve(rt, "abandon").error_code, "no_bond_stop")
	_eq(errs, "save byte-equal after the refused answer", JSON.stringify(rt.flow_ctx.save_data) == before, true)
	var ectx := _setup_fight(rt)
	_eq(errs, "both spawn", _spawn_rows(ectx, "echo").size(), 2)
	_eq(errs, "no benched key in the fight snapshot", (EncounterSnapshotBuilder.build_round_snapshot(rt.flow_ctx, 4)["data"] as Dictionary).has("benched"), false)
	return _res(errs)


## The bench code draws nothing and names no RNG; only the shared leave tail reaches the settle roll.
static func _t_c8_no_rng_in_bench_code() -> Dictionary:
	var errs: Array = []
	var parts: Array = [
		["res://core/realms/StageBondInterrupt.gd", "static func bench("],
		["res://core/realms/StageBondInterrupt.gd", "static func out_ids("],
		["res://core/realms/StageBondInterrupt.gd", "static func benched_cards("],
		["res://core/sanctum/BondService.gd", "static func _resolve_soft_defeat("],
		["res://core/sanctum/BondConsequenceService.gd", "func apply_soft_defeat("],
		["res://core/runtime/controllers/VentureController.gd", "func _all_benched_leave("],
		["res://core/runtime/controllers/VentureController.gd", "func _finish_leave("],
	]
	for p: Array in parts:
		var body := _fn_body(FileAccess.get_file_as_string(str(p[0])), str(p[1]))
		_eq(errs, "%s found" % p[1], body.length() > 100, true)
		for bad: String in ["randf", "randi", "EchoFactory", "CampaignSeed", "get_rng", "RandomNumberGenerator", "turn_count"]:
			_eq(errs, "%s names %s" % [p[1], bad], body.contains(bad), false)
	return _res(errs)


# ── D0e-data: `benched: true` on the party_preview row (D-36) ───────────────

static func _pp(rt: FlowRuntime) -> Array:
	return StageExploreSnapshotBuilder.build(rt.flow_ctx, 9)["data"]["party_preview"]


static func _t_d0e_no_bench_no_key_and_byte_equal() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(3)
	var before := JSON.stringify(StageExploreSnapshotBuilder.build(rt.flow_ctx, 9))
	for row: Dictionary in _pp(rt):
		_eq(errs, "no key on %s" % row["id"], row.has("benched"), false)
	_map(rt)[StageBondInterruptScript.BENCH_KEY] = []
	_eq(errs, "an empty bench list changes no byte", JSON.stringify(StageExploreSnapshotBuilder.build(rt.flow_ctx, 9)), before)
	return _res(errs)


static func _t_d0e_key_on_exactly_the_benched_echo_after_abandon() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(3)
	var plain := _pp(rt)
	_answer(rt, "abandon")
	var rows := _pp(rt)
	_eq(errs, "three rows", rows.size(), 3)
	for i in rows.size():
		var row: Dictionary = rows[i]
		_eq(errs, "row %d benched key" % i, row.has("benched"), i == 0)
		if i == 0:
			_eq(errs, "value is true", row["benched"], true)
		else:
			var kept: Dictionary = row.duplicate()
			kept.erase("bond_tags")  # the abandon itself adds the directed left-behind mark
			kept.erase("bond_levels")
			kept.erase("bonds")
			_eq(errs, "row %d is the old row apart from bond fields" % i, JSON.stringify(kept), JSON.stringify(plain[i]))
	return _res(errs)


static func _t_d0e_key_absent_after_the_bench_clears() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(3)
	_answer(rt, "abandon")
	FlowSanctumState.new().enter(rt.flow_ctx, 8)
	for row: Dictionary in _pp(rt):
		_eq(errs, "no key after the Sanctum", row.has("benched"), false)
	var rt2 := _rt_c8(3)
	_answer(rt2, "abandon")
	_map(rt2)["party_state"] = StageExploreModel.STATE_ESCAPED
	StageExploreStateScript._reset_session_state(rt2.flow_ctx, 7)
	for row: Dictionary in _pp(rt2):
		_eq(errs, "no key after a return home", row.has("benched"), false)
	return _res(errs)


static func _t_d0e_second_echo_benched_and_deterministic() -> Dictionary:
	var errs: Array = []
	var rt := _rt_second_stop(3, 1)
	_answer(rt, "abandon", 11)
	var flags: Array = _pp(rt).map(func(r: Dictionary) -> bool: return r.has("benched"))
	_eq(errs, "two of three benched", flags, [true, true, false])
	_eq(errs, "bench order is the save order", _bench(rt), [_id(rt, 0), _id(rt, 1)])
	_eq(errs, "same input, same bytes", JSON.stringify(StageExploreSnapshotBuilder.build(rt.flow_ctx, 9)), JSON.stringify(StageExploreSnapshotBuilder.build(rt.flow_ctx, 9)))
	return _res(errs)


static func _t_d0e_no_rng_in_the_party_preview_bench_code() -> Dictionary:
	var errs: Array = []
	var src := FileAccess.get_file_as_string("res://core/state/flow/states/venture/StageExploreSnapshotBuilder.gd")
	var i := src.find("var pp_benched")
	var body := src.substr(i, src.find("var is_exploring", i) - i)
	_eq(errs, "block found", body.length() > 100, true)
	for bad: String in ["randf", "randi", "EchoFactory", "CampaignSeed", "get_rng", "RandomNumberGenerator", "turn_count"]:
		_eq(errs, "block names %s" % bad, body.contains(bad), false)
	return _res(errs)


# ── C9 fix: the Sanctum is a reset point (D-82) ─────────────────────────────

## Rescue ends the stop for Echo 0, then a return home and a re-entry: the guard is gone, a non-bond key stays, a stop fires again.
static func _t_c9_guards_reset_after_return_home() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	_answer(rt, "rescue")
	var seen: Dictionary = _map(rt)["stop_events_seen"]
	seen["situation:x"] = true
	seen["override:" + _id(rt, 1)] = 1
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 6)
	_eq(errs, "a plain re-entry keeps the guard", (_map(rt)["stop_events_seen"] as Dictionary).has("party:" + _id(rt, 0)), true)
	_eq(errs, "no second stop without a return home", _walk_and_finish(rt, 6), ["", "", "", "", "", ""])
	_map(rt)["party_state"] = StageExploreModel.STATE_ESCAPED
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 7)
	_eq(errs, "guard and count erased, other key stays", (_map(rt)["stop_events_seen"] as Dictionary).keys(), ["situation:x"])
	_eq(errs, "Echo 0 stops again", _walk_and_finish(rt, 1), [_id(rt, 0)])
	_eq(errs, "the guard is written again", (_map(rt)["stop_events_seen"] as Dictionary).has("party:" + _id(rt, 0)), true)
	return _res(errs)


static func _t_c9_guards_reset_on_sanctum_entry() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	_answer(rt, "rescue")
	var seen: Dictionary = _map(rt)["stop_events_seen"]
	seen["situation:x"] = true
	seen["override:" + _id(rt, 1)] = 1
	rt.flow_ctx.save_request = false
	FlowSanctumState.new().enter(rt.flow_ctx, 8)
	_eq(errs, "guard and count erased, other key stays", (_map(rt)["stop_events_seen"] as Dictionary).keys(), ["situation:x"])
	_eq(errs, "a save was asked for", rt.flow_ctx.save_request, true)
	_eq(errs, "idempotent", StageBondInterruptScript.clear_path_state(rt.flow_ctx.save_data), 0)
	FlowSanctumState.new().enter(rt.flow_ctx, 9)
	_eq(errs, "a second entry changes nothing", (_map(rt)["stop_events_seen"] as Dictionary).keys(), ["situation:x"])
	HealthService.depart(rt.flow_ctx.save_data, "next", {}, 0)
	_eq(errs, "the old loss does not count on the next path", HealthService.path_losses(rt.flow_ctx.save_data), {})
	_set_lost(rt, 0, _lost(rt, 0) + 30)
	_eq(errs, "Echo 0 stops again (tending Advance, then cooldown 3)", _walk_and_finish(rt, 5), ["", "", "", "", _id(rt, 0)])
	return _res(errs)


## The distressed Echo left the party while the stop waited. The re-entry drops the record and gives back the held popup.
static func _t_c9_stale_stop_dropped() -> Dictionary:
	var errs: Array = []
	var sit: Dictionary = SituationModel.make("sit.npc", SituationModel.TYPE_NPC, 2, 5, 901, false)
	sit["revealed"] = true
	var rt := _rt_stopped([sit], TraversalModelTests._corridor_terrain(30, 11, 5))
	var bond_before := JSON.stringify(rt.flow_ctx.save_data["sanctum"]["bonds"])
	var earnings_before := JSON.stringify(_stage(rt)["earnings"])
	var damage_before := _lost(rt, 0)
	_eq(errs, "popup held in the record", _pending(rt).get("deferred_situation_id", ""), "sit.npc")
	rt.flow_ctx.save_data["sanctum"]["active_party_ids"] = [_id(rt, 1)]
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 6)
	_eq(errs, "record dropped", _map(rt).has(StageBondInterruptScript.PENDING_KEY), false)
	_eq(errs, "popup given back", _map(rt)["pending_situation_id"], "sit.npc")
	_eq(errs, "nobody benched", _map(rt).has(StageBondInterruptScript.BENCH_KEY), false)
	_eq(errs, "no cooldown", _map(rt).has(StageBondInterruptScript.COOLDOWN_KEY), false)
	_eq(errs, "no bond change", JSON.stringify(rt.flow_ctx.save_data["sanctum"]["bonds"]), bond_before)
	_eq(errs, "no pack cost", JSON.stringify(_stage(rt)["earnings"]), earnings_before)
	_eq(errs, "no damage tick", _lost(rt, 0), damage_before)
	_eq(errs, "Advance is not refused", _adv(rt, 7) != "bond_pending", true)
	var kept := _rt_stopped()
	StageExploreStateScript._reset_session_state(kept.flow_ctx, 6)
	_eq(errs, "control: a present Echo keeps its record", _pending(kept).is_empty(), false)
	return _res(errs)


## Replay stage (run_count 1, factor 0.35): the loss row holds BASE units; the card shows the scaled loss; the paid amount is scaled once.
static func _t_c9_replay_loss_row_base_and_paid() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(100, 0, "damage")
	rt.flow_ctx.save_data["realms"]["realm.01"]["run_count"] = 1
	var info: Dictionary = _answer_info(rt, "rescue")["info"]
	var loss: Dictionary = (_stage(rt)["earnings"] as Array).back()
	_eq(errs, "card shows the scaled loss (base 15)", info["cost"]["ase_lost"], 5)
	_eq(errs, "loss row holds base units", [loss["source"], loss["ase"]], ["loss", -15])
	var fx := ActiveStageService.get_payout_factors(rt.flow_ctx, rt.config_service)
	_eq(errs, "replay factor", fx["replay_factor"], 0.35)
	var k: float = float(fx["realm_scale"]) * float(fx["replay_factor"])
	var plan := EarningsService.plan(_stage(rt), ConfigService.get_rewards_cfg(rt.config_service))
	_eq(errs, "open base sum is 85", plan["scaled_ase"], 85)
	var paid := RewardCalc.round_payout(float(plan["scaled_ase"]) * k)
	_eq(errs, "paid amount is the scaled sum", paid, RewardCalc.round_payout(85.0 * k))
	_eq(errs, "paid differs from the base sum", paid != 85, true)
	return _res(errs)


## A defeat after a rescue marks the loss row lost through the real path, and reports the scaled amount once.
static func _t_c9_defeat_marks_rescue_loss_row_lost() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(100, 0, "damage")
	rt.flow_ctx.save_data["realms"]["realm.01"]["run_count"] = 1
	_answer(rt, "rescue")
	_setup_fight(rt)
	var fx := ActiveStageService.get_payout_factors(rt.flow_ctx, rt.config_service)
	var want := RewardCalc.round_payout(85.0 * float(fx["realm_scale"]) * float(fx["replay_factor"]))
	var lost := ActiveStageService.lose_unsettled_packs(rt.flow_ctx, 9)
	_eq(errs, "found row and loss row lost", lost, 2)
	var flags: Array = (_stage(rt)["earnings"] as Array).map(func(r: Dictionary) -> bool: return bool(r.get("lost", false)))
	_eq(errs, "every row marked lost", flags, [true, true])
	_eq(errs, "nothing left to pay", EarningsService.sums(EarningsService.unsettled(_stage(rt)["earnings"]))["scaled_ase"], 0)
	_eq(errs, "reported loss is the scaled net amount", rt.flow_ctx.encounter_ctx.packs_lost.get("lost_ase", -1), want)
	_eq(errs, "a repeat marks nothing", ActiveStageService.lose_unsettled_packs(rt.flow_ctx, 10), 0)
	return _res(errs)


## D3a: the Resolve card's loss numbers equal the choice bar's, on a first run and a replay, with a friend bond and
## with a friend plus a rival (a rival alone raises no stop).
static func _t_d3a_card_number_equals_the_bar_number() -> Dictionary:
	var errs: Array = []
	for bonds: Array in [[[0, 1, 50]], [[0, 1, 50], [0, 2, -50]]]:
		for runs: int in [0, 1]:
			var rt := _rt_c5(bonds.size() + 1, bonds)
			_stage(rt)["earnings"] = [EarningsService.make_row("found:d3a", EarningsService.SOURCE_FOUND, "money", 100, 40)]
			(_map(rt)[StageBondInterruptScript.PENDING_KEY] as Dictionary)["cause"] = "damage"
			rt.flow_ctx.save_data["realms"]["realm.01"]["run_count"] = runs
			var bar: Dictionary = _costs(rt)["rescue"]
			var info: Dictionary = _answer_info(rt, "rescue")["info"]
			var tag := "%d bond(s), run_count %d" % [bonds.size(), runs]
			_eq(errs, tag + ": card equals bar", [info["cost"]["ase_lost"], info["cost"]["ekwan_lost"]], [bar["ase"], bar["ekwan"]])
			_eq(errs, tag + ": the bar loses something", int(bar["ase"]) > 0 and int(bar["ekwan"]) > 0, true)
			if runs == 0:
				var row: Dictionary = (_stage(rt)["earnings"] as Array).back()
				_eq(errs, tag + ": first run card equals base loss row", info["cost"]["ase_lost"], -int(row["ase"]))
	return _res(errs)


# ── D2: the cost of each answer on the stop snapshot (D-51, D-93e, D-94) ─────

static func _costs(rt: FlowRuntime) -> Dictionary:
	var snap := StageExploreSnapshotBuilder.build(rt.flow_ctx, 9)
	return (snap["data"] as Dictionary).get("bond_interrupt", {}).get("costs", {})


## What a real rescue takes, read from the settle preview and the stage counters: [ase, ekwan, health, tending, band].
static func _real_rescue(rt: FlowRuntime) -> Array:
	var before := StageSettlementService.settle_plan(rt.flow_ctx, rt.config_service)
	var dmg0 := _lost(rt, 0)
	var info: Dictionary = _answer_info(rt, "rescue")["info"]
	var after := StageSettlementService.settle_plan(rt.flow_ctx, rt.config_service)
	return [int(before["ase"]) - int(after["ase"]), int(before["ekwan"]) - int(after["ekwan"]),
		_lost(rt, 0) - dmg0, int(_map(rt).get(StageBondInterruptScript.TENDING_KEY, 0)), str(info["cost"]["band"])]


static func _t_d2_costs_absent_without_a_stop_and_built_only_while_pending() -> Dictionary:
	var errs: Array = []
	var rt := _rt(3, [[0, 1, 50]], { 0: 90 })
	var idle := StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	_eq(errs, "idle: no costs text anywhere", JSON.stringify(idle).contains("costs"), false)
	var rt2 := _rt_c6(100, 10, "damage")
	_eq(errs, "stop: costs key", _costs(rt2).keys(), ["rescue", "abandon"])
	_eq(errs, "rescue keys", (_costs(rt2)["rescue"] as Dictionary).keys(), ["ase", "ekwan", "tending", "band"])
	_eq(errs, "abandon keys", (_costs(rt2)["abandon"] as Dictionary).keys(), ["benched", "bond", "ends_path"])
	_answer(rt2, "rescue")
	_eq(errs, "answered: no bond_interrupt, no costs text", JSON.stringify(StageExploreSnapshotBuilder.build(rt2.flow_ctx, 10)).contains("costs"), false)
	var src := FileAccess.get_file_as_string("res://core/state/flow/states/venture/StageExploreSnapshotBuilder.gd")
	var fn := src.substr(src.find("static func _project_bond_interrupt("))
	_eq(errs, "the plan runs after the empty return", fn.find("cost_preview") > fn.find("if raw.is_empty()"), true)
	_eq(errs, "nothing else calls the plan", src.count("cost_preview"), 1)
	return _res(errs)


static func _t_d2_rescue_costs_equal_the_real_rescue() -> Dictionary:
	var errs: Array = []
	var cases: Array = [[22, 2, "fear"], [156, 18, "damage"], [408, 48, "both"], [156, 18, "both"]]
	for c: Array in cases:
		var rt := _rt_c6(int(c[0]), int(c[1]), str(c[2]))
		var r: Dictionary = _costs(rt)["rescue"]
		var shown := [r["ase"], r["ekwan"], 0, r["tending"], r["band"]]
		_eq(errs, "%s: shown equals real, no health taken" % str(c), _real_rescue(rt), shown)
	return _res(errs)


static func _t_d2_replay_costs_are_scaled_and_equal_the_real_loss() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(100, 40, "damage")
	rt.flow_ctx.save_data["realms"]["realm.01"]["run_count"] = 1
	var r: Dictionary = _costs(rt)["rescue"]
	_eq(errs, "base loss is 15 and 6; the shown loss is scaled", [r["ase"], r["ekwan"]], [5, 2])
	_eq(errs, "shown equals the real drop of the settle preview", _real_rescue(rt).slice(0, 2), [r["ase"], r["ekwan"]])
	return _res(errs)


static func _t_d2_discount_shows_the_lower_band() -> Dictionary:
	var errs: Array = []
	var plain := _rt_c6(156, 18, "damage")
	var disc := _rt_c6(156, 18, "damage", { "anchor": true, "standing": true })
	_eq(errs, "no discount: heavy", [_costs(plain)["rescue"]["band"], _costs(plain)["rescue"]["ase"]], ["heavy", 24])
	_eq(errs, "two traits: light", [_costs(disc)["rescue"]["band"], _costs(disc)["rescue"]["ase"], _costs(disc)["rescue"]["ekwan"]], ["light", 16, 1])
	_eq(errs, "the discounted number equals the real loss", _real_rescue(disc).slice(0, 2), [16, 1])
	return _res(errs)


static func _t_d2_empty_pack_shows_zero() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(0, 0, "both")
	var r: Dictionary = _costs(rt)["rescue"]
	_eq(errs, "pack loss", [r["ase"], r["ekwan"]], [0, 0])
	_eq(errs, "the rest still shows", [r["tending"], r["band"]], [1, "severe"])
	return _res(errs)


static func _t_d2_abandon_costs_benched_and_thinner() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(100, 10, "damage")
	_eq(errs, "friend pair drops", _costs(rt)["abandon"], { "benched": true, "bond": "thinner", "ends_path": false })
	var rt2 := _rt_c6(100, 10, "damage")
	var ab: Dictionary = rt2.config_service._balance["data"]["sanctum"]["bond_situations"]["abandon"]
	for k: String in ["friend", "neutral", "rival"]:
		ab[k] = 0
	_eq(errs, "no pair drops", _costs(rt2)["abandon"], { "benched": true, "bond": "none", "ends_path": false })
	return _res(errs)


static func _t_d2_costs_deterministic_pure_and_no_rng() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(156, 18, "both")
	var stage_before := JSON.stringify(rt.flow_ctx.save_data)
	var a := JSON.stringify(_costs(rt))
	var b := JSON.stringify(_costs(rt))
	_eq(errs, "same snapshot twice", a, b)
	_eq(errs, "the save is untouched by the snapshot", JSON.stringify(rt.flow_ctx.save_data), stage_before)
	var rt2 := _rt_c6(156, 18, "both")
	_eq(errs, "second run equal", JSON.stringify(_costs(rt2)), a)
	var src := FileAccess.get_file_as_string("res://core/realms/StageBondInterrupt.gd")
	var body := _fn_body(src, "static func cost_preview(")
	_eq(errs, "body found", body.length() > 200, true)
	for bad: String in ["randf", "randi", "EchoFactory", "CampaignSeed", "get_rng", "RandomNumberGenerator", "turn_count", "request_save", "apply_rescue_cost", "lose_pack_share"]:
		_eq(errs, "plan names %s" % bad, body.contains(bad), false)
	return _res(errs)


# ── D2 tending: data.tending is present only while the next Advance is the tending one (D-43) ──

static func _tending(rt: FlowRuntime) -> String:
	return _tending_of(StageExploreSnapshotBuilder.build(rt.flow_ctx, 9))


## "absent" when the key is missing, "true" or "false" by value (a String, so _eq never compares across types).
static func _tending_of(snap: Dictionary) -> String:
	var d: Dictionary = snap.get("data", {})
	return str(d["tending"]).to_lower() if d.has("tending") else "absent"


static func _t_d2_tending_flag_follows_the_rescue() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(2)
	_eq(errs, "no rescue: absent", _tending(rt), "absent")
	var out := _answer(rt, "rescue")
	_eq(errs, "rescue set the counter", int(_map(rt).get(StageBondInterruptScript.TENDING_KEY, 0)) > 0, true)
	_eq(errs, "after the rescue: true", _tending(rt), "true")
	var snap: Dictionary = out.replacement_snapshot if out.has_replacement_snapshot else rt.flow_ctx.last_snapshot
	_eq(errs, "handler snapshot: true", _tending_of(snap), "true")
	_adv(rt, 6)
	_eq(errs, "tending Advance taken: absent", _tending(rt), "absent")
	var rt2 := _rt_c8(3)
	_answer(rt2, "abandon")
	_eq(errs, "abandon: absent", _tending(rt2), "absent")
	var rt3 := _rt_c8(2)
	_answer(rt3, "rescue")
	_map(rt3)["party_state"] = StageExploreModel.STATE_ESCAPED
	var carried: Dictionary = StageExploreStateScript.carry_journey(_map(rt3), true)
	_eq(errs, "return home: counter dropped", carried.has(StageBondInterruptScript.TENDING_KEY), false)
	var rt4 := _rt_c8(2)
	_answer(rt4, "rescue")
	_map(rt4)["party_state"] = StageExploreModel.STATE_ESCAPED
	StageExploreStateScript._reset_session_state(rt4.flow_ctx, 7)
	FlowSanctumState.new().enter(rt4.flow_ctx, 8)
	_eq(errs, "after Sanctum entry: absent", _tending(rt4), "absent")
	return _res(errs)


static func _t_d2_tending_flag_pure_and_no_rng() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c8(2)
	_answer(rt, "rescue")
	var save_before := JSON.stringify(rt.flow_ctx.save_data)
	var a := JSON.stringify(StageExploreSnapshotBuilder.build(rt.flow_ctx, 9))
	_eq(errs, "same snapshot twice", JSON.stringify(StageExploreSnapshotBuilder.build(rt.flow_ctx, 9)), a)
	_eq(errs, "save untouched", JSON.stringify(rt.flow_ctx.save_data), save_before)
	var src := FileAccess.get_file_as_string("res://core/state/flow/states/venture/StageExploreSnapshotBuilder.gd")
	var i := src.find("data\"][\"tending\"]")
	_eq(errs, "line found", i > 0, true)
	var near := src.substr(maxi(i - 200, 0), 260)
	for bad: String in ["randf", "randi", "CampaignSeed", "get_rng", "RandomNumberGenerator", "turn_count"]:
		_eq(errs, "tending lines name %s" % bad, near.contains(bad), false)
	return _res(errs)


# ── D3b-5: the "Lost on rescue" memo row on the payout rows (D-111 Q4) ──────

static func _memo_of(rows: Array) -> Dictionary:
	for r_v in rows:
		if (r_v as Dictionary).get("cause", "") == "rescue_lost":
			return r_v
	return {}


static func _preview(rt: FlowRuntime) -> Dictionary:
	return StageSettlementService.new(rt.flow_ctx, rt.config_service, null, null).preview()


## The memo holds the bar's numbers (D-109) at several realm scales, replay factors and pack sizes.
static func _t_d3b5_memo_row_equals_the_bar_number() -> Dictionary:
	var errs: Array = []
	for packs: Array in [[100, 40], [180, 70], [60, 25]]:
		for runs: int in [0, 1, 2]:
			var rt := _rt_c6(int(packs[0]), int(packs[1]), "damage")
			rt.flow_ctx.save_data["realms"]["realm.01"]["run_count"] = runs
			var bar: Dictionary = _costs(rt)["rescue"]
			var info: Dictionary = _answer_info(rt, "rescue")["info"]
			var memo := _memo_of(_preview(rt)["rows"])
			var tag := "packs %s run %d" % [str(packs), runs]
			_eq(errs, tag + ": a memo row exists", memo.is_empty(), false)
			_eq(errs, tag + ": zero delta, ase currency", [memo.get("delta"), memo.get("currency"), memo.get("label")], [0, "ase", "Lost on rescue"])
			_eq(errs, tag + ": memo equals the bar", [memo["params"]["lost_ase"], memo["params"]["lost_ekwan"]], [bar["ase"], bar["ekwan"]])
			_eq(errs, tag + ": memo equals the card", [memo["params"]["lost_ase"], memo["params"]["lost_ekwan"]], [info["cost"]["ase_lost"], info["cost"]["ekwan_lost"]])
	return _res(errs)


## The row is information only: totals and every other row match a twin run that took the same loss with no memo.
## The stored shown numbers, over scales the test realm cannot reach: the memo equals the bar `cost_preview` gave.
static func _t_d3b5_memo_equals_the_bar_at_other_scales() -> Dictionary:
	var errs: Array = []
	for scale: float in [1.0, 1.25, 1.5, 2.0]:
		for replay: float in [1.0, 0.7, 0.35]:
			var rt := _rt_c6(100, 40, "damage")
			var bar := _take_rescue(rt, scale, replay)
			var memo := _memo_of(_preview(rt)["rows"])
			var tag := "scale %s replay %s" % [str(scale), str(replay)]
			_eq(errs, tag, [memo.get("params", {}).get("lost_ase", -1), memo.get("params", {}).get("lost_ekwan", -1)], [bar["ase"], bar["ekwan"]])
	return _res(errs)


## One real rescue at an explicit scale: the bar is read first, then `apply_rescue_cost` takes it as `shown`.
static func _take_rescue(rt: FlowRuntime, scale: float, replay: float, turn: int = -1) -> Dictionary:
	var record := _pending(rt).duplicate(true)
	if turn >= 0:
		record["turn"] = turn
	var bar: Dictionary = StageBondInterruptScript.cost_preview(record, rt.flow_ctx.save_data, _stage(rt), rt.config_service, scale, replay)["rescue"]
	var lg := StructuredLogger.new()
	lg.set_level("off")
	var plan := StageBondInterruptScript.rescue_cost_plan(record, rt.flow_ctx.save_data, ConfigService.get_balance_data(rt.config_service))
	StageBondInterruptScript.apply_rescue_cost(plan, record, _stage(rt), _map(rt),
		ConfigService.get_rewards_cfg(rt.config_service), lg, 7, bar)
	return bar


## Two rescues on one stage: the memo is the sum of the two bar numbers, each rounded once.
static func _t_d3b5_two_rescues_sum_the_bar_numbers() -> Dictionary:
	var errs: Array = []
	for replay: float in [1.0, 0.35]:
		var rt := _rt_c6(100, 40, "damage")
		var bar1 := _take_rescue(rt, 1.0, replay, 1)
		var bar2 := _take_rescue(rt, 1.0, replay, 2)
		var memo := _memo_of(_preview(rt)["rows"])
		var loss_rows := (_stage(rt)["earnings"] as Array).filter(func(r: Dictionary) -> bool: return r["source"] == "loss")
		_eq(errs, "replay %s: two loss rows" % str(replay), loss_rows.size(), 2)
		_eq(errs, "replay %s: sum of the two bars" % str(replay), [memo["params"]["lost_ase"], memo["params"]["lost_ekwan"]],
			[int(bar1["ase"]) + int(bar2["ase"]), int(bar1["ekwan"]) + int(bar2["ekwan"])])
	return _res(errs)


## A loss row without the shown fields (an older row) adds nothing, and a settled row adds nothing. No guess.
static func _t_d3b5_missing_field_and_settled_row_give_no_memo() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(100, 40, "damage")
	_answer(rt, "rescue")
	var row: Dictionary = (_stage(rt)["earnings"] as Array).back()
	_eq(errs, "fixture: loss row has the fields", [row["source"], row.has("shown_ase"), row.has("shown_ekwan")], ["loss", true, true])
	_eq(errs, "memo present", _memo_of(_preview(rt)["rows"]).is_empty(), false)
	row["settled"] = true
	_eq(errs, "settled row: no memo", _memo_of(_preview(rt).get("rows", [])).is_empty(), true)
	row["settled"] = false
	row.erase("shown_ase")
	row.erase("shown_ekwan")
	_eq(errs, "fields absent: no memo", _memo_of(_preview(rt)["rows"]).is_empty(), true)
	_eq(errs, "fields absent: totals still reduced", _packs(rt), [85, 34])
	return _res(errs)


static func _t_d3b5_memo_row_changes_no_total() -> Dictionary:
	var errs: Array = []
	for runs: int in [0, 1]:
		var rt := _rt_c6(100, 40, "damage")
		rt.flow_ctx.save_data["realms"]["realm.01"]["run_count"] = runs
		_answer(rt, "rescue")
		var p := _preview(rt)
		var plan := _plan_of(rt)
		var without: Dictionary = EconomyService.stage_payout_rows(plan["base"], plan["realm_scale"], plan["replay_factor"], plan["counts"],
			plan["ekwan_base"], plan["echo_home"], plan["settled_ase"], plan["settled_ekwan"], plan["sources"])
		_eq(errs, "run %d: totals" % runs, [p["ase"], p["ekwan"]], [without["ase"], without["ekwan"]])
		var rows_with: Array = (p["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["cause"] != "rescue_lost")
		_eq(errs, "run %d: other rows unchanged" % runs, rows_with, without["breakdown"])
		_eq(errs, "run %d: sum of deltas is the Ase total" % runs, (p["rows"] as Array).reduce(func(a: int, r: Dictionary) -> int: return a + int(r["delta"]), 0), p["ase"])
		var paid := EconomyService.new(rt.flow_ctx.save_data).settle_stage_complete(plan["base"], plan["realm_scale"], plan["replay_factor"],
			StructuredLogger.new(), 9, plan["counts"], plan["ekwan_base"], plan["echo_home"], 0, 0, plan["sources"], plan["rescue_lost"])
		_eq(errs, "run %d: paid totals equal the preview" % runs, [paid["ase_awarded"], paid["ekwan_awarded"]], [p["ase"], p["ekwan"]])
	return _res(errs)


static func _plan_of(rt: FlowRuntime) -> Dictionary:
	var realm_model: Dictionary = RealmService.get_active(rt.flow_ctx)
	var svc := StageSettlementService.new(rt.flow_ctx, rt.config_service, null, null)
	return svc._plan(realm_model, RealmService.stage_by_index(realm_model, 0), 0, null, 0)


static func _t_d3b5_no_memo_without_a_loss_or_on_abandon() -> Dictionary:
	var errs: Array = []
	var empty := _rt_c6(0, 0, "damage")
	_answer(empty, "rescue")
	_eq(errs, "empty pack: no loss row", (_stage(empty)["earnings"] as Array).size(), 0)
	_eq(errs, "empty pack: no memo", _memo_of(_preview(empty).get("rows", [])).is_empty(), true)
	var ab := _rt_c8(3)
	_stage(ab)["earnings"] = [EarningsService.make_row("found:d3b5", EarningsService.SOURCE_FOUND, "money", 100, 40)]
	_answer(ab, "abandon")
	_eq(errs, "abandon: pack untouched", _packs(ab), [100, 40])
	_eq(errs, "abandon: no memo", _memo_of(_preview(ab).get("rows", [])).is_empty(), true)
	var fresh := _rt_c6(100, 40, "damage")
	_eq(errs, "stop pending, nothing answered: no memo", _memo_of(_preview(fresh).get("rows", [])).is_empty(), true)
	return _res(errs)


## FINDING: an override turns Go back into a full rescue, so the pack share IS lost and the memo row appears.
static func _t_d3b5_override_rescue_carries_the_memo() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_MEDIUM])
	_stage(rt)["earnings"] = [EarningsService.make_row("found:c7", EarningsService.SOURCE_FOUND, "money", 156, 18)]
	_answer(rt, "abandon")
	var memo := _memo_of(_preview(rt)["rows"])
	_eq(errs, "memo present after an override", memo.is_empty(), false)
	_eq(errs, "memo equals the lost base units at scale 1", memo["params"]["lost_ase"] > 0, true)
	return _res(errs)


## The memo rides inside `stage_payout_rows`; a JSON round trip turns ints into floats and the restore casts them back.
static func _t_d3b5_memo_survives_a_quit() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(100, 40, "damage")
	_answer(rt, "rescue")
	var p := _preview(rt)
	var data := { "stage_payout_rows": p["rows"], "stage_payout_ase": p["ase"], "stage_payout_ekwan": p["ekwan"] }
	var back: Variant = JSON.parse_string(JSON.stringify({ "resolve_data": data, "run_type": "" }))
	rt.flow_ctx.save_data["flow"] = { "pending_result": back }
	var restored: Dictionary = PendingResultService.build_snapshot(rt.flow_ctx, 11)["data"]
	var memo := _memo_of(restored["stage_payout_rows"])
	_eq(errs, "memo restored", memo.is_empty(), false)
	_eq(errs, "memo equals the live row", memo, _memo_of(p["rows"]))
	_eq(errs, "ints, not floats", [typeof(memo["delta"]), typeof(memo["params"]["lost_ase"]), typeof(memo["params"]["lost_ekwan"])], [TYPE_INT, TYPE_INT, TYPE_INT])
	return _res(errs)


## The memo is the stored bar number, so a later find cannot move it. Base loss 15, k = 0.35: the bar reads 5 at held 100.
## A 10 Ase find after the rescue would give 6 if the memo were recomputed (held 110: 39 - 33); the stored number stays 5.
static func _t_d3b5_rounding_difference_example() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c6(100, 0, "damage")
	rt.flow_ctx.save_data["realms"]["realm.01"]["run_count"] = 1
	var bar: Dictionary = _costs(rt)["rescue"]
	_answer(rt, "rescue")
	_eq(errs, "bar", bar["ase"], 5)
	_eq(errs, "memo before the find", _memo_of(_preview(rt)["rows"])["params"]["lost_ase"], 5)
	(_stage(rt)["earnings"] as Array).append(EarningsService.make_row("found:later", EarningsService.SOURCE_FOUND, "money", 10, 0))
	_eq(errs, "memo after a 10 Ase find equals the bar", _memo_of(_preview(rt)["rows"])["params"]["lost_ase"], 5)
	return _res(errs)


# ── D3c-1: the directed left-behind mark and what reads it ──────────────────

static func _lb_marks(rt: FlowRuntime) -> Array:
	return _all_marks(rt).filter(func(m: Variant) -> bool: return str(m).begins_with(BondService.MARK_LEFT_BEHIND_PREFIX))


static func _t_d3c1_only_an_abandon_writes_the_mark() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	_answer(rt, "rescue")
	_eq(errs, "rescue writes none", _lb_marks(rt), [])
	var ov := _rt_c7([_STRONG])
	_answer(ov, "abandon")
	_eq(errs, "override writes break_away, no left_behind", [_lb_marks(ov), _all_marks(ov).size()], [[], 1])
	var soft := _rt_second_stop(2, 1)
	var before: Array = _lb_marks(soft)
	soft.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	_eq(errs, "soft defeat adds none (the stop had no candidate)", [before.size(), _lb_marks(soft)], [1, before])
	var sd: Dictionary = BondService.resolve("soft_defeat", { "party_ids": [_id(soft, 0), _id(soft, 1)] }, [], ConfigService.get_bond_cfg(soft.config_service))
	_eq(errs, "soft defeat outcome has no mark", sd["marks_add"], [])
	var ab := _rt_c5(2, [[0, 1, 50]])
	_obey(ab)
	_answer(ab, "abandon")
	_eq(errs, "abandon writes one directed mark", _lb_marks(ab), [BondService.left_behind_mark(_id(ab, 0))])
	return _res(errs)


static func _t_d3c1_nothing_clears_the_mark() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	_obey(rt)
	_answer(rt, "abandon")
	var want: Array = [BondService.left_behind_mark(_id(rt, 0))]
	var stamp: Variant = _edge_of(rt, 0, 1)["mark_seq"].duplicate()
	_map(rt)["party_state"] = StageExploreModel.STATE_ESCAPED
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 40)
	_eq(errs, "return home keeps it", _edge_of(rt, 0, 1)["marks"], want)
	FlowSanctumState.new().enter(rt.flow_ctx, 41)
	_eq(errs, "Sanctum entry keeps it", _edge_of(rt, 0, 1)["marks"], want)
	FlowEchoPartyState.build_snapshot(rt.flow_ctx, 42)
	var cfg := ConfigService.get_bond_cfg(rt.config_service)
	BondService.apply_pair_changes(rt.flow_ctx.save_data["sanctum"]["bonds"], [{ "a": _id(rt, 0), "b": _id(rt, 1), "delta": 30, "reason": "x", "event_key": "combat.triggers" }], cfg)
	_eq(errs, "a later bond change keeps it", _edge_of(rt, 0, 1)["marks"], want)
	_eq(errs, "and its stamp", _edge_of(rt, 0, 1)["mark_seq"], stamp)
	return _res(errs)


## Every snapshot of a game with no mark carries none of the new keys.
static func _t_d3c1_no_new_key_without_a_mark() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	var shots: Array = [
		JSON.stringify(FlowEchoPartyState.build_snapshot(rt.flow_ctx, 3)),
		JSON.stringify(SanctumSnapshotBuilder.build(rt.flow_ctx, 3)),
		JSON.stringify(StageExploreSnapshotBuilder.build(rt.flow_ctx, 3)),
	]
	for i in shots.size():
		_eq(errs, "snapshot %d has no left_behind text" % i, (shots[i] as String).contains("left_behind"), false)
	_eq(errs, "no stamp key on the pair record", _edge_of(rt, 0, 1).has("mark_seq"), false)
	return _res(errs)


static func _t_d3c1_mark_and_lines_survive_save_and_load_then_show() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, 20]])
	_obey(rt)
	_answer(rt, "abandon")
	var path: String = TestSaveHarness.fresh_save_path("d3c1_left_behind.json")
	if not SaveService.save_to_file(path, rt.flow_ctx.save_data, null, 0):
		return { "ok": false, "error": "save refused" }
	var loaded: Dictionary = SaveService.load_from_file(path, null, 0)["data"]
	TestSaveHarness.remove_save_artifacts(path)
	rt.flow_ctx.save_data = loaded
	var name0: String = str(loaded["sanctum"]["roster"][0]["name"])
	var party: Array = FlowEchoPartyState.build_snapshot(rt.flow_ctx, 3)["data"]["echoes"]
	var detail: Array = SanctumSnapshotBuilder.build(rt.flow_ctx, 3)["data"]["echo_detail_roster"]
	for source: Array in [["party", party], ["drawer", detail]]:
		var list: Array = source[1]
		_eq(errs, "%s: abandoned Echo has the was line" % source[0], list[0].get("left_behind_lines", []), [{ "dir": "was", "text": str(BondService.left_behind_words()["was"]).replace("{them}", BondService.them_word(_id(rt, 0), loaded["sanctum"]["roster"])) }])
		for i in [1, 2]:
			_eq(errs, "%s: stayer %d names the abandoned Echo" % [source[0], i], list[i].get("left_behind_lines", []),
				[{ "dir": "left", "text": BondService.left_behind_words()["left"] % name0 }])
	# The unmet pair (0, 2) shows, with the chip on both rows.
	_eq(errs, "unmet pair row on the stayer", party[2]["bond_entries"].filter(func(r: Dictionary) -> bool: return r["echo_id"] == _id(rt, 0) and r.get("left_behind", false)).size(), 1)
	_eq(errs, "unmet pair row on the abandoned Echo", party[0]["bond_entries"].filter(func(r: Dictionary) -> bool: return r["echo_id"] == _id(rt, 2) and r.get("left_behind", false)).size(), 1)
	return _res(errs)


# ── D4-1: Go back moves one cell (D-141) and the one-time answer result ───────

## A runtime stopped for Echo 0 by a walk along row 5 that ends on a hidden burn at (`col`, 5).
static func _rt_burn(col: int) -> FlowRuntime:
	var rt := _rt(2, [[0, 1, 50]], { 0: 90 }, true, TraversalModelTests._corridor_terrain(30, 11, 5), [], _cell(0, 5),
		"directive.seek_signs")
	(rt.config_service._balance["data"]["stages"]["hazards"]["look"] as Dictionary)["max_notice_share"] = 0.0
	var em := _map(rt)
	em["hidden_hazards"] = [StageHazardTrapTests._hz("haz.0", "burning", col, 5)]
	em["known_hazards"] = []
	_adv(rt)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	return rt


static func _cell(col: int, row: int) -> Dictionary:
	return { "col": col, "row": row }


static func _answer_data(outcome: FlowActionOutcome) -> Dictionary:
	return (outcome.replacement_snapshot.get("data", {}) as Dictionary).get("bond_answer", {})


## Everything the step must not write.
static func _untouched(rt: FlowRuntime) -> String:
	var em := _map(rt)
	return JSON.stringify([em["turn_count"], em["explored_cells"], em.get("hidden_hazards", []), em.get("known_hazards", []), em["situations"]])


static func _t_d4_cell_before_the_present_cell() -> Dictionary:
	var errs: Array = []
	var origin := _cell(0, 5)
	_eq(errs, "no walk", StageBondInterruptScript.cell_before({ "last_traveled_path": [], "last_traveled_origin": origin }), {})
	_eq(errs, "one cell reads the origin", StageBondInterruptScript.cell_before(
		{ "last_traveled_path": [_cell(1, 5)], "last_traveled_origin": origin }), origin)
	_eq(errs, "longer walk reads the entry before the last", StageBondInterruptScript.cell_before(
		{ "last_traveled_path": [_cell(1, 5), _cell(2, 5), _cell(3, 5)], "last_traveled_origin": origin }), _cell(2, 5))
	_eq(errs, "no walk: the party stays", StageBondInterruptScript.step_back_refusal({}, { "back": {} }), "no_walk")
	return _res(errs)


static func _t_d4_step_back_after_a_walk() -> Dictionary:
	var errs: Array = []
	var rt := _rt_burn(3)
	var em := _map(rt)
	_eq(errs, "fixture: walk ends on the burn", em["last_traveled_path"], [_cell(1, 5), _cell(2, 5), _cell(3, 5)])
	_eq(errs, "fixture: note", em["travel_why"].get("hazard_note", ""), "burned")
	_eq(errs, "record holds the cell", _pending(rt).get("back", {}), _cell(2, 5))
	var kept := _untouched(rt)
	var other_hurt := _lost(rt, 1)
	var answer := _answer_data(_answer(rt, "rescue"))
	em = _map(rt)
	_eq(errs, "one cell back", em["party_pos"], _cell(2, 5))
	_eq(errs, "answer step", answer.get("step", {}), { "from": _cell(3, 5), "to": _cell(2, 5) })
	_eq(errs, "no turn, fog, hazard or situation write", _untouched(rt), kept)
	_eq(errs, "no second burn", _lost(rt, 1), other_hurt)
	_eq(errs, "walk fields emptied", [em["last_traveled_path"], em["last_traveled_origin"], em["hazard_beats"], em["hazard_damage"], em["last_stop"]],
		[[], {}, [], [], {}])
	_eq(errs, "no pending popup", em.get("pending_situation_id", ""), "")
	return _res(errs)


static func _t_d4_step_back_one_cell_walk() -> Dictionary:
	var errs: Array = []
	var rt := _rt_burn(1)
	_eq(errs, "fixture: one-cell walk", _map(rt)["last_traveled_path"], [_cell(1, 5)])
	var answer := _answer_data(_answer(rt, "rescue"))
	_eq(errs, "back to the origin", [_map(rt)["party_pos"], answer.get("step", {})], [_cell(0, 5), { "from": _cell(1, 5), "to": _cell(0, 5) }])
	return _res(errs)


## After a slip the entry before the slip cell is the unstable cell itself: the party stays.
static func _t_d4_step_back_stays_after_a_slip() -> Dictionary:
	var errs: Array = []
	var cells: Array = [[14, 6]]
	for c in 30:
		cells.append([c, 5])
	var terrain := { "bounds": { "w": 30, "h": 11 }, "plateaus": [{ "col": 0, "row": 0, "w": 30, "h": 11, "cells": cells }], "bridges": [], "islands": [] }
	var rt := _rt(2, [[0, 1, 50]], { 0: 90 }, true, terrain, [], _cell(12, 5), "directive.seek_signs")
	(rt.config_service._balance["data"]["stages"]["hazards"]["look"] as Dictionary)["max_notice_share"] = 0.0
	var em := _map(rt)
	var explored: Dictionary = {}
	for cell: Array in cells:
		if int(cell[0]) <= 16:
			explored["%d,%d" % [cell[0], cell[1]]] = true
	em["explored_cells"] = explored
	em["hidden_hazards"] = [StageHazardTrapTests._hz("haz.0", "unstable", 14, 5)]
	em["known_hazards"] = []
	_adv(rt, 1)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	_eq(errs, "fixture: slip", _map(rt)["last_traveled_path"], [_cell(13, 5), _cell(14, 5), _cell(14, 6)])
	_eq(errs, "reason", StageBondInterruptScript.step_back_refusal(_map(rt), _pending(rt)), "hazard")
	var answer := _answer_data(_answer(rt, "rescue"))
	_eq(errs, "stays", [_map(rt)["party_pos"], answer.get("step"), answer.get("applied")], [_cell(14, 6), {}, "rescue"])
	return _res(errs)


static func _t_d4_step_back_stays_on_a_blocked_target() -> Dictionary:
	var errs: Array = []
	var rt := _rt_burn(3)
	var em := _map(rt)
	var record := _pending(rt).duplicate(true)
	record["back"] = _cell(2, 5)
	var refusal := func(situations: Array, hazards: Array, back: Dictionary) -> String:
		var probe := em.duplicate(true)
		probe["situations"] = situations
		probe["known_hazards"] = hazards
		record["back"] = back
		return StageBondInterruptScript.step_back_refusal(probe, record)
	var sit := { "id": "s", "pos": _cell(2, 5), "resolved": false, "passed": false, "revealed": false }
	_eq(errs, "open situation, hidden or not", refusal.call([sit], [], _cell(2, 5)), "situation")
	_eq(errs, "passed situation", refusal.call([sit.merged({ "passed": true }, true)], [], _cell(2, 5)), "")
	_eq(errs, "resolved situation", refusal.call([sit.merged({ "resolved": true }, true)], [], _cell(2, 5)), "")
	_eq(errs, "known hazard", refusal.call([], [{ "id": "h", "type": "binding", "col": 2, "row": 5 }], _cell(2, 5)), "hazard")
	_eq(errs, "not walkable", refusal.call([], [], _cell(3, 4)), "blocked")
	_eq(errs, "not adjacent", refusal.call([], [], _cell(1, 5)), "blocked")
	# Through the handler: a refused target leaves the party and says so.
	(_map(rt)[StageBondInterruptScript.PENDING_KEY] as Dictionary)["back"] = _cell(1, 5)
	var answer := _answer_data(_answer(rt, "rescue"))
	_eq(errs, "handler stays", [_map(rt)["party_pos"], answer.get("step")], [_cell(3, 5), {}])
	_eq(errs, "a stay keeps the walk fields", _map(rt)["last_traveled_path"].size(), 3)
	return _res(errs)


static func _t_d4_step_back_stays_with_a_held_popup() -> Dictionary:
	var errs: Array = []
	var sit: Dictionary = SituationModel.make("sit.npc", SituationModel.TYPE_NPC, 2, 5, 901, false)
	sit["revealed"] = true
	var rt := _rt_stopped([sit], TraversalModelTests._corridor_terrain(30, 11, 5))
	_eq(errs, "fixture: popup held", _pending(rt).get("deferred_situation_id", ""), "sit.npc")
	var answer := _answer_data(_answer(rt, "rescue"))
	var em := _map(rt)
	_eq(errs, "stays on the situation", [em["party_pos"], answer.get("step"), em["pending_situation_id"]], [_cell(2, 5), {}, "sit.npc"])
	return _res(errs)


static func _t_d4_abandon_moves_nobody() -> Dictionary:
	var errs: Array = []
	var rt := _rt_burn(3)
	_obey(rt)
	var answer := _answer_data(_answer(rt, "abandon"))
	_eq(errs, "no step", [_map(rt)["party_pos"], answer.get("step")], [_cell(3, 5), {}])
	_eq(errs, "answer", [answer.get("choice"), answer.get("applied"), answer.get("echo_id")], ["abandon", "abandon", _id(rt, 0)])
	_eq(errs, "no rescue keys", [answer.has("cost"), answer.has("turned_back")], [false, false])
	return _res(errs)


static func _t_d4_override_steps_back() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_MEDIUM])
	var back: Dictionary = _pending(rt).get("back", {})
	var from: Dictionary = (_map(rt)["party_pos"] as Dictionary).duplicate()
	var fear: int = _emo(rt, 1)[1]
	var answer := _answer_data(_answer(rt, "abandon"))
	_eq(errs, "answer", [answer.get("choice"), answer.get("applied")], ["abandon", "rescue"])
	_eq(errs, "steps back", [_map(rt)["party_pos"], answer.get("step")], [back, { "from": from, "to": back }])
	var turned: Dictionary = (answer.get("turned_back", {}) as Dictionary).duplicate()
	turned.erase("line")
	_eq(errs, "fear is the real change", turned, { "echo_id": _id(rt, 1), "fear_delta": int(_emo(rt, 1)[1]) - fear })
	_eq(errs, "and it rose", int(_emo(rt, 1)[1]) > fear, true)
	_eq(errs, "cost shown", answer.has("cost"), true)
	return _res(errs)


static func _t_d4_advance_after_the_tending_one_has_no_backward_heading() -> Dictionary:
	var errs: Array = []
	var rt := _rt_burn(3)
	_answer(rt, "rescue")
	_eq(errs, "no heading after the step", ActiveStageService.stage_party_heading(_map(rt)), {})
	_eq(errs, "tending", [_adv(rt, 6), _map(rt)["last_traveled_path"], _map(rt)["party_pos"]], ["advanced", [], _cell(2, 5)])
	_eq(errs, "no heading after tending", ActiveStageService.stage_party_heading(_map(rt)), {})
	_adv(rt, 7)
	var path: Array = _map(rt)["last_traveled_path"]
	_eq(errs, "next walk goes forward again", path[0] if not path.is_empty() else {}, _cell(3, 5))
	return _res(errs)


## A reload while the stop waits erases the walk fields: the record still knows the cell.
static func _t_d4_reload_keeps_the_cell_and_drops_the_answer() -> Dictionary:
	var errs: Array = []
	var rt := _rt_burn(3)
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 3)
	_eq(errs, "fixture: walk fields erased", _map(rt)["last_traveled_path"], [])
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 4)
	_answer(rt, "rescue")
	_eq(errs, "steps back after a re-entry", _map(rt)["party_pos"], _cell(2, 5))
	var path: String = TestSaveHarness.fresh_save_path("d4_step_back.json")
	if not SaveService.save_to_file(path, rt.flow_ctx.save_data, null, 0):
		return { "ok": false, "error": "save refused" }
	rt.flow_ctx.save_data = SaveService.load_from_file(path, null, 0)["data"]
	TestSaveHarness.remove_save_artifacts(path)
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 5)
	var data: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 6)["data"]
	_eq(errs, "saved cell", [int(data["party_pos"]["col"]), int(data["party_pos"]["row"])], [2, 5])
	_eq(errs, "no bond_answer after a reload", data.has("bond_answer"), false)
	return _res(errs)


static func _t_d4_bond_answer_only_on_the_answer() -> Dictionary:
	var errs: Array = []
	var rt := _rt_burn(3)
	_eq(errs, "normal Advance: no key", (rt.flow_ctx.last_snapshot["data"] as Dictionary).has("bond_answer"), false)
	var snap: Dictionary = _answer(rt, "rescue").replacement_snapshot
	var keys: Array = (snap["data"] as Dictionary).keys()
	_eq(errs, "answer: key present", keys.has("bond_answer"), true)
	keys.erase("bond_answer")
	var again: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 9)["data"]
	_eq(errs, "second build: same keys without it", again.keys(), keys)
	_eq(errs, "never saved", JSON.stringify(rt.flow_ctx.save_data).contains("bond_answer"), false)
	return _res(errs)


static func _t_d4_answer_cost_equals_the_preview() -> Dictionary:
	var errs: Array = []
	for run_count: int in [0, 1]:
		var rt := _rt_c6(156, 18, "damage")
		rt.flow_ctx.save_data["realms"]["realm.01"]["run_count"] = run_count
		var shown: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 2)["data"]["bond_interrupt"]["costs"]["rescue"]
		var cost: Dictionary = _answer_data(_answer(rt, "rescue")).get("cost", {})
		_eq(errs, "run %d: numbers" % run_count, [cost.get("ase"), cost.get("ekwan"), cost.get("tending")],
			[shown["ase"], shown["ekwan"], shown["tending"]])
		_eq(errs, "run %d: a real loss" % run_count, int(cost.get("ase", 0)) > 0, true)
		_eq(errs, "run %d: keys" % run_count, cost.keys(), ["ase", "ekwan", "tending"])
	return _res(errs)


static func _t_d4_answer_names_reluctant_and_bond_change() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(3, [[0, 1, 50], [0, 2, -50]])
	var names: Array = (rt.flow_ctx.save_data["sanctum"]["roster"] as Array).map(func(e: Dictionary) -> String: return str(e["name"]))
	var before: int = _str(rt, 0, 1)
	var answer := _answer_data(_answer(rt, "rescue"))
	_eq(errs, "reluctant", answer.get("reluctant_ids"), [_id(rt, 2)])
	_eq(errs, "fixture: friend gain beats the forced drop", _str(rt, 0, 1) - before > 3, true)
	_eq(errs, "closer", answer.get("bond_change"),
		{ "a_id": _id(rt, 0), "b_id": _id(rt, 1), "a_name": names[0], "b_name": names[1], "direction": "closer" })
	var left := _rt_c5(2, [[0, 1, 50]])
	_obey(left)
	_eq(errs, "apart", _answer_data(_answer(left, "abandon")).get("bond_change", {}).get("direction"), "apart")
	return _res(errs)


# ── D4-2: the lines spoken after the answer (D-145) ──────────────────────────
# Keys, not words: tests/fixtures/BondApprovedCopy.json pins the words.

static func _gender(rt: FlowRuntime, i: int, gender: String) -> void:
	rt.flow_ctx.save_data["sanctum"]["roster"][i]["gender"] = gender


static func _line(rt: FlowRuntime, i: int, text: String) -> Dictionary:
	return { "echo_id": _id(rt, i), "line": text }


static func _said(key: String, them: String = "") -> String:
	return str(StageBondInterruptScript.ANSWER_LINES[key]).replace("{them}", them)


## The snapshot's card_barks after the real handler answered.
static func _spoken(rt: FlowRuntime, choice: String) -> Array:
	return (_answer(rt, choice).replacement_snapshot.get("data", {}) as Dictionary).get("card_barks", [])


static func _t_d4_lines_rescue_both_genders() -> Dictionary:
	var errs: Array = []
	for gender: String in ["female", "male"]:
		var rt := _rt_c5(2, [[0, 1, 50]])
		_gender(rt, 0, gender)
		var want := [_line(rt, 0, _said("rescued")), _line(rt, 1, _said("friend_rescue"))]
		_eq(errs, "%s: snapshot" % gender, _spoken(rt, "rescue"), want)
		_eq(errs, "%s: saved" % gender, _map(rt).get("card_barks", []), want)
	return _res(errs)


## The pronoun follows the Echo left behind, not the speaker. That Echo is benched and still speaks.
static func _t_d4_lines_abandon_both_genders() -> Dictionary:
	var errs: Array = []
	for row: Array in [["female", "male", "her"], ["male", "female", "him"]]:
		var rt := _rt_c5(2, [[0, 1, 50]])
		_gender(rt, 0, row[0])
		_gender(rt, 1, row[1])
		_obey(rt)
		_eq(errs, "%s: lines" % row[0], _spoken(rt, "abandon"),
			[_line(rt, 0, _said("left_behind_damage")), _line(rt, 1, _said("friend_abandon", row[2]))])
		_eq(errs, "%s: the speaker is benched" % row[0], StageBondInterruptScript.benched_ids(_map(rt)), [_id(rt, 0)])
	return _res(errs)


static func _t_d4_lines_no_friend_and_benched_friend() -> Dictionary:
	var errs: Array = []
	# The stop needs a friend; lower the pair to willing neutral after it fired.
	var lone := _rt_c5(2, [[0, 1, 50]])
	BondService.get_edge(lone.flow_ctx.save_data["sanctum"]["bonds"], _id(lone, 0), _id(lone, 1))["strength"] = 20
	_eq(errs, "no friend: one row", _spoken(lone, "rescue"), [_line(lone, 0, _said("rescued"))])
	for choice: String in ["rescue", "abandon"]:
		var rt := _rt(3, [[0, 1, 80], [0, 2, 50]], { 0: 90 })
		_map(rt)[StageBondInterruptScript.BENCH_KEY] = [_id(rt, 1)]
		_adv(rt)
		rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
		_gender(rt, 0, "female")
		_obey(rt)
		var lines := _spoken(rt, choice)
		_eq(errs, "%s: the next friend speaks" % choice, lines.map(func(l: Dictionary) -> String: return l["echo_id"]), [_id(rt, 0), _id(rt, 2)])
	return _res(errs)


static func _t_d4_lines_one_reluctant_echo_speaks() -> Dictionary:
	var errs: Array = []
	# [name, party size, extra pairs, index of the Echo that speaks]
	for row: Array in [
			["rival", 3, [[0, 2, -50]], 2],
			["neutral", 3, [[0, 2, 0]], 2],
			["two: lower strength", 4, [[0, 2, 0], [0, 3, -50]], 3],
			["two: tie keeps party order", 4, [[0, 2, -50], [0, 3, -50]], 2]]:
		var rt := _rt_c5(int(row[1]), [[0, 1, 50]] + (row[2] as Array))
		_eq(errs, "%s: lines" % row[0], _spoken(rt, "rescue"),
			[_line(rt, int(row[3]), _said("reluctant")), _line(rt, 1, _said("friend_rescue"))])
	return _res(errs)


## A strong friend whose own fear is at the refusal level is reluctant: it speaks once, and the next friend takes row 2.
## D-175: the line of the Echo that stays behind says why, by the stop record's cause.
static func _t_d5_left_behind_line_by_cause() -> Dictionary:
	var errs: Array = []
	for row: Array in [["fear", 100, 0], ["damage", 20, 90], ["both", 100, 90]]:
		var rt := _rt(2, [[0, 1, 50]], { 0: row[2] })
		(rt.flow_ctx.save_data["sanctum"]["roster"][0]["emotion"] as Dictionary)["fear_current"] = row[1]
		(rt.flow_ctx.save_data["sanctum"]["roster"][1]["emotion"] as Dictionary)["fear_current"] = 20
		_adv(rt)
		rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
		_obey(rt)
		_eq(errs, "%s: cause" % row[0], _pending(rt).get("cause"), row[0])
		_eq(errs, "%s: line" % row[0], _spoken(rt, "abandon")[0], _line(rt, 0, _said("left_behind_" + str(row[0]))))
	return _res(errs)


## D-176: Echo 0 is hurt, `out` are Out, Echo 0 has no friend unless `bonds` gives one.
static func _rt_last(n: int, out: Array, bonds: Array = [], extra: Dictionary = {}) -> FlowRuntime:
	var rt := _rt(n, bonds, { 0: 90 })
	if not out.is_empty():
		_map(rt)[StageBondInterruptScript.BENCH_KEY] = out.map(func(i: int) -> String: return _id(rt, i))
	for key: String in extra:
		_map(rt)[key] = extra[key]
	_adv(rt)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	return rt


## V2-PROG-017 D-03: a fallen Echo is Out like a benched one. She raises no stop, does not help, and counts for "all Out".
static func _t_d5_a_fallen_echo_is_out() -> Dictionary:
	var errs: Array = []
	var fell := func(n: int, who: int, bonds: Array, hurt: Dictionary) -> FlowRuntime:
		var rt := _rt(n, bonds, hurt)
		HealthService.apply_fall(rt.flow_ctx.save_data["sanctum"]["roster"][who], { "fallen_share": 0.1 })
		_adv(rt)
		rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
		return rt
	_eq(errs, "she raises no stop", _pending(fell.call(3, 0, [[0, 1, 50]], {})), {})
	var last: FlowRuntime = fell.call(2, 1, [[0, 1, 50]], { 0: 90 })
	_eq(errs, "the last one standing stops", str(_pending(last).get("echo_id", "")), _id(last, 0))
	_eq(errs, "the fallen friend does not help", _pending(last).get("candidates"), [])
	_eq(errs, "Keep going then ends the path", _answer_info(last, "abandon")["info"].get("all_benched"), true)
	return _res(errs)


static func _t_d5_last_echo_stops_without_a_friend() -> Dictionary:
	var errs: Array = []
	var two := _rt_last(2, [1], [[0, 1, 20]])
	_eq(errs, "bond 20, friend Out: stop", str(_pending(two).get("echo_id", "")), _id(two, 0))
	_eq(errs, "bond 20: costs", _costs(two)["abandon"], { "benched": false, "bond": "thinner", "ends_path": true })
	_eq(errs, "two of three Out: stop", _pending(_rt_last(3, [1, 2])).is_empty(), false)
	_eq(errs, "one of three Out, no friend: low health stops her", _pending(_rt_last(3, [1])).get("no_helper"), true)
	_eq(errs, "solo party: none", _pending(_rt_last(1, [])), {})
	var scared := _rt(3, [], {})
	_map(scared)[StageBondInterruptScript.BENCH_KEY] = [_id(scared, 1)]
	_set_fear_at_refusal(scared, 0)
	_adv(scared)
	_eq(errs, "one of three Out, fear without a friend: none", _pending(scared), {})
	var guarded := _rt(2, [], { 0: 90 })
	_map(guarded)[StageBondInterruptScript.BENCH_KEY] = [_id(guarded, 1)]
	_map(guarded)["stop_events_seen"] = { StageBondInterruptScript.GUARD_PREFIX + _id(guarded, 0): true }
	_adv(guarded)
	_eq(errs, "guard blocks", _pending(guarded), {})
	_eq(errs, "cooldown blocks", _pending(_rt_last(2, [1], [], { StageBondInterruptScript.COOLDOWN_KEY: 3 })), {})
	# Every pair at the floor: the shared defeat changes nothing.
	var floor_v := int((ConfigService.get_bond_cfg(two.config_service)["limits"] as Dictionary)["automatic_floor"])
	_eq(errs, "at the floor", _costs(_rt_last(2, [1], [[0, 1, floor_v]]))["abandon"]["bond"], "none")
	# A friend on the bench: the leave is the same.
	_eq(errs, "friend Out: ends the path", _costs(_rt_last(2, [1], [[0, 1, 50]]))["abandon"]["ends_path"], true)
	_eq(errs, "normal stop: does not", _costs(_rt_c5(2, [[0, 1, 50]]))["abandon"]["ends_path"], false)
	return _res(errs)


## Saves, loads and enters the path again. `sanctum` adds the two clears of FlowSanctumState.enter, as Continue does.
static func _reload(rt: FlowRuntime, sanctum: bool) -> bool:
	var path: String = TestSaveHarness.fresh_save_path("d5_last_echo.json")
	if not SaveService.save_to_file(path, rt.flow_ctx.save_data, null, 0):
		return false
	rt.flow_ctx.save_data = SaveService.load_from_file(path, null, 0)["data"]
	TestSaveHarness.remove_save_artifacts(path)
	if sanctum:
		HealthService.return_home(rt.flow_ctx.save_data, {}, 0)
		StageBondInterruptScript.clear_path_state(rt.flow_ctx.save_data)
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 5)
	StageBondInterruptScript.drop_stale_stop(_map(rt), rt.flow_ctx.save_data, rt.logger, 5)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 6)
	return true


static func _t_d5_last_echo_go_back_reload_without_sanctum() -> Dictionary:
	var errs: Array = []
	var rt := _rt_last(2, [1], [[0, 1, 20]])
	if not _reload(rt, false):
		return { "ok": false, "error": "save refused" }
	_eq(errs, "stop kept after a reload", [str(_pending(rt).get("echo_id", "")), _costs(rt)["abandon"]["ends_path"]], [_id(rt, 0), true])
	_eq(errs, "line", _spoken(rt, "rescue"), [_line(rt, 0, _said("rescued_alone"))])
	_eq(errs, "no bond change", _str(rt, 0, 1), 20)
	_eq(errs, "the path goes on", [str(rt.flow_ctx.last_snapshot.get("type", "")), _bench(rt), str(_map(rt)["party_state"])],
		[FlowStateIds.STAGE_EXPLORE, [_id(rt, 1)], StageExploreModel.STATE_EXPLORING])
	return _res(errs)


## The Sanctum clears the bench, so the friend is back. The stop had no candidate, so the friend still says nothing.
static func _t_d5_last_echo_reload_through_sanctum() -> Dictionary:
	var errs: Array = []
	for choice: String in ["rescue", "abandon"]:
		var rt := _rt_last(2, [1], [[0, 1, 50]])
		var cause := str(_pending(rt).get("cause", ""))
		if not _reload(rt, true):
			return { "ok": false, "error": "save refused" }
		_eq(errs, "%s: stop kept, bench gone" % choice, [str(_pending(rt).get("echo_id", "")), _bench(rt)], [_id(rt, 0), []])
		var costs: Dictionary = _costs(rt)["abandon"]
		_eq(errs, "%s: normal labels" % choice, [costs["ends_path"], costs["benched"]], [false, true])
		var key := "rescued_alone" if choice == "rescue" else "left_behind_" + cause
		_eq(errs, "%s: one line" % choice, _spoken(rt, choice), [_line(rt, 0, _said(key))])
		_eq(errs, "%s: no bond change" % choice, _str(rt, 0, 1), 50)
		_eq(errs, "%s: the path goes on" % choice, [str(rt.flow_ctx.last_snapshot.get("type", "")), _bench(rt), str(_map(rt)["party_state"])],
			[FlowStateIds.STAGE_EXPLORE, [] if choice == "rescue" else [_id(rt, 0)], StageExploreModel.STATE_EXPLORING])
	return _res(errs)


## Echo 1 is Out at the stop and is the stronger friend. After the Sanctum it is back, but it was no candidate.
static func _t_d5_friend_line_only_from_a_candidate() -> Dictionary:
	var errs: Array = []
	for strength: int in [20, 50]:
		for choice: String in ["rescue", "abandon"]:
			var rt := _rt_last(3, [1], [[0, 1, 80], [0, 2, strength]])
			_eq(errs, "fixture: one candidate", (_pending(rt).get("candidates", []) as Array).map(func(c: Dictionary) -> String: return c["echo_id"]), [_id(rt, 2)])
			if not _reload(rt, true):
				return { "ok": false, "error": "save refused" }
			_obey(rt)
			var want := [_line(rt, 0, _said("rescued" if choice == "rescue" else "left_behind_damage"))]
			if strength == 50:
				want.append(_line(rt, 2, _said("friend_rescue" if choice == "rescue" else "friend_abandon", "her")))
			_gender(rt, 0, "female")
			_eq(errs, "%d %s: lines" % [strength, choice], _spoken(rt, choice), want)
	return _res(errs)


## The party bar draws a Resolve row by `faction`; a benched row has none and is drawn as the Out card.
static func _t_d5_scout_return_rows_carry_faction() -> Dictionary:
	var errs: Array = []
	for out: Array in [[1], []]:
		var rt := _rt(3, [], {})
		if not out.is_empty():
			_map(rt)[StageBondInterruptScript.BENCH_KEY] = [_id(rt, 1)]
		rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
		(rt.config_service._balance["data"]["stages"] as Dictionary)["escape_base_threshold"] = 0
		var snap: Dictionary = rt._venture_controller().handle_return_home({}, 2).replacement_snapshot
		var rows: Array = (snap.get("data", {}) as Dictionary).get("actors", [])
		var got: Array = rows.map(func(r: Dictionary) -> Array: return [r["id"], r.get("faction", ""), r.get("out", false)])
		var want: Array = []
		for i in 3:
			var benched := out.has(i)
			want.append([_id(rt, i), "" if benched else "echo", benched])
		_eq(errs, "rows, Out %s" % str(out), got, want)
	return _res(errs)


## The same packs and the same cause, with and without the other Echo Out.
static func _t_d5_last_echo_go_back_costs_as_a_normal_rescue() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for out: Array in [[1], []]:
		var rt := _rt_last(2, out, [[0, 1, 50]])
		_stage(rt)["earnings"] = [EarningsService.make_row("found:d5", EarningsService.SOURCE_FOUND, "money", 156, 18)]
		runs.append(_real_rescue(rt))
	_eq(errs, "last Echo = normal rescue", runs[0], runs[1])
	_eq(errs, "fixture: a pack loss and a rest Advance", [int(runs[0][0]) > 0, int(runs[0][3])], [true, 1])
	return _res(errs)


static func _t_d5_last_echo_keep_going_ends_the_path() -> Dictionary:
	var errs: Array = []
	var rt := _rt_last(2, [1], [[0, 1, 20]])
	var shared := int((ConfigService.get_bond_cfg(rt.config_service)["triggers"] as Dictionary)["stage_defeat_shared"])
	_stage(rt)["earnings"] = [EarningsService.make_row("found:d5", EarningsService.SOURCE_FOUND, "money", 40, 6)]
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	var snap: Dictionary = rt.flow_ctx.last_snapshot
	_eq(errs, "card", [str(snap.get("type", "")), str(snap["data"].get("run_type", ""))], [FlowStateIds.RESOLVE, "all_benched"])
	_eq(errs, "soft defeat", _str(rt, 0, 1), 20 + shared)
	# A second answer must change nothing.
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	_eq(errs, "packs settled once", [int(_stage(rt).get("settle_count", 0)), EarningsService.unsettled(_stage(rt)["earnings"]).size()], [1, 0])
	var index := int(_stage(rt).get("index", -1))
	var segments: Array = (rt.flow_ctx.save_data["realms"]["realm.01"]["realm_recovery_segments"] as Array) \
		.filter(func(s: Dictionary) -> bool: return int(s.get("stage_index", -1)) == index)
	_eq(errs, "one compromised Thread segment", segments.map(func(s: Dictionary) -> String: return str(s.get("quality_tier", ""))), ["compromised"])
	_eq(errs, "soft defeat once", _str(rt, 0, 1), 20 + shared)
	return _res(errs)


static func _t_d4_lines_reluctant_strongest_friend() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c7([_STRONG, _MEDIUM], [], { 1: -1 })
	_eq(errs, "fixture: first reluctant, second willing", _bands(rt).map(func(b: Array) -> bool: return b[1]), [true, false])
	_eq(errs, "two speakers", _spoken(rt, "rescue"), [_line(rt, 1, _said("reluctant")), _line(rt, 2, _said("friend_rescue"))])
	var alone := _rt_c7([_STRONG], [], { 1: -1 })
	_eq(errs, "no other friend: one row", _spoken(alone, "rescue"), [_line(alone, 1, _said("reluctant"))])
	return _res(errs)


## Keep going costs a friend pair 10, so a pair at 35 is no friend pair afterwards. The friend still speaks.
static func _t_d4_lines_friend_is_read_before_the_answer() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 35]])
	_gender(rt, 0, "female")
	_obey(rt)
	_eq(errs, "lines", _spoken(rt, "abandon"), [_line(rt, 0, _said("left_behind_damage")), _line(rt, 1, _said("friend_abandon", "her"))])
	_eq(errs, "fixture: no friend pair after", _str(rt, 0, 1) < 30, true)
	return _res(errs)


static func _t_d4_lines_turn_back() -> Dictionary:
	var errs: Array = []
	for row: Array in [["female", "her"], ["male", "him"]]:
		var rt := _rt_c7([_MEDIUM])
		_gender(rt, 0, row[0])
		var data: Dictionary = _answer(rt, "abandon").replacement_snapshot["data"]
		var turned: Dictionary = (data.get("bond_answer", {}) as Dictionary).get("turned_back", {})
		_eq(errs, "%s: turn-back line" % row[0], [turned.get("echo_id"), turned.get("line")], [_id(rt, 1), _said("turn_back", row[1])])
		_eq(errs, "%s: the rescue lines settle" % row[0], data.get("card_barks", []),
			[_line(rt, 0, _said("rescued")), _line(rt, 1, _said("friend_rescue"))])
		_eq(errs, "%s: the turn-back line is not saved" % row[0], JSON.stringify(rt.flow_ctx.save_data).contains(_said("turn_back", "").trim_suffix(" .")), false)
	return _res(errs)


static func _t_d4_lines_reload_then_advance() -> Dictionary:
	var errs: Array = []
	var rt := _rt_c5(2, [[0, 1, 50]])
	var want := _spoken(rt, "rescue")
	_eq(errs, "fixture: two lines", want.size(), 2)
	var path: String = TestSaveHarness.fresh_save_path("d4_lines.json")
	if not SaveService.save_to_file(path, rt.flow_ctx.save_data, null, 0):
		return { "ok": false, "error": "save refused" }
	rt.flow_ctx.save_data = SaveService.load_from_file(path, null, 0)["data"]
	TestSaveHarness.remove_save_artifacts(path)
	StageExploreStateScript._reset_session_state(rt.flow_ctx, 5)
	var data: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 6)["data"]
	_eq(errs, "kept after a reload", data.get("card_barks", []), want)
	_eq(errs, "no bond_answer", data.has("bond_answer"), false)
	_eq(errs, "advance accepted", _adv(rt, 7), "advanced")
	_eq(errs, "cleared", _map(rt).has("card_barks"), false)
	return _res(errs)


static func _t_d4_lines_all_benched_writes_none() -> Dictionary:
	var errs: Array = []
	var rt := _rt(2, [[0, 1, 50]], { 0: 90 })
	_map(rt)[StageBondInterruptScript.BENCH_KEY] = [_id(rt, 1)]
	_adv(rt)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	_eq(errs, "no error", _answer(rt, "abandon").error_code, "")
	_eq(errs, "fixture: all benched", StageBondInterruptScript.benched_ids(_map(rt)).size(), 2)
	_eq(errs, "no card barks", _map(rt).has("card_barks"), false)
	return _res(errs)
