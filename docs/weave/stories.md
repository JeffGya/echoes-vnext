# Weave story drafts

Status: DRAFT for Jeff. Written in STE. No new Notion story row is proposed. Drafts stay here until Jeff
decides. All numbers are PROPOSED DEFAULTS. System reference: `docs/weave/thread-system.md`.
Decisions: `docs/stories/v2-weave-003/decisions.md`.

## A. V2-WEAVE-003 (current)

**Owner:** `sr-game-designer` (design); `mechanics-developer` (core); `ui-ux-designer` (UI).
**Depends on:** V2-WEAVE-001, V2-WEAVE-002, V2-MIG-002 (current row). No new dependency: V2-CONTINUITY-001 is Done and the bands already exist in `data.continuity.bands` (Jeff, 2026-12-03).
**Proposal from this round:** the "held and loose" model, D-01 to D-13.
**Must not take:** the loss clock; unease morale, barks, world cues, omen, incidents.

### Scope

| Part | Mark | Owner |
|---|---|---|
| One cap function for intake and snapshot; `arrived_seq`; derived held set; promotion | OWNED | WEAVE-003 |
| Only held Threads selectable | OWNED | WEAVE-003 |
| Cap expansion by Continuity band (config) | OWNED | WEAVE-003 |
| Thread display: Ready and Loose states, the string, Realm result facts | OWNED (UI) | WEAVE-003 |
| Dormant loss logic: `advance_reserve_loose`, unravel, ledger, Continuity -3, morale -6, skip and Defer rules, `unwired` marker | OWNED, UNWIRED | WEAVE-003 |
| Last-step state (Coming undone) and unravel strip line | OWNED, reachable only when wired | WEAVE-003 |
| Temporary `debug.thread.grant` and `debug.thread.age` | OWNED, TEMPORARY | WEAVE-003; removed by SANCTUM-004 |
| The tick source (what counts as a tick) | SEAM | SANCTUM-004 |
| Derived "a Thread is loose" fact | SEAM | read by SANCTUM-004 and 005 |
| Unease morale, barks, world cues, omen, incidents | NOT HERE | SANCTUM-004 / 005 |
| Clue words for Thread states and "not ready" | NOT HERE | WEAVE-004 |
| Fallout severity bands; "let it go" act; player-chosen promotion; reserve composition | NOT HERE | WEAVE-005 |
| Partially Integrate, Distort, rescue of a loose Thread | NOT HERE | WEAVE-006 |
| Thread stat and Storyweight effect | NOT HERE | owner not named |
| Echo weaving history | NOT HERE. Home: V2-WEAVE-006 (B4), decided by Jeff 2026-12-05. No placeholder slot in WEAVE-003. | WEAVE-006 |
| Back-navigation emotion tick loophole | NOT HERE | owner not named |
| Final player-facing words | NOT HERE until the last step | Jeff |

### Exit criteria (PROPOSED)

1. A Thread beyond the cap is loose. It is counted, drawn on the string, and cannot be woven.
2. Weaving a held Thread promotes the oldest loose Thread. Order is by `arrived_seq`.
3. The rite screen, `weave.select_thread`, `weave.begin_rite` and `get_candidates` refuse a loose Thread.
4. The cap grows with the Continuity band. A band drop never shrinks it.
5. The dormant function passes all direct-call tests. No production code calls it, except the temporary debug command.
6. Nothing ages and nothing is lost in normal play (D-13).
7. Every counting reader says "held" or "all" on purpose (table in `thread-system.md` part 4).
8. Realm result and Realm Select name what entered held and what is loose.

### Definition of done (PROPOSED)

- Compile check passes after every change. Filtered suites pass. CI runs the full suite.
- Each moved test value has one named cause.
- The `reserve_unwired` suite fails if a second production caller appears.
- The UI matches the approved mockup. No ID or raw number on screen. Mouse and touch work.
- Jeff approved every player line (ANSWERS #89). Copy is the last step.
- `docs/weave/` and the integration map are updated. Jeff tests in game. Then commit.
- Notion notes are the final step, shown in the chat first.

### Build order (from the approved plan)

0 Documents and decisions. 1 Characterize today's behaviour. 2 Cap, order, held set. 3 Expansion.
4 Dormant loss logic. 4b Temporary test commands. 5 Snapshot projection. 6 Combined verification (`qa-verifier`).
7 UI. 8 Docs, Jeff tests, commit. 9 Notion notes. Backend before frontend.

### Test plan for Jeff (TEMPORARY commands)

Facts checked on 2026-12-03: `ui/components/DebugPanel.gd` and `DebugController.gd` have no Thread command today.
The guard `flow_transaction/dispatch_action_count_is_95` (`tests/FlowTransactionTests.gd:296`) counts dispatch labels.
Two new labels move it by +2 (named cause). Exact console syntax is set at build step 4b and written here before hand-over.

| Command (name set at 4b) | What it does |
|---|---|
| `debug.thread.grant` (count, virtue, tier) | Adds Threads through the intake path, so they get `arrived_seq`. Dev only. May stay if Jeff wants it. |
| `debug.thread.age` (steps, optional `trigger_id`) | The ONLY production caller of `advance_reserve_loose`. It stands in for the SANCTUM-004 clock. It reports what happened in the console and the result strip. |

Both are marked `TEMPORARY (remove when V2-SANCTUM-004 wires the clock)`.

Real play (no debug): start a new save; clear the opening Realm (1 Thread); clear `realm.01` (pays 1 to 3 Threads);
repeat until the reserve holds 5 or more Threads. This takes 2 to 3 Realms.

Debug sequence in the F1 console:
1. Grant 6 Threads (cap is 4).
2. Open the Sanctum. Check the string.
3. Open the Weaving Rite from an Echo. Weave one Thread (Accept or Reject).
4. Run `debug.thread.age` several times.
5. Open the Sanctum and Realm Select again.

What to watch:
- Threads 1 to 4 show as Ready. Threads 5 and 6 show as Loose.
- Realm result names what entered held and what is loose.
- The rite screen lists only held Threads.
- Weaving one Thread promotes the oldest loose Thread. The next age call is skipped.
- After enough age calls with no weaving, one loose Thread unravels per call: Thread gone, Continuity down by 3,
  drawn Echoes lose morale, a ledger line and a strip line show. Clean Threads last longer.
- When Continuity reaches the band that opens cap 5 (role, 15 points), the oldest loose Thread is promoted.

State this plainly at hand-over: the real clock is absent. Ageing and loss run only from the temporary command until SANCTUM-004.

## B. Follow-ups

### B1. V2-WEAVE-004 (Ready, Order 256)
- **Owner:** `mid-game-designer` (vocabulary) with `sr-game-designer`.
- **Depends on:** V2-WEAVE-002.
- **Proposal from this round:** add clue words for Thread states (held, loose, last step) and for "not ready".
  Check that "Ready" (Thread) does not clash with Echo readiness (`readiness` clue group). Final words are Jeff's.
- **Must not take:** Thread state rules, cap values, or the loss clock.

### B2. V2-WEAVE-005, Foundation row (Draft, Order 257)
- **Owner:** `sr-game-designer` then `mid-game-designer`.
- **Depends on:** V2-WEAVE-002. V2-PROG-012 (row 251) is Done, so it is no longer a concern (Jeff, 2026-12-03).
- **Proposal from this round:** fallout severity bands for non-chosen Echoes. WEAVE-003 reuses the existing rite fallout
  mechanism for the unravel morale cost (-6). If WEAVE-005 changes severity bands, the unravel cost must be re-checked.
- **Must not take:** the loose Thread lifecycle.

### B3. V2-WEAVE-005, Expansion row (Draft, Order 500)
- **Owner:** `sr-game-designer`.
- **Depends on:** V2-WEAVE-003, V2-WEAVE-004.
- **Proposal from this round:** takes the "let it go" act (clog exit), player-chosen promotion, and reserve composition
  (a decision beyond oldest-first). WEAVE-003 ships oldest-first only (D-11).
- **Must not take:** the cap numbers WEAVE-003 sets, or the clock.
- **Design note (Jeff, 2026-12-04): Threads in an ongoing Realm. Not built in WEAVE-003.**
  - WEAVE-003 shows only full Threads in the reserve: held, loose, last step, and the Realm Select result.
  - The GDD says stages add recovery segments to the Realm recovery track. Full Threads form only when the Realm completes.
  - To design here: how a Thread that is still forming looks (a) when the Keeper returns to Realm Select with the Realm not cleared, and (b) between stages and paths.
  - `RealmRecoveryCord` still has the old look and palette. Restyle it with the ThreadString look when this is designed.
  - `ThreadString` and `ThreadSlotItem` could take a "forming" bead state. WEAVE-003 does not provide it.
  - Why this row: it is the only live Thread-reserve row after WEAVE-003 (Draft, Order 500). No live row covers the Realm recovery display. Jeff chose to attach it to an existing story, not create one (2026-12-04). Confirm the choice at hand-over.

### B4. V2-WEAVE-006 (Draft, Order 430)
- **Owner:** `sr-game-designer`.
- **Depends on:** V2-WEAVE-002, V2-WEAVE-004, V2-PROG-013.
- **Proposal from this round:** Partially Integrate and Distort as possible ways to rescue a loose Thread.
  Give `weave_memory_marks` a meaning (they have no production reader today: `WeavingRiteService.gd:131-139`).
- **Must not take:** the Defer skip rule. It must not give marks a second meaning.
- **Design note (Jeff, 2026-12-05): weaving history. Not built in WEAVE-003.**
  - The player must be able to see which Threads were used with a specific Echo, and which Threads were used in general.
  - Core (first): an attempt record. One entry per weave attempt: the Echo, the Thread (virtue and quality tier), the outcome, and when it happened. It must hold every outcome this story adds: Accept, Reject, Defer, Partially Integrate, Distort and rescue of a loose Thread.
  - Data today: Accept leaves `woven_threads`. Defer leaves `weave_memory_marks`, which no code reads (`WeavingRiteService.gd:131-139`). Reject leaves only a count per Echo.
  - UI (after the core): a per-Echo view in the Echo detail, and a general view across all Echoes. The words come from WEAVE-004. No IDs and no raw numbers on screen.
  - WEAVE-003 ships only the rite entry. It builds no placeholder slot (Jeff, 2026-12-05).
  - Why this story: it already gives `weave_memory_marks` a meaning and adds the new outcomes. The record must be shaped once.
  - Depends on WEAVE-004 for the words.

### B5. V2-SANCTUM-004 integration note (Ready, Order 340; no scope change)
- **Owner:** SANCTUM-004 story owner.
- **Depends on:** V2-SANCTUM-001, V2-CONTINUITY-001.
- **Proposal from this round:**
  1. Call `ThreadService.advance_reserve_loose` once per tick from the pulse.
  2. Own the trigger and cadence. Jeff's input: one tick per completed Realm, not per stage.
  3. Read the derived "a Thread is loose" fact for unease morale, barks and world cues.
  4. Re-tune the loss values against its cadence.
  5. When it wires the real call, remove `debug.thread.age`, update the `reserve_unwired` suite and the dispatch-count guard.
- **Must not take:** Thread lifecycle rules or cap values.
- Also note for SANCTUM-005 (Order 248): it reads the same fact for incidents. It depends on SANCTUM-004.

### B6. Unowned items (no owner named; Jeff decides; no new row proposed)

| Item | What is missing | Proposal | Must not take |
|---|---|---|---|
| Thread stat and Storyweight effect (GDD 13.2) | No story owns what a Thread does to an Echo's stats or Storyweight | Jeff names a story. WEAVE-003 changes no Thread effect. | WEAVE-003 scope |
| Clog exit and "let it go" act | D-11 left it out | Goes to WEAVE-005 Expansion (B3) | WEAVE-003 |
| Rescue of a loose Thread by Partially Integrate or Distort | Needs the contested rite | Goes to WEAVE-006 (B4) | WEAVE-003 |
| Back-navigation emotion tick loophole | A player can recover emotion by moving between Sanctum screens (`FlowRuntime.gd:232`, `apply_sanctum_emotion_tick`) | Report only. Owner not named. Likely close to SANCTUM-004 because it is a clock. | WEAVE-003 |
| Echo weaving history | Echo detail should show woven Threads and attempts. Data today: `woven_threads` (Accept), `weave_memory_marks` (Defer, no reader), a per-Echo reject count only for Reject. Needs an attempt record and a reader. **Home: V2-WEAVE-006 (B4), decided by Jeff 2026-12-05.** | WEAVE-003 ships only the rite entry. No placeholder slot (Jeff, 2026-12-05). | WEAVE-003 |
