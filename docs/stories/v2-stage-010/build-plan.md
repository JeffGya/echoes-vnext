# V2-STAGE-010 — build plan (stage-map hazards, discovery, route exposure, hazard knowledge in combat)

Written in STE. Source decisions: `decisions.md` D-01 to D-55. All numbers are PROPOSED DEFAULTS; Jeff sets every number and approves every player line (ANSWERS #83, #89).
Status: PLAN ONLY. Gate 1 (mockup) and Gate 2 (art) passed on 2026-12-06. Gate 3 PASSED on 2026-12-06 (D-61) with terms: copy lines 1 to 9 stay WORKING TITLES (not approved; Jeff reviews them before the playtest, D-63); the 12 bark lines ship as silence; the Notion note texts are shown at D3 and sent only on Jeff's yes; the `glyph-shapes.md` amendment is done. Its assumption group A2, A3, A4, A5, A8, A9, A10, A12 is DECIDED (D-47 to D-55). The follow-up group A16, A17, A18 and the calm helper are DECIDED too (D-56 to D-60). B0 to B7 may start after Gates 1 and 2, but Jeff has not yet approved the start of the build. B0 is DONE (2026-12-06): see the B0 status in step B0 and the B0 findings log at the end of section 16.

**Gate status (2026-12-06).**

| Gate | State | Note |
|---|---|---|
| Gate 1: mockup | PASSED 2026-12-06 | Mockup v2 with the D-29 edit (two glyph tokens). `snapshot-contract.md` is FROZEN at Gate 1. |
| Gate 2: art | PASSED 2026-12-06 (D-46) | 3 tiles, 3 cues, 1 arch sign, base tile, 3 floor variations, all accepted. See the block "Art status (Gate 2)" below. The BM revision 2 decision (D-27) is taken now that the real tiles exist; it is still Jeff's to decide. |
| Gate 3: copy, Notion, assumptions | PASSED 2026-12-06 (D-61) | Terms: assumptions decided (D-47 to D-60); copy lines 1 to 9 stay WORKING TITLES, not approved, and Jeff edits them before the playtest; the 12 bark lines ship as silence; Notion note texts are shown at D3 and sent only on Jeff's yes; the `glyph-shapes.md` amendment is done (line 92). Build start is NOT approved yet. |

**Art status (Gate 2), PASSED by Jeff on 2026-12-06.** Source: `mockups/v3/README.md`, decisions D-32 to D-38 and D-46.

| Asset | Status | Note |
|---|---|---|
| Hazard tiles: unstable, binding, burning | ACCEPTED | Unstable is accepted with a caveat (D-32): it fails the readability proxy (mean lightness gap under 1.1 to the floor). The calmer floor variation 2 (below) is the fix. U9 records the unstable read again. |
| Base floor tile | ACCEPTED | Made by hand. |
| Floor variations 1 and 3 | ACCEPTED | Made by hand. |
| Cues | ACCEPTED | Unstable: gouache overlay (D-33). Burning: gouache and plain overlays alternate (D-34). Binding: the whole tile swaps to the tightened frame and stays tightened (D-35, D-39). |
| Arch sign | ACCEPTED | As generated: no cream halo, heavier outline (D-37). |
| Floor variation 2 | ACCEPTED (D-46) | File: `docs/concept_art/hazards/base-tiles-gouache/base-tile-variation-2-continuous-top.png` (1422x1106; the other tiles are 1024x796; same aspect ratio; scaled once in U1, D-43). One continuous top face with short edge cracks. Two tiny dark marks on the top rim (top right and left edge) are checked at game size in U1. The old file `base-tile-variation-2-gouache.png` is superseded. It is kept and not deleted. The art is made by hand, so there is no generation prompt. |

Format follows `docs/stories/v2-payout-explanation/build-plan.md`. Rules from LESSONS #17, #25, #35, #36, #38, #40, #46, #47 and ANSWERS #81, #83, #86, #88, #89, #91, #92.
Every `file:line` below was read in this checkout on 2026-12-06 by the plan author. A4 (plan QA) re-checks them. The Gate 1 update re-read the lines it added.

## 0. Intent and scope

- **Today.** The stage map has no hazards. `known_hazards` is read by combat code (`LiveMovementContextService.gd:752`) and never written. `StageExposureMap.gd` stamps a placeholder for hazards that never exist. Bridges are not exposed ground. The stop contract has six kinds and none fits "held up by the ground". Combat boards always get three fixed hazards (`MovementHazardFixtures.authored_set()`).
- **After this story.** Stage generation places hazards. They stay hidden until the party sees them (reach plus a perception check) or steps on them. A known hazard shows as its own art tile. A known hazard can hold the party back (stop kind `held_up`) by the party's own stats. A hazard stepped on applies its effect automatically. Bridges are exposed ground. [REMOVED by D-78: no hazards reach combat] The hazards the party learned reach the combat approach and act in combat (D-16). Drawing them in combat is COMBAT-004D (D-17).
- **Why now.** V2-BOND-004 needs the stop contract (D-03). COMBAT-004 and COMBAT-005 need the shared tile set and the translator.

| Part | In this story | Owner elsewhere |
|---|---|---|
| Placement, reveal, price, stop, effects, snapshot, barks | OWNED | |
| Stage-to-combat translator and its one call | REMOVED by D-78 | stage and combat hazards stay separate |
| Shared hazard TileSet, tile art, cue art, arch sign | OWNED | |
| Drawing hazards in combat; footprint in the encounter snapshot | NOT HERE | COMBAT-004D (D-17) |
| Fixture hazards on every combat board | NOT HERE (report) | COMBAT-004 (D-10) |
| Keeper choice surface on a stop | SEAM | BOND-004 |
| Equipment changing hazard effects | NOT HERE | ITEM-003 |
| Hazard immunity on the stage | NOT HERE (D-50) | later |
| Burning health cost: `stage_damage` counter, its effect at combat spawn (D-47, D-48) and its clear on return to the Sanctum (D-56) | OWNED | |
| Gradual healing of stage damage (recovery over time, like fear and morale in `EmotionRecoveryService`) | NOT HERE (D-56) | SANCTUM stories (V2-SANCTUM-004, Sanctum pulse, order 340) |

Comparable games used (ANSWERS #92): D&D and Pathfinder (score against a difficulty), Baldur's Gate 3 (named first observer), Fire Emblem and FTL (reach sets looks), Darkest Dungeon (known danger looks distinct), Into the Breach (fair miss), RimWorld (stop from own stat), Slay the Spire (visible forks), Game Accessibility Guidelines (never colour alone).

## 1. Gates and phases

**Rule.** No backend and no frontend code starts until Jeff approves the mockup (Gate 1, passed 2026-12-06) and the art (Gate 2, passed 2026-12-06). Jeff has not yet approved the start of the build. Backend before frontend. Every step ends with QA by an agent that did not build it. Commit and PR only when Jeff asks.

### Phase A: design artefacts (docs, mockup and art files only; no game code)

| Step | Work | Owner |
|---|---|---|
| A1 | Mockup v1 (v2 approved at Gate 1): `docs/stories/v2-stage-010/mockups/v1/index.html` and `README.md`. Same method as the `v2-directive-002` v3/v4 and `v2-payout-explanation` mockups. First viewport is the real screen. Controls strip. ID'd states. Placeholder art. | `ui-ux-designer` |
| A2 | Art prompts: `docs/concept_art/hazards/<name>_vNN.prompt.txt` (6 tile concepts, 3 cues, 1 arch), shown in the chat in full first. Jeff generates the images. Approval per asset: `<name>_APPROVED.md`. | `sr-game-artist` |
| A3 | Records: this folder (`decisions.md`, `build-plan.md`, `snapshot-contract.md` (FROZEN at Gate 1), `copy.md`). The `glyph-shapes.md` section 7 amendment is DONE (2026-12-06, Jeff's approval at Gate 3, D-61). | `mid-game-designer` |
| A4 | Plan QA: attack the `file:line` claims, test names and exit map. Findings go to Jeff; no auto-fix. | `qa-verifier` |
| A5 | Notion drafts: exact note text for STAGE-010, BOND-004 and V2-SANCTUM-004 (D-56), shown in the chat. Nothing goes to Notion without Jeff's yes. | main chat |
| A6 | Interview (`interview` skill) after Jeff sees the mockup: hazard names source (D-25 decided: lowercase, one shared source); the 12 bark lines; assumptions A2, A3, A4, A5, A8, A9, A10, A12 (DECIDED, D-47 to D-55). | main chat |

Mockup states: known versus hidden hazard (path tile versus hazard tile); noticed beat; missed beat per type; `held_up` arch stop plus why card; Scout versus Seek reveal; exposed bridge; calm versus shaken; colour-blind modes; reduced motion; combat briefing with translated hazards (no combat draw, D-17). Compare to the locked Battlefield mockup (`docs/visual-plans/combat-battlefield-mockup.html`) and `encounter.html`. No code evidence in the mockup (LESSONS #17-18). Mockups use clearly marked working labels. Copy is the last step before playtest.

### Gates (Jeff)

| Gate | What Jeff approves | Unlocks |
|---|---|---|
| GATE 1 (PASSED 2026-12-06) | Mockup v2 with the D-29 edit. The snapshot contract is frozen at this gate. BM revision 2 is NOT part of Gate 1 (D-27). | B0 to B7 (with Gate 2) |
| GATE 2 (PASSED 2026-12-06, D-46) | Art: 3 tiles (greyscale, deuteranopia and protanopia pass), 3 cues, 1 arch sign. Each has an `_APPROVED.md`. A failing tile is regenerated (D-14). Jeff decides BM revision 2 here, after the art exists (D-27); BM is not changed before that. State: all art accepted, including floor variation 2 (see "Art status (Gate 2)" at the top). | B0 to B7 (with Gate 1), U1 |
| GATE 3 (PASSED 2026-12-06, D-61) | Copy, Notion, assumptions. Terms: assumptions decided (D-47 to D-60). Copy lines 1 to 9 stay WORKING TITLES, not approved; Jeff reviews and edits them before the playtest. The 12 bark lines ship as silence. Notion note texts are shown at D3 and sent only on Jeff's yes. The `glyph-shapes.md` amendment (D-13) is done. | B8 and U5 may build with the working titles (D-63). Copy approval is still needed before the playtest (U11). |

### Phases B to D

Phase B (backend, section 6), Phase C (frontend, section 8) and Phase D (close, section 12) follow. Backend completes and compiles before Phase C. Each backend step is its own commit. Branch from `main`.

## 2. Exit-criteria map

Working exits E1-E12 are ASSUMED (A13). E13 (stage damage, D-48) is added in the same way and is not in Notion. They come from the Story line and D-01..D-29. The Notion page lists them; the backlog CSV row has only the Story line (finding F1). The main chat matches this table to Notion.
`=suite` is the exact filter. Test names have the form `<suite>/<name>`.

| Exit | Meaning | Step | Tests |
|---|---|---|---|
| E1 | Hazards generate with the stage by a deterministic rule. Saved and locked (D-04). All realms, per-realm count in config (D-05). | B1 | `hazard_place/deterministic_same_seed`, `…/streams_append_only`, `…/count_by_virtue`, `…/count_realm_bonus`, `…/count_range_missing_reported`, `…/config_has_every_virtue_and_prologue`, `…/type_weights_follow_seed`, `…/none_when_cfg_absent`, `…/locked_after_entry` |
| E2 | Placement rules hold: walkable, host region, not bridge (D-06), spacing, guarantee G1 (D-72). Walkable never changes. | B1 | `hazard_place/on_walkable_host_region`, `…/never_on_bridge`, `…/min_distances`, `…/safe_route_to_every_situation`, `…/g1_patch_in_corridor`, `…/cut_door_hazard`, `…/walkable_unchanged`, `…/cover_le_6pct`, `…/max_map_size_runtime`, `…/reachability_100pct_over_N_seeds`, `…/bridge_cells_subset_of_walkable` (PROPOSED name) |
| E3 | Two lists, hidden and known. Only reveal code reads hidden (D-04). | B1, B8 | `hazard_guard/only_service_reads_hidden`, `hazard_reveal/hidden_never_in_known_until_noticed`, `hazard_guard/no_leak_*` (ten names, listed in B8) |
| E4 | Reveal: reach plus perception check from several Echo elements, plus triggering (D-07). The party can miss hazards. | B3, B5 | `hazard_reveal/look_pure_same_inputs_same_result`, `…/jitter_never_rerolled`, `…/distance_raises_difficulty`, `…/type_conceal_order`, `…/sight_echo_adds`, `…/skeptic_vector_adds`, `…/stat_int_agi_adds`, `…/calm_echo_adds_more_attention_than_afraid_echo`, `…/calm_helper_is_one_minus_afraid`, `…/scout_radius3_vs_seek_radius1_looks`, `hazard_effect/missed_becomes_known_and_beats` |
| E5 | `known_hazards` is written and fills the exposure map. Route price shows it. Bridges are exposed ground (D-06). | B2, B3 | `hazard_reveal/known_list_written_sorted_no_dup`, `…/known_triggered_false_on_notice`, `…/reprice_only_when_new`, `…/with_without_hazard_bc_equal`, `hazard_exposure/typed_stamp_per_type`, `…/ring_is_half`, `…/known_only_hidden_never_counts`, `…/bridge_baseline_price_only`, `…/bridge_not_in_pause_map`, `…/price_scale_unchanged`, `…/costs_int_ge_1`, `…/legacy_untyped_hazard_skipped` |
| E6 | The party stops for a known hazard by its own stats (D-09, D-03, D-15). Scout and Seek contrast. A guard prevents repeats. | B4 | `hazard_stop/scout_calm_stops_before_known_hazard`, `…/calm_seek_never_stops`, `…/seek_shaken_stops_each_type`, `…/shaken_seek_differs_from_calm`, `…/sight_party_calm_seek_no_stop`, `…/stop_fires_once_at_ring_then_walks_on`, `…/scout_stops_before_ring_shaken_seek_at_hazard_cell`, `…/guard_once`, `…/no_stop_on_first_step`, `…/kind_held_up_cause_terrain`, `…/not_gated_by_directive`, `…/stop_kinds_not_in_shared_contract_seven`, `…/saved_last_stop_valid_with_held_up` |
| E7 | A hazard stepped on applies its effect automatically (D-08). The Keeper has no say. | B5 | `hazard_effect/unstable_slip_sideways`, `…/slip_side_seeded_same_inputs_same_result`, `…/slip_one_legal_side`, `…/slip_no_legal_side_held`, `…/unstable_no_legal_cell_held`, `…/unstable_lost_steps`, `…/binding_ends_advance`, `…/burning_once_per_advance_via_ledger`, `…/burning_no_stop`, `…/burning_adds_stage_damage_five_percent_min_one`, `…/burning_once_per_advance`, `…/unstable_binding_add_no_stage_damage`, `…/stage_damage_survives_reset_and_save`, `…/emotion_through_service_not_direct_write`, `…/emotion_values_from_config`, `…/fact_from_stage_hazard_valid`, `…/ledger_fresh_per_advance`, `…/step_on_sets_triggered`, `…/slip_never_on_situation_cell`, `…/no_dispatch_action_added`, `hazard_guard/single_resolver_grep` |
| E8 | REMOVED by D-78. (was: The combat approach receives the hazards the party learned (D-02, D-11, D-16). | B7 | `hazard_combat/translate_center_offset`, `…/translate_drop_out_of_bounds`, `…/translate_drop_not_walkable`, `…/lowest_id_wins`, `…/fixture_cell_wins_any_type`, `…/window_radius_filters`, `…/radius_0_disables`, `…/hidden_never_translated`, `…/intro_and_debug_fixtures_only`, `…/setup_call_reached_by_every_setup`, `…/approach_replaced_each_engage`, `…/stale_approach_not_reused`, `…/reaches_live_context`, `…/planner_uses_translated_hazard`, `…/combat_fingerprints_unchanged` |
| E9 | The stage screen shows known hazards by art tile only, never hidden ones (D-12). | B6 (data), U3 (draw) | `hazard_snap/known_flat_no_id_sorted`, `…/known_subset_of_explored`, `hazard_ui/known_drawn`, `…/hidden_not_drawn`, `…/binding_triggered_shows_tightened_tile`, `hazard_tiles/floor_variant_hash_deterministic_and_weighted` |
| E10 | Snapshot contract: `known_hazards` (with `triggered`), `hazard_beats`, stop kind, `hazard_note`. Slot-keyed actions unchanged. | B6 | `hazard_snap/*` (incl. `known_triggered_flag`, `triggered_survives_reset_and_save`), `snapshot_fingerprint/stage_explore` (re-recorded, attributed) |
| E11 | Determinism, no leak, save shape. | B1, B6, B8 | `hazard_guard/no_leak_*`, `hazard_place/streams_append_only`, `hazard_guard/session_reset_keeps_lists_and_clears_beats` |
| E12 | Exposure choices are common enough (generator tuning, D-01). | B9, P-A, P-B | Probe targets in section 7. The pass is a probe report, not a unit test. |
| E13 | Burning costs health (D-47, D-48): 5 percent of each party member's `max_hp`, round up, at least 1, once per Advance, stored as `explore_map.stage_damage`. The next combat spawn starts the Echo at `max(1, max_hp - counter)` and erases the counter. A counter that no fight used is cleared when the party returns to the Sanctum (D-56). Unstable and binding cost none. The player sees no counter. | B5, B7b, B7c | `hazard_effect/burning_adds_stage_damage_five_percent_min_one`, `…/burning_once_per_advance`, `…/unstable_binding_add_no_stage_damage`, `…/stage_damage_survives_reset_and_save`, `hazard_combat/stage_damage_applied_at_combat_spawn_min_one`, `…/stage_damage_resets_after_spawn`, `…/stage_damage_not_applied_to_keeper_intro`, `…/stage_damage_unknown_echo_ignored`, `hazard_snap/stage_damage_never_in_snapshot`, `hazard_combat/combat_fingerprints_unchanged`, `hazard_effect/stage_damage_cleared_on_sanctum_return` and the per-path tests listed in B7c |

**Definition of done.**
1. Compile check shows zero errors.
2. Filtered suites for every step are green.
3. The main chat runs one full run, serial or sharded (CI does it per PR).
4. `qa-verifier` verifies the combined tree.
5. Probe targets are met or Jeff accepts the numbers.
6. Jeff approves every player line, the mockup, the art and the screenshots.
7. Jeff plays the build.
8. Docs are updated.

## 3. Contracts to confirm first (subtask 1 = step B0)

Each row says what to grep. Every story's first subtask confirms contracts before anything is built.

| Contract | file:line (read) | Grep / confirm | Known fact |
|---|---|---|---|
| Terrain, generator | `core/realms/RealmGenerator.gd:98-172` (`generate`), `:243-316` (`_generate_explore_map`), `:319-452` (`_place_situations`), `core/realms/StageTerrain.gd:670` (`walkable_set`), `:775` (`bridge_cell_set`), `:932` (`entry_cell`) | `grep -n "_generate_explore_map\|RealmGenerator.generate"` | One production caller: `RealmService.gd:128`. Tests call `generate(seed, n, min, max)` with default cfg. Add the hazard config as the LAST default parameter `{}`. Then direct `RealmGenerator.generate` callers that pass no `stages_cfg` get no hazards and do not move (F-9). Tests that reach the generator through `RealmService.get_or_create` or `select_realm` with the real `stages_cfg` DO get hazards (B1 census). `RealmGenerator.generate` reads the hazard config through `stages_cfg.get("hazards", {})`, from the `stages_cfg` that `RealmService.gd:128` passes. It does NOT read it through the typed `ConfigService.get_stage_hazards_cfg(config_service: ConfigService)`; that typed getter is for the walk services, which already take a typed `ConfigService` (duck-typed fakes rule, B1). |
| Bridge cells | `StageTerrain.bridge_tile_cell_set` (`StageTerrain.gd:798`; `bridge_cell_set` is `:775`): cells painted as bridge. A density rect is ordinary ground. | `grep -n "static func bridge_tile_cell_set" -A25` | Use `bridge_tile_cell_set` for hazard exclusion and the exposure baseline. The subset of `walkable_set` holds for generated terrain (B0b: same bridge-rect loop, `StageTerrain.gd:712-724`; it can fail when `plateaus` is empty, because `walkable_set` then returns the bounds rectangle at `:676-690`). No code test checks it; only the docstring at `StageTerrain.gd:797` says it. B1 adds a test for it (name PROPOSED: `hazard_place/bridge_cells_subset_of_walkable`). |
| Model | `StageExploreModel.gd:46-81` (`make`), `REQUIRED_FIELDS` `:21-24` | `grep -n "REQUIRED_FIELDS"` | Do not add the new keys to `REQUIRED_FIELDS`. Use `.get` defaults. `make_default` stays. |
| Max map size | `RealmGenerator.gd:78` (`_MAP_SIZE_STAGE_BUMP = 2`), `data/realms.json` | `grep -n "map_width_max\|stage_count_max" data/realms.json` | Real ids from `data/realms.json`: `realm.prologue` 30x30, 1 stage (`virtue` is empty in config; the run gets the player's starter virtue at run time, `OpeningRealmService.gd:108-112`). `realm.01` courage, width 30-45, height 30-40, 3-4 stages. `realm.02` wisdom, width 50-70, height 45-65, 5-7 stages. The bump is `stage_index x 2` on both width and height (`RealmGenerator.gd:255-259`). Largest map: `realm.02`, stage index 6: (70 + 12) x (65 + 12) = **82 x 77** (6,314 cells). There is no `realm.03`. `realm_order` in `data/realms.json` is `[realm.01, realm.02]`; `realm.prologue` is NOT in it. The prologue run gets the starter virtue as a cfg override of `RealmService.get_or_create` (P-A must do the same for the prologue arm). |
| Exposure map | `core/movement/StageExposureMap.gd:19-40` (`build`), `:43` (`to_terrain_costs`), `:58` (`_stamp`). The placeholder stamp is at `:21-22` (hostile radius, peak) and `:35-37` (`known_hazards` loop). | `grep -rn "StageExposureMap" core tests` | The earlier cite `:44-46` is wrong (F2). Header `:4` ("empty today", "Bridges are NOT sources (D-31)") goes stale. `_stamp` (`:58-70`) keeps no source hazard id, so the ring guard-key owner (B4) needs its own helper. `core/realms/StageCounterfactualService.gd:13` also uses `StageExposureMap` (F-12). |
| Stop policy | `core/movement/StageStopPolicy.gd:8-13` (`KINDS`, `CAUSES`, `WHY_SLOTS`), `:49` (`exposure_pause`), `:55` (`kind_for`), `:71` (`sanitise_why`), `:83` (`valid_stop`) | `grep -rn "KINDS" tests ui core` | `SaveService.gd:1551-1561` repairs `last_stop` and `travel_why` through these. A new kind needs no new repair. |
| Advance | `core/realms/StageExploreTurnService.gd:136` (`advance_turn`), `:241` (stale comment "Exposure is constant inside one Advance"), `:246`, `:276`, `:343`, `:358`, `:375`, `:436`, `:519`, `:529-530` | read the loop | `_adv_realm_seed` at `:172`. Stage index comes from `flow_ctx.stage_id`. The production call of `StagePartyMovementAdapter.build_result` is `:390`, with `events = []` (F-3). |
| Approach write | `core/realms/SituationEngagementService.gd:216-224` (only for `_track == "async"`) | `grep -rn "encounter_approach" core` | Hits: `EncounterSetupService.gd:554`, `LiveMovementContextService.gd:754`, `SaveService.gd:1330`. Exactly ONE call site of `EncounterSetupService.setup` exists: `FlowEncounterState.gd:21` (`enter`; folder `core/state/flow/states/venture/`). Three transitions reach it (F-2): (1) engage (`core/runtime/controllers/VentureController.gd:260-262`; `SituationEngagementService.gd:216` writes the approach); (2) claimant forced combat (`core/runtime/controllers/ContactController.gd:660-661`; NO approach write); (3) debug `force_claimant_combat` (`core/runtime/controllers/DebugController.gd:320-322`; NO approach write). A retreat re-offer is an ordinary engage (1). Paths (2) and (3) read a STALE approach today. |
| Live read and merge | `core/movement/LiveMovementContextService.gd:752-805`: approach read `:754-755`, approach loop `:757-758`, fixture loop `:759-760`, `_merge_live_combat_hazard` `:783`, type filter `:791`; `:165`, `:722`. Lines `:741-745` are the guide-spirit `hazard_ctx` dict, NOT a merge (F-3). | | Facts must pass `MovementKnownHazardFact.validate` (`core/movement/contracts/MovementKnownHazardFact.gd:8,24`: exactly `id`, `position`, `hazard_type`). The merge keeps only `unstable`, `binding`, `burning`. |
| Setup | `core/combat/EncounterSetupService.gd:174` (`setup`), `:312-395` (terrain block: opens `:317`, `cb_walkable` `:391`, ends `:395`; GRID-003 comment `:397`), `:554-560` (approach read) | `grep -n "cb_cols\|cb_walkable"` | A run without a realm model skips terrain: legacy path, 10x10 from `grid_cfg` (`data.grid`). `board_cols` and `board_rows` ARE present on the legacy path; only `walkable` is absent (F-3). The Keeper intro NEVER calls `setup` (F-1): `KeeperIntroService.setup_trial_encounter` (`core/onboarding/KeeperIntroService.gd:281`) builds its own encounter and the machine uses `KEEPER_TRIAL`. The `keeper_intro.first_trial` guards at `EncounterSetupService.gd:318` and `:736` are therefore unreachable through `setup`. Pursue and guide-spirit boards stretch one side by a multiplier. Board is 18..28 before stretch. |
| Hazard resolver | `core/movement/MovementHazardService.gd:107` (`resolve_cell_entry`), `:211` (`resolve_end_activation`), `:75` (`new_ledger`); config `data.combat.movement.hazards` (`balance.json:1808`) | `grep -rn "MovementHazardService" tests core` | Header `:2-5` says DORMANT. It is stale: `MovementExecutor.gd:96` and `CombatActivationService.gd:77` (both in `core/movement/`) use it (F-7). |
| Observe reading | `core/actors/behaviors/StopShortService.gd:117` (`cause_strength`), `:173` (`_identity_cause`); config `data.actor.stop_short` (not `data.combat.movement`) | | Needs `calling_family`, `dominant_vector`, `judgment`. `actor["dominant_vector"]` is top level (`core/actors/behaviors/StopShortContextService.gd:375`). `actor["stats"]["int"]` and `["agi"]` per `ActorSchema.gd:102`. Confirm the keys on a real party actor. |
| Party read | `core/movement/StagePartyStance.gd:16` (`read_echo`), `:47` (`read_party`); `StageExploreTurnService.gd:108` (`read_party_echoes`) | | `read_echo` returns exactly 10 keys: `best_style`, `family`, `fear`, `fear_base`, `id`, `lean`, `morale`, `status`, `style_score`, `width` (`width` is the judgment). Do not change it (F9, F-8). Test `hazard_char/read_echo_exact_key_list` pins the list. |
| Emotion | `EmotionService.gd:286` (`apply_fear_delta`), `:244` (`apply_morale_delta`). Pattern at `SituationEngagementService.gd:262-299`. | | Writes the roster Echo through the service. The `fear_threshold` argument is log-only. `apply_fear_delta` applies `resist_fear` traits and the expression band (`resist_fear_fires`, `:265`), so a burn's fear can be LOWER than the config value for an Echo with that trait (F-10). |
| Session reset | `FlowStageExploreState.gd:55` (`_reset_session_state`); rebuilt dict `:99-122`; `merge(carry_journey…)` `:123`; `carry_journey` `:169-178` | | The dict is a whitelist. A new durable key not copied here is lost on every entry. B0b: the dict is rebuilt from a fixed key list on every entry (`FlowStageExploreState.gd:99-123`), so `hidden_hazards` is erased before any walk unless B1 adds it. B1 test: `hazard_place/hidden_hazards_survive_reset_state` (PROPOSED). |
| Save | `SaveService.gd:1378-1380` (explore_map default), `:1540-1565` (`_repair_journey_entry`); `SaveSchema.gd` has no `explore_map` entry | `grep -n "explore_map" core/save/SaveSchema.gd` | Nothing is needed in `SaveSchema` (ANSWERS #88). |
| Snapshot | `core/state/flow/states/venture/StageExploreSnapshotBuilder.gd:401-450` (data block starts `:401`), `:494-501` (`_project_stop`), `presentation` at `:451` | | The whole `presentation` block is in the snapshot. New `presentation` keys move the fingerprint. `FlowStageState.gd:165` is a second snapshot (stage overview): check it for leaks. |
| Why text | `ui/components/StageWhyText.gd`, `data/ui/stage_why_text.json` | | Player lines live there. |
| Config getters | `ConfigService.gd:172` (`get_party_stance_cfg`), `:192` (`get_stage_presentation_cfg`) | | Add `get_stage_hazards_cfg` beside them. |

**Test-fixture contracts to open.**
- `movement/stage_party/exposure_known_hazard_seam_counts` (`StagePartyMovementTests.gd:1909-1915`) asserts the old placeholder: an untyped `{col,row}` hazard counts.
- `seam/stop_kinds_not_in_shared_contract` (`Stage004SeamTests.gd:4102`) checks `KINDS.size() != 6` (`:4102-4103`).
- Three `stage_stop_ui` tests with "six" in their names (`StageStopUITests.gd:16,34,52`).
- `pickup_char/read_echo_standing_1_5_9` (`tests/PickupCharacterizationTests.gd:128-150`) pins the exact `read_echo` key list.
- `flow_transaction/dispatch_action_count_is_95`. This story adds no dispatch action in the core steps, so it must not move. (B4b, if Jeff approves, moves it by +2 with a named cause.)

**Subtask 1 (B0) also does these.**
- Grep for duck-typed fakes of changed signatures (LESSONS #35). Result (B0): see "Duck-typed fakes" below.
- List every caller path into `EncounterSetupService.setup`. Result (B0): see the Approach write row of the table above. Exactly one call site; three transitions; the Keeper intro is NOT a caller (F-1, F-2).
- Run a read-only census of which `advance_turn` test files record a number on a generated map (`grep advance_turn tests`). Result (B0, F-4; corrected at B0b, 2026-12-06): 33 files contain the text `advance_turn` (the new `StageHazardCharacterizationTests` counts as one), but about 23 of them call `ActorStateMachine.advance_turn` (combat). The rest touch the stage walk. Walks of a GENERATED map: `RetreatTests` (3 dispatches, through `VentureCharacterizationTests._setup_explore_env`), `StageCameraSelectTests` (2 dispatches, through `FlowSnapshotFingerprintTests._setup_stage_explore_env`, `realm.01`) and `StageHazardCharacterizationTests` (`:67`, through `_setup_explore_env`; our own file). Hand-built maps: `StageExploreP5Tests`, `TraversalModelTests`. ASSUMED hand-built, unverified (B1 or B2 confirms): `PendingResultTests:610` (walk; it also calls `flow.select_realm` at `:192`), `SaveIntegrityTests:465` (calls `TraversalModelTests._adv_service(runtime).advance_turn`), `Stage004SeamTests` (calls `svc.advance_turn` at `:3957`, `:3998`, `:4040` and boots `RealmService.get_or_create("realm.01")` at `:202`; ASSUMED the walk map is not generated). No walk: `StageStopUITests` (only a snapshot literal at `:617`). Not verified either way: `StageExploreTests`, `StagePartyMovementTests`. The census lists the stage-walk files only. B1 also needs the larger list of 26 suites that reach the generator (section 10; lower bound).
- Confirm that `StagePartyMovementAdapter.build_result` (`core/movement/StagePartyMovementAdapter.gd:547`; production call `StageExploreTurnService.gd:390` with `events = []`) accepts a path without the slip cell (see B5). Result (B0, F-3): a path without the slip cell validates. `final_destination` is the LAST PATH CELL, so after a slip `last_result.final_destination` differs from `party_pos`, and nothing cross-checks the two (F-11). The stop reason must be one of the 11 `MovementResult.STOP_REASONS` (`core/movement/contracts/MovementResult.gd:9`). `held_up` is not one of them, so B5 uses `interrupted`. The name `MovementBuildResult` does not exist.
- Confirm the bark bank location (`grep select_travel_beat`). Result (B0, F-6): `data/shouts/journey.json`, `tier_shouts` -> `journey.travel` -> archetype -> band, 3 lines each. `select_travel_beat` is `core/echoes/NarrativeVoiceService.gd:211`; it calls `_select_travel_bark` (`:220`) only on odd `t` (`:213`).
- Confirm how a combat test can observe that the planner or executor uses a translated hazard (G-6, `hazard_combat/planner_uses_translated_hazard`).
- Confirm how `max_hp` is read for each Echo (`stats.max_hp`; `SanctumService.get_party_actors_static`, `core/sanctum/SanctumService.gd:56`, and `EchoActor.gd:56` use the same source). Confirm that a saved roster Echo holds no HP value, that the two stage walk files have no HP code (C-5), and that no other actor field copies `current_hp` at spawn (`EncounterSnapshotBuilder.gd:82` reads `max_hp`).
- Confirm the float-safe ceil of the stage damage rule at `max_hp` 20, 60 and 100 (D-48).
- Confirm the one hook that clears `stage_damage` on return to the Sanctum (D-56): `FlowSanctumState.enter` (`core/state/flow/states/sanctum/FlowSanctumState.gd:8`, lifecycle block `:11-26`). Re-read every return path listed in B7c and confirm each one ends in `flow_machine.transition` to SANCTUM (`StateMachine.gd:90` runs `enter`). Confirm the save layout `save_data.realms.<realm_id>.stages[].explore_map` and that no code enters the Sanctum without a transition (`grep -n set_initial` and `_current_state_id =` in `core/state`). Result (B0): every Sanctum entry passes `FlowSanctumState.enter` through `transition`. B7c did not list these further entries; all use `transition`, so the hook still fires: `flow.advance` near `FlowRuntime.gd:217`; the back buttons `FlowSummonState.gd:126`, `FlowEchoPartyState.gd:156`, `FlowWeavingRiteState.gd:115`, `FlowVowState.gd:151`; and `PendingResultService.gd:474`. B7c lists them as covered paths.
- The calm helper for `lean_i` is DECIDED (D-60): add `EmotionStatusLean.calm(lean_value) = clampf(1.0 - afraid(lean_value), 0.0, 1.0)` after `bold` (`core/emotion/EmotionStatusLean.gd:46-47`). B0 confirms only that no other `calm` name exists (`grep -rn "func calm" core`). Result (B0, 2026-12-06): the grep returns nothing, so the name is free. The code goes in at B3.
- Confirm the exact syntax of the emotion field setter in `DebugController` and of `debug.stop_short.set`. Result (B0): console `emotion set <echo_id> <fear|fear_base|morale> <0-100>` (`ui/AppRoot.gd:1562-1570`; handler `DebugController.gd:367-395`); console `stopshort [on|off]` (`ui/AppRoot.gd:1576-1587`; handler `DebugController.gd:400-407`; with no argument it prints the status; it takes effect at the next encounter start).

**Duck-typed fakes (B0 result, LESSONS #35).** B1 must keep these working:
- `StageModelTests.gd:21` and `RealmModelTests.gd:20`: `MockConfigService` with `get_realms` only. It has no `get_balance`, so `stages_cfg` is `{}` in these two suites (`StageModelTests.gd:47`, `RealmModelTests.gd:54`). They do not reach the generator with the real `stages_cfg` (B0b).
- `SkillLoadoutTests.gd:29`: `FakeConfigService` with `get_balance`.
- `VowServiceTests.gd:12`: `_TestCtx`.
- `RealmService` and `RealmGenerator` read hazards through `stages_cfg.get("hazards", {})`, NOT through the typed `ConfigService.get_stage_hazards_cfg(config_service: ConfigService)`. The typed getter is for walk services that already take a typed `ConfigService`. This keeps the fakes above valid.
- `EncounterSetupService._init` takes untyped arguments (`core/combat/EncounterSetupService.gd:164`). `EconomyRewardTests.gd:518` and `:892` call `EncounterSetupService.new(flow_ctx)` with ONE argument. So B7 must work with a null `config_service`.

## 4. Backend keys and config

### 4.1 Config block `data.stages.hazards` (all PROPOSED DEFAULT)

`ConfigService.get_stage_hazards_cfg` reads it, beside `get_party_stance_cfg` (`ConfigService.gd:172`). Place the block under `data.stages`, where `RealmService.gd:128` already passes `stages_cfg`. The consumer is `RealmGenerator.generate` (`stages_cfg.get("hazards", {})`), and the walk services through the getter. B0 confirms both reads with a grep before the block is written.

| Key | Value |
|---|---|
| `counts.by_virtue` | Jeff-approved 2026-12-07 (D-64): courage 5-7, leadership 5-6, truth 4-6, forgiveness 4-5, compassion 4-5, generosity 3-5, acceptance 3-4, empathy 3-4, humility 2-4, wisdom 2-3. All ten starter virtues have an own entry. There is no default entry: a missing virtue places no hazards and logs an error. |
| `counts.prologue` | min 1, max 2 (Jeff-approved, D-64). Used when the realm id is `realm.prologue`, whatever the starter virtue is. |
| `counts.realm_bonus_every` | 2 (Jeff approved, D-65): +1 hazard per 2 completed realms, added after the range draw. A re-run realm does not count itself. The prologue does not count as a completed realm. Bonus slots form their own patches after the base patches, so the bonus only appends (Jeff chose, 2026-12-07; D-72). Replaces the old stage-index bump (`stage_bump_every`, `bump_cap_over_max`, removed). No cap. |
| `type_weights` | unstable 40, binding 35, burning 25. SUPERSEDED for the ten realm virtues by D-80: it is now the fallback (missing virtue) and the prologue weights. |
| `type_weights_by_virtue` | D-80 (Jeff, 2026-12-08): ten rows, each sums to 100, floor 10. See `decisions.md` D-80 for the numbers. Read by `StageHazardPlacement.type_weights(cfg, virtue, is_prologue)`. |
| `counts.area_reference_cells` / `area_scale_max` | 250 / 3.0 (Jeff-set, D-72): the base count scales with the host region area; not in the prologue |
| `placement.min_from_entry` / `min_from_situation` / `min_between_same` / `min_between_other` | 4 / 2 / 1 / 2 (D-71) |
| `placement.depth_band_split` / `depth_band_weights` | [0.333, 0.667] / near 15, mid 35, deep 50 (PROPOSED, D-72). Replaces the D-70 crossing, fork quota, pair and approach band keys. |
| `placement.patch_size_weights` / `cut_chance` | sizes 1: 60, 2: 20, 3: 12, 4: 8 / 0.10 (PROPOSED, D-72) |
| `placement.cover_max_share` | SUPERSEDED: removed by D-71; D-72/D-73 have no cover cap. Was: 0.18 of host cells (footprint cover; PROPOSED, D-66; measured with probe P-A, tuned at B9) |
| `conceal` | SUPERSEDED by D-74: unstable 0.80, binding 0.65, burning 0.45 (Set B, PROPOSED). Was: unstable 0.25, binding 0.20, burning 0.10 |
| `look` | SUPERSEDED by D-74: `base` and `willingness_weight` removed; A = party_attention x (1 + `perception_buff` x stop_willingness); `perception_buff` 2.0 (PROPOSED), `max_notice_share` 0.80 (Jeff-set), `distance_step` 0.15, `jitter` 0.25 (Set B, PROPOSED). Was: `base` 0.10, `distance_step` 0.10, `jitter` 0.04, `willingness_weight` 0.25. Kept: `party_max_weight` 0.7, `party_mean_weight` 0.3, `attention` (observe 0.45, stat 0.35, lean 0.20), `stat` (int 0.6, agi 0.4, offset 10, span 30) |
| `stamp.radius` / `stamp.peak` | 1 / unstable 0.85, binding 0.70, burning 1.00 (ring cell is half, by the existing `_stamp` formula). The ring is invisible: it is not drawn (D-18). |
| `bridge_exposure` | 0.35 |
| `stop.pause_trigger` | 0.08 (D-15) |
| `effects` | unstable fear +3 morale -2; binding fear +1 morale -4; burning fear +5 morale -2; `fear_log_threshold` 80 (D-51, accepted; B9 tunes). Burning also has `hp_share` 0.05 (D-47, D-48; PROPOSED DEFAULT): the share of `max_hp` added to the stage damage counter. Config path `data.stages.hazards.effects.burning.hp_share`. Consumer: `StageHazardService.trigger_entry` through `ConfigService.get_stage_hazards_cfg` (new at B1). Unstable and binding have no `hp_share`. |
| `translate.window_radius` / `translate.cell_scale` | REMOVED by D-78 (key deleted from balance.json). Was 7 / 1. A radius of 0 turns translation off (D-16). |
| `retry` cap | A cap on placement re-picks. Value PROPOSED at B1 and measured by `max_map_size_runtime`. |

**Floor variant weights (D-36, D-40; decided).** They are a visual tunable, not a hazard rule. They go in the `data.stages` `presentation` block (`data/balance.json:3315`), read through `ConfigService.get_stage_presentation_cfg` (`core/config/ConfigService.gd:192`).

| Key | Value |
|---|---|
| `presentation.floor_variant_weights` | base 55, variation 1 15, variation 2 15, variation 3 15 (percent; sum 100). Home decided in D-40. |

Rule: the UI picks the floor tile of a cell with one fixed integer hash of `(col, row)` mapped to these weights. It is visual only. It draws no RNG value and adds no seed stream. The same cell always gets the same tile. The `presentation` block is in the snapshot (`StageExploreSnapshotBuilder.gd:451`), so adding this key moves `snapshot_fingerprint/stage_explore` at the step that adds it (U1; cause: a new `presentation` token, D-40). That move is separate from the B6 move (section 10).

**Note (G-5, updated D-64).** Since D-64, `counts.by_virtue` holds all ten starter virtues, and `counts.prologue` (1-2) is used on `realm.prologue` by realm id, not by virtue (`RealmGenerator` compares `realm_cfg["id"]` with `RealmService.PROLOGUE_REALM_ID`). `realm.01` (courage) and `realm.02` (wisdom) read their virtue range. The earlier text below is kept as the record of the starter-virtue check. The `counts.by_virtue` entries for truth, empathy and forgiveness are unreachable with shipped realm data: `data/realms.json` has only `realm.01` (courage) and `realm.02` (wisdom). They are dead config today. Keep them. `realm.prologue` has an empty `virtue` in config and takes the player's starter virtue at run time (`OpeningRealmService.gd:108-112`). The starter virtue CAN be truth, empathy or forgiveness (B0b, 2026-12-06: the 10 starter virtue keys are `acceptance`, `compassion`, `courage`, `empathy`, `forgiveness`, `generosity`, `humility`, `leadership`, `truth`, `wisdom`. They come from `get_vector_to_virtue`, `core/onboarding/OnboardingService.gd:179-185`, which reads `data.contact.virtue_vector_key` at `data/balance.json:3691-3702`. `build_fragment_options` is `OnboardingService.gd:129`; it sorts the virtues at `:138` and picks three at `:146-152`. The key is `empathy`, not `empathic`: "The Empathic One" is display text only (`OnboardingService.gd:44`). The run virtue is read at `core/onboarding/OpeningRealmService.gd:108-112` through `KeeperIntroService.get_selected_virtue` (`core/onboarding/KeeperIntroService.gd:112-114`); an empty result falls back to `courage`. The code allows a run to end with truth, empathy or forgiveness. ASSUMED: no seed was computed that proves a real run reaches one of them). So the `counts.by_virtue` entries for those three are reachable, but only on `realm.prologue` (1 stage). Every other virtue uses `counts.default`.

`placement.min_from_situation` is 2, so a slip of one cell cannot land on a situation cell. The `counts` caps and `cover_max_share` are the pool and caps.

### 4.2 New seed streams (append only)

Use `CampaignSeed.get_rng_from(realm_seed, path)`.

- `stage.%d.explore.hazard.count`
- `stage.%d.explore.hazard.%d.type`
- `stage.%d.explore.hazard.%d.pick`
- `stage.%d.explore.hazard.%d.pair` (RETIRED by D-72; never reuse. `.zone` is retired too)
- `stage.%d.explore.hazard.%d.patch`, `stage.%d.explore.hazard.%d.band.%d`, `stage.%d.explore.hazard.%d.grow.%d`, `stage.%d.explore.hazard.cut`, `stage.%d.explore.hazard.cut.%d` (D-72)
- `stage.%d.explore.hazard.%d.retry.%d`
- `stage.%d.explore.hazard.%d.look.%d` (used at B3; keyed by hazard index and distance)
- `stage.%d.explore.hazard.%d.slip.%d` (PROPOSED NAME; used at B5 for the unstable side pick, D-26; keyed by hazard index and Advance turn, so the pick is never re-rolled)

No existing stream is touched. The `sit` and `terrain` streams keep their paths. `EchoFactory` draw order is untouched (LESSONS: never reorder draws).

### 4.3 Design rules (placement, reveal, stop, effects, combat)

- **Placement.** SUPERSEDED in part by D-72 (Model A): the spacing, footprint, cover and fork rules in this bullet are replaced by `decisions.md` D-72. Once per stage after `_place_situations`. The count is a draw in the range of the realm's virtue (the prologue has its own range), plus 1 per 2 completed realms (table above; a re-run realm does not count itself, the prologue is not a completed realm). Types unstable 40, binding 35, burning 25. Rules: walkable, host region, no bridge, 4 from entry, 2 from situations, 4 from other hazards (3 for a pair), cover at most `cover_max_share` (0.18), a footprint-free path always exists from the entry to every situation, `walkable` never changes. ASSUMED A19 (not decided; Jeff or `sr-game-designer` confirms): hazard spacing uses the Chebyshev metric (`max(|dc|, |dr|)`, the same metric as the stamp in `StageExposureMap._stamp`), so footprint rings (radius 1) never overlap at spacing 3 or more. Fork rule: a hazard sits on the shortest path where a detour of 1..slack cells exists (quota `ceil(0.6 x count)`, at least 1). This makes Scout and Seek choose differently.
- **Reveal.** `attention_i = clamp01(0.45 observe + 0.35 stat + 0.20 lean)` where `lean` is the CALM lean (D-52: calm Echoes add more attention); `party_attention = 0.7 max + 0.3 mean`; `A = 0.10 + party_attention + 0.25 stop_willingness`; difficulty `D = conceal[type] + 0.10 (d-1)`; noticed if `A + jitter >= D`; jitter is +-0.04 keyed by hazard and distance, never re-rolled. Each step, each hidden hazard inside reach gets one look at the CURRENT distance (D-68). Scout (reach 3) gets up to 3 looks at one hazard: distances 3, 2, 1. Seek (reach 1) gets 1.
- **Stop (D-18).** The exposure ring is kept and is not drawn: radius 1, half value on the 8 neighbour cells. Kind `held_up` fires ONCE at the ring: before stepping on any cell with hazard exposure above 0 (a ring cell or the hazard cell), if steps this Advance are above 0, the guard key is unseen, and `exposure x (1 - tolerance) x stop_willingness >= 0.08` (D-15). The guard key is then written, so the party walks on through the ring and the hazard cell without a second stop.
- **Effects** (one Advance = one ledger, via `MovementHazardService`). Unstable: slip ONE cell SIDEWAYS (D-26; not outward, not forward), all remaining steps lost, fear +3 morale -2, stop `held_up`. Binding: ends the Advance, fear +1 morale -4, stop. Burning: once per Advance at entry, fear +5 morale -2, no stop, plus a health cost (D-47, D-48): 5 percent of each party member's `max_hp`, round up, at least 1, added to `explore_map.stage_damage`. Unstable and binding cost no health. The walk itself reads and writes no HP: `grep -n hp` on `StageExploreTurnService.gd` and `StagePartyStance.gd` returns no hit, and `read_echo` (`StagePartyStance.gd:16-28`) returns no HP key. Stage damage is a counter, not HP. `EchoActor.gd:56` sets `current_hp = max_hp` at combat spawn, and the next spawn applies the counter (B7b); a return to the Sanctum clears an unused counter (B7c, D-56). B0 confirms that a saved roster Echo holds no HP value.
- **Slip rule differs from combat (D-26).** On the stage the party slips sideways. In combat the resolver displaces the mover forward (outward from the hazard centre, or along the incoming edge), then to a ranked neighbour cell that still makes outward progress, with no RNG, and returns no cell on a mirror tie (`MovementHazardService.gd:312-383`, `_displacement_target`). The two rules differ on purpose. Do not unify them in this story.
- **Combat.** REMOVED by D-78. Was: The approach carries known hazards within 7 cells of the situation. The translator maps them 1:1 around the board centre and drops any out of bounds, not walkable, or on a fixture cell. Translated hazards act in combat like fixtures (D-16). Drawing them is COMBAT-004D (D-17).

## 5. Save shape

Under ANSWERS #88 there is no bridge, no migration and no new repair. A new save is the migration. Read code uses `.get(key, default)`.

| Key (in `explore_map`) | Type | Lifetime | Written by | Read by |
|---|---|---|---|---|
| `hidden_hazards` | Array of `{id, type, col, row}` | durable, locked with the stage | `StageHazardPlacement`, set once at generation | `StageHazardService` only |
| `known_hazards` | Array of `{id, type, col, row, triggered}`. `triggered` is a bool (D-39). | durable | `StageHazardService` (reveal writes `triggered: false`; `trigger_entry` sets `true`) | `StageExposureMap`, snapshot builder, approach writer |
| `stop_events_seen` | Dictionary `"cause:id" -> true` | durable per stage | the stop rule | the stop rule |
| `stage_damage` | Dictionary `echo_id -> int` (D-48) | durable until the next combat spawn erases that Echo's entry, or until the party returns to the Sanctum, which clears every counter (D-56, B7c). Not cleared at stage end. Copied by `_reset_session_state`. Never in a snapshot. | `StageHazardService` (burning, B5); `StageDamage` (erase at spawn B7b; clear on Sanctum return B7c) | `EncounterSetupService` spawn (B7b) |
| `hazard_beats` | Array of `{col, row, type, step_index, mode, echo_id}` | transient. Stays in `explore_map` until the NEXT Advance clears it (D-19). A non-Advance refresh still carries it. Not copied by `_reset_session_state`. | `StageHazardService` | snapshot builder |
| `last_stop.kind` | adds `"held_up"` | existing journey entry | `kind_for` | UI |
| `travel_why.hazard_note` | one of `noticed, missed, slipped, held, burned` or `""` | existing journey entry | written raw by B3 and B5; kept by `sanitise_why` only from B6 (slot added at B6) | UI |

- `id` is `haz.<index>` and is internal. The snapshot never carries it.
- `triggered` (D-39, Jeff, 2026-12-06) is set to `true` when the party steps on the hazard, whether the party had noticed it or missed it. A hazard that the party noticed and avoided stays `false`. It is never set back to `false`. It is stored in the known record, not in the beat, so a refresh, `_reset_session_state` (deep copy of `known_hazards`) and a save keep it. This is where D-35 ("stays tightened") is stored. Saves stay disposable (ANSWERS #88): an old save has no `triggered` key; read code uses `.get("triggered", false)`. The same flag is set for all three types. Only a binding hazard uses it in the UI now (D-42, decided).
- `hazard_beats.mode` is `noticed` or `missed` (D-53). Core decides; the screen only draws.
- `_reset_session_state` copies `hidden_hazards`, `known_hazards`, `stop_events_seen` and `stage_damage` (deep copy; whitelist `FlowStageExploreState.gd:99-123`). It does not copy `hazard_beats`. `stage_damage` must survive the reset: the reset rebuilds `explore_map` from a fixed list of keys and would drop the wound silently (D-48).
- Hazards are never inside `terrain` (D-04).

## 6. Backend steps (Phase B)

Start only after Gates 1 and 2. Each step is its own commit. After each step: compile check, filtered suites, then `qa-verifier`. Use `opus` only for draw order, a moved value that needs attribution, and combined-tree verification (CLAUDE.md).

Filtered command for every step (own `ECHOES_TEST_SAVE_DIR`; confirm a `Tests:` line comes back):

```
rm -rf /tmp/echoes-vnext-tests && /usr/bin/perl -e 'alarm shift; exec @ARGV' 200 /opt/homebrew/bin/godot --headless --quit --path <checkout> -- tests =<suite>[,<suite>]
```

After a new `class_name`, run `--import` first (400 s alarm). Register each new suite with one line in `ui/AppRoot.gd` (about lines 592-709; precedent `AppRoot.gd:650,654`) and one entry in `scripts/test-shard-map.sh`. Run `scripts/check-shard-map.sh` to prove the map is complete. The `ui/AppRoot.gd` lines are the only `ui/` edit in the backend steps (F13). Name them in the first report. CI runs the sharded suite per PR. Long runs are RUN REQUESTS run by the main chat.

### B0. Contracts, characterization, decisions record (no behaviour change)
- `mechanics-developer`, sonnet. Files: `decisions.md` (done in A3), characterization suite `hazard_char`.
- Confirm section 3. Output: the census list and the confirmed contract table.
- Tests, each labelled `# KNOWN DEFECT (STAGE-010 will change this):` — `known_hazards` is never written; exposure stamps an untyped hazard at the hostile radius; `KINDS.size() == 6`; `read_echo` keys; `encounter_approach` has no hazard key; `encounter_approach` is not cleared after a fight.
- Run: `=hazard_char`. QA: none (docs and characterization only).
- **B0 status: DONE (2026-12-06).** Suite `hazard_char` (`tests/StageHazardCharacterizationTests.gd`) has 7 tests. All 7 pass. It is registered in `ui/AppRoot.gd:727` and in `scripts/test-shard-map.sh` (shard12). The 7 tests:
  1. `hazard_char/generated_map_has_no_hazard_keys`
  2. `hazard_char/known_hazards_never_written_by_stage_walk`
  3. `hazard_char/exposure_stamps_untyped_hazard_at_hostile_radius`
  4. `hazard_char/stop_kinds_are_six_and_held_up_is_refused`
  5. `hazard_char/read_echo_exact_key_list`
  6. `hazard_char/encounter_approach_has_no_hazard_key_and_combat_sees_fixtures_only`
  7. `hazard_char/encounter_approach_not_cleared_after_a_fight`
  Mutation proof (B0): 3 of the 7 tests fail when `held_up` is added to `KINDS` or when `known_hazards` is added to the approach. The B0 findings are applied in this file; the log is at the end of section 16.

### B1. Config and placement (hazards exist, hidden, inert)
- New: `core/realms/StageHazardPlacement.gd`: pure, static, `place(width, height, walkable, bridge_tiles, entry, situations, hazard_cfg, realm_seed, stage_index, virtue, mode)` returns the Array. `mode` is `level` (was `fork` before D-72), `random` or `none`; it is internal, for the probe arms, not config. Candidates are sorted by (col, row) so Dictionary order never reaches the output.
- Changed: `RealmGenerator.gd` (`_generate_explore_map` gets the last parameter `hazard_cfg: Dictionary = {}`; calls placement after `_place_situations`; `generate` passes `stages_cfg.get("hazards", {})`), `StageExploreModel.make` (optional `hazards: Array = []`; sets `hidden_hazards`, `known_hazards: []`, `stop_events_seen: {}`), `FlowStageExploreState._reset_session_state` (whitelist change, section 5), `ConfigService.get_stage_hazards_cfg`, `data/balance.json` (block in 4.1), `ui/AppRoot.gd` and the shard map.
- SUPERSEDED by D-72/D-73 (Model A patches, guarantee G1, rare cut hazard; see `decisions.md`). Was: Fork rule: take the shortest path P to each situation. Candidate cells are on P. Compute the safe length with the 3x3 footprint blocked. A cell is a fork if `1 <= extra <= slack`, where slack = `max(2, ceil(0.25 x plain length))` (the `slack` config at `balance.json:1822`).
- SUPERSEDED by D-72/D-73: G1 blocks hazard cells only, not a footprint. Was: Safe-route guarantee: `MovementPathService.shortest_path` with the footprint cells as `occupancy` (confirm it blocks cells: `MovementPathService.gd:16-24`). If no footprint-free path exists, re-pick.
- Tests, suite `hazard_place`: `deterministic_same_seed`; `streams_append_only` (existing situation positions and terrain of a fixed seed are byte-equal with and without hazards); `count_by_virtue` (ten virtues and the prologue), `count_realm_bonus`, `count_range_missing_reported`, `config_has_every_virtue_and_prologue`, `type_weights_follow_seed`; `on_walkable_host_region` (every hazard lies on a walkable cell inside a host region; E2); `never_on_bridge`; `min_distances` (entry, situation, between, pair); `safe_route_to_every_situation`; the D-72 patch, cut and G1 tests (the old fork tests are removed); `walkable_unchanged`, `cover_le_max_share`; `max_map_size_runtime` (82 x 77; report the time, do not assert a wall clock); `reachability_100pct_over_N_seeds` (`realm.prologue`, `realm.01`, `realm.02`, fixed seed list); `none_when_cfg_absent`; `locked_after_entry`; `bridge_cells_subset_of_walkable` (PROPOSED name; `bridge_tile_cell_set` is a subset of `walkable_set`; today only the docstring at `StageTerrain.gd:797` says it, and no code checks it. B0b: `bridge_cell_set` (`StageTerrain.gd:775-790`) is a subset of `walkable_set` (`:670-766`) for generated terrain, because both use the same bridge-rect loop (`:712-724`). Condition: when `plateaus` is empty, `walkable_set` returns the full bounds rectangle early (`:676-690`) and ignores bridges, so the claim can fail for a bridge outside the bounds. Generated terrain always has plateaus, so the test uses generated terrain), `hidden_hazards_survive_reset_state` (PROPOSED name; add only if no equivalent test exists; `_reset_session_state`, `core/state/flow/states/venture/FlowStageExploreState.gd:99-123`, rebuilds `explore_map` from a fixed key list on every entry, so `hidden_hazards` is erased before any walk unless B1 adds it to the whitelist; `hazard_guard/session_reset_keeps_lists_and_clears_beats` may already cover it, B1 checks). `count_by_virtue` covers the starter virtues truth, empathy and forgiveness on `realm.prologue` (section 4.1 note). Suite `hazard_guard`: `session_reset_keeps_lists_and_clears_beats`.
- Moved values: none expected. Prove it: the existing `stage`, `realm`, `terrain`, `snapshot_fingerprint` suites stay green with the old hash. Do not assume it (F-5). The suites most likely to move at B1 through generated data are the 26 suites that reach `RealmGenerator.generate` with the real `stages_cfg` (list in section 10; LOWER BOUND, helper nesting was not followed further). B1 must run all 26 suites or find them with its own grep. The real `stages_cfg` path: `RealmService.gd:81-85` reads `data.stages` when `ctx.config_service.has_method("get_balance")`; `RealmService.gd:128` passes it to `RealmGenerator.generate`. `EconomyCharacterizationTests` also calls `RealmGenerator.generate` with the real `stages_cfg` (`:1051`). A direct `RealmGenerator.generate` caller that passes no `stages_cfg` gets no hazards (F-9). Fingerprint suites (B0b): `FlowFingerprintTests` does NOT hash the stage map (`_save_fingerprint`, `tests/FlowFingerprintTests.gd:397-415`, hashes `economy.ase`, `economy.ekwan` and the party only). `FlowSnapshotFingerprintTests` DOES: the `flow.stage_explore` hash (`_fingerprint_projection`, `tests/FlowSnapshotFingerprintTests.gd:202-217`) covers the whole `snap.data`, which has `terrain` and `explored_cells` from a generated `realm.01` map. So B1 must draw hazards from NEW seed streams only, and `terrain` stays byte-equal. A new key in the persisted `explore_map` moves the hash only if the snapshot builder projects it; the builder carries named fields. B1 confirms this. ASSUMED: it does not project `hidden_hazards`; unverified.
- Duck-typed fakes rule (LESSONS #35). `RealmService` and `RealmGenerator` read hazards through `stages_cfg.get("hazards", {})`, NOT through the typed `ConfigService.get_stage_hazards_cfg(config_service: ConfigService)`; that getter serves the walk services only. Fakes that must keep working: `StageModelTests.gd:21` and `RealmModelTests.gd:20` (`MockConfigService`, `get_realms` only), `SkillLoadoutTests.gd:29` (`FakeConfigService`, `get_balance`), `VowServiceTests.gd:12` (`_TestCtx`).
- Filters: `=hazard_place,hazard_guard,stage,realm,terrain,snapshot_fingerprint`.
- QA gate: `qa-verifier`, opus (draw order). Mutations: M1 swap two stream paths, M2 remove the safe-route check, M3 allow a bridge cell, M4 skip the `sorted` step.
- Then RUN REQUEST P-A (section 7). Tune counts and quota by config only.

### B1c. Per-realm hazard type frequency (D-80, Jeff 2026-12-08; stage hazards only, combat untouched, D-78)
- Config: `data.stages.hazards.type_weights_by_virtue`, ten rows (numbers in `decisions.md` D-80). `type_weights` stays as the fallback and the prologue weights.
- Code: `StageHazardPlacement.type_weights(cfg, virtue, is_prologue)`, read once where `place` reads the weights. `_draw_type`, its call sites and the `.type` stream path do not change.
- Tests, suite `hazard_place`: `type_weights_by_virtue_follow_seed`, `type_weights_every_virtue_present`, `type_weights_missing_virtue_falls_back`, `type_weights_prologue_uses_global`, `type_draw_count_unchanged`, `type_floor_all_types_reachable`. Changed: `streams_named_as_planned` and `type_weights_follow_seed` read the courage row.
- Census: `tools/StageHazardGeometryCensus.gd` compares type share to the weights of each stage's virtue.

### B2. Exposure map: typed hazard stamp and bridge baseline
- `StageExposureMap.gd`: remove the untyped placeholder loop at `:35-37`. Add `hazard_exposure(explore_map, hazard_cfg)` (known hazards only, radius `stamp.radius`, per-type peak, the existing `_stamp` formula). Add `bridge_exposure(explore_map, hazard_cfg)` (value `bridge_exposure` on every `bridge_tile_cell_set` cell).
- `StageExploreTurnService.gd`: the price map is the `max`-merge of `build` (hostile), `hazard_exposure` and `bridge_exposure`. The pause map (`pause_exposure`, `:343`) stays hostile only. The route price scale is untouched (`to_terrain_costs`, `price_scale` 4).
- The DIRECTIVE-002 seam changes in exactly two ways: (1) the placeholder stamp "known hazard at hostile radius 2, peak 1.0" becomes a typed stamp from hazard config; (2) bridges become exposure sources with baseline 0.35 in the PRICE map only. Calm Seek on a bridge cell: `0.35 x 0.2 x 4 = 0.28`, rounds to +0, cost 1. Scout: `0.35 x 0.7 x 4 = 0.98`, rounds to +1, cost 2. The existing 0.25 pause trigger never sees bridges.
- Header comment of `StageExposureMap.gd` and the comment at `StageExploreTurnService.gd:241` become true or are deleted.
- Tests, suite `hazard_exposure`: `typed_stamp_per_type`, `ring_is_half`; `known_only_hidden_never_counts`; `bridge_baseline_price_only`, `bridge_not_in_pause_map`; `price_scale_unchanged`, `costs_int_ge_1`; `legacy_untyped_hazard_skipped`.
- `movement/stage_party/exposure_known_hazard_seam_counts` is inverted: an untyped `{col,row}` entry is skipped, a typed entry counts. Say so in the commit (inversion of a recorded KNOWN DEFECT).
- Moved values: the bridge baseline changes Scout routes over bridges. First step that can move walk tests. Run the census suites and record each moved test with the cause "bridge baseline".
- Filters: `=hazard_exposure,movement,seam,directive_char`, plus the suite of `core/realms/StageCounterfactualService.gd`, which also uses `StageExposureMap` (`:13`; F-12). Find its suites with `grep -rln StageCounterfactual tests` (B0: `StagePartyMovementTests.gd`, `TraversalModelTests.gd`). QA: sonnet. Try to break: bridge in the pause map; untyped hazard counts; price scale change.

### B3. Reveal: perception look, known list, beats
- New: `core/movement/StageHazardPerception.gd`: pure `look(hazard, distance, party, directive_look, cfg, realm_seed, stage_index)` returns `{noticed, named_echo_id}`. New: `core/realms/StageHazardService.gd`: the ONLY reader of `hidden_hazards`. It holds `reveal_step`, `trigger_entry` (B5), `translate_source` (B7 reads `known_hazards`, not hidden).
- Formula: section 4.3. `stat_i = clamp01((0.6*int + 0.4*agi - 10) / 30)`. `observe_i = StopShortService.cause_strength("identity","observe", {calling_family, dominant_vector, judgment}, data.actor.stop_short)["strength"]` (F9: no extraction needed). `lean_i` = the CALM lean of the Echo (D-52: calm Echoes add more attention; a shaken party notices fewer hazards and stops more for the hazards it knows). The helper is DECIDED (D-60): a new `EmotionStatusLean.calm(lean_value) = clampf(1.0 - afraid(lean_value), 0.0, 1.0)`, added after `bold` (`core/emotion/EmotionStatusLean.gd:46-47`; `afraid` is `:42-43`, `maxf(0.0, -lean_value)`). It reads the band lean from `band_lean` (`data/balance.json:1766-1768`) and gives: hollow 0.00; fraying 0.05; strained 0.10; pressed 0.25; burdened 0.45; hesitant 0.75; uncertain 0.90; grounded, whole and radiant 1.00. Weight 0.20 in `attention_i`, so hollow adds 0.000 and grounded adds 0.200. Composure softening is NOT applied (ASSUMED; `afraid` is also read raw) Jitter is uniform +-0.04 from the stream `…hazard.%d.look.%d`. The same inputs give the same jitter, so a look is never re-rolled.
- Echo list: `read_party_echoes()` (the stance read, already done at `StageExploreTurnService.gd:188-190`) joined by id with `SanctumService.get_party_actors_static` for `dominant_vector` and `stats`. No change to `read_echo`. Named Echo = argmax attention (tie: lowest id). `precise_intel_bias` is NOT used.
- Wiring: inside the step loop, after `lift_fog_at_cell` (`:358`). Each step, look at each hidden hazard inside the party's reach (the Directive `reveal_radius`, Chebyshev) at the CURRENT distance `d` from the entered cell (D-68, Jeff's option B). A missed hazard is looked at again on the next step at its new distance. The jitter key holds hazard index and distance, so a repeat look at the same distance gives the same result; nothing is stored for a miss. Hazards already known are skipped. A newly noticed hazard is copied to `known_hazards` with `triggered: false` (D-39); `hidden_hazards` stays whole, so B5 must skip a hidden hazard whose id is already known. It writes a beat `{mode:"noticed", step_index}`, and the price map is rebuilt only then. `step_index` 0 is the origin look: the party looks from the start cell at `:234` before the first step. `hazard_beats` resets to `[]` at the top of every Advance.
- Tests, suite `hazard_reveal`: `look_pure_same_inputs_same_result`, `jitter_never_rerolled`; `distance_raises_difficulty`, `type_conceal_order`; `sight_echo_adds`, `skeptic_vector_adds`; `stat_int_agi_adds`, `calm_echo_adds_more_attention_than_afraid_echo` (D-52), `calm_helper_is_one_minus_afraid` (D-60: calm equals `1 - afraid` for every `band_lean` value and for -1.0, -0.5, 0.0 and 0.7; hollow gives 0 and grounded, whole and radiant give 1); `scout_radius3_vs_seek_radius1_looks`; `known_list_written_sorted_no_dup`, `known_triggered_false_on_notice` (a hazard that is noticed and not stepped on stays `triggered: false`); `beat_step_index_0_origin_lift`; `named_echo_is_argmax`; `reprice_only_when_new`; `hidden_never_in_known_until_noticed`; `precise_intel_bias_not_used`; `with_without_hazard_bc_equal` (same map, hazards present but off the route or never noticed, equal path, stop kind and why for N Advances).
- Moved values: walks that meet a noticed hazard change (price). Attribute with `counts = 0`. Run the census suites again.
- Filters: `=hazard_reveal,hazard_exposure,hazard_place,movement,seam,fingerprint_seek`, plus the `StageCounterfactualService` suites (`grep -rln StageCounterfactual tests`; F-12). `fingerprint_seek` is long (about 344 s in the 2026-10-18 record): the main chat runs it. It runs combat, not a stage walk (F-5).
- QA: sonnet; opus if values move and need attribution. Try to break: re-roll the jitter; let `hidden_hazards` into the price map; a look that uses `precise_intel_bias`; a look without a Sight bonus.

### B4. Stop rule `held_up`
- `StageStopPolicy.gd`: `KINDS` gets a seventh entry `held_up`. B4 does NOT change `WHY_SLOTS` or `sanitise_why`: the snapshot `travel_why` must stay as it is until B6, so the fingerprint moves once (section 10). Until B6 the notes written by B3 and B5 live only in the raw `explore_map.travel_why.hazard_note`, and `sanitise_why` drops them (it loops over `WHY_SLOTS` only, `StageStopPolicy.gd:74-77`). B4 tests read the raw dict. New static `hazard_stop(hazard_exposure, tolerance, stop_willingness, trigger)` that calls the existing `exposure_pause` with the hazard trigger (one formula, no second resolver).
- `StageExploreTurnService.gd`: after the exposure pause check (`:343`), before stepping on a cell with `hazard_exposure > 0` (a ring cell or the hazard cell; D-18) when `steps > 0`, guard key `terrain:<hazard id>` unseen in `stop_events_seen`, and `hazard_stop(...)` true (for a ring cell the id is the known hazard with the highest stamp on that cell; a tie goes to the lowest id; `StageExposureMap._stamp`, `:58-70`, keeps no source hazard id, so this owner needs its own helper, B0): set `reveal_kind = "held_up"`, `final_reason = "interrupted"`, `cause = "terrain"`, write the guard key, break. `kind_for` already lets `revealed_kind` win. `held_up` is not gated by a Directive id (`reveal_stop_kinds` is not consulted). No Directive id literal anywhere (ANSWERS #81). The pause-cap assert at `:385-386` counts only `paused_to_read`; a stop ends the Advance, so the cap is moot. A test states it.
- Pause value table. Columns 3-5 apply to the HAZARD cell (full stamp value). The last row applies to a RING cell (half value). Values are `(1-tolerance) x stop_willingness x exposure`. The stop fires at the first exposed cell on the path where the value reaches the trigger. For a shaken Seek party the ring value (0.047-0.067) is below 0.08, so the stop falls at the hazard cell (0.094-0.134). Scout calm reaches the trigger at the ring cell (0.17-0.25), so it stops at the ring.

| Party | (1-tol) x sw | unstable 0.85 | binding 0.70 | burning 1.00 | trigger 0.12 | trigger 0.08 (D-15) |
|---|---|---|---|---|---|---|
| Scout calm | 0.7 x 0.7 = 0.49 | 0.417 | 0.343 | 0.490 | all stop | all stop |
| Seek calm | 0.2 x 0.3 = 0.06 | 0.051 | 0.042 | 0.060 | never | never |
| Seek fully shaken | 0.32 x 0.42 = 0.134 | 0.114 | 0.094 | 0.134 | burning only | all stop |
| Seek fully shaken, RING cell (half value) | 0.134 x 0.5 | 0.057 | 0.047 | 0.067 | never | never |

  Dials: `data.stages.party_stance` Seek tolerance 0.8, stop_willingness 0.3, bound 0.12.

  **Worked example (D-28).** A straight walk toward one hazard on cell 14. The ring cell is 13. The hazard cell is 14.
  - Scout calm: the ring value (0.17-0.25) reaches 0.08. The party stops BEFORE the ring cell, on cell 12, two cells before the hazard.
  - Seek calm: never stops. It goes around.
  - Seek fully shaken: the ring value (0.047-0.067) is below 0.08, so the party passes the ring and stands on cell 13. The hazard value (0.094-0.134) reaches 0.08, so it stops one cell before the hazard cell.
  - In every case the stop fires ONCE. The guard key is written, and the next Advance walks on through the ring and the hazard cell.
  - The two postures stop on different cells, so the player sees a difference.
- Tests, suite `hazard_stop` (H1-H4 and N1-N2 are the author's definitions, A7; each has a real name now): H1 `scout_calm_stops_before_known_hazard`; H2 = N1 `calm_seek_never_stops`; H3 `seek_shaken_stops_each_type` (passes only with trigger 0.08, or for burning with 0.12); H4 `shaken_seek_differs_from_calm` (on at least one fixed board); N2 `sight_party_calm_seek_no_stop` (a Sight-Calling party does not stop a calm Seek party (stop uses the dials, not the look)); `guard_once`, `stop_fires_once_at_ring_then_walks_on` (D-18), `scout_stops_before_ring_shaken_seek_at_hazard_cell` (D-28: on one fixed straight board, calm Scout stops on cell 12, fully shaken Seek passes the ring and stops on cell 13, and neither stops again); `no_stop_on_first_step`; `kind_held_up_cause_terrain`; `not_gated_by_directive`; `stop_kinds_not_in_shared_contract_seven`; `saved_last_stop_valid_with_held_up`.
- Changed existing tests: `seam/stop_kinds_not_in_shared_contract` (`Stage004SeamTests.gd:4102-4106`): 6 becomes 7, and `held_up` joins the "must not leak into `MovementResult.STOP_REASONS`" loop. The `stage_stop_ui` tests iterate `StopGlyphs.KINDS`, not `StageStopPolicy.KINDS`, so they stay until U5.
- Filters: `=hazard_stop,seam,hazard_exposure,stage_stop_ui,save_integrity`. QA: sonnet. Try to break: remove the guard key (stop repeats); stop on step 1; a Directive-id literal; `held_up` leaks into `MovementResult.STOP_REASONS`.

### B4b. Temporary test commands (Jeff said YES, 2026-12-07)
**TEMPORARY: remove before the story closes.** Both commands are dev only and add no player action. The core side is built: `FlowRuntime.dispatch` routes `debug.hazard.reveal` and `debug.hazard.place` to `DebugController.handle_hazard_reveal` and `handle_hazard_place`. `StageHazardService.debug_list`, `debug_reveal_all` and `debug_place` are the only readers and writers of `hidden_hazards`, so the rule "only StageHazardService reads hidden" stays true. `flow_transaction/dispatch_action_count_is_95` now expects 97 (cause: V2-STAGE-010 B4b temporary debug commands; remove with them). The test name keeps "95" so the test id does not move.
- Console syntax (F1; the console parser in `ui/AppRoot.gd` must be added by the UI role, step B4b-UI):
  - `hazard reveal`: logs one row per placed hazard of the selected stage: id, type, col, row, known or hidden, triggered.
  - `hazard reveal all`: also copies every hidden hazard into `known_hazards` (triggered false), then re-enters the stage screen so the tiles show.
  - `hazard place <unstable|binding|burning> <col> <row>`: adds a hidden hazard at that cell with the next free id (`haz.N`). Refused when the type is unknown, the cell is not walkable, or the cell already holds a hazard.
- Action payloads: `{ "type": "debug.hazard.reveal", "all": bool }` and `{ "type": "debug.hazard.place", "hazard_type": String, "col": int, "row": int }`.
- Log lines: `debug.hazard.reveal` (data `rows`, `added`), `debug.hazard.place` (data `id`), `debug.hazard.place.denied` and `debug.hazard.reveal.denied` (data `reason`: `no_active_stage`, `unknown_type`, `cell_not_walkable`, `cell_already_has_hazard`, `col_row_not_integer`).
- A placed hazard stays hidden. Walk near it, or run `hazard reveal all`, to see it.
- Remove: the two `match` labels in `FlowRuntime`, `handle_hazard_*` in `DebugController`, `debug_*` in `StageHazardService`, the two tests in `StageHazardRevealTests`, the console parser, and set `EXPECTED_ACTION_COUNT` back to 95.

### B5. Effects when stepped on
- `StageHazardService.trigger_entry(...)`, called from the step loop when the entered cell holds a hidden or known hazard.
- Fact helper (G-7): one small pure static, `StageHazardService.to_fact(stage_hazard)`. It turns a stage hazard `{id, type, col, row}` into a `MovementKnownHazardFact` `{id, position{col,row}, hazard_type}` by calling `MovementKnownHazardFact.build("stage." + id, {"col": col, "row": row}, type)` (`MovementKnownHazardFact.gd:16`). `validate` needs exactly `id`, `position` and `hazard_type` (`:8`), so the stage keys `type`, `col` and `row` must not leak through. B7 reuses the helper: the translator replaces `col` and `row` with the translated cell, then calls `to_fact`.
- Resolver (Binding only; Unstable uses the stage helper below): `MovementHazardService.resolve_cell_entry` with `immune_to_displacement=false` (D-50; `design.md:47`). Pass a fresh `new_ledger()` per Advance, `walkable`, `bounds`, `occupied={}`, `from_cell`, and config `data.combat.movement.hazards`.
- Unstable (D-26): the party slips ONE cell SIDEWAYS. Walk direction = the step vector `entered_cell - from_cell`. The two side cells are the entered cell plus the step vector rotated by 90 degrees each way: `(-dr, dc)` and `(dr, -dc)`. Steps are 8-direction (`StageTerrain.is_legal_edge`, `StageTerrain.gd:848-870`), so for a diagonal step the two side cells are diagonal (ASSUMED; B0 confirms). A side cell is legal when `StageTerrain.is_legal_edge(entered_cell, side, walkable, bounds)` holds and the cell is not occupied.
  - Two legal side cells: a seeded pick from the stream `stage.%d.explore.hazard.%d.slip.%d` (section 4.2). One draw, keyed by hazard index and Advance turn, so it is never re-rolled. Sort the two cells by (col, row) before the draw so Dictionary order never reaches the result.
  - One legal side cell: go there. No draw is needed (B0 decides whether the draw is still taken, so the stream stays aligned).
  - No legal side cell: the party holds. No damage (D-49). Note `held`. Stop `held_up`. Fear and morale effects still apply (D-51).
  - After a slip: the party position becomes the slip cell. The traveled path gets the slip cell appended. All remaining steps are lost and the Advance stops. Stop `held_up`, `hazard_note` `slipped`. `stepped` (for `build_result` and `confirm_walk`) does not include the slip cell. B0 result (F-3): `StagePartyMovementAdapter.build_result` (`core/movement/StagePartyMovementAdapter.gd:547`; production call `StageExploreTurnService.gd:390`, `events = []`) accepts a path without the slip cell. `final_destination` is the last path cell, so after a slip `last_result.final_destination` differs from `party_pos`; nothing cross-checks the two (F-11). The stop reason must be one of the 11 `MovementResult.STOP_REASONS`. `held_up` is not one, so B5 passes `interrupted` (as B4 does). Refined by D-76: the slip cell fires its own hazard once; a chained unstable does not slip again.
  - This differs from the combat rule (outward or forward first, then a ranked neighbour, no RNG; section 4.3). The slip must never land on a situation cell; `min_from_situation` 2 keeps it so.
  - **Finding on `MovementHazardService.resolve_cell_entry` (`MovementHazardService.gd:107`).** It cannot pick a sideways cell. Its private `_displacement_target` (`:312`) takes the direction outward from the hazard centre, or the incoming edge for a single-cell hazard, tries the straight cell, then ranks alternatives that make outward progress (`dot > 0`), and returns `{}` on a mirror tie. It uses no RNG, has no side parameter and never picks a cell with `dot <= 0`. A sideways cell has `dot = 0` relative to the incoming edge, so the resolver never returns one. The stage therefore needs its OWN pure static helper, for example `StageHazardService.slip_side_cell(entered_cell, from_cell, walkable, bounds, occupied, rng)`. Binding and Burning keep using the resolver. For unstable the stage must not call `resolve_cell_entry`, or must pass `immune_to_displacement = true`, which emits a misleading `hazard.unstable.resisted` event. The helper writes the same ledger key `triggered.unstable` so the once-per-Advance rule holds. `hazard_guard/single_resolver_grep` (B8) must allow the helper as the one stage unstable path. The mechanics developer and `sr-game-designer` confirm this shape at B0; no code is written here.
- Binding: the Advance ends on the cell. Stop `held_up`, note `held`.
- Burning (D-47): call `resolve_end_activation` AT ENTRY with the entry cell, once per Advance by the ledger. No stop. Note `burned`. Detect the trigger by the `hazard.burning.end` event in `events` (`MovementHazardService.gd:234`), not by `damage > 0`. The resolver `damage` (`end_activation_damage`, `MovementHazardService.gd:231`; config `data/balance.json:1813`) is IGNORED on the stage. On the trigger, add stage damage (next bullet).
- Stage damage (D-48): for each ACTIVE party Echo, `loss = max(1, ceil(max_hp x hp_share))` with a float-safe ceil (B0 checks it). `hp_share` comes from `data.stages.hazards.effects.burning.hp_share` (0.05, PROPOSED DEFAULT) through `ConfigService.get_stage_hazards_cfg`. Add `loss` to `explore_map.stage_damage[echo_id]`. The stored value never goes above `max_hp - 1`; if `max_hp` is 1 or less, add 0 (A17, DECIDED in D-57). Burning never kills. `max_hp` comes from the party actor view (`SanctumService.get_party_actors_static`, key `stats.max_hp`; B0 confirms). The Echo id stays inside `core/` and no snapshot key carries the counter. Unstable and binding add NO stage damage. `StageHazardService` is the one writer. A party member who joins later has no counter until a burn adds one.
- `triggered` (D-39): `trigger_entry` sets `triggered: true` on the hazard record of every hazard the party steps on, for all three types. A known hazard (noticed earlier) is updated in place. A missed hazard enters `known_hazards` with `triggered: true`. Once `true`, it never returns to `false`. A hazard that the party noticed and walked around is never touched. It stays `false`.
- Missed hazard (not known when entered): the effect applies, the hazard becomes known (with `triggered: true`), one beat `{mode:"missed"}`. `hazard_note` is the effect note (`slipped`, `held`, `burned`); the beat carries `mode` (D-53, D-54). The why card shows the effect line only; the beat, not the note, says "missed".
- Emotion: `EmotionService.apply_fear_delta` and `apply_morale_delta` on active party roster Echoes. Pattern: `SituationEngagementService.gd:262-299`. Values from `effects` (D-51). Emotion is separate from the health cost; HP is never written on the stage (the counter is applied at combat spawn, B7b). Cause `stage.hazard.<type>`.
- No new dispatch action. All of it happens inside `stage.advance_turn`. The stance for the rest of the Advance is not re-read (intended).
- Check done by the author: `tests/MovementHazardTests.gd` (lines 90-380) calls the resolvers with explicit arguments and does not count callers, so a new caller breaks none of them. Not run.
- Tests, suite `hazard_effect`: `unstable_slip_sideways` (the slip cell is one of the two side cells of the walk direction, never forward or back; all remaining steps are lost; the Advance stops with `held_up` and note `slipped`), `slip_side_seeded_same_inputs_same_result` (same seed, hazard and turn give the same side; D-26), `slip_one_legal_side` (the party goes to the only legal side), `slip_no_legal_side_held` (no legal side: held, no damage, note `held`), `unstable_no_legal_cell_held`, `unstable_lost_steps`; `binding_ends_advance`, `burning_once_per_advance_via_ledger`, `burning_no_stop`; `burning_adds_stage_damage_five_percent_min_one` (max_hp 100 adds 5; max_hp 10 adds 1 not 0.5; max_hp 41 adds 3; every party Echo gets its own share; the stored value never exceeds `max_hp - 1`), `burning_once_per_advance` (two burning cells in one Advance add one share, not two; the next Advance adds again), `unstable_binding_add_no_stage_damage` (a slip, a hold and a binding catch leave `stage_damage` empty), `stage_damage_survives_reset_and_save` (the counter stays through `_reset_session_state` and a save and load); `emotion_through_service_not_direct_write`, `emotion_values_from_config` (use an Echo WITHOUT the `resist_fear` trait: `EmotionService.apply_fear_delta` applies `resist_fear` and the expression band, so a burn's fear can be lower than the config value for an Echo with that trait, F-10); `missed_becomes_known_and_beats`, `ledger_fresh_per_advance`, `step_on_sets_triggered` (noticed-then-stepped and missed hazards both end `true`; a noticed-and-avoided hazard stays `false`); `slip_never_on_situation_cell`; `no_dispatch_action_added` (reads the action count guard). Suite `hazard_guard`: `single_resolver_grep`.
- New seed stream: the slip side pick is one appended stream. No existing stream or draw order moves. `hazard_place/streams_append_only` is extended to include it.
- Moved values: any walk that steps on a hazard. Attribute by `counts = 0`.
- Filters: `=hazard_effect,hazard_stop,movement,emotion,flow_transaction`. QA: sonnet; opus for the attribution if values move. Try to break: burning twice (the counter must add once); a counter written by unstable or binding; a counter above `max_hp - 1`; a counter dropped by `_reset_session_state`; unstable slip onto a situation; a slip that goes forward or back; a re-rolled side pick; emotion written directly; a second resolver.

### B6. Snapshot and the contract record
- `StageExploreSnapshotBuilder.gd`: `data.known_hazards` (flat Array of `{type, col, row, triggered}`, sorted by (col, row), no `id`; `triggered` is a bool, D-39); `data.hazard_beats` (Array of `{col, row, type, step_index, mode, echo_id}`); `data.stop.kind` may be `held_up`; `data.travel_why.hazard_note` is new (always present, `""` when empty). Both arrays are always present, even empty. `hazard_beats` stays in `explore_map` until the NEXT Advance clears it (D-19), so a non-Advance refresh still carries it; the UI plays each beat set once per `turn_count`. Known hazards are a subset of `explored_cells` (core test). No new `snapshot.actions` slot: actions stay slot-keyed.
- `snapshot-contract.md` was FROZEN at Gate 1 (2026-12-06). D-30 and D-39 (Jeff) each reopened it for one key (`echo_id`, `triggered`). B6 builds it as written there; a further change needs Jeff.
- Tests, suite `hazard_snap`: `stage_damage_never_in_snapshot` (D-48: no snapshot key, no id and no number of the counter in any stage snapshot JSON), `known_flat_no_id_sorted`, `known_subset_of_explored`, `known_triggered_flag` (every entry has a bool `triggered`; it is `true` after a step-on and `false` after a notice only), `triggered_survives_reset_and_save` (the flag stays through `_reset_session_state` and a save and load); `beats_shape`, `beats_cleared_each_advance`, `beats_persist_until_next_advance` (D-19); `hazard_note_in_why` (moved here from B4); `actions_slot_keyed_unchanged`; `hidden_never_in_snapshot_json` (deep scan: no `hidden_hazards` key, no hidden `{type,col,row}` triple); `snapshot_pure_no_write`.
- Add the note slot here, and only here: `hazard_note` joins `WHY_SLOTS`; add a `HAZARD_NOTES` const and an `allowed` entry in `sanitise_why` (`StageStopPolicy.gd:72`; the loop at `:74-77` reads `allowed[slot]` for every slot and always writes it). The builder always emits `travel_why` (`StageExploreSnapshotBuilder.gd:448`) and the fingerprint hashes all of `data`. So THREE always-present keys enter the fingerprint at B6: `data.known_hazards`, `data.hazard_beats`, `data.travel_why.hazard_note`. D-39 adds `triggered` INSIDE the `known_hazards` entries. It adds no top-level key, so the key count is unchanged (still three). The fingerprint moves once, at B6.
- Re-record `snapshot_fingerprint/stage_explore` (`STAGE_EXPLORE_FINGERPRINT_HASH`, `tests/FlowSnapshotFingerprintTests.gd:350`). Predict "three new empty keys, nothing else", observe, then remove the three keys and show the old hash returns (pattern at `FlowSnapshotFingerprintTests.gd:340-350`). Do not re-record before this proof (AGENTS.md mistake 23).
- Filters: `=hazard_snap,snapshot,snapshot_fingerprint,snapshot_contract,snapshot_purity,explore`. QA: sonnet; opus for the fingerprint attribution. Try to break: a hidden hazard in any snapshot; an id in `known_hazards`; known not in `explored_cells`; an Array action.

### B7. REMOVED by D-78 (was: Translator, approach write, setup call). Kept below for the record; build nothing here.
- New: `core/realms/StageHazardTranslator.gd`: pure static `translate(stage_hazards, situation_cell, board_cols, board_rows, walkable, fixtures, cfg)` returns an Array of `MovementKnownHazardFact`. Combat cell = `(cols/2, rows/2) + (hazard cell - situation cell) x cell_scale`. 1:1, no rotation, no snapping. Drop if out of bounds or not walkable. Same-cell translated hazards: lowest stage hazard id wins. A hazard on a fixture cell (any type) is dropped (F6). Id is `stage.<hazard id>`. Output sorted.
- `SituationEngagementService.gd:216`: the approach gains `stage_hazards` (known only, within `window_radius` of the situation cell, `{id,type,col,row}`), `situation_cell`, `situation_id` (F8). Each engage replaces the whole approach dict.
- `EncounterSetupService.gd`: one call AFTER the whole terrain `if` block, which opens at `:317` and ends at `:395`, and before the GRID-003 placement (comment `:397`). `cb_walkable` is a local created inside that block (`:391`), and a run without a realm model skips the block, so a call inside it would never run for that run. After the block, read the walkable set and board size from `grid_cfg_for_placement` (`"walkable"`, `"board_cols"`, `"board_rows"`, set at `:392-395`). On the legacy path (no realm model) `board_cols` and `board_rows` ARE present (`grid_cfg` from `data.grid`, 10x10); only `walkable` is absent (F-3). The Keeper intro never calls `setup` (F-1): `KeeperIntroService.setup_trial_encounter` (`core/onboarding/KeeperIntroService.gd:281`) builds its own encounter on `KEEPER_TRIAL`, so the `keeper_intro.first_trial` guards at `EncounterSetupService.gd:318` and `:736` are unreachable through `setup`, and this call does not run for the Keeper intro. B7b is unaffected (the Keeper intro builds its own actor). The call reads `stage_hazards`, writes `approach.known_hazards` (translated), then erases `stage_hazards`. The presence of `stage_hazards` is the freshness mark. When `stage_hazards` is absent, the call writes `known_hazards = []`. That is the case for the two transitions that do not write the approach: claimant forced combat and debug `force_claimant_combat` (F-2). A retreat re-offer is an ordinary engage and writes the approach. When `stage_hazards` is present but the board has no walkable set (legacy path), the call also writes `[]` (ASSUMED; the legacy board gets `known_hazards` `[]` because `walkable` is `{}`). This fixes F7.
- Caller paths (B0, F-2). `EncounterSetupService.setup` has exactly ONE call site: `core/state/flow/states/venture/FlowEncounterState.gd:21` (`enter`). Three transitions reach it: (1) engage (`core/runtime/controllers/VentureController.gd:260-262`; `SituationEngagementService.gd:216` writes the approach); (2) claimant forced combat (`core/runtime/controllers/ContactController.gd:660-661`; NO approach write); (3) debug `force_claimant_combat` (`core/runtime/controllers/DebugController.gd:320-322`; NO approach write). Paths (2) and (3) read a STALE approach today.
- No change in `LiveMovementContextService`; it already reads `approach.known_hazards`.
- REMOVED by D-78. Translated hazards act in combat like fixtures (D-16). Switch: `translate.window_radius = 0`.
- Tests, suite `hazard_combat`: `translate_center_offset`, `translate_drop_out_of_bounds`, `translate_drop_not_walkable`; `lowest_id_wins`, `fixture_cell_wins_any_type`; `window_radius_filters`, `radius_0_disables`; `hidden_never_translated`; `intro_and_debug_fixtures_only`, `approach_replaced_each_engage`, `stale_approach_not_reused` (use the two paths with no approach write: claimant forced combat and debug `force_claimant_combat`; after an engage fight, the next forced fight must get `known_hazards = []`, not the old translated list); `reaches_live_context` (the real path: `_live_combat_known_hazards()` contains the translated fact; LESSONS #39); `planner_uses_translated_hazard` (G-6: the planner or the executor acts on a translated hazard, not only receives it; B0 confirms how to observe it, for example a path cost, an avoided cell or an executor hazard event); `setup_call_reached_by_every_setup` (engage, claimant forced combat, debug `force_claimant_combat` and a no-realm setup all reach the call through `setup`; `known_hazards` is `[]` when `stage_hazards` is absent; the Keeper intro does NOT call `setup`, so the test asserts that it never reaches the call and gets no stage hazards; B7 also works with a null `config_service`, because `EconomyRewardTests.gd:518` and `:892` call `EncounterSetupService.new(flow_ctx)` with one argument); `combat_fingerprints_unchanged` (the `fingerprint_combat` constants must not move).
- Filters: `=hazard_combat,fingerprint_combat,combat_roundtrip,movement,directive_char`. QA: sonnet. Try to break: stale approach reused; fixture collision; out-of-bounds kept; Keeper intro receives stage hazards.

### B7b. Stage damage applied at combat spawn (D-48)
- `mechanics-developer`, sonnet. Backend, before any UI. The writer is B5. B7b ships with B5 in the backend PR (D-59; section 11) so the counter has a consumer.
- The one spawn place for party Echoes is `EncounterSetupService.gd:216` (`echo_actors.append(EchoActor.from_echo(echo))`), inside the build-once block that opens at `:207`. `EchoActor.gd:56` sets `current_hp = max_hp`; a roster Echo stores no HP (B0 confirms).
- New pure static helper (name PROPOSED) `core/realms/StageDamage.gd`: `add_burning(counter, echo_id, max_hp, share)`, `hp_at_spawn(counter, echo_id, max_hp)` and `clear(counter, echo_id)`. It is the one owner of the rounding rule, shared with B5.
- Change at `:216`: after `from_echo(echo)`, set `current_hp` to `max(1, max_hp - counter)`, then erase that Echo's counter entry and write the stage back. Read and write through `RealmService.selected_stage` and `write_stage_back` (the file already calls them at `:513`). Request a save after the clear. Do NOT change `EchoActor.gd`: its other callers (`SanctumService.gd:36,68,82`) must stay unchanged.
- The build-once guard (`:207`) means a repeated `setup` call does not apply the counter twice.
- Keeper intro (`KeeperIntroService.gd:290`) builds its own actor and gets no stage damage. Debug fights without a stage get none. A counter for an Echo that is not in the party stays until that Echo spawns or the party returns to the Sanctum (D-56). An Echo with no counter starts at `max_hp`.
- Tests, suite `hazard_combat`: `stage_damage_applied_at_combat_spawn_min_one` (counter 3 on max_hp 40 starts at 37; a counter at or above `max_hp` starts at 1, never 0), `stage_damage_resets_after_spawn` (the Echo's counter entry is gone after the actor is built; a second fight starts at full health), `stage_damage_not_applied_to_keeper_intro`, `stage_damage_unknown_echo_ignored`; `combat_fingerprints_unchanged` (no combat fingerprint fixture has a counter).
- Filters: `=hazard_combat,hazard_effect,combat_roundtrip,fingerprint_combat,flow_transaction`. QA: sonnet. Try to break: a counter that kills an Echo; a counter applied twice; a counter that survives the spawn; the Keeper intro Echo with damage; a party member who joins mid-stage; a counter dropped by a session reset between the burn and the fight.

### B7c. Stage damage cleared on return to the Sanctum (D-56)
- `mechanics-developer`, sonnet. Backend, before any UI. Ships with B7b in the backend PR (D-59), because it uses the same helper `core/realms/StageDamage.gd`.
- The rule (D-56): a counter that no fight used is cleared when the party returns to the Sanctum. It is NOT cleared at stage end. Gradual healing is out of scope; the Sanctum stories add it (note for V2-SANCTUM-004 in D3).
- The ONE hook: `FlowSanctumState.enter` (`core/state/flow/states/sanctum/FlowSanctumState.gd:8`), in the lifecycle block (`:11-26`), next to `VowService.release_vow_if_due` (`:16`). Every transition into SANCTUM runs `enter` (`core/state/StateMachine.gd:90`). The call is idempotent, so `reenter()` (`FlowStateMachine.gd:66`) is harmless.
- New static in `StageDamage`: `clear_all_in_save(save_data) -> int`. It walks EVERY realm and EVERY stage in `save_data.realms` and erases a non-empty `explore_map.stage_damage`. It returns the number of stages cleared. It must not use `RealmService.selected_stage`: `flow_ctx.realm_id` and `stage_id` can be empty at the Sanctum (`VentureController.gd:731-732`). The hook calls it and, only when the result is above 0, calls `flow_ctx.request_save` (reason string PROPOSED: `stage.damage_cleared`).
- Rejected hooks: `StageSettlementService.settle` (`core/economy/StageSettlementService.gd:90`) returns `{}` unless the stage was cleared (`:91-95`), so retreat, defeat and quit never reach it. The `go_state` branch (`FlowRuntime.gd:223`) misses paths (b) to (e) below.
- Return paths (each must clear; each has a test):
  - (a1) `flow.go_state` to SANCTUM from the Resolve card (`FlowResolveState.gd:66`; `EncounterSnapshotBuilder.gd:401`, `:525`; `VentureResolveSnapshotBuilder.gd:150`). Handled at `FlowRuntime.gd:220-249`.
  - (a2) `flow.go_state` from the Stage Map back button (`FlowStageMapState.gd:102`) and from the Realm Select back button (`FlowRealmSelectState.gd:107`).
  - (b) `flow.complete_stage` with a Sanctum destination (`VentureController.gd:735-740`; applied at `FlowRuntime.gd:1279-1280`). The encounter card destination is `EncounterSnapshotBuilder.gd:505`.
  - (c) `flow.continue` after a quit (`FlowRuntime.gd:327`).
  - (d) contact "Return to Sanctum" (`ContactController.gd:773`).
  - (e) Weaving Rite confirm (`WeaveController.gd:227`).
  - (f) Keeper intro complete (`OnboardingController.gd:393`): no stage, no counter, no save request.
  - (g) Further covered paths (B0, 2026-12-06). Every Sanctum entry passes `FlowSanctumState.enter` through `transition`, so the hook still fires for these paths that the list above did not name: `flow.advance` (`FlowRuntime.gd:216-218`, `transition` to the `to` state); the back buttons `FlowSummonState.gd:126`, `FlowEchoPartyState.gd:156`, `FlowWeavingRiteState.gd:115` and `FlowVowState.gd:151`; and `PendingResultService.gd:474`. They need no new hook and no new test beyond the idempotence test; add one test per path only if Jeff asks.
- Not a return, so the counter stays: stage complete to STAGE_MAP (`VentureController.gd:735`) or to REALM_SELECT (`:733`); a retreat to the Stage Map; selecting a stage; a retreat that re-offers a fight.
- FINDING (stage end is not always followed by the Sanctum): the counter lives in the `explore_map` of the stage where the burn happened (`FlowStageExploreState.gd:125`) and the spawn reads `RealmService.selected_stage` (B7b). So an unused counter can carry from one fight to the next in the same stage, and across a retreat to the Stage Map and back into the same stage. It does NOT carry into the next stage: it stays unread in the old stage record until the party returns to the Sanctum.
- FINDING (quit): a quit between the burn and the fight loses the wound (DECIDED, D-62), because `flow.continue` always goes through the Sanctum (c). A save and load that does NOT pass the Sanctum keeps it (`stage_damage_survives_reset_and_save`).
- Tests, suite `hazard_effect`: `stage_damage_cleared_on_sanctum_return` (counters in two stages of two realms are all gone after one transition to SANCTUM); one test per path: `stage_damage_cleared_via_go_state_from_resolve`, `…_via_go_state_from_stage_map`, `…_via_go_state_from_realm_select`, `…_via_complete_stage_to_sanctum`, `…_via_flow_continue`, `…_via_contact_return`, `…_via_weave_confirm`; `stage_damage_cleared_with_empty_realm_context` (`realm_id` and `stage_id` empty, counters still cleared); `stage_damage_kept_on_complete_stage_to_stage_map_and_realm_select`; `stage_damage_carries_between_fights_in_same_stage`; `stage_damage_not_read_by_next_stage`; `stage_damage_clear_idempotent_on_reenter`; `stage_damage_clear_requests_save_only_when_changed`; `stage_damage_clear_leaves_other_explore_map_keys` (no other key of `explore_map` changes).
- Filters: `=hazard_effect,hazard_combat,flow_transaction`, plus the existing suites that enter the Sanctum (B0 finds them with `grep -rln FlowSanctumState tests`). QA: sonnet. Try to break: a return path that keeps the counter; a clear that needs `selected_stage`; a save request on every `enter`; a clear on the Stage Map; a clear that drops another `explore_map` key.

### B8. Barks, grep guards, full no-leak sweep (Gate 3 passed; builds with working titles, D-63)
- Barks are selected in `core/` (`select_travel_beat`, `StageExploreTurnService.gd:511`). New bark kinds by Calling (Sight, Anchor, Edge) for noticed, missed, held back, shaken. **No bark line means no bark.** No placeholder line ships (LESSONS #44). This is NOT automatic (F-6): `ShoutBank.get_expression_shout` (`core/echoes/ShoutBank.gd:115`) returns the fallback `"I'll do my part."` (`_FALLBACK`, `:21`) whenever a context, key or band is missing, so an empty bank would still speak. B8 needs a has-key check (or another lookup) before it calls `get_expression_shout`, and plays nothing when the key is missing.
- Bark bank facts (B0, F-6). The bank is `data/shouts/journey.json`: `tier_shouts` -> `journey.travel` -> archetype -> band, 3 lines each. `select_travel_beat` is `core/echoes/NarrativeVoiceService.gd:211` and calls `_select_travel_bark` (`:220`) only on odd `t` (`:213`). The bank is keyed by archetype and band. The Calling is the Echo field `calling_origin`; `get_expression_shout` tries the key `<archetype>_<calling_origin>` first and then `<archetype>` (`ShoutBank.gd:128-131`), but the shipped `journey.travel` block has archetype keys only. The 12 slots (3 Callings x 4 kinds) therefore have no home in the bank yet. B8 chooses the layout; the plan does not. This is a plan fact, not a copy decision.
- Suite `hazard_guard`, ten no-leak tests: `no_leak_stage_explore_snapshot`, `no_leak_stage_overview_snapshot`, `no_leak_encounter_snapshots`, `no_leak_resolve_pickup_snapshots`, `no_leak_stop_why_bark`, `no_leak_encounter_approach`, `no_leak_logger_data`, `no_leak_movement_result`, `no_leak_terrain_dict`, `no_leak_save_json`. Each builds a map with a sentinel hidden hazard, runs the builder and scans the JSON. Places to cover: stage_explore snapshot; stage overview snapshot (`FlowStageState.gd:165`); encounter setup and encounter snapshots; resolve and pickup snapshots; `last_stop`, `travel_why`, `travel_bark`; `stage_context.encounter_approach` (only translated known); the `StructuredLogger` data of `stage.advance_turn`; `MovementResult` and `last_result`; the `terrain` dict; the save JSON apart from `explore_map.hidden_hazards`.
- Grep tests, suite `hazard_guard`: `only_service_reads_hidden` (`hidden_hazards` appears only in `StageHazardPlacement`, `RealmGenerator` (call), `StageExploreModel`, `FlowStageExploreState` (carry), `StageHazardService`); `single_resolver_grep` (`MovementHazardService.resolve_` has one stage caller, `StageHazardService`; the test is written at B5); `no_directive_literal` (no `directive.` literal and no `scout`/`seek` string match in the new `core/` files, ANSWERS #81); `no_wallclock_or_unseeded_rng` (no `randf(`, `randi(`, `randomize(`, `OS.get_unix_time` in the new files); `no_tunable_literal` (spot check against config keys); `no_working_title_marker_in_playtest_build` (PROPOSED, D-63: fails while any `WORKING TITLE (not approved by Jeff)` marker is left in `core/`, `ui/` or `data/ui/`; it lands with the UI work and gates the U11 build).
- Filters: `=hazard_guard,voice,bark_popup`. QA: sonnet. Try to break: any leak place from the list; a placeholder bark.

### B9. Generator tuning (config only)
After P-A and P-B (section 7). Change only `data.stages.hazards` values. Commit each value change with the probe row that justifies it. Re-run the census suites. A test that moves again gets a new attribution line.

### B10. Combined verification
`qa-verifier`, opus (either agent could mask the other). Attack: "a hidden hazard never leaves core", "a calm Seek party never stops", "translated hazards never land on a fixture cell", "no existing stream moves". Clean `/tmp`. One full sharded run by the main chat. A cold re-run of the evidence. Jeff tests the walk in game. Docs go in step D1.

## 7. Probes and RUN REQUESTS (the main chat runs them)

A subagent builds the probe and ends its turn with a RUN REQUEST (the five items of root `AGENTS.md`: command, timeout/alarm, expected duration, what it edits and how to restore, what output to read). Probes edit no repo file and write only under the save directory. Set `ECHOES_TEST_SAVE_DIR` to a scratch directory and delete it before each run. Do not run them in parallel with any Godot run.
Probe construction rule (LESSONS #40): print the count of actions each arm should produce before any result. An arm with zero or a flood is invalid.

| Probe | Built from | Command | Timeout / alarm | Expected duration | Edits and restore | Output to read |
|---|---|---|---|---|---|---|
| P-A fork census (static; arms none, random, fork) | `tools/StageHazardForkCensus.gd` (DELETED later; replaced by `tools/StageHazardGeometryCensus.gd`) calling `StageHazardPlacement.place` with `mode` | `ECHOES_TEST_SAVE_DIR=<scratch> /usr/bin/perl -e 'alarm shift; exec @ARGV' 1800 /opt/homebrew/bin/godot --headless --path <checkout> --script res://tools/StageHazardForkCensus.gd -- <out_file> <seeds_csv> realm.prologue,realm.01,realm.02` | `timeout: 1900000` / alarm 1800 | minutes (ASSUMED A15; measure one seed first) | No repo file edited. `git status --short` shows only the new tool file. | `<out_file>` table per arm and realm |
| P-B walk census (real Advances, both Directives, production party reader) | new `tools/StageHazardWalkProbe.gd`, modelled on `docs/stories/v2-directive-002/probes/pool_probe.gd.txt` | `… --script res://tools/StageHazardWalkProbe.gd -- <out_file> 101,202,303 realm.01,realm.02 scout,seek 0 80` (same `perl alarm` form) | `timeout: 3500000` / alarm 3400 | long; ASSUMED 20-60 min (A15) | none. `git status` check as above. | per-arm counts first, then the metrics |
| Pool probe re-run (pool diversions) | `docs/stories/v2-directive-002/probes/pool_probe.gd.txt` copied to `tools/` as a `.gd` | same form with `PoolProbe` | `timeout: 3500000` / alarm 3400 | as the 2026-10-12 run | the copy is a new file; delete it after the run and verify | diversions count |
| Boards probe | `tools/ExposureChoiceBoards.gd`, header `-- tests spatialprobe boards` | `/usr/bin/perl -e 'alarm shift; exec @ARGV' 600 /opt/homebrew/bin/godot --headless --quit --path <checkout> -- tests spatialprobe boards` | `timeout: 700000` / alarm 600 | short | none (config is read, never written) | choice frequency per board |

**Pass targets (PROPOSED).** SUPERSEDED in part by D-72: the fork targets and "Advances that meet a hazard" are dropped (they depend on a Directive). D-73 target: 99% of stages place every expected hazard; cut hazards in about `cut_chance` of stages.
- At least 85% of stages have a fork.
- 2-4 forks per stage.
- 12-25% of Advances meet a fork.
- At least 40% of forks give a different Scout and Seek choice.
- At least 10% of shaken party choices differ from calm.
- Pauses per Advance: Scout 0.30 or less, Seek 0.12 or less.
- Missed-and-triggered hazards: 0.5-1.5 per stage.
- Reachability 100%.
- Pool diversions 0.
- Advances to the objective rise by 20% or less.
- Record the share of exposure choices among Echo decisions. D-80 measured 1-2% in combat; the target is "clearly higher than 1-2% on stage walks". Jeff sets the number.

The main chat reads the raw output, checks `git status`, then sends the table back. Do not run a variant matrix before one small slice shows the lever moves the output (LESSONS #38).

## 8. UI steps (Phase C)

Gate: UI starts only after Phase B compiles and passes QA, and Jeff has approved the mockup, the art, the arch glyph and every player line. Structure in `.tscn`, logic in `.gd`. Every new node, including `HazardFx` and the temporary `Sprite2D` nodes of U4, is authored in a `.tscn`; no `.gd` creates a node (N-1). No IDs shown. Mouse and touch first. Share components (LESSONS #47). Compare each step to the approved mockup (LESSONS #36). Today the stage and combat TileSets sit in `ui/screens/venture/StageExploreScreen.tscn` and `ui/screens/combat/CombatBoardScreen.tscn`; `ui/shared/` has no tile set.

| Step | Work | Reuse (LESSONS #47) | Tests / evidence |
|---|---|---|---|
| U1 | Copy the final art into `assets/` (hazard atlas of 4 cells: unstable, binding, burning, binding tightened; cells about 128x100; floor atlas of 4 cells: base and 3 variations; `stop_held_up.png`). **D-14: the generated image is used as generated. Allowed: background removal, scaling, recolouring if necessary, engine motion only. No redraw, repaint or trace.** **Real sizes (D-38):** floor tile slab 128x99.5, hazard tile slab 128x97, atlas cells about 128x100. The processed art sizes are in `mockups/v3/README.md` (the mockup files are 2x the game size, 256x199 and 256x194; the game art is scaled ONCE to game size in whole pixels, D-43, and no 2x art is kept for engine scaling). Do NOT use the old "128x96" cell. U1 sets `texture_region_size` from the real art and `texture_origin` per tile, anchored by the top face (the top vertex of every tile must land on the same screen point; the party stands on the diamond). The live TileSets use 128x96 cells with origin (0,-16): `ui/screens/venture/StageExploreScreen.tscn:16-24` and `ui/screens/combat/CombatBoardScreen.tscn:43-51` (verified 2026-12-06). With cells of about 100 and a top-vertex anchor, the origin is expected to be about (0,-18) (ASSUMED: the diamond centre is 32 px below the top vertex; U1 measures it). A cell height of 99.5 is not a whole pixel: U1 scales to whole pixels (D-14 allows scaling) and records the size. The hash helper `floor_variant(col, row, weights)` goes in `ui/shared/BoardHazardTiles.gd` (type to atlas coord). `ui/shared/BoardHazardTiles.gd` (type to atlas coord). Run `--import`. | The path tile family: today the live clay atlas `assets/sanctum/tiles/floor/sanctum_tile_floor_clay_base_128x96.png`; the new base tile plus 3 variations (Jeff, 2026-12-06; variation 2 is `base-tile-variation-2-continuous-top.png`, check its two rim marks at game size) are the floor atlas of the shared tile set. The clay atlas file STAYS in the repo (D-44) because `assets/sanctum/tiles/tilesets/sanctum_set.tres` (`:3`) keeps using it; U1 and U2 do not delete or edit it. **Seam (D-45, constraint, not new scope):** the floor atlas source and the hazard atlas source stay easy to swap per virtue or realm: one source id per set, and no hard-coded atlas path in screen code or in `BoardHazardTiles.gd`. The old 64x64 `assets/realms/vale_of_dust_set.png` was removed on 2026-12-06. Floor tile choice (D-36, D-40): weights from `presentation.floor_variant_weights` (section 4.1). The U1 token moves `snapshot_fingerprint/stage_explore` once (cause: new `presentation` token, D-40). | `hazard_tiles`: atlas size equals the real art, one cell per type plus the tightened frame, origin anchors the top face, T1-T5 of the artist, `floor_variant_hash_deterministic_and_weighted` (the same `(col, row)` always gives the same tile; over a large grid the shares are about 55 / 15 / 15 / 15; no RNG object is used). |
| U2 | Extract `ui/shared/BoardTileSet.tres` (source 0 floor atlas: base and 3 variations; source 1 hazard atlas). Both scenes use it. The TileSet takes `texture_region_size` and `texture_origin` from the real art (D-38, see U1), not from the live 128x96 values. `assets/sanctum/tiles/tilesets/sanctum_set.tres` is NOT changed and the old clay atlas file is NOT deleted (D-44, decided). Only the stage and combat scenes move to `BoardTileSet.tres`. D-45: the TileSet keeps one source id per set (floor, hazard) and no screen script hard-codes an atlas path, so a later virtue set swaps the sources only. Add a test that `sanctum_set.tres` still loads the clay atlas. Add a `map_to_local` equality test for the offset-axis mismatch (recon F3). | The two existing TileSets. The extraction keeps look, names and tests. | Re-run `stage_camera`, `board_camera.*`, `combat_ui`, `combat_camera` and a test that both scenes load the same resource. If the look changes, stop and ask Jeff. |
| U3 | Stage draws `data.known_hazards` as a `set_cell` swap on the board. No new layer. Skip the `BridgeLayer` cell on a hazard. Hidden cells stay path tiles (a floor tile chosen by the D-36 hash). A binding hazard with `triggered` true is drawn as the whole-tile TIGHTENED frame (D-35, D-39); a binding hazard with `triggered` false is drawn as the relaxed tile. The tightened frame is its own cell in the hazard atlas, not an overlay. During beat playback U4 holds the triggered binding cell as relaxed until the cue releases it (same hold as other held cells), so the swap is seen (D-41, decided: relaxed during the beat, the cue plays, then the tile swaps to tightened and stays). `paint_key` hashes the painted set AFTER any held cell, and includes `triggered`. | `StageExploreScreen` board code. | `hazard_ui/known_drawn`, `…/hidden_not_drawn`, `…/subset_of_explored`, `…/bridge_layer_skip`, `…/binding_triggered_shows_tightened_tile` (a binding entry with `triggered` true uses the tightened atlas cell; `false` uses the relaxed cell; no other type changes). |
| U3b | REMOVED by D-78 (no hazards reach combat). Was: Combat briefing list (D-22, D-25). The existing `SituationOverlay` (`StageExploreScreen.tscn:492`) lists the hazards the party learned near the situation, as TEXT ONLY. No tile art on the card. Names are lowercase: "unstable ground", "binding growth", "burning ground". They come from ONE shared string source in `data/ui/` (PROPOSED file name `data/ui/hazard_names.json`), read by stage and combat alike, in the same way as `data/ui/stage_why_text.json`. These are names only. No player copy is approved by this step. `copy.md` still lists the hazard names as BLOCKED; the main chat updates `copy.md`. | The briefing rows of `SituationOverlay`; `StageWhyText` for the loader pattern (one source, LESSONS #47). | `hazard_ui/briefing_lists_known_only`, `…/briefing_names_lowercase_one_source`, `…/briefing_no_tile_art`. |
| U4 | Beat playback. Compute `is_travel` before `_fill_board`. A per-step tween callback releases each held cell (`step_index` 0 = at tween start). A temp `Sprite2D` of the old tile fades under a `HazardFx` node. The `HazardFx` node and the temporary `Sprite2D` nodes are authored in the `.tscn` (a hidden, pooled set); the script only sets texture, position, `modulate` and `visible` (`ui/AGENTS.md:26` and `:40`, root `AGENTS.md:619-620` and `:697` forbid creating nodes in `.gd`). New `ui/shared/BoardHazardCue.gd`. Replay guard: play a beat set once per `turn_count`; `hazard_beats` persist until the next Advance (D-19), so a refresh carries them and the guard stops the replay. Noticed: hold 0.4 s, spotter pulse, tile swap 0.2 s. Missed: abrupt swap 0.08 s plus the cue. **Cues (D-33, D-34, D-35; timings from `mockups/v3/README.md`, PROPOSED DEFAULT, in config):** unstable = the gouache fault-flash overlay: fades and scales in 0.88 to 1.0 over 0.15 s, holds to 0.40 s, fades out by 0.82 s. Burning = the gouache and the plain crackle overlays alternate every 0.082 s with an alpha pulse over 0.82 s. Binding (D-41, decided) = the relaxed tile stays during the beat; the cue plays; then the whole tile crossfades to the tightened frame in 0.18 s and STAYS tightened. It does not settle back. The tightened state is the `triggered` flag of the known hazard (D-39), so a refresh and a save keep it; the beat only times the crossfade. Reduced motion shows the resolved state (the tightened tile for a triggered binding hazard). The bark bubble has NO name tag (D-21): the existing bark bubble is reused unchanged. The noticing Echo is shown by the card pulse and is named in the why card. | The existing chained tween over `traveled_path`; `GhostFootprintLayer`. | `hazard_ui/beat_released_at_step`, `…/beat_replay_guard_once_per_turn_count`, `…/missed_abrupt_swap`, `…/noticed_hold`, `…/cue_nodes_authored_in_tscn`, `…/binding_cue_ends_tightened`. |
| U5 | (Gate 3 passed. Builds with the working-title lines, each marked `# WORKING TITLE (not approved by Jeff)`, D-63.) `StopGlyphs.KINDS` gets `held_up` (arch, D-13). Add `hazard` rows and the stop title to `data/ui/stage_why_text.json` and `StageWhyText.compose`. Party card mark. **Glyph size (D-24, D-29).** All seven stop glyphs (six shipped plus the arch) use a share-of-height size with a floor and a cap, through two tokens. Card glyph token: 3.0% of logical height, floor 24, cap 32 (PROPOSED DEFAULT). Why-card glyph token: 4.0%, floor 28, cap 40 (PROPOSED DEFAULT). Both go in the `data.stages` `presentation` block of `data/balance.json` (block at `balance.json:3315`; read through `ConfigService.get_stage_presentation_cfg`, `ConfigService.gd:192`). Tunables live in config (ANSWERS #83). The new keys move `snapshot_fingerprint/stage_explore` a second time (section 10). Two live sizes change: `ui/components/EchoCardItem.tscn` node `StopGlyph` (24x24, `custom_minimum_size` at `:197`) and `ui/components/StageWhyCard.tscn` node `HeaderGlyph` (28x28, `custom_minimum_size` at `:28`). Six SHIPPED glyph sizes change (the card glyph and the why-card glyph of the six existing kinds). The test `tests/StageStopUITests.gd:348` asserts a 24 px card glyph (`glyph.size.x != 24.0`) and must change to the new rule. The stop UI tests re-run. | `StopGlyphs`, `StageWhyCard`, `StageWhyText`, `StopMarkMotion`. | Rename the three `stage_stop_ui` "six" tests and make them seven. `six_glyphs_differ` becomes `all_glyphs_differ`. Approved-copy test. New: `stage_stop_ui/card_glyph_share_of_height` and `…/why_glyph_share_of_height` (each checks the sizes in the table below at 540, 720 and 864). Re-run `=stage_stop_ui`. |
| U6 | Emotion feedback (D-23): dim pulse and chip flash. The chip shows the REAL derived status: `EmotionService.get_emotional_status(morale, fear)` (`EmotionService.gd:216`), from the Echo's fear and morale after the effect. The hazard does not choose the word. For this flash the chip border is NEUTRAL (mockup `#6F7180`) instead of the red border `#C85A54`. Existing chips elsewhere keep their border. No HP number. No red. New feel tokens in the `presentation` block (the glyph tokens of U5 also live there). | `EmotionChip`, `EffectChip`, Sanctum emotion palette (LESSONS #32-33). | Fingerprint re-record 2 with attribution (remove ALL new `presentation` tokens: the floor weights of U1, the glyph tokens of U5 and the feel tokens of U6; the previous hash returns). The hash moves at the first step that adds a token (U1, floor weights), again at U5 (glyph tokens), and again at U6 if U6 adds more. Record each. |
| U7 | Reduced motion shows the resolved state. Pause-fatigue guard. Shaken x0.6 timing. Mid-walk hold at most 0.8 s. | The existing reduced-motion path in `StageExploreScreen`. | `hazard_ui/reduced_motion_resolved`, `…/hold_cap`. |
| U8 | Screenshots with `scripts/screenshot.gd` fixtures at 1280x720 and 1920x1080 (and 960x540 as a stress check only: root `AGENTS.md` says the game never runs at 960x540). | | PNG pairs next to the mockup. |
| U9 | Colour-blind and greyscale evidence for each tile at 96 px and 28 px. Jeff is red-green colour blind. | | Per tile: greyscale, deuteranopia, protanopia. Type read at 28 px is not guaranteed; "not path" must be. At full zoom-out on a very large map, "not a path tile" is the accepted read (D-20). |
| U10 | Performance probe (frame time, draw calls with the hazard atlas). RUN REQUEST. | | Report to Jeff. |
| U11 | Jeff plays the build. | | |

**Glyph sizes (D-24, D-29; PROPOSED DEFAULT).** Pixel size = round(share x logical height), then clamped to the floor and the cap.

| Logical height | Card glyph (3.0%, floor 24, cap 32) | Why-card glyph (4.0%, floor 28, cap 40) | Live size today |
|---|---|---|---|
| 540 (960x540, stress check only) | 24 px (3.0% is 16.2, floor) | 28 px (4.0% is 21.6, floor) | 24 / 28 |
| 720 (1280x720) | 24 px (21.6, floor) | 29 px (28.8) | 24 / 28 |
| 864 (1920x1080 wide profile, 1.25 scale) | 26 px (25.92) | 35 px (34.56) | 24 / 28 |
| Cap reached at | 1067 and above: 32 px | 1000 and above: 40 px | |

At 1920x1080 the card glyph is 26 px, not the 35 px of mockup v2. This answers the covering problem that Jeff named in D-29. The mockup README still shows one token of 35 px; the approved size is this table (see OPEN in the Gate 1 update).

**Zoom (D-20).** No camera zoom floor changes in this story. At full zoom-out on a very large map a tile reads only as "not a path tile"; its type is clear when zoomed in. U9 evidence states this and does not treat it as a failure.

Owners: `ui-ux-designer` builds; `technical-artist` tile set, cues, performance; `game-feel-developer` timing review.

**Mockup checklist (LESSONS #36).** Each item names its decision: path tile versus hazard tile, known and hidden (D-12, D-04); noticed beat per type; missed beat per type; `held_up` stop and why card (D-03, D-13); Scout versus Seek reveal contrast (D-09); an exposed bridge (D-06); calm versus shaken (x0.6); colour-blind modes and reduced motion; a combat briefing listing translated hazards (D-16, D-17: the briefing lists them; combat does not draw them). Compare the build to the mockup at 1280x720 and 1920x1080. Jeff approves before each commit.

**Sizing rules (Jeff, 2026-12-04).** The tile art is world-space and scales with `BoardCamera` zoom. Every new overlay (cue radius, hold ring) is a share of the cell, and every stop glyph is a share of the logical height (U5 tokens), each with a floor and a cap in the `presentation` block (ANSWERS #83), not in a script. Required floor: a tile is at least about 3.9% of the logical screen height on screen (28 px at 720). The UI agent measures the actual share at each supported size, records it, and states what the share must be at that size. It asks Jeff if the floor cannot hold. Touch floors stay 48x48 for pressable things.

## 9. QA gates

`qa-verifier` has no write tools and never verifies its own build. Each gate is one filtered run plus a try-to-break list. Per LESSONS #46: for each new rule, break it on purpose and expect a red test. Restore and `cmp` after each mutation.

| After | What QA must try to break | Model |
|---|---|---|
| B1 | M1 swap stream paths; M2 remove safe-route check; M3 allow bridge; M4 unsorted candidates; a determinism run on 20 seeds across `realm.prologue`, `realm.01` and `realm.02` | opus (draw order) |
| B2 | Bridge in the pause map; untyped hazard counts; price scale change | sonnet |
| B3 | Re-roll the jitter; let `hidden_hazards` into the price map; a look that uses `precise_intel_bias`; a look without a Sight bonus | sonnet; opus if values move and need attribution |
| B4 | Remove the guard key (stop repeats); stop on step 1; Directive-id literal; `held_up` leaks into `MovementResult.STOP_REASONS` | sonnet |
| B5 | Burning twice; unstable slip onto a situation; a slip that goes forward or back; a re-rolled side pick; emotion written directly; a second resolver | sonnet |
| B6 | Hidden hazard in any snapshot; an id in `known_hazards`; known not in `explored_cells`; an Array action | sonnet; opus for the fingerprint attribution |
| B7 (REMOVED by D-78) | Stale approach reused; fixture collision; out-of-bounds kept; Keeper intro receives stage hazards | sonnet |
| B7b | A counter that kills an Echo (min 1); a counter applied twice; a counter that survives the spawn; Keeper intro with damage; a mid-stage joiner; a counter dropped by a session reset | sonnet |
| B7c | A return path that keeps the counter; a clear that needs `selected_stage`; a save request on every `enter`; a clear on the Stage Map; a clear that drops another `explore_map` key | sonnet |
| B8 | Any leak place from the list; a placeholder bark; a working-title marker left in the playtest build (D-63) | sonnet |
| B10 | Combined-tree verification of B1-B9 with a clean `/tmp`, one full run by the main chat, a cold re-run of the evidence | opus |
| UI | Each UI step against the mockup checklist; hidden hazards painted; beat replay on refresh; reduced motion | sonnet |

A green suite is not proof (LESSONS): each new rule gets a mutation test.

## 10. Moved recorded values and attribution

Expected moves, each with one named cause proved by removal:

| Value | Moves at | Cause | Proof |
|---|---|---|---|
| `snapshot_fingerprint/stage_explore` | B6 | three new always-present keys: `data.known_hazards`, `data.hazard_beats`, `data.travel_why.hazard_note` (the note slot joins `WHY_SLOTS` at B6 only) | remove the three keys; the old hash returns |
| `snapshot_fingerprint/stage_explore` | U1 (floor variant weights, D-36, D-40), U5 (glyph tokens, D-29) and U6 (feel tokens, if added) | new `presentation` keys: the floor variant weights (U1), the two glyph size tokens (each with share, floor, cap; U5), then any U6 feel tokens. The whole `presentation` block is in the snapshot (`StageExploreSnapshotBuilder.gd:451`) | remove the new tokens; the previous hash returns. Attribute each step on its own: the hash moves at U1 first (floor weights), then U5 |
| Walk tests that record numbers on a generated map (B0 census, F-4) | B2 (bridge baseline), B3 (price), B5 (effects) | hazards or bridge baseline change route price | set `counts = 0`; the old value returns |
| Suites that reach the generator with the real `stages_cfg` (B0, F-5; 26, lower bound) | B1 (new `hidden_hazards` key in a generated `explore_map`), only if the suite hashes or compares `explore_map` AND the snapshot builder projects the key | the generated map gains `hidden_hazards`, `known_hazards`, `stop_events_seen` | set `counts = 0`; the old value returns. B0b: `FlowFingerprintTests` does not hash the stage map; `FlowSnapshotFingerprintTests` hashes the whole `snap.data`, so B1 draws hazards from NEW seed streams only (terrain stays byte-equal) and confirms whether the snapshot builder projects the new key (it carries named fields) |
| `movement/stage_party/exposure_known_hazard_seam_counts` | B2 | inverts: untyped hazard skipped | named in the commit |
| `seam/stop_kinds_not_in_shared_contract`; three `stage_stop_ui` "six" tests | B4; U5 | seventh stop kind | rename to seven |
| `stage_stop_ui` glyph-size test (`tests/StageStopUITests.gd:348`, asserts 24 px) | U5 | glyph size becomes a share of height (D-24, D-29) | the card token of 24 px at 540 and 720 keeps the value at those sizes; at 864 it is 26 px |
| Hazard types of generated `realm.01` (courage) and `realm.02` (wisdom) | B1c | D-80: each virtue draws its own type weights. Positions, counts and all non-type streams stay the same. | set every row equal to `type_weights`; the old types return (`hazard_place/type_draw_count_unchanged`) |
| `flow_transaction/dispatch_action_count_is_95` | MUST NOT move (only +2 if B4b is approved) | | |

**B0 census (F-4, F-5; corrected at B0b).** 33 test files contain the text `advance_turn` (the new `StageHazardCharacterizationTests` counts as one), but about 23 of them call `ActorStateMachine.advance_turn` (combat). Walks of a GENERATED map: `RetreatTests` (3 dispatches, via `VentureCharacterizationTests._setup_explore_env`), `StageCameraSelectTests` (2 dispatches, via `FlowSnapshotFingerprintTests._setup_stage_explore_env`, `realm.01`) and `StageHazardCharacterizationTests` (`:67`, via `_setup_explore_env`; our own file). Hand-built maps: `StageExploreP5Tests`, `TraversalModelTests`. ASSUMED hand-built, unverified (B1 or B2 confirms): `PendingResultTests:610` (it also calls `flow.select_realm` at `:192`), `SaveIntegrityTests:465` (calls `TraversalModelTests._adv_service(runtime).advance_turn`), `Stage004SeamTests` (calls `svc.advance_turn` at `:3957`, `:3998`, `:4040`; boots `RealmService.get_or_create("realm.01")` at `:202`; ASSUMED the walk map is not generated). No walk: `StageStopUITests` (only a snapshot literal at `:617`). `StageExploreTests` and `StagePartyMovementTests`: not verified. `FlowFingerprintSeekTests` runs combat, not a walk, so it is NOT a walk-attribution candidate.

**Suites most likely to move at B1 through generated data (B0, corrected at B0b).** 26 suites reach `RealmGenerator.generate` with the real `stages_cfg` (`RealmService.gd:81-85` reads `data.stages` when `ctx.config_service.has_method("get_balance")`; `RealmService.gd:128` passes it on). This is a LOWER BOUND: helper nesting was not followed further. B1 must run all 26 suites or find them with its own grep.

- 15 confirmed, direct (`get_or_create` or `select_realm`): `CombatBaselineTests`, `CombatCameraSelectTests`, `CombatRoundtripIntegrationTests`, `EconomyCharacterizationTests` (it also calls `RealmGenerator.generate` with the real `stages_cfg` at `:1051`), `FlowFingerprintTests`, `FlowSnapshotFingerprintTests`, `MaturityExpressionTests`, `OnboardingTests`, `PendingResultTests`, `RiskProbeTests`, `SkillReachTests`, `Stage004SeamTests`, `StopShortWiringTests`, `VentureCharacterizationTests`, `WeaveThreadCharacterizationTests`.
- 11 more, through helpers: `SnapshotContractTests` (`keeper_intro.complete` -> `OnboardingController.gd:390` -> `OpeningRealmService.open_prologue` -> `get_or_create`), `BehaviorCharacterizationTests`, `CombatMaturityBaselineTests`, `EconomyRewardTests`, `PickupCharacterizationTests`, `PickupDebugTests`, `PickupProbeTests`, `InventoryActionTests`, `RetreatTests`, `StageCameraSelectTests`, `StageHazardCharacterizationTests` (via the helpers `_setup_encounter`, `_setup_two_combat_situations`, `_setup_explore_env`, `_setup_stage_explore_env`).
- Removed from the earlier list of 18: `StageModelTests` and `RealmModelTests` (they use `MockConfigService` with `get_realms` only, so `stages_cfg` is `{}`; `StageModelTests.gd:47`, `RealmModelTests.gd:54`) and `StageProgressionTests` (hand-built `RealmModel`, never reaches the generator; `StageProgressionTests.gd:33-42`).

Fingerprint suites: `FlowFingerprintTests` does NOT hash the stage map (`_save_fingerprint`, `:397-415`, hashes `economy.ase`, `economy.ekwan` and the party only). `FlowSnapshotFingerprintTests` DOES: the `flow.stage_explore` hash (`_fingerprint_projection`, `:202-217`) covers the whole `snap.data`, with `terrain` and `explored_cells` from a generated `realm.01` map. B1 draws hazards from NEW seed streams only, so `terrain` stays byte-equal. A new key in the persisted `explore_map` moves the hash only if the snapshot builder projects it; the builder carries named fields. B1 confirms this.

Where a test's subject is not hazards, set its own balance so it stays stable. Ask Jeff before any re-record (AGENTS.md mistake 23). The three determinism tests (`stage/generator_determinism`, `realm/service_determinism`, `terrain/determinism_generate`) compare two runs and hold no recorded value, so they do not move (F3).

## 11. PR split (Jeff decides)

| PR | Steps | Notes |
|---|---|---|
| backend PR (first part) | B0-B1 | Hazards exist, hidden and inert. Moves no value. The author's B9 placement tuning from P-A may ride here if Jeff agrees. |
| backend PR (rest) | B2-B6, B7b, B7c, B8, B9 | Perception, price, stop, effects, snapshot, barks, and the stage damage consumer and clear (B7b ships with B5, D-59; B7c uses the same helper). Jeff decides the rest of the split. Moves values and the fingerprint. Run P-B before merge. |
| (removed) | B7 REMOVED by D-78 | Translator and combat approach. One subject, small. |
| UI PR | U1-U11 | UI, art, screenshots. Needs the approvals. |

Jeff, 2026-12-08 (D-79, replaces D-77): TWO PRs. One backend PR with B0 to B10; one UI PR with U1 to U11. The four-row table below is superseded. B7 is removed (D-78).

Each PR ends with: compile check, Jeff tests in game, docs, commit. Merge order 1, 2, 3, 4. The WEAVE-003 precedent used separate backend and UI PRs (#143, #146).

Size honesty (scope A): about 11 backend commits, 11 UI commits, 4 new `core/` files (`StageHazardPlacement`, `StageHazardPerception`, `StageHazardService`, `StageHazardGeometry`; `StageHazardTranslator` was REMOVED by D-78), about 12 edited `core/` files, about 130-170 new tests (backend about 110-130, UI about 25-40), at least 4 named existing tests edited plus the census list, about 12 UI files and about 8 art assets. It outgrows one PR at B3 and at B6.

## 12. Phase D: close

- **D1 Docs.** `CONVENTIONS.md` (grep `docs/canon-index.md` first: no `hazard` or `STAGE-010` entry exists; add snapshot keys, the seventh stop kind, the `hazards` config block, the new streams; update canon-index line ranges). `docs/MEMORY.md` (rows `StageExposureMap` "Bridges are not sources" and `StageStopPolicy` "Six stop kinds"; add rows for the three new services). `AGENTS.md` suite list and counts (`scripts/check-shard-map.sh` prints them), in the same commit as the shard map. Update the `AGENTS.md` counts in the commit that lands each suite (F-13): `AGENTS.md` lines 87 and 273 say 171 registered suites (170 in the 13 shards), and the runner now reports 172, because `hazard_char` was added to shard12 of `scripts/test-shard-map.sh`. Amend `docs/stories/v2-directive-002/glyph-shapes.md` section 7 (line 92, "Do not add a seventh shape for terrain or Directive causes"): the arch for `held_up` is the written exception (D-13); only after Jeff approves at Gate 3. Stale comments (delete or correct, AGENTS.md mistake 28; F-7): `MovementHazardService.gd:2-5` DORMANT header (`MovementExecutor.gd:96` and `CombatActivationService.gd:77` use the service); `StageExploreTurnService.gd:241`; `StageExposureMap.gd:4`; `design.md:502` (row 15: the stage reveals "in one sweep after the walk"; fog lifts per step at `StageExploreTurnService.gd:358`, the situation sweep stays post-walk at `:436`) and `design.md:109-110` (bridge and `known_hazards` rows); the earlier cite `StageExposureMap.gd:44-46` (real lines `:21-22`, `:35-37`). Also `handoff.md` and `follow-ups.md` in this folder.
- **Follow-ups on existing stories** (no new story without Jeff): SANCTUM-004 (gradual healing of stage damage, D-56; note text in D3); COMBAT-004 (fixtures on every board, D-10; slice 004D exposes the hazard footprint and draws through the shared tiles, D-17); INFRA-004 (reads of `known_hazards`); ITEM-003 (hazard effect seam); BOND-004 (choice surface seam, `party` cause, `held_up` kind).
- **D2 Commit.** Jeff says when to open a PR.
- **D3 Notion notes** (last step; exact text shown in the chat first; only after Jeff's yes). STAGE-010 page (Order 254.6, Status Draft): replace the Story line and the 12 exits with the final list (F1); record scope A and link D-01..D-29; set Spec State; note the shared tile component for COMBAT-004 and COMBAT-005; no V2-WEAVE-003 dependency (the stop does not use Threads). BOND-004 page: exit 1 (the stop contract, `held_up`, cause `party`); Dependencies add V2-STAGE-010; Order above 254.6; Overlap (hazard stop and bond stop share the kind and the guard set). Also add the D-85 watch-note result to V2-DIRECTIVE-002 (note only). V2-SANCTUM-004 (Sanctum pulse, order 340): add a note (D-56). Exact text below. SHOWN IN THE CHAT; goes to Notion only at this last step and only on Jeff's yes; NOT sent.
  > Note from V2-STAGE-010 (2026-12-06). Burning ground on the stage adds "stage damage" to each Echo: 5 percent of its max health per Advance. The counter is saved in explore_map.stage_damage. The next combat spawn applies it and resets it. STAGE-010 clears any unused counter when the party returns to the Sanctum. Gradual healing is out of scope for STAGE-010. This story should add it: the counter recovers over time, like fear and morale in EmotionRecoveryService, instead of clearing at once on return. The place of the clear is recorded in docs/stories/v2-stage-010/decisions.md, D-56 (file and line: core/state/flow/states/sanctum/FlowSanctumState.gd, function enter, lifecycle block lines 11-26; the exact line moves when B7c is built, so re-check it at D3).
- Cleanup of story work files only after merge and Jeff's yes.

## 13. Test plan for Jeff (in game)

**No debug command reaches hazard placement or reveal today.**

Existing commands that help:
- `realm show`
- `realm select realm.01`
- `spawn_ally` (only inside `flow.stage_explore`)
- the emotion field setter. Console syntax (B0): `emotion set <echo_id> <fear|fear_base|morale> <0-100>` (`ui/AppRoot.gd:1562-1570`; handler `DebugController.gd:367-395`). Combat actors copy the values at fight start, so the change shows from the next combat.
- the stop-short override. Console syntax (B0): `stopshort [on|off]` (`ui/AppRoot.gd:1576-1587`; handler `DebugController.gd:400-407`; it sends `debug.stop_short.set`). With no argument it prints the status. It takes effect at the next encounter start.

**Proposal (open for Jeff): two TEMPORARY F1 commands** (step B4b, WEAVE-003 pattern: `DebugPanel` sends `debug.*`; `FlowRuntime.dispatch` routes to `DebugController`):
- `debug.hazard.reveal`: lists placed hazards with cell and type. Dev-only. It reads the hidden list.
- `debug.hazard.place`: type, col, row near the party.
- Cost: new dispatch labels. `flow_transaction/dispatch_action_count_is_95` moves by +2 (named cause).
- Exact syntax is written here at step B4b, before hand-over.

**Real play steps (no debug), always valid:**
1. Start a new save.
2. Clear the opening Realm.
3. Run `realm select realm.01`.
4. Enter a stage.
5. Set Scout.
6. Advance repeatedly.
7. Set Seek.
8. Advance repeatedly.
9. Repeat on realm.02.

Needs 1-2 stages per realm.

**What to watch:**
- Scout notices a hazard from up to 3 cells and shows its art tile with a short hold.
- Seek notices only adjacent hazards and sometimes misses one.
- A missed hazard applies its effect and then shows its tile.
- A calm Seek party never gets a `held_up` stop.
- A Scout party or a shaken Seek party stops with the arch on the party card.
- Bridges cost more for Scout than Seek.
- Hidden hazards never show as tiles.
- Engaging a situation near known hazards lists them in the combat briefing and they act in combat.
- A Keeper intro or debug combat shows only the fixed three.
- Reduced motion shows the resolved state.

REMOVED by D-78 (no translated hazards). Was: Say plainly at hand-over: combat does not DRAW the translated hazards until COMBAT-004D. They act, but the player does not see them in combat.

Each PR hand-over: compile check, filtered suites, Jeff plays, docs, commit.

## 14. Risks and rollback points

**Rollback points.** Each step is one commit. B1 can ship alone (inert). B7 is removed (D-78). B3 and B5 turn off with `counts = 0` for new saves. B6 and the U steps need the older step's keys.

| Risk | Effect | Handling |
|---|---|---|
| Walk-recording tests move (F4) | Many suites change with the step that moves them | Census at B1, B2, B3, B5 (lists in section 10). Attribute by `counts = 0`. Ask Jeff before any re-record. Only 3 test files walk a generated map (`RetreatTests`, `StageCameraSelectTests`, `StageHazardCharacterizationTests`; some other walkers are ASSUMED hand-built, see section 10); the larger risk at B1 is the 26 suites that reach the generator (lower bound; F-4, F-5; list in section 10). Three files walk a generated map once the new `StageHazardCharacterizationTests` counts (B0b). |
| REMOVED by D-78: Translated hazards deal damage in combat but nothing draws them there (D-16, D-17) | Invisible damage until COMBAT-004D. The authored fixtures already do this today. | Config radius 0 is the switch. Say so at hand-over. |
| `build_result` may reject a path that includes the slip cell | B5 failure | `stepped` excludes the slip cell; the slip goes only into `last_traveled_path`. B0 confirmed: a path without the slip cell validates. After a slip, `last_result.final_destination` (the last path cell) differs from `party_pos`, and nothing cross-checks it (F-11). The stop reason is `interrupted`, never `held_up` (not in the 11 `STOP_REASONS`). |
| `hazard_beats` replay on a non-Advance refresh | Beats play twice | D-19: beats stay until the NEXT Advance clears them, so a refresh still carries them. The UI plays each beat set once per `turn_count` (`hazard_ui/beat_replay_guard_once_per_turn_count`). |
| REMOVED by D-78: Stale `encounter_approach` (F7) | A hazard from an old fight appears | B7 writes `known_hazards` on every setup. |
| Placement time on an 82x77 map with a retry loop | Slow generation | `max_map_size_runtime` reports the time; the retry count is capped in config. |
| Pause value table (F11) | D-09 fails for unstable and binding at 0.12 | D-15 (0.08), verified by P-B. |
| New `ui/AppRoot.gd` and shard-map lines (F13) | A suite missing from CI | `scripts/check-shard-map.sh` in each step. |
| Pickup and Directive characterization tests assert exact keys | Silent breaks | No key is added to `read_echo`. The dispatch count stays 95. |
| BM version drift (locked standalone versus master-bundle copy) | Wrong colours | Use only the locked file. Revision 2 is decided at Gate 2, after the art exists (D-27). |
| Unstable slip needs its own helper (D-26) | The resolver cannot pick a sideways cell; a second resolver path appears | One pure helper in `StageHazardService`, one appended seed stream, `hazard_guard/single_resolver_grep` allows only that helper. B0 confirms. |
| Colour-blind read of tiles (D-12) | Type unreadable | Tests T1-T5 and U9; a failing tile is regenerated (D-14). The unstable tile is accepted with a caveat (D-32): it reads weakly until floor variation 2 is calmer. U9 records the unstable read again with the new variation 2. |
| Hazard slab is 2.5 px thinner than the floor slab (D-38) | A small step shows at the field edge | Accepted (D-38). The top faces line up. Tiles in front cover most of the wall. |
| Real art sizes differ from the live 128x96 cells (D-38) | Tiles shift or clip if U1 and U2 copy the old region size or origin | U1 and U2 set `texture_region_size` and `texture_origin` from the real art; `hazard_tiles` checks the atlas against the art. |
| The shared clay atlas is also the Sanctum tile set texture | Replacing it would change the Sanctum look | D-44: the clay atlas file stays and `sanctum_set.tres` keeps it. U2 must not delete it. Test: `sanctum_set.tres` still loads the clay atlas. |
| The old clay atlas and the new floor atlas drift apart (two floor looks in the repo) | The Sanctum and the stage look different, and a later change to one is missed in the other | Accepted by Jeff (D-44): the Sanctum moves to new tiles later. Each virtue gets its own sets later (D-45). U2 records both atlas paths in one place; the later Sanctum tile story owns the merge. |
| Atlas path hard-coded in screen code (D-45) | A later virtue tile set needs a code change in every screen | One source id per set in `BoardTileSet.tres`; `BoardHazardTiles.gd` reads source ids, not paths. `hazard_tiles` checks that no screen script contains an atlas path. |
| `triggered` is a new key in saved `known_hazards` entries (D-39) | An old save has no key | Saves are disposable (ANSWERS #88). Read with `.get("triggered", false)`. |
| Save schema grows: `explore_map.stage_damage` (D-48) | An old save has no key; the reset drops the counter if the whitelist misses it | Saves are disposable (ANSWERS #88). Read with `.get`. `stage_damage` joins the `_reset_session_state` copy. Test `hazard_effect/stage_damage_survives_reset_and_save` (a save and load that does not pass the Sanctum; a quit then Continue passes the Sanctum and clears the counter, D-56). |
| Combat setup is touched twice (B7 and B7b) | Two edits in `EncounterSetupService.gd`; a mistake changes every fight | B7b is one small edit at `:216` inside the build-once block. `hazard_combat/combat_fingerprints_unchanged` and `fingerprint_combat` must not move. |
| Keeper intro and debug fights have no stage damage (D-48) | A wound does not show in those fights | Intended. Keeper intro builds its own actor (`KeeperIntroService.gd:290`). Test `stage_damage_not_applied_to_keeper_intro`. |
| Party members who join or leave mid-stage | A joiner has no counter; a leaver keeps one until it spawns again or the party returns to the Sanctum (D-56) | The counter is keyed by Echo id. Test `stage_damage_unknown_echo_ignored`. |
| A retreat that re-offers the same fight (A18) | The second fight starts at full health | DECIDED (D-58). The first spawn erased the counters. |
| Return to the Sanctum clears the counter (D-56) | A return path that skips `FlowSanctumState.enter` keeps a stale counter; a quit between burn and fight loses the wound | One hook, one idempotent clear over all realms and stages (B7c). One test per return path. The quit loss is a known result of the rule; Jeff accepted it (D-62). |
| Float rounding in `ceil(max_hp x 0.05)` | A share of 4 where 3 is intended | Float-safe ceil, B0 checks `max_hp` 20, 60 and 100; test `burning_adds_stage_damage_five_percent_min_one`. |
| Combat code that assumes `current_hp == max_hp` at spawn | A wounded Echo breaks a ratio or a display | B0 greps for readers of `current_hp` at spawn (`EncounterSnapshotBuilder.gd:82`). Min 1 keeps every ratio above 0. |

## 15. Open points

The assumption group A2, A3, A4, A5, A8, A9, A10, A12 is DECIDED (D-47 to D-55; `decisions.md`). A16 (clear on return to the Sanctum, D-56), A17 (cap at `max_hp - 1`, D-57) and A18 (retreat re-offer starts at full health, D-58) are DECIDED. The calm helper for `lean_i` is DECIDED (D-60); nothing is BLOCKED for B0 on it. Still ASSUMED: A19, hazard spacing uses the Chebyshev metric, so rings never overlap at spacing 3 or more (4.3; not yet in `decisions.md`); calm reads the raw band lean with no composure softening (B3); the quit loses the wound (B7c) is DECIDED (D-62: Jeff accepted it). Also open for Jeff: BM revision 2 (decided at Gate 2, D-27); hazard names (D-25 decided: lowercase, one shared source in `data/ui/`; the wording is not approved and `copy.md` is updated by the main chat); copy lines 1 to 9 stay WORKING TITLES until Jeff approves them, and must be approved before the playtest (D-61, D-63); the 12 bark lines ship as silence (see `copy.md`); the temporary debug commands (B4b); the PR split; who owns the story number for the arch exception in `glyph-shapes.md`; Notion exits (F1), the BOND-004 page text and the V2-SANCTUM-004 note text (D3).
Open after the v3 art review (2026-12-06):
- Gate 2 is PASSED (D-46). Floor variation 2 (`base-tile-variation-2-continuous-top.png`) is ACCEPTED. The two tiny rim marks (top right, left edge) are checked at game size in U1. Jeff has not yet approved the start of the build. Gate 3 is PASSED (D-61).
- Sanctum tile set: RESOLVED by D-44. `sanctum_set.tres` keeps the old clay atlas and the file stays. Only stage and combat move to the new floor atlas.
- Floor variant weights (D-36, D-40, 55 / 15 / 15 / 15): decided. Home: `data.stages.presentation.floor_variant_weights`.
- Art size: decided (D-43). Scale once to game size. No 2x art.
- Tightened binding tile timing: decided (D-41). `triggered` for all types: decided (D-42).
- Cue timings in U4 come from the v3 mockup. They are PROPOSED DEFAULTS until Jeff tests them in game.

Findings F1 to F14 from the implementation plan are applied above. F2 (wrong cite), F3 (only the fingerprint moves), F5 (resolved by D-16), F6, F7, F8, F9, F10, F11 (resolved by D-15), F13 and F14 are in the steps where they matter.

## 16. QA record (A4)

Jeff approved all fixes on 2026-12-06. The edits are in `decisions.md`, this file and `snapshot-contract.md` only. No code, data, test or copy file changed. Each real line number was checked with `grep -n` on 2026-12-06.

| Finding | What changed |
|---|---|
| B-1 | Real realm ids (`realm.prologue`, `realm.01`, `realm.02`). `realm.03` removed. P-A arguments fixed. Largest map 82 x 77 re-checked against `data/realms.json` and `RealmGenerator.gd:255-259`. |
| B-2 | Fingerprint moves once, at B6, for three keys (`data.known_hazards`, `data.hazard_beats`, `data.travel_why.hazard_note`). B4 no longer changes `WHY_SLOTS`. Section 10 and `snapshot-contract.md` match. |
| B-3 | (B7 removed by D-78) B7 setup call moves after the terrain `if` block (`EncounterSetupService.gd:317-395`; corrected at B0). It writes `known_hazards = []` when `stage_hazards` is absent. QA was right. |
| C-1 to C-5 | Cites fixed: stance read `:188-190`, origin lift `:234` (value captured by B3), `select_travel_beat` `:511`, `bridge_tile_cell_set` `:798`. The "no HP" claim now cites a grep and `StagePartyStance.gd:16-28`, and says what is unverified. |
| G-1 / D-19 | Beats persist until the next Advance. Test `beats_persist_until_next_advance`. UI test `beat_replay_guard_once_per_turn_count`. Three files say the same. |
| G-2 / D-18 | Invisible ring kept. One stop at the ring or the hazard cell, then the guard key. Section 4.3, B4 and the pause table use one wording. |
| G-3 | Exit map test names equal the names in B1 to B8. B8 gets ten no-leak names and five grep names. |
| G-4 | New test `hazard_place/on_walkable_host_region` (E2). |
| G-5 | Stays a note, not a change: truth, empathy and forgiveness counts are unreachable with `realm.01` and `realm.02`. The config stays. |
| G-6 | New test `hazard_combat/planner_uses_translated_hazard`. B0 confirms how to observe it. |
| G-7 | (B7 reuse removed by D-78) One pure helper `StageHazardService.to_fact` builds the combat fact from a stage hazard. B7 reuses it. |
| N-1 | `HazardFx` and the temporary `Sprite2D` nodes are authored in `.tscn`. |

### Gate 1 update (2026-12-06)

Jeff approved mockup v2 on 2026-12-06 (Gate 1 passed, with the D-29 edit). This pass edits `decisions.md`, this file and `snapshot-contract.md` only. No code, data, test, mockup, `copy.md` or Notion change. Each real line number was checked with `grep -n` or `sed -n` on 2026-12-06.

| Change | Where |
|---|---|
| Gate status block; Status line; Gate 1 passed; BM revision 2 moved to Gate 2 text (D-27) | top of file; sections 1 (A1, A3, A6, Gates table); 12 (D3); 14; 15 |
| D-26: unstable slip is SIDEWAYS, seeded pick, one appended stream `stage.%d.explore.hazard.%d.slip.%d` (proposed name), lost steps, stop `held_up`, differs from combat | 4.2; 4.3 (two bullets); B5; B5 tests; section 9 B5 row; section 14 risk row; exit map E7 |
| Finding: `resolve_cell_entry` cannot pick a sideways cell; the stage needs its own pure helper | B5 (last Unstable sub-bullet), section 14 |
| New tests `unstable_slip_sideways`, `slip_side_seeded_same_inputs_same_result`, `slip_one_legal_side`, `slip_no_legal_side_held`; `unstable_slip_outward` removed | B5; E7 |
| D-28: worked example of stop cells; new test `scout_stops_before_ring_shaken_seek_at_hazard_cell` | B4 (after the pause table; test list); E6 |
| D-24 + D-29: two glyph tokens (card 3.0% floor 24 cap 32; why card 4.0% floor 28 cap 40), live sizes, test line, pixel table | U5; table after the U-steps; section 10; sizing rules |
| Fingerprint moves a second time, at U5 (glyph tokens) | section 10; U5; U6 |
| D-23: chip shows the real derived status, neutral border for this flash | U6 |
| D-21: no name tag in the bark bubble | U4 |
| D-22 + D-25: combat briefing text only, lowercase names, one shared source in `data/ui/` (new step U3b) | U3b |
| D-20: no camera zoom floor change; "not a path tile" accepted | after the glyph table; U9 |
| D-19 and D-27 confirmed present | D-19: sections 4.3 B6, 5, 14 (already there). D-27: Gate 2 text |
| Open mismatch: the card pulse (D-21) needs the noticing Echo. `hazard_beats` has no Echo field; the why card already has the `named_echo_name` slot (`StageStopPolicy.gd:13`). Jeff or `sr-game-designer` decides whether to add a field before B6 | `snapshot-contract.md` (last section); reported to the main chat |
| Open mismatch: mockup v2 `README.md` still says "Gate 1 is not passed" and shows ONE 35 px glyph token (M3). Mockups are not edited in this pass. The approved glyph sizes are the U5 tokens | reported to the main chat |
| Open finding: D-26 says combat uses "forward, then a random neighbour". The code uses a ranked neighbour and no RNG (`MovementHazardService.gd:312-383`). B5 states the code truth | B5; 4.3 |
| Wrong-now statements fixed: "D-01..D-17", "D-01 to D-19", "draft", "outward" slip, party-card glyph as share of the glyph | exit map intro; header; B6; 4.3; sizing rules |

### Gate 2 art review update (2026-12-06)

Jeff reviewed mockup v3 (real art) on 2026-12-06. This pass edits `decisions.md`, this file and `snapshot-contract.md` only. No code, data, test, mockup, `copy.md`, asset or Notion change. Each real line number was checked with `grep -n` or `sed -n` on 2026-12-06.

| Change | Where |
|---|---|
| D-39: each known hazard carries `triggered` (bool). Set when the party steps on it. A noticed-and-avoided hazard stays `false`. A binding hazard with `triggered` true shows the whole-tile tightened frame. Implements D-35. The frozen contract is reopened for this one key. Top-level key count is unchanged (still three); the fingerprint moves once, at B6 | section 5 (save shape); B3; B5; B6; U3; U4; E5, E7, E9, E10 |
| New tests: `hazard_reveal/known_triggered_false_on_notice`, `hazard_effect/step_on_sets_triggered`, `hazard_snap/known_triggered_flag`, `hazard_snap/triggered_survives_reset_and_save`, `hazard_ui/binding_triggered_shows_tightened_tile` | B3, B5, B6, U3, exit map |
| Block "Art status (Gate 2)": accepted and open assets. Gate 2 row updated | top of file; Gates table |
| D-32 (unstable accepted with caveat), D-37 (arch as generated) | Art status block; section 14 |
| D-33, D-34, D-35: cue styles, burning alternation, binding stays tightened. New test `hazard_ui/binding_cue_ends_tightened` | U4 |
| D-36: floor weights 55 / 15 / 15 / 15 in `presentation.floor_variant_weights`, fixed integer hash of `(col, row)`, no RNG draw. New test `hazard_tiles/floor_variant_hash_deterministic_and_weighted` | section 4.1; U1; U3 |
| D-38: real sizes (floor 128x99.5, hazard 128x97, cells about 128x100, per-tile origin by top face) replace "128x96" in U1 and U2. Live 128x96 cells and origin (0,-16) cited at `StageExploreScreen.tscn:16-24` and `CombatBoardScreen.tscn:43-51` | U1; U2; section 14 |
| Fingerprint: floor weights are a new `presentation` token, so a move at U1 is added before the U5 move. Wording in U6 and section 10 updated | section 10; U6; section 4.1 |
| Old `vale_of_dust_set.png` removed (2026-12-06); the shared stage and combat tile set uses the base tile and 3 variations; the old clay atlas stays for the Sanctum set (D-44, superseding the earlier line that left this to U2) | U1; U2; section 14; section 15 |
| Wrong-now statements fixed: header "D-01 to D-29"; U8 pointed at "D-39" for a root `AGENTS.md` rule (D-39 now means `triggered`); "FROZEN" line in B6 | header; U8; B6 |

### Gate 2 decisions update (2026-12-06)

Jeff answered the Gate 2 questions. This pass edits `decisions.md`, this file, `snapshot-contract.md` (no change needed) and `mockups/v3/README.md` only. No code, data, test, asset or Notion change. Line numbers were checked with `grep -n`.

| Change | Where |
|---|---|
| D-40: weights home `data.stages.presentation.floor_variant_weights`; fingerprint moves once at U1 (new `presentation` token). Replaces the PROPOSED DEFAULT wording for the weights | section 4.1; U1; section 10; section 14; section 15 |
| D-41: tightened binding tile shows after the cue | U3; U4; section 15 |
| D-42: `triggered` stored for all three types | section 5 |
| D-43: scale once to game size; no 2x art | U1; section 15 |
| D-44: Sanctum set and old clay atlas stay; U2 does not delete the file. New risk rows (atlas drift; hard-coded atlas path) | U1; U2; section 14; section 15 |
| D-45: per-virtue tile set seam (one source id per set; no hard-coded atlas path) | U1; U2; section 14 |
| D-46: Gate 2 PASSED; floor variation 2 accepted; build start not yet approved; Gate 3 open | header; Gates table; Art status block; GATE 2 row; section 15 |

### Gate 3 assumptions update (2026-12-06)

Jeff answered A2, A3, A4, A5, A8, A9, A10 and A12 (D-47 to D-55). This pass edits `decisions.md`, this file and `snapshot-contract.md` only. No code, data, test, copy, mockup, asset or Notion change. Line numbers were checked with `grep -n` or `sed` in this checkout. The old QA row C-5 above says "the stage walk uses no HP". That is still true of the walk files; stage damage is a counter applied at combat spawn (D-48).

| Change | Where |
|---|---|
| D-47, D-48: burning at entry costs 5 percent of `max_hp` per party Echo, stored as `explore_map.stage_damage`, applied at combat spawn (`EncounterSetupService.gd:216`), erased after the spawn. New step B7b. New exit E13. New B0 checks | 4.1, 4.3, section 5, B0, B5, B7b, E7, E13, section 9, section 11, section 14 |
| D-49, D-50, D-51: no damage for held unstable; no stage immunity; emotion numbers accepted | B5; section 0; 4.1 |
| D-52: `lean_i` is the calm lean; test renamed; helper BLOCKED for B0 | E4; 4.3; B3 |
| D-53, D-54: `mode` and the effect note confirmed; no contract change | section 5; B5; `snapshot-contract.md` |
| D-55: ring and bridge stipple dropped. No stipple text existed in the plan | `decisions.md` only |
| Gate 3 row stays OPEN: copy lines, 12 bark lines, Notion notes, glyph-shapes amendment. The assumption group is DECIDED | header; Gates tables; section 15 |

### Gate 3 follow-up update (2026-12-06)

Jeff answered A16, A17, A18, the B7b PR question and the calm helper (D-56 to D-60). This pass edits `decisions.md`, this file and `snapshot-contract.md` only. No code, data, test, copy, mockup, asset or Notion change. Line numbers were checked with `grep -n` or `sed` in this checkout.

| Change | Where |
|---|---|
| D-56: the unused counter clears on return to the Sanctum, not at stage end. One hook, `FlowSanctumState.enter`. New step B7c with one test per return path. Findings: stage end is not always followed by the Sanctum; a quit between burn and fight now loses the wound | B0, section 5, 4.3, B7c, E13, section 9, section 14, section 15 |
| D-57, D-58: cap and retreat re-offer DECIDED | B5, section 14 |
| D-59: B7b ships with B5 in the backend PR; B7c rides with it | B7b, section 11 |
| D-60: new `EmotionStatusLean.calm`; formula and band values; two test names | B0, B3, E4, section 15 |
| Notion note for V2-SANCTUM-004 (shown in chat, NOT sent) and follow-up row | section 0, D3, section 12 follow-ups, A5 |

### Gate 3 passed (2026-12-06)

Jeff said "Yes, pass Gate 3" (D-61 to D-63). This pass edits `decisions.md`, this file and `copy.md` only. No code, data, test, mockup, asset or Notion change. Build start is NOT approved yet; Jeff says when. Line numbers were checked with `grep -n`.

| Change | Where |
|---|---|
| D-61: Gate 3 PASSED; terms (a) to (e) | header; Gates tables; section 0 A3; section 15 |
| D-62: quit then Continue clears the counter; the ASSUMED row is DECIDED | B7c finding; section 14; section 15 |
| D-63: working-title marker rule; guard `hazard_guard/no_working_title_marker_in_playtest_build` (PROPOSED) | B8; U5; Gates table |
| Removed "needs Gate 3" from B8 and U5. Kept: copy approval before the playtest; Notion at D3 on Jeff's yes | B8; U5; Gates table; D3 |

### B0 findings (2026-12-06)

B0 is DONE: suite `hazard_char` has 7 tests, all pass (list in step B0). Jeff approved these corrections on 2026-12-06. This pass edits this file only. No decision (D-xx), no design number, no code, data, test, copy or Notion change. Each cite was re-checked with `grep -n` or `sed -n` in this checkout.

| Change | Where |
|---|---|
| Real folders added where the contract table names files without one: `core/movement/` (`StageExposureMap`, `StageStopPolicy`, `StagePartyStance`, `LiveMovementContextService`, `MovementHazardService`), `core/movement/contracts/` (`MovementKnownHazardFact`), `core/actors/behaviors/` (`StopShortService`, `StopShortContextService`) | section 3 table |
| F-1: the Keeper intro never calls `EncounterSetupService.setup`; the guards at `:318` and `:736` are unreachable through `setup`; B7 test `setup_call_reached_by_every_setup` fixed; B7b unaffected | section 3 (Setup row), B7, B7 tests |
| F-2: one call site (`FlowEncounterState.gd:21`), three transitions; the two without an approach write read a stale approach; `stale_approach_not_reused` uses them | section 3 (Approach write row), B7 |
| F-3: `MovementBuildResult` does not exist (`StagePartyMovementAdapter.build_result`, `:547`, call `:390`, `events = []`); a path without the slip cell validates; stop reason `interrupted`, not `held_up`; `LiveMovementContextService` lines (`:741-745` is the guide-spirit dict; merge `:783`, filter `:791`, loops `:757-760`); terrain block ends `:395`, GRID-003 `:397`; `board_cols` and `board_rows` present on the legacy path; snapshot data block `:401`, `_project_stop` `:494` | section 3, B0 bullets, B5, B7, section 14, section 16 (B-3 row) |
| F-11: after a slip, `last_result.final_destination` differs from `party_pos`; nothing cross-checks | B5, section 14 |
| F-4: census corrected (32 files contain `advance_turn`; about 23 are combat; 9 touch the stage walk; 2 walk a generated map) | B0 bullets, section 10, section 14 |
| F-5: `FlowFingerprintSeekTests` runs combat, not a walk; the 18 generator-reach suites are the B1 risk; B1 must check whether the fingerprint save hash reads `explore_map` | B3 filters, B1, section 10, section 14 |
| F-9: "no hazards with default cfg" holds only for direct `RealmGenerator.generate` callers that pass no `stages_cfg` | section 3, B1 |
| Duck-typed fakes rule for B1 (LESSONS #35); `EncounterSetupService.new(flow_ctx)` with one argument, so B7 works with a null `config_service` | B0 bullets, B1, B7 |
| F-6: `ShoutBank.get_expression_shout` always returns the fallback, so B8 needs a has-key check; bank location and shape; the 12-slot note | B0 bullets, B8 |
| F-7: stale headers named for D1 (`StageExposureMap.gd:4`, `MovementHazardService.gd:2-5`, `StageExploreTurnService.gd:241`) | section 3, D1 |
| F-8: `read_echo` returns 10 keys (list) | section 3 |
| F-10: `apply_fear_delta` applies `resist_fear`; test `emotion_values_from_config` uses an Echo without the trait | section 3, B5 |
| F-12: `StageCounterfactualService` uses `StageExposureMap`; B2 and B3 run its suite | section 3, B2, B3 |
| F-13: update the `AGENTS.md` counts (171 to 172) in the commit that lands the suite | D1 |
| Starter virtue can be truth, empathy or forgiveness (reachable only on `realm.prologue`); `realm_order` and the prologue cfg override; legacy board gets `known_hazards` `[]`; guard-key owner needs its own helper; `calm` name is free; extra Sanctum entry paths added to B7c; bridge subset of walkable not verified, so a B1 test (name PROPOSED) | section 4.1 note, section 3, B7, B4, B3 (B0 bullets), B7c, B1, E2 |
| ASSUMED A19 (Chebyshev spacing), recorded here and in 4.3 and section 15; NOT added to `decisions.md` | section 4.3, section 15 |
| Debug console syntax for `emotion set` and `stopshort` | B0 bullets, section 13 |

### B0b results (2026-12-06)

B0b is a fact-check of this file by `qa-verifier`. Jeff approved the plan on 2026-12-06. This pass edits this file only. No decision (D-xx), no design number, no code, data, test, copy or Notion change. Each cite was re-checked with `grep -n` or `sed -n` in this checkout. Anything not verified is marked ASSUMED.

| Change | Where |
|---|---|
| Starter virtue key is `empathy`, not `empathic` ("The Empathic One" is display text, `OnboardingService.gd:44`). Full set of 10 keys, cites (`balance.json:3691-3702`, `OnboardingService.gd:179-185`, `:129`, `:138`, `:146-152`, `OpeningRealmService.gd:108-112`, `KeeperIntroService.gd:112-114`). A run can end with truth, empathy or forgiveness; no seed computed (ASSUMED) | section 4.1 note (G-5) |
| "18 suites reach the generator" replaced by 26 (15 direct + 11 through helpers; LOWER BOUND). `StageModelTests`, `RealmModelTests`, `StageProgressionTests` removed. B1 runs all 26 or finds them by its own grep. Real `stages_cfg` path: `RealmService.gd:81-85`, `:128` | section 3 (census bullet, fakes), B1, section 10, section 14 |
| Census: 33 files contain `advance_turn`. Added `StageHazardCharacterizationTests` (`:67`) and `SaveIntegrityTests:465`. `Stage004SeamTests` is not "no walks" (`:3957`, `:3998`, `:4040`, boot at `:202`). `StageStopUITests` has only a snapshot literal (`:617`). `PendingResultTests:610` walks. ASSUMED hand-built, unverified: `PendingResultTests`, `SaveIntegrityTests`, `Stage004SeamTests` walk map | section 3, section 10, section 14 |
| `FlowFingerprintTests` does not hash the stage map; `FlowSnapshotFingerprintTests` does (`snap.data`). B1 draws from NEW seed streams only. The unproven claim that a new `hidden_hazards` key moves a hash is removed; it moves a hash only if the snapshot builder projects it (B1 confirms) | B1, section 10 |
| `bridge_cell_set` is a subset of `walkable_set` for generated terrain; fails if `plateaus` is empty (`StageTerrain.gd:676-690`). Test `hazard_place/bridge_cells_subset_of_walkable` stays, with the condition | section 3 (bridge row), B1 |
| `_reset_session_state` cite (`FlowStageExploreState.gd:99-123`) and test `hazard_place/hidden_hazards_survive_reset_state` (PROPOSED, only if no equivalent exists) | section 3 (session reset row), B1 |
