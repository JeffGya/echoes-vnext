# V2-WEAVE-003 — decisions

Story-specific decisions for V2-WEAVE-003 (Thread reserve cap, held and loose Threads, expansion,
dormant loss logic). Project-wide decisions stay in `ANSWERS.md`.
Each entry: the decision, its source, its date. The plan is in `docs/weave/v2-weave-003-plan.md`.

**Naming note.** The plan text uses the word "fraying" for a Thread beyond the cap. Art and UI work
since 2026-12-03 uses the working label "Loose". Both words mean the same state. The player-facing
word is not decided. Copy is the last step before the playtest.

## Rules and lifecycle (from the approved plan)

| # | Decision | Date |
|---|---|---|
| D-01 | The cap holds HELD Threads. A Thread beyond the cap is not held (plan word: fraying; art word: Loose). Held Threads never fray or degrade. | plan |
| D-02 | Held set is derived: the first `cap` Threads by monotonic `arrived_seq`. Weaving or cap growth promotes the oldest loose Thread. A promoted Thread stays held. New arrivals are loose first. | plan |
| D-03 | Loose is a status, not a new kind, item, place or screen. A loose Thread is not a lesser upgrade. | plan |
| D-04 | Only HELD Threads can be selected for a rite. The rite screen lists held Threads only. The server refuses a loose Thread (`handle_select_thread`, `handle_begin_rite`, `get_candidates`). | plan |
| D-05 | Weaving (Accept or Reject) skips the next tick and promotes the oldest loose Thread. Loss is for neglect only. Defer rule: a Defer skips the tick, at most `defer_pause_max_run` = 2 in a row (`defer_skip_run`). Proposed; Jeff confirms. | plan |
| D-06 | Loss cost is option (c): the Thread, Continuity -3, and Echo morale -6 to the drawn Echoes. | plan |
| D-07 | GDD 14.7 "not immediately auto-delete" is read as "not immediately". Loss is never silent (ledger and result line). | plan |
| D-08 | Boundary option A. WEAVE-003 owns the Thread lifecycle. SANCTUM-004 and 005 own unease morale, barks, world cues, omen and incidents. Step 1 "unease" is derived: it is true while any Thread is loose. | plan |
| D-09 | The clock belongs to SANCTUM-004. WEAVE-003 ships with no tick source and no hook. Input for SANCTUM-004: one tick per completed Realm, not per stage. | plan |
| D-10 | The cap never shrinks (high-water mark). Expansion follows Continuity bands. | plan |
| D-11 | No cheap "let go" exit in WEAVE-003. The clog case is left to WEAVE-005. | plan |
| D-12 | WEAVE-003 builds the loss logic DORMANT and UNWIRED, with a visible `unwired` marker. SANCTUM-004 adds one call from its pulse. | plan |
| D-13 | Interim result (accepted; game is not live, ANSWERS #88): until the clock is wired, a loose Thread waits outside the cap, cannot be woven, and is promoted when a held Thread is woven. Nothing ages and nothing is lost. | plan |

## Thread art and display (Phase A, Jeff, 2026-12-03)

| # | Decision | Date |
|---|---|---|
| D-14 | A Thread is drawn as a ball of thread. States: Ready (held, protected) = ball inside an oval bead-style bubble, styled after Ghanaian beads (the dark oval is the string hole; the bubble is approved as painted). Loose = the same ball bare, slightly loosened, with a short loop. Coming undone = sagging with frayed tips. Empty slot = empty bubble. Every state keeps the same position, size and spacing so the icons align. The roll is dropped. | 2026-12-03 |
| D-15 | Quality tier is a separate axis: clean, compromised (knot), broken (cut gap). Ten approved images exist in `docs/concept_art/threads/` (Acceptance colours). Empty slot has no tier. | 2026-12-03 |
| D-16 | Promotion Loose to Ready is a crossfade from the Loose image to the Ready image of the same tier. With reduced motion it is instant. | 2026-12-03 |
| D-17 | No large holders (loom, walls, racks). The Thread display is compact only. | 2026-12-03 |
| D-18 | Layout: one vertical string on the right side of the screen, on all frame sizes. Each bead is turned 90 degrees. The ball inside stays upright. Loose balls hang directly on the same rope, after the held beads. There is no backing plate, no hover or pressed style and no count label. | 2026-12-03 |
| D-19 | Sizes: the Sanctum string uses 32 px beads. The Weave screen uses 96 px (landscape 1280x720 or larger) or 48 px, in a scrollable string. The Sanctum shows at most 6 loose balls, then a "+N" chip. The Weave string has no limit. The rope top scrolls with the string on the Weave screen. | 2026-12-03 |
| D-20 | Interaction: on the Sanctum, a tap on the whole strip sways the rope, then routes to the Weave screen. Beads are display only. The player can hold and drag ONLY the bottom tassel or knot; a drag never routes. The Weave screen has no drag; selecting a held bead gives a short rope reaction. Loose beads are not selectable. The same rope zooms from the Sanctum into the Weave screen. | 2026-12-03 |
| D-21 | Motion: real rope physics, presentation only. The top of the rope is pinned to the Ase panel and never moves. No random numbers. Fixed time step. The rope sleeps when still, so an idle rope costs nothing. Reduced motion: no swing. | 2026-12-03 |

## Asset method and palette (Phase A, Jeff, 2026-12-03)

| # | Decision | Date |
|---|---|---|
| D-22 | Direction: one grey-value master per shape, recoloured per virtue and tier by a gradient map in a shader (3 stops: shadow, mid, highlight). Not about memory now; about production effort and later asset volume. Where the palette lives is proposed, not decided: a resource next to the shader, not `data/balance.json` (ANSWERS #83 art-value reason). | 2026-12-03 |
| D-23 | Palette round 2 is the direction (explicit ramps in `docs/visual-plans/thread-virtue-palette-study.html`). Tier bands are kept: broken dark, clean middle, compromised light. Hex values are not frozen until the Godot shader test. | 2026-12-03 |
| D-24 | Jeff has red-green colour blindness. Every palette is measured in deuteranopia and protanopia, not only in normal vision. Colour alone cannot separate 30 cells for him (about 7 dE00 at best). A second cue is needed. | 2026-12-03 |
| D-25 | Second cue: test a small plain geometric mark per virtue, drawn as an overlay sprite (idea A). This is a test only. The result at 32 px comes before any decision. | 2026-12-03 |

| D-26 | Rope tuning values chosen by Jeff in the prototype (gravity px/s2 at 32 px beads): `{"gravity":5300,"damping":1.7,"iters":8,"bend":0.3,"mass":2.7,"spring":960,"tap":330,"settle":3,"stepout":28,"reducedMotion":false}`. Weave select step-out and its feel are accepted ("great"). Where these values live in the game is not decided (proposal: UI config, not hard-coded; ANSWERS #83). | 2026-12-03 |
| D-27 | Prototype findings by Jeff: a loose ball with the rope drawn in front of it is hard to read. The rope must not cover bare balls. The painted images show a parchment (cream) colour around the cut or broken thread: the final art needs a clean transparent background. | 2026-12-03 |
| D-28 | Entry from Sanctum to Weave is accepted as built in the rope prototype ("perfect"): sway, then one zoom of the same rope (start delay 400 ms, duration 600 ms), Back runs it in reverse, reduced motion is a 120 ms nudge then an instant switch. The swing keeps the same speed at every size. A tap during the zoom is ignored. | 2026-12-03 |
| D-29 | The cut in the Undone Broken ball stays see-through. The final art export has a true transparent background with no cream halo. | 2026-12-03 |
| D-30 | Bubble: the hand-made version 2 shape is chosen. Two string holes (top and bottom) are drawn in code. The bubble has a pale glass tint IN FRONT of the ball, made in code from the inside of the bubble outline (layer order: ball, tint, outline, highlights). Test value: tint about RGB (190, 215, 225) at 22% opacity (variant 2); the opacity is a tunable, not a fixed value. Approved files: `thread_bubble_empty_slot_master_v02_no_hole.png` and `thread_bubble_glass_highlights_master_v02_inset.png` in `docs/concept_art/threads/masters/`. | 2026-12-03 |
| D-31 | Assembly preview review (Jeff, 2026-12-03): the game backdrop colour will change, so the dark-backdrop findings (tint reads as a plate, dark outline vanishes, broken beads low contrast) are not a problem now; re-check them when the backdrop is final. The string holes are bigger than the rope, and the rope is drawn IN FRONT of the holes (it passes over them). The tassel size is fine at 100% scale. | 2026-12-03 |

| D-32 | Shader spike results accepted (Jeff, 2026-12-03, "Accept all four"). (1) Palette lives in a `.tres` resource next to the shader, not in `data/balance.json`. (2) Material strategy: one shared material with per-bead instance uniforms (B2), z-layered draw order, holes as sprites; fallback B1. B2 is verified on one Mac only; phone test still open. (3) Art import: lossless with mipmaps on. (4) Hole size: about 28% of bead width (estimate), a tunable. Hex values still not frozen. Spike: `prototypes/thread_shader/`. | 2026-12-03 |

| D-33 | Jeff's answers on the Weave drafts (2026-12-03). (a) V2-CONTINUITY-001 is Done: it is not added as a dependency. (b) V2-PROG-012 row 251 is Done: no longer a concern for WEAVE-005. (c) Fill rule: any Thread that arrives while the held set is below the cap enters the held set at once; loose only when the held set is full, so "loose Threads but no held Thread" cannot occur and the rite button needs no explanation state. (d) Realm Select shows the "full count" (read as all Threads, held and loose together; to confirm at step 5). (e) Internal names `loose_ticks`, `first_loose_forgiven`, `first_loose_used`, `last_loose_token` are approved. (f) A new comparable-games research round is wanted (ANSWERS #92). | 2026-12-03 |

| D-34 | Comparable-games research round done (2026-12-03) and written to `docs/weave/thread-system.md` part 8. Jeff decided: the loose queue has NO soft limit for now (D-13 stays). SANCTUM-004 revisits it when it wires the clock. Input for SANCTUM-004: a loss should pay something back (Wildermyth pattern). D-18 (no count, a string) has no precedent found: playtest it. | 2026-12-03 |
| D-35 | Jeff, 2026-12-04: forgiveness rule = FIRST UNRAVEL EVENT, as built (not first Thread that went loose). The player gets a small announcement and animation that says what happened and why. Backend must expose a forgiven fact in the advance result and ledger/strip; the announcement and animation are built at UI step 7; words are Jeff's (last step). docs/weave/thread-system.md rule 12 and the plan wording to say "first unravel event". |
| D-36 | Snapshot Thread entries (`thread_held`, `thread_loose`, `entered_held`, `entered_loose`) carry `arrived_seq` (int) as the stable UI key (step 6 QA L-1, 2026-12-04). `id` stays, but an id can be reused after a weave, so the UI keys rows by `arrived_seq`. Additive key; Sanctum and Realm Select fingerprints may move once for this reason. | 2026-12-04 |

## Open (not decided)

- Jeff's red-green type (deuteranopia or protanopia).
- Weave step-out: the rope moves with the bead, or only the bead moves.
- Tassel on the Weave screen: shown but inert, or hidden.
- Phone cost of the moving rope (estimate 1 to 5 ms per frame on a mid-range phone): accept, or measure first on a device.
- Edge treatment so broken beads stay visible on dark backdrop areas (rim or outline): needs technical-artist and ui-ux-designer.
- Separate bubble art and ball art (needed for a turned bead with an upright ball); tassel art; rope entry for the bare ball.
- The player-facing word for Ready, Loose and Coming undone. "Ready" may clash with Echo readiness (WEAVE-004).
- Replacement for the `border` colour that Round 2 lacks (derive from shadow stop, or drop).
- Phone test of B2 and ASTC; rope tile length (320 vs 542); qa-verifier check of spike claims.
- Which art is code-drawn and which is painted (see the art list in the rope prototype).

## Related files (all untracked until Jeff asks for a commit)

- `docs/concept_art/threads/` — ten approved Thread images.
- `docs/visual-plans/thread-state-matrix.html` — state and tier matrix.
- `docs/visual-plans/sanctum-thread-string-mockup.html` — string layout mockup.
- `docs/visual-plans/sanctum-thread-rope-physics-prototype.html` — rope physics prototype.
- `docs/visual-plans/thread-virtue-palette-study.html` — palette study, round 1 and round 2.
