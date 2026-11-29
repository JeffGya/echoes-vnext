# V2-ITEM-001b: handoff

Written in STE. Last update: 2026-11-29, after U12 and D-105 (HEAD `8a3aa59a`). The story is BUILT: backend (C0 to C12) and UI (U1 to U12) are done and Jeff has played the event from the F1 debug menu ("looks good, everything works", 2026-11-28).

Read this file first if you start V2-ITEM-002, V2-ITEM-003, V2-ITEM-004 or any story that touches the pickup event. Section 2 lists every part that is NOT connected to the regular game and says when it must go to production.

## 1. Where things are
- Branch `claude/echoes-v2-item-001b-ui-pr4` (LOCAL, not pushed). Worktree: `/Users/jeffreygyamfi/Sites/echoes-vnext/.claude/worktrees/v2-economy-004-item-costs-f68f4c` (the folder name says economy-004; the story is 001b).
- Merged: PR 1 (#131, C0 to C8), PR 2 (#132, C9 to C12), PR 3 (#137, U1 to U7). NOT merged: PR 4 = U8 to U12 (swap, Skip/Continue/leave prompt, Resolve item row, F1 debug menu, copy review, swap slot). Jeff says when to push and open PR 4 (D-86 l). `origin/main` has a docs-only PR (#138); an earlier dry-run rebase was clean.
- Last full run: see section 6.
- Records: `decisions.md` (D-01 to D-105; later decisions win), `follow-ups.md` (the unwired register, rows 1 to 21), `pick-numbers.md`, `copy-review.md`, `docs/inventory-and-items-design.md`, `CONVENTIONS.md` section "Pickup event (V2-ITEM-001b)" (the contract), `docs/screens.md` (F1 Debug Menu), `docs/resolve-snapshot-block-spec.md` (block 18), `ANSWERS.md` #91 and #92.
- The UI contract is the played mockup `docs/visual-plans/pickup-event/pickup-event-playable.html` (D-36). Art kit: `art-kit.html` in the same folder.

## 2. NOT connected to the regular game, and when it goes to production
"Regular game" means: a player who starts a release build and plays. In that build the pickup event NEVER opens, because nothing produces finds. This section lists every part that is built but unreachable, debug-only, tool-only or without a setter. The "Production gate" column is the builder's PROPOSED timing. Jeff confirms or changes it.

### 2a. The event itself: built, but unreachable in real play
| Part | State | Production gate |
|---|---|---|
| `PickupFinds.finds_for_win` (`core/inventory/PickupFinds.gd`) | Returns `[]` when no debug finds are armed. A real won fight therefore opens NO event. Only the debug scenes `event_now` and `arm` produce finds. (Register row 1; marker `# UNWIRED (target: V2-ITEM-002)`.) | V2-ITEM-002 MUST wire a real source of finds. Until then the whole event (core, UI, Resolve item row) is dead code in a release build. |
| Item catalogue: `data.inventory.definitions` in `data/balance.json` has 0 entries | Real items do not exist. Names, grades, images and descriptions are placeholders from the fixture `tests/fixtures/inventory_placeholders.json` (ids `ph_weapon_a`, `ph_charm_a`, `ph_relic_a`, `ph_consumable_a`). (Rows 2 and 10; markers in `PickupSnapshotBuilder.gd` `name_of` and `PickupDetailsCard.gd`.) | V2-ITEM-002, together with the finds source. The details card has no description line until the catalogue gives one. |
| `record_found_items` | An open question since the C-steps: who calls it for real drops? | V2-ITEM-002 decides. |
| Finds cap bands above realm.02 (1.75, 2.5, 3.5) | Placeholders. Only 1.0 and 1.25 are approved (D-46). (Row 10; marker in `FindsRules.gd`.) | When realm 3 exists, or in V2-ITEM-002. |
| `freeze_at` 0.5, `sense_base` 0.0, `severe_from_status`, the finds chance numbers | Tuned by probes P1 to P3, not by real play. P3 (100 fights) shows a chooser freezes exactly when its status at the event is strained or worse. The real freeze rate in a campaign is not measured. (Row 16.) | Measure after real finds exist, before the first player build. The number is Jeff's. |
| The emotion effect of the reaction (plus, none, minus) | Core stores a reaction CLASS only. No `EmotionService` call. (Row 4.) | Home: `V2-ITEM-002`. Before the first player build if the reaction should matter. |
| Swap with equipped or in-use items; recycle route for the dropped item; pack size by progression | Ignored today: swap legality skips equipment (row 5), the dropped item is lost (row 6), pack size is config only (row 7). | V2-ITEM-003, V2-ITEM-004 and V2-CONTINUITY-002. The lost item is a data-loss rule: do not ship real items before V2-ITEM-004 or a decision that loss is intended. |

### 2b. Debug-only: stays in the code, never reaches a release player
| Part | Where | State | Production gate |
|---|---|---|---|
| F1 debug menu and the DBG button | `ui/components/DebugSceneMenu.gd/.tscn`, `DebugScenarios.gd`, `DebugSceneReport.gd`, `DebugSceneState.gd`; `ui/AppRoot.gd` | Hidden when `OS.is_debug_build()` is false (`debug_allowed`, `apply_build`). Unit seams test the gate. | Stays. Before the first release export: do one real release export and check that F1, the DBG button and the console are absent. No release export was run in this story. |
| Console commands `pickup scene check`, `pickup scene apply`, `inventory produce [direct\|gather\|event\|arm]` | `ui/AppRoot.gd` (`_run_pickup_command`, `_run_inventory_command`) | Each refuses with "debug builds only" in a release build. | Stays. |
| Core debug actions `debug.pickup.scene.check`, `debug.pickup.scene.apply`, `debug.inventory.produce` | `core/runtime/controllers/DebugController.gd`, `core/inventory/PickupDebug.gd` | The gate is in `ui/` only. The core actions are unchanged and accept any sender. Today only the F1 menu and the console send them. This is the project-wide pattern for all `debug.*` actions. | Before the first player build, Jeff decides whether core must also refuse `debug.*` actions in a release build (a project-wide choice, not a 001b change). |
| Armed finds `FlowContext.pickup_armed` and `pickup_armed_opts`, the `armed` argument of `PickupFinds.finds_for_win`, the cap override in `ActiveStageService` | `core/state/flow/FlowContext.gd`, `core/inventory/PickupFinds.gd`, `core/realms/ActiveStageService.gd` | Never persisted. Only debug arm writes them. | Stays. When V2-ITEM-002 adds the real source, keep `armed` as the test and debug override. |
| `debug_pickup_seq` counter on the stage (`PickupDebug.SEQ_KEY`) | `core/inventory/PickupDebug.gd` | Written lazily by `event_now`, so event ids are `debug.<seq>`. It can sit in a debug save. | Stays. Harmless in a normal save (never written there). |
| Fixture dependency: debug scenes read `res://tests/fixtures/inventory_placeholders.json` | `DebugController._PRODUCE_FIXTURE` | `export_presets.cfg` has `export_filter="all_resources"`, so `tests/` ships today. If an export drops `tests/`, the scenes answer `fixture_missing`. | Decide the export filter before the first release export. Do not exclude `tests/` and then expect debug scenes to work. |
| Return from an `event_now` card to the path | `DebugController` | Runs the real stage-entry steps (vow stage entry, session reset) as if a fight was won. (Row 15.) | Stays debug-only. |
| `debug.recipe.run` and the console `recipe` command | Same files; belongs to ECONOMY-004, not 001b | Same gate as above. It reads `tests/fixtures/recipe_placeholders.json`. | Same decision as the core debug actions. |
| The dispatch guard (92 labels, includes the 2 debug labels) | `FlowTransactionTests` | Counts the debug actions. | Update the number when any action is added or removed. |

### 2c. Test and tool code: never part of the game
| Part | Where | Production gate |
|---|---|---|
| Real-board test fixture and scenarios | `tests/fixtures/PickupRealBoard.gd` | None. Do not remove. |
| Screenshot stills (`pickup_*`) | `scripts/screenshot.gd` | None. Run by the main chat only. |
| Probes P1 to P3 (`pickup_probe`; `PICKUP_PROBE_FULL=1`, `PICKUP_PROBE_FIGHTS=<N>`) | `tests/` | None. Re-run P2 after any change to the chooser score; re-run P3 after real finds exist. See section 5. |
| Guard suite `pickup_unwired` | `tests/PickupUnwiredTests.gd` | Do not remove. It keeps markers and `follow-ups.md` in step. |
| Mockups, art kit, review pages | `docs/visual-plans/pickup-event/` | Not shipped. Keep as the design record. |

### 2d. Built but with no setter or no source
| Part | State | Production gate |
|---|---|---|
| Reduced motion flag `StopMarkMotion.reduced` | The pickup event reads it everywhere (D-82). Nothing sets it outside tests and stills. A player with reduced-motion needs gets full motion. The camera move at event start ignores it (`CombatBoardScreen.gd`). (Row 20.) | Before the first player build: `NEW "Reduced motion setting"` (a settings switch). |
| Audio | The pickup event has no sound at all: no hop tick, flip, flight, deposit or swap sound. (Row 21.) | `NEW "Pickup sound pass"` in an audio pass. Not blocking, but note it before any trailer or press build. |
| Chooser replies after a swap (six lines in the mockup) | Core has no "temper" key, so only `line.swap_done` shows. (Row 19.) | Home: `V2-ITEM-002`, when Jeff decides how the chooser reacts. |
| Intro short and brief forms | Only Skip exists. Each intro plays in full. (Row 12.) | Home: `V2-ITEM-002`, after enough play. |
| `confirm_leave_items` on new Directives | Set for Scout Carefully (true) and Seek Signs (false). (Row 9.) | V2-DIRECTIVE-003: each new Directive sets it. |

### 2e. Accessibility and input work that is NOT done (Jeff's own later pass, D-91)
The event is built and tested for mouse and phone touch only. Before the first player build, a separate pass must add:
- Screen reader: no find mark announces itself. Marks have `focus_mode` NONE and focus on them is virtual (`PickupFindsLayer.set_focus_index`). Decide six hidden focus buttons or another way. The pack tiles already switch focus mode.
- The leave prompt has no Esc, no focus entry and no screen-reader name. Keys are ignored by the board while it shows.
- The Tab cursor can reach a lost-look mark and shows its ring; Enter does nothing there.
- Gamepad B: `ui_cancel` has Esc only (Jeff chose that on 2026-11-24). Adding joypad B changes the global input map.
- Contrast: the blocked-button text measures 3.98:1; Jeff exempted it (D-90).
- Reduced motion: see 2d.

### 2f. Open design and engineering decisions (none is built; all are Jeff's)
| # | Question | Why it matters for production |
|---|---|---|
| Row 17 | `realm.seed` is a 63-bit integer saved as a JSON number and can lose digits after a reload. Every seeded stream that reads it is affected (finds roll, chooser draw). Project-wide and older than 001b. Needs an opus determinism check. | A reload can change the finds roll. Fix before real finds exist. Story `NEW "Realm seed survives a save reload"`. |
| Row 18 | The event opens in the fight-ending dispatch. The win relief (fear -5, morale +10) runs in a later dispatch. A chooser freezes on its fear from BEFORE the relief. Built as is. | Changes the order of two dispatches. Decide before tuning (row 16). Home: `V2-EMOTION-002`. |
| Row 13 | A reload during the event skips the win steps (emotion drift, vow discovery check, ally field clear), because the machine is in RESOLVE. Older than 001b for the Resolve card. | Fix before real finds exist, or the steps are lost after a reload. Story `NEW "Win steps after a reload"`. |
| Finding 6 (U12 QA) | One stage holds one pickup record (`stage.pickup`). A later event in the same stage replaces it, so the slot of an earlier swap is forgotten. Not reproduced. | Only matters when one stage can host two events in play. Re-check when V2-ITEM-002 adds real finds. |
| D-16 | What Resolve shows beyond the `data.pickup_result` block. | Decide with the catalogue. |
| Q4 | The real size of the emotion plus and minus. | With the reaction story. |
| D-32, D-72 | Items that lie where the enemy fell and no-kill objective anchors were dropped; the event uses seeded board tiles. | Jeff may reopen as a new story. |
| Row 14 | UX redesign items: pack discoverability, text size, panel placement. | Jeff's UX redesign, design document Q12. |

## 3. What is built (short)
After a won fight with finds, an event plays on the combat board before Resolve (snapshot type `flow.pickup`; a phase of the encounter, not a machine state, D-58). The finds count is a rolling chance by encounter rank, capped by realm scale (D-46 to D-51). One standing Echo is drawn with equal chance; a drifting mote shows it (D-05, D-21, D-76). The chooser scores the finds by its own traits (D-06, D-12). A frozen chooser takes nothing and no swap is offered (D-39, D-43). Items show as hidden cards and reveal when chosen (D-37, D-45, D-74). Items go into the Travel pack; an item that does not fit stays on the ground (D-41, D-55). The Keeper has one swap per path, only when the pack is full (D-27, D-28). In a swap the incoming item takes the slot the Keeper picked (D-105). Details float next to any visible item (D-25). The Directive decides the "Leave these behind?" prompt (D-35, D-93). Reaction is a class only (D-29, D-33, D-34). Echoes and finds stand on real board tiles chosen by a seeded rule in core (D-72). Resolve shows a block with the items (D-97). All player-facing copy is approved (D-104).

Contract pointers:
- Snapshot: header of `core/state/flow/states/venture/PickupSnapshotBuilder.gd`. Core emits keys and ids, never player text.
- Actions: `pickup.skip`, `pickup.continue`, `pickup.swap.start`, `pickup.swap.confirm`, `pickup.swap.cancel` (in `snapshot.actions` by phase); per-row `pickup.select { find_id | pack_id }` and `pickup.swap.pick { id }` (NOT in `snapshot.actions`).
- Every action is refused with `error_outcome(reason)` when there is no event (`no_event`), the last snapshot is not `flow.pickup` (`not_pickup`) or the event ended (`ended`).
- Session `{ phase, swap_origin, swap_target, selected }` lives in `FlowContext.pickup_session`, volatile. A reload resumes at idle.
- Swap slot: core stores `record.swap.slot` (index of the dropped entry in `PickupSwapRules.pack_entries`); `PickupSnapshotBuilder._at_dropped_slot` places the incoming item there. A record without `slot` keeps append-last. Ints come back as floats after a JSON reload (`int()` cast).
- Tunables: `data.inventory.pickup` in `data/balance.json` (`pointer_look`, `finds_cap_by_realm_scale`, `finds_chance`, `severe_from_status`, `pack_capacity`). No tunable is left in code except maths (D-83).
- UI components to reuse (LESSONS #47): `ItemDetailsBlock`, `ItemActionButton`, `PickupChoiceBar`, `ItemResultRow`, `PickupPackStrip`, `PickupDetailsCard`.

## 4. Corrected facts (use these; older notes are wrong)
| Fact | Source |
|---|---|
| The P2 pass line: M1 15% to 60%, M3 at least +0.5, M4 at least 70%. `sense_base` is 0.0 (M1 17.1%, M3 +0.609, M4 99.0%: a narrow pass). | D-63, D-67 |
| An uncalled Echo has no Calling term. `freeze_at` stays 0.5. | D-64 |
| The pending result keeps `terrain`, `placement_seed` (String) and `bounds { w, h }` as top-level keys. | D-66 |
| The reaction key for "no effect" is `none`. Values: `plus`, `none`, `minus`. | `PickupCase.gd` |
| `LAPS_MIN` and `LAPS_MAX` are retired (D-77). `SEVERE_FROM` is now `severe_from_status` in config. | D-77 |
| The plan file says `pickup.swap.apply`; the real swap actions are `.start`, `.pick`, `.confirm`, `.cancel`. The builder is `PickupSnapshotBuilder.gd`, not `PickupEventPlan.gd`. | C8, C12 |
| The dispatch guard is 92 labels. | `FlowTransactionTests` |
| The runner reports 159 registered suites: 13 shards plus one merge suite (`movement_fallback`). | `scripts/run-tests-sharded.sh` |
| The three `clear_path_marks` sites: `StageSettlementService.gd`, `VentureController.gd`, `ActiveStageService.gd`. | C0 |
| `PickupEventPlan.build` still lists picks in pick order, last; only tests read `plan.pack`. Fix it if a later screen reads it. | D-105 notes |
| After a swap and a reload the chooser may stand next to another find than in the live session (presentation only). | D-78 |
| Traps: the chooser `actor` must be an `EchoActor.from_echo` view; `find_id` sorts as a String; a tie goes to the LOWER `find_id`; never name a method like an `Object` method (`_set` clashed); grep every suite run for `SCRIPT ERROR` as well as the `Tests:` line. | C-steps |

## 5. How to test and run
- Play it (debug build): launch windowed `/opt/homebrew/bin/godot --path <worktree> --windowed --resolution 1600x900`, open F1, Path tab. "Pickup event now (from the path)" opens an event at once. "Arm finds for the next real fight" opens it after the next real win. Each scene is Check, then Apply, then "Yes, apply". Both need the path view.
- Compile: `/opt/homebrew/bin/godot --headless --check-only --quit --path <worktree>`. After a new `class_name`: `godot --headless --import --path <worktree>`.
- Filtered suites: `-- tests =suite1,suite2` with `/usr/bin/perl -e 'alarm shift; exec @ARGV' <secs>` and an own `ECHOES_TEST_SAVE_DIR`. A name that matches nothing prints the suite list and NO `Tests:` line. Suite names are not file names (the planner tests are in `pickup_ui`).
- Full suite: `ALARM_SCALE=3 scripts/run-tests-sharded.sh "$(git rev-parse --show-toplevel)"` in the background. A single-process full run exceeds one hour. Shard 13 (with `pickup_ui`, about 540 s) has an 1800 s alarm since 2026-11-29. On a busy machine, still use `ALARM_SCALE`.
- Stills: `godot --path . --resolution WxH --script res://scripts/screenshot.gd -- <fixture> <out_dir>`.
- Probes (main chat only): default `... -- tests pickup_probe`; full `PICKUP_PROBE_FULL=1`; P3 `PICKUP_PROBE_FIGHTS=<N>` (refuses without `ECHOES_TEST_SAVE_DIR`). Run times are not recorded.

## 6. Last verification
Full sharded run on 2026-11-29 at HEAD `8a3aa59a` (`ALARM_SCALE=3`): `COMBINED: 3327 total, 3327 passed, 0 failed`; `COMBINED RESULT: PASSED`; exit 0; the merge step judged the legacy ledgers of 13 of 13 shards. Shard 13 (with `pickup_ui`, 323 tests, 537 s) finished in 920 s: no alarm hit.
Log noise in shard 11 (both tests pass; neither file is changed by this story, but the run was NOT compared with `main`):
- `SCRIPT ERROR ... Nonexistent function 'error' in base 'Nil'` at `EarningsService.gd:316`, from `StageObjectiveTests._t_skipped_pays_completed_only` (the test passes a null logger to a safety-net path). `EarningsService.gd` is not in this branch's diff against `main`.
- Engine ERROR `Node not found: "PrebattlePanel"` from `Stage004SeamTests._t_realm_target_minima_and_spatial_caps`.
Earlier this session (before D-105): filtered core 107/107, UI-side 503/503, QA-fix round 103/103, 0 script errors in those runs.

## 7. What Jeff must still decide or do
1. Say when to push and open PR 4. (A PR without a push does not exist; nothing is pushed.)
2. Approve the Notion drafts (the `V2-ITEM-001` update and the new rows in section 8); nothing is written without his yes. Re-export the backlog CSV so it has `V2-INFRA-007`.
3. Confirm or change the production gates in section 2.
4. The decisions in section 2f.
5. A limit for `severe_from_status`.
6. Whether to add short notes on the OPEN target stories (V2-ITEM-002, V2-EMOTION-002, V2-INFRA-007). Never on a Done story (Jeff, 2026-11-29).

## 8. Notion homes for the follow-ups (Jeff, 2026-11-29)
Jeff's rule: put follow-ups with OPEN stories. Never add notes to a Done story. Make a new row only when no open story fits. Notion is the source of truth; the repo CSV can lag. Written to Notion on 2026-11-29 (Jeff approved the drafts): see the end of this section.
| Row | Item | Home | Marker site |
|---|---|---|---|
| 4 | Pickup reaction effect | `V2-ITEM-002` | `PickupEventService.gd:149` |
| 12 | Pickup intro short forms | `V2-ITEM-002` | `PickupSnapshotBuilder.gd:31` |
| 16 | Pickup tuning from real play | `V2-ITEM-002` | `PickupPick.gd:51` |
| 19 | Pickup swap reactions | `V2-ITEM-002` | `PickupUiText.gd:12` |
| 18 | Pickup event after the win relief | `V2-EMOTION-002` | `FlowRuntime.gd:1857` |
| 13 | Win steps after a reload | `V2-INFRA-007` (open in Notion, Ready). It is NOT in the repo CSV yet, so the marker still says `NEW "Win steps after a reload"` until the CSV is re-exported. | `FlowResolveState.gd:39` |
| 1, 2, 10 | Real finds, catalogue, cap bands | `V2-ITEM-002` | `PickupFinds.gd`, `PickupSnapshotBuilder.gd`, `FindsRules.gd` |
| 5 | Swap with equipped items | `V2-ITEM-003` | `PickupSwapRules.gd` |
| 6 | Recycle route | `V2-ITEM-004` | `PickupEventService.gd` |
| 7 | Pack size by progression | `V2-CONTINUITY-002` | `InventoryService.gd` |
| 9 | `confirm_leave_items` | `V2-DIRECTIVE-003` | `DirectiveService.gd` |
| 8 | Use of materials | `V2-ECONOMY-003` (no code) | none |

New Notion rows (no open story fits; Done stories get no notes):
| Title | Row | Proposed moment | Marker site |
|---|---|---|---|
| `NEW "Realm seed survives a save reload"` (`V2-MIG-002` is Done) | 17 | Foundation, before `V2-ITEM-002` (the finds roll reads the seed) | `PickupEventService.gd:88` |
| `NEW "Reduced motion setting"` | 20 | Foundation, near the end, before any player build. It may fold with Jeff's later accessibility pass | `StopMarkMotion.gd:7` |
| `NEW "Pickup sound pass"` | 21 | Expansion (an audio pass) unless Jeff wants audio in the Foundation build | `PickupPointerMote.gd:141` |
| `NEW "Pickup UX redesign"` | 14 | Foundation end, after Jeff's playtests (no marker; row 14 is exempt) | none |

Notion writes done 2026-11-29:
- `V2-ITEM-001` is updated: Status `In Progress` (set `Done` when PR 4 merges), Repo Evidence and Definition of Done now record 001a and 001b as built.
- Four new rows (Status Draft): `V2-INFRA-012` realm seed (row 17, Foundation, order 244.5), `V2-INFRA-013` reduced motion (row 20, Foundation, 265), `V2-INFRA-014` pickup sound pass (row 21, Expansion, 575), `V2-INFRA-015` pickup UX redesign (row 14, Foundation, 265.1).
- The markers for rows 17, 20 and 21 still say `NEW "<title>"`, because the repo CSV does not have the new codes. After the next CSV re-export, change them to `V2-INFRA-012`, `V2-INFRA-013` and `V2-INFRA-014`, and row 13 to `V2-INFRA-007`, in `follow-ups.md` and the code markers.

## 9. Rules to keep (Jeff's working style)
- Write to Jeff in STE with Done / Next / Need from you. Show every proposal in the chat in full before asking him to decide (ANSWERS #90). Ask one question at a time. Player-facing text never follows STE.
- Design leads; scope comes at build. Every design brief names a research step on comparable games (XCOM, Gears Tactics, Tomodachi).
- Roles only. Builders never verify their own work. Long runs, `godot --import`, screenshots and the full suite belong to the main chat. Agents run short filtered suites with an own `ECHOES_TEST_SAVE_DIR`.
- Never reorder an RNG draw. Never touch the `stage.settle` stream. Tunables in `data/balance.json` (ANSWERS #83). No save repairs (ANSWERS #88). Never change the GDD. One shared component, not copies (LESSONS #47).
- Player copy is Jeff's. The 001b copy is approved (D-104). New copy is a PROPOSAL until he approves it (ANSWERS #89).
- Mouse and touch first; keyboard, gamepad and accessibility are Jeff's later pass (D-91).
- Commit each verified step; no push and no PR until Jeff says. No Notion write without his yes.
- A new unwired part needs a marker `# UNWIRED (target: <story code or NEW "title">): <what>` at the seam and a row in `follow-ups.md` (the suite checks both). Do not write the word UNWIRED in any other comment in `core/` or `ui/`.

## 10. Step history (short)
| Step | Result |
|---|---|
| Step 0 | Records: design document, pick numbers, follow-ups, D-57 to D-62. |
| C0 to C8 | Characterization tests, finds rules, Directive flag, pick rule, chooser and swap rules, seam cap, event service, `flow.pickup` snapshot, controller and seven actions. PR 131. |
| C9 | Wiring: hook `FlowRuntime._open_pickup_event`, pending-result hold, end mark, Continue, resume, Resolve block 18. |
| C10 | Debug producer modes `event` and `arm`, scene check and apply, console commands. Guard 90 to 92. |
| C11 | Probes P1 to P3. P2 failed at `sense_base` 0.3; D-67 set 0.0. |
| C12 | Suite `pickup_unwired`, markers, register, docs. PR 132. |
| U1 to U7 | Copy module, stage and board on real tiles, pack strip, pointer mote, planner, camera, hit rules, focus, details card. PR 137. |
| U8 | Swap: pick, preview, confirm trade, lost-look ghosts, shared `ItemActionButton` (D-87 to D-92, D-96). |
| U9 | Real Skip and Continue, leave prompt, close animation, shared `PickupChoiceBar` (D-93 to D-96). |
| U10 | Resolve item row from `data.pickup_result` (D-97 to D-99). |
| U11 and U11a | Combined QA (D-103); general F1 debug menu (D-100 to D-102). |
| U12 | Copy review applied (D-104); swapped-in item takes the picked slot (D-105). Jeff played the event from F1 and approved. |
