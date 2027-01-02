#!/usr/bin/env bash
# Shard map for scripts/run-tests-sharded.sh. DATA ONLY: this file defines SHARDS and runs nothing.
# scripts/run-tests-sharded.sh and scripts/check-shard-map.sh both source it, so the runner and
# the checker always read the same map.
#
# FORMAT. Each SHARDS entry is "<shard_name>|<comma-separated EXACT suite names>|<alarm_secs>".
# The runner passes the suites as one `tests =<name1>,<name2>,...` call (exact-match mode,
# ui/AppRoot.gd), so no suite runs twice and no suite is dropped. The third field is the shard's
# alarm: a HANG CEILING in seconds, not an expected duration. Empty means ALARM_SECS (700).
# Keep the entries in DESCENDING order of estimated time: the runner starts shards in map order,
# and longest-first gives the shortest total time.
#
# HOW THIS MAP WAS MADE (2026-10-18). It is not packed by line count. It is packed by MEASURED
# time with scripts/rebalance-shards.sh:
#   1. Run the runner with SHARD_MAP_FILE set to a map that has one suite per shard and with
#      SHARD_JOBS equal to the number of cores. Each suite then runs alone in its own process and
#      the times are close to solo times. The runner writes <log dir>/timing-suites.txt.
#   2. scripts/rebalance-shards.sh <timing-suites.txt> <shard_count> prints the SHARDS block below.
# Measured on a 4-core machine: 132 suites, 3987 s of test time, 13 shards. The first measurement
# (2026-10-18) had 130 suites, 3637 s and 12 shards. `felt_state` (7 s) and `fingerprint_seek` (344 s,
# measured alone) were added after V2-DIRECTIVE-002 phase D registered them; `fingerprint_seek` has its own shard. The runner starts at
# most SHARD_JOBS shards at a time (default: the number of CPU cores), so the same map suits other
# core counts. A suite is never split, so the longest suite is a floor under the wall-clock time.
# Here the floor is `reward` (1054 s, of which the one test
# reward/pace_guide_spirit_runtime_escort_vs_protect takes 991 s). Predicted wall-clock time from the
# measured times: about 1058 s plus 5 to 10 s of process start and merge, for 4, 6, 8 or 12 cores,
# and about 1850 s for 2 cores.
#
# WHEN THE SUITE LIST CHANGES. scripts/check-shard-map.sh fails until each registered suite is in
# exactly one shard (or in MERGE_SUITES). Add a new suite to the shard with the least estimated
# time, then update the counts in AGENTS.md. Re-pack from fresh timing data when a suite becomes
# slow. Older history of this map (the line-count bin-packs and the fingerprint-suite splits of
# 2026-09) is in git: `git log --follow scripts/test-shard-map.sh scripts/run-tests-sharded.sh`.
SHARDS=(
  "shard1|reward|4216"  # est 1054 s, 1 suites
  "shard2|fingerprint_determinism_guide_spirit|3102"  # est 775 s, 1 suites
  "shard3|combat_baseline|1960"  # est 490 s, 1 suites
  "shard4|fingerprint_seek|1376"  # est 344 s, 1 suites
  "shard5|fingerprint_guide_spirit|1115"  # est 279 s, 1 suites
  "shard6|fingerprint_determinism_pursue|805"  # est 201 s, 1 suites
  "shard7|combat_roundtrip|775"  # est 194 s, 1 suites
  "shard8|terrain,debug_thread,reserve_events,thread_assets,rope_sim,thread_string_ui,thread_motion,thread_zoom,thread_moments,hazard_tiles,hazard_ui,hazard_cue,hazard_feel,board_tileset,reserve_loose,reserve_snapshot,reserve_unwired,weave_thread_char|600"  # est 160 s, 18 suites (thread_assets is under 2 s). weave_thread_char took 106 s in the 2026-12-04 run (shard8 total was 311 s for terrain alone). Alarm 600 stays.
  "shard9|actor,arbiter,behavior,board_camera.bounds,bridge,calling_behavior,conversation_repair,econ_char,explore,fingerprint_pursue,maturity_baseline,movement,passive,sanctum.layout,sanctum_pulse,save_integrity,stage,structure,summon_price_ui,support,traversal|1200"  # est 112 s (not re-measured), 21 suites; CI 2027-01-02: 563 s, then stopped at 600 s on a run about 1.6 times slower. Alarm raised from 600 to 1200.
  "shard10|archetype,behavior_arbiter,board_camera.echo_detail,bond_trigger,combat_camera,combat_ui,continuity,cooldown,derived,directive,directive_leave_flag,echo_party,echofactory,explore_p5,finds_rules,fingerprint_determinism_purify_shrine,fingerprint_determinism_recover,grid,guidance_bark,identity,intel,inventory_save,ko_death,live_movement_style,movement_arbiter,movement_option,movement_style,objective_combat,old_echo,onboarding,pickup_actions,pickup_flow,pickup_pick,pickup_rules,pickup_snapshot,realm_growth,realm_prog,realm_reward,sanctum.party,shrine,sit_res,skill,skill_loadout,social_graph,statinit,thread,vector,venture_char,voice|1200"  # est 135 s (measured at C9; pickup_snapshot alone 24 s on 2026-11-18, after the boards tests were cut), 49 suites (realm_growth added, about 25 s alone); CI 2027-01-02: 446 s, then stopped at 600 s on a run about 1.6 times slower. Alarm raised from 600 to 1200.
  "shard11|board_camera.zoom,bond_char,bond_system,combat,combat_initiative,combat_terrain,contact_actor,contact_cfg,divergence_bark,economy,fingerprint_combat,fingerprint_determinism_protect,fingerprint_purify_shrine,flow_transaction,guidance,path_rules,inventory_actions,inventory_moves,inventory_paths,item_packs_char,objective,realm_ui,recovery_compose,retreat,skill_reach,skill_unlock,snapshot_contract,stage_bond_interrupt,health,stop_short_wiring,bond_choice_ui,card_bark_ui,echo_popover_ui,out_card_ui,resolve_bond_ui,two_choice_buttons_ui|1200"  # est 128 s, 35 suites (bond_char, bond_system, recovery_compose and stage_bond_interrupt added, under 1 s each; the six V2-BOND-004 Phase D UI suites added 2026-12-23, bond_choice_ui 10 s, the others under 3 s each); CI 2027-01-02: 466 s, then stopped at 600 s on a run about 1.6 times slower. Alarm raised from 600 to 1200.
  "shard12|behavior_char,board_camera.pointer,consequence,contact,directive_cfg,directive_char,divergence,emotion,exclusive_action,fingerprint_determinism_combat,fingerprint_determinism_endure,fingerprint_endure,fingerprint_recover,leadership,movement_path,pickup_state,realm,inventory_service,item_packs,sanctum.summon,situational,snapshot_fingerprint,stop_short_search,vow,weave,hazard_char,hazard_place,hazard_geom,hazard_exposure,hazard_reveal,hazard_stop,hazard_effects,hazard_guard,hazard_snap,hazard_combat|1200"  # measured 2026-12-09: 498 s total, 577 tests; hazard_place alone 428 s (52 tests). Alarm raised from 600 to 1200. 35 suites
  "shard13|bark_popup,board_camera.input,board_camera.shake,board_camera.view,board_pointer,calling,expr,felt_state,fingerprint_protect,foundation_ui,institution,inventory_ui,melee,morale,payout_ui,pending_result,pickup_char,pickup_debug,pickup_probe,pickup_ui,pickup_unwired,prog,recipe_cost,recruit,risk_probe,seam,snapshot,snapshot_purity,stage_camera,stage_stop_ui,stop_short,trace,unified_resolve|1800"  # est about 540 s (measured 2026-11-29: pickup_ui alone 537 s, 323 tests; 117 s before V2-ITEM-001b), 33 suites
)

# Suites that run in the merge step and in NO shard (scripts/run-tests-sharded.sh).
# movement_fallback (MovementFallbackGuardTests) fails when the process-wide legacy-selector ledger
# is not empty. In a shard it saw only that shard's suites. In the merge step it sees the ledger of
# every shard (tests/LegacyLedgerFile.gd), so a clean sharded run judges it like the serial run.
# scripts/check-shard-map.sh counts these names with the shard suites: each registered suite must
# appear exactly once in SHARDS and MERGE_SUITES together.
MERGE_SUITES=(
  movement_fallback
)
