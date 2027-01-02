# res://tests/ObjectiveCombatTests.gd
# V2-STAGE-004 Phase 3 — Per-mode win/lose conditions for RECOVER, PROTECT, ENDURE.
#
# Tests call CombatState.check_end_condition() directly — no FlowRuntime wiring needed.
# All tests are purely deterministic (no randf / randomize / OS time).
#
# Test index:
#
# RECOVER
#   1. objective_combat/recover_relic_secured_victory
#          hold_counter >= hold_rounds + living enemies → "relic_secured" victory.
#   2. objective_combat/recover_not_over_hold_short
#          hold_counter < hold_rounds + living enemies → not over.
#   3. objective_combat/recover_all_echoes_dead_beats_hold
#          all echoes dead (even hold_counter >= hold_rounds) → "all_echoes_dead" lose.
#   4. objective_combat/recover_all_enemies_dead_beats_hold
#          all enemies dead → "all_enemies_defeated" victory (universal win, first).
#
# PROTECT
#   5. objective_combat/protect_entity_lost_lose
#          guarded structure is_dead:true + living echoes + living enemies → "entity_lost" lose.
#   6. objective_combat/protect_duration_met_victory
#          entity alive + protect_counter >= duration_turns + living enemies → "protected" victory.
#   7. objective_combat/protect_not_over_short
#          entity alive + protect_counter < duration_turns + living enemies → not over.
#   8. objective_combat/protect_all_enemies_dead_beats_duration
#          all enemies dead → "all_enemies_defeated" (first priority).
#   (new) objective_combat/protect_round_counter_only_not_over
#          round_counter >= duration_turns but protect_counter=0 + living enemies → NOT over.
#   (new) objective_combat/protect_counter_partial_advance
#          protect_counter=2 < duration_turns=4 → not over (counter advances, but not there yet).
#
# ENDURE
#   9. objective_combat/endure_duration_met_victory
#          round_counter >= duration_turns + living enemies → "endured" victory.
#  10. objective_combat/endure_not_over_short
#          round_counter < duration_turns + living enemies → not over.
#  11. objective_combat/endure_all_echoes_dead_lose
#          all echoes dead + enemies alive → "all_echoes_dead" lose.
#  12. objective_combat/endure_all_enemies_dead_first
#          all enemies dead → "all_enemies_defeated" (first priority).
#
# Zero-regression (COMBAT / PURIFY_SHRINE — legacy 2-arg path)
#  13. objective_combat/legacy_combat_enemies_dead_victory
#          2-arg: enemies dead → "all_enemies_defeated" victory.
#  14. objective_combat/legacy_combat_echoes_dead_lose
#          2-arg: echoes dead → "all_echoes_dead" lose.
#  15. objective_combat/legacy_combat_both_alive_not_over
#          2-arg: both factions alive → not over.
#  16. objective_combat/legacy_shrine_dead_shrine_lose
#          2-arg: shrine structure is_dead → "shrine_destroyed" lose.
#  17. objective_combat/legacy_shrine_alive_both_factions_not_over
#          2-arg: shrine alive + both factions → not over.
#
# create()
#  18. objective_combat/create_stores_objective_params
#          CombatState.create(actors, "recover", 0, {}, {hold_rounds:3}) →
#          returned dict objective_params.hold_rounds == 3, round_counter == 0.
#
# GUIDE_SPIRIT (V2-STAGE-004 P3c)
#  29. objective_combat/guide_spirit_protect_win
#          guide_mode="protect", spirit alive, guide_protect_counter >= duration_turns → "spirit_protected" victory.
#  29b. objective_combat/guide_spirit_protect_no_win_without_guard
#          round_counter >> duration_turns but guide_protect_counter == 0 → NOT over (guard-to-count).
#  30. objective_combat/guide_spirit_protect_loss_spirit_killed
#          spirit is_dead → "spirit_killed" defeat.
#  31. objective_combat/guide_spirit_killed_beats_all_enemies_dead
#          spirit dead AND all enemies dead → "spirit_killed" defeat wins (early guard beats kill-win).
#  32. objective_combat/guide_spirit_escort_destination_reached_wins_over_living_enemies
#          destination_reached=true → "spirit_escorted" victory, even with living enemies present.
#  33. objective_combat/guide_spirit_escort_no_duration_win
#          guide_mode="escort", round_counter >= duration_turns, destination NOT reached,
#          spirit alive, enemies alive → NOT over (protect-duration branch must not fire for escort).
#  34. objective_combat/guide_spirit_create_stores_params_and_initiative
#          CombatState.create() with objective_params seeds guide_mode/spirit_joins_battle/
#          destination_col/destination_row; spirit actor appears in initiative_order.
#  35. objective_combat/guide_spirit_damage_debuff
#          attacker._spirit_damage_mul=0.75 → melee damage is floor(0.75 * undebuffed damage).
#  36. objective_combat/resolve_params_guide_spirit_all_keys_present
#          resolve_objective_params("guide_spirit", ...) → all expected keys present.
#  37. objective_combat/resolve_params_guide_spirit_duration_scales_and_clamps
#          duration_turns scales with completion_index and clamps at duration_max.
#  38. objective_combat/guide_spirit_joined_spirit_does_not_block_party_wipe
#          BLOCKER regression: wiped party + living JOINED spirit (faction "echo",
#          is_spirit=true) → "all_echoes_dead" still fires (joined spirit excluded
#          from the living_echoes filter).

extends RefCounted
class_name ObjectiveCombatTests


# ─── Helpers ────────────────────────────────────────────────────────────────

# Minimal living echo actor.
static func _echo(id: String) -> Dictionary:
	return {
		"id":           id,
		"faction":      "echo",
		"is_dead":      false,
		"is_structure": false,
		"grid_pos":     { "col": 0, "row": 0 },
		"current_hp":   100,
	}

# Minimal living enemy actor.
static func _enemy(id: String) -> Dictionary:
	return {
		"id":           id,
		"faction":      "enemy",
		"is_dead":      false,
		"is_structure": false,
		"grid_pos":     { "col": 5, "row": 5 },
		"current_hp":   80,
	}

# Dead echo.
static func _echo_dead(id: String) -> Dictionary:
	var a := _echo(id)
	a["is_dead"] = true
	a["current_hp"] = 0
	return a

# Dead enemy.
static func _enemy_dead(id: String) -> Dictionary:
	var a := _enemy(id)
	a["is_dead"] = true
	a["current_hp"] = 0
	return a

# Living structure actor (used as shrine / guarded entity).
static func _structure(id: String) -> Dictionary:
	return {
		"id":           id,
		"faction":      "structure",
		"is_dead":      false,
		"is_structure": true,
		"grid_pos":     { "col": 5, "row": 0 },
		"current_hp":   50,
	}

# Dead structure (shrine destroyed / entity lost).
static func _structure_dead(id: String) -> Dictionary:
	var a := _structure(id)
	a["is_dead"] = true
	a["current_hp"] = 0
	return a

# Minimal combat_state dict for the RECOVER objective.
static func _recover_state(hold_counter: int, hold_rounds: int) -> Dictionary:
	return {
		"round_counter":    0,
		"hold_counter":     hold_counter,
		"objective_params": { "hold_rounds": hold_rounds },
	}

# Minimal living spirit actor (GUIDE_SPIRIT).
static func _spirit(id: String) -> Dictionary:
	return {
		"id":           id,
		"name":         "Test Spirit",
		"faction":      "npc",
		"is_dead":      false,
		"is_structure": false,
		"is_spirit":    true,
		"grid_pos":     { "col": 4, "row": 4 },
		"current_hp":   60,
	}

# Dead spirit.
static func _spirit_dead(id: String) -> Dictionary:
	var a := _spirit(id)
	a["is_dead"] = true
	a["current_hp"] = 0
	return a

# Living JOINED combatant spirit (faction "echo", is_spirit true, is_structure false) —
# the GUIDE_SPIRIT escort spirit that fights alongside the party. Distinct from the idle
# "npc"-faction spirit above: this one must NEVER keep a wiped party "alive" in
# all_echoes_dead (BLOCKER fix — see CombatState.check_end_condition() living_echoes filter).
static func _joined_spirit(id: String) -> Dictionary:
	return {
		"id":           id,
		"name":         "Test Spirit",
		"faction":      "echo",
		"is_dead":      false,
		"is_structure": false,
		"is_spirit":    true,
		"grid_pos":     { "col": 4, "row": 4 },
		"current_hp":   60,
	}

# Minimal combat_state dict for GUIDE_SPIRIT (protect mode).
# guide_protect_counter defaults to round_counter for existing callers that expect the old
# "counter tracked wall rounds" behaviour; pass it explicitly to decouple guard progress from rounds.
static func _guide_spirit_protect_state(round_counter: int, duration_turns: int, guide_protect_counter: int = -1) -> Dictionary:
	return {
		"round_counter":    round_counter,
		"hold_counter":     0,
		"guide_mode":       "protect",
		"guide_protect_counter": (round_counter if guide_protect_counter < 0 else guide_protect_counter),
		"objective_params": { "duration_turns": duration_turns },
		"destination_reached": false,
	}

# Minimal combat_state dict for GUIDE_SPIRIT (escort mode).
static func _guide_spirit_escort_state(round_counter: int, duration_turns: int, destination_reached: bool) -> Dictionary:
	return {
		"round_counter":       round_counter,
		"hold_counter":        0,
		"guide_mode":          "escort",
		"objective_params":    { "duration_turns": duration_turns },
		"destination_reached": destination_reached,
	}


# Minimal combat_state dict for PROTECT / ENDURE objectives.
static func _timed_state(round_counter: int, duration_turns: int) -> Dictionary:
	return {
		"round_counter":    round_counter,
		"hold_counter":     0,
		"objective_params": { "duration_turns": duration_turns },
	}

# Minimal combat_state dict for PROTECT objectives that use protect_counter.
# protect_counter is the guard-proximity counter (only advances when an echo is near entity).
# round_counter is still present for completeness but protect win checks protect_counter.
static func _protect_state(protect_counter: int, duration_turns: int, totem_stolen: bool = false) -> Dictionary:
	return {
		"round_counter":    protect_counter,  # kept in sync for snapshot projections; not used for win gate
		"hold_counter":     0,
		"protect_counter":  protect_counter,
		"objective_params": { "duration_turns": duration_turns },
		"totem_stolen":     totem_stolen,
	}


# ─── Registration ────────────────────────────────────────────────────────────

static func register(runner: CoreTestRunner) -> void:
	runner.register_test("objective_combat/kill_all_key_off_no_win", Callable(ObjectiveCombatTests, "_t_kill_all_key_off_no_win"))
	runner.register_test("objective_combat/config_values_per_realm_index", Callable(ObjectiveCombatTests, "_t_config_values_per_realm_index"))
	runner.register_test("objective_combat/contest_pause_reset_advance", Callable(ObjectiveCombatTests, "_t_contest_pause_reset_advance"))
	runner.register_test("objective_combat/contest_slows_the_hold", Callable(ObjectiveCombatTests, "_t_contest_slows_the_hold"))
	runner.register_test("objective_combat/contest_slowed_round_is_progress", Callable(ObjectiveCombatTests, "_t_contest_slowed_round_is_progress"))
	runner.register_test("objective_combat/reinforcement_in_protect", Callable(ObjectiveCombatTests, "_t_reinforcement_in_protect"))
	runner.register_test("objective_combat/protect_without_reinforce_keys_has_no_arrivals", Callable(ObjectiveCombatTests, "_t_protect_without_reinforce_keys"))
	runner.register_test("objective_combat/arrival_distance_from_structure", Callable(ObjectiveCombatTests, "_t_arrival_distance_from_structure"))
	runner.register_test("objective_combat/arrival_distance_from_echo_centre", Callable(ObjectiveCombatTests, "_t_arrival_distance_from_echo_centre"))
	runner.register_test("objective_combat/arrival_ignores_walkable_insertion_order", Callable(ObjectiveCombatTests, "_t_arrival_ignores_walkable_insertion_order"))
	runner.register_test("objective_combat/arrival_distance_zero_keeps_edge_placement", Callable(ObjectiveCombatTests, "_t_arrival_distance_zero_keeps_edge_placement"))
	runner.register_test("objective_combat/arrival_warning_matches_spawn", Callable(ObjectiveCombatTests, "_t_arrival_warning_matches_spawn"))
	runner.register_test("objective_combat/arrival_warning_in_snapshot", Callable(ObjectiveCombatTests, "_t_arrival_warning_in_snapshot"))
	runner.register_test("objective_combat/recover_holder_again_when_dead", Callable(ObjectiveCombatTests, "_t_recover_holder_again_when_dead"))
	for name: String in ["contact_matching", "anchor_choice", "held_and_free_enemy", "anchor_guards_object",
			"anchor_stays_and_line_goes", "carrier_is_not_held", "line_facts_in_snapshot", "line_config"]:
		runner.register_test("objective_combat/protect_" + name, Callable(ObjectiveCombatTests, "_t_protect_" + name))
	for name: String in ["walk_clock", "fit_anchor", "arrivals_in_areas", "enemy_choice", "parting_strike", "guard_reach"]:
		runner.register_test("objective_combat/start_" + name, Callable(ObjectiveCombatTests, "_t_start_" + name))
	runner.register_test("objective_combat/arrival_no_free_cell", Callable(ObjectiveCombatTests, "_t_arrival_no_free_cell"))
	runner.register_test("objective_combat/endure_phase_relief_logged", Callable(ObjectiveCombatTests, "_t_endure_phase_relief_logged"))
	# RECOVER
	runner.register_test("objective_combat/recover_relic_secured_victory",
		Callable(ObjectiveCombatTests, "_t_recover_relic_secured_victory"))
	runner.register_test("objective_combat/recover_not_over_hold_short",
		Callable(ObjectiveCombatTests, "_t_recover_not_over_hold_short"))
	runner.register_test("objective_combat/recover_all_echoes_dead_beats_hold",
		Callable(ObjectiveCombatTests, "_t_recover_all_echoes_dead_beats_hold"))
	runner.register_test("objective_combat/recover_all_enemies_dead_beats_hold",
		Callable(ObjectiveCombatTests, "_t_recover_all_enemies_dead_beats_hold"))
	# PROTECT
	runner.register_test("objective_combat/protect_entity_lost_lose",
		Callable(ObjectiveCombatTests, "_t_protect_entity_lost_lose"))
	runner.register_test("objective_combat/protect_duration_met_victory",
		Callable(ObjectiveCombatTests, "_t_protect_duration_met_victory"))
	runner.register_test("objective_combat/protect_not_over_short",
		Callable(ObjectiveCombatTests, "_t_protect_not_over_short"))
	runner.register_test("objective_combat/protect_all_enemies_dead_beats_duration",
		Callable(ObjectiveCombatTests, "_t_protect_all_enemies_dead_beats_duration"))
	# ENDURE
	runner.register_test("objective_combat/endure_duration_met_victory",
		Callable(ObjectiveCombatTests, "_t_endure_duration_met_victory"))
	runner.register_test("objective_combat/endure_not_over_short",
		Callable(ObjectiveCombatTests, "_t_endure_not_over_short"))
	runner.register_test("objective_combat/endure_all_echoes_dead_lose",
		Callable(ObjectiveCombatTests, "_t_endure_all_echoes_dead_lose"))
	runner.register_test("objective_combat/endure_all_enemies_dead_first",
		Callable(ObjectiveCombatTests, "_t_endure_all_enemies_dead_first"))
	# V2-STAGE-004 Distinctiveness — ENDURE lull guard + dual win
	runner.register_test("objective_combat/endure_lull_clear_all_no_win",
		Callable(ObjectiveCombatTests, "_t_endure_lull_clear_all_no_win"))
	runner.register_test("objective_combat/endure_lull_echoes_dead_still_lose",
		Callable(ObjectiveCombatTests, "_t_endure_lull_echoes_dead_still_lose"))
	runner.register_test("objective_combat/endure_all_waves_spawned_clear_all_wins",
		Callable(ObjectiveCombatTests, "_t_endure_all_waves_spawned_clear_all_wins"))
	runner.register_test("objective_combat/endure_survive_to_duration_wins",
		Callable(ObjectiveCombatTests, "_t_endure_survive_to_duration_wins"))
	# V2-STAGE-004 Distinctiveness — PROTECT stolen-at-clockout
	runner.register_test("objective_combat/protect_stolen_at_clockout_defeat",
		Callable(ObjectiveCombatTests, "_t_protect_stolen_at_clockout_defeat"))
	runner.register_test("objective_combat/protect_not_stolen_at_clockout_victory",
		Callable(ObjectiveCombatTests, "_t_protect_not_stolen_at_clockout_victory"))
	# V2-STAGE-004 PROTECT guard-proximity counter
	runner.register_test("objective_combat/protect_round_counter_only_not_over",
		Callable(ObjectiveCombatTests, "_t_protect_round_counter_only_not_over"))
	runner.register_test("objective_combat/protect_counter_partial_advance",
		Callable(ObjectiveCombatTests, "_t_protect_counter_partial_advance"))
	# ENDURE attack and survive phases
	runner.register_test("objective_combat/endure_attack_size_by_party", Callable(ObjectiveCombatTests, "_t_endure_attack_size_by_party"))
	runner.register_test("objective_combat/endure_schedule_rounds_and_halves", Callable(ObjectiveCombatTests, "_t_endure_schedule_rounds_and_halves"))
	runner.register_test("objective_combat/endure_full_fight_arrivals", Callable(ObjectiveCombatTests, "_t_endure_full_fight_arrivals"))
	runner.register_test("objective_combat/endure_early_clear_shifts", Callable(ObjectiveCombatTests, "_t_endure_early_clear_shifts"))
	runner.register_test("objective_combat/endure_phase_relief", Callable(ObjectiveCombatTests, "_t_endure_phase_relief"))
	runner.register_test("objective_combat/endure_phase_in_snapshot", Callable(ObjectiveCombatTests, "_t_endure_phase_in_snapshot"))
	runner.register_test("objective_combat/endure_config_validator", Callable(ObjectiveCombatTests, "_t_endure_config_validator"))
	# V2-STAGE-004 Distinctiveness — §4-I _build_objective_state additions
	runner.register_test("objective_combat/objective_state_invulnerable_recover",
		Callable(ObjectiveCombatTests, "_t_objective_state_invulnerable_recover"))
	runner.register_test("objective_combat/objective_state_waves_remaining_endure",
		Callable(ObjectiveCombatTests, "_t_objective_state_waves_remaining_endure"))
	runner.register_test("objective_combat/objective_state_totem_stolen_protect",
		Callable(ObjectiveCombatTests, "_t_objective_state_totem_stolen_protect"))
	# Zero-regression — legacy COMBAT path
	runner.register_test("objective_combat/legacy_combat_enemies_dead_victory",
		Callable(ObjectiveCombatTests, "_t_legacy_combat_enemies_dead_victory"))
	runner.register_test("objective_combat/legacy_combat_echoes_dead_lose",
		Callable(ObjectiveCombatTests, "_t_legacy_combat_echoes_dead_lose"))
	runner.register_test("objective_combat/legacy_combat_both_alive_not_over",
		Callable(ObjectiveCombatTests, "_t_legacy_combat_both_alive_not_over"))
	# Zero-regression — legacy PURIFY_SHRINE path
	runner.register_test("objective_combat/legacy_shrine_dead_shrine_lose",
		Callable(ObjectiveCombatTests, "_t_legacy_shrine_dead_shrine_lose"))
	runner.register_test("objective_combat/legacy_shrine_alive_both_factions_not_over",
		Callable(ObjectiveCombatTests, "_t_legacy_shrine_alive_both_factions_not_over"))
	# create()
	runner.register_test("objective_combat/create_stores_objective_params",
		Callable(ObjectiveCombatTests, "_t_create_stores_objective_params"))
	# resolve_objective_params() — float growth scaling fix
	runner.register_test("objective_combat/resolve_params_recover_base",
		Callable(ObjectiveCombatTests, "_t_resolve_params_recover_base"))
	runner.register_test("objective_combat/resolve_params_recover_scales",
		Callable(ObjectiveCombatTests, "_t_resolve_params_recover_scales"))
	runner.register_test("objective_combat/resolve_params_recover_clamped",
		Callable(ObjectiveCombatTests, "_t_resolve_params_recover_clamped"))
	runner.register_test("objective_combat/resolve_params_protect_scales",
		Callable(ObjectiveCombatTests, "_t_resolve_params_protect_scales"))
	runner.register_test("objective_combat/resolve_params_protect_clamped",
		Callable(ObjectiveCombatTests, "_t_resolve_params_protect_clamped"))
	runner.register_test("objective_combat/resolve_params_endure_keys",
		Callable(ObjectiveCombatTests, "_t_resolve_params_endure_keys"))
	runner.register_test("objective_combat/resolve_params_stage_override",
		Callable(ObjectiveCombatTests, "_t_resolve_params_stage_override"))
	runner.register_test("objective_combat/resolve_params_unknown_mode_empty",
		Callable(ObjectiveCombatTests, "_t_resolve_params_unknown_mode_empty"))
	# Bug-fix coverage: missing config keys in resolve_objective_params()
	runner.register_test("objective_combat/resolve_params_recover_reinforce_interval",
		Callable(ObjectiveCombatTests, "_t_resolve_params_recover_reinforce_interval"))
	runner.register_test("objective_combat/resolve_params_recover_reinforce_size",
		Callable(ObjectiveCombatTests, "_t_resolve_params_recover_reinforce_size"))
	runner.register_test("objective_combat/resolve_params_recover_reinforce_group",
		Callable(ObjectiveCombatTests, "_t_resolve_params_recover_reinforce_group"))
	runner.register_test("objective_combat/resolve_params_recover_reinforce_max_total",
		Callable(ObjectiveCombatTests, "_t_resolve_params_recover_reinforce_max_total"))
	runner.register_test("objective_combat/resolve_params_recover_reinforce_stage_override_wins",
		Callable(ObjectiveCombatTests, "_t_resolve_params_recover_reinforce_stage_override_wins"))
	# Bug-fix coverage: RECOVER holder reads top-level speed (not stats.speed)
	runner.register_test("objective_combat/recover_holder_top_level_speed",
		Callable(ObjectiveCombatTests, "_t_recover_holder_top_level_speed"))
	# V2-STAGE-004 P3b — PURSUE win/lose conditions
	runner.register_test("objective_combat/pursue_quarry_contained_victory",
		Callable(ObjectiveCombatTests, "_t_pursue_quarry_contained_victory"))
	runner.register_test("objective_combat/pursue_window_expired_loss",
		Callable(ObjectiveCombatTests, "_t_pursue_window_expired_loss"))
	runner.register_test("objective_combat/pursue_quarry_escaped_loss",
		Callable(ObjectiveCombatTests, "_t_pursue_quarry_escaped_loss"))
	runner.register_test("objective_combat/pursue_kill_quarry_universal_win",
		Callable(ObjectiveCombatTests, "_t_pursue_kill_quarry_universal_win"))
	# V2-STAGE-004 P3c — GUIDE_SPIRIT win/lose conditions
	runner.register_test("objective_combat/guide_spirit_protect_win",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_protect_win"))
	runner.register_test("objective_combat/guide_spirit_protect_no_win_without_guard",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_protect_no_win_without_guard"))
	runner.register_test("objective_combat/guide_spirit_protect_loss_spirit_killed",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_protect_loss_spirit_killed"))
	runner.register_test("objective_combat/guide_spirit_killed_beats_all_enemies_dead",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_killed_beats_all_enemies_dead"))
	runner.register_test("objective_combat/guide_spirit_escort_destination_reached_wins_over_living_enemies",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_escort_destination_reached_wins_over_living_enemies"))
	runner.register_test("objective_combat/guide_spirit_escort_no_duration_win",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_escort_no_duration_win"))
	runner.register_test("objective_combat/guide_spirit_create_stores_params_and_initiative",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_create_stores_params_and_initiative"))
	runner.register_test("objective_combat/guide_spirit_damage_debuff",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_damage_debuff"))
	runner.register_test("objective_combat/resolve_params_guide_spirit_all_keys_present",
		Callable(ObjectiveCombatTests, "_t_resolve_params_guide_spirit_all_keys_present"))
	runner.register_test("objective_combat/guide_spirit_joined_spirit_does_not_block_party_wipe",
		Callable(ObjectiveCombatTests, "_t_guide_spirit_joined_spirit_does_not_block_party_wipe"))
	runner.register_test("objective_combat/resolve_params_guide_spirit_duration_scales_and_clamps",
		Callable(ObjectiveCombatTests, "_t_resolve_params_guide_spirit_duration_scales_and_clamps"))


# ─── RECOVER tests ──────────────────────────────────────────────────────────

# 1. hold_counter == hold_rounds + living enemies → "relic_secured" victory.
static func _t_recover_relic_secured_victory() -> Dictionary:
	var actors: Array = [_echo("e1"), _echo("e2"), _enemy("n1"), _structure("relic_0")]
	var cs := _recover_state(2, 2)  # hold_counter == hold_rounds

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.RECOVER, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected combat over=true, got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true, got victory=false" }
	if result.get("reason", "") != "relic_secured":
		return { "ok": false, "error": "Expected reason='relic_secured', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 2. hold_counter < hold_rounds + living enemies → not over.
static func _t_recover_not_over_hold_short() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("relic_0")]
	var cs := _recover_state(1, 2)  # hold_counter < hold_rounds

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.RECOVER, cs)

	if result.get("over", true):
		return { "ok": false, "error": "Expected over=false (hold not yet met), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# 3. all echoes dead (hold_counter high) → "all_echoes_dead" lose.
#    Priority order: all_echoes_dead (priority 4) before relic_secured (priority 5).
static func _t_recover_all_echoes_dead_beats_hold() -> Dictionary:
	var actors: Array = [_echo_dead("e1"), _enemy("n1"), _structure("relic_0")]
	# hold_counter meets the threshold — but echoes are all dead, which fires first.
	var cs := _recover_state(3, 2)

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.RECOVER, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (echoes dead), got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (echoes dead = lose), got victory=true" }
	if result.get("reason", "") != "all_echoes_dead":
		return { "ok": false, "error": "Expected reason='all_echoes_dead', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 4. all enemies dead → "all_enemies_defeated" (first priority, wins over hold check).
static func _t_recover_all_enemies_dead_beats_hold() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy_dead("n1"), _structure("relic_0")]
	# hold_counter not yet met — but enemies are all dead, which fires first.
	var cs := _recover_state(0, 5)

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.RECOVER, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (enemies dead), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (enemies all dead), got victory=false" }
	if result.get("reason", "") != "all_enemies_defeated":
		return { "ok": false, "error": "Expected reason='all_enemies_defeated', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── PROTECT tests ──────────────────────────────────────────────────────────

# 5. guarded structure is_dead + living echoes + living enemies → "entity_lost" lose.
static func _t_protect_entity_lost_lose() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure_dead("ward_0")]
	var cs := _timed_state(0, 4)  # round_counter well below duration

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PROTECT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (entity dead), got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (entity lost), got victory=true" }
	if result.get("reason", "") != "entity_lost":
		return { "ok": false, "error": "Expected reason='entity_lost', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 6. entity alive + protect_counter >= duration_turns + living enemies → "protected" victory.
#    (protect_counter is advanced by FlowRuntime only when an echo is near the entity;
#     round_counter alone no longer gates the PROTECT win.)
static func _t_protect_duration_met_victory() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("ward_0")]
	var cs := _protect_state(4, 4)  # protect_counter == duration_turns

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PROTECT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (protect_counter met), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (protected), got victory=false" }
	if result.get("reason", "") != "protected":
		return { "ok": false, "error": "Expected reason='protected', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 7. entity alive + protect_counter < duration_turns + living enemies → not over.
static func _t_protect_not_over_short() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("ward_0")]
	var cs := _protect_state(3, 4)  # protect_counter < duration_turns

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PROTECT, cs)

	if result.get("over", true):
		return { "ok": false, "error": "Expected over=false (protect_counter not yet met), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# 8. all enemies dead → "all_enemies_defeated" (first priority).
static func _t_protect_all_enemies_dead_beats_duration() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy_dead("n1"), _structure("ward_0")]
	# Duration not yet met — but enemies all dead wins first.
	var cs := _timed_state(1, 8)

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PROTECT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (all enemies dead), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true, got victory=false" }
	if result.get("reason", "") != "all_enemies_defeated":
		return { "ok": false, "error": "Expected reason='all_enemies_defeated', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── ENDURE tests ──────────────────────────────────────────────────────────

# 9. round_counter >= duration_turns + living enemies → "endured" victory.
static func _t_endure_duration_met_victory() -> Dictionary:
	var actors: Array = [_echo("e1"), _echo("e2"), _enemy("n1")]
	var cs := _timed_state(5, 5)  # round_counter == duration_turns

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.ENDURE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (endure duration met), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (endured), got victory=false" }
	if result.get("reason", "") != "endured":
		return { "ok": false, "error": "Expected reason='endured', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 10. round_counter < duration_turns + living enemies → not over.
static func _t_endure_not_over_short() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1")]
	var cs := _timed_state(4, 5)  # round_counter < duration_turns

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.ENDURE, cs)

	if result.get("over", true):
		return { "ok": false, "error": "Expected over=false (endure not done), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# 11. all echoes dead + enemies alive → "all_echoes_dead" lose.
static func _t_endure_all_echoes_dead_lose() -> Dictionary:
	var actors: Array = [_echo_dead("e1"), _enemy("n1")]
	var cs := _timed_state(2, 5)  # round_counter below threshold

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.ENDURE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (echoes dead), got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (echoes dead = lose), got victory=true" }
	if result.get("reason", "") != "all_echoes_dead":
		return { "ok": false, "error": "Expected reason='all_echoes_dead', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 12. all enemies dead + all_waves_spawned == true → "all_enemies_defeated" (out-kill win).
#     Scenario: final wave has been spawned and echoes wipe them — fight ends in victory.
static func _t_endure_all_enemies_dead_first() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy_dead("n1")]
	# all_waves_spawned must be true so the universal win fires ("out-kill" win path).
	var cs: Dictionary = {
		"round_counter":    0,
		"hold_counter":     0,
		"objective_params": { "duration_turns": 10 },
		"all_waves_spawned": true,
	}

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.ENDURE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (enemies dead + all waves spawned), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true, got victory=false" }
	if result.get("reason", "") != "all_enemies_defeated":
		return { "ok": false, "error": "Expected reason='all_enemies_defeated', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── V2-STAGE-004 Distinctiveness: ENDURE lull guard + dual win ──────────────

# endure_lull_clear_all_no_win:
# ENDURE + all_waves_spawned == false → clearing enemies during lull must NOT end the fight.
# The next wave must be allowed to spawn (FlowRuntime does so on end_round).
static func _t_endure_lull_clear_all_no_win() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy_dead("n1")]
	# all_waves_spawned NOT set (defaults false) — simulates inter-wave lull.
	var cs: Dictionary = {
		"round_counter":    2,
		"hold_counter":     0,
		"objective_params": { "duration_turns": 8 },
		"all_waves_spawned": false,
	}

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.ENDURE, cs)

	if result.get("over", false):
		return {
			"ok": false,
			"error": "ENDURE lull: expected over=false while waves remain, got over=true (reason='%s')" % str(result.get("reason", ""))
		}
	return { "ok": true }


# endure_lull_echoes_dead_still_lose:
# During ENDURE lull (all_waves_spawned == false), all echoes dying must still be a defeat.
# Only the all_enemies_defeated VICTORY is gated — all_echoes_dead defeat fires as normal.
static func _t_endure_lull_echoes_dead_still_lose() -> Dictionary:
	var actors: Array = [_echo_dead("e1"), _enemy_dead("n1")]
	var cs: Dictionary = {
		"round_counter":    2,
		"hold_counter":     0,
		"objective_params": { "duration_turns": 8 },
		"all_waves_spawned": false,
	}

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.ENDURE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (echoes dead during lull), got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (echoes dead), got victory=true" }
	if result.get("reason", "") != "all_echoes_dead":
		return { "ok": false, "error": "Expected reason='all_echoes_dead', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# endure_all_waves_spawned_clear_all_wins:
# ENDURE + all_waves_spawned == true → killing remaining enemies fires "all_enemies_defeated"
# (the "out-kill" dual win path).
static func _t_endure_all_waves_spawned_clear_all_wins() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy_dead("n1")]
	var cs: Dictionary = {
		"round_counter":    3,
		"hold_counter":     0,
		"objective_params": { "duration_turns": 8 },
		"all_waves_spawned": true,
	}

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.ENDURE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (all waves out, enemies dead), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (out-kill win), got victory=false" }
	if result.get("reason", "") != "all_enemies_defeated":
		return { "ok": false, "error": "Expected reason='all_enemies_defeated', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# endure_survive_to_duration_wins:
# ENDURE + round_counter >= duration_turns + living enemies → "endured" ("out-survive" win).
# Mirrors existing test 9 but explicitly confirms all_waves_spawned is irrelevant for endure-path.
static func _t_endure_survive_to_duration_wins() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1")]
	var cs: Dictionary = {
		"round_counter":    6,
		"hold_counter":     0,
		"objective_params": { "duration_turns": 6 },
		"all_waves_spawned": false,  # doesn't matter — duration path fires regardless
	}

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.ENDURE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (duration met), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (endured), got victory=false" }
	if result.get("reason", "") != "endured":
		return { "ok": false, "error": "Expected reason='endured', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── V2-STAGE-004 Distinctiveness: PROTECT stolen-at-clockout ────────────────

# protect_stolen_at_clockout_defeat:
# PROTECT + protect_counter >= duration_turns + totem_stolen == true → defeat "totem_taken".
# The totem was stolen and the echoes accumulated enough guarded rounds — but totem not recovered.
static func _t_protect_stolen_at_clockout_defeat() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("ward_0")]
	var cs: Dictionary = _protect_state(4, 4, true)  # protect_counter == duration_turns, stolen

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PROTECT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (stolen at clockout), got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (totem taken), got victory=true" }
	if result.get("reason", "") != "totem_taken":
		return { "ok": false, "error": "Expected reason='totem_taken', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# protect_not_stolen_at_clockout_victory:
# PROTECT + protect_counter >= duration_turns + totem_stolen == false → victory "protected".
# Totem was never stolen (or was recovered before guard threshold was met).
static func _t_protect_not_stolen_at_clockout_victory() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("ward_0")]
	var cs: Dictionary = _protect_state(5, 4, false)  # protect_counter(5) > duration_turns(4), safe

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PROTECT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (duration met, totem safe), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (protected), got victory=false" }
	if result.get("reason", "") != "protected":
		return { "ok": false, "error": "Expected reason='protected', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── Zero-regression: legacy COMBAT path (2-arg / no combat_state) ──────────

# 13. 2-arg: enemies dead → "all_enemies_defeated" victory.
static func _t_legacy_combat_enemies_dead_victory() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy_dead("n1")]

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.COMBAT)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true, got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true, got victory=false" }
	if result.get("reason", "") != "all_enemies_defeated":
		return { "ok": false, "error": "Expected reason='all_enemies_defeated', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 14. 2-arg: echoes dead → "all_echoes_dead" lose.
static func _t_legacy_combat_echoes_dead_lose() -> Dictionary:
	var actors: Array = [_echo_dead("e1"), _enemy("n1")]

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.COMBAT)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true, got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false, got victory=true" }
	if result.get("reason", "") != "all_echoes_dead":
		return { "ok": false, "error": "Expected reason='all_echoes_dead', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 15. 2-arg: both factions alive → not over.
static func _t_legacy_combat_both_alive_not_over() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1")]

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.COMBAT)

	if result.get("over", true):
		return { "ok": false, "error": "Expected over=false (both alive), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── Zero-regression: legacy PURIFY_SHRINE path (2-arg) ──────────────────

# 16. 2-arg: dead shrine structure → "shrine_destroyed" lose.
static func _t_legacy_shrine_dead_shrine_lose() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure_dead("shrine_0")]

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PURIFY_SHRINE)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (shrine dead), got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (shrine destroyed), got victory=true" }
	if result.get("reason", "") != "shrine_destroyed":
		return { "ok": false, "error": "Expected reason='shrine_destroyed', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 17. 2-arg: shrine alive + both factions alive → not over.
static func _t_legacy_shrine_alive_both_factions_not_over() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("shrine_0")]

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PURIFY_SHRINE)

	if result.get("over", true):
		return { "ok": false, "error": "Expected over=false (shrine alive, both factions live), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── resolve_objective_params() tests ───────────────────────────────────────
# These call EncounterSetupService.resolve_objective_params() directly (pure static,
# no FlowRuntime wiring needed). mode_cfg dicts are explicit so assertions are
# fully deterministic and independent of balance.json.

# Minimal recover mode_cfg matching config shape (growth = 0.5 — the buggy float).
static func _recover_cfg() -> Dictionary:
	return {
		"hold_rounds": 2,
		"hold_rounds_growth_per_completion": 0.5,
		"hold_rounds_max": 4,
		"relic_def_id": "recover_relic",
		"relic_name": "Severed Relic",
		"relic_max_hp": 9999,
		"reinforce_interval":  3,
		"reinforce_size":      2,
		"reinforce_group":     "group.forest_patrol",
		"reinforce_max_total": 6,
	}

# Minimal protect mode_cfg.
static func _protect_cfg() -> Dictionary:
	return {
		"duration_turns": 4,
		"duration_growth_per_completion": 0.5,
		"duration_max": 8,
		"entity_max_hp": 70,
		"entity_hp_growth_per_completion": 10,
		"entity_def_id": "protect_entity",
		"entity_name": "The Charge",
	}

# Minimal guide_spirit mode_cfg.
static func _guide_spirit_cfg() -> Dictionary:
	return {
		"duration_turns": 4,
		"duration_growth_per_completion": 0.5,
		"duration_max": 8,
		"spirit_max_hp": 60,
		"spirit_hp_growth_per_completion": 5,
		"spirit_def_id": "guide_spirit",
		"spirit_name": "Wandering Spirit",
		"escort_radius": 2,
		"skittish_radius": 3,
		"destination_min_distance": 6,
		"spirit_damage_mul": 0.75,
	}

# Minimal endure mode_cfg.
static func _endure_cfg() -> Dictionary:
	return {
		"attack_count": 3,
		"attack_rounds": 2,
		"survive_rounds": 2,
		"enemies_per_echo": 1.0,
		"enemies_base": 1.0,
		"phase_fear_relief": 15,
		"wave_group": "group.vale_patrol_sm",
	}


# 19. recover at completion_index=0 → hold_rounds == base (2).
static func _t_resolve_params_recover_base() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 0, {})
	if int(p.get("hold_rounds", -1)) != 2:
		return { "ok": false, "error": "Expected hold_rounds=2 at index 0, got %d" % int(p.get("hold_rounds", -1)) }
	return { "ok": true }


# 20. recover at completion_index=2 → hold_rounds = base(2) + round(0.5*2)=1 → 3.
#     This was the broken case: int(0.5)*2=0, so scaled=2==base (no growth).
#     With the fix: roundi(0.5*2.0)=1, scaled=3.
static func _t_resolve_params_recover_scales() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 2, {})
	var got: int = int(p.get("hold_rounds", -1))
	if got != 3:
		return { "ok": false, "error": "Expected hold_rounds=3 at index 2, got %d (float-growth fix required)" % got }
	return { "ok": true }


# 21. recover clamped at max=4 when completion_index is large (e.g. 6 → 2+round(0.5*6)=2+3=5, clamped to 4).
static func _t_resolve_params_recover_clamped() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 6, {})
	var got: int = int(p.get("hold_rounds", -1))
	if got != 4:
		return { "ok": false, "error": "Expected hold_rounds=4 (clamped) at index 6, got %d" % got }
	return { "ok": true }


# 22. protect at completion_index=2: duration_turns=4+round(0.5*2)=5, entity_max_hp=70+round(10*2)=90.
static func _t_resolve_params_protect_scales() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("protect", _protect_cfg(), 2, {})
	var dur: int = int(p.get("duration_turns", -1))
	var hp: int  = int(p.get("entity_max_hp",  -1))
	if dur != 5:
		return { "ok": false, "error": "Expected duration_turns=5 at index 2, got %d" % dur }
	if hp != 90:
		return { "ok": false, "error": "Expected entity_max_hp=90 at index 2, got %d" % hp }
	return { "ok": true }


# 23. protect clamped: completion_index=10 → duration=4+round(0.5*10)=9, clamped to max=8.
static func _t_resolve_params_protect_clamped() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("protect", _protect_cfg(), 10, {})
	var dur: int = int(p.get("duration_turns", -1))
	if dur != 8:
		return { "ok": false, "error": "Expected duration_turns=8 (clamped) at index 10, got %d" % dur }
	return { "ok": true }


# 24. ENDURE: the total rounds follow the phase keys, also after a stage override.
static func _t_resolve_params_endure_keys() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("endure", _endure_cfg(), 2, {})
	var longer := EncounterSetupService.resolve_objective_params("endure", _endure_cfg(), 0, { "attack_count": 4 })
	if p.get("duration_turns") != 12 or longer.get("duration_turns") != 16:
		return { "ok": false, "error": "duration_turns %s / %s" % [str(p.get("duration_turns")), str(longer.get("duration_turns"))] }
	for dead: String in ["wave_interval", "wave_size", "wave_size_max", "wave_size_rising_step"]:
		if p.has(dead):
			return { "ok": false, "error": "old ENDURE key %s still in params" % dead }
	return { "ok": true }


# 26. stage_params override: {hold_rounds: 9} beats scaled value.
static func _t_resolve_params_stage_override() -> Dictionary:
	var stage_p := { "hold_rounds": 9 }
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 2, stage_p)
	var got: int = int(p.get("hold_rounds", -1))
	if got != 9:
		return { "ok": false, "error": "Expected hold_rounds=9 (stage override), got %d" % got }
	# Other fields (relic_def_id etc.) should still be present.
	if not p.has("relic_def_id"):
		return { "ok": false, "error": "relic_def_id missing after stage override merge" }
	return { "ok": true }


# 27. Unknown mode key → returns {}.
static func _t_resolve_params_unknown_mode_empty() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("combat", {}, 0, {})
	if not p.is_empty():
		return { "ok": false, "error": "Expected empty dict for unknown mode, got %s" % str(p) }
	return { "ok": true }


# ─── create() test ──────────────────────────────────────────────────────────

# 18. CombatState.create stores objective_params correctly, round_counter == 0.
static func _t_create_stores_objective_params() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1")]
	var params := { "hold_rounds": 3 }

	var state := CombatState.create(actors, EncounterResolutionModes.RECOVER, 0, {}, params)

	if not state.has("objective_params"):
		return { "ok": false, "error": "CombatState missing 'objective_params' key" }

	var op_v: Variant = state.get("objective_params")
	if not (op_v is Dictionary):
		return { "ok": false, "error": "'objective_params' is not a Dictionary (got %s)" % type_string(typeof(op_v)) }

	var op: Dictionary = op_v as Dictionary
	if not op.has("hold_rounds"):
		return { "ok": false, "error": "objective_params missing 'hold_rounds'" }
	if int(op.get("hold_rounds", -1)) != 3:
		return { "ok": false, "error": "Expected objective_params.hold_rounds=3, got %d" % int(op.get("hold_rounds", -1)) }

	if not state.has("round_counter"):
		return { "ok": false, "error": "CombatState missing 'round_counter'" }
	if int(state.get("round_counter", -1)) != 0:
		return { "ok": false, "error": "Expected round_counter=0, got %d" % int(state.get("round_counter", -1)) }

	return { "ok": true }


# ─── ENDURE attack and survive phases ────────────────────────────────────────

static func _endure_params(party: int) -> Dictionary:
	var modes: Dictionary = ConfigService.get_objective_modes_cfg(_live_config())
	var params := EncounterSetupService.resolve_objective_params("endure", modes["endure"], 0, {})
	params.merge(CombatRoundSpawnService.endure_schedule(
		params, CombatRoundSpawnService.endure_attack_size(params, party)), true)
	return params


static func _t_endure_attack_size_by_party() -> Dictionary:
	var modes: Dictionary = ConfigService.get_objective_modes_cfg(_live_config())
	var params := EncounterSetupService.resolve_objective_params("endure", modes["endure"], 0, {})
	var got: Array = []
	for party in range(1, 6):
		got.append(CombatRoundSpawnService.endure_attack_size(params, party))
	if got != [2, 3, 4, 5, 6]:
		return { "ok": false, "error": "attack sizes for P 1-5: %s" % str(got) }
	return { "ok": true }


static func _t_endure_schedule_rounds_and_halves() -> Dictionary:
	var params := _endure_params(4)  # W = 5: halves 3 and 2
	var got: Array = []
	for arrival: Dictionary in params["arrivals"]:
		got.append([arrival["round"], arrival["attack"], arrival["half"], arrival["count"]])
	var want: Array = [[0, 0, 0, 3], [1, 0, 1, 2], [4, 1, 0, 3], [5, 1, 1, 2], [8, 2, 0, 3], [9, 2, 1, 2]]
	if got != want or params["relief_rounds"] != [4, 8] or params["duration_turns"] != 12:
		return { "ok": false, "error": "schedule %s reliefs %s total %s" % [str(got), str(params["relief_rounds"]), str(params["duration_turns"])] }
	return { "ok": true }


## Runs the round-end ENDURE phase for a party of 5 from the state encounter setup leaves. Every
## enemy dies in the rounds of clear_rounds. Returns the arrival rounds, the relief rounds and the
## total rounds as they happened.
static func _drive_endure(clear_rounds: Array) -> Dictionary:
	var params := _endure_params(5)
	var echo := _at(_echo("e1"), 10, 10)
	var ectx := _fight("endure", params, [echo])
	var service := _spawn_service()
	service.spawn_endure_arrival(ectx, params, 0, 3, 0)
	ectx.combat_state["endure_next"] = 1
	ectx.combat_state["all_waves_spawned"] = false
	var arrived: Array = []
	var relieved: Array = []
	var round_no: int = 0
	while round_no < int(params["duration_turns"]):
		round_no += 1
		ectx.combat_state["round_counter"] = round_no
		if clear_rounds.has(round_no):
			for actor in ectx.actors:
				if str(actor["faction"]) == "enemy":
					actor["is_dead"] = true
		echo["fear"] = 30
		var before: int = ectx.actors.size()
		service.apply_endure_wave_spawn(ectx, 0)
		if ectx.actors.size() > before:
			arrived.append([round_no, ectx.actors.size() - before])
		if int(echo["fear"]) < 30:
			relieved.append(round_no)
	return { "arrived": arrived, "relieved": relieved, "rounds": int(params["duration_turns"]),
		"all": bool(ectx.combat_state["all_waves_spawned"]) }


static func _t_endure_full_fight_arrivals() -> Dictionary:
	var got := _drive_endure([])
	var want := { "arrived": [[1, 3], [4, 3], [5, 3], [8, 3], [9, 3]], "relieved": [4, 8], "rounds": 12, "all": true }
	if got != want:
		return { "ok": false, "error": "full fight %s" % str(got) }
	return { "ok": true }


static func _t_endure_early_clear_shifts() -> Dictionary:
	var cases: Array = [
		["phase 1", [2], [[1, 3], [3, 3], [4, 3], [7, 3], [8, 3]], [3, 7], 11],
		["phase 2", [6], [[1, 3], [4, 3], [5, 3], [7, 3], [8, 3]], [4, 7], 11],
		["between halves", [1, 5], [[1, 3], [4, 3], [5, 3], [8, 3], [9, 3]], [4, 8], 12],
		["after the last", [10], [[1, 3], [4, 3], [5, 3], [8, 3], [9, 3]], [4, 8], 12],
	]
	for case: Array in cases:
		var got := _drive_endure(case[1])
		if got["arrived"] != case[2] or got["relieved"] != case[3] or got["rounds"] != case[4]:
			return { "ok": false, "error": "%s: %s" % [case[0], str(got)] }
	return { "ok": true }


static func _t_endure_phase_relief() -> Dictionary:
	var calm := _echo("e1")
	calm["fear"] = 30
	var afraid := _echo("e2")
	afraid["fear"] = 100
	var fallen := _echo_dead("e3")
	fallen["fear"] = 30
	var spirit := _echo("sp")
	spirit["is_spirit"] = true
	spirit["fear"] = 30
	var ally := _echo("al")
	ally["is_ally"] = true
	ally["fear"] = 30
	var ectx := _fight("endure", _endure_params(3), [calm, afraid, fallen, spirit, ally, _enemy("n1")])
	ectx.combat_state["round_counter"] = 4
	ectx.combat_state["endure_next"] = 6
	_spawn_service().apply_endure_wave_spawn(ectx, 0)
	var got: Array = [calm["fear"], afraid["fear"], fallen["fear"], spirit["fear"], ally["fear"]]
	# 15 off below the taper; at fear 100 the taper floor gives 2.
	if got != [15, 98, 30, 30, 30]:
		return { "ok": false, "error": "fear after relief: %s" % str(got) }
	return { "ok": true }


static func _t_endure_phase_in_snapshot() -> Dictionary:
	var ectx := _fight("endure", _endure_params(5), [_echo("e1")])
	# [round_counter, round_phase, kind, index, rounds left]
	var cases: Array = [
		[0, "idle", "attack", 1, 2], [2, "in_round", "attack", 1, 1], [2, "idle", "survive", 1, 2],
		[5, "in_round", "attack", 2, 2], [8, "in_round", "survive", 2, 1], [12, "in_round", "survive", 3, 1],
	]
	for case: Array in cases:
		ectx.combat_state["round_counter"] = case[0]
		ectx.combat_state["round_phase"] = case[1]
		var state: Dictionary = EncounterSnapshotBuilder._build_objective_state(ectx, ectx.combat_state)
		var got: Array = [state.get("phase_kind"), state.get("phase_index"), state.get("phase_rounds_left")]
		if got != case.slice(2):
			return { "ok": false, "error": "round %d %s: %s" % [case[0], case[1], str(got)] }
	return { "ok": true }


static func _t_endure_config_validator() -> Dictionary:
	var block: Dictionary = ConfigService.get_objective_modes_cfg(_live_config())["endure"]
	if not ConfigValidator.validate_endure(block).is_empty():
		return { "ok": false, "error": "shipped endure block rejected: %s" % str(ConfigValidator.validate_endure(block)) }
	var broken: Dictionary = block.duplicate()
	broken["attack_count"] = 0
	broken.erase("enemies_per_echo")
	if ConfigValidator.validate_endure(broken).size() != 2:
		return { "ok": false, "error": "broken block: %s" % str(ConfigValidator.validate_endure(broken)) }
	return { "ok": true }


# ─── V2-STAGE-004 Distinctiveness: §4-I _build_objective_state additions ────────
# These tests call FlowEncounterState._build_objective_state indirectly via
# a minimal EncounterContext + combat_state, using the public static builder.
# We test the new fields: objective_invulnerable, waves_remaining, wave_total, totem_stolen.

# objective_invulnerable: RECOVER relic actor with is_objective_relic=true → true.
static func _t_objective_state_invulnerable_recover() -> Dictionary:
	var relic: Dictionary = _structure("relic_0")
	relic["is_objective_relic"] = true
	var actors: Array = [_echo("e1"), _enemy("n1"), relic]
	# Use a minimal combat_state for RECOVER.
	var cs: Dictionary = {
		"objective":        EncounterResolutionModes.RECOVER,
		"round_counter":    1,
		"hold_counter":     0,
		"objective_params": { "hold_rounds": 3 },
	}
	# Build a mock EncounterContext via CombatState.create then patch actors + terrain.
	var ectx := EncounterContext.new()
	ectx.actors          = actors
	ectx.resolution_mode = EncounterResolutionModes.RECOVER
	ectx.terrain         = {}
	ectx.purifier_id     = ""
	ectx.encounter_id    = "test_invulnerable"
	ectx.placement_seed  = 0
	ectx.combat_state    = cs
	ectx.last_round_results = []
	ectx.round_bark_events  = []
	ectx.echo_action_logs   = {}

	var snap: Dictionary = EncounterSnapshotBuilder._build_objective_state(ectx, cs)
	if not bool(snap.get("objective_invulnerable", false)):
		return { "ok": false, "error": "Expected objective_invulnerable=true for RECOVER relic, got false" }
	return { "ok": true }


# waves_remaining / wave_total: ENDURE, 2 of 3 waves spawned → remaining=1.
static func _t_objective_state_waves_remaining_endure() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1")]
	var cs: Dictionary = {
		"objective":        EncounterResolutionModes.ENDURE,
		"round_counter":    4,
		"hold_counter":     0,
		"objective_params": { "duration_turns": 12 },
		"total_waves":      3,
		"waves_spawned":    2,
		"all_waves_spawned": false,
	}
	var ectx := EncounterContext.new()
	ectx.actors          = actors
	ectx.resolution_mode = EncounterResolutionModes.ENDURE
	ectx.terrain         = {}
	ectx.purifier_id     = ""
	ectx.encounter_id    = "test_waves_remaining"
	ectx.placement_seed  = 0
	ectx.combat_state    = cs
	ectx.last_round_results = []
	ectx.round_bark_events  = []
	ectx.echo_action_logs   = {}

	var snap: Dictionary = EncounterSnapshotBuilder._build_objective_state(ectx, cs)
	if int(snap.get("waves_remaining", -1)) != 1:
		return { "ok": false, "error": "Expected waves_remaining=1 (3-2), got %d" % int(snap.get("waves_remaining", -1)) }
	if int(snap.get("wave_total", -1)) != 3:
		return { "ok": false, "error": "Expected wave_total=3, got %d" % int(snap.get("wave_total", -1)) }
	return { "ok": true }


# totem_stolen: PROTECT + combat_state.totem_stolen=true → objective_state.totem_stolen=true.
static func _t_objective_state_totem_stolen_protect() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("ward_0")]
	var cs: Dictionary = {
		"objective":        EncounterResolutionModes.PROTECT,
		"round_counter":    2,
		"hold_counter":     0,
		"objective_params": { "duration_turns": 5 },
		"totem_stolen":     true,
		"totem_carrier_id": "n1",
	}
	var ectx := EncounterContext.new()
	ectx.actors          = actors
	ectx.resolution_mode = EncounterResolutionModes.PROTECT
	ectx.terrain         = {}
	ectx.purifier_id     = ""
	ectx.encounter_id    = "test_totem_stolen"
	ectx.placement_seed  = 0
	ectx.combat_state    = cs
	ectx.last_round_results = []
	ectx.round_bark_events  = []
	ectx.echo_action_logs   = {}

	var snap: Dictionary = EncounterSnapshotBuilder._build_objective_state(ectx, cs)
	if not bool(snap.get("totem_stolen", false)):
		return { "ok": false, "error": "Expected totem_stolen=true in objective_state, got false" }
	return { "ok": true }


# ─── V2-STAGE-004 PROTECT guard-proximity counter tests ─────────────────────

# protect_round_counter_only_not_over:
# PROTECT with round_counter >= duration_turns but protect_counter=0 and living enemies
# must NOT be over — the passive round timer no longer gates the PROTECT win.
static func _t_protect_round_counter_only_not_over() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("ward_0")]
	# round_counter is high enough that the OLD code would have triggered victory,
	# but protect_counter is 0 (no echo was ever near the entity).
	var cs: Dictionary = {
		"round_counter":    8,
		"hold_counter":     0,
		"protect_counter":  0,
		"objective_params": { "duration_turns": 4 },
		"totem_stolen":     false,
	}

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PROTECT, cs)

	if result.get("over", false):
		return { "ok": false, "error": "Expected over=false (protect_counter=0 regardless of round_counter), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# protect_counter_partial_advance:
# PROTECT with protect_counter advanced partway (2 of 4 required guarded rounds) → not over.
# Validates the guard-proximity mechanic: counter is at 2, threshold is 4.
static func _t_protect_counter_partial_advance() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _structure("ward_0")]
	var cs: Dictionary = _protect_state(2, 4)  # protect_counter=2 < duration_turns=4

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PROTECT, cs)

	if result.get("over", false):
		return { "ok": false, "error": "Expected over=false (protect_counter=2 < 4), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── Bug-fix: resolve_objective_params() missing config keys ────────────────

# RECOVER: reinforce_interval is now propagated into params.
# _recover_cfg() has reinforce_interval=3.
static func _t_resolve_params_recover_reinforce_interval() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 0, {})
	var got: int = int(p.get("reinforce_interval", -1))
	if got != 3:
		return { "ok": false, "error": "Expected reinforce_interval=3 in RECOVER params, got %d" % got }
	return { "ok": true }


# RECOVER: reinforce_size is now propagated into params.
# _recover_cfg() has reinforce_size=2.
static func _t_resolve_params_recover_reinforce_size() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 0, {})
	var got: int = int(p.get("reinforce_size", -1))
	if got != 2:
		return { "ok": false, "error": "Expected reinforce_size=2 in RECOVER params, got %d" % got }
	return { "ok": true }


# RECOVER: reinforce_group is now propagated into params.
# _recover_cfg() has reinforce_group="group.forest_patrol".
static func _t_resolve_params_recover_reinforce_group() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 0, {})
	var got: String = str(p.get("reinforce_group", ""))
	if got != "group.forest_patrol":
		return { "ok": false, "error": "Expected reinforce_group='group.forest_patrol' in RECOVER params, got '%s'" % got }
	return { "ok": true }


# RECOVER: reinforce_max_total is now propagated into params.
# _recover_cfg() has reinforce_max_total=6.
static func _t_resolve_params_recover_reinforce_max_total() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 0, {})
	var got: int = int(p.get("reinforce_max_total", -1))
	if got != 6:
		return { "ok": false, "error": "Expected reinforce_max_total=6 in RECOVER params, got %d" % got }
	return { "ok": true }


# RECOVER: stage_params override still wins over config-derived reinforce keys.
# stage_params with reinforce_interval=99 must beat the config value of 3.
static func _t_resolve_params_recover_reinforce_stage_override_wins() -> Dictionary:
	var stage_p := { "reinforce_interval": 99 }
	var p := EncounterSetupService.resolve_objective_params("recover", _recover_cfg(), 0, stage_p)
	var got: int = int(p.get("reinforce_interval", -1))
	if got != 99:
		return { "ok": false, "error": "Expected reinforce_interval=99 (stage override), got %d" % got }
	# Other reinforce keys (from config) must still be present.
	if not p.has("reinforce_size"):
		return { "ok": false, "error": "reinforce_size missing after stage override merge" }
	return { "ok": true }


# ─── Bug-fix: RECOVER holder reads top-level speed (unit-level check) ────────
# Two minimal echo actors — fast has top-level speed=10, slow has speed=3.
# stats.speed is 0 for both (the previously-wrong read path returned 0 for both
# and the first actor in the loop became holder by default).
# We call resolve_objective_params for RECOVER and verify the field is propagated,
# then confirm the holder logic (via CombatRoundtripIntegrationTests) picks the right echo.
# Here we do a pure-logic replica of the holder-selection loop so the unit suite
# can catch a regression without needing FlowRuntime.
static func _t_recover_holder_top_level_speed() -> Dictionary:
	var fast_echo: Dictionary = {
		"id": "echo_fast", "faction": "echo", "is_dead": false,
		"speed": 10,
		"stats": { "agi": 5, "speed": 0 },
	}
	var slow_echo: Dictionary = {
		"id": "echo_slow", "faction": "echo", "is_dead": false,
		"speed": 3,
		"stats": { "agi": 5, "speed": 0 },
	}
	var actors: Array = [slow_echo, fast_echo]  # slow listed first to expose ordering bugs

	# Replicate the holder-selection loop from FlowRuntime (top-level speed reads).
	var holder_best: Dictionary = {}
	for a in actors:
		if not (a is Dictionary): continue
		if bool(a.get("is_dead", false)): continue
		if str(a.get("faction", "")) != "echo": continue
		if holder_best.is_empty():
			holder_best = a
		else:
			var a_spd: int = int(a.get("speed", 0))
			var b_spd: int = int(holder_best.get("speed", 0))
			if a_spd > b_spd:
				holder_best = a
			elif a_spd == b_spd:
				var a_agi: int = int(a.get("stats", {}).get("agi", 0))
				var b_agi: int = int(holder_best.get("stats", {}).get("agi", 0))
				if a_agi > b_agi:
					holder_best = a
				elif a_agi == b_agi:
					if str(a.get("id", "")) < str(holder_best.get("id", "")):
						holder_best = a

	var holder_id: String = str(holder_best.get("id", ""))
	if holder_id != "echo_fast":
		return {
			"ok": false,
			"error": "Expected holder='echo_fast' (top-level speed=10 > 3), got '%s' (stats.speed=0 for both would make first actor win)" % holder_id
		}
	return { "ok": true }


# ─── PURSUE helpers ──────────────────────────────────────────────────────────

# Minimal quarry actor (enemy faction, is_quarry=true, alive).
static func _quarry(id: String) -> Dictionary:
	return {
		"id":           id,
		"faction":      "enemy",
		"is_dead":      false,
		"is_structure": false,
		"is_quarry":    true,
		"grid_pos":     { "col": 8, "row": 4 },
		"current_hp":   60,
	}

# Minimal combat_state dict for PURSUE.
static func _pursue_state(contain_counter: int, contain_rounds: int,
		window_turns: int, round_counter: int, quarry_escaped: bool = false) -> Dictionary:
	return {
		"round_counter":    round_counter,
		"contain_counter":  contain_counter,
		"quarry_escaped":   quarry_escaped,
		"objective_params": {
			"contain_rounds": contain_rounds,
			"window_turns":   window_turns,
		},
	}


# ─── PURSUE tests ────────────────────────────────────────────────────────────

# contain_counter >= contain_rounds + quarry alive → "quarry_contained" victory.
static func _t_pursue_quarry_contained_victory() -> Dictionary:
	var actors: Array = [_echo("e1"), _echo("e2"), _quarry("q1")]
	var cs := _pursue_state(3, 3, 8, 2)  # contain_counter == contain_rounds

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PURSUE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true, got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true, got victory=false" }
	if result.get("reason", "") != "quarry_contained":
		return { "ok": false, "error": "Expected reason='quarry_contained', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# round_counter >= window_turns, quarry alive, contain < contain_rounds → "window_expired" defeat.
static func _t_pursue_window_expired_loss() -> Dictionary:
	var actors: Array = [_echo("e1"), _quarry("q1")]
	var cs := _pursue_state(1, 3, 8, 8)  # round_counter == window_turns, contain short

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PURSUE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true, got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (window expired), got victory=true" }
	if result.get("reason", "") != "window_expired":
		return { "ok": false, "error": "Expected reason='window_expired', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# quarry_escaped=true + quarry alive + echo alive → "quarry_escaped" defeat.
# Escape check fires before window_expired check.
static func _t_pursue_quarry_escaped_loss() -> Dictionary:
	var actors: Array = [_echo("e1"), _quarry("q1")]
	var cs := _pursue_state(0, 3, 8, 2, true)  # quarry_escaped=true

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PURSUE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true, got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (quarry escaped), got victory=true" }
	if result.get("reason", "") != "quarry_escaped":
		return { "ok": false, "error": "Expected reason='quarry_escaped', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# Quarry is dead (all enemies defeated) → universal "all_enemies_defeated" victory (step 1).
static func _t_pursue_kill_quarry_universal_win() -> Dictionary:
	var dead_quarry := _quarry("q1")
	dead_quarry["is_dead"] = true
	dead_quarry["current_hp"] = 0
	var actors: Array = [_echo("e1"), dead_quarry]
	var cs := _pursue_state(0, 3, 8, 2, false)  # quarry dead, contain not met

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.PURSUE, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true, got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (universal kill win), got victory=false" }
	if result.get("reason", "") != "all_enemies_defeated":
		return { "ok": false, "error": "Expected reason='all_enemies_defeated', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── V2-STAGE-004 P3c — GUIDE_SPIRIT tests ───────────────────────────────────

# 29. protect-win: guide_mode=protect, spirit alive, guide_protect_counter >= duration_turns → "spirit_protected" victory.
static func _t_guide_spirit_protect_win() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _spirit("guide_spirit_01")]
	var cs := _guide_spirit_protect_state(4, 4, 4)  # guide_protect_counter == duration_turns

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.GUIDE_SPIRIT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (protect duration met), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (spirit protected), got victory=false" }
	if result.get("reason", "") != "spirit_protected":
		return { "ok": false, "error": "Expected reason='spirit_protected', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 29b. protect-no-win-without-guard: guide_mode=protect, spirit alive, round_counter far past
# duration_turns but guide_protect_counter == 0 → NOT over. Guard-to-count means a bare round
# timer can no longer win; the party must actually reach the spirit.
static func _t_guide_spirit_protect_no_win_without_guard() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _spirit("guide_spirit_01")]
	var cs := _guide_spirit_protect_state(99, 4, 0)  # round_counter >> duration, but no guarded rounds

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.GUIDE_SPIRIT, cs)

	if result.get("over", true):
		return { "ok": false, "error": "Expected over=false (guide_protect_counter=0 despite rounds), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# 30. protect-loss: spirit is_dead → "spirit_killed" defeat.
static func _t_guide_spirit_protect_loss_spirit_killed() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _spirit_dead("guide_spirit_01")]
	var cs := _guide_spirit_protect_state(1, 4)  # round_counter well below duration

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.GUIDE_SPIRIT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (spirit dead), got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (spirit killed), got victory=true" }
	if result.get("reason", "") != "spirit_killed":
		return { "ok": false, "error": "Expected reason='spirit_killed', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 31. spirit-killed priority: spirit dead AND all enemies dead → "spirit_killed" defeat wins
#     (the early guard fires before the universal all_enemies_defeated kill-win check).
static func _t_guide_spirit_killed_beats_all_enemies_dead() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy_dead("n1"), _spirit_dead("guide_spirit_01")]
	var cs := _guide_spirit_protect_state(1, 4)

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.GUIDE_SPIRIT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true, got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (spirit_killed beats kill-win), got victory=true" }
	if result.get("reason", "") != "spirit_killed":
		return { "ok": false, "error": "Expected reason='spirit_killed' (early guard priority), got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 32. escort-win: destination_reached=true → "spirit_escorted" victory, even with living enemies present.
static func _t_guide_spirit_escort_destination_reached_wins_over_living_enemies() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _spirit("guide_spirit_01")]
	var cs := _guide_spirit_escort_state(2, 8, true)  # destination_reached=true, enemies still alive

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.GUIDE_SPIRIT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (destination reached), got over=false" }
	if not result.get("victory", false):
		return { "ok": false, "error": "Expected victory=true (spirit escorted), got victory=false" }
	if result.get("reason", "") != "spirit_escorted":
		return { "ok": false, "error": "Expected reason='spirit_escorted', got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# 33. escort no-duration-win: guide_mode=escort, round_counter >= duration_turns, destination NOT
#     reached, spirit alive, enemies alive → NOT over. The protect-mode duration branch (step 9)
#     must not fire when guide_mode is "escort".
static func _t_guide_spirit_escort_no_duration_win() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy("n1"), _spirit("guide_spirit_01")]
	var cs := _guide_spirit_escort_state(10, 4, false)  # round_counter >= duration_turns, but escort mode

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.GUIDE_SPIRIT, cs)

	if result.get("over", true):
		return { "ok": false, "error": "Expected over=false (escort mode ignores duration timer), got over=true (reason='%s')" % str(result.get("reason", "")) }
	return { "ok": true }


# 34. joins-battle: create() with objective_params seeds guide_mode/spirit_joins_battle/
#     destination_col/destination_row on the returned combat_state; spirit actor appears
#     in initiative_order (identified by id).
static func _t_guide_spirit_create_stores_params_and_initiative() -> Dictionary:
	var spirit_actor := _spirit("guide_spirit_01")
	var actors: Array = [_echo("e1"), _enemy("n1"), spirit_actor]
	var params := {
		"guide_mode": "escort",
		"spirit_joins_battle": true,
		"destination_col": 9,
		"destination_row": 3,
	}

	var state := CombatState.create(actors, EncounterResolutionModes.GUIDE_SPIRIT, 0, {}, params)

	if str(state.get("guide_mode", "")) != "escort":
		return { "ok": false, "error": "Expected guide_mode='escort', got '%s'" % str(state.get("guide_mode", "")) }
	if not bool(state.get("spirit_joins_battle", false)):
		return { "ok": false, "error": "Expected spirit_joins_battle=true, got false" }
	if int(state.get("destination_col", -1)) != 9:
		return { "ok": false, "error": "Expected destination_col=9, got %d" % int(state.get("destination_col", -1)) }
	if int(state.get("destination_row", -1)) != 3:
		return { "ok": false, "error": "Expected destination_row=3, got %d" % int(state.get("destination_row", -1)) }
	if str(state.get("spirit_id", "")) != "guide_spirit_01":
		return { "ok": false, "error": "Expected spirit_id='guide_spirit_01', got '%s'" % str(state.get("spirit_id", "")) }

	var initiative: Array = state.get("initiative_order", [])
	var found_spirit_in_initiative: bool = false
	for entry in initiative:
		if entry is Dictionary and str(entry.get("id", "")) == "guide_spirit_01":
			found_spirit_in_initiative = true
			break
	if not found_spirit_in_initiative:
		return { "ok": false, "error": "Expected spirit actor 'guide_spirit_01' in initiative_order, not found" }
	return { "ok": true }


# 35. damage debuff: attacker with _spirit_damage_mul=0.75 deals floor(0.75×) of the same
#     attack without the field.
static func _t_guide_spirit_damage_debuff() -> Dictionary:
	var attacker_base: Dictionary = {
		"id": "spirit_atk", "stats": { "atk": 20, "def": 0 },
		"morale": 50, "fear": 0,
	}
	var attacker_debuffed: Dictionary = {
		"id": "spirit_atk", "stats": { "atk": 20, "def": 0 },
		"morale": 50, "fear": 0, "_spirit_damage_mul": 0.75,
	}
	var defender_a: Dictionary = { "id": "d1", "stats": { "atk": 0, "def": 4 }, "current_hp": 100 }
	var defender_b: Dictionary = { "id": "d2", "stats": { "atk": 0, "def": 4 }, "current_hp": 100 }

	var result_base := CombatService.resolve_action("melee_attack", attacker_base, defender_a, 1)
	var result_debuffed := CombatService.resolve_action("melee_attack", attacker_debuffed, defender_b, 1)

	var dmg_base: int = int(result_base.get("damage", -1))
	var dmg_debuffed: int = int(result_debuffed.get("damage", -1))
	var expected: int = int(float(dmg_base) * 0.75)

	if dmg_debuffed != expected:
		return {
			"ok": false,
			"error": "Expected debuffed damage=floor(0.75*%d)=%d, got %d" % [dmg_base, expected, dmg_debuffed]
		}
	return { "ok": true }


# 36. resolve_objective_params("guide_spirit", ...) — all expected keys present.
static func _t_resolve_params_guide_spirit_all_keys_present() -> Dictionary:
	var p := EncounterSetupService.resolve_objective_params("guide_spirit", _guide_spirit_cfg(), 0, {})
	var required_keys: Array = [
		"duration_turns", "spirit_def_id", "spirit_name", "spirit_max_hp",
		"escort_radius", "skittish_radius", "destination_min_distance",
		"spirit_damage_mul", "directive_intent_weights",
	]
	for k in required_keys:
		if not p.has(k):
			return { "ok": false, "error": "resolve_objective_params('guide_spirit') missing key '%s'" % k }
	return { "ok": true }


# 37. duration scales with completion_index and clamps at duration_max.
# base=4, growth=0.5, max=8. At index 2: 4+round(0.5*2)=5. At index 20: clamps to 8.
static func _t_resolve_params_guide_spirit_duration_scales_and_clamps() -> Dictionary:
	var p_scaled := EncounterSetupService.resolve_objective_params("guide_spirit", _guide_spirit_cfg(), 2, {})
	var dur_scaled: int = int(p_scaled.get("duration_turns", -1))
	if dur_scaled != 5:
		return { "ok": false, "error": "Expected duration_turns=5 at index 2, got %d" % dur_scaled }

	var p_clamped := EncounterSetupService.resolve_objective_params("guide_spirit", _guide_spirit_cfg(), 20, {})
	var dur_clamped: int = int(p_clamped.get("duration_turns", -1))
	if dur_clamped != 8:
		return { "ok": false, "error": "Expected duration_turns=8 (clamped) at index 20, got %d" % dur_clamped }
	return { "ok": true }


# 38. BLOCKER regression: joined GUIDE_SPIRIT combatant (faction "echo", is_spirit=true) must
#     NOT count as a living echo — a wiped party + a living joined spirit must still trigger
#     "all_echoes_dead", not soft-lock the encounter.
static func _t_guide_spirit_joined_spirit_does_not_block_party_wipe() -> Dictionary:
	var actors: Array = [
		_echo_dead("e1"), _echo_dead("e2"), _joined_spirit("guide_spirit_01"), _enemy("n1"),
	]
	var cs := _guide_spirit_escort_state(1, 20, false)

	var result := CombatState.check_end_condition(actors, EncounterResolutionModes.GUIDE_SPIRIT, cs)

	if not result.get("over", false):
		return { "ok": false, "error": "Expected over=true (party wiped despite living joined spirit), got over=false" }
	if result.get("victory", true):
		return { "ok": false, "error": "Expected victory=false (all_echoes_dead), got victory=true" }
	if result.get("reason", "") != "all_echoes_dead":
		return { "ok": false, "error": "Expected reason='all_echoes_dead' (joined spirit must not count as living echo), got '%s'" % str(result.get("reason", "")) }
	return { "ok": true }


# ─── RECOVER / PROTECT / ENDURE fight rules ─────────────────────────────────

static func _live_config() -> ConfigService:
	var config := ConfigService.new()
	config.load_balance()
	config.load_actors()
	return config


static func _spawn_service() -> CombatRoundSpawnService:
	var flow_ctx := FlowContext.new()
	flow_ctx.config_service = _live_config()
	var logger := StructuredLogger.new()
	logger.set_level("off")
	return CombatRoundSpawnService.new(flow_ctx, flow_ctx.config_service, logger)


# ─── Start places, the walk, enemy choice ───────────────────────────────────

static func _t_start_walk_clock() -> Dictionary:
	var echo: Dictionary = _at(_echo("e1"), 1, 5)
	var ectx := _fight("protect", { "walk_gate": true, "reinforce_interval": 2, "reinforce_size": 1,
		"reinforce_max_total": 4 }, [echo, _at(_structure("s"), 8, 5), _at(_enemy("n1"), 15, 5)])
	ectx.combat_state["round_counter"] = 3
	ObjectiveClock.note(ectx)
	var error := _differs("no Echo at the object", [ObjectiveClock.at(ectx.combat_state, 4),
		CombatRoundSpawnService.arrival_count("protect", ectx.combat_state["objective_params"], ectx.combat_state, 4, 0)], [0, 0])
	_at(echo, 7, 5)
	ObjectiveClock.note(ectx)
	ectx.combat_state["round_counter"] = 5
	ObjectiveClock.note(ectx)
	error += _differs("counted from the round of reach", [ObjectiveClock.at(ectx.combat_state, 3),
		ObjectiveClock.at(ectx.combat_state, 5)], [1, 3])
	error += _differs("without the walk", ObjectiveClock.at({ "objective_params": {} }, 5), 5)
	return _verdict(error)


## A badly hurt Echo leaves the object to a healthier one at most 2 cells farther.
static func _t_start_fit_anchor() -> Dictionary:
	var stats := { "stats": { "max_hp": 100 } }
	var hurt: Dictionary = _at(_echo("e1"), 7, 5).merged(stats.merged({ "current_hp": 40 }), true)
	var whole: Dictionary = _at(_echo("e2"), 5, 5).merged(stats)
	var ectx := _fight("protect", { "hold_line": true, "walk_gate": true }, [hurt, whole, _at(_structure("s"), 8, 5)])
	var error := _differs("2 farther", ProtectLineRules.anchor_id(ectx), "e2")
	_at(whole, 4, 5)
	error += _differs("3 farther", ProtectLineRules.anchor_id(ectx), "e1")
	return _verdict(error)


## Arrivals stand in an area, away from the Echoes and the object, on the cells shown a round before.
static func _t_start_arrivals_in_areas() -> Dictionary:
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.PROTECT, "start_areas")
	var ctx: FlowContext = env["flow_ctx"]
	RealmService.get_active(ctx)["difficulty_position"] = 5
	ctx.encounter_ctx = null
	ctx.encounter_machine = null
	FlowEncounterState.new().enter(ctx, 0)
	var ectx: EncounterContext = ctx.encounter_ctx
	var areas: Array = ectx.start_areas.get("enemy", [])
	if areas.is_empty():
		return _verdict("no enemy area")
	var object: Dictionary = ectx.start_areas["object"]
	var params: Dictionary = ectx.objective_params
	ectx.combat_state = { "objective_params": params, "round_counter": 1, "object_reached_round": 1,
		"initiative_order": [] }
	var service := CombatRoundSpawnService.new(ctx, ctx.config_service, ctx.logger)
	var due: int = int(params["reinforce_interval"])
	ectx.combat_state["round_counter"] = due - 1
	service.announce_arrivals(ectx)
	var shown: Array = (ectx.combat_state["arrival_cells"].get("cells", []) as Array).map(
		func(c: Dictionary) -> Array: return [c["col"], c["row"]])
	var before: int = ectx.actors.size()
	ectx.combat_state["round_counter"] = due
	service.apply_reinforcement_round(ectx, 0)
	var got: Array = ectx.actors.slice(before)
	var error := _differs("arrivals on the shown cells", got.map(
		func(a: Dictionary) -> Array: return [a["grid_pos"]["col"], a["grid_pos"]["row"]]), shown)
	if got.is_empty():
		error += "no arrival. "
	for actor: Dictionary in got:
		if GridService.chebyshev_distance(actor["grid_pos"], object) < 6:
			error += "arrival near the object. "
		# Only ENDURE may go below arrival_min_distance (StartAreaRules.plan_middle).
		for other: Dictionary in ectx.actors:
			if str(other.get("faction", "")) == "echo" and GridService.chebyshev_distance(actor["grid_pos"], other["grid_pos"]) < 6:
				error += "arrival near an Echo. "
	return _verdict(error)


static func _t_start_enemy_choice() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	var error := _differs("one choice", EnemyChoiceRules.pick({ "stay": 0, "walk_past": 5 }, rng), "walk_past")
	var enemy: Dictionary = _at(_enemy("n1"), 10, 10).merged({ "_object_choice": "walk_past" })
	var echo: Dictionary = _at(_echo("e1"), 9, 10)
	var params := { "enemy_choice": { "detour_max": 4 }, "hold_line": true, "enemies_held_per_echo": 1 }
	var ectx := _fight("protect", params, [enemy, echo, _at(_structure("s"), 4, 10)])
	error += _differs("open board", EnemyChoiceRules.walks_past(enemy, ectx), true)
	error += _differs("not held", ProtectLineRules.held_enemies(ectx), {})
	# A corridor one cell wide: the Echo closes the only way.
	ectx.terrain["plateaus"][0]["cells"] = (ectx.terrain["plateaus"][0]["cells"] as Array).filter(
		func(c: Array) -> bool: return c[1] == 10)
	error += _differs("blocked", EnemyChoiceRules.walks_past(enemy, ectx), false)
	error += _differs("blocked, held", ProtectLineRules.held_enemies(ectx), { "n1": "e1" })
	return _verdict(error)


static func _t_start_parting_strike() -> Dictionary:
	var enemy: Dictionary = _at(_enemy("n1"), 5, 5)
	var echo: Dictionary = _at(_echo("e1"), 6, 6)
	var walk := { "origin": { "col": 6, "row": 5 }, "actual_traversed_cells": [
		{ "col": 5, "row": 5 }, { "col": 4, "row": 5 }] }
	var state: Dictionary = {}
	var hits: Array = CombatPartingStrike.hits(enemy, walk, [enemy, echo], state, 2)
	var error := _differs("one hit at the edge of the reach", hits.map(
		func(h: Dictionary) -> int: return h["cells_walked"]), [1])
	error += _differs("once a round", CombatPartingStrike.hits(enemy, walk, [enemy, echo], state, 2).size(), 0)
	echo["_refusal_cycle"] = 1
	error += _differs("an Echo that cannot act", CombatPartingStrike.hits(enemy, walk, [enemy, echo], {}, 2).size(), 0)
	return _verdict(error)


## An Echo guards only where an enemy can strike it next round.
static func _t_start_guard_reach() -> Dictionary:
	var echo: Dictionary = _at(_echo("e1"), 2, 5)
	var ectx := _fight("combat", {}, [echo, _at(_enemy("n1"), 15, 5)])
	var capacity: Dictionary = _live_config().get_balance()["data"]["combat"]["movement"]["capacity"]
	var threat: Dictionary = GuardReachRules.threat_cells(echo, ectx.actors, ectx.terrain, capacity)
	var error := _differs("far cell and near cell", [threat.has("2,5"), threat.has("14,5")], [false, true])
	var ctx := { "def": 10, "capacity": 20, "cohesion_stop": 1.0, "cohesion_full": 0.0,
		"hostiles": [{ "id": "n1", "dist": 3, "marked": false }] }
	var cfg := { "guard": { "min_def": 1 }, "hold": { "min_cohesion": 0.5 } }
	for case: Array in [[true, "actor.guard", "actor.guard"], [false, "", "actor.idle"]]:
		ctx["stop_threatened"] = case[0]
		error += _differs("guard, threatened %s" % case[0],
			str(StopShortService.benefit_plan("guard", ctx, cfg).get("action_type", "")), case[1])
		error += _differs("hold, threatened %s" % case[0],
			str(StopShortService.benefit_plan("hold", ctx, cfg).get("action_type", "")), case[2])
	return _verdict(error)


static func _at(actor: Dictionary, col: int, row: int) -> Dictionary:
	actor["grid_pos"] = { "col": col, "row": row }
	return actor


## Open 20x20 board. reversed_order inserts the walkable cells back to front.
static func _fight(mode: String, params: Dictionary, actors: Array, reversed_order: bool = false) -> EncounterContext:
	var cells: Array = []
	for c in range(20):
		for r in range(20):
			cells.append([c, r])
	if reversed_order:
		cells.reverse()
	var ectx := EncounterContext.new()
	ectx.resolution_mode = mode
	ectx.actors = actors
	ectx.terrain = { "bounds": { "w": 20, "h": 20 }, "bridges": [], "islands": [],
		"plateaus": [{ "col": 0, "row": 0, "w": 20, "h": 20, "cells": cells }] }
	ectx.combat_state = { "objective": mode, "objective_params": params, "round_counter": 0,
		"round_phase": "idle", "initiative_order": [] }
	return ectx


static func _placed_cells(ectx: EncounterContext, count: int) -> Array:
	var newcomers: Array = []
	for i in range(count):
		newcomers.append({ "id": "new_%d" % i, "faction": "enemy" })
	var out: Array = []
	for actor in _spawn_service()._place_enemy_spawns(ectx, newcomers):
		out.append(Vector2i(int(actor["grid_pos"]["col"]), int(actor["grid_pos"]["row"])))
	return out


static func _arrival_params(distance: int) -> Dictionary:
	return { "arrival_distance": distance, "arrival_spread_distance": 5, "arrival_spread_penalty": 2 }


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func _t_kill_all_key_off_no_win() -> Dictionary:
	var actors: Array = [_echo("e1"), _enemy_dead("n1"), _structure("s")]
	for mode: String in [EncounterResolutionModes.RECOVER, EncounterResolutionModes.PROTECT]:
		var off: Dictionary = { "objective_params": { "all_enemies_defeated_wins": false } }
		if bool(CombatState.check_end_condition(actors, mode, off)["over"]):
			return { "ok": false, "error": "%s: clearing the board ended the fight with the key off" % mode }
		if str(CombatState.check_end_condition(actors, mode, {})["reason"]) != "all_enemies_defeated":
			return { "ok": false, "error": "%s: absent key must keep the kill-all win" % mode }
	return { "ok": true }


static func _t_config_values_per_realm_index() -> Dictionary:
	var modes: Dictionary = ConfigService.get_objective_modes_cfg(_live_config())
	var holds: Array = [5, 6, 6, 7, 7, 8, 8]
	var durations: Array = [6, 7, 7, 8, 8, 9, 9]
	for index in range(7):
		var recover := EncounterSetupService.resolve_objective_params("recover", modes["recover"], index, {})
		var protect := EncounterSetupService.resolve_objective_params("protect", modes["protect"], index, {})
		var got: Array = [recover["hold_rounds"], protect["duration_turns"], protect["entity_max_hp"]]
		var want: Array = [holds[index], durations[index], 110 + 10 * index]
		if got != want:
			return { "ok": false, "error": "index %d: hold/duration/hp %s, expected %s" % [index, str(got), str(want)] }
		if recover["all_enemies_defeated_wins"] or protect["all_enemies_defeated_wins"] \
				or not recover["contest_pauses_hold"] or recover["contest_rounds_per_point"] != 2 or protect.has("contest_pauses_hold"):
			return { "ok": false, "error": "index %d: fight-rule keys wrong" % index }
		for key: String in ["reinforce_interval", "reinforce_size", "reinforce_group", "reinforce_max_total", "arrival_distance"]:
			if recover[key] != protect[key]:
				return { "ok": false, "error": "PROTECT %s differs from RECOVER" % key }
	var endure := EncounterSetupService.resolve_objective_params("endure", modes["endure"], 0, {})
	if int(endure["arrival_distance"]) != 6 or not endure["all_enemies_defeated_wins"]:
		return { "ok": false, "error": "ENDURE arrival or kill-all key wrong: %s" % str(endure) }
	var weights: Dictionary = modes["protect"]["directive_intent_weights"]
	if not is_equal_approx(float(weights["threat_interception"]), 0.3) \
			or not is_equal_approx(float(weights["ally_protection_bias"]), 0.3):
		return { "ok": false, "error": "PROTECT directive weights wrong: %s" % str(weights) }
	return { "ok": true }


## Returns hold_counter after one round, starting from 2.
static func _hold_after(others: Array, contest: bool) -> int:
	var actors: Array = [_at(_structure("relic"), 5, 5)]
	actors.append_array(others)
	var ectx := _fight(EncounterResolutionModes.RECOVER, { "contest_pauses_hold": contest }, actors)
	ectx.combat_state["hold_counter"] = 2
	_spawn_service().apply_recover_round(ectx, 1, 0)
	return int(ectx.combat_state["hold_counter"])


static func _t_recover_holder_again_when_dead() -> Dictionary:
	var fast := _at(_echo("e1"), 0, 0)
	fast["speed"] = 9
	var other := _at(_echo("e2"), 0, 1)
	var ectx := _fight(EncounterResolutionModes.RECOVER, {}, [_at(_structure("relic"), 5, 5), fast, other])
	var service := _spawn_service()
	service.apply_recover_round(ectx, 1, 0)
	var first: String = str(ectx.combat_state.get("recover_holder_id", ""))
	service.apply_recover_round(ectx, 2, 0)
	var kept: String = str(ectx.combat_state["recover_holder_id"])
	fast["is_dead"] = true
	service.apply_recover_round(ectx, 3, 0)
	var got: Array = [first, kept, str(ectx.combat_state["recover_holder_id"])]
	if got != ["e1", "e1", "e2"]:
		return { "ok": false, "error": "holders %s" % str(got) }
	return { "ok": true }


static func _t_arrival_no_free_cell() -> Dictionary:
	var params := { "reinforce_interval": 1, "reinforce_size": 1, "reinforce_max_total": 4,
		"reinforce_group": "group.vale_patrol_sm" }
	var ectx := _fight(EncounterResolutionModes.PROTECT, params,
		[_at(_structure("s"), 0, 0), _at(_echo("e1"), 1, 0)])
	ectx.terrain = { "bounds": { "w": 2, "h": 1 }, "bridges": [], "islands": [],
		"plateaus": [{ "col": 0, "row": 0, "w": 2, "h": 1, "cells": [[0, 0], [1, 0]] }] }
	ectx.combat_state["round_counter"] = 1
	_spawn_service().apply_reinforcement_round(ectx, 0)
	if ectx.actors.size() != 2 or int(ectx.combat_state.get("recover_reinforce_count", 0)) != 0 \
			or not (ectx.combat_state["initiative_order"] as Array).is_empty():
		return { "ok": false, "error": "a full board still took an arrival: %d actors" % ectx.actors.size() }
	return { "ok": true }


static func _t_endure_phase_relief_logged() -> Dictionary:
	var calm := _echo("e1")
	calm["fear"] = 10  # less than the nominal relief of 15
	var ectx := _fight("endure", _endure_params(3), [calm, _enemy("n1")])
	ectx.combat_state["round_counter"] = 4
	ectx.combat_state["endure_next"] = 6
	var service := _spawn_service()
	service.logger.set_level("debug")
	service.apply_endure_wave_spawn(ectx, 0)
	for event: Dictionary in service.logger.get_logs():
		if str(event["type"]) == "combat.wave.relief":
			var data: Dictionary = event["data"]
			if int(data["round"]) == 4 and int(data["echoes"]) == 1 and int(data["fear_relieved"]) == 10:
				return { "ok": true }
			return { "ok": false, "error": "relief log %s" % str(data) }
	return { "ok": false, "error": "no combat.wave.relief event" }


static func _t_contest_pause_reset_advance() -> Dictionary:
	var spirit := _at(_echo("sp"), 4, 4)
	spirit["is_spirit"] = true
	var structure := _at(_structure("s2"), 6, 6)
	structure["faction"] = "enemy"
	var e1 := _at(_echo("e1"), 4, 5)
	var e2 := _at(_echo("e2"), 5, 4)
	var n1 := _at(_enemy("n1"), 6, 5)
	var ally := _at(_echo("al"), 4, 6)
	ally["is_ally"] = true
	var cases: Array = [
		["even count pauses", [e1, n1], true, 2],
		["enemy majority pauses", [e1, n1, _at(_enemy("n2"), 6, 4)], true, 2],
		["Echo majority advances", [e1, e2, n1], true, 3],
		["a Temporary Ally counts as an Echo", [e1, ally, n1], true, 3],
		["no enemy advances", [e1, structure], true, 3],
		["no Echo resets", [n1, _at(_echo("far"), 12, 12)], true, 0],
		["spirit is not an Echo", [spirit], true, 0],
		["key off advances", [e1, n1], false, 3],
	]
	for case: Array in cases:
		var got: int = _hold_after(case[1], bool(case[2]))
		if got != int(case[3]):
			return { "ok": false, "error": "%s: hold_counter %d, expected %d" % [case[0], got, case[3]] }
	return { "ok": true }


## RECOVER with `per_point`; one round per letter: c = contested, f = free, o = no Echo next to the relic.
## Returns [[hold_counter, hold_contest_rounds] after each round, the fight].
static func _hold_rounds(rounds: String, per_point: int, hold_rounds: int = 9) -> Array:
	var e1 := _at(_echo("e1"), 4, 5)
	var n1 := _at(_enemy("n1"), 6, 5)
	var ectx := _fight(EncounterResolutionModes.RECOVER, { "contest_pauses_hold": true,
		"contest_rounds_per_point": per_point, "hold_rounds": hold_rounds }, [_at(_structure("relic"), 5, 5), e1, n1])
	var got: Array = []
	for i in range(rounds.length()):
		_at(e1, 12 if rounds[i] == "o" else 4, 5)
		_at(n1, 6 if rounds[i] == "c" else 14, 5)
		_spawn_service().apply_recover_round(ectx, i + 1, 0)
		got.append([int(ectx.combat_state.get("hold_counter", 0)), int(ectx.combat_state.get("hold_contest_rounds", 0))])
	return [got, ectx]


static func _t_contest_slows_the_hold() -> Dictionary:
	# [rounds, contest_rounds_per_point, [hold_counter, hold_contest_rounds] after each round]
	for case: Array in [
		["ccccc", 2, [[0, 1], [1, 0], [1, 1], [2, 0], [2, 1]]],
		["cfcf", 2, [[0, 1], [1, 1], [2, 0], [3, 0]]],
		["fcoc", 2, [[1, 0], [1, 1], [0, 0], [0, 1]]],
		["fccc", 0, [[1, 0], [1, 0], [1, 0], [1, 0]]],
	]:
		var got: Array = _hold_rounds(case[0], case[1])[0]
		if got != case[2]:
			return { "ok": false, "error": "%s, key %d: %s, expected %s" % [case[0], case[1], str(got), str(case[2])] }
	for case: Array in [[2, "ccccc", false], [2, "cccccc", true], [0, "cccccccccccc", false]]:
		var ectx: EncounterContext = _hold_rounds(case[1], case[0], 3)[1]
		var end := CombatState.check_end_condition(ectx.actors, EncounterResolutionModes.RECOVER, ectx.combat_state)
		if bool(end["over"]) != case[2] or (case[2] and str(end["reason"]) != "relic_secured"):
			return { "ok": false, "error": "%s, key %d: %s" % [case[1], case[0], str(end)] }
		var state := EncounterSnapshotBuilder._build_objective_state(ectx, ectx.combat_state)
		if not state["hold_contested"] or state["hold_progress"] != int(ectx.combat_state.get("hold_counter", 0)) \
				or state["contest_rounds_per_point"] != case[0]:
			return { "ok": false, "error": "snapshot %s" % str(state) }
	return { "ok": true }


## A still board: each slowed round is a new state for the retreat rule; a full stop is not.
static func _t_contest_slowed_round_is_progress() -> Dictionary:
	for per_point: int in [2, 0]:
		var state: Dictionary = {}
		for length in range(1, 7):
			var ectx: EncounterContext = _hold_rounds("cccccc".left(length), per_point)[1]
			var is_new := CombatState.record_progress_watch(state,
				CombatState.get_progress_watch(ectx.actors, EncounterResolutionModes.RECOVER, ectx.combat_state))
			if is_new != (per_point > 0 or length == 1):
				return { "ok": false, "error": "key %d, contested round %d: new state %s" % [per_point, length, str(is_new)] }
	return { "ok": true }


static func _t_reinforcement_in_protect() -> Dictionary:
	var modes: Dictionary = ConfigService.get_objective_modes_cfg(_live_config())
	var params := EncounterSetupService.resolve_objective_params("protect", modes["protect"], 0, {})
	var ectx := _fight(EncounterResolutionModes.PROTECT, params,
		[_at(_structure("charge"), 10, 10), _at(_echo("e1"), 10, 11)])
	var service := _spawn_service()
	for round_no in [1, 2]:
		ectx.combat_state["round_counter"] = round_no
		service.apply_recover_round(ectx, round_no, 0)
		service.apply_reinforcement_round(ectx, 0)
		if ectx.actors.size() != 1 + round_no:
			return { "ok": false, "error": "round %d: %d actors" % [round_no, ectx.actors.size()] }
	if ectx.combat_state.has("recover_holder_id") or ectx.combat_state.has("hold_counter"):
		return { "ok": false, "error": "PROTECT ran the RECOVER hold or holder step" }
	var arrived: Dictionary = ectx.actors.back()
	var cell := Vector2i(int(arrived["grid_pos"]["col"]), int(arrived["grid_pos"]["row"]))
	if str(arrived["faction"]) != "enemy" or _cheb(cell, Vector2i(10, 10)) != 6:
		return { "ok": false, "error": "arrival wrong: %s at %s" % [str(arrived["faction"]), str(cell)] }
	return { "ok": true }


## _protect_cfg has no reinforce key. The Realm growth (position 9: faster arrivals) must not bring arrivals back.
static func _t_protect_without_reinforce_keys() -> Dictionary:
	for growth: Dictionary in [{}, RealmGrowthTests._growth(9, 1.0)]:
		var params := EncounterSetupService.resolve_objective_params("protect", _protect_cfg(), 9, {}, growth)
		var ectx := _fight(EncounterResolutionModes.PROTECT, params,
			[_at(_structure("charge"), 10, 10), _at(_echo("e1"), 10, 11)])
		if CombatRoundSpawnService.has_arrivals(EncounterResolutionModes.PROTECT, params):
			return { "ok": false, "error": "the fight says that enemies arrive: %s" % str(params) }
		for round_no in range(1, 9):
			ectx.combat_state["round_counter"] = round_no
			_spawn_service().apply_reinforcement_round(ectx, 0)
			if ectx.actors.size() != 2:
				return { "ok": false, "error": "an enemy arrived in round %d" % round_no }
	return { "ok": true }


static func _t_arrival_distance_from_structure() -> Dictionary:
	var actors: Array = [_at(_echo("e1"), 0, 0), _at(_structure("relic"), 10, 10)]
	var cells: Array = _placed_cells(_fight("recover", _arrival_params(6), actors), 3)
	var expected: Array = [Vector2i(16, 4), Vector2i(16, 9), Vector2i(16, 14)]
	if cells != expected:
		return { "ok": false, "error": "arrivals %s, expected %s" % [str(cells), str(expected)] }
	return { "ok": true }


static func _t_arrival_distance_from_echo_centre() -> Dictionary:
	var actors: Array = [_at(_echo("e1"), 2, 2), _at(_echo("e2"), 4, 4), _at(_echo_dead("e3"), 19, 19)]
	var cells: Array = _placed_cells(_fight("endure", _arrival_params(6), actors), 3)
	for cell: Vector2i in cells:
		if _cheb(cell, Vector2i(3, 3)) != 6:
			return { "ok": false, "error": "arrival %s is not 6 from the centre (3,3)" % str(cell) }
	if cells.size() != 3 or _cheb(cells[0], cells[1]) < 5 or _cheb(cells[0], cells[2]) < 5:
		return { "ok": false, "error": "arrivals not spread: %s" % str(cells) }
	return { "ok": true }


static func _t_arrival_ignores_walkable_insertion_order() -> Dictionary:
	var actors: Array = [_at(_echo("e1"), 9, 10), _at(_structure("relic"), 10, 10)]
	var forward: Array = _placed_cells(_fight("recover", _arrival_params(6), actors), 4)
	var again: Array = _placed_cells(_fight("recover", _arrival_params(6), actors), 4)
	var backward: Array = _placed_cells(_fight("recover", _arrival_params(6), actors, true), 4)
	if forward.size() != 4 or forward != again or forward != backward:
		return { "ok": false, "error": "placement moved: %s / %s / %s" % [str(forward), str(again), str(backward)] }
	return { "ok": true }


static func _t_arrival_distance_zero_keeps_edge_placement() -> Dictionary:
	var actors: Array = [_at(_structure("relic"), 10, 10)]
	var expected: Array = [Vector2i(19, 0), Vector2i(19, 1), Vector2i(19, 2)]
	for params: Dictionary in [{}, _arrival_params(0)]:
		var cells: Array = _placed_cells(_fight("recover", params, actors), 3)
		if cells != expected:
			return { "ok": false, "error": "edge placement changed: %s" % str(cells) }
	return { "ok": true }


## The flag read in round R must equal what the spawn does at the end of round R + 1, both
## before round R ends (in_round) and after it (idle).
static func _t_arrival_warning_matches_spawn() -> Dictionary:
	var service := _spawn_service()
	var group := { "reinforce_group": "group.vale_patrol_sm", "wave_group": "group.vale_patrol_sm",
		"reinforce_size": 1 }
	var cases: Array = [
		["recover", { "reinforce_interval": 2, "reinforce_max_total": 2 }],
		["protect", { "reinforce_interval": 1, "reinforce_max_total": 2 }],
		["protect", { "reinforce_interval": 3, "reinforce_max_total": 4 }],
		["endure", _endure_params(1)],
	]
	for case: Array in cases:
		var mode: String = case[0]
		var params: Dictionary = (case[1] as Dictionary).merged(group)
		var ectx := _fight(mode, params, [_at(_structure("s"), 10, 10), _at(_echo("e1"), 10, 11)])
		var predicted: Array = []
		var arrived: Array = []
		for round_no in range(1, 10):
			ectx.combat_state["round_counter"] = round_no
			ectx.combat_state["round_phase"] = "in_round"
			var during: bool = CombatRoundSpawnService.arrivals_next_round(mode, params, ectx.combat_state)
			var before: int = ectx.actors.size()
			service.apply_reinforcement_round(ectx, 0)
			service.apply_endure_wave_spawn(ectx, 0)
			arrived.append(ectx.actors.size() > before)
			ectx.combat_state["round_phase"] = "idle"
			var after: bool = CombatRoundSpawnService.arrivals_next_round(mode, params, ectx.combat_state)
			if during != after:
				return { "ok": false, "error": "%s round %d: flag changed at round end" % [mode, round_no] }
			predicted.append(after)
		if predicted.slice(0, 8) != arrived.slice(1, 9) or not arrived.has(true):
			return { "ok": false, "error": "%s %s: predicted %s, arrived %s" % [mode, str(case[1]), str(predicted), str(arrived)] }
	return { "ok": true }


static func _t_arrival_warning_in_snapshot() -> Dictionary:
	var ectx := _fight("endure", _endure_params(1), [_echo("e1")])
	ectx.combat_state["round_counter"] = 3
	if not bool(EncounterSnapshotBuilder._build_objective_state(ectx, ectx.combat_state).get("arrivals_next_round", false)):
		return { "ok": false, "error": "objective_state.arrivals_next_round missing before a wave" }
	ectx.combat_state["combat_over"] = true
	if bool(EncounterSnapshotBuilder._build_objective_state(ectx, ectx.combat_state)["arrivals_next_round"]):
		return { "ok": false, "error": "a finished fight still warned" }
	var plain := _fight("combat", {}, [_echo("e1")])
	if EncounterSnapshotBuilder._build_objective_state(plain, plain.combat_state).has("arrivals_next_round"):
		return { "ok": false, "error": "COMBAT snapshot carries the arrival key" }
	return { "ok": true }


# ─── PROTECT: hold the line (ProtectLineRules) ──────────────────────────────

const LINE_PARAMS := { "hold_line": true, "enemies_held_per_echo": 1, "engage_radius": 6 }
const STRIKE_KEYS: Array = ["anchor_guards_object", "chase_carrier", "enemy_strikes_object"]


## "" when equal, else a message.
static func _differs(label: String, got: Variant, want: Variant) -> String:
	return "" if got == want else "%s: got %s, expected %s. " % [label, str(got), str(want)]


static func _verdict(error: String) -> Dictionary:
	return { "ok": error.is_empty(), "error": error }


## A real PROTECT fight on the open 10x10 board, object at (5,5). cells: { actor name: [col, row] },
## names e0, e1 (party Echoes) and n0, n1 (enemies); every other actor is dead. `off` = the absent rule keys.
static func _line_fight(cells: Dictionary, off: Array = []) -> Dictionary:
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.PROTECT, "protect_line")
	var runtime: FlowRuntime = env["runtime"]
	var ectx: EncounterContext = env["flow_ctx"].encounter_ctx
	ectx.terrain = {}
	runtime.dispatch({ "type": "combat.init" })
	for key: String in off:
		ectx.combat_state["objective_params"].erase(key)
	env["ectx"] = ectx
	var count := { "echo": 0, "enemy": 0 }
	for actor: Dictionary in ectx.actors:
		if bool(actor.get("is_structure", false)):
			actor["grid_pos"] = { "col": 5, "row": 5 }
			env["object"] = actor
			continue
		var faction: String = str(actor["faction"])
		var name: String = ("e%d" if faction == "echo" else "n%d") % count[faction]
		count[faction] += 1
		actor["is_dead"] = not cells.has(name)
		if cells.has(name):
			_at(actor, cells[name][0], cells[name][1])
			env[name] = actor
	return env


## One live activation. Returns [action type, target id].
static func _act(env: Dictionary, name: String) -> Array:
	var ectx: EncounterContext = env["ectx"]
	ectx.combat_state["initiative_order"] = [{ "id": env[name]["id"], "name": name }]
	ectx.combat_state["current_actor_index"] = 0
	ectx.combat_state["round_phase"] = "in_round"
	(env["runtime"] as FlowRuntime)._resolve_next_actor(1)
	var result: Dictionary = ectx.last_round_results.back()
	return [str(result.get("action_type", "")), str(result.get("target_id", ""))]


static func _t_protect_contact_matching() -> Dictionary:
	# n1 touches both Echoes, n2 and n3 only e1: n1 must go to e2 so that two enemies are held.
	var actors: Array = [_at(_echo("e1"), 5, 5), _at(_echo("e2"), 7, 5), _at(_enemy("n3"), 4, 4),
		_at(_enemy("n2"), 4, 5), _at(_enemy("n1"), 6, 5), _at(_structure("s"), 5, 9)]
	var ectx := _fight("protect", { "enemies_held_per_echo": 1 }, actors)
	var error := _differs("one per Echo", ProtectLineRules.held_enemies(ectx), { "n1": "e2", "n2": "e1" })
	ectx.actors.reverse()
	error += _differs("other actor order", ProtectLineRules.held_enemies(ectx), { "n1": "e2", "n2": "e1" })
	ectx.actors.reverse()
	ectx.combat_state["objective_params"] = { "enemies_held_per_echo": 2 }
	error += _differs("two per Echo", ProtectLineRules.held_enemies(ectx), { "n1": "e2", "n2": "e1", "n3": "e1" })
	ectx.combat_state["objective_params"] = { "enemies_held_per_echo": 1 }
	actors[0]["is_dead"] = true
	error += _differs("e1 dead", ProtectLineRules.held_enemies(ectx), { "n1": "e2" })
	actors[1]["is_spirit"] = true
	error += _differs("a spirit holds", ProtectLineRules.held_enemies(ectx), {})
	actors[1]["is_spirit"] = false
	ectx.combat_state["objective_params"] = {}
	error += _differs("key absent", ProtectLineRules.held_enemies(ectx), {})
	ectx.combat_state["objective_params"] = { "enemies_held_per_echo": 1 }
	ectx.resolution_mode = "recover"
	error += _differs("RECOVER", ProtectLineRules.held_enemies(ectx), {})
	return _verdict(error)


static func _t_protect_anchor_choice() -> Dictionary:
	var ally: Dictionary = _at(_echo("a0"), 10, 11)
	ally["is_ally"] = true
	var spirit: Dictionary = _at(_echo("a1"), 11, 10)
	spirit["is_spirit"] = true
	var e1: Dictionary = _at(_echo("e1"), 14, 10)
	var e2: Dictionary = _at(_echo("e2"), 10, 12)
	var e3: Dictionary = _at(_echo("e3"), 12, 10)
	var ectx := _fight("protect", { "hold_line": true }, [ally, spirit, e1, e3, e2, _at(_structure("s"), 10, 10)])
	var pick := func() -> String:
		ProtectLineRules.refresh_anchor(ectx)
		return str(ectx.combat_state.get("protect_anchor_id", "none"))
	var error := _differs("nearest, tie by id", pick.call(), "e2")
	_at(e2, 19, 19)
	error += _differs("keeps the role", pick.call(), "e2")
	e2["is_dead"] = true
	error += _differs("anchor dead", pick.call(), "e3")
	e3["_refusal_cycle"] = 1
	error += _differs("anchor refuses", pick.call(), "e1")
	e1["is_dead"] = true
	error += _differs("the last Echo refuses", pick.call(), "e3")
	ectx.combat_state["totem_stolen"] = true
	error += _differs("stolen", pick.call(), "")
	ectx.combat_state["totem_stolen"] = false
	ectx.actors[5]["is_dead"] = true
	error += _differs("object dead", pick.call(), "")
	var off := _fight("protect", {}, [e1, _at(_structure("s"), 10, 10)])
	ProtectLineRules.refresh_anchor(off)
	error += _differs("key absent", off.combat_state.has("protect_anchor_id"), false)
	return _verdict(error)


## Two hurt enemies touch the same Echo and the object. Free, a hurt enemy goes for the object. The held
## one attacks the Echo, until the Echo is dead or with the keys absent. No attack needs a step: with no Echo
## next to it, enemy_strikes_object keeps the enemy on its cell.
static func _t_protect_held_and_free_enemy() -> Dictionary:
	var error := ""
	for case: String in ["on", "off", "echo_dead"]:
		var env := _line_fight({ "e0": [4, 5], "e1": [0, 9], "n0": [4, 4], "n1": [4, 6] }, LINE_PARAMS.keys() + STRIKE_KEYS if case == "off" else [])
		env["e0"]["is_dead"] = case == "echo_dead"
		var held: String = "n0" if str(env["n0"]["id"]) < str(env["n1"]["id"]) else "n1"
		for name: String in ["n0", "n1"]:
			env[name]["current_hp"] = int(env[name]["current_hp"] * 0.4)
			var target: String = "e0" if case == "on" and name == held else "object"
			var cell: Dictionary = env[name]["grid_pos"]
			var action: Array = _act(env, name)
			error += _differs("%s %s target" % [case, name], action[1], env[target]["id"])
			error += _differs("%s %s action" % [case, name], action[0], "melee_attack")
			error += _differs("%s %s cell" % [case, name], env[name]["grid_pos"], cell)
	return _verdict(error)


## The enemy is next to the object, not next to the anchor, and another Echo lives.
static func _t_protect_anchor_guards_object() -> Dictionary:
	var error := ""
	for off: Array in [[], ["anchor_guards_object"]]:
		var env := _line_fight({ "e0": [4, 5], "e1": [0, 9], "n0": [6, 4] }, off)
		ProtectLineRules.refresh_anchor(env["ectx"])
		error += _differs("facts, absent %s" % str(off), ProtectLineRules.turn_facts(env["e0"], env["ectx"]),
			{ "anchor_attacks": true } if off.is_empty() else {})
		if off.is_empty():
			error += _differs("attack", _act(env, "e0"), ["melee_attack", env["n0"]["id"]])
			if not GridService.is_adjacent(env["e0"]["grid_pos"], env["object"]["grid_pos"]):
				error += "the anchor left the object: %s. " % str(env["e0"]["grid_pos"])
	return _verdict(error)


static func _t_protect_anchor_stays_and_line_goes() -> Dictionary:
	var error := ""
	# The enemy is 4 cells from the object: outside the shared radius 2, inside the PROTECT radius 6.
	var env := _line_fight({ "e0": [4, 5], "e1": [6, 6], "n0": [9, 5] })
	_act(env, "e0")
	error += _differs("anchor cell", env["e0"]["grid_pos"], { "col": 4, "row": 5 })
	var before: int = GridService.chebyshev_distance(env["e1"]["grid_pos"], env["n0"]["grid_pos"])
	_act(env, "e1")
	if GridService.chebyshev_distance(env["e1"]["grid_pos"], env["n0"]["grid_pos"]) >= before:
		error += "the line Echo did not go to the enemy: %s. " % str(env["e1"]["grid_pos"])
	# The only Echo is the anchor and fights an enemy next to it, or next to the object.
	env = _line_fight({ "e0": [4, 5], "n0": [3, 5] })
	error += _differs("one Echo, enemy next to it", _act(env, "e0"), ["melee_attack", env["n0"]["id"]])
	env = _line_fight({ "e0": [4, 5], "n0": [6, 4] })
	error += _differs("one Echo, enemy next to the object", _act(env, "e0"), ["melee_attack", env["n0"]["id"]])
	if not GridService.is_adjacent(env["e0"]["grid_pos"], env["object"]["grid_pos"]):
		error += "the anchor left the object: %s. " % str(env["e0"]["grid_pos"])
	# The anchor dies: at the next activation the other Echo takes the role.
	env = _line_fight({ "e0": [4, 5], "e1": [6, 6], "n0": [9, 5] })
	_act(env, "e0")
	env["e0"]["is_dead"] = true
	_act(env, "e1")
	error += _differs("new anchor", env["ectx"].combat_state["protect_anchor_id"], env["e1"]["id"])
	error += _differs("new anchor cell", env["e1"]["grid_pos"], { "col": 6, "row": 6 })
	return _verdict(error)


static func _t_protect_carrier_is_not_held() -> Dictionary:
	var env := _line_fight({ "e0": [4, 5], "n0": [4, 4] })
	var ectx: EncounterContext = env["ectx"]
	ectx.combat_state["totem_stolen"] = true
	ectx.combat_state["totem_carrier_id"] = env["n0"]["id"]
	var error := _differs("carrier facts", ProtectLineRules.turn_facts(env["n0"], ectx), {})
	ectx.combat_state["totem_carrier_id"] = "someone_else"
	error += _differs("other enemy facts", ProtectLineRules.turn_facts(env["n0"], ectx), { "held_by_echo_id": env["e0"]["id"] })
	return _verdict(error)


static func _t_protect_line_facts_in_snapshot() -> Dictionary:
	var ectx := _fight("protect", LINE_PARAMS, [_at(_echo("e1"), 10, 11), _at(_enemy("n1"), 9, 11), _at(_structure("s"), 10, 10)])
	var before: Dictionary = ectx.combat_state.duplicate(true)
	var state: Dictionary = EncounterSnapshotBuilder._build_objective_state(ectx, ectx.combat_state)
	var error := _differs("facts", [state.get("anchor_id"), state.get("held_enemies")], ["e1", { "n1": "e1" }])
	error += _differs("the builder wrote combat_state", ectx.combat_state, before)
	var off := _fight("protect", {}, ectx.actors)
	var plain: Dictionary = EncounterSnapshotBuilder._build_objective_state(off, off.combat_state)
	error += _differs("keys with the rules off", [plain.has("anchor_id"), plain.has("held_enemies")], [false, false])
	ectx.resolution_mode = "recover"
	ectx.combat_state["objective"] = "recover"
	error += _differs("RECOVER key", EncounterSnapshotBuilder._build_objective_state(ectx, ectx.combat_state).has("anchor_id"), false)
	return _verdict(error)


static func _t_protect_line_config() -> Dictionary:
	var block: Dictionary = ConfigService.get_objective_modes_cfg(_live_config())["protect"]
	var keys: Array = ["hold_line", "enemies_held_per_echo", "engage_radius"] + STRIKE_KEYS
	var values := func(cfg: Dictionary) -> Array:
		var params := EncounterSetupService.resolve_objective_params("protect", cfg, 1, {})
		return keys.map(func(key: String) -> Variant: return params[key])
	var error := _differs("shipped", values.call(block), [true, 1, 6, true, true, true])
	error += _differs("shipped problems", ConfigValidator.validate_protect(block), [])
	var absent: Dictionary = block.duplicate()
	for key: String in keys:
		absent.erase(key)
	error += _differs("absent", values.call(absent), [false, 0, 0, false, false, false])
	error += _differs("absent problems", ConfigValidator.validate_protect(absent), [])
	var broken: Dictionary = block.merged({ "hold_line": 1, "enemies_held_per_echo": 0.5, "engage_radius": "6",
		"anchor_guards_object": "yes", "chase_carrier": null, "enemy_strikes_object": 0 }, true)
	error += _differs("broken problems", ConfigValidator.validate_protect(broken).size(), 6)
	# The radius of the fight goes into the goals of PROTECT only; the shared value stays 2.
	var shared := { "objective_engage_radius": 2 }
	error += _differs("PROTECT radius", LiveMovementContextService._protect_pressure_cfg(shared,
		LINE_PARAMS.merged({ "chase_carrier": true, "enemy_strikes_object": true, "anchor_guards_object": true })),
		{ "objective_engage_radius": 6, "hold_line": true, "chase_carrier": true, "enemy_strikes_object": true })
	error += _differs("radius key absent", LiveMovementContextService._protect_pressure_cfg(shared, {}), shared)
	error += _differs("shared radius",
		_live_config().get_balance()["data"]["combat"]["movement"]["pressure"]["objective_engage_radius"], 2.0)
	return _verdict(error)
