# Sanctum Thread reserve: visual and UI inventory (V2-WEAVE-003)

These are proposals. Labels are not approved copy. Copy is the last step before the playtest, and Jeff decides all of it. Every label in the [mockup](sanctum-thread-reserve-mockup.html) is a working label. The mockup is static HTML. It changes no game code, data or snapshot.

> **Superseded (D-18, 2026-12-03):** the horizontal niche strip, count line, divider and "+N" chip entries below (THREAD-01 to THREAD-09, THREAD-20, THREAD-22) are replaced by the vertical string. See "Step 7 mockups (2026-12-04)" at the end.

A Thread is an Echo upgrade, not an item. The reserve must not read as an inventory or a storage list.

## Status words

- **Current:** the surface exists in the game today (checked in source, not by running the game).
- **Mockup:** the mockup shows it. The game does not have it.
- **Clock only:** the surface needs the SANCTUM-004 clock. It is reachable only after SANCTUM-004. Until then, a temporary debug command is the only way to see it. Nothing in this story is wired to a game clock.

## Rules this study follows (decided by Jeff, not reopened)

- Held Threads are the first `cap` by arrival. Only held Threads can be selected for the Weaving Rite.
- Loose Threads are past the cap. They cannot be woven. They only wait.
- When a held Thread is woven (Accept or Reject), or the cap grows, the oldest Loose Thread moves into the cap.
- Loose is a status of the same Thread (same virtue, same quality). It is not a lesser upgrade. Its sigil keeps full colour and full size.
- Working labels (Set A): held = "Ready"; beyond the cap = "Loose"; last step (clock only) = "Coming undone"; slot = "niche". Never use "fraying" or "strained" (Echo mood words).
- No countdown number and no timer anywhere. No barks, morale hits, omen or world cue for unease.
- Visual first: sigil shape and ring state carry the meaning before text.
  - Held = today's disc in a **closed** ring.
  - Loose = same disc, same colour, same size, **open** ring (gap upper right) with two short strands, placed after a small divider below the niche row.
  - Last step (clock only) = ring in three drifted arcs, disc about 10 percent smaller, longer strands.
  - Empty niche = today's dim ring.
- Cap is 4 at the start. Proposal: 5 at role, 5 at governance, 6 at differentiation, 6 at cultural maturity. The rite screen has six cards, so 6 is the maximum.

## Reuse

| Block | Today | Proposal |
|---|---|---|
| `ThreadSlotItem` (`ui/components/ThreadSlotItem.gd`, 48×48 `Control`, `_draw()`) | Disc, empty ring, crack on `broken` | Keep as the one sigil. Add a ring state (closed, open, arcs) and a strand state. Do not make a second sigil. |
| `ThreadReserveStrip` (new, shared) | Does not exist. `SanctumScreen.gd:515-533` builds the strip in the screen. | Extract one shared strip: niche flow + divider + loose sigils + count label. Use it on the Sanctum, Realm Select and the rite screen (loose-only mode). One component, per LESSONS #47. Jeff approves the extraction. |
| `ThreadSigilCard` (`ui/components/ThreadSigilCard.tscn`, min 132×132, 48 high button) | Rite screen card | Reuse as is. Held Threads only. |
| `ContinuityFlameControl` (`ui/screens/sanctum/ContinuityFlameControl.gd`) | Household Fire in the Sanctum title row | Reuse as is. Its flicker keeps its single meaning (Continuity). |

## Inventory

Source paths are relative to the repository. Surface line numbers were read on 2026-11-30.

| ID | Surface | Variants | Status | Source today (file:line) | Reuse | Animation / UI description |
|---|---|---|---|---|---|---|
| THREAD-01 | Sanctum Thread panel | Empty | Mockup | `ui/screens/sanctum/SanctumScreen.tscn:425-475`; `SanctumScreen.gd:515-533` | `ThreadReserveStrip` | Four dim niche rings and a count line. Today's separate empty line is replaced by the dim rings (decision for Jeff). |
| THREAD-02 | Sanctum Thread panel | First-ever Thread (prologue pays 1) | Mockup | same | `ThreadReserveStrip` | One Ready sigil with a small gold "new" dot. One note-slot line. |
| THREAD-03 | Sanctum Thread panel | One Thread | Mockup | same | `ThreadReserveStrip` | One Ready sigil, three dim niches. No note. |
| THREAD-04 | Sanctum Thread panel | Full cap, 4 Ready | Mockup | same | `ThreadReserveStrip` | Four closed rings. Today this state looks the same except for the ring. |
| THREAD-05 | Sanctum Thread panel | Over by 1 (4 Ready + 1 Loose) | Mockup | same | `ThreadReserveStrip` | Divider and one open-ring sigil on a second line. Count line "4 Ready · 1 Loose" (working label). |
| THREAD-06 | Sanctum Thread panel | Over by 3 | Mockup | same | `ThreadReserveStrip` | Three open-ring sigils after the divider. |
| THREAD-07 | Sanctum Thread panel | Over by 6 or more | Mockup | same | `ThreadReserveStrip` | Four open-ring sigils and a "+N" chip. The chip has no action. |
| THREAD-08 | Sanctum Thread panel | Cap 6 (6 niches) with 2 Loose | Mockup | same | `ThreadReserveStrip` | Niches wrap 3 + 3. Six niches at 48 px with 8 gaps need 328 px. Panel inner width is 288 (standard) or 308 (wide). See flag 1. |
| THREAD-09 | Sanctum Thread panel | Cap 5 after expansion | Mockup | same | `ThreadReserveStrip` | Five niches in one row. The new niche has a gold "new" dot and the note slot reads "A niche opened" (working label). |
| THREAD-10 | Sigil | Held, clean / compromised / broken | Mockup | `ui/components/ThreadSlotItem.gd:44-73` | `ThreadSlotItem` | Disc radius 18 of 48 in a closed ring at radius 22. Today the disc fills the whole 48 box and has no ring. |
| THREAD-11 | Sigil | Loose, clean / compromised / broken | Mockup | none | `ThreadSlotItem` | Same disc. Ring open (gap upper right, about 50 degrees) and two short strands. Closing the ring on promotion takes 0.6 s. |
| THREAD-12 | Sigil | Last step, clean / compromised / broken | Clock only | none | `ThreadSlotItem` | Three drifted arcs, disc 90 percent size, long strands. Static; no pulse. |
| THREAD-13 | Sigil | Empty niche | Current | `ThreadSlotItem.gd:52-55` | `ThreadSlotItem` | Dim ring, border colour at 30 percent. Unchanged. |
| THREAD-14 | Sigil | Ten virtues, held and loose rows | Mockup | `ThreadSlotItem.gd:9-20` | `ThreadSlotItem` | Contrast check of ring colour on the cream card. The study darkens the ring 25 percent toward the ink colour. Flag 3. |
| THREAD-15 | Sigil | Quality marker | Current | `ThreadSlotItem.gd:66-73` | `ThreadSlotItem` | The crack on `broken` stays. Clean and compromised differ by colour only. Flag 2. Not fixed. |
| THREAD-16 | Sanctum bottom rail | Weaving button disabled (0 Ready) | Mockup | `ui/shells/SanctumShell.tscn:164-169`; `SanctumScreen.gd:531` | Existing rail button | Dimmed, dashed border and a short reason line "No Ready Thread" (working label). The button text is not the only cue. |
| THREAD-17 | Sanctum bottom rail | Weaving button enabled (1 or more Ready) | Current | same | Existing rail button | No change. Enabled follows the Ready count. Loose Threads never enable it. |
| THREAD-18 | Echo party screen | "Begin Weaving Rite" disabled | Mockup | `ui/screens/sanctum/EchoPartyScreen.gd:386` | Existing button | Dashed, dimmed, with the same reason line. |
| THREAD-19 | Echo party screen | "Begin Weaving Rite" enabled (option: Ready count beside it) | Current | same | Existing button | No change. Decision: show a Ready count or none. |
| THREAD-20 | Realm Select | Thread block below the Realm list, earning 1 Ready and 1 Loose | Mockup | `ui/screens/realm/RealmSelectScreen.tscn:25-40` (list); no Thread block today | `ThreadReserveStrip` | Strip with a gold "new" dot on each earned sigil and two short working-label lines ("Earned: Ready", "Earned: Loose"). Shown on the first visit after a Realm only. |
| THREAD-21 | Weaving Rite screen | Cards for Ready Threads only, up to 6, 3 columns | Current (cards) / Mockup (Ready only) | `ui/screens/sanctum/WeavingRiteScreen.gd:131-150`; `WeavingRiteScreen.tscn:209-222` | `ThreadSigilCard` | Today the screen lists the whole reserve. After this story it lists only the first `cap`. Aftermath: the woven card leaves and the moved-in Thread appears last with a dashed border and a "Moved in" label. |
| THREAD-22 | Weaving Rite screen | Quiet row of up to 4 Loose sigils with "+N" | Mockup | none | `ThreadReserveStrip` (loose-only mode) | No cards, no buttons, not focusable. One count label. Alternatives B (hide) and C (dimmed group) are small thumbnails for the decision. |
| THREAD-23 | Promotion | Weave resolves; oldest Loose glides into the free niche | Mockup | none | `ThreadSlotItem` | Woven disc dissolves in 0.4 s. The Loose sigil glides 0.6 s and its ring closes while it moves. Reduced motion: final state only. |
| THREAD-24 | Cap expansion | Cap grows by Continuity band | Mockup | none | `ThreadSlotItem`, `ContinuityFlameControl` | Fire reads brighter (existing look). New ring draws in 0.6 s. Oldest Loose glides in. Option: line only, without animation. |
| THREAD-25 | Unravel | Last step to lost | Clock only | none | `ThreadSlotItem` | Ring splits, arcs drift out and fade in 0.8 s. The niche row does not change. The Household Fire keeps its normal look. One note-slot line. |
| THREAD-26 | Journey | Realm completes, Realm Select, Sanctum (3 Loose), rite, weave, promote, band, niche opens, (clock only) unravel | Mockup | none | all of the above | Twelve beats with Play, Pause, Step, Back and a slider. Reduced motion jumps to each static result. |

## Snapshot fields the backend must supply

Names are proposals. `snapshot.actions` stays a slot-keyed Dictionary. Per-row interactions are not in `snapshot.actions`. No ID shows in player-facing text.

| Surface | Field | Content |
|---|---|---|
| Sanctum (`flow.sanctum`) | `thread_reserve` | Held Threads in arrival order (virtue, quality tier, id for internal use). Today the same key carries the whole reserve. |
| Sanctum, Realm Select, rite | `thread_reserve_cap` | Integer 4 to 6. |
| Sanctum, rite | `thread_loose` | Threads beyond the cap in arrival order. Each has `step`: `"loose"` or `"last_step"` (`"last_step"` is clock only). The UI shows at most 4 and a "+N" chip, so the UI also needs the total count. |
| Sanctum | `thread_cap_grew` | Boolean (or the new cap) for the cap-expansion beat. Cleared after it is shown. |
| Sanctum | `thread_lost_notice` | Clock only. Which Thread was lost, for the note slot and the unravel beat. |
| Rite (`flow.weaving_rite`) | `promoted_threads` | In the aftermath phase: the Loose Threads that moved into the cap. |
| Echo party (`flow.echo_party`) | `held_thread_count` | Integer. Gates "Begin Weaving Rite". |
| Realm Select (`flow.realm_select`) | `last_threads_earned` | Threads earned by the last Realm, each marked held or loose. First visit only. |
| Rail action `nav.weaving_rite` | `disabled_reason` | Short key for the reason line. The UI maps it to a label; the snapshot carries no copy. |

## Not in this story

| Item | Owner |
|---|---|
| Game clock, ageing and loss of Loose Threads | SANCTUM-004 |
| Unease morale effects, barks, omen, world cues | SANCTUM-004 and SANCTUM-005 |
| Incidents | SANCTUM-005 |
| Ledger screen (yes or no is an open question) | after SANCTUM-004 |
| Final copy for every label | Jeff, last step before the playtest |

## Flags (found while building the study; not fixed)

1. **Six niches do not fit one row.** The real `ThreadSlots` is an `HBoxContainer`. At cap 6 it would overflow the right panel (inner width 288 or 308; need 328). The shared strip needs a wrapping container or a 3 + 3 grid.
2. **Clean and compromised differ by colour only** in `ThreadSlotItem.gd`. Only `broken` has a non-colour mark. Greyscale toggle in the mockup shows it.
3. **Pale ring colours on cream.** Humility, truth and empathy border colours are pale on the cream card.
4. **`SanctumMuted` contrast.** #6D6D6D on the cream card is about 4.2:1. WCAG AA needs 4.5:1 for small text. Existing theme.
5. **Bottom rail width.** `SanctumShell.tscn` sets the rail to a fixed 980 px offset. The mockup centres a 980 px rail at both sizes. Real wide-profile behaviour was not checked.

## Open questions for Jeff

See the "What Jeff should decide" box in the mockup. In short: closed ring on held sigils; one shared `ThreadReserveStrip`; Loose sigils full colour and size; rite screen quiet row versus hide versus dimmed group; Ready count on the Echo party screen; Thread block on Realm Select and a Thread row on the Resolve card; a non-colour marker for clean and compromised; ledger view; cap-expansion beat as animation plus line or line only; cap numbers by band.

## Step 7 mockups (2026-12-04)

Three static mockups for the S0 gate. All labels are WORKING labels, not approved copy. They change no game code. The string replaces the old Thread Reserve card and strip (D-18).

| ID | Surface | File | Shows |
|---|---|---|---|
| THREAD-27 | Sanctum string, four logical sizes | `sanctum-thread-string-on-real-sanctum.html` | 960×540, 1280×720, 1536×864, 1920×1080; states: 4 held + 2 loose, 6 held + 8 loose, empty, coming undone; panels on and off |
| THREAD-28 | Sanctum string at 1:1 | same | Crops with whole-strip tap area and tassel drag zone |
| THREAD-29 | Conflict check | same | Active Effects panel (moved), Institutions overlay, bottom rail, placement bar |
| THREAD-30 | Bead size proposal | same | 4.4% of height, floor 24, cap 40; fit table |
| THREAD-31 | Colour vision check (Sanctum) | same | Deuteranopia, protanopia, greyscale |
| THREAD-32 | Realm Select result block | `realm-select-thread-result.html` | Five states from `last_threads_result` |
| THREAD-33 | Snapshot value map | same | Values per state |
| THREAD-34 | Decision hint line | same | `decision` = `weave_one` |
| THREAD-35 | Weave screen with shared string | `weave-screen-loose-and-forgiveness.html` | Held select, loose select with reason, label, scroll |
| THREAD-36 | Weave sizes and touch targets | same | 13.3% and 6.7% (floor 48); 48 unit targets |
| THREAD-37 | Forgiveness announcement | same | Option A (line on the rope) and option B (card); A recommended |
| THREAD-38 | Unravel moment | same | Playback with reduced-motion variant |
| THREAD-39 | Promotion crossfade (D-16) | same | Playback with reduced-motion variant |
| THREAD-40 | Contradictions between decisions | same | C1 to C9 |
