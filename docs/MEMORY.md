# Echoes vNext — Project Memory

## What This Is
Godot 4.6.1 mythic house-and-trials strategy game. Deterministic core simulation + snapshot-driven UI.
Player is the Ase Keeper who runs a Sanctum, summons Echoes (returning names / fragments of stolen stories), and leads them through Realm trials to recover Threads and bring stolen stories home.

## Architecture at a Glance
- **Core** (`core/`): Deterministic sim. No UI deps. Outputs snapshots + logs.
- **UI** (`ui/`): Renders snapshots. Dispatches actions. Never touches sim state directly.
- **Data** (`data/`): JSON configs (balance, actors, realms). Read-only inputs.
- **Tests** (`tests/`): Lightweight, deterministic. Run via Debug Panel `tests` command.

## Key Architectural Decisions
- Single campaign seed root → all RNG via `CampaignSeed.derive("dot.separated.path")`
- `FlowRuntime.dispatch(action)` is the single choke point (tick, logger, save, snapshot)
- Snapshot shape: `{ type, meta, data, actions }` — only source of truth for UI
- `snapshot.actions` is a **slot-keyed Dictionary** (not Array). Per-row actions dispatched by rows, never in snapshot.actions.
- AppRoot remains the application composition root and owns responsive coordination plus the single layer-40 blocking `ModalHost`.
- UI layers: spatial 0, screen 10, persistent chrome 20, non-modal transient 30, pickup details card 31 (inside the combat board during the pickup event), blocking modal 40, recovery/debug 128.
- Window policy: 1280×720 landscape base, 1600×900 initial desktop, 960×540 minimum, resizable/HiDPI, `canvas_items` + fractional `expand`.
- Responsive layouts recompose at compact/standard/wide profiles. UI scale is capped; wide-window surplus expands spatial presentation rather than panels and controls.
- Logical safe insets are converted from the OS safe-area rect through the inverse stretch transform. Screens reserve safe edges and persistent bottom chrome.
- Save: crash-safe (write `.tmp` → rename), additive repairs, schema_version 1
- Economy: settlement model (not frame-based); offline decay applied once per session on Continue
- One save slot forever. Save triggers: new game, summon, realm select, stage enter, resolve, name confirm, party confirm

## V2 Migration State (Alignment Wave — started 2026-04-06)

The repo is migrating from V1 idioms to V2 canonical design. **V2-MIG-001 is Done.**

**Migration map:** `docs/v2-migration-map.md` — read this before starting any Alignment story.

**V2 terminology is canonical for all new work:**
- `Storyweight` / `Standing` / `Step` — not `xp_total` / `rank` / `level`
- 10 virtue domains (Courage, Wisdom, Leadership, Acceptance, Humility, Forgiveness, Truth, Generosity, Compassion, Empathy) — not the 4 legacy vectors
- `Scout Carefully` / `Seek Signs` — not `directive.scout` / `directive.none`
- Calling milestones at Standing 3 / 6 / 9 — not rank 3 gate

**V1 internal aliases still in save data** (`rank`, `level`, `xp_total`, old vector keys) — these persist as compatibility fields until V2-MIG-002 (save bridge) ships. Do not delete them; add V2 keys additively alongside.

**Alignment wave pickup order:**
1. V2-MIG-002 — Save schema bridge (additive V2 roots + repair) ✓ Done
2. V2-PROG-001 — Progression language rename ✓ Done
3. V2-PROG-002 — Calling seam unification ✓ Done
4. V2-PROG-003 — Vector expansion (4 → 10 virtue domains)
5. V2-DIRECTIVE-001 — Directive rewrite (Scout Carefully / Seek Signs)
6. V2-SANCTUM-001+ — Building + Continuity system
7. V2-ECONOMY-001+ — Economy expansion

---

## Available Skills
Four project-specific skills are installed. Use them proactively — they are authoritative.

- **`godot-echoes-dev`** — Godot 4.6.1 + GDScript dev patterns: architectural invariants, flow state IDs, all action types, naming conventions, checklists for adding new states/services/tests. **Use for any implementation question.**
- **`echoes-sankofa-gdd`** — V2 GDD navigator: design pillars, glossary, callings (S3/S6/S9), skill families, vectors, Weave system, Threads, Storyweight, Continuity. **Use for design decisions, feature scope, lore questions.**
- **`echoes-backlog`** — V2 story backlog (168 stories) via CSV + Notion MCP. **Use to look up stories, pickup order, wave, status.**
- **`game-ui-ux-echoes`** — Mobile-first UI/UX patterns: snapshot-to-screen mapping, touch targets, screen inventory, West African aesthetic. **Use for new screens, layout decisions.**

---

## Systems Inventory

| System | File | Purpose / Key Interface |
|--------|------|------------------------|
| CampaignSeed | `core/CampaignSeed.gd` | Seeded RNG root. `derive(path)` → RNG. Stored in save. Never regenerated. |
| StructuredLogger | `core/log/StructuredLogger.gd` | `info/debug/warn/error(t, type, msg, data)`. `t` always injected. No OS time. `error` (sev `error`) is kept at every level except `off`; `warn` is stored as `info`. |
| FlowRuntime | `core/runtime/FlowRuntime.gd` | Single dispatch choke. `dispatch(action)`, `boot()`. All saves via `save_request` flag. |
| FlowContext | `core/state/flow/FlowContext.gd` | Runtime state: sim_tick, last_snapshot, pending_party_ids, selected_summon_grade, encounter_ctx, encounter_machine, encounter_id, save_data, save_request, logger, dev_combat_objective. |
| FlowStateMachine | `core/state/flow/FlowStateMachine.gd` | 10 flow states. `refresh_snapshot()` for mid-state updates. `_rebuild_snapshot()` enriches SANCTUM. |
| FlowStateIds | `core/state/flow/FlowStateIds.gd` | 10 canonical state ID constants. |
| FlowSanctumState | `core/state/flow/states/sanctum/FlowSanctumState.gd` | Slot-keyed dict. `cta.enter_stage` always present with `disabled` flag. |
| FlowSummonState | `core/state/flow/states/sanctum/FlowSummonState.gd` | Static `build_snapshot()`. Grade defaults to "uncalled" on `enter()`. |
| FlowPartyManageState | `core/state/flow/states/sanctum/FlowPartyManageState.gd` | Static `build_snapshot()`. Pending toggle, max-cap=5, confirm→save. |
| FlowEncounterState | `core/state/flow/states/venture/FlowEncounterState.gd` | `build_round_snapshot()` + `build_final_snapshot()`. Combat actors project `emotional_status` only; raw/legacy emotion fields are stripped and operational `status` is alive/dead/guarding. Final combat fear/morale is copied back to the roster before resolve routing. |
| EncounterContext | `core/state/encounter/EncounterContext.gd` | actors, placement_seed, combat_state, initiative_cfg, last_round_results, combat_result, purifier_id, last_round_snapshot, final_snapshot. |
| EchoFactory | `core/sanctum/EchoFactory.gd` | Deterministic echo gen. RNG draw order v1 **IMMUTABLE**: rarity→calling_origin→gender→name→traits→archetype_birth→derived_stats. |
| SanctumService | `core/sanctum/SanctumService.gd` | `get_party_actors()` + `get_roster_actors()` → read-only actor dicts. |
| SummonService | `core/sanctum/SummonService.gd` | `summon_paid_one()` / `summon_paid_many()`. Transactional (settle→validate→spend→generate→save). |
| EconomyService | `core/economy/EconomyService.gd` | `spend_ase()`, `add_ase()`, `can_afford_ase()`, `get_ase()`. Single choke for Ase mutations. `pay_cost(cost, reason, logger, t, context = {})` pays an `{ ekwan, ase }` price: both balances are checked first, then both are spent or neither; it returns a `RecipeCostService` reason key. |
| RecipeCostService | `core/economy/RecipeCostService.gd` | Pure statics for the price of a recipe in `data.inventory.recipes`: `cost_of`, `validate`, `read_cost`, `afford`. No save write, no RNG, no log. Nothing calls it in play yet (V2-ECONOMY-003 does). |
| SaveService + Schema | `core/save/` | Transactional verified tmp + three rotating backups. Highest-generation recovery, corrupt-primary archive, additive repair after validation. Runtime save path is injectable for test isolation. |
| ConfigService | `core/config/ConfigService.gd` | Loads `data/balance.json`. Read-only. |
| ActorSchema | `core/actors/ActorSchema.gd` | `validate()` checks 18 REQUIRED_FIELDS. `get_defaults()` adds `guard_state:false` (runtime only). |
| EchoActor | `core/actors/EchoActor.gd` | `from_echo(echo)` → deep-copied actor dict. Reads `echo["emotion"]` for morale/fear. |
| EnemyActor | `core/actors/EnemyActor.gd` | `from_definition(defn, t)` → actor dict. Level-scaled via DerivedStatService. |
| StructureActor | `core/actors/StructureActor.gd` | `from_definition(defn)` → actor dict (`is_structure=true`, idle behavior). |
| ActorStateMachine | `core/actors/ActorStateMachine.gd` | `advance_turn()`: death guards → Absolute Fear Rule (fear≥80→refuse, at most `refusal_max_in_row` turns in a row) → module dispatch → move resolver. `finalize_combat_bark(is_kill, vk)` called post-resolution for `combat_ko` promotion. `_check_reactive_bark(ctx, t)` fires `combat_rally_ally` for forming+ actors. Bark fields written to `_actor` dict: `_bark_line`, `_bark_context`, `_bark_tier`, `_bark_target_id`, `_bark_is_response`. |
| ShoutBank | `core/echoes/ShoutBank.gd` | Lazy-loading bark line registry. JSON-backed (`data/bark/*.json`). `get_expression_shout(ctx, arch, band, calling, variation_key)` → deterministic line from Array. `variation_key = (t + actor_id_hash) % 997`. (V2-VOICE-001) |
| BarkPopupLayer | `ui/screens/combat/BarkPopupLayer.gd` + `.tscn` | Sequential bark popup queue above actor tokens. Two visual variants (original dark green, reaction warm light with ↩ prefix). `enqueue_barks(Array)` receives pre-sorted interleaved list from CombatBoardScreen. (V2-VOICE-001) |
| MaturityExpressionService | `core/actors/MaturityExpressionService.gd` | `get_expression_band(rank, band_by_standing)` → nascent/forming/grounded/whole. `get_presence_strength(band)` → 0.1/0.25/0.5/1.0. `get_expression(actor, cfg_data)` → full dict. Config: `balance.data.maturity_expression`. (V2-PROG-006) |
| BehaviorArbiter | `core/actors/behaviors/BehaviorArbiter.gd` | Data-driven weighted scoring. `score=(base+trait+vector)×fear_factor+directive`. module_id="arbiter". Reads `expression_band` from context. |
| ActorService | `core/actors/ActorService.gd` | `get_nearest_enemy()` + `get_threatened_ally()`. Filters `is_dead` + `is_structure`. |
| DerivedStatService | `core/actors/DerivedStatService.gd` | Pure static `compute_stats(traits, rank, level, stat_cfg)`. 7 stats incl. speed. |
| VectorService | `core/actors/VectorService.gd` | Tracks `vector_scores` + `dominant_vector`. 3% hysteresis to switch dominant. CLAMP_MAX=1000. |
| EmotionService | `core/emotion/EmotionService.gd` | Emotion mutation choke point outside mid-combat writes. `get_emotional_status(morale, fear)` returns the only player-facing feeling field: radiant → whole → grounded → uncertain → hesitant → burdened → pressed → strained → fraying → hollow. Hidden morale tiers remain simulation-only. `STATUS_LADDER` holds the ten statuses worst to best. Callers pass the larger of fear and base fear through `EmotionStatusLean`. |
| EmotionStatusLean | `core/emotion/EmotionStatusLean.gd` | V2-DIRECTIVE-002 D. Pure static. The one fear-and-morale reading for the simulation: `status_from(morale, fear, fear_base)`, `status_of(actor)`, `status_of_emotion(emotion)` (all use `max(fear, fear_base)`), `lean(status, table)`, `afraid`, `bold`, `soften` (composure), `is_echo`, `is_valid`. Table: `data.combat.movement.felt_state.band_lean`. |
| DirectiveJudgmentScale | `core/actors/behaviors/DirectiveJudgmentScale.gd` | V2-DIRECTIVE-002 D. Pure static. `scale(judgment, cfg)`, `is_valid`, `swing`. The one Judgment scale on Directive influence, read by exposure acceptance (`BehaviorArbiter`) and the Directive stop cause (`StopShortService`). Config: `data.combat.movement.directive_judgment` (`judgment_floor`, `judgment_floor_min`). |
| StopShortService | `core/actors/behaviors/StopShortService.gd` | Stop-short causes in `CAUSE_ROWS` order: fear, identity, Directive (last, so the Echo's own cause wins a tie). Directive cause strength = (1 - `exposure_tolerance`) x `stop_short.directive.affinity[benefit]` x the Judgment scale. Text key `cause_clause.directive_order`. Config: `data.actor.stop_short`. |
| EmotionRecoveryService | `core/emotion/EmotionRecoveryService.gd` | Time settlement for roster emotion: +1 morale/min toward base, −0.5 fear/min toward zero, modifiers + maturity bonus, offline decay. Runs on bank/Continue settlement; consumed recovery clock is persisted even when no rounded delta applies. |
| LeadershipEmotionService | `core/combat/LeadershipEmotionService.gd` | Whole-band, radius-aware leadership emotion rules. Living Echo allies only; excludes source/dead/non-Echo/out-of-radius. Overlapping reductions use strongest factor (never multiply); direct positive recovery from separate leaders stacks. |
| EmotionPresentation | `ui/components/EmotionPresentation.gd` + `assets/theme/LivingTreeSystem.tres` | Shared ten-status display names, colors, chip variations, and text variations for every player-facing emotion surface. |
| GridService | `core/grid/GridService.gd` | `place_actors()`, `manhattan_distance()`, `move_toward()` (8-dir greedy). Board 10×10. |
| Movement contracts (V2-COMBAT-002 S1–2) | `core/movement/contracts/` | Strict, deep-copying contracts for context/profile/goal/option/intent/event/result plus Slice 2 action plans, perceived actor facts, known hazard facts, and seven-mode pressure snapshots. Exact-field validation returns stable `{valid, reason, field}` diagnostics; paths exclude origin; complete candidates carry explicit primary actions and declared fallbacks. Capacity remains a dormant 0–6 envelope; no live derivation or behavior switch yet. |
| MovementPathService (V2-COMBAT-002 S1–2) | `core/movement/MovementPathService.gd` | Pure deterministic weighted `shortest_path`, `reachable_cost_region`, and `validate_route`. Positive integer destination-entry costs default to 1; Slice 2 adds validated directed nonnegative edge surcharges. Routes exclude origin; tie policy is geometric then numeric and insertion-order independent. Uses `StageTerrain` as edge authority. |
| CombatTokenPresentationState (V2-COMBAT-002 S6D) | `ui/screens/combat/CombatTokenPresentationState.gd` | Pure `RefCounted`, pixel-space only — never sees a grid cell, board, or scene tree, so it stays unit-testable. Walks a per-segment waypoint queue instead of a single straight lerp, so tokens step cell-by-cell and cannot cut through walls. Waypoints arrive ALREADY converted by `CombatTokenLayer`/`CombatBoardScreen` through the same `_board.map_to_local` + `_draw_pos` calls that build every token, so a waypoint is pixel-identical by construction. `seg_duration = move_duration / seg_count` ⇒ TOTAL animation time is invariant to path length, which is what keeps the `$AutoTimer` from firing mid-animation (no busy flag exists or is needed). Queue arms only on a real cell transition for the acting mover, so a stale snapshot refresh cannot re-fire it or jump the token back. |
| CombatPressureService (V2-COMBAT-002 S2) | `core/movement/CombatPressureService.gd` | Dormant perceived-fact adapter for COMBAT, PURIFY_SHRINE, RECOVER, PROTECT, ENDURE, PURSUE, and GUIDE_SPIRIT. Produces at most three fully validated direct/tactical/safety goals with stable IDs and sources; never mutates combat or decides objective, custody, progress, or victory truth. **S4 extensions:** board fall-back reuses the existing `withdraw` purpose (no new purpose/style; `RetreatService` untouched); PURSUE escape-graph cutoff is **primary**, overriding the authored `fallback_region`; PROTECT stolen-carrier cutoff projects from the carrier's own escape graph; interposition/screen regions via a Chebyshev-geodesic predicate, bounds + walkability filtered. |
| MovementOptionService (V2-COMBAT-002 S2) | `core/movement/MovementOptionService.gd` | Dormant deterministic option generator over the intersection of authoritative walkability and perceived planning cells. Produces at most four distinct direct/safe/cohesive/screen/intercept/conservative route options; hostile control adds directed edge cost while known hazards remain factual summaries only. |
| MovementProfileService (V2-COMBAT-002 S3) | `core/movement/MovementProfileService.gd` | Dormant single source of live movement capacity. `derive_profile(actor, capacity_cfg, options={})`. **FROZEN formula:** `final = clamp(max(standing_capacity, aptitude_capacity), 2, 6)` (a `max()`, not a sum). Standing bands S1–2→2 / S3–5→3 / S6–9-and-above→4 (ceiling 4, S9 no auto-increase); aptitude = `2 + (agi≥12:+1)+(agi≥18:+1)+ Calling kra_soro(+1)+ skill kra_soro_open_ground(+1)` (no Standing term; `sum_okwanfo_shadow_step` deferred). Structures→0; non-joining GUIDE spirit→capacity-1 only via explicit `options.authored_override`. `derive_profile` stays state-blind (the par reads it). **Phase D:** `apply_state_steps(profile, delta, capacity_cfg)` follows it in `LiveMovementContextService` (`felt_state.steps`). Reads `actor["standing"]`(→`rank`), `stats.agi`, `calling`, `equipped_skills`. No saved `max_movement`; equipment→V2-ITEM-003. |
| MovementHazardService (V2-COMBAT-002 S3) | `core/movement/MovementHazardService.gd` (+ `MovementHazardFixtures.gd`) | Dormant fixed-hazard resolver for `unstable`/`binding`/`burning`. `resolve_cell_entry` + `resolve_end_activation`; once-per-type-per-activation ledger (`{triggered:{unstable,binding,burning}}`). Unstable displacement ranked by outward-progress then angular-deviation (no row/col bias; genuine tie→`fallback_damage`); forced displacement is free and cannot recursively retrigger Unstable. |
| MovementExecutor (V2-COMBAT-002 S3) | `core/movement/MovementExecutor.gd` | Dormant pure edge-by-edge traversal. `execute(context, intent, profile, hazard_ctx)`. Two-solid-corners diagonal via `StageTerrain.is_legal_edge`; dynamic occupancy; once-per-edge hostile-control surcharge (+1, sources sorted); free forced displacement; strictly ordered events. Stop reasons: reached_destination / commitment_spent / capacity_spent / no_route / blocked_edge / occupied / binding_stop. **S4 extension:** authored-override movers get a one-**STEP** pace independent of edge cost — `step_allowance = mini(authored_override.capacity, commitment)` counted in **EDGES**, so a single edge is always affordable regardless of terrain cost or the `+1` hostile-control surcharge. Normal movers keep byte-identical cost-budget semantics; `voluntary_cost` still records true spend; `remaining_capacity` clamps at 0. |
| CombatActivationService (V2-COMBAT-002 S3) | `core/movement/CombatActivationService.gd` | Dormant ordered movement-plus-action pipeline. `activate(context, intent, profile, hazard_ctx, action_ctx={})`: executor → action revalidation at final cell → purpose-restricted fallback → declared resolved action (declared, NOT executed) → Burning end-activation → KO/death truth → one validated `MovementResult`. |
| PursueEscapeService (V2-COMBAT-002 S4) | `core/movement/PursueEscapeService.gd` | Dormant **single escape authority** for PURSUE. `escape_cells` / `is_escaped` / `escape_graph` / `cutoff_cells`. The `>= max-1` **band** is the one predicate (`_is_escape_geometry`); `is_escaped` byte-replicates `FlowRuntime.gd:2082-2087` so the Slice-6 cutover is behavior-preserving. `cutoff_cells` projects a shortest-route corridor off the escape graph (`cost_to_quarry + cost_to_escape == min_escape_cost`), filtered to cells a pursuer reaches no later than the quarry. Consolidates four previously inconsistent inline escape computations. |
| GuideSpiritActivationService (V2-COMBAT-002 S4) | `core/movement/GuideSpiritActivationService.gd` | Dormant non-joining GUIDE spirit activation. `activate_spirit(spirit_actor, context, guide_state, hazard_ctx, capacity_cfg)` routes the spirit's objective-phase movement through `CombatActivationService` + hazards. Authored one-cell pace via `authored_override` capacity 1; hard `joined` precondition **refuses** joined spirits. Escort = first step of `shortest_path`; skittish = neighbour ranked Chebyshev → Manhattan → threat-distance vector → obstruction-distance vector → numeric (reflection-covariant). Scores **no** objective progress (forced `0.0`). |
| ProtectCustodyService (V2-COMBAT-002 S4) | `core/movement/ProtectCustodyService.gd` | Dormant PROTECT custody mechanics over an **immutable** `custody_state`. Pickup **IS** the activation's single primary action (`protect.totem_pickup`, `pickup_range` 1); totem follows the carrier across voluntary **and** forced steps; −1 carrier capacity burden respecting the capacity-1-requires-`authored_override` invariant; theft transfers only on a successful **ATTACK** (injected roll, strict `<`, **no internal RNG**) and **never** on cell entry (explicit tested no-op); enemy carrier is move/action-restricted and takes double damage via the existing `double_damage_mult`; drop/recovery cell = carrier's current cell. |
| StagePartyMovementAdapter (V2-COMBAT-002 S5) | `core/movement/StagePartyMovementAdapter.gd` | Dormant STAGE-traversal bridge onto the movement contracts. `build_profile` / `build_goal` / `build_intent` / `build_result` / `select_frontier` / `select_objective_target`. Pure static, no RNG, no `OS` time, zero references to `FlowRuntime`/`FlowContext`/`SaveService`/UI, **zero production callers**. **ONE PARTY TOKEN** (`MOVER_ID = "party.token"`) — no per-Echo seam is exposed, by design. Capacity is the directive `step_budget` (Scout 3 / Seek 6), not the clamp(2,6) combat formula; below 2 it emits an `authored_override` naming `directive.step_budget`. `controlling_state` false. Reachability via `MovementPathService`, so the shared two-solid-corners diagonal rule applies — `StageTerrain.bfs_distance_field` is deliberately NOT used (raw `walkable.has()` ignores that rule). Frontier tie-break carries a **known, pinned bias**: no `heading` is produced anywhere in `core/` today, so the lexicographic `"col,row"` guard is the effective tie-breaker. |
| StageTerrain shared movement seam | `core/realms/StageTerrain.gd` | Existing irregular terrain authority plus S1 `is_legal_edge` / `legal_neighbors`: stable 8-direction, optional bounds, walkable source+destination, and diagonal blocked only when both orthogonal side cells are solid. Occupancy is not terrain solidity; empty walkable keeps legacy all-walkable behavior. |
| CombatState | `core/combat/CombatState.gd` | `create()` + `check_end_condition()`. End priority: all_enemies_defeated → shrine_destroyed → all_echoes_dead. RECOVER and PROTECT turn the first rule off (`all_enemies_defeated_wins`); per-mode rules: CONVENTIONS.md. |
| CombatService | `core/combat/CombatService.gd` | `resolve_action(type, attacker, defender, round, melee_cfg)` → result dict. Melee: guard doubles eff_def, minimum 1 damage. |
| ShrineService | `core/combat/ShrineService.gd` | `select_purifier()`, `apply_drain()`, `apply_purify_stack()`. |
| RetreatService | `core/combat/RetreatService.gd` | `can_attempt()` (speed gate), `get_chance_tier()` (agi tiers), `roll_retreat()` (seeded RNG). |
| DirectiveService | `core/directives/DirectiveService.gd` | Directives: `directive.scout_carefully` (default) and `directive.seek_signs`, loaded from `data.directives`. `set_active_directive()` writes to save. **V2-DIRECTIVE-002 A:** static accessors `active_id(save)`, `resolve(save, directives_cfg)`, `registry_of`, `available_ids`; the config subtree comes from `ConfigService.get_directives_cfg(config_service)` (registry-driven picker and Sanctum lists); `validate_entry_schema()` guard (`ENTRY_SCHEMA`, `OPTIONAL_KEYS`, `CONTACT_EFFECT_KEYS`) aborts config load on a malformed entry. |
| StagePartyStance | `core/movement/StagePartyStance.gd` | V2-DIRECTIVE-002 B+C. Pure static. Dials (`exposure_tolerance`, `stop_willingness`, `commitment_fraction`, `escape_bonus`) = Directive baseline + mean Echo lean, clamped. Readiness only lowers steps. Returns `effective_steps` and commitment depth. Config: `data.stages.party_stance`. **Phase D:** state terms and readiness read the emotional status (`EmotionStatusLean`); `readiness.status_steps_lost` replaces the old fear and morale step keys; `state_ramps` is removed. |
| StageExposureMap | `core/movement/StageExposureMap.gd` | V2-DIRECTIVE-002 B+C. Pure static. `build()` gives cell `"col,row"` -> exposure 0..1 from revealed, unresolved hostile situations. Bridges are not sources. **V2-STAGE-010:** `hazard_exposure()` stamps known typed hazards (full peak on the tile, half on the ring; hidden hazards never count; price only). `bridge_exposure` is a flat price value on bridge cells. `price_map` max-merges the three. |
| StageStopPolicy | `core/movement/StageStopPolicy.gd` | V2-DIRECTIVE-002 B+C. Pure static. Seven stop kinds (`KINDS`, the seventh is `held_up`), `classify_reveals`, `exposure_pause`, `kind_for`, `sanitise_why`, `valid_stop` (saved `last_stop` check). **V2-STAGE-010:** `hazard_stop` (ring stop by exposure), `hazard_log`, `avoided_beat` (the derived why-card tokens; core only, D-109). |
| StageHazardPlacement | `core/realms/StageHazardPlacement.gd` | V2-STAGE-010. Pure static. `place()` puts hidden hazards on a stage at generation (called by `RealmGenerator`); `mark_traps()` fixes the unstable-ground `trapped` flag. Config `data.stages.hazards` (counts, type weights, `placement`, `trap`). Own seed streams `stage.N.explore.hazard.*`, so terrain and situations never move. |
| StageHazardService | `core/realms/StageHazardService.gd` | V2-STAGE-010. Static. The only reader of `explore_map.hidden_hazards`. `reveal_step`, `trigger_entry` (slip, hold, burn), `spring_trap` (ambush), burns, which lower the stored health through `HealthService` (V2-PROG-017). |
| StageHazardPerception | `core/movement/StageHazardPerception.gd` | V2-STAGE-010. Pure static. One look of the party at one hidden hazard: `attention`, `ability_of`, `beats`, `stealth_roll`, `look`. Seeded jitter by hazard and distance. |
| StageHazardGeometry | `core/realms/StageHazardGeometry.gd` | V2-STAGE-010. Pure static level geometry for placement: `depth_field`, `route_cut_cells`, `cut_free_route_exists`, `reachable_targets`. No config, no RNG. |
| BoardTileSet | `ui/shared/BoardTileSet.tres` | V2-STAGE-010. Shared TileSet for the stage and the combat board: floor atlas (weights 55/15/15/15 as `probability`, custom data `no_repeat_neighbour`) and hazard atlas, cells 128x96, origin (0,-16). Jeff edits it in the Godot TileSet editor (D-81, D-82). |
| BoardHazardTiles | `ui/shared/BoardHazardTiles.gd` | V2-STAGE-010. Atlas coordinates for the floor and hazard tiles (`hazard_coord`, `known_coord`, `floor_coord_at`). Never names an atlas file. |
| BoardHazardCue | `ui/shared/BoardHazardCue.gd` | V2-STAGE-010. Pure timing and curve helpers for hazard beats on the stage board (hold, swap, push, flash, shake motion). Reads `data.presentation`; no nodes. |
| ImpactShake | `ui/shared/ImpactShake.gd` | V2-STAGE-010. Pure maths of the camera shake (amplitude from logical height, jitter, side). Reads `data.camera_shake_cfg`; no nodes. |
| BoardCameraController (shake) | `ui/shared/BoardCamera.gd` | V2-STAGE-010 (D-119). `shake(motion, key, strength, direction)`, `cancel_shake()`, `is_shaking()`, `shake_cfg`. Moves only the camera `offset`, never the board or the UI. No shake in reduced motion. Generic: Sanctum, combat and stage share it; the stage is the first user. |
| StageCounterfactualService | `core/realms/StageCounterfactualService.gd` | V2-DIRECTIVE-002 B+C. `plan_first_leg`, `name_deciders`, `confirm_walk`. Names the deciding Echo by dry runs with one class of lean removed. Writes nothing. An Echo is named only when the model plan equals the real walk. |
| StageWhyCard / StageWhyText / StopGlyphs / StopMarkMotion | `ui/components/StageWhyCard.gd`, `StageWhyText.gd`, `StopGlyphs.gd`, `StopMarkMotion.gd` | V2-DIRECTIVE-002 B+C UI. Why card (on demand), wording from `data/ui/stage_why_text.json` (read directly by `ui/`), six glyph textures in `assets/ui/stage_stop_glyphs/` (finished PNG art, D-93), mark motion. `EchoCardItem.setup_party()` builds the party card (word "The party"). `RealmShell` opens and closes the card. |
| AppRoot | `ui/AppRoot.gd` + `ui/Approot.tscn` | Application composition root. Runtime boot/dispatch, shell/onboarding routing, bank timer, recovery/debug/test surfaces, responsive layout forwarding, full-rect ScreenHost, and the single app-wide layer-40 ModalHost. |
| ResponsiveLayoutController | `ui/components/ResponsiveLayoutController.gd` | Emits `{profile, logical_size, safe_insets, ui_scale, is_mobile}`. Applies desktop/phone/tablet scale caps, detects mobile profile, converts physical safe areas to logical insets, and updates `Window.content_scale_size` on live resize. |
| ModalHost | `ui/components/ModalHost.gd` + `.tscn` | One blocking modal at a time. Full-viewport dim/input root above chrome; forwards modal actions, contains focus, and restores prior focus on dismissal. |
| SafeAreaContainer | `ui/components/SafeAreaContainer.gd` + `.tscn` | Shared logical edge margins plus optional persistent-bottom-chrome reservation. |
| SanctumShell | `ui/shells/SanctumShell.gd` | Hub family host. Owns layer-0 spatial world, layer-10 screen content, inset/capped layer-20 BottomRail, layer-30 notifications, cached nav actions, modal scene lookup, and inherited CanvasLayer visibility synchronization. |
| RealmShell | `ui/shells/RealmShell.gd` | Venture family host. Routes stage map/preview/explore/combat. Owns the inset/capped 88-unit layer-20 EchoBar and requests Resolve/directive/engagement/contact/situation/return/prebattle modals from AppRoot. |
| SanctumScreen | `ui/screens/sanctum/SanctumScreen.gd` | Spatial-first hub. Authored `OverviewFlow` places `TopBand` above `OverviewBody`; title/vow/guidance reflow without primary overview scrolling, while capped side panels leave surplus room to the Sanctum field. |
| StageExploreScreen | `ui/screens/venture/StageExploreScreen.gd` + `.tscn` | Shared stage preview/explore screen. Preview refits briefing + map; explore uses a capped Living Tree HUD and same-row directive badge, bottom controls above the EchoBar exclusion, and preserves world focus/zoom across live resize. |
| CombatBoardScreen | `ui/screens/combat/CombatBoardScreen.gd` | Responsive isometric board. Capped objective/initiative/control panels leave wide-layout surplus to the battlefield; prebattle is requested through ModalHost. |
| RealmModel | `core/realms/RealmModel.gd` | Pure data factory. Fields: id/name/virtue/description/seed/stage_count/current_stage_index/is_completed/status/run_index/run_count/difficulty_position/stages. |
| RealmService | `core/realms/RealmService.gd` | `get_or_create()`, `get_active()`, `compute_runtime_locks()`, `advance_stage()→Dict`. |
| ObjectiveModel | `core/realms/ObjectiveModel.gd` | Pure data factory. `make(index, type, seed, params={}, completed=false, required=true)`. **V2-STAGE-002:** 7 VALID_TYPES: combat/shrine/boss/recover/protect/endure/pursue. `completed`+`required` track stage completion gate. `params` is extension point for V2-STAGE-004. |
| SituationModel | `core/realms/SituationModel.gd` | Pure data factory. `make(id, type, col, row, seed, is_objective, objective_index=-1)`. **V2-STAGE-002:** `objective_index` binds situation to `stage.objectives[idx]`. -1 = non-objective. V2-STAGE-003 `role` field deferred (comment stub). |
| RealmGenerator | `core/realms/RealmGenerator.gd` | `generate(realm_seed, stage_count, obj_min, obj_max, explore_cfg={}, stages_cfg={})` → stages Array. **V2-STAGE-002:** config-driven objective pool (realm → balance → fallback). Situations derive type from matching objective. `objective_index` bound on objective situations. Min obj_count=2 enforced. `_derive_stage_type()` helper. |
| StageExploreModel | `core/realms/StageExploreModel.gd` | Pure data factory for `stages[i]["explore_map"]`. `make(w, h, situations)`, `make_default()`. MIN 30×30. (V2-STAGE-001) |
| FlowRealmSelectState | `core/state/flow/states/sanctum/FlowRealmSelectState.gd` | Realm card list + runtime locks. Per-row dispatch. `nav.back` → SANCTUM. |
| FlowStageMapState | `core/state/flow/states/venture/FlowStageMapState.gd` | Stage progress list + party prep. Static `build_snapshot()`. |
| FlowStageState | `core/state/flow/states/venture/FlowStageState.gd` | Single-stage overview. `cta.start` → STAGE_EXPLORE (V2-STAGE-001). |
| FlowStageExploreState | `core/state/flow/states/venture/FlowStageExploreState.gd` | Exploration map state `flow.stage_explore`. Locks map on first entry. Directive-guided party movement. **V2-STAGE-002:** `cta.proceed_to_stage_map` completion gate (all required objectives done). `cta.ignore_situation` when pending. Calling-action bonuses (ranger/okofor/aduro/cautious_advance). `party_requesting_return` when avg fear > threshold. Snapshot: `objectives[]`, `objectives_remaining`, `party_calling_actions`, `party_requesting_return`. |
| StageExploreScreen (flow behavior) | `ui/screens/venture/StageExploreScreen.gd` + `.tscn` | Isometric exploration board. **V2-STAGE-002:** Travel animation — board tweens 0.5 s (SINE); `SituationLayer.position` mirrors `_board.position` in `_process()` so markers follow. Situation markers via `SituationMarkerDraw`. Engagement/contact/return/situation surfaces request blocking Realm modals; Stage Complete dispatches `flow.complete_stage` when its slot is present. |
| SituationMarkerDraw | `ui/screens/venture/SituationMarkerDraw.gd` | Node2D custom draw. Shape by type: combat=square, shrine=triangle, loot/money=diamond, other=circle. State: hidden=grey+?, revealed=blue shape, revealed-objective=blue shape+gold ring (+3.5 px arc), resolved-encounter=grey+✓, resolved-objective=gold+✓. Added as children of `SituationLayer`; position = board-local pixels. |
| ResolveScreen | `ui/screens/venture/ResolveScreen.gd` | Responsive bounded modal card presented by AppRoot as `realm.resolve`; keeps authored header/footer and scrolls only the long body. Actions and flow outcomes are unchanged. |
| SkillDefinition | `core/progression/SkillDefinition.gd` | Active skill data contract + validator. `MAX_SKILL_SLOTS=1`. |
| InventoryService (V2-ITEM-001a) | `core/inventory/InventoryService.gd` | Pure statics on `save.inventory`. Two containers: the Sanctum (`items`, `stacks`; size `data.inventory.unique_cap`) and the party pack (`pack`, `pack_stacks`; size `pack_capacity`). Every entry has a saved integer `slot`. `intake(..., mode)` has two modes: `direct` (Sanctum first, then a free pack slot; the debug producer) and `pack_only` (the settlement; a find goes to the pack only). Also `move_entry` (move, reorder into an empty slot, merge; never a swap), `discard_entry` (a count for stacks), `held_pieces`, `remove_held`, `validate`, `snapshot`, `name_of`. No RNG, no clock, no save call. |
| InventoryRules (V2-ITEM-001a) | `core/inventory/InventoryRules.gd` | Which screen allows which inventory action (`mode`: `flow.sanctum` and `flow.echo_party` give the Sanctum mode, `flow.stage_explore` gives the path mode), the one-discard mark `stage.discard_used` (`discard_used`, `mark_discard_used`, `clear_path_marks`), and `projection`, the one builder of `data.inventory` (adds the one-shot `refused` key and, in the path view, the `path` key). |
| InventoryController (V2-ITEM-001a) | `core/runtime/controllers/InventoryController.gd` | Owns the actions `inventory.move.apply` and `inventory.discard.apply`. Both are per-row actions: neither is a `snapshot.actions` slot. A refusal changes nothing, sets `FlowContext.pending_inventory_refusal` and republishes the snapshot; a success rebuilds the snapshot of the same screen and requests one save. |
| Inventory UI (V2-ITEM-001a) | `ui/components/InventoryPanels.tscn` + `.gd`, `PartyPackButton.*`, `ItemTile.*`, `ItemSlot.*`, `ItemPanelDrop.gd`, `ItemMovePlan.gd`, `ItemMeter.gd`, `ItemLoadMark.gd`, `ItemTileGlyphs.gd`, `ItemDetailsBlock.*` (the detail block of the panels and of the pickup details card, V2-ITEM-001b U7), `ItemResultRow.*`, `ItemUiText.gd`, `ui/overlays/ItemDiscardModal.*` | The Storehouse panel (rail button `InventoryButton` in `SanctumShell`), the Travel pack panel (party details and the path HUD), the destroy modal and the item row inside the leave, defeat and stage-clear cards. Panels are UI-local state: no flow state, no snapshot type, no `snapshot.actions` slot; the party pack button emits `ui.toggle_pack_panel` and the shell intercepts it. All item text is in `ItemUiText.gd`. |

The registered suite includes responsive foundation, viewport/safe-area, modal focus/input,
cross-shell CanvasLayer, target-size, live-resize, Sanctum geometry, Realm geometry,
and existing deterministic core regression coverage.

**V2-COMBAT-002 Slice 2 acceptance:** dormant pressure, route-option, and complete-candidate arbitration foundation only. `BehaviorArbiter.select_movement_intent()` preserves the existing identity/emotion/directive/vow/bond scoring layers and adds bounded spatial utility, but the production `select_intent()` path and live combat/exploration movement remain unchanged. Final verification: 1081/1081 full suite; focused Slice 2 contracts 12/12, pressure 23/23, options/path 23/23, and arbiter/legacy 70/70. Jeff's manual in-game regression pass confirmed no new live behavior or UI. Slice 3 owns movement profiles, live shared execution, fixed hazard fixtures/effects, forced displacement, and ordered movement-plus-action activation; carry, party stage movement, and presentation remain deferred to their approved later slices.

**V2-COMBAT-002 Slice 3 acceptance:** five new dormant pure/static movement services — `MovementProfileService`, `MovementHazardService` (+ `MovementHazardFixtures`), `MovementExecutor`, `CombatActivationService` — plus additive edits (`HAZARD_TYPES` const on `MovementKnownHazardFact`, `data.combat.movement.{capacity,hazards}` in `balance.json` with **proposed** 3/3 hazard damages pending Slice-6 tuning, and Slice-3 test registration in `AppRoot`). **Frozen capacity formula:** `final = clamp(max(standing_capacity, aptitude_capacity), 2, 6)` (a `max()`, never a sum); standing bands S1–2→2 / S3–5→3 / S6–9-and-above→4 (ceiling 4, S9 no auto-increase); aptitude adds agi and Calling/skill terms only (no Standing term). **Hazard model:** three fixed types (unstable/binding/burning) with a once-per-type-per-activation ledger; Unstable displacement ranked by outward-progress then angular-deviation. **Diagonal rule:** the executor routes each edge through `StageTerrain.is_legal_edge` (block only when both orthogonal side cells are solid; occupancy is never terrain solidity). **Dormant only** — nothing is wired into live combat; the live cutover is Slice 6. Final verification: **1149/1149 full suite** (baseline 1083 → 1149), 0 failed; compile clean; five independent reviews all SHIP (0 blockers/majors). Slice-6 carry-forward guardrails (NOT Slice-3 defects) and the Slice 4/5/6 deferrals are recorded in `CONVENTIONS.md` and `docs/integration-map.md`.

**V2-COMBAT-002 Slice 4 acceptance:** three new dormant pure/static movement services — `PursueEscapeService`, `GuideSpiritActivationService`, `ProtectCustodyService` — plus additive extensions to `CombatPressureService` (board fall-back on the existing `withdraw` purpose, PURSUE/PROTECT cutoff projection, interposition regions) and `MovementExecutor` (authored-override one-**STEP** pace). **Escape authority unified:** the `>= max-1` band is the single predicate and `is_escaped` byte-replicates `FlowRuntime.gd:2082-2087`, so the Slice-6 cutover is behavior-preserving; four inconsistent inline escape computations collapse into one seam. **Custody model:** immutable `custody_state`, pickup **is** the single primary action, theft transfers only on a successful attack (injected roll, no internal RNG) and never on cell entry, enemy carrier restricted + double damage via the existing `double_damage_mult`. **Authored pace is a STEP COUNT, not a cost budget** (`docs/movement-model.md` §13.7) — this fixed a confirmed bug where the non-joining spirit could never move with a hostile adjacent or terrain cost ≥ 2, leaving PROTECT inert exactly when it mattered (a regression vs V1's cost-free BFS); the rule keys off the `authored_override` contract, so it also covers burdened PROTECT carriers. **Action economy unchanged** — capacity is movement only, one primary action after movement; the proposed unified action-point pool is **deferred to its own story** (`docs/proposals/action-point-economy.md`, untracked). **Dormant only** — nothing is wired into live combat; the live cutover is Slice 6. Final verification: **1233/1233 full suite** (baseline 1149 → 1233, +84), 0 failed; compile clean; five independent reviews plus a targeted second pass over `GuideSpiritActivationService` and the four new suites, which caught and fixed three genuine defects (malformed `escape_cells` ternary returning the far-end line instead of the band; the authored-pace step-count pin; two un-reverted mutation-test edits). Jeff's manual regression pass confirmed nothing regressed. Slice-6 carry-forward items (NOT Slice-4 defects) are recorded in `docs/integration-map.md`; party stage adapter → Slice 5, presentation + live cutover → Slice 6.

**V2-COMBAT-002 Slice 5 acceptance:** one new dormant pure/static file — `StagePartyMovementAdapter` — plus an allowlist append of `"explore"` to `MovementGoal.MODES`, and **one authorized live correction**. **Adapter:** converts party/directive state into ONE shared profile/goal/intent/result for STAGE traversal, against a single party token; it has zero production callers and goes live at the Slice-6 cutover. Capacity is the directive `step_budget`, not the combat capacity formula; reachability uses `MovementPathService` (shared diagonal rule), deliberately not `StageTerrain.bfs_distance_field`. **LIVE correction — path excludes origin:** `traveled_path` / `last_traveled_path` are now destinations-only, matching `MovementContractValidation.require_path_excludes_origin`; the pre-move cell is carried by the new additive `data.traveled_origin` / `explore_map.last_traveled_origin`, and the UI tween was re-anchored. **Rendered animation, ghost trail and step-diamond count are unchanged**, and the save change is **additive** — `last_traveled_path` is neither removed nor renamed. Live exploration routing (`nearest_unexplored`, `next_step`, `_find_explore_target` tiers 1–2) is untouched. **Known bias, pinned not fixed:** `heading` is not produced anywhere in `core/`, so the frontier tie-break's lexicographic `"col,row"` guard is the effective tie-breaker on symmetric boards; a characterisation test pins the current biased answers and it must be replaced, not repaired, at Slice 6 — this is the **top Slice-6 cutover risk**. Final verification: **1256/1256 full suite** (baseline 1233 → 1256, +23), 0 failed. Slice-6 carry-forward items (NOT Slice-5 defects) are recorded in `docs/integration-map.md` alongside the Slice-3 and Slice-4 lists, which all remain in force. Presentation + live cutover → Slice 6.

---

## Currency & Economy (V2 design)

| Layer | Items |
|---|---|
| **Spendable currencies** | Ase (summoning, rites, Thread handling), Ekwan (rooms, crafting, buildings), Relics (rare artifacts) |
| **Visible states** | Faith, Harmony, Favor |
| **Progression states** | Continuity, Threads, Realm recovery track |

Exact values and cadences are open — see Working GDD `Economy` section for design direction.

## Conventions
- snake_case folders, PascalCase.gd classes
- No `randomize()`, `rand()`, `randf()` anywhere in core
- All meaningful logs via StructuredLogger, not `print()`
- `t` (sim_tick) always injected by caller, never generated in core
- Action format: `domain.subdomain.verb`
- Snapshot actions in named slots (slot-keyed Dictionary): `primary`, `secondary`, `back`, `nav.*`, `cta.*`, `overlay.*`
- Per-row UI actions dispatched directly by rows — NOT in `snapshot.actions`

## User Preferences / Workflow
- Always read the GitHub repo before writing subtasks
- Confirm contracts in Subtask 1 of every story before building
- Backend-first: complete backend fully before frontend work
- Every story ends with a Docs + Commit subtask
- **Every story must end with a visual/playable update.** If a story produces no visible change in-game, that is a gap — find an existing story that can absorb the UI/playable surface rather than writing a new one.

## Memory Files
- `feedback_visual_playable_end.md` — Every story must end with a visual/playable in-game update; broaden existing stories rather than writing new ones
- `feedback_notion_page_content.md` — Add content to Notion page body (not comments)
- `project_voice001_deferred.md` — ✅ Resolved: V2-VOICE-001 Done. `_sanctum_bark` dict on echo save entries; `round_bark_events` on EncounterContext; BarkPopupLayer in CombatBoardScreen. Spatial sanctum bark popup deferred to V2-SANCTUM-005.
- `feedback_godot_terminal.md` — Godot brew path + headless check-only command for compile verification
- `feedback_story_verification_workflow.md` — End-of-story sequence: Godot terminal tests → pause for Jeff in-game test → docs + commit

## Key Docs
- `docs/Echoes vNext Working GDD.md` — **Primary canon. Only authoritative design source.**
- `docs/calling-reference.md` — Calling reference (recreated V2-PROG-002; V1 IDs active until V2-PROG-004; V2 Twi names documented as target)

---

## Notion Backlog (V2)

| Resource | ID |
|---|---|
| V2 Backlog Hub | `339c3d1ede92814da4c2dad94d650e30` |
| V2 Story Backlog DB | `d3dc9cb4-21e9-44fc-9229-238474907ed6` |
| Backlog Conventions | `339c3d1ede9281509bcacb334bce5593` |

168 stories. Waves: Alignment / Foundation / Expansion / Full Game. Use `echoes-backlog` skill to query.

---

## Shipped Story Status

**Status 2026-07-15:** **V2-STAGE-004 is DONE — all phases shipped.** Phase 4 (final) delivered the STAGE-003 conversation→combat seams + "Earned Return" recruitment: temporary-ally auto-join (`core/actors/ContactActorBuilder.gd`, party-side walkable spawn, one battle, `is_ally` excluded from `all_echoes_dead`), failed-claimant→immediate combat, failed-non-objective-charge→protect/endure pressure, and the recruitment mechanic (`core/sanctum/RecruitmentService.gd`: earned chance 0–75, `promote_ally_to_echo` mints an `origin:"recruited_ally"` Echo + companion bond debuff). The recruit offer surfaces as a **Sanctum event** (`sanctum.companion_invite`, no-stack, persists until decided; `%CompanionInvite` modal; actions `sanctum.companion.accept/decline`) — NOT on Resolve. Plus Tier-1 combat-contribution ledger (`EncounterContext.echo_action_logs` both-factions damage/kills), ⊕ Companion origin tag across Sanctum surfaces, ally visual line (Mist Blue `#7AB5C8` + ⊕ Odo Nnyew), F1 debug commands (`spawn_ally`/`force_claimant_combat`/`force_charge_pressure`/`force_recruit`), and a folded-in fix for a pre-existing Phase 3c guide_spirit soft-lock (added `guide_spirit` to `SituationResolutionService._ASYNC_OBJ_TYPES`). Suite: **882 tests**. Follow-up chips spawned: Tier-2 support ledger, `is_kill` dead-code, recruitment-config de-dup, venture-screen layering audit, in-explore objective-completion guard. Deferrals: items→V2-ITEM-002, enemy pressure roles→V2-COMBAT-002. Design decisions in `ANSWERS.md` #23–#35. Track: `docs/integration-map.md` + `docs/project_systems_audit.md`.

**Status 2026-08-10:** **V2-PROG-012 (Order 251 — hidden autonomy seam) — DONE, marked 2026-08-30.** Ships four derived outputs (Judgment/Presence/Composure/Legibility, `MaturityExpressionService.derive_expression()`, never persisted), divergence detection (`DivergenceDetector.gd`, `actor.divergence` at info + band-tiered `combat_divergence` bark whose specificity IS Legibility), and five defect fixes: seven unreachable `balance.json` keys (config read from `data.actor` while authored in `data.maturity_expression`), dead `presence_strength`, the identity/directive double-count, `presence_dampen_scale` → `composure_dampen_scale`, and refusal override → offset. Plus conversation repairs (NPC opening lines were overwritten with `""`; Storyweight was `int(0.2)`→0) and the virtue-table consolidation (`vector_virtue_composition` semantic + `virtue_vector_key` bijective + `calling_to_virtue_primary`, guarded by `IdentityIntegrity.validate()`; a composition-faithful bijection is impossible — empathy and forgiveness occur only in `mediator`). Divergence uses `contest_ratio = directive_pull / decision_scale` (a proportion, so one threshold generalises across directives), `min_contest_ratio 0.28`, gated to `faction == "echo"`. Suite 1309 → **1384**. All thresholds marked PROPOSED DEFAULT. Note: **[refusal is unreachable in play](refusal-unreachable-in-play.md)** and divergence is effectively single-directive (`seek_signs` asks for what Echoes already do). Open follow-ups: PURSUE encounter-setup freeze (pre-existing, `core/movement/` full-grid flood fills), fear-economy rebalance, dead-config cleanup.

**Status 2026-08-30:** **V2-INFRA-003 is DONE — merged as PR #61, commit `4b45b3e`.** Two halves on
one branch: Half A decomposed `core/runtime/FlowRuntime.gd` from **10,061 lines to 1,972** into 9
controllers, 27 services and 5 snapshot builders, so all **73 dispatch actions have exactly one
owner**; Half B repaired the opening proof spine, so a first session runs from New Game to ordinary
Sanctum navigation. 44 commits. Suite **1,401 → 1,519**.

**No `CombatController` was built, deliberately** — the ownership stop condition was already met, and
three measured blockers are recorded on V2-COMBAT-004.

**97 defect identifiers, each with a recorded outcome** in
`docs/stories/v2-infra-003/defect-register.md`, now a ledger rather than a worklist: 58 fixed, 3 connected
(mechanics that had never run), 6 deleted, 2 disproved, 1 reverted, 6 not a defect, 13 deferred to a
named story, 2 assigned to V2-COMBAT-004, 6 coverage gaps.

**Only one commit moved a recorded value** — two new-save fingerprints, in the commit that stopped
`make_new_save` writing a V1 directive the load repair then rewrote.

Filed elsewhere: D61→V2-SANCTUM-004; D62 and the NPC reaction bands→**V2-INFRA-007 (new)**; D66,
D83, D93, D95, D96→V2-ECONOMY-004; D97 and movement-option starvation→V2-COMBAT-003; the
GUIDE_SPIRIT escort, the zero-damage floor, D59, D60 and four PR-review items→V2-COMBAT-004.

See [what a green suite cannot see](green-suite-cannot-see.md) and
[verify every file:line claim](verify-file-line-claims.md).

**Status 2026-09-11:** **V2-COMBAT-003 is DONE — merged as PR #62, squash commit `80c31c2`.**
Suite **1,519 → 1,613**.

The branch carries **four subjects, not one**, and the PR body must say so:
1. **Arbitration and explanation** — the story's actual scope. `DecisionTrace.gd` and
   `GuidanceContribution.gd`, guidance split into consent × reading, calling-aligned maturity bands.
2. **The terrain rewrite** — moated islands, bridges as their own tile, per-realm board character.
3. **The bridge render fixes** — all three found by the owner's play test, not by the suite:
   `z_index` put the tint over the actors; `bridge_cell_set` painted plateau interiors because a
   bridge rect overlaps the plateaus it joins; density spans ran centre-to-centre. Tinted share of
   the board fell 9.7% → 3.1% on combat and 25.3% → 12.7% on explore, measured over 1,800 boards
   per regime and reproduced by an independent verifier.
4. **Two PRE-EXISTING defects fixed in passing** — neither caused by this story:
   - mid-round wave spawns landed on moated islands (`CombatRoundSpawnService` was byte-identical to
     the branch point; the island rewrite raised it from 1.1% to 30.3% of wave cells, so the branch
     exposed it rather than wrote it). Now 0 of 96,000 stressed spawn cells.
   - a fight where nothing moves could never end (refusal is an absorbing state, `fear_per_round`
     only rises, no round cap existed). Now ends as a **forced retreat that pays nothing** — the
     owner chose retreat over defeat because permadeath is planned. Not observed in play; proven by
     test and measurement only.

**Filed to V2-COMBAT-003.5, all four items:** boards do not vary inside a stage (`encounter_id`
names the stage, from `4b45b3e`); the combat board is too small for its own terrain (12x12 base,
+1 per completed realm, only two realms live so it never exceeds 14x14 — a design question, and the
completed-realm counter is confirmed correct); island SHAPE looks alike across realms; the
`combat_emotion` debug command throws on a field deleted when its feature was deliberately gutted.

See [orchestrator: delegate all repo authoring](orchestrator-delegate-recon.md) — corrected a third
time on this story.

**V2-COMBAT-003 review round (PR #62).** Codex raised three P2 findings. Two were real and fixed; one
was refuted with evidence and nothing changed.
- **Real:** the no-progress stalemate detector could not see a PURIFY_SHRINE's own clock (200 HP,
  5/round drain, limit 15), so it forced a retreat on a fight that was resolving. Fixed by exempting
  the objective. Following the reasoning rather than the single report found a **second instance** —
  GUIDE_SPIRIT in **escort** mode wins by `destination_reached` and advances no watched counter.
  Exempted escort ONLY; protect mode advances `guide_protect_counter`, is visible to the detector,
  and keeps it. A control test asserts protect mode still forces the retreat.
- **Real:** the `guide` debug command wrote `flow_ctx.dev_guidance` from `ui/`. Now dispatches
  `debug.guidance.set` on `DebugController`, shape copied from `debug.charge_pressure.set`.
- **Refuted:** the vector tie-break ranks only four legacy vectors, but no production path produces a
  tied maximum — every `archetype_init` entry has a unique maximum of 60.0, and `accumulate` adds +1
  twice to the starter Echo only. Changing it would have moved initiative order to fix nothing.

**The exemption list is a patch over a missing progress signal.** ENDURE (clock = total rounds, 12) and PURSUE
(clock 12) are also invisible to the detector and safe only by margin against the limit of 15. Raise
PURSUE's `window_turns_max` to 16 and false forced retreats appear with no code change and **no
failing test**. Filed to V2-COMBAT-003.5 with the real fix named: replace the list with a genuine
progress signal so a new objective cannot be forgotten.

Also filed to 003.5: `data/balance.json` documents two different vector tie-break orders and the code
implements neither (nothing reads either comment); and `ui/AGENTS.md` forbids `ui/` from dispatching
while the contract below it names `AppRoot` as the dispatcher — the forbidden list is written for
screens, and should say so.

**Status 2026-09-26:** **V2-COMBAT-003.5 is DONE — merged as PRs #69, #74, #75, #76, #77, #79, #80
(decision #42: one PR per phase, after `/ultrareview` refused an oversized single-PR attempt).**
Builds the movement-style axis (`docs/movement-model.md` section 9) the shared model always
specified but the code never selected, and absorbs everything V2-COMBAT-003 filed forward. Suite
grew across the story; full serial suite green at every phase boundary (only the one known
pre-existing failure, `movement_arbiter/avoid_overcommit_stays_proportionate`, decisions #29/#38,
unrelated to this story, present before it started and still present after).

**Phase 0-3c — movement-style selection + board variety.** `MovementStyleService.gd` (new) scores
the ten styles deterministically per purpose; `BehaviorArbiter`'s `DecisionTrace` now carries
`movement_style`. Fixed the two board-variety defects V2-COMBAT-003 filed forward: `encounter_id`
now names one encounter, not one stage (two fights in the same stage get different boards and
spawn cells); `data.combat.board` range raised 12..22 → 18..28 (measured: 18x18 gives Courage
81 islands per 50 boards, up from 0 at 12x12). Replaced on 2026-12-26 by `side_by_position` 13 to 28 with map rules that
keep the islands on small boards (`CombatBoardRules`).

**Phase 5 — `resist_fear` wired everywhere, 6 mechanical fixes.** The trait had a working
reduction gate but none of its 14 real call sites ever passed the arguments that gate needs — it
did nothing anywhere in the game, not just in combat. Wired through combat (per-hit, near-death)
and 10 previously-inert sites. Plus: dead `shrine_hp_ratio`/`_stationary_rounds` removed,
`_withdraw_cooldown` ordering fixed (decremented before ever checked), `FearReachabilityProbe.gd`
seed-variant fixed, three duplicate `_dominant_key()` copies unified into
`GridService.dominant_key()`, four dead raw-emotion floats removed from the player-facing
snapshot whitelist. Enemy-directive faction gating fixed: the player's directive was biasing
enemy AI scoring too (`CombatTurnContextService.gd`, gated to `faction == "echo"`).

**Phase 6 — the movement-style axis's headline claim didn't fully hold in live play.**
Measured 40 real fights: 3 of 10 styles never occurred (`retreating`'s rarity is expected — it
needs a real collapse state, none occurred in the sample). The other two were real bugs, both
fixed: `lateral` had no live trigger (only ever built for goal types live combat never creates) —
now offers a flanking-cutoff route toward a perceived hostile for any purpose, matching section
9's own "lateral cut-off" reading. `low_exposure` silently collapsed into `safe` on every
hazard-free board (both only weighed exposure/hazard count) — fixed with hostile-distance as a
tiebreak, hazard safety kept as the strict first priority.

**Phase 7-9 — a pre-existing, unrelated bug found during the story's own full-regression pass.**
In GUIDE_SPIRIT escort fights the spirit is built with `is_structure: true`, and
`MovementProfileService.derive_profile()` checked that flag before any capacity override — the
spirit always got capacity 0 and could never move. Broken since a July commit (V2-COMBAT-002
Slice 3), not caused by this story; about half of all GUIDE_SPIRIT fights are escort mode. Fixed
by reordering the check (verified live: escort wins via `spirit_escorted` went 0/11 → 2/11 in an
11-fight sample). A second bug surfaced once capacity was restored: a guarding Echo could block
the spirit's path indefinitely (measured: one fight blocked 20 rounds straight). Routed to
`sr-game-designer` for a design pass (this changes party AI behavior, not just a code fix):
recommended a deterministic yield/swap — every round, if the spirit's planned next cell holds a
living friendly non-structure Echo, the two trade positions as part of the spirit's own
activation, at no cost to the Echo. `game-feel-developer` added a readability requirement (a
repeating unmarked swap reads as "stuck loop," not "party protecting spirit") — one new
`spirit_escort_yield` bark closes it. `qa-verifier`'s independent review of the combined fix found
one adjacent gap (none of the 5 `spirit_*` bark contexts were in `data.voice.bark_tiers`, so they
defaulted to lowest priority and could be silently dropped in a busy round) — fixed by adding all
5 to tier 2. `/ultrareview` on the PR found 2 real nit-severity findings in the swap (a wasted
deep-copy, a duplicate eligibility lookup) — both fixed and independently re-verified.

**Phase 8 — Jeff's own in-game playtest surfaced two more pre-existing, unrelated issues, both
filed as follow-ups (`docs/stories/v2-combat-003.5/followup-tasks.md` #14, #15), not fixed in this story:**
GUIDE_SPIRIT/PURSUE boards on a low-plateau-count virtue (courage — Ashen Hallow, realm.01) look
compact instead of stretched, because `StageTerrain.generate()`'s plateau count/size comes only
from the per-virtue terrain signature with no scaling relative to the board-stretch override; and
the combat camera does not handle a genuinely large stretched board well. Both pre-existing
(V2-STAGE-004-era), neither caused by this story. Jeff confirmed both GUIDE_SPIRIT modes
(protect and escort) work correctly live: bark fires, `GUIDE_SPIRIT escort progress` logs every
round, clean victories.

**15 follow-up tasks filed** in `docs/stories/v2-combat-003.5/followup-tasks.md`, each with a full
opening prompt for a fresh session. Full decision trail (64 entries) in
`docs/stories/v2-combat-003.5/decisions.md`. Every decision routed through Jeff via `AskUserQuestion`;
every build got an independent `qa-verifier` review (builder never self-verifies); killed-agent
tree audits (rate limits hit repeatedly) always found the actual code edits complete —
only the agent's own final report was cut off, never the work itself.

**Status 2026-10-11:** **V2-DIRECTIVE-002 PHASE A is done. The story is NOT done: phases B+C and D are pending.**
Phase A gives one Directive accessor and makes a Directive addable as data only (ANSWERS #81).
- `DirectiveService` static accessors read `stage_context.active_directive_id`. The 4 legacy `flow.active_directive` readers (ContactController, ContactConversationService, SituationEngagementService) now use it. Seek Signs now reaches contact bids (before: always read as Scout). `encounter_approach.directive_id` is now correct.
- Picker and Sanctum lists read the registry. Substring matches on Directive ids are removed. Contact effects moved from `data.contact.directive_effects` to `data.directives.<id>.contact_effects`.
- A malformed Directive entry aborts `load_balance` (`config.balance.directives_invalid`). Save load repair keeps any registry-known id.
- New suite `directive_char` (14 tests, `tests/DirectiveCharacterizationTests.gd`).
- Verification: compile clean. Full serial suite 2043 total, 2042 passed, 1 failed (the known red `movement_arbiter/avoid_overcommit_stays_proportionate`, pace-reward follow-up #11). No fingerprint or baseline moved. Two qa-verifier reviews. Jeff tested in game.
- Record: `docs/stories/v2-directive-002/` (`decisions.md` D-00 to D-22, `follow-ups.md`). Pending: profile interpretation and stage expression (B+C), combat expression (D).

**Status 2026-10-15:** **V2-DIRECTIVE-002 PHASES B+C are built, and Jeff tested and approved them. The story is NOT done: phase D is next.**
PR #107 (branch `claude/v2-directive-002-phase-bc`) is merged (updated 2026-10-17).
- Core: one result per Advance, party stance, exposure map, six stop kinds, counterfactual naming, contact bid scaling by Judgment and fear. New save fields `last_stop`, `travel_why`, `last_effective_steps`, `last_commitment_depth`, `leg_start_length` (additive, repaired on load).
- Snapshot (`flow.stage_explore`): `stop`, `travel_why`, `effective_steps`, `commitment_depth`, `presentation`, `party_preview[].id`. `flow.stage` adds `presentation`. No new action type.
- UI: stop glyph on a card, party card (D-61 to D-64), why card, crossed-out lost steps (red X), motion. Jeff played on 2026-10-14 and 2026-10-15 (D-60, D-63).
- D-65: bend variants V1 to V3 show no effect on naming. V0 kept. No number changed.
- Verification: full serial suite 2192 total, 2191 passed, 1 failed (known red `movement_arbiter/avoid_overcommit_stays_proportionate`). New suites `contact_cfg` and `stage_stop_ui`.
- Open: Jeff's wording in `data/ui/stage_why_text.json`, blank Advance label task, 52% of proposed names dropped by `confirm_walk`, mark PR #107 ready, then phase D.
- Record: `docs/stories/v2-directive-002/` (`decisions.md` D-00 to D-65, `follow-ups.md`).

**Status 2026-10-17:** **V2-DIRECTIVE-002 PHASES B+C are merged. PHASE D is built and committed on draft PR #108 (branch `claude/v2-directive-002-phase-d`, commit 32a55b0). The story is NOT done.**
- Core: combat route scoring reads the Directive `exposure_tolerance` (acceptance = tolerance minus `data.combat.movement.exposure_acceptance.offset`; weight `spatial_utility.directive_exposure_acceptance_weight`; the intent weight `exposure_acceptance` serves action choice only). The Judgment scale on acceptance and on the Directive stop cause shares one floor (`data.combat.movement.directive_judgment`, helper `DirectiveJudgmentScale`). The Directive is the last row of the stop-short causes. One emotional-status reading (`EmotionStatusLean`, larger of fear and base fear) serves movement, stop-short, Judgment pressure, the stage party stance and every snapshot builder. Slice 5 (lean on progress and cohesion weights), slice 6 (`apply_state_steps`) and slice 7 (Standing-scaled style) use `data.combat.movement.felt_state`. Swing budget `interpretation_swing_max` 2.5 with `layer_max.action` and `.stop` 2.0. Judgment is required on the movement path (`missing_judgment`). The divergence check also removes the Directive acceptance part and the stop bias.
- Snapshot and save: no new field, no new action type.
- Tests: new suites `fingerprint_seek` and `felt_state`; 133 registered suites. Probes in `tools/` (`SpatialTermProbe`, `ExposureChoiceBoards`, `ExposureCaptureArbiter`); seam `FlowRuntime.behavior_module_factory` (unset in play).
- Open: full serial suite result, Notion copy of D-69 to D-91 (needs Jeff's yes), stale numbers in the `AGENTS.md` and shard-script comments (needs Jeff's yes), mark PR #108 ready, Jeff merges. COMBAT-004 planning resumes after.
- Record: `docs/stories/v2-directive-002/` (`decisions.md` D-00 to D-91, `phase-d-design.md`, `phase-d-design-5-7.md`, `phase-d-numbers.md`, `follow-ups.md`).

**Status 2026-10-19:** **V2-DIRECTIVE-002 is DONE.** Phases A to D and group A are merged (PR #106, #107, #108, #118); the cleanup PRs #119 to #123 are merged.
- Group A (PR #118): the emotional status is now the one reading in the last combat readers. `EmotionStatusLean.curved_afraid` (curve exponent `data.actor.afraid_curve_exponent`, composure applied once) feeds the action layer (`fear_active_dampen`, `data.actor.state_action_points`, Aduro `afraid_points_override`, Calling `afraid_signature`), style (`follow_through_bias`), initiative (`CombatState.initiative_cfg`) and the bark triggers. Composure is computed before the movement profile (`MaturityExpressionService.composure_of`). One Echo gate (`EmotionStatusLean.is_echo`). The divergence check removes all five Directive spatial terms. The resolve screen keeps the fear from before the fight (`EncounterContext.pre_encounter_fear`). Removed keys: `fear_move_bonus`, `morale_action_muls`, `morale_bias`, `by_morale_tier`, `broken_morale_overrides`, `composure_default`.
- Cleanup PRs: tests and save-artifact helpers (#119); probe stop summary and ceiling keys (#120); curve exponent runtime check, ladder-based fit band, Directive nits, keeper intro fear (#121); routine bark cooldown by status (`data.maturity_expression.routine_bark`, #122); stop-short cause clause joins the reason line, final wording and chip words (#123).
- Open follow-ups are in `docs/stories/v2-directive-002/follow-ups.md`. V2-ECONOMY-004 is the next story; V2-COMBAT-004 comes later, after V2-INFRA-004.
- Record: `docs/stories/v2-directive-002/` (`decisions.md` D-00 to D-108, `group-a-design.md`, `follow-ups.md`).

**Status 2026-10-27:** **V2-ECONOMY-004 PART A is built through Phase 7 (steps 7.A to 7.D: the packs, encounter pay, the standoff; see the Phase 7 block below) on branch `claude/v2-economy-004-material-split-24c3be`. QA of 6.1 to 6.3 is done (D-110); 6.4, 6.5 and Phase 7 have no final QA record yet. It is NOT merged: Jeff plays the result before the PR (D-96). Part B (item costs) is built (see the inventory block below); the Step 5 QA fixes are not committed yet.**
- Ase and Ekwan are separate sources. Stage Ase = `data.rewards.objective_weights` summed over COMPLETED objectives (pursue 16, combat 20, recover 24, protect 24, endure 28, shrine 30, guide_spirit 32, boss 0) x realm scale x replay factor, rounded once. Stage Ekwan = `data.rewards.objective_ekwan` (pursue 2, combat 2, protect 3, guide_spirit 3, endure 4, recover 5, shrine 6, boss 0), same factors. Fights pay no Ekwan (ANSWERS #84). A normal fight now pays 6 Ase into the packs (Phase 7, below). An objective fight pays only its objective weight. A defeat pays `defeat_factor` (0.25) of the fought objective's weight and loses the unsettled packs (Phase 7).
- Realm scale: 1.00 for `realm.01`, 1.25 for `realm.02`, +0.25 per later realm. Replay factor: flat 0.35 when `run_count` is above 0. Removed with a full audit: enemy, virtue and pace Ase bonuses, the redo ladder, `ekwan_base_factor`, `ekwan_shrine_multiplier`.
- Stipend: 2 Ase per Echo home at the stage end, cap 10 (cap 5 on a replay), paid once per stage. "Home" means not dead. A retreat pays none.
- Settle on leaving (Phase 6, D-104 to D-106): only a return home settles. After the escape succeeds, `StageSettlementService.settle_leave` makes ONE roll (`stage.settle.<stage_id>.<run_count>.<settle_count>`) over all unsettled rows of the packs (Phase 7; in Phase 6 it read the completed objectives). Odds are weights in `data.rewards.carry_odds` (none 50, some 30, all 20); shares are in `data.rewards.carry_shares` (0, 0.5, 1.0). Scout (`intel_retention_bonus`) shifts the odds (about 40/36/24) and never pays above 100%. Ase and Ekwan share the roll. The unrolled share is lost for good (D-105). Each settled row gets `settled` and `settled_share` (Phase 6 put these marks on the objectives; Phase 7 moved them to the rows); the stage record gets `settled_ase`, `settled_ekwan`, `settle_count`. The stage end pays only unsettled rows plus the stipend. A replay rebuilds the objectives, so the marks reset. A missing or malformed `carry_odds` or `carry_shares` logs `economy.settle.config_error` and settles nothing. `settle_leave` logs `economy.settle.leave` (roll, outcome, marks).
- Retreat back to the path (Phase 6, D-106, D-109, D-110): a successful combat retreat settles nothing, costs 10 Ase and one turn (`turn_count` + 1) and shows the `retreat_return` card (`stage.retreat_return`, button `Leave`). A normal fight is marked passed with `retreat_pass_turn` and returns on a later turn (`has_retreat_pass_waiting` parks one turn when it is the only target left). An objective fight stays open and is offered again at once (`explore_map.retreat_reoffer_id`). The retreat roll key is `encounter.retreat.<id>.<run_count>.<turn_count>.<attempt>` with a saved stage field `retreat_attempts`; a reload gives the same result. The forced retreat is no longer a Sanctum exit: since Phase 7 it is a standoff.
- No percent and no odds appear in any snapshot the player sees: the return card carries `settle_outcome` (none, some, all, nothing_new) and the retreat card carries `retreat_outcome` and `can_reenter`. New roll keys: `stage.settle.*` and the new `encounter.retreat.*` shape.
- Removed in Phase 6 (clean break, saves are disposable): `carried_ase`, `carried_ekwan`, `data.rewards.partial_intel_reward_factor`, the action `stage.confirm_return_home` (step 5.14), `carry_retreat_preview`, `retreat_tier_label`, the `partial_cause` parameter and the `carried_advance` row. `carry_plan` and `carry_home` became `settle_plan` and `settle_leave`. Dispatch action guard count in Phase 6: 78; Phase 7 raised it to 79 (`flow_transaction/dispatch_action_count_is_79`). V2-ITEM-001a raised it to 82 (`inventory.discard.apply`, `debug.inventory.produce`, `inventory.move.apply`). V2-ECONOMY-004 Part B raised it to 83 (`debug.recipe.run`; the guard is now `flow_transaction/dispatch_action_count_is_83`).
- Removed (tech debt round 8.A, follow-up 33): `retreat_success_pct` in the encounter snapshot and `cta.retreat.success_pct`. The `encounter.retreat` handler computes the chance in core with `RetreatService.chance_tier`, the function that decides whether the snapshot offers `cta.retreat`. A hand-sent retreat from a party with no AGI tier uses chance 0 (follow-up 57).
- Tech debt round 8.A/8.B (D-121): `flow.complete_stage` re-checks `ObjectiveModel.stage_completable` and refuses with log `stage.complete.refused` (follow-up 25). The fight win card carries core `ase_gathered` (follow-up 50). `TIER_PASSED_OBJECTIVE` is now `TIER_PASSED_FIGHT`, key `state.tier_passed_fight` (follow-up 34). `ActiveStageService.get_stage_base_reward` is removed. `stage.ignore_situation` clears `retreat_pass_turn`. Hardware Back with the return confirmation open closes it (`ModalHost.handle_go_back`). Guard count unchanged (no new action).
- Rank: score = 0.40 win + 0.40 home share + 0.20 pace (`data.rewards.rank_points`). Any death caps the rank at A. The replay factor does not touch the rank. S is allowed on a replay. A defeat is F. `pace_state` follows the pace fraction (full to 1.1 x par, none from 1.6 x par).
- Summon price rises with the village: Echo 2 to 14 pay 60, 60, 70, 85, 100, 120, 145, 175, 210, 250, 300, 360, 430, flat after 14. Called adds 90, chosen adds 340. Only `uncalled` is enabled (`data.summoning.grade_enabled`). Skill unlock costs 60 Ase for all 14 skills.
- Retreat in a fight costs 10 Ase and is denied when the balance is lower. `stage.return_home` is free.
- A stage completes when every required objective is completed and at least one non-boss objective is completed (`ObjectiveModel.stage_completable`). `guide_spirit` is required. Only `pursue` is optional. The boss stub pays 0 and stays out of the objectives total.
- Config only (step 5.13): `RewardCalc.cfg_num` reads every numeric `data.rewards` key. A missing key logs an error and returns a neutral value. No design number has a code default.
- New save fields (additive): `ui_flags.result_ledger_seen`; stage `settled_ase`, `settled_ekwan`, `settle_count`, `retreat_attempts`, `lost_echo_names`; objective `settled`, `settled_share` (Phase 7 moved them to the earnings rows); situation `retreat_pass_turn`. New action `resolve.ledger.mark_seen`. Fingerprints re-recorded with one named cause each (D-26, D-34, D-86, D-89, D-93, D-101).
- NOT built: permadeath (D-66, ANSWERS #85); deaths in a CHOSEN retreat are not recorded (a standoff records them since Phase 7); the vow stage-entry check re-runs after every `situation_result` card (compliance may be over-counted; follow-up 35); a hand-sent `flow.complete_stage` is not re-validated (follow-up 25); Phase 6 player strings are Jeff's (D-107, D-111); gaps are listed in `handoff.md`. Follow-ups 1 to 46: `docs/stories/v2-economy-004/follow-ups.md`.
- Record: `docs/stories/v2-economy-004/` (`decisions.md` D-01 to D-118, `handoff.md`, `follow-ups.md`).

**Phase 7 (2026-10-27, steps 7.A to 7.D; D-113 to D-118, ANSWERS #86 and #87; not merged, no final QA record):**
- The packs. Every earning on a path is a row in the stage field `earnings` (list). Row keys (11): `id`, `source`, `kind`, `ase`, `ekwan`, `scaled`, `keep_on_defeat`, `settled`, `settled_share`, `lost`, `items` (reserved, empty). The row holds the BASE weight; the payers multiply the SUM of unsettled scaled rows by realm scale and replay factor and round once. Ids are the exactly-once stamp: `obj:<stage.index>:<position>` (objective), `enc:<situation_id>` (normal fight), `enc:<situation_id>:claimant` (hostile-Claimant fight), `found:<situation_id>` (money or good Claimant). A row with 0 Ase and 0 Ekwan is not written. A new stage (replay) starts with `earnings: []`. `SaveService` repair defaults a missing field to `[]`. A new source adds a row and no new payout path (ANSWERS #87).
- `core/economy/EarningsService.gd` (new, pure statics): `make_row`, `rows_of`, `row_of`, `has_row`, `add_row` (idempotent by id), `unsettled`, `sums`, `plan` (also returns `sources`: objective, encounter, found), `mark_settled`, `mark_lost`, `objective_id`, `objective_row`, `record_objective`, `record_fight`, `record_found`, `ensure_objective_rows` (safety net: logs `economy.earnings.missing_row` at warn level and writes the row). Three `completed = true` sites call `record_objective`. `RewardCalc.type_weight` and `RewardCalc.encounter_weight` are the weight lookups; `RewardCalc.unsettled` was removed.
- Encounter pay (D-115): a won normal fight and a won hostile-Claimant forced fight each add ONE row of 6 Ase (`data.rewards.encounter_weights.fight`), Ase only, no Ekwan. An objective fight adds no fight row. A retreat or a standoff adds none. Found Ase (a money situation, a good Claimant) no longer pays the balance: it adds a `found:` row that takes the realm scale and the replay factor (good Claimant base: `data.rewards.contact_claimant_good_ase`). Rank is not changed by these earnings. Nothing reaches the balance until a leave settles it or the path end banks it.
- Defeat loses the unsettled packs EVERY time (`ActiveStageService.lose_unsettled_packs`, called from `FlowEncounterState.build_final_snapshot`): each unsettled row gets `lost: true`; a repeat marks nothing; rows gathered later are lost by the next defeat. Only the small objective consolation keeps its once-only stamp (`consolation_paid`) and still pays the balance at once. A defeat that lost something adds a ledger row `packs_lost` (delta 0, params `lost_ase`, `lost_ekwan`, scaled amount above 0 only).
- `ActiveStageService.record_fight_earnings(flow_ctx, claimant, t)` writes the fight row (false for an objective fight).
- Standoff (D-116, D-118): a fight with no progress for `no_progress_round_limit` rounds (15) is a standoff, not a death and not a defeat. `FlowRuntime._resolve_forced_retreat` builds the `standoff` card and `stage.standoff_return` returns the party to the path. It costs one turn (`apply_retreat_return` with `standoff`), no Ase, no withdrawal bonus, no vow release. The packs stay whole and unsettled. The fight is marked `passed` with `retreat_pass_turn` (both kinds) and returns on a LATER turn (Tier 4 of `find_explore_target`). The situation field `standoff_count` counts them. The first card has one button (`Back to the path`); from the second a `To the Sanctum` button joins (`can_go_sanctum`). It sets the volatile `FlowContext.pending_return_confirm`; the explore snapshot then carries `return_confirm_requested: true` (key present only when true); the escape check and the settle roll stay in `stage.return_home`. Deaths before and in the stalled fight are recorded (`record_fight_deaths`) and count for the tally. The card names the cause (`froze`, `blocked`, `unknown`) only when a recorded event backs it.
- Fear (D-118, orchestrator default pending Jeff's play test): the standoff first writes the fight's final fear and morale back to the roster (`FlowEncounterState.sync_emotion_to_roster`, one helper shared with the ending fight). On the FIRST standoff of a fight, each party Echo that refused loses `standoff_fear_drop` (10) fear once; the card names the calmed Echoes only when fear really fell.
- Warning (round snapshot, always present): `stall_level` 0, 1 or 2 (from the quiet streak against `no_progress_round_limit` and the two fractions; no number reaches the snapshot), `stall_froze_name`, and `stalled_before` (prebattle). New `StandoffService` (`core/realms/StandoffService.gd`; `record_round`, `resolve`) keeps a non-saved `EncounterContext.stall_record`. `EncounterContext.packs_lost` holds the amounts a defeat just lost.
- New config keys (PROPOSED DEFAULTS; `mid-game-designer` tunes): `data.rewards.encounter_weights.fight` = 6; `data.combat.stalemate.warn_level1_fraction` 0.5; `warn_level2_fraction` 0.8; `standoff_fear_drop` 10. The 7.C step changed the TEXT of two comment keys in `data/balance.json` only.
- New and removed: new fields stage `earnings`, situation `standoff_count`, durable result `outcome` and `source` value `standoff`. New action `stage.standoff_return` (owner `VentureController.handle_standoff_return`). The run type `forced_retreat` and its card are gone from `core/` and `ui/`. The test `retreat/forced_retreat_still_ends_at_sanctum` was replaced. Guard count 79 (82 since V2-ITEM-001a, 83 since ECONOMY-004 Part B). Fingerprint `snapshot_fingerprint/stage_explore` was re-recorded once (cause: new key `carry_home_preview.gathered`).
- Facts (7.S, READ and TESTED): a path has NO turn limit. Passive income (`economy.settle_time`) pays by clock time (capped 3600 s per settle), not by turns. A stalled fight rerun with unchanged inputs gives the same trace. The extra turn changes the next escape roll key.
- Snapshots: `carry_home_preview.gathered` `{ ase, ekwan, rows, has_fight_rows, has_found_rows }`; fight win card gets a `reward_breakdown` row (cause `encounter_gathered`, `ase_awarded` stays 0); money and good-Claimant cards carry `ase_gathered` (`ase_awarded` 0); path-end ledger splits into `objectives_overcome`, `encounters_overcome`, `found_banked`; the leave card shows `nothing_overcome_yet` only when nothing was gathered, overcome or settled. Event cards show BASE amounts (assumption, follow-up 55).
- UI (7.D): `StandoffPresentation` (new), `ResolveScreen._render_standoff`, board warning pill with one bark, prebattle line, `StageExploreScreen._sync_return_confirm`, packs line on the return confirmation. The mid-stage `step.parallel()` error was fixed in commit 95d54bd. Two core labels `Return to Stage` became `Back to the path` in the same commit.
- Copy: `phase7-copy-final.md` is AGENT-WRITTEN in Jeff's tone (D-117). Jeff may edit after the play test. The standoff, warning, prebattle, packs, defeat and situation lines come from it.
- Open play test items: see `handoff.md` (fear write-back D-118, warning wording, the strength of the quiet-round wait, repeat hints).
- Still not built (feel review): hold-then-cross-fade, vignette, fast-forward of quiet rounds (follow-ups 51, 52). Follow-ups 49 to 56 were added for Phase 7.

**Status 2026-11-08:** (removed reports: `git show 11d566f:docs/stories/v2-item-001/<file name>`) **V2-ITEM-001a is built and approved by Jeff after his play test (D-53). Sharded suite 2735 of 2735 (the figure is the expected total in `step8-ui-build.md`; the raw `COMBINED:` line is in the main chat, not in the repo). Not merged at the time of writing: the main chat commits, pushes and marks the PR ready, and Jeff merges.** Record: `docs/stories/v2-item-001/` (`decisions.md` D-01 to D-53, `handoff.md`, QA reports `step6-qa-report.md` to `step10-qa-report.md`, `playtest-plan.md`).
- What it is: two item containers and the packs rules for items. The Sanctum inventory (player word: Storehouse) and the party pack (player word: Travel pack). Gear and relics are unique pieces; consumables and materials are stacks. Items are a new kind of row in the earnings packs (`source: item`). No real item exists yet: `data.inventory.definitions` is empty and a debug producer adds placeholder items (D-18: 001a is the containers; the Echo choice is 001b).
- Where the code lives: `core/inventory/InventoryService.gd` (containers, slots, intake, moves, discards), `core/inventory/InventoryRules.gd` (screen rules, the one-discard mark, the `data.inventory` builder), `core/runtime/controllers/InventoryController.gd` (actions), `core/economy/EarningsService.gd` (`record_item`, `open_item_rows`, `held_fates_of`), `core/economy/StageSettlementService.gd` (leave draws, path end), `core/realms/ActiveStageService.gd` (`record_found_items`, defeat), `core/config/ConfigService.gd` (`get_inventory_cfg`), `data/balance.json` (`data.inventory`). UI: `ui/components/InventoryPanels.*`, `PartyPackButton.*`, `ItemTile.*`, `ItemSlot.*`, `ItemResultRow.*`, `ItemMovePlan.gd`, `ItemUiText.gd` and `ui/overlays/ItemDiscardModal.*`, plus changes to `SanctumShell`, `RealmShell`, `EchoPartyScreen`, `StageExploreScreen`, `ResolveScreen`, `ReturnHomeModal`.
- Slots (D-37, D-33, D-34): every entry has a saved integer `slot` in its container. A move or an intake takes the first free slot unless a target slot is given. A move onto an occupied slot is refused (`slot_taken`); there is no swap. A stack dropped on a same-type stack merges up to the stack limit. A stack fills one slot. The player reorders by moving into an empty slot.
- Rules that hold (decisions): nothing moves by itself (D-42). Moves and unlimited discards work on the Sanctum and party prep screens, also while a saved path is live (D-40). On the path view nothing moves, and ONE discard per path is allowed, on a pack entry only (D-33, D-21). The mark `stage.discard_used` is saved and is cleared by a successful early leave, a defeat and the path-end settlement. A new find that survives a path end or an early leave lands in the pack, never in the Sanctum (D-49, intake mode `pack_only`). Carried pieces (in the pack from an earlier path) are drawn again on every early leave and lost on defeat (D-19, D-20, D-22). The early-leave draw is one draw per entry on a new stream `inventory.leave.<stage_id>.<run_count>.<settle_count>.<row|held>.<id>`; the `stage.settle` stream did not change. A carried stack is named by its type and its order among carried stacks of that type, not by its slot (D-43). The pack never holds more entries than its size (D-46, D-47). The pack has no mechanical penalty (D-36). A pack shrink rule is NOT built (D-41).
- Config `data.inventory` (PROVISIONAL numbers, D-25, D-34): `unique_cap` 20, `pack_capacity` 4, `stack_limit_default` 20, `warn_room_at` 2, `warn_pack_free_at` 1, `mark_count` 6, `kinds_enabled`, `grades` (empty), `recycle_yield_ekwan` (empty), `definitions` (empty), `recipes` (empty; recipe price records, read through `ConfigService.get_recipes_cfg`). Read through `ConfigService.get_inventory_cfg`. Tests use their own config.
- Save (additive, no repair for old saves, D-38, ANSWERS #88): block `inventory { version, next_seq, items, stacks, pack, pack_stacks }`; each entry has `slot`; stage fields `held_fates` and `discard_used`; item rows in `stage.earnings` (`source: item`, `items` holds one entry, 0 Ase and 0 Ekwan).
- Snapshots: `data.inventory` (Sanctum, party prep, path view) with `unique_cap`, `pack_capacity`, `sanctum_used`, `sanctum_room`, `pack_count`, `pack_free`, `pack_load`, `warn`, rows `items`, `stacks`, `pack`, `pack_stacks` (each with `name` and `slot`), the `path` key only in the path view, and the one-shot `refused` `{ action, reason }` (see CONVENTIONS, last section). Result rows `data.items.kept` and `data.items.lost` on the leave, defeat and stage-clear cards, and `carry_home_preview.items_at_risk`; a row has `type_id`, `kind`, `grade`, `quantity`, `source` (`held` or `gathered`), `mark_index`, `name` (only when the type has a definition), `reason_key`. Per D-28 these keys appear only when they hold something; `data.inventory` is always present on `flow.echo_party` (D-29) and `flow.stage_explore` (D-43).
- Actions: `inventory.move.apply` and `inventory.discard.apply` (owner `InventoryController`, per-row, not snapshot slots), and the debug action `debug.inventory.produce` (owner `DebugController`; F1 console command `inventory produce [direct|gather]`; debug builds only; reads `tests/fixtures/inventory_placeholders.json`, D-27). Dispatch guard count 82 (was 79); 83 after ECONOMY-004 Part B added `debug.recipe.run` (owner `DebugController`; F1 console `recipe check|pay <type_id> <grade|ungraded> [make|upgrade]`; debug builds only; reads `tests/fixtures/recipe_placeholders.json` and `inventory_placeholders.json`). V2-ITEM-001b C8 raised the guard to 90 (`flow_transaction/dispatch_action_count_is_90`): seven `pickup.*` labels (`pickup.skip|select|continue`, `pickup.swap.start|pick|confirm|cancel`), owner `PickupController`, session in the volatile `FlowContext.pickup_session`. C10 raised it to 92 (`flow_transaction/dispatch_action_count_is_92`): the debug labels `debug.pickup.scene.check` and `debug.pickup.scene.apply` (owner `DebugController`).
- UI rules: panels are UI-local (no flow state, no snapshot type); each panel opens alone and none starts open (D-33, D-35). All item text is in `ui/components/ItemUiText.gd`; each line carries `# APPROVED (Jeff 2026-11-08)`; the fixture `tests/fixtures/ItemUiApprovedCopy.json` (60 keys) and the test `inventory_ui/approved_copy_matches_the_fixture_word_for_word` fail when a line changes without a new approval (ANSWERS #89, D-51).
- Tests: eight new suites registered: `item_packs_char` (11), `inventory_save` (15), `inventory_service` (22), `item_packs` (30), `inventory_actions` (25), `inventory_moves` (14), `inventory_paths` (29), `inventory_ui` (43); 189 tests (counted from `runner.register_test` lines). Registered suites: 137 at the base commit `047c7ec`, 146 at that time (158 after V2-ITEM-001b C12; see AGENTS.md) (`ui/AppRoot.gd`, AGENTS.md, `scripts/check-shard-map.sh`); the new one is `recipe_cost` (ECONOMY-004 Part B, 24 tests). Fixtures: `tests/fixtures/InventoryUIFixtures.gd`, `tests/fixtures/ItemUiApprovedCopy.json`, `tests/fixtures/inventory_placeholders.json`. The fingerprint projections of `snapshot_fingerprint` erase `data.inventory` for `flow.sanctum` and `flow.stage_explore` (D-27); no recorded hash moved.
- NOT built (deferred, see `handoff.md`): finds on a path are not drawn in the pack panel (F8-02, D-48, finds story ITEM-002 and 001b); the Echo choice, the left list and the keeper swap (001b); the pack shrink rule (D-41); recycle (ITEM-004); crafting itself (item consumption, the screen and the held-item check: ECONOMY-003); the item catalogue (ITEM-002); grades (ITEM-005); Jeff's larger UX redesign (panel placement, small text, F11-03, F11-04).

**Status 2026-11-15, V2-ITEM-001b backend (steps C0 to C12) built; UI steps U1 to U12 not started.** Story record: `docs/stories/v2-item-001b/` (`decisions.md`, `handoff.md`, `follow-ups.md`, `pick-numbers.md`). Design: `docs/inventory-and-items-design.md`. Contract: the section "Pickup event (V2-ITEM-001b)" at the end of `CONVENTIONS.md`.
- What it is: after a won fight with finds, an event runs on the combat board before Resolve. The snapshot type is `flow.pickup` (no machine state). One standing Echo is drawn as the chooser and picks by its own traits; a frozen chooser takes nothing; the Keeper has one swap per path when the pack is full. The reaction is a class only (`plus`, `none`, `minus`).
- Where the code lives: `core/inventory/` (`FindsRules`, `PickupFinds`, `PickupPick`, `PickupChooser`, `PickupCase`, `PickupSwapRules`, `PickupPlacement` (board tiles, D-72), `PickupEventService`, `PickupDebug`), `core/state/flow/states/venture/PickupSnapshotBuilder.gd`, `core/runtime/controllers/PickupController.gd`, `FlowRuntime._open_pickup_event`, `PendingResultService` (hold rule, board keys), Resolve block 18.
- Config: `data.inventory` keys `finds_cap_by_realm_scale`, `finds_chance`, `pick` (`sense_base` 0.0 after probe P2, D-67), `pickup` (`severe_from_status`, `placement.near/far/spacing/entry_offset`, `camera.floor_zoom/margin_px/tween_seconds`, `pointer_look.path/tables/mote`, D-77). `confirm_leave_items` per Directive (`DirectiveService.confirms_leave_items`).
- Save: `stage.pickup` (record; `phase` idle or done) and `stage.swap_used`, both lazy and erased at a path end. Pending result adds `terrain`, `placement_seed` (String) and `bounds` (D-66). Nothing else is saved; `FlowContext.pickup_session` and `pickup_armed` are volatile.
- Actions: seven `pickup.*` (owner `PickupController`; `pickup.select` and `pickup.swap.pick` are per-row) and two debug actions (`debug.pickup.scene.check`, `debug.pickup.scene.apply`). Dispatch guard 92. Debug producer: `debug.inventory.produce` modes `event` and `arm`.
- Tests: 12 suites: `pickup_char`, `finds_rules`, `directive_leave_flag`, `pickup_pick`, `pickup_rules`, `pickup_state`, `pickup_snapshot`, `pickup_actions`, `pickup_flow`, `pickup_debug`, `pickup_probe` (env-gated probes P1 to P3) and `pickup_unwired`. The runner has 158 registered suites (157 in 13 shards, 1 merge suite).
- Unwired register: `follow-ups.md` rows 1 to 18, each with a `# UNWIRED (target: ...)` marker in `core/` where it has a code site (rows 8, 14 and 15 are exempt: no code site). Real play never opens the event until V2-ITEM-002 gives real finds.

**Status 2026-12-23, V2-BOND-004 (one bond system and the bond stop on the path): Phases A to D are merged (PRs #150, #151, #152, #154). Phase E is PR #156: docs, cleanup and the rite warning (D-190). Follow-up story: V2-BOND-005.** Story record: `docs/stories/v2-bond-004/`. Explanation: `docs/bond-system.md`. Contracts: `CONVENTIONS.md`, sections "BondService" and "Bond stop on the path".
- What exists: `core/sanctum/BondService.gd` (Ask, Resolve, Apply; it replaced `SocialGraphService`), `BondConsequenceService` (runs the Outcome for combat and the path), `BondCardChanges` (Resolve card rows), `core/realms/StageBondInterrupt.gd` (distress stop, Go back or Keep going, override, bench).
- Save: `sanctum.bonds` pair records (`met` replaced `party_encounters`; `marks` and `mark_seq` hold left-behind and break-away marks). Path keys live in `explore_map`.
- Config: `data.sanctum.bond_triggers`, `bond_thresholds`, `bond_tier_cuts`, `bond_limits`, `bond_pull`, `bond_situations`; `data.stages.bond_interrupt`.
- Rules for later stories: write bonds only through `BondService` Apply. Give each automatic change an `event_key` and share one `budget` for each dispatch (floor -60, cap 25). Add a new situation to `resolve`. Never save tier or type. Take bond level words from `BondService`; `ui/` types none. A pair meets on stage entry, not on a party toggle.
- Not built: rupture and repair (V2-BOND-003). Nine `bond_triggers` keys have no reader.

**Status 2026-12-29, V2-PROG-017 (lasting Echo health): merged (PR #160).** Story record: `docs/stories/v2-prog-017/`. Contract: `CONVENTIONS.md`, section "Lasting Echo health".
- What exists: `core/sanctum/HealthService.gd` (one stored health per Echo; healing, falls, path losses, stop rolls), `ui/components/HealthBar.tscn` (the one shared bar), damage numbers on the fight tokens.
- Not built here: permadeath (V2-INFRA-005, replaces `HealthService.apply_fall`), walking away (V2-EMOTION-004), healing items, effects of institutions and house conditions on healing and max health (they change `heal_elapsed` `rate_mul` and `max_of`).
- Open for the balance work: healing of 2% per minute is a starting value (D-30), and enemy strength was not changed.
