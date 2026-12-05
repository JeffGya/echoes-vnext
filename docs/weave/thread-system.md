# Thread system (weaving and Threads)

Status: DRAFT for Jeff. Written in STE. All numbers are PROPOSED DEFAULTS. Jeff sets every number
and approves every player line (ANSWERS #83, #89). Story drafts: `docs/weave/stories.md`.
Decisions for V2-WEAVE-003: `docs/stories/v2-weave-003/decisions.md` (D-01 to D-36).
Canon: Working GDD sections 12, 13, 14.7, 18, 21.4. This file never overrides the GDD.

## 1. Vocabulary

| Term | Meaning | Player-facing word |
|---|---|---|
| Thread | One full recovered story fragment. Stored in `sanctum.threads`. An upgrade for an Echo, not an item. | not decided |
| Reserve | The set of all Threads the Sanctum owns. | not decided |
| Cap | The number of Threads that can be held. Formula: `max(base_reserve_cap, cap_by_band[band], cap_high_water)` (`ThreadService.reserve_cap`); `base_reserve_cap` is 4 today. | none (no count label, D-18) |
| Held | A Thread inside the cap. Can be woven. Never ages. | working label: Ready |
| Loose | A Thread beyond the cap. Waits outside the cap. Cannot be woven. | working label: Loose |
| Coming undone | The last step before a loose Thread is lost. Reachable only when the clock is wired. | working label: Coming undone |
| Unravelled | A loose Thread that is lost. Written to the ledger. Dormant until the clock is wired. | not decided |
| Tier | Quality of a Thread: clean, compromised, broken. A separate axis from state (D-15). | not decided |
| Tick | One unit of the loss clock. Owned by SANCTUM-004. WEAVE-003 does not define it. | none |
| Weave | To resolve a Thread at the Weaving Rite: Accept, Reject or Defer. Accept and Reject remove the Thread. Defer keeps it. | not decided |

Naming rule. "Loose" replaces the plan word "fraying". "Fraying" and "strained" are Echo mood words
(`core/emotion/EmotionService.gd:216-222`; doc block from line 204). Internal names use `loose`:
`loose_ticks`, `advance_reserve_loose`. The Echo clue word group "strain" (`data.weaving_rite.clue_vocab.strain`)
also stays separate. Do not reuse it for Threads.

## 2. Lifecycle and owners

| State | Enters when | Leaves when | Owner story |
|---|---|---|---|
| Arrived | A Realm completes and pays Threads (`VentureController.gd:725`), or the Keeper intro pays one (`KeeperIntroService.gd:468`). Both call `ThreadService.crystallize_threads` (`ThreadService.gd:11`), which calls `ThreadService.add_thread` (`ThreadService.gd:67`). Intake and `arrived_seq` happen in `add_thread`. | At once: becomes Held or Loose. | WEAVE-001 (built); WEAVE-003 added `arrived_seq` |
| Held | The Thread is among the first `cap` Threads by `arrived_seq`. | It is woven (Accept or Reject). A Defer keeps it held. | WEAVE-003 |
| Loose | The Thread is beyond the cap. | A held Thread is woven (oldest loose is promoted), or the cap grows. In the final game: the clock unravels it. | WEAVE-003 (state); SANCTUM-004 (clock) |
| Coming undone | The Thread has reached its last step. Dormant until the clock is wired. | It is promoted, or it unravels. This is not guaranteed on the next tick: forgiveness and `unravel_max_per_tick` can delay it. | WEAVE-003 logic; SANCTUM-004 trigger |
| Woven (Accept) | The player accepts at the rite. The Echo gets an entry in `woven_threads`. Continuity +5 (`data.continuity.thread_integration_points`). | Final. | WEAVE-002 (built) |
| Rejected | The player rejects. Continuity penalty per Echo (`apply_reject_penalty`). The Thread is removed. | Final. | WEAVE-002 (built) |
| Deferred | The player defers. A mark goes to the Echo's `weave_memory_marks`. The Thread stays. | The player weaves it later. | WEAVE-002 (built); WEAVE-006 gives marks meaning |
| Unravelled | The clock reaches a loose Thread at its last step. | Final. Ledger entry. | WEAVE-003 logic, dormant; SANCTUM-004 wires |

Facts verified in the code on 2026-12-03 (HISTORY: these describe the code before WEAVE-003 steps 2 to 5; several line numbers and behaviours have changed):
- `WeavingRiteService.gd:117-139`: Accept appends to `woven_threads` and removes the Thread. Reject removes the Thread. Defer keeps the Thread and appends a mark.
- `FlowWeavingRiteState.gd:164-179` (`_collect_thread_reserve`) sorts Thread ids as strings. It does not sort by arrival. WEAVE-003 needs `arrived_seq` for that reason.
- `SanctumSnapshotBuilder.gd:192-220` reads `base_reserve_cap` and projects all Threads. The nav button `nav.weaving_rite` is disabled when the reserve is empty (around line 219).
- `ui/screens/sanctum/SanctumScreen.gd:516-535` draws `reserve_cap` empty slots. A Thread beyond the cap is counted and never drawn.
- Save and load returns Thread ids sorted alphabetically (characterization test `weave_thread_char/save_roundtrip_fields`). `arrived_seq` is the only stable order after a load.

## 3. Story by story

| Story | Status | What it gives the Thread system | What it must not take |
|---|---|---|---|
| V2-WEAVE-001 | Done | Thread recovery model: Realm pays Threads; `crystallize_threads`; tiers. | Cap rules |
| V2-WEAVE-002 | Done | Reduced Weaving Rite: Accept, Reject, Defer; clue-based readiness; Continuity effects. Behaviour is fixed. | Any change to rite outcomes |
| V2-WEAVE-003 | Draft (current) | Cap function, `arrived_seq`, held and loose states, held-only selection, cap expansion by Continuity band, dormant loss logic, Thread display. | The clock; unease morale, barks, world cues, omen, incidents |
| V2-WEAVE-004 | Ready | Stable clue words for fit, readiness, strain. Also words for Thread states and "not ready". | Thread state rules |
| V2-WEAVE-005 Foundation row (Order 257) | Draft | Fallout rules and severity bands for contested non-chosen Echoes. Depends on WEAVE-002 and PROG-012. | The loose Thread lifecycle |
| V2-WEAVE-005 Expansion row (Order 500) | Draft | Multi-Thread strategy: reserve composition, sequencing, player-chosen promotion, the "let it go" act. Depends on WEAVE-003 and WEAVE-004. | Cap numbers set by WEAVE-003 |
| V2-WEAVE-006 | Draft | Partially Integrate, Distort, remedy hooks. Gives `weave_memory_marks` a meaning. Possible rescue of a loose Thread. | Defer rule meaning (see rule 9 in part 4) |
| V2-SANCTUM-004 | Ready | The Sanctum pulse. Owns the loss clock and its cadence. Calls the dormant function once per tick. | Thread lifecycle rules |
| V2-SANCTUM-005 | Ready | Incidents and routines. Uses the derived "a Thread is loose" fact for unease, barks, world cues, omen. | Thread lifecycle rules |
| V2-CONTINUITY-002 | Draft (two rows: 258, 350) | Defines the six bands and thresholds. WEAVE-003 reads the bands for cap growth. | Cap values |
| V2-PROG-012 | Done (row 251); a second Draft row (410) is a different subject | Autonomy and maturity weighting. Source of the "drawn Echo" fit used for morale fallout. | Thread rules |

## 4. WEAVE-003 rules (PROPOSED)

1. One cap function on `ThreadService` serves intake and snapshots. Callers never read `base_reserve_cap` themselves.
2. Every Thread gets a monotonic `arrived_seq` at intake in `ThreadService.add_thread` (`ThreadService.gd:67`), which `crystallize_threads` calls. This covers the Realm path and the Keeper intro path.
3. The held set is derived: the first `cap` Threads by `arrived_seq`. All others are loose. No Thread is stored as "held".
4. Promotion. Weaving a Thread (Accept or Reject) or growing the cap promotes the oldest loose Thread. A promoted Thread stays held. New arrivals are loose first.
5. Only held Threads can be selected for a rite. The server refuses a loose Thread in `handle_select_thread`, `handle_begin_rite` (`WeaveController.gd:103,121`) and in `WeavingRiteService.get_candidates` (`:29`). The rite screen lists held Threads only.
6. The cap never shrinks. `cap_high_water` keeps the highest cap reached. A drop of the Continuity band does not shrink the cap (D-10).
7. Cap growth follows Continuity bands through `ContinuityService.get_band` and `ConfigService.get_threads_cfg` (`ConfigService.gd:461`).
8. The rite screen has six rows. The cap must stay at 6 or below, or the screen must grow.
9. Weaving a Thread (Accept or Reject) skips the next tick. A Defer also skips a tick, at most `defer_pause_max_run` in a row. A Defer must not give `weave_memory_marks` a second meaning.
10. Loss logic is DORMANT and UNWIRED (D-12). `ThreadService.advance_reserve_loose(save, trigger_id, cfg, t, logger)` ages loose Threads once per call. It unravels at most one Thread per call, oldest first. Clean Threads get extra ticks. It applies Continuity and morale through the existing services. It writes the ledger. It ignores a repeat of the LAST token only. The only caller is the TEMPORARY `DebugController` command `debug.thread.age` (`handle_thread_age`); SANCTUM-004 replaces it. Because the guard ignores only a repeat of the last token, SANCTUM-004 must send a new token each tick.
11. Loss cost (D-06): the Thread, Continuity -3, and morale -6 to the drawn Echoes. Loss is never silent: ledger and result line (D-07).
12. The first unravel event in a save is forgiven once (`first_loose_forgiven`). In code, forgiven means: the Thread stays loose, its `loose_ticks` go back to 0, there is no Continuity or morale cost, and it uses that tick's unravel slot (`unravel_max_per_tick`).
13. Interim state until the clock is wired (D-13): a loose Thread waits outside the cap, cannot be woven, and is promoted when a held Thread is woven. Nothing ages. Nothing is lost. The loose queue is unbounded in this interim.
14. "Unease" is derived (D-08): true while any Thread is loose. WEAVE-003 exposes this fact. SANCTUM-004 and 005 decide what it does.
15. Counting readers must say "held" or "all" on purpose:

| Reader | Today | Proposal |
|---|---|---|
| `SanctumSnapshotBuilder.gd:204-213` nav button | held (built) | held |
| `WeaveController.gd:89` (`start_for_echo` denial) | held (built) | held |
| `FlowWeavingRiteState.gd:43,165` | held (built) | held |
| `FlowEchoPartyState.gd:59` (`thread_count`) | held (built) | held |
| `FlowRealmSelectState.gd:96` (`thread_count`) | all Threads (built; also `thread_held_count`, `thread_loose_count`) | full count: all Threads, held and loose together (Jeff, 2026-12-03) |
| `EchoPartyScreen.gd:387` rite button disabled test | `_thread_count <= 0`, fed by the held count (built) | held count. A state with loose Threads and no held Thread cannot happen (see rule 16). |
The other two places that remove a Thread: `KeeperIntroService._prune_extra_first_threads` and the `SaveService` repair that drops a non-Dictionary Thread.
16. Fill rule (Jeff, 2026-12-03): a Thread that arrives while the held set is below the cap enters the held set at once. A Thread is loose only when the held set is full. So loose Threads and zero held Threads never occur together, and the rite button needs no explanation state.

## 5. Config and save

New `data.threads` keys. All PROPOSED. Loss keys are dormant. `mid-game-designer` writes them (ANSWERS #83).

| Key | Proposed value | Note |
|---|---|---|
| `cap_by_band` | role 5, governance 5, differentiation 6, cultural_maturity 6; bands below role use `base_reserve_cap` (4) | Role starts at 15 points (`data.continuity.bands`) |
| `unravel_ticks` | 3 | Dormant |
| `clean_extra_ticks` | 2 | Dormant |
| `first_loose_forgiven` | true | Dormant |
| `unravel_continuity_penalty` | 3 | Dormant. Do not reuse `data.continuity.pulse_fallout_penalty` (no reader) |
| `unravel_morale_delta` | -6 | Dormant. Drawn Echoes: top `weaving_rite.max_candidates` at fit >= `weaving_rite.fit_threshold_accept` |
| `unravel_max_per_tick` | 1 | Dormant |
| `defer_pause_max_run` | 2 | Dormant |

No `tick_steps` key. The trigger is not decided here (D-09). The loss values were tuned for a stage-level
clock. They must be re-tuned when SANCTUM-004 chooses the cadence (Jeff's input: one tick per completed Realm).
The Thread art values (palette, bubble tint, rope tuning) are not game rules. They do not go in `data/balance.json` (D-22, D-26, D-30, D-32).

Save fields. Jeff makes a new save (ANSWERS #88). No bridge.

| Where | Field |
|---|---|
| Each Thread | `arrived_seq`, `loose_ticks` |
| `sanctum` | `thread_seq_next`, `cap_high_water`, `first_loose_used`, `weave_since_tick`, `defer_skip_run`, `last_loose_token`, `unravel_ledger` |

All writes go through the existing save choke point.

## 6. Boundary with SANCTUM-004 and SANCTUM-005

| Item | WEAVE-003 | SANCTUM-004 | SANCTUM-005 |
|---|---|---|---|
| What counts as a tick, and when | no | OWNS (input: one tick per completed Realm, not per stage) | no |
| `advance_reserve_loose` | builds, tests, leaves unwired | adds one call from its pulse | no |
| Loss values | proposes | re-tunes against its cadence | no |
| Derived "a Thread is loose" fact | exposes it | reads it | reads it |
| Unease morale, barks, world cues, omen | no | owns | owns |
| Incidents | no | no | owns |
| Temporary `debug.thread.age` | adds it | removes it when it wires the real call; updates the `reserve_unwired` suite and the dispatch-count guard | no |

Rule: if a stage clear, a Realm end or a navigation event would advance a Thread, that belongs to SANCTUM-004.
WEAVE-003 adds no trigger to `flow.go_state` or `VentureController`.

## 7. GDD readings

| GDD text (section 14.7, lines 2176-2228) | Reading in this design |
|---|---|
| "should not immediately auto-delete or auto-discard" | Read as "not immediately". Loss is allowed after warning steps. Loss is never silent (D-07). |
| "enter a strained overflow state", "one Sanctum pulse of warning" | The Thread enters the loose state. The pulse belongs to SANCTUM-004 (D-09). The word "strained" is not used because it is an Echo mood word. |
| "Threads in reserve should not passively decay like normal inventory" | Held Threads never age. Only loose Threads age, and only after the clock is wired. |
| "reserve should feel limited, but not harshly punitive" | Loose Threads wait. Weaving promotes them. Loss is for neglect only. |
| "later Continuity growth can provide a small number of reserve expansions" | `cap_by_band`, high-water mark (D-10). |
| Still open (21.4 item 15): cap numbers, cadence, overflow UX | All proposed here. Jeff decides. |
| 13.2: a Thread has intensity and a limited effect | The Thread stat and Storyweight effect are not part of WEAVE-003 (see open items). |

## 8. Comparable games (ANSWERS #92)

Research round of 2026-12-03 (`sr-game-designer`, read-only). Evidence key: P = primary source; W = community wiki;
G = guide, forum or press; X = could not verify. Most rows are W or G: treat each as a pattern signal, not a fact to quote.
Several rows come from search summaries of pages that could not be opened (XCOM Tired or Shaken, Wildermyth Hero,
Bulbapedia, Darkest Dungeon wiki, Kotaku). Re-open them before any quote in a published document.
Meaning: S = supports our design; W = warns; N = no signal.
Tomodachi Friends: could not verify that the title exists. Do not cite it.
`docs/market-analysis/` notes on Wildermyth, Fire Emblem and Slay the Spire hold no sourced claim on these questions.

Questions: (a) limited stock with a wait state and overflow; (b) gentle neglect; (c) display of limited slots.

| Game | Q | Claim | Source (level) | Meaning |
|---|---|---|---|---|
| XCOM 2 | (a) | Guerrilla Ops missions expire after a window. The player cannot do all of them. | temp.ufopaedia.org Missions_(LW2), a mod page (W) | S for a wait-then-lose clock. Base game: X. |
| XCOM 2 | (a) | The Avatar Project meter has 12 segments. When full, a countdown of about 20 days starts. | gamepressure.com/xcom2/the-avatar-project/z88547 (G) | S. A segmented bar shows a clock without a number. |
| XCOM WotC | (b) | Soldiers become Tired below about 66% Will and Shaken below about 33%. Recovery takes days. | xcom.fandom.com Tired_or_shaken_(War_of_the_Chosen) (W, via search summary) | S. Neglect is a mood state, not a loss. |
| XCOM WotC | (b) | Players edit `.ini` files to remove fatigue. | gameranx.com article 118314 (G, title only) | W. A decay clock can feel like a tax. |
| XCOM 2 | (b) | Story missions, destroyed facilities and countered Dark Events slow the Avatar clock. | gamepressure.com (G) | S. The player can act against the clock. |
| XCOM 2 | (c) | The meter is a segmented bar at the top of the world map. | gamepressure.com (G) | S. Show a clock by shape, not by number. |
| Gears Tactics | (a) | Roster cap and squad cap are different numbers. The roster cap grows with campaign missions. | gamerevolution.com guide 644544; gamepressure.com Gears Tactics recruits (G) | S. A cap that grows with progress. |
| Gears Tactics | (b) | Permadeath. Lost soldiers are replaced. | kotaku.com (G) | W. Harsh. Our loss is dormant and gentler. |
| Tomodachi Life 3DS | (a) | Up to 100 Miis. The apartment building grows as Miis are added. | miiwiki.org Mii_Apartments (W) | S. Housing is a visible cap. |
| Tomodachi Life 3DS | (b) | Miis voice problems. Wikipedia says nothing on neglect. | en.wikipedia.org Tomodachi_Life (W) | S for needs voiced by the person. N on loss. |
| Living the Dream | (a) | Maximum 70 Miis per save. | Nintendo support FAQ a_id 71507 (P) | S for a known cap. W: fans called it too low (gamesradar.com, G). |
| Living the Dream | (a) | New Miis need free housing. Housing grows by requests and leveling. | nerdschalk.com (G) | S. The cap grows by play. |
| Living the Dream | (b) | Miis form friction without the player. One player says neglected Miis fight more. No loss found. | en.wikipedia.org (W); kotaku.com (G, anecdote) | S for gentle neglect as friction. |
| Pokemon | (a) | A full party sends a catch to a PC box. From Gen III a full box overflows to the next. Gen I and II blocked the catch when both were full. | bulbapedia.bulbagarden.net Pokemon_Storage_System (W) | S. Best match for held versus waiting. Overflow is never lost. |
| Pokemon | (a) | Sword and Shield: at a full party the player can choose a swap. | bulbapedia.bulbagarden.net (W, via search summary) | W. Player choice. Our rule 4 is automatic. WEAVE-005 candidate. |
| Slay the Spire | (a) | Potions use 3 slots. The Potion Belt adds slots. Ascension 11 removes one. | slaythespire.wiki.gg Potion (W) | S for slots that grow. W: this one can shrink on a hard mode. |
| Slay the Spire 2 | (a) | At full slots the player must discard. This is from Slay the Spire 2 guides, not the first game. | bossdown.com; gamerblurb.com (G) | W for a forced discard. We chose "wait outside". |
| Slay the Spire | (c) | Slot icons in the top bar. | slaythespire.wiki.gg (W) | S for a visible slot row. Nearest known pattern. |
| Fire Emblem 3H | (a) | Each free day has a fixed Activity Point budget. A higher professor level gives more points. | game8.co; supercheats.com (G) | S. A budget that grows with a level, like our cap by band. |
| Fire Emblem 3H | (b) | Unspent options are missed content. The week passes. | imore.com (G) | S. Missed content is the mild punishment. |
| Fire Emblem 3H | (c) | The points show as a count. | not verified (X) | W for "no count label". |
| Darkest Dungeon | (a) | The Barracks upgrade sets the roster cap (max 29). The Stage Coach sets weekly recruits. | gamepressure.com; darkestdungeon.fandom.com (W) | S. A cap that grows by upgrade. |
| Wildermyth | (a) | A party is at most 5 heroes. Heroes outside the party stay in the company. | wildermyth.com/wiki/Party (P) | S. The same split as held versus loose. |
| Wildermyth | (a) | A hero past retirement age leaves after the chapter. Retiring pays 3 Legacy Points. | wildermyth.com/wiki/Hero (P, via search summary) | S for an announced loss with a payback. W: age-driven, not neglect-driven. |

Not found (X): a roster cap in XCOM; a slot display in Gears Tactics and Tomodachi; what happens at the Tomodachi cap;
any neglect rule in Wildermyth, Pokemon or Slay the Spire.

Patterns:
1. Held versus waiting is common. The waiting group is almost never lost (Pokemon, Wildermyth, Gears Tactics). Supports D-13.
2. Caps that grow by play are common. Caps that shrink are rare and tied to hard modes. Supports D-10.
3. Gentle neglect is a mood or missed content, not loss of owned things. Hard loss exists, and players add mods to remove it. Supports a dormant, announced loss (D-12, D-07).
4. A clock is shown by shape, not number (XCOM). No game found has neither a count nor a slot row. The vertical string (D-18) has no precedent in this research. It is a design bet. Playtest that a new player reads held versus loose without a number.
5. The player can act against a clock in XCOM. The dormant clock has no player counter yet (WEAVE-005, WEAVE-006).

Findings for the rules:
- Confirm: D-01, D-02, D-10, D-12 and the bead display.
- Warn on D-06 and D-07: when the clock is wired, a loss should pay something back, as Wildermyth does. Not a WEAVE-003 change. Input for SANCTUM-004.
- D-13: the loose queue has no limit while nothing ages. No comparable game has unbounded overflow. Jeff decided on 2026-12-03: no limit for now. SANCTUM-004 revisits it.

## 9. Open items

| Item | Owner | Note |
|---|---|---|
| Thread stat and Storyweight effect (GDD 13.2) | not named | Jeff names a story |
| Clog exit and "let it go" act | WEAVE-005 Expansion proposed | Left out by D-11 |
| Rescue of a loose Thread by Partially Integrate or Distort | WEAVE-006 proposed | |
| Back-navigation emotion tick loophole | not named | `FlowRuntime.gd:238` |
| Echo weaving history | V2-WEAVE-006 (Jeff, 2026-12-05) | Needs an attempt record and a reader. See `docs/weave/stories.md` B4 |
| Player-facing words for Ready, Loose, Coming undone | Jeff | "Ready" may clash with Echo readiness (WEAVE-004) |
| Art open items (second cue, edge rim, border colour, phone test) | `decisions.md` Open list | |
| Duplicate backlog rows (CONTINUITY-002 258 and 350; WEAVE-005 257 and 500) | Jeff | |
| `CONVENTIONS.md` ContinuityService section has the wrong `get_band` signature and field name (code: `get_band(points, continuity_cfg)`, `min_points`) | Jeff | Step 3 follows the code |

## 10. Presentation (summary only)

The Thread display is a compact vertical string on the right of the screen: beads show Ready Threads, loose balls
hang on the same rope, with real rope physics (presentation only). Full art, size, motion and asset decisions are in
`docs/stories/v2-weave-003/decisions.md` D-14 to D-32. Do not copy them here.

## 11. Change log

| Date | Change |
|---|---|
| 2026-12-03 | First draft. Applies D-09, D-12, D-13. Renames "fraying" to "loose". |
