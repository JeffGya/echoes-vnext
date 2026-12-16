# V2-BOND-004: running handoff

Written in STE. READ THIS FILE AND `plan.md` AFTER EVERY COMPACTION, before any other action.
Update this file at the end of every step, every agent report and every Jeff answer. Keep the DONE list append-only.

Last update: 2026-12-11. Branch `claude/echoes-v2-bond-004-63a0f9` (worktree `.claude/worktrees/echoes-v2-bond-004-63a0f9`, base `main` at b3ee70c6).

## 1. What the story is
One bond system (`BondService`, `core/sanctum/`) that tracks bonds between Echoes and supplies outcomes, data and information to every caller in Sanctum, stage and combat. All existing callers move to it. Then the stage rescue and abandon choice is built as its first new situation. The story also delivers `docs/bond-system.md`.
- Notion row: V2-BOND-004, page `3f6c3d1e-de92-81ec-bf87-d7687fb1fca3`, Order 254.5. Notion is the authority; the CSV export is stale.
- Plan: `docs/stories/v2-bond-004/plan.md` (a copy of the approved plan; the original is `/Users/jeffreygyamfi/.claude/plans/calm-discovering-gray-of-e5bd1cba-39a0-428c-a59a-598c405c2697.md`).
- Decisions: `docs/stories/v2-bond-004/decisions.md` (D-01 to D-36). Project-wide: ANSWERS #94.
- Jeff's rules for this story: one commit per step; ONE pull request per PHASE; Jeff playtests Phase A (regression) and Phase D before their pull requests; mockup in the existing mockup style before any UI code; no blocking modal for the choice; new art goes through sr-game-artist AFTER the first mockup, and Jeff makes the assets; no Notion write, commit or push without Jeff's word; no GDD change; rewrite only fully bond-related stories, add notes to others at the end of the story.

## 2. Working rules (short; AGENTS.md and CLAUDE.md bind)
- STE in every brief and report. Proposals go in the chat in full before Jeff is asked (ANSWERS #90).
- Questions to Jeff: one at a time, with `AskUserQuestion`, full picture first. Re-check agent BLOCKED lines against the repo first.
- Agents run only short filtered suites with their own `ECHOES_TEST_SAVE_DIR`. Runs over 2 minutes are RUN REQUESTS to the main chat.
- Builders never verify their own work. qa-verifier checks the combined tree.
- A moved recorded value gets one named cause, proved by removing the change. Do not re-record fingerprints to get green.
- Player copy is AGENT-WRITTEN until Jeff approves it.
- The permission classifier denied a Bash heredoc append to `decisions.md` once. Use the Edit tool for appends. Do not work around a denial.

## 2d. Commits (Jeff, 2026-12-11)
- Jeff allows and wants commits BETWEEN subtasks. Commit each finished and proven step on this branch, one commit per step, message ends with the attribution line from the system reminder. No push and no pull request unless Jeff says (one pull request per PHASE).
- Commit 1 (f27a609d): docs, decisions, plan, handoff, numbers, mockup v1. A0 to A4 code is still UNCOMMITTED because A5 edits the same files; commit A0 to A5 together after A5 is proven (they cannot be split without interactive staging), then one commit per step from A6 on. Do not commit `mockups/v2/` until the rebuild is reviewed.

## 2c. Plan upkeep (Jeff, 2026-12-11)
- Update the PROGRESS section at the top of `plan.md` after every finished step, agent report, proof run and Jeff decision. Mark [x] done, [~] built and waiting, [ ] not started. Add a short note to the line. Keep it honest: do not mark [x] before the proof ran.

## 2b. Jeff's added rules (2026-12-11)
- Notes: agents and the main chat may create documents to note or remember things while the story runs. Keep them in `docs/stories/v2-bond-004/`. Most of them are cleaned up at Phase E.
- Test runs: NO full suite and NO full sharded run for the rest of the story, unless really needed. GitHub CI runs the full suite on every pull request. Run only the necessary suites, each by itself (filtered, leading `=`, own `ECHOES_TEST_SAVE_DIR`). If a full run seems needed, state the reason and ask Jeff first.
- This overrides the full-suite lines in `plan.md` (Phase A "sharded full suite at the end", the "Before the pull request" list). The suites that pin the touched behaviour still run, one by one (for example the fingerprint suites in A3 and A6, as RUN REQUESTS if over 2 minutes).

## 3. DONE (append only)
| Date | Item | Result |
|---|---|---|
| 2026-12-11 | Read the contract, ANSWERS, STAGE-010 and DIRECTIVE-002 records, stop and bond code, Notion rows | First report given to Jeff. |
| 2026-12-11 | Design round: sr-game-designer (system, situations, migration, rewrite map) | Reported and shown to Jeff. |
| 2026-12-11 | Feel review: game-feel-developer (stop beat, leans, choice bar, beats, tie, fatigue) | Reported and shown to Jeff. |
| 2026-12-11 | Rescue cost design check | Reported; Jeff decided D-18, D-20. |
| 2026-12-11 | Interaction map draft (sr-game-designer) | Reported; Jeff answered 11 questions (D-22 to D-32). |
| 2026-12-11 | Decisions D-01 to D-36 recorded in `decisions.md` | Written, uncommitted. |
| 2026-12-11 | ANSWERS #94 "One bond system for all callers" | Written, uncommitted. The overview table stops at #87 and was not extended. |
| 2026-12-11 | Build plan written, revised twice with Jeff's notes, approved | `plan.md`. |
| 2026-12-11 | Plan and this handoff saved in the story folder | `plan.md`, `handoff.md`. |
| 2026-12-11 | Jeff's added rules recorded: notes documents allowed, no full suites | Section 2b; `plan.md` run lines updated. |
| 2026-12-11 | P0 feasibility report received | Saved as `p0-feasibility.md`. Findings need Jeff's answers (see section 6b). |
| 2026-12-11 | P1 numbers report received, shown to Jeff | Saved as `p1-numbers.md`. D-37 recorded: burn share 0.25. |
| 2026-12-11 | A1 done (uncommitted): `core/sanctum/BondService.gd` Ask face; `SocialGraphService` read functions forward to it; `ConfigService.get_bond_cfg`; `data.sanctum.bond_tier_cuts` [10,30,50,70,90] (same values, +1 line in balance.json); suite `bond_system` 12 tests. Runs: bond_system 12/12, bond_char 25/25, social_graph+bond_trigger 19/19, snapshot_fingerprint+echo_party+conversation_repair 23/23, shard map OK (189). Main chat audited diff. Known duplicates until A2 R2 and A3: `BondService.support_and_density` vs `MaturityExpressionService._bond_support_and_density`; `BondService.rival_count` vs `WeavingRiteService._count_rivals_in_party`. | 
| 2026-12-11 | P2 stage 1 done: `mockup-look.md` (artist look, art list with prompts, 12 mockup screens). D-51 recorded. | Mockup HTML not built yet (stage 2: ui-ux-designer, then game-feel). |
| 2026-12-11 | A0 done: `tests/BondCharTests.gd` (25 tests, `bond_char`), uncommitted | Real run `Tests: 25 total, 25 passed`; with `social_graph,bond_trigger` 44/44; shard map check OK (188 suites). Files: tests, `ui/AppRoot.gd` (1 registration line), `scripts/test-shard-map.sh`, `AGENTS.md` counts. Audited by main chat: git diff matches the report. No core or data change. |

## 4. IN FLIGHT (agents started 2026-12-11; results arrive as notifications)
| Step | Agent | Task | Status |
|---|---|---|---|
| P0 | mechanics-developer (sonnet) | Read-only feasibility checks (a to j in the plan) | Running |
| P1 | mid-game-designer (sonnet) | Numbers proposal (groups 1 to 9), no file writes | REPORTED. Saved as `p1-numbers.md`. Shown to Jeff. Jeff answering BLOCKED 1 to 8 one at a time (answers go to `decisions.md` as D-37 on). |
| A0 | mechanics-developer (sonnet) | Characterization suite `bond_char` in `tests/BondCharTests.gd`; adds the suite to the shard map and AGENTS.md counts; no production code; no commit | Running |

When each reports: read the raw report, show Jeff the full result in the chat, check the tree (`git status`, `git diff`), run any RUN REQUEST yourself, then update this file.
After A0: audit the tree read-only. Confirm only tests, the shard map and AGENTS.md changed. Confirm a real `Tests:` line.

A1, A2 and P2 stage 1 are DONE (see section 3). A2 detail: R1 `ConversationService` (trailing `bond_cfg={}` param; `ContactController` passes `ConfigService.get_bond_cfg`), R2 `WeavingRiteService` (`_rivals_in_party` helper calls `BondService.rival_count`; `WeaveController` and `FlowWeavingRiteState` pass cfg), R3 `FlowEchoPartyState` and `FlowSanctumState` call `BondService.entries_for` with `{"thresholds": ...}` only. Runs all green after one approved extra A0 assertion change (3 A0 assertion changes total, all from "now follows config"). snapshot_fingerprint ran 2 min and passed. A3 code done (R4: `MaturityExpressionService._bond_support_and_density` forwards to new `BondService.support_and_density_of`; R5: `BehaviorArbiter._apply_bond_bias` and `_movement_style_bond_pressure` read through `BondService.view`; short suites green). COMMITS: f27a609d (docs), c4df363e (A0 to A5 code). A5 proven (fingerprint run, all pass). v2 mockup reviewed by Jeff: see D-55 and D-56 (12 changes; bond lines removed; use real Resolve, Sanctum and combat screens; out-of-story items flagged). IN FLIGHT: mockup v3 (ui-ux-designer, agent a437bcba985bd21c1, `mockups/v3/`) and A6 (opus, `BondConsequenceService` becomes a caller; main chat runs fingerprint suites after). v2 and v3 mockup folders are uncommitted until Jeff approves a mockup.
MOCKUP v1 REJECTED by Jeff (2026-12-11): confusing, does not look like the game, cannot choose from it; wants the combat inventory setup (master shell with tabs, playable scenes on the real game screen with real art) and earlier stories' mockups (v3 stage). v1 kept untouched. v2 BUILT 2026-12-11 (open `mockups/v2/index.html`; uncommitted until Jeff reviews). v2 BLOCKED list for Jeff: 1 Echo bar 7 px higher for the bond rail (rec accept), 2 non-adjacent pairs shown by tier chip (rec a), 3 five weights pass only with ticks plus name (rec keep), 4 strong break-away not drawn (rec: show with BOND-003), 5 card status colour contrast fails in v3 (rec separate ticket), 6 arch glyph leaves at next Advance (rec as built); changes needing yes: choice bar 10% floor 72, buttons 7.8% floor 56, cards 8 px not 15, seat shelf dropped. Assumptions: fight-entry list is inside the Before-combat modal; one party token so distress = open-hand mark + Shaken word; Standing 9 counts as one of two traits. Agent report said (old) REBUILD IN FLIGHT (ui-ux-designer, agent a3dbbef4bc6b0d21c): `docs/stories/v2-bond-004/mockups/v2/`, tabs: stop and choice, next fight with benched Echo, forced leave and soft defeat, party rows and Resolve reasons, options, reference. The 7 v1 questions (sizes, weights, focus ring, Ase only, benched card, nick, wording) are re-asked after v2. Lesson for future mockups: use the real screen and real art, one scene per tab, specs in a quiet reference tab. Phase A: A5 not started (waiting; Jeff asked nothing about A5 yet).
A4 code DONE (uncommitted): `BondService` Resolve and Apply faces (`new_outcome`, `resolve` for contact_effects, rite_non_chosen, vow_break, companion_join, party_met; `apply_pair_changes` is the single bond writer; `record_met`; `entries_at_step`). `SocialGraphService.apply_score_delta` and `record_encounter` forward. Writers moved: RecruitmentService, VowService (threshold path fixed, log-only), ContactController (path fixed), WeaveController, SanctumController. All named suites green (bond_system 19/19, bond_char 25/25 after 3 approved W2 assertion changes, recruit 13, vow 29, contact 15, contact_cfg 6, weave 17, sanctum.party 5, echo_party 4, conversation_repair 17, snapshot_contract 8). `weave_thread_char` run by main chat: 52/52 passed, 0 failed, exit 0; tree hash unchanged (33243b04..., 26 status lines). A4 PROVEN. Notes: `data.bonds` line in vow A0 test is now misleading (clean at Phase E); `step` and `entries_at_step` keep emotion/bond order, can go in B2; `party_met` info in `info.met_pairs`, A5 folds into `met`.
A3 PROVEN 2026-12-11: main chat ran 15 suites one by one, raw `Tests:` lines all 0 failed (fingerprint_combat, _determinism_combat, _protect, _determinism_protect, _endure, _determinism_endure, _recover, _determinism_recover, _purify_shrine, _determinism_purify_shrine, _pursue, stage 10/10, behavior_char 8/8, pickup_char 11/11, combat_baseline 18/18); `git diff | shasum` unchanged (27bd808a...), 23 status lines unchanged. (Old note: run script script `/private/tmp/claude-501/s/480228410197/scratchpad/run_a3.sh` (15 suites one by one, output `rr_<suite>.txt` and `rr_summary.txt` in the scratchpad; baseline `git diff | shasum` before the run = 27bd808acd24ad7280475fbc8d8c5ed4cb6222eb with 23 status lines). Skipped on purpose: fingerprint_determinism_pursue, fingerprint_guide_spirit, fingerprint_seek, fingerprint_determinism_guide_spirit (about 27 min; they do not use protect bias). P2 stage 2 DONE: mockup v1 at `docs/stories/v2-bond-004/mockups/v1/index.html` (+ `mock.js`, `README.md`, `art/`, notes `mockup-notes.md`); 12 screens, test mode 36 checks pass; animations and keyboard NOT run by the agent; Jeff has not reviewed. Mockup BLOCKED list for Jeff's review: 1 sizes (bar 10.5% floor 72, button 8.1% floor 56, button width floor 168; rec accept), 2 bond weights above 8 px (12 px at 1080; rec accept), 3 ink+gold focus ring as a new theme style (rec accept), 4 Ase only on Go back button (rec keep), 5 benched card difference by eye, 6 nick readable on Familiar line by eye (rec min 3 px or V above line for build), 7 all wording is a working label. Open assumptions: per-button cost lines; one tier step per choice; turn-back 0.6 s. Waiting for A3 fingerprint run (background task b6yyox18q). Mockup look questions ALL answered: D-51 guard, D-52 focus, D-53 equal buttons / no Sankofa / FIVE line weights, D-54 seat badge on fight-entry card list only, benched card looks clearly different. Assumptions to confirm at mockup review: rival shows a gap not a line; both choices show cost; reduced-motion chip stays until next Advance.

## 6b. QUESTIONS TO ASK JEFF, ONE AT A TIME (from P0, P1, A0; record answers as D-38 on)
Answered: P1-1 burn share = 0.25 (D-37). P0 a-4 stamp: option A, stamp NOT built, tending Advance is a pause only, cost = pack share + damage tick (D-38). Jeff's idea to limit Advances per party (maybe by member kind) is a future stage story proposal, out of scope; list it in Phase E notes. Plan C6 updated; stamp keys in `p1-numbers.md` group 6 are unused.
1. (answered, see above)
2. ANSWERED D-39: C0 approved (add C0 to plan before C1). Original text: new step C0 before C1: extract the refusal level into `MaturityExpressionService.refusal_threshold`, `ActorStateMachine` calls it, no fingerprint may move. Rec: approve.
3. ANSWERED D-40: accept lasting mark. Original: soft defeat Thread segment is permanent per stage (first segment per `stage_index` is final). Rec: accept.
4. ANSWERED D-41 (all four as stated). Original: P0 d: benched Echo: counts home for stipend and rank; not a pickup chooser; still in stance; cleared at path end. Rec: as stated.
5. ANSWERED D-42 (bond stop first). Original: P0 f: bond stop first, popup returns on the next Advance (order A), plus a handler-level guard. Rec: A.
6. ANSWERED D-43 (armed, next press, does NOT count in cooldown; also answers item 11). Original: P0 h: tending Advance armed by rescue and used by the player's next Advance. Rec: yes.
7. ANSWERED D-44 (automatic only). Original: P1-2: floor and cap apply to automatic deltas only; named events (vow break, rupture) exempt. Rec: yes.
8. ANSWERED D-45 (drop only; +3 for willing neutral). Original: P1-3: reluctant pair gets only the forced drop (-3); the +3 "smaller gain" goes to willing neutral pairs (15 to 29). Rec: yes.
9. ANSWERED D-46 (accept). Original: P1-4: pull inputs (Judgment raises pull; weights 0.45/0.20/0.15/0.20). Rec: keep.
10. ANSWERED D-47 (keep shares). Original: P1-5: late severe rescue size. Rec: keep shares; QA measures; Jeff tunes.
11. P1-7: tending Advance counts in the cooldown. Rec: yes.
12. P1-8: crossing hysteresis only with the glow; no contact cap. Rec: yes.
13. ANSWERED D-48 (keep all three). Original: A0: three rival-related behaviours (rival KO pays +12 sacrifice, rival KO counts as grief, style pressure ignores rivals) are today's behaviour. Are they defects to fix in Phase B? 
14. A0 and P0 c: ally edges orphaned after promotion (Phase B decision).
15. Plan fixes to apply (no Jeff answer needed): R3 is two row builders plus one caller; the two wrong config paths change only a log field; extra action-count pin in `StageHazardEffectsTests.gd:570-571`; no fingerprint pins the count; `stage_defeat_shared` has no production caller; new run_type needs `PendingResultService.classify` change; session reset drops unknown `explore_map` keys.

ALL items above are answered (D-37 to D-50) and the plan corrections are applied to `plan.md`. Nothing is waiting on Jeff except the mockup review later.

## 5. NEXT (in plan order)
0. NOW: dispatch A1 (mechanics-developer, sonnet) and P2 stage 1 (sr-game-artist look, no Godot). Then A2 onward.
1. Review P0, P1 and A0 reports with Jeff. Ask the open questions one at a time.
2. P2: the mockup (sr-game-artist look, ui-ux-designer, then game-feel-developer), in the style of `docs/visual-plans/combat-*-mockup.html` and `docs/stories/v2-stage-010/mockups/v3/`. Placeholders only. Jeff approves it. Then the art list and prompts from sr-game-artist.
3. Phase A steps A1 to A8 (neutral migration), then the temporary bond ledger dump, then Jeff's Phase A playtest, then the Phase A pull request when Jeff says.
4. Phase B (B1 to B3), Phase C (C1 to C9), Phase D (D1 to D5 with Jeff's playtest), Phase E (docs and backlog).

## 6. OPEN ITEMS (from the decisions; carry until closed)
- D-19, D-34: Ekwan share, stage damage tick, per-pair gain limit, split chance scale, forced-rescue amounts, floor and cap numbers (P1 proposes; Jeff sets).
- D-21: which bonds change by how much on a forced rescue (amounts open).
- D-27, D-35: forced early leave and soft defeat; mechanics check of the flow (P0 g).
- D-26, D-36: benched Echo; combat spawn skip point and effects on stipend, rank, death record (P0 d).
- D-01: the shared refusal-threshold getter (P0 e). If none exists, report a blocker; do not copy a lookalike.
- D-12 and the ambush or engagement popup ordering (P0 f).
- Tier cuts get config keys with the same values in A1 (adds keys; moves no value). Confirm with Jeff if needed.
- Undecided designer proposals, shown as options in the mockup: rite preview (dashed bond lines), Sanctum spacing of an abandoned pair, crossing glow.
- Reduced-motion setting is unwired (V2-INFRA-013). Sound slot names are proposals. No audio owner.
- "Tomodachi Friends": the title Jeff means is unknown. Not blocking.
- Distress fear line: the designer's "65" is unconfirmed. The refusal bases read as 80, 88, 95 by band plus a calling offset.
- Notion (only on Jeff's yes, text shown in chat first, at the end of the story): rewrite BOND-004 and BOND-003; notes on INFRA-005 (retire hook, bond_death), INFRA-007 (contact_end), PROG-017 (health_delta), COMBAT-004, SANCTUM-004, -005 (meeting outside a party, D-33), -009, -016, VOICE-002 (252, 670), WEAVE-005 (257), VOW-003 (wire the vow bonus, D-28); new row "recover an abandoned Echo at a cost"; an owner for each of the nine unread trigger keys (D-30); fix STAGE-010 status (shipped) and EMOTION-002 order (253 before its dependency PROG-017).

## 7. Facts verified in the code (use these; do not re-derive)
- Bond writers (apply_score_delta): `BondConsequenceService` (8 triggers), `ContactController.gd:333`, `WeaveController.gd:316`, `RecruitmentService.gd:306`, `VowService.gd:364`. `SanctumController.gd:394` writes `party_encounters` only.
- Threshold decisions in four places: `ConfigService.get_bond_thresholds_cfg` (real), `VowService._get_bond_thresholds` (reads `data.bonds.*`, absent, falls to 30/-30), `ContactController` (reads `bond_triggers.thresholds`, absent), `ConversationService` and `WeavingRiteService` (literals -30 and 30). All equal today.
- `BondConsequenceService.apply_combat_bond_triggers` needs `encounter_ctx`. Nine of 17 `bond_triggers` keys have no reader. `bond_formation_rate_bonus` has no reader. `rival_incidents` is written and never read.
- The stop slot: `held_up` exists (`StageStopPolicy.gd:7`), cause `party` exists and nothing emits it. Guard set `explore_map.stop_events_seen`. The waiting surface pattern is `pending_situation_id` (`StageExploreSnapshotBuilder.gd:266-342`).
- Dispatch action count test: `flow_transaction/dispatch_action_count_is_95`; one new action type makes it 96.
- The `stage_explore` fingerprint golden (STAGE-010 handoff section 4): `5b3b9c16d455e8de6281d6dae4ffed03e1590285134dbc8ae016d5542920eb62`.
- Mockup style references: `docs/visual-plans/combat-feel-mockup.html`, `combat-guidance-mockup.html`, `combat-objectives-mockup.html`, `combat-*-approval.md`, `docs/stories/v2-stage-010/mockups/v3/`.

## 8. Uncommitted state
Uncommitted: `ANSWERS.md` (entry #94), `docs/stories/v2-bond-004/` (decisions, plan, handoff). Agents A0 will add test and shard map changes. Commit only when Jeff asks.

## Watch item: performance of bond calls (Jeff, 2026-12-12)
Jeff saw slowdown in routing and movement calculations and moved them to the background. Question: should bond calculations move too? Not investigated now; there is no test of the new Phase C code yet. Keep in mind:
- C0 `refusal_threshold` is a few dict lookups and integer math; combat already did the same inline. No concern expected.
- Phase C code to measure when it exists: distress reader and pull reader run on each Advance for every party Echo; `BondService` Ask queries that walk all pairs (`web`, `near`, `rival_count`, `support_and_density`, `entries_for`) are O(pairs) and are called from row builders and the arbiter.
- Before Phase D: time one Advance and one combat round with a full party and a large bond web (a timing probe, run by the main chat). Decide then whether any bond work belongs off the foreground.
Detail from Jeff (2026-12-12): the slowdown showed on LARGER MAPS and when ADVANCING RAPIDLY without a guard on the button. Consequences for Phase C and D:
- C1 to C3 rule: per Advance, run only the cheap distress check first (one threshold compare per party Echo, O(party)). Run the pull scale and any bond query that walks pairs (O(pairs)) ONLY when a distress is found. Never walk the whole bond web on every Advance.
- Do no bond work for an Advance that is blocked or ignored (a bond stop is pending, or the guard is running).
- The probe before Phase D: spam Advance on the largest map with a full party and a large bond web; time the dispatch with and without the bond hook; report the difference. Run by the main chat.

## Performance probe result (main chat, 2026-12-16, before Phase D)
- Largest map 82x77 (realm.02 stage index 6), party of 4, 50 Advances in a row through the real dispatch. Flag OFF median 121.0 ms; flag ON no distress 122.5 ms (+1 to 1.5 ms, inside noise); the Advance that fires a stop +4 to 5 ms once per stop; a refused `bond_pending` Advance 0.5 ms; `not_exploring` 35 us. No growth with map size or with 2 vs 6 pairs. Bond work per Advance is about 0.87 ms, 93% of it the `duplicate(true)` in `ConfigService.get_balance_data` called in `StageBondInterrupt.after_walk`.
- DECISION: no fix before Phase D. Optional clean-up later (read the loaded config without a copy; every callee must be read-only first).
- ADJACENT FINDING (outside this story, Jeff's original slowdown): the BASE Advance costs about 120 ms on the largest map even with the flag off: `advance_turn` service about 60 ms, one save flush about 50 ms per Advance, snapshot build about 7 ms. Candidate for a separate story: profile `advance_turn` and the per-Advance save flush. Needs Jeff's scope decision.
- Probe: `/private/tmp/claude-501/s/986808890972/scratchpad/perf/probe_perf.gd` (scratchpad, not in the repo).
