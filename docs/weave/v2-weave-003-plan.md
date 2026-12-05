# V2-WEAVE-003 PLAN: Thread reserve cap, held and loose Threads, Continuity expansion

Status: **living plan, updated 2026-12-04.** Backend (steps 0 to 6) is DONE and in PR 143. Step 7 (UI) is next.
Written in STE. All numbers are PROPOSED DEFAULTS. Jeff sets every number and approves every player line (ANSWERS #83, #89).
This file replaces the earlier plan that lived outside the repo (it used the word "fray"; the word is now "loose").

Related files:
- Decisions D-01 to D-36: `docs/stories/v2-weave-003/decisions.md`
- Running handoff: `docs/stories/v2-weave-003/handoff.md`
- Snapshot contract (frozen): `docs/stories/v2-weave-003/snapshot-contract.md`
- System document: `docs/weave/thread-system.md`
- Story drafts: `docs/weave/stories.md`

## Context
Before this story, `data.threads.base_reserve_cap` (4) only drew empty slots. Every Thread was added with no cap check.
A Thread beyond slot 4 was counted but never drawn.
Jeff's direction: a Thread is an Echo upgrade, not an item. The reserve must not become an inventory.
Weaving must never feel discouraged or rushed. WEAVE-001 and WEAVE-002 behaviour is fixed.
WEAVE-003 must not step into SANCTUM-004: it owns the clock.

## Decisions (full text in `decisions.md`)
| # | Decision |
|---|---|
| D-01 | The cap holds HELD Threads. A Thread beyond the cap is LOOSE. Held Threads never degrade. |
| D-02 | Held set is derived: the first `cap` Threads by monotonic `arrived_seq`. Weaving or cap growth promotes the oldest loose Thread. A promoted Thread stays held. |
| D-03 | Loose is a status, not a new kind, item, place or screen. |
| D-04 | Only HELD Threads can be selected for a rite. The server refuses a loose Thread. |
| D-05 | Weaving (Accept or Reject) skips the next tick and promotes the oldest loose Thread. Defer skips the tick, at most `defer_pause_max_run` = 2 in a row. |
| D-06 | Loss cost: the Thread, Continuity -3, and Echo morale -6 to the drawn Echoes. |
| D-07 | Loss is never silent (ledger and result line). |
| D-08 | WEAVE-003 owns the Thread lifecycle. SANCTUM-004 and 005 own unease morale, barks, world cues, omen and incidents. "Unease" is a derived fact: true while any Thread is loose. |
| D-09 | The clock belongs to SANCTUM-004. Input: one tick per completed Realm. |
| D-10 | The cap never shrinks (high-water mark). Expansion follows Continuity bands. |
| D-11 | No cheap "let go" exit here. WEAVE-005 owns it. |
| D-12 | Loss logic is DORMANT and UNWIRED. Only the temporary debug command calls it. |
| D-13 | Until the clock exists: nothing ages and nothing is lost. A loose Thread waits and is promoted when a held Thread is woven. |
| D-14 to D-32 | Thread art, layout, motion, shader method (see "Art and UI design" below). |
| D-33 | Jeff's answers: CONTINUITY-001 and PROG-012 are Done. **Fill rule:** a Thread that arrives while the held set is below the cap is held at once. Realm Select shows the full count. Internal names approved. |
| D-34 | Research round done. The loose queue has NO soft limit for now. |
| D-35 | **Forgiveness = the first unravel EVENT in a save** (not the first Thread that went loose). The player sees a small announcement and animation that says what happened and why. |
| D-36 | Snapshot Thread entries carry `arrived_seq` as the stable UI key. An `id` can be reused after a weave. |

## Scope table
| Part | Mark | Owner | State |
|---|---|---|---|
| One cap function; `arrived_seq`; derived held set; promotion | OWNED | WEAVE-003 | DONE |
| Only held Threads selectable | OWNED | WEAVE-003 | DONE |
| Cap expansion by Continuity band (config) | OWNED | WEAVE-003 | DONE |
| Dormant loss logic: `advance_reserve_loose`, unravel, ledger, costs, skip and Defer rules, forgiveness | OWNED, UNWIRED | WEAVE-003 | DONE |
| Temporary `debug.thread.grant` and `debug.thread.age` and F1 console commands | OWNED, TEMPORARY | WEAVE-003; SANCTUM-004 removes | DONE |
| Snapshot projection (held, loose, cap, unease fact, last step, Realm result facts) | OWNED | WEAVE-003 | DONE |
| UI: Thread display, Realm result line, rite screen, Echo detail entry, unravel and cap moments | OWNED (UI) | WEAVE-003 | **STEP 7** |
| Last-step state and unravel strip line | OWNED, reachable only when wired | WEAVE-003 | data DONE, UI in step 7 |
| The tick source | SEAM | SANCTUM-004 | not here |
| Unease morale, barks, world cues, omen, incidents | NOT HERE | SANCTUM-004 / 005 | not here |
| Clue words for Thread states | NOT HERE | WEAVE-004 | not here |
| Severity bands; "let it go"; player-chosen promotion; reserve composition | NOT HERE | WEAVE-005 | not here |
| Partially Integrate, Distort, rescue of a loose Thread | NOT HERE | WEAVE-006 | not here |
| Thread stat and Storyweight effect | NOT HERE, owner unknown | Jeff names a story | not here |

## Rules (as built)
- Cap = `max(base_reserve_cap, cap_by_band[band], sanctum.cap_high_water)`. Missing `base_reserve_cap` gives cap 0 and a loud error.
- Held and loose Threads: held = first `cap` by `arrived_seq`. Fill rule: a Thread arriving below the cap is held at once.
- Per Thread: `arrived_seq`, `loose_ticks`. On `sanctum`: `thread_seq_next`, `cap_high_water`, `first_loose_used`, `weave_since_tick`, `defer_skip_run`, `last_loose_token`, `unravel_ledger`.
- Dormant function `ThreadService.advance_reserve_loose(save, trigger_id, cfg, t, logger)`:
  - ignores a repeat of the LAST token; refuses an empty token;
  - skips a tick after a weave (Defer rule applies);
  - ages loose Threads only; unravels at most `unravel_max_per_tick`, oldest first; clean Threads need extra ticks;
  - the first unravel event is forgiven once: the Thread stays loose, `loose_ticks` goes back to 0, no cost;
  - a real loss: remove the Thread, Continuity penalty (floor 0), morale to the drawn Echoes, ledger entry;
  - missing or wrong-typed config: loud error, skip `config_missing`, no loss.
- `last_step` means "the next tick reaches the unravel threshold". It does NOT promise a loss next tick.
- Counting readers say "held" or "all" on purpose (table in `thread-system.md` part 4).
- The rite screen has six rows. Config caps stay at 6. A cap above 6 needs a decision at step 7.

## Config: `data.threads` keys (proposals; Jeff tunes)
| Key | Value |
|---|---|
| `base_reserve_cap` | 4 |
| `cap_by_band` | awakening 0 to 4, habit 5 to 4, role 15 to 5, governance 30 to 5, differentiation 50 to 6, cultural_maturity 75 to 6 |
| `unravel_ticks` | 3 |
| `clean_extra_ticks` | 2 |
| `first_loose_forgiven` | true |
| `unravel_continuity_penalty` | 3 |
| `unravel_morale_delta` | -6 |
| `unravel_max_per_tick` | 1 |
| `defer_pause_max_run` | 2 |
The loss values must be re-tuned when SANCTUM-004 picks the cadence.

## Art and UI design (Phase A, settled 2026-12-03; details in D-14 to D-32)
- A Thread is a ball of thread. Ready (held) = ball inside an oval bead-style bubble. Loose = bare ball, slightly loosened. Coming undone = sagging with frayed tips. Empty slot = empty bubble.
- Quality tier is a separate axis: clean, compromised (knot), broken (cut gap).
- Layout: one vertical rope on the right of the Sanctum. Beads turned 90 degrees, ball upright. Loose balls hang on the same rope after the held beads. No backing plate, no count label.
- Interaction: tap the strip sways the rope, then the same rope zooms into the Weave screen. Only the bottom tassel can be dragged. Loose beads are not selectable.
- Motion: presentation-only rope physics, fixed step, no random numbers, sleeps when still. Reduced motion: no swing.
- Method: one grey master per shape, recoloured by a gradient-map shader. Palette in a `.tres` next to the shader. One shared material with per-bead instance uniforms (B2), z layers, hole sprites. Lossless import with mipmaps.
- Jeff has red-green colour blindness (D-24). Every palette is checked in deuteranopia and protanopia. A second cue is needed.
- Copy is the LAST step before Jeff's playtest. Working labels only until then.

## Build steps
Backend before frontend. Compile check after every change. Filtered suites after every step. Full suite once at the end of backend.

| Step | Work | State |
|---|---|---|
| 0 | Decisions and `docs/weave/` documents | DONE |
| 1 | Characterization tests | DONE (`weave_thread_char`) |
| 2 | Cap, order, held set, held-only selection | DONE, QA fixed |
| 3 | Expansion by band, high-water mark, boot and dispatch sync | DONE, QA fixed |
| 4 | Dormant loss logic and `reserve_unwired` suite | DONE, QA fixed |
| 4b | Temporary debug commands and F1 console | DONE, QA fixed |
| 5 | Snapshot projection and contract | DONE, QA fixed |
| 6 | Combined verification and full suite | DONE. Local full sharded suite: 3443 of 3443 passed. |
| PR | Backend PR 143 (one commit). CI runs all suites. | OPEN |
| 7 | **UI** (see below) | NOT STARTED |
| 8 | Docs update, Jeff tests in game, commit when Jeff asks | NOT STARTED |
| 9 | Notion notes (text shown in the chat first; only on Jeff's yes) | NOT STARTED |

### Step 7: UI parts (`ui-ux-designer`; `sr-game-artist`, `technical-artist` and `game-feel-developer` consulted)
1. Shared component: extend or replace `ThreadSlotItem` so the Sanctum and the Weave screen share one Thread block (LESSONS #47). Key rows by `arrived_seq`, never by `id`.
2. Sanctum reserve: held beads, loose balls, rope. Fix the label and rows that count ALL Threads as "held" (`SanctumScreen.gd` about 346-348 and 516-535, known item D3).
3. Realm Select line and Realm result line: all Threads, held and loose counts, what entered held, what is loose, and the `decision` token.
4. Weaving Rite screen: held Threads only. Open: do loose Threads show dimmed, or stay hidden?
5. Echo detail panel: the rite entry only. No placeholder slot for weaving history (Jeff, 2026-12-05): weaving history is owned by V2-WEAVE-006.
6. Unravel moment and cap expansion moment. Forgiveness announcement and animation (D-35): needs one decision on how it shows only once (a save flag or a UI-side rule).
7. Shader and assets: B2 material, palette `.tres`, transparent art, hole sprites. Phone test (ASTC).
8. Light game-feel pass.
9. Copy proposals; Jeff approves each line. Last step.
Rules: structure in `.tscn`; no ids or raw numbers on screen; mouse and touch first; keyboard and gamepad later (Jeff does that pass). UI is checked against the approved mockup (LESSONS #36).

### Open for Jeff before or during step 7
1. Border colour that the Round 2 palette lacks: derive from the shadow stop, or drop it.
2. Sizes as a share of screen height (proposal: Sanctum bead 4.4% with a minimum of 24 units; Weave 13.3% and 6.7%).
3. Second cue for colour blindness (geometric mark per virtue: test at 32 px).
4. Cap above 6 (rite screen has six rows).
5. Rope tile length, 320 or 542.
6. Forgiveness announcement: when it shows once, and its look.
7. Phone test of the shader.
8. Whether a Keeper-intro Accept counts as a weave for the skip rule (assumed: no).
9. Config numbers.
10. Weave step-out: rope moves with the bead or only the bead; tassel on the Weave screen; edge treatment for broken beads; separate bubble and ball art; where the rope values live (UI config, not hard-coded).
11. Player-facing words for Ready, Loose and Coming undone ("Ready" may clash with Echo readiness, WEAVE-004).
12. The art files (`docs/concept_art/threads/`, `docs/visual-plans/*`, `prototypes/thread_shader/`): which PR carries them.

### Step 7 additions (Jeff, 2026-12-04; D-37 to D-41)
- Backend additions DONE in the step 7 branch: rite snapshot `thread_loose` and `thread_reserve_cap`; save field `sanctum.thread_events_seen`; action `sanctum.thread.events_seen`; Sanctum key `thread_unseen_events`; dispatch guard 95.
- Loose beads on the Weave screen are visible at full colour. The player can select one (UI-only inspect, no action). The screen says why it cannot be woven now. Begin stays disabled.
- Bead sizes are a share of logical height (Sanctum 4.4%, floor 24, cap 40; Weave 13.3%; compact Weave 6.7%, floor 48). Relative sizing applies to all new UI (CLAUDE.md and AGENTS.md).
- Border: one shared dark brown. No virtue marks. Tassel shown and inert on the Weave screen. Cap stays at 6 in config.
- **Rope motion is real physics (D-43):** `RopeSim` drives tap sway, tassel drag, step-out tug, forgiveness shiver and the zoom sway. The mockup motion is a reference only. Reduced motion is the only non-physics path.
- **New scope:** the Keeper-intro screen shows its Thread and virtues with the new bead art and palette (built as a rope lane with the shared name tag; `ThreadSigilCard` is no longer used).
- Art files go in the step 7 PR as two commits (D-39).

## Weave documents
`docs/weave/` holds three files: `thread-system.md` (the system), `stories.md` (story drafts), and this plan.
Decisions stay in `docs/stories/v2-weave-003/decisions.md` (LESSONS #25). Update the system document at the end of every build step.

## Notion changes (only after Jeff's yes; step 9)
- WEAVE-003: Spec State and Status per Jeff; rewrite Exit Criteria and Definition of Done to name OWNED, SEAM and NOT HERE parts; replace the 2026-11-29 scope body. **Do NOT add V2-CONTINUITY-001 as a dependency** (it is Done; D-33a).
- SANCTUM-004 integration note (no scope change): call `ThreadService.advance_reserve_loose` once per tick from its pulse; send a NEW trigger token every tick (the guard ignores only a repeat of the last token); own the trigger and cadence (input: one tick per completed Realm); read the derived `a_thread_is_loose` fact for unease morale, barks and world cues; re-tune the loss values; revisit the unbounded loose queue (D-34) and the loss pay-back idea; **when it wires the real call, remove `debug.thread.age` and the matching F1 command, update the `reserve_unwired` suite and the dispatch-count guard (94).**
- Later WEAVE rows and SANCTUM-005 / CONTINUITY-002: short notes that point to `docs/weave/`. No notes on Done stories. No new story rows without Jeff's decision.

## Verification
- Compile check after every GDScript change; `--import` when a new `class_name` appears.
- Filtered suites with a leading `=`, own `ECHOES_TEST_SAVE_DIR`, a `Tests:` line confirmed. CI runs the sharded full suite. Long runs are run by the main chat.
- New suites: `weave_thread_char`, `reserve_loose`, `reserve_unwired`, `reserve_snapshot`, `debug_thread` (all in shard8 of `scripts/test-shard-map.sh`).
- Moved recorded values so far (each with one named cause): the Sanctum fingerprint hash (five new additive snapshot keys); dispatch-count guard 92 to 94 (two debug labels).

## Test plan for Jeff (in game; TEMPORARY commands)
F1 console, debug builds only:
- `thread grant <count> [virtue] [clean|compromised|broken]` adds Threads through the intake path (count 1 to 12).
- `thread age [steps] [trigger_id]` stands in for the SANCTUM-004 clock (steps 1 to 12). A trigger id cannot contain `#`. A repeated command with the same id does nothing.
- Both commands refresh the Sanctum screen.
Debug sequence:
1. Grant 6 Threads (cap is 4).
2. Open the Sanctum. Check the rope.
3. Open the Weaving Rite from an Echo. Weave one Thread (Accept or Reject).
4. Run `thread age` several times.
5. Open the Sanctum and Realm Select again.
What to watch:
- Threads 1 to 4 show as held. Threads 5 and 6 show as loose.
- The Realm result names what entered held and what is loose.
- The rite screen lists only held Threads.
- Weaving one Thread promotes the oldest loose Thread. The next age call is skipped.
- After enough age calls with no weaving, the first unravel event is forgiven (announcement). Later, one loose Thread unravels per call: Thread gone, Continuity down by 3, drawn Echoes lose morale, a ledger line shows. Clean Threads last longer.
- When Continuity reaches the role band (15 points), the cap becomes 5 and the oldest loose Thread is promoted.
Real play (no debug): start a new save, clear the opening Realm, clear `realm.01`, repeat until the reserve holds 5 or more Threads (2 to 3 Realms).
State plainly at hand-over: the real clock is absent. Ageing and loss run only from the temporary command until SANCTUM-004.

## Follow-ups outside scope (report only)
- Back-navigation emotion tick lets a player recover emotion by moving between Sanctum screens (`FlowRuntime.gd` about line 238).
- `weave_memory_marks` have no production consumer (WEAVE-006 gives them meaning).
- Duplicate CONTINUITY-002 rows (258 and 350); SANCTUM-005 (248) depends on SANCTUM-004 (340); duplicate WEAVE-005 rows.
- "Let it go" act and Thread rescue (Partially Integrate or Distort) for WEAVE-005 and WEAVE-006.
- Echo weaving history (Jeff, 2026-11-30): the Echo detail later shows woven Threads and attempts. Owner: V2-WEAVE-006 (Jeff, 2026-12-05).
- Known low items: the loose-loss ledger has no size limit; a cap mark can lag after a config tune-down on an old save; a damaged save with a wrong-typed `arrived_seq` gives 0 to more than one Thread; the cap path has no loud error if the whole `cap_by_band` block is missing; each snapshot build copies the balance data twice.
