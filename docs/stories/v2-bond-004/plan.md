# V2-BOND-004: build plan (one bond system, then the stage rescue and abandon choice)

Written in STE. Decisions: `docs/stories/v2-bond-004/decisions.md` D-01 to D-36 (Jeff, 2026-12-11). Project-wide: ANSWERS #94.
All numbers are PROPOSED DEFAULTS. All player lines are AGENT-WRITTEN until Jeff approves them (ANSWERS #89).
Nothing below is built yet. Jeff judges scope at this plan.

## PROGRESS (live; the main chat updates this after every step; last update 2026-12-12)
Legend: [x] done and checked, [~] built, waiting for proof or review, [ ] not started. Committed on the branch; Phase A pull request #150 is open (github.com/JeffGya/echoes-vnext/pull/150). Phase B work is on branch `claude/echoes-v2-bond-004-phase-b`.

Phase 0
- [x] P0 feasibility. Report in `p0-feasibility.md`; answers recorded as D-38 to D-45.
- [x] P1 numbers. Report in `p1-numbers.md`; answers D-37, D-44 to D-47, D-50.
- [x] P2 mockup: v4 LOCKED and APPROVED by Jeff 2026-12-11 (`mockups/v4/`; decisions D-58 to D-63). Scope: build all of it including general stage UI changes (D-63). Crossing glow still undecided. Art list and prompts still to come (artist). COMMITTED (d230e3fa).
- [x] Art list: written by the artist (`art-list.md`, 2026-12-11). Jeff: crossing glow KEPT (D-64); UI art comes later, so the build uses placeholder files with final names and a solid border for the rite box (D-65); tag and pill text 14 px and ink waiting ring decided by main chat as recommended (Jeff may change). Real art is Jeff's job later; swap is a same-name file.
- [~] P2 (old note, history): v4 after picks D-58 to D-61; v1 rejected v1 rejected (not like the game). v2 reviewed by Jeff 2026-12-11: layout accepted, 12 changes (D-55); bond lines removed everywhere. v3 revision in progress (`mockups/v3/`), must use the real Resolve, Sanctum and combat screens. Sanctum spacing cut (D-55 k). Animation and keyboard not checked by the agent. Look in `mockup-look.md`. Art list comes after the mockup is approved.
- [x] P3 commit of docs: done (f27a609d and later).

Phase A (behaviour-neutral)
- [x] A0 `bond_char` suite: 25 tests, all pass.
- [x] A1 `BondService` Ask face, `get_bond_cfg`, tier cut keys, suite `bond_system`.
- [x] A2 readers moved: conversation, rite rival count, two party-row builders. Three A0 assertions changed, all "now follows config".
- [x] A3 readers moved: Judgment bond term, combat bond bias and style pressure. 15 fingerprint and baseline suites run one by one: all pass, tree unchanged.
- [x] A4 writers moved: recruit, vow, contact, rite, party met. Resolve and Apply faces built. `weave_thread_char` 52/52 pass.
- [x] A5 pair record fields and `met` fold: 14 short suites pass; main chat ran snapshot_fingerprint 2/2, fingerprint_combat, fingerprint_determinism_combat, fingerprint_protect, combat_baseline 18/18, stage 10/10: all pass, no recorded value moved. COMMITTED with A0 to A4 as one commit (A0-A5). `party_encounters` removed; old saves not migrated (new save needed for the Phase A playtest). Decided: duplicate event blocking only with `once: true` (option A); party row order for same-tier partners may now follow bond order (accepted as part of A5 cause).
- [x] A6 `BondConsequenceService` becomes a caller (6a triggers, 6b aftermath, 6c rival seeds): 9 short suites pass; 5400-case parity test against a frozen copy of the old code (mutation check fails as it should); main chat ran the 15 fingerprint and baseline suites one by one: all 0 failed, code diff hash unchanged by the run. Combat events now store `reason` and `event_key` "combat.triggers" in the pair events ring; no fingerprint moved. COMMITTED.
- [x] A7 delete `SocialGraphService` and old getters: 14 short suites pass; main chat ran 7 fingerprint and baseline suites one by one, all 0 failed, code hash unchanged. `SocialGraphService.gd` deleted, callers and tests moved, CONVENTIONS and canon-index minimally corrected (full rewrite in Phase E). Two unwired prototype files stay broken (D-62, note in Phase E). COMMITTED (5b6cad72). Commits: f27a609d docs, c4df363e A0-A5, 85222530 A6, 5b6cad72 A7, d230e3fa mockups and docs.
- [x] A8 DONE and COMMITTED (fixes: F2, F4, met-only combat test; `snapshot_fingerprint` 2/2, code hash unchanged). QA of the combined tree (qa-verifier, opus): verdict: no moved strength, emotion, recovery, RNG or combat value; 15 short suites pass. Findings: F1 same-tier party row order may change (Jeff accepts, D-66); F2 `bond_tier_cuts` reaches no production reader; F3 old saves show no bond rows (new game needed for the playtest); F4 one A0 contact assertion lost coverage plus stale labels; F5 docs name deleted classes (Phase E); F6 unused Ask functions are Phase C scaffolding. Fixes for F2, F4 and a combat-with-met-only test are in progress (sonnet agent).
- [x] Temporary bond ledger dump (committed d3666651, remove at story close: `grep -rn "TEMP V2-BOND-004 ledger" core tests`). [x] Jeff's Phase A playtest ACCEPTED 2026-12-12 (D-67; scenarios 1, 2, 6, 8, 9, 10, 11 played, 3 in part; 4, 5, 7, 12 and the `main` diff skipped by Jeff). [x] Phase A pull request #150 OPEN (2026-12-12), not merged. Phase B started: B1 proposal in progress (opus, analysis only).

Phase B: [x] B1 recovery compose DONE and COMMITTED (recovery_compose 10/10, bond_char 25, bond_system 30, bond_trigger 8, sanctum_pulse 13, institution 14, save_integrity 22, vow 29; main chat ran venture_char 17, retreat 45, continuity 9, snapshot_fingerprint 2, combat_baseline 18, fingerprint_combat 1: all 0 failed, tree hash unchanged; D-68, D-70, D-71), [x] B2 floor -60 and per-dispatch cap 25 DONE and COMMITTED (bond_system 39, bond_char 25 +11 short suites; main chat ran 10 fingerprint/baseline/stage/weave_thread_char/echo_party/conversation_repair suites: all 0 failed, hash unchanged; moved: rite -80 test, 240 of 5400 parity cases, cause D-25/D-44; Phase C must share one budget when rescue/abandon and combat write one pair in a dispatch), [x] B3 `met` = deployed together DONE and COMMITTED (bond_system 45, bond_char 25 + 12 short suites; main chat ran 11 long suites incl. fingerprints, combat_baseline, stage, seam, pickup_debug: all 0 failed, hash unchanged; D-72). Phase B complete. Phase C must add rescue/abandon keys to `BondService.VISIBLE_EVENT_KEYS`.
Phase C: [x] C0 refusal getter DONE and COMMITTED (expr 40 incl. 960-case parity test + mutation check; 8 short suites; main chat ran 19 long suites incl. all combat fingerprints, combat_baseline, stage, ko_death, combat 42, retreat, movement 312, combat_ui 59: all 0 failed, hash unchanged; D-39), [x] C1 distress reader DONE and COMMITTED (stage_bond_interrupt 11, expr 40, bond_system 45, stage 10, snapshot_contract 8; main chat ran snapshot_fingerprint 2/2, hash unchanged; key `data.stages.bond_interrupt.distress.hp_share_min` 0.25 per D-37; burn damage puts the whole party in distressed_ids, the D-12 tie rule belongs in C2/C3); [x] C2 pull reader DONE and COMMITTED (stage_bond_interrupt 21, 12 short suites; main chat ran 14 long suites incl. snapshot_fingerprint, combat fingerprints, movement 312, seam, hazard_*, pickup_char, stage_camera, directive_char, voice: all 0 failed, hash unchanged). TUNING WATCH: real Echoes read lower Judgment than the p1 examples assume (S9 friend 95 = 0.7435, S6 friend 70 = 0.606, S1 friend 35 = 0.3325; bands unchanged); retune after play (D-46); [x] C3 bond stop DONE and COMMITTED behind `data.stages.bond_interrupt.enabled` = false (stage_bond_interrupt 37 + 6 short suites; main chat ran 27 long suites incl. all hazard_*, stage_stop_ui 70, seam, movement 312, retreat, flow_transaction, save_integrity, fingerprints: all 0 failed, hash unchanged; D-74); [x] C4 resolve action DONE and COMMITTED (stage_bond_interrupt 47 + 6 short suites; main chat ran 29 long suites: all 0 failed, script before/after hash equal; action count 96; five actions gated while a stop is pending; labels Go back / Keep going are agent-written placeholders); [x] C5 rescue/abandon situations DONE and COMMITTED (stage_bond_interrupt 63; main chat verified: 34 long suites incl. fingerprints all 0 failed, plus bond_system 45, bond_char 25, recovery_compose 10, emotion 33, consequence 21, snapshot_contract 8; hash equal before and after; D-75, D-76). Relief modifier NOT written (D-69 open). Flag still false. Phase D must make the party-screen show rule read the `left_behind` mark; [x] C6 rescue cost DONE and COMMITTED (stage_bond_interrupt 77; main chat: 51 long suites all 0 failed, hash equal; D-77); [x] C7 override and break-away DONE and COMMITTED (stage_bond_interrupt 86; main chat: 51 long suites all 0 failed, hash equal; D-78); [x] C7b override price DONE and COMMITTED (stage_bond_interrupt 99; main chat: 51 long suites all 0 failed, hash equal; D-79; fix: other reluctant candidates take no forced drop/split on an override; the overrider is NOT guarded and can become the next stop's distressed Echo); [x] C8 benched state DONE and COMMITTED (stage_bond_interrupt 115; main chat: 78 long suites all 0 failed, hash equal; D-80); [x] C8b bench ends on every Sanctum entry DONE and COMMITTED (D-81; stage_bond_interrupt 116, stage, snapshot_fingerprint, snapshot_contract, save_integrity, bond_system, sanctum_pulse all 0 failed); [x] C9 combined QA DONE (opus qa-verifier: no soft-lock, no double count, determinism and one-writer pass; findings fixed in C9-fix, D-82; stage_bond_interrupt 121). Phase C COMPLETE; PR opened on Jeff's word. Known untested: apply_bond_interrupt with a candidate who left the party while the distressed Echo stays; per-Advance config deep copy (833 us, fold into the Phase D perf probe); timing on the largest map still to measure before Phase D.
Phase D: branch `claude/echoes-v2-bond-004-phase-d` (from main after PR #152). Perf probe DONE (no fix needed). [x] D0a path shell + party card (D-83), [x] theme focus fix (D-84, D-85), [x] D0b top-left card + turn order without panel (D-86), [x] D0c card barks, OVERLAY (D-87, D-88, D-89), [x] D0d bond tags + EchoPopover + shared BondRow (D-90, D-91), [x] D0e out card (D-92). [ ] D1 shared two-button component, [ ] D2 choice bar (ask Jeff first: popover on the stopped Echo's card), [ ] D3 leans / Resolve reasons / forced-leave result / `all_benched` branch in ResolveScreen, [ ] D4 beats, [ ] D5 copy, flip flag, QA incl. accessibility, Jeff's playtest, PR.
Phase E: [ ] docs, backlog notes, cleanup.

## Context
- Bond logic sits at seven write sites and many readers, each with its own rules (BondConsequenceService, ContactController, WeaveController, RecruitmentService, VowService, SanctumController, and four copies of the friend and rival line).
- Jeff wants ONE bond system, the same in the Sanctum, on the path and in combat. It tracks bonds between Echoes and supplies outcomes, data and information to every caller. All existing callers move to it (ANSWERS #94, D-02).
- The first new situation on it is the path rescue and abandon choice (the original BOND-004 subject).
- The story also delivers `docs/bond-system.md` (D-17).

## What the design is (short)
- `BondService` in `core/sanctum/`. Three faces: Ask (pure reads), Resolve (situation id + inputs gives an Outcome, changes nothing), Apply (the only writer; emotion through `EmotionService`, recovery through `EmotionRecoveryService`).
- It absorbs `SocialGraphService`, which is deleted. `BondConsequenceService` stays as the combat caller (D-16).
- A pair record holds strength, an events ring, marks, `last_changed_t` and `met` with a source (D-14, D-33). `party_encounters` goes.
- Callers keep costs, saves, dispatch and barks. No new RNG except one seeded path for the party split chance (D-34). No `EchoFactory` draw.

## Branches, commits and pull requests (Jeff, 2026-12-11)
- One commit per step. One pull request per PHASE (A, B, C, D, E), not per step. A step is too small for a pull request.
- Each phase pull request opens only when Jeff says so. Before it opens: compile check, the filtered suites, the run requests, and Jeff's playtest of that phase.
- Phase A has a mandatory playtest for regression (see "Phase A playtest" below).

## Player-facing work in this story
- Phase A: none intended. It is the refactor of built bond work into one service.
- Phase B: small. Party screen rows (D-22, D-32), a visible reason on the Resolve card for the floor and cap (D-25), and recovery values the player feels.
- Phases C and D: the large part. The stop and choice, the leans, the bond line, the rescue and abandon beats, the visible cost, the benched Echo, the forced early leave.
- Undecided designer proposals (rite preview, Sanctum spacing of an abandoned pair, crossing glow): shown as options in the mockup. Not in scope unless Jeff accepts them.

## Rules for every step
- Characterize before you change (AGENTS.md). Record what the code does today, then change it.
- Backend before frontend. Design before build. Polish last. A builder never verifies its own work.
- One step, one commit, one named cause for any moved recorded value, proved by removing the change.
- Neutral steps must move NO recorded value. If one moves, it is a defect.
- Compile check after every GDScript change. Rebuild the class cache (`--import`) when a new `class_name` file exists. Filtered suites only (under 2 minutes, leading `=`, own `ECHOES_TEST_SAVE_DIR`).
- Any run over 2 minutes is a RUN REQUEST to the main chat (CLAUDE.md, long runs). The main chat reads raw output and checks that no file changed.
- Models: `sonnet` default. `opus` for steps that move recorded values (B1, B2, B3, C6, C8), fingerprint-neutral proofs (A4, A6) and combined-tree verification.
- No Notion write, no commit, no push without Jeff's word. No GDD change.

## Phase 0: preparation (read-only first)

| Step | Work | Owner | Gate |
|---|---|---|---|
| P0 | Feasibility checks (read-only). (a) Can the exposure stamp and pack-shrink writer be added without moving recorded values or the escape-roll seed (`"stage.escape.%s.%d"`)? (b) Does any on-path consumable exist? (c) How does a temp-ally id map to the roster id after promotion (`promote_ally_to_echo`)? (d) Does combat spawn have one place to skip a benched Echo (`EncounterSetupService`)? (e) Where is the one refusal-threshold getter for distress (D-01)? Is there an owner, or is a blocker needed (AGENTS.md "no lookalike API")? (f) What does the engagement popup do to the Advance, for ordering with the bond stop? (g) Which flow ends a path as a forced early leave (`stage.return_home`, escape check, packs roll)? | mechanics-developer (sonnet) | Written answers in the reply. Any blocker goes to Jeff. |
| P1 | Numbers pass (proposals in chat): Ekwan share, damage tick, per-pair gain limit, floor, cap, split chance scale, forced-rescue bond amounts (D-34), shaken/benched amounts, abandon deltas, rescue deltas, distress share, cooldown (3, tunable), exposure bands. All in `data.stages.bond_interrupt` and `data.sanctum` bond blocks. Nothing written to `data/balance.json` until the step that reads it. | mid-game-designer (sonnet) | Jeff approves the numbers in the chat. |
| P2 | Mockup, in the style of the existing mockups: HTML files like `docs/visual-plans/combat-feel-mockup.html`, `combat-guidance-mockup.html` and `combat-objectives-mockup.html`, with an approval note like `combat-*-approval.md`, and the folder layout of `docs/stories/v2-stage-010/mockups/v3/` (`index.html`, `README.md`, `art/`). The sr-game-artist sets the look first (Living Grove, the retained prototype token style). The mockup shows DECIDED items: the non-modal choice surface (D-07), leans on the Echo cards, the bond line (player word "bond", D-10), the waiting arch (D-11), the rescue, abandon and turn-back beats, the cost the player sees (lighter pack, tending turn), the benched display (D-36), the forced early leave with its soft-defeat result (D-27, D-35), and the party screen and Resolve card changes of Phase B (D-22, D-25). It also shows UNDECIDED items as options for Jeff to accept or cut: the rite preview with dashed bond lines, the Sanctum spacing of an abandoned pair, and the crossing glow on the Resolve card. Reuse named blocks: the stop playback and why card in `StageExploreScreen.gd`, the `EngagementModal` two-button body. Sizes as a share of logical height with floor and cap, at 1280x720 and 1920x1080. Can run beside the backend phases (separate files, no Godot). | sr-game-artist (look), ui-ux-designer, then game-feel-developer (sonnet) | Jeff approves the mockup before any UI code (D-07). The first mockup uses placeholders. The art list is made after it (see "Art list"). |
| P3 | Commit the docs written so far (`decisions.md`, ANSWERS #94) when Jeff asks. | main chat | Jeff's word. |

## Phase A: one system, behaviour-neutral (serial steps, ONE pull request for the phase)
This phase is the refactor of built bond work into one service. It must change nothing the player sees.

| Step | Work | Files (representative) | Recorded values at risk | Owner |
|---|---|---|---|---|
| A0 | Characterization suite `bond_char` (new): the 8 combat triggers in today's in-pass order (a pair crossing the friend line mid-pass collects a friend-only delta), grief and shared-survival modifiers, rival seeds, contact effects, rite non-chosen, vow break on all edges, companion -30 seed, party-screen visibility, the four threshold readers, the recovery slot writers. Each known defect is labelled `# KNOWN DEFECT (V2-BOND-004 will change this):`. Add the suite to the shard map. | `tests/` | none | mechanics-developer |
| A1 | `BondService` Ask face. It absorbs the `SocialGraphService` math. `ConfigService.get_bond_cfg` assembles thresholds, tier cuts and trigger tables from their current homes. Tier cuts (90/70/50/30/10) get config keys with the same values. No existing value moves (D-06). | `core/sanctum/BondService.gd`, `core/config/ConfigService.gd` | `social_graph`, `bond_trigger`, `snapshot_contract` | mechanics-developer |
| A2 | Readers, one per commit: R1 `ConversationService` (-30 and 30 literals and `_get_bond_strength`), R2 `WeavingRiteService` rival count, R3 two row builders (`FlowEchoPartyState`, `FlowSanctumState._build_echo_detail_roster`) and one caller that passes the data (`SanctumSnapshotBuilder`). | as named | `conversation_repair`, `contact`, `weave`, `echo_party`, `snapshot_contract` | mechanics-developer |
| A3 | Readers, one per commit: R4 `MaturityExpressionService` bond support and density (feeds `StagePartyStance`, `PickupEventService`), R5 `BehaviorArbiter` bias and `MovementStyleService` pressure. These must move NO fingerprint. | as named | all `fingerprint_*`, `combat_baseline`, `directive_char`, `behavior_char` | mechanics-developer; proof by opus |
| A4 | Writers, one per commit: W1 `RecruitmentService`, W2 `VowService` (fix the wrong config path, same values), W3 `ContactController` (fix the wrong path, same values), W4 `WeaveController` and `WeavingRiteService` non-chosen, W5 party met (record kept, rule unchanged for now). Each moves to a named situation. | as named | `recruit`, `vow`, `contact`, `contact_cfg`, `weave`, `weave_thread_char`, `sanctum.party`, `echo_party` | mechanics-developer |
| A5 | Pair record fields (`events` ring, `marks`, `last_changed_t`, `met` with source) added to the save. `party_encounters` folded into `met` (D-14). No repair or bridge (ANSWERS #88). `health_delta` exists and stays 0. | `core/save/SaveSchema.gd`, `SaveService.gd` | `save_integrity`, `snapshot_fingerprint` (new save fields; one named cause) | mechanics-developer |
| A6 | `BondConsequenceService` becomes a caller, one commit each: 6a triggers (keep the in-pass order exactly), 6b aftermath, 6c rival seeds. | `core/sanctum/BondConsequenceService.gd` | `bond_trigger`, all `fingerprint_*`, `fingerprint_determinism_*`, emotion traces | mechanics-developer; proof by opus |
| A7 | Delete `SocialGraphService` and the old getters. The duplicate rival-pair list in `data.contact.recruitment` is kept until the cleanup step, because deleting config moves a value (D-06). | as named | none | mechanics-developer |
| A8 | QA of the combined tree: diff of A0 to A7 against the characterization suite. Try to prove that a recorded value moved. | qa-verifier (opus) | | |

Run requests in this phase: the fingerprint suites (A3, A6), each by itself. The main chat runs them. No full or sharded full run (Jeff, 2026-12-11): CI runs the full suite on the pull request.

### Phase A playtest (Jeff, mandatory before the Phase A pull request)
Goal: prove no regression. Jeff plays the same scenarios on `main` and on the phase branch with the same seed and the same actions, and compares what the player sees.
- The mechanics developer builds a TEMPORARY read-only bond ledger dump (all bonds, tiers, emotion and recovery values) so the two runs can be compared exactly. It is removed at the close of the story (STAGE-010 D-126 precedent).
- Scenarios: (1) new game and party screen bond rows; (2) a combat win with two or more bonded Echoes: bond lines on the Resolve card; (3) a combat with a KO: grief and the survivor's recovery; (4) a near-wipe victory: shared survival; (5) a fight with a rival pair: rival incident seeds; (6) a contact conversation, with consulted and not-consulted Echoes; (7) recruit a companion and read the bond rows; (8) break a vow; (9) a Weaving Rite with a non-chosen Echo; (10) a path walk with the party and a stage objective; (11) toggle Echoes in and out of the party in the Sanctum, then open the party screen; (12) an early leave and a save and load round trip.
- Pass: the two runs match in every scenario. Any difference is a defect and blocks the pull request.

## Phase B: behaviour changes inside the system (each its own step and cause)

| Step | Work | Decision | Moves |
|---|---|---|---|
| B1 | Compose recovery modifiers so none erases another. A fixed write order is documented. | D-23 | recovery values where two writers apply (one named cause) |
| B2 | Floor (proposed -60) for automatic combat penalties and a per-dispatch cap per pair (proposed 25). Only a named event goes lower. The Resolve card shows a visible reason. | D-25 | combat bond fixtures that cross the floor or cap |
| B3 | `met` becomes "deployed together", with a source so other callers can add sources (Sanctum events later, D-33). The party screen shows met pairs and event pairs. A companion's starting dislike stays hidden until they meet. | D-32, D-33, D-22 | party screen rows, `echo_party`, `snapshot_contract` |

Owner: mechanics-developer (opus for the cause proof). Each step: predict the moved values from the numbers, observe them, then show the structural invariant held. Separate runs, no shared re-record.

## Phase C: stage rescue and abandon (backend first)

| Step | Work | Decision | Notes |
|---|---|---|---|
| C0 | (D-39) Extract the refusal level from `ActorStateMachine.gd:219-249` into `MaturityExpressionService.refusal_threshold(...)`; combat calls it; no combat fingerprint may move (opus proof; fingerprint suites as run requests). Path passes `last_echo_standing=false`. | D-39 | Must precede C1. |
| C1 | Distress reader: fear at the refusal level OR stage damage at a config share of max health. One reader, config in `data.stages.bond_interrupt`. Uses the refusal getter that P0(e) names. | D-01 | Needs a blocker report if no shared getter exists. |
| C2 | Pull reader in `BondService`: bond strength, lean, emotion, Judgment WITHOUT its bond term. Bands: weak, medium, strong. Add `rescue_willingness` to the existing `StagePartyStance` lean table. | D-24, D-09 | No second reading layer (ANSWERS #91). |
| C3 | The stop: `held_up` with cause `party`. Guard key `party:<echo_id>` in `explore_map.stop_events_seen`. Cooldown 3 Advances (config). Two distresses in one Advance fold to the strongest. A new saved key `explore_map.pending_bond_interrupt` disables Advance. Fires only with a friend-type bond in the party. Ordering with the ambush and engagement popup per P0(f). Snapshot keys only while pending. | D-12, D-13 | Prediction: `stage_explore` fingerprint golden does not move because the keys are absent when nothing is pending. Check by running, not by assumption. |
| C4 | Action `stage.bond_interrupt.resolve` (payload: choice) in `VentureController`. Slots `cta.bond_rescue` and `cta.bond_abandon`. Dispatch action count goes 95 to 96 (`flow_transaction/dispatch_action_count_is_95` renamed and updated). | | Pickup and action fingerprints pin the count. |
| C5 | Situations `distress_rescue` and `distress_abandon` in `BondService`. Rival or neutral rescuer: reluctance, smaller gain (D-04). Forced rescue: the reluctant Echo's bond toward the rescued drops and its morale drops a little. With a seeded chance the party splits (D-34). New seed path only, via `CampaignSeed.derive`, no `EchoFactory` draw. Abandon: bond and morale loss, `left_behind` mark (permanent until repaired, D-31), one abandon per Echo per path (D-26). | D-04, D-21, D-26, D-31, D-34 | |
| C6 | Rescue cost (always available, never refused for poverty): rest of the Advance plus one tending Advance; (exposure stamp NOT built, D-38; a later stage story may wire it) a share of gathered Ase and Ekwan in the packs (new writer in `EarningsService`, "lost" not "paid", D-20 rounding); a small stage damage tick via `explore_map.stage_damage`. Bands follow fear and burn damage. Two of three traits drop the cost one band. | D-18, D-20 | Check: the escape-roll seed stays the same, `turn_count` is not edited by hand, the damage tick caps at max health minus 1 (STAGE-010 D-57). |
| C7 | Override and break-away: the pull scale for an Echo that acts against "Keep going". Weak obeys. Medium overrides: the rescue goes through and the Echo stays. Strong: BOND-004 records the band and applies the override result. BOND-003 turns it into leaving the party (D-03). Threshold only, a ceiling of one per Echo per run, no random draw. | D-09 | |
| C8 | Benched state: an abandoned Echo cannot fight for the rest of the path (path-level state, not the permanent departure of D-03). Combat spawn skips it. It counts as home for stipend and rank (D-36). If every Echo is benched: forced early leave, packs by the usual roll, soft defeat = path not cleared, shared-defeat bond trigger, compromised Thread segment, no rank cap (D-27, D-35). | D-26, D-27, D-35, D-36 | `reward`, `rank`, `retreat`, `pace_reward` suites at risk. Owner: opus. |
| C9 | QA of the combined backend: stage walks with a bonded Echo in distress, an unbonded Echo in the same state (no stop), both Directives, once per distress, no loop, no soft-lock, no double count of bonds with stage Judgment (D-26 of DIRECTIVE-002), determinism (same save and seed give the same result), new tests with REAL bonds (an empty-bond fixture hides the term). | | qa-verifier (opus) |

Tests: new suite `stage_bond_interrupt` and `bond_system`. Add both to the shard map, `scripts/check-shard-map.sh` and `AGENTS.md` suite lists.

## Phase D: frontend (only after backend C9; mockup v4 is APPROVED, D-63)
SCOPE CHANGE (D-63, Jeff 2026-12-11): this phase builds the WHOLE v4 mockup, including the general path-screen changes. Stage is the focus. The step list below is the original one; the D-63 steps D0a to D0e are added and run first (shared components before bond use, LESSONS #47). The source of truth for what to build is `mockups/v4/` (README lists what is in it).

| Step | Work | Notes |
|---|---|---|
| D0a | Path screen shell: Advance on the right, quiet outline "To the Sanctum" on the left; party card small and fitted, arch glyph beside the name; health on every Echo card (the real card already supports hp; confirm in game). | General screen change. Sizes as share of height with floor and cap. |
| D0b | Top-left card (`HudStrip`, `RealmExploreHudCard`): no panel, outlined cream text, slight vignette behind the top-left. Same method for the combat turn order text. | Contrast on sand relies on the outline. |
| D0c | Barks: card barks above the Echo card (no name, persistent via `BarkPopupLayer` persist, tap target and clear on Advance); party barks stay on the token as today. Bark lane in the stack. | Applies to ALL stage barks. Check 960x540 space. |
| D0d | General Echo popover (card tap) as a reusable component with sections; bonds are the first section (real Bonds rows). B1 tags on the card ("2 close", "1 strained"; close = Friendly or higher, strained = Wary or lower). | Popover is general; keep it free of bond logic. |
| D0e | Out card variant for the Echo card on the path bar and in the fight bar; a `benched` list in the encounter snapshot (mechanics) so the fight bar can draw her card; no board token. | Backend item belongs to C8. |
| D1 to D5 | As below. | |

| Step | Work | Notes |
|---|---|---|
| D1 | Extract the shared two-button component from `EngagementModal.tscn` (LESSONS #47). The modal keeps its look, names, text and tests. Re-run the engagement suites. | ui-ux-designer |
| D2 | Non-modal choice bar on the transient layer 30 in the Advance row (D-07), 0.30 s input guard, fixed button order, focus and keyboard. Waiting arch state, no new glyph shape (D-11). Hold-cap exempt (D-13). Sizes as a share of height with floor and cap, from config. | ui-ux-designer, game-feel-developer |
| D3 | Leans on the Echo cards (posture and a short bond line, no hue, two levels). The benched display, the forced early leave result and the Phase B Resolve card reason, per the approved mockup. The rite preview, the Sanctum spacing and the crossing glow are built ONLY if Jeff accepts them in the mockup review. | structure in `.tscn`, not `.gd` |
| D4 | Beats for rescue, abandon and turn-back (single shake system, reduced-motion versions). Sound slot names reserved. | game-feel-developer |
| D5 | Player copy: every line is AGENT-WRITTEN until Jeff approves. Approved lines go in a fixture with a guard test (ANSWERS #89). No "home" or "stage" (ANSWERS #86). | Jeff approves |

### Phase D playtest (Jeff, mandatory before the Phase D pull request)
Jeff plays every player-facing scene of this story in the real game, at 1280x720 and 1920x1080: the stop and the choice (no modal, leans readable before the choice), rescue with a willing party, rescue with a reluctant party, abandon, the benched Echo in the next fight, every Echo benched and the forced early leave with its soft-defeat result, the party screen rows, the Resolve card reasons, the bond line, reduced motion (flag set directly), keyboard and focus, touch targets, and the input guard. Findings go back to the owners as named fixes. The pull request waits for Jeff's pass.

Frontend tests: `stage_stop_ui` (a `cause party` case, kind count stays 7), `hazard_feel`, `hazard_ui`, `hazard_cue`, engagement suites, stage explore suites. Screenshots only from a real window (AGENTS.md #31).

## Art list (built AFTER the first mockup; Jeff makes the assets)
- The list below is a first guess from the design and feel reviews. It is not final. The art step starts only after the first mockup exists and Jeff has reviewed it.
- After the first mockup, `sr-game-artist` confirms, cuts or adds items. For each item it suggests a style and writes the prompts and instructions that Jeff uses to create or generate the asset himself. The agents do not generate assets.
- No asset enters `assets/` before the artist's style note and Jeff's approval. Final art lives in `assets/` (AGENTS.md). VFX items go to technical-artist for implementation.

| # | Item | Where it is used | States or variants | Notes |
|---|---|---|---|---|
| 1 | Bond line (the line between two bonded Echoes) | Echo cards on the stop, party screen, optional rite preview and Resolve card | three tier thicknesses; rest, brighten, thin, cut with a notch; dashed (undecided, rite preview only) | Must not look like the Thread rope (`ThreadString`). No hue carries meaning. |
| 2 | Left-behind notch (pair mark) | on the bond line and the pair row | one small mark, present or absent | Can be part of item 1. |
| 3 | Benched badge for an Echo | Echo card, party screen, Resolve card | one badge, plus a card treatment (dimmed or seated) | Alive and home (D-36), so it must not read as dead or lost. |
| 4 | Waiting state of the arch glyph | stop mark on the Echo card | motion only, no new image | D-11. No new glyph shape. |
| 5 | Lighter-pack readout | the path pack readout after a rescue | a few coins leaving the pack | May reuse existing coin art. Artist decides. |
| 6 | Forced early leave and soft defeat card | Resolve screen | one banner or card art | Reuses the Resolve card. Only a banner if needed. |
| 7 | Choice bar look | the non-modal bar | theme styles in `assets/theme/LivingTreeSystem.tres`, not new images | Theme work, not art. |
| 8 | Crossing glow (undecided) | Resolve card | a one-pulse glow | VFX, technical-artist. Only if Jeff accepts it. |
| 9 | Sound (not art) | reserved slot names `sfx.bond.*` | distress, lean, rescue, abandon, turn-back | Audio owner not set. Names are proposals. |

## Phase E: documentation and backlog (end of the story, D-08, D-17)

- `docs/bond-system.md` final: purpose, data, situations, interaction map, player view, extending, seams. The draft interaction map is in the interaction-map report.
- Update `CONVENTIONS.md` (bond section), `docs/MEMORY.md`, `docs/integration-map.md`, `docs/canon-index.md` if sections move. No GDD change. A list of GDD sentences the system implies goes to Jeff.
- Notion (only on Jeff's yes, text shown in the chat first):
  - Full rewrite of fully bond-related rows: BOND-004, BOND-003.
  - A section or note on other rows: INFRA-005 (`retire` hook, `bond_death`), INFRA-007 (`contact_end`), PROG-017 (`health_delta`, left-behind), COMBAT-004 (`pull_toward`, `web`, `near`), SANCTUM-005 (rival incidents read `incident_seeds`; meeting outside a party, D-33), SANCTUM-004, SANCTUM-009, SANCTUM-016, VOICE-002 (252 and 670), WEAVE-005, VOW-003 (wire the vow bonus, D-28).
  - A new row: recover an abandoned Echo at a cost.
  - An owner story for each of the nine unread trigger keys (D-30).
  - Fix STAGE-010 status (shipped) and EMOTION-002 order (253, before its dependency PROG-017).
- Cleanup step (own cause): consolidate bond config into one block and drop the duplicate rival-pair list, only if Jeff asks.

## Plan corrections from P0, P1, A0 and Jeff's answers (2026-12-11; decisions D-37 to D-50)
- Burn distress share 0.25 (D-37). Stamp not built; tending is a pause; cost = pack share + damage tick (D-38). Tending does not count in the cooldown (D-43).
- Bond stop first, popup next Advance, handler guard (D-42). Bench rules (D-41). Thread mark lasting (D-40). Floor and cap automatic only (D-44). Reluctant pair rule (D-45). Pull values (D-46). Pack shares kept, QA measures (D-47). Rival quirks stay (D-48). Ally edges in Phase B (D-49). Hysteresis only with glow, no contact cap (D-50).
- Action count pin also in `tests/StageHazardEffectsTests.gd:570-571`, `FlowTransactionTests.gd:30, 40, 296`, and docs AGENTS.md:293, CONVENTIONS.md:1403, MEMORY.md, integration-map. No fingerprint pins the count.
- Session reset (`FlowStageExploreState.gd:99-126`) drops unknown `explore_map` keys: copy each new key (pending_bond_interrupt, cooldown stamp, tending counter, benched ids) only if present; default map keeps the same key set.
- Pack loss: one negative "loss" row per rescue through a dedicated `EarningsService` writer; must be in `ids`; do not add `loss` to the `plan()` sources map.
- Soft defeat: extract `VentureController.gd:366-388` into `_finish_leave`; `PendingResultService.classify` handles the new run type; keep `bond_outcome` (`:351`); `stage_defeat_shared` becomes a BondService situation taking party ids (no production caller today).
- Combat spawn: skip a benched Echo in BOTH `EncounterSetupService.gd` loops (216-222, 226-233); stipend/rank tallies add benched to started and alive (`StageSettlementService.gd:276-296`, `FlowEncounterState.gd:140-148`, `RewardCalc.echo_tally`).
- Snapshot: add keys and slots only while a bond stop is pending; put choice-bar sizes in `data.stages.bond_interrupt`, not `presentation` or `ui.camera_shake`.
- Godot probes needed: distance-0 targeting after the bond stop, depth-0 snapshot clamp, ally edges.
- A0 fact: wrong config paths in VowService and ContactController change only a log field, so A4 W2 and W3 move no strength.

## Order and parallelism
- A0 to A8 serial (shared recorded values). B1 to B3 serial after A8. C1 to C9 serial, after Phase B.
- P1 (numbers) and P2 (mockup) can run beside Phase A. They are read-only or separate files and use no Godot.
- Phase D starts after C9 and the mockup approval.
- Never two Godot runs at once. Each agent sets its own `ECHOES_TEST_SAVE_DIR`.

## Verification
- After every step: compile check, `--import` when a `class_name` file is new, then the filtered suites named in the step. Always confirm a `Tests:` line came back.
- Before the pull request: `hazard_effects`, `hazard_stop`, `hazard_snap`, `pickup_char`, `board_tileset`, the fingerprint suites and the new bond suites, each run by itself (main chat runs them). No full or sharded full run locally (Jeff, 2026-12-11, unless really needed and Jeff agrees): CI runs the full suite on the pull request. STAGE-010 CI found two failures that only the full suite showed, so read the CI result of each phase pull request.
- Notes: documents that note or remember things may be created in `docs/stories/v2-bond-004/` during the story. Most are cleaned up at Phase E.
- Recorded values to watch: `snapshot_fingerprint/stage_explore` (golden `5b3b9c16...`), the dispatch action count (95 to 96), combat fingerprints (must not move in Phase A), `snapshot_contract`, `save_integrity`.
- Jeff tests in game: a path with a bonded Echo in distress (stop, leans, the choice); the same walk with an unbonded Echo (no stop); both Directives; rescue with a reluctant party; abandon; the benched Echo in the next fight; every Echo benched (forced leave); a rite and a combat KO showing the bond changes on the Resolve card; the party screen bond rows.
- Every phase ends with: compile check, Jeff's playtest of that phase, docs update, commit, then one pull request (only when Jeff asks). Phase A's playtest is the regression check above.

## Risks to watch
- A3 and A6 touch the combat fingerprints. If one moves, stop and find the cause. Do not re-record.
- The pack writer and the exposure stamp must not touch the escape-roll seed.
- Benching touches the death record rules and the stipend. P0(d) must find the one spawn place.
- A missing shared refusal getter is a blocker (C1), not a reason to copy a lookalike.
- Adding a snapshot key while a bond stop is not pending would move the `stage_explore` golden. Check by running.

- Phase D addition (D-102): after the D2 UI steps and before D3, run the bond source-of-truth audit (all hard-coded bond values outside BondService), then fix every place found. No guard test (D-101).
