# V2-BOND-004 mockup v1: rescue and abandon at a stop

Status: first mockup (plan step P2, stage 2). Static HTML. No Godot, no game code. No file in `assets/` is changed.
Every player line is a WORKING LABEL, AGENT-WRITTEN, not approved (ANSWERS #89). Jeff owns the words.
Every number is a PROPOSED DEFAULT (ANSWERS #83). Look source: `../../mockup-look.md`. Decisions: `../../decisions.md`.

## Open it

Open `index.html` in a browser. No server and no network are needed. `mock.js` and `art/` must stay beside it.

URL hash example: `index.html#s=S1&size=1280&mo=reduced&cb=grey&tier=3&lean=mix&pack=poor&out=none`

| Key | Values | Default |
|---|---|---|
| `s` | `S1` to `S12` | `S1` |
| `size` | `1280` (1280x720), `1920` (1920x1080), `960` (960x540) | `1280` |
| `cb` | `none`, `grey`, `deut`, `prot` | `none` |
| `mo` | `full`, `reduced` (follows the browser setting if the key is absent) | browser |
| `speed` | `0.25`, `0.5`, `1`, `2` | `1` |
| `tier` | `1` to `5` (Familiar to Kindred): the Kweku and Efua bond | `3` |
| `lean` | `mix`, `none`, `s-toward`, `g-toward`, `s-away`, `g-away` | `mix` |
| `pack` | `poor`, `empty`, `heavy`, `s9` | `poor` |
| `out` | `none` (choice open), `rescue`, `abandon` | `none` |
| `fit` | `fit` (scale to window), `full` (100 %) | `fit` |
| `notes` | `1`, `0` | `1` |
| `shot` | `1` hides the control strip | `0` |
| `test` | `1` turns on test mode | `0` |
| `t` | `0` to `1`: beat time on S6 | `0` |

The frame is drawn at the true logical size (1280x720 or 1920x1080). "Fit window" scales the whole frame down for viewing only. It is not a game rule.

## Controls

Top strip: screen buttons S1 to S12, then Size, Colour (normal, greyscale, deuteranopia, protanopia), Motion (full, reduced), Speed, Bond tier, Lean, Pack case, Outcome, Fit, Notes, Test mode.
Below the frame: a caption and a list of notes for the screen. The notes say what each part shows and which decision it follows.

## Test mode

Turn on "Test mode", or add `&test=1`. For the best result open `#s=S1&out=none&test=1`, because some checks measure the real buttons.

- A box (top right) lists 36 checks with PASS or FAIL. The page title shows PASS or FAIL.
- Below the page: the three cases (Poor pack, Heavy pack, Standing 9) side by side, and a table of the rescue path against the abandon path for each case (pack, bond, Efua card, Advance button).
- The checks cover: cost numbers against `p1-numbers.md`; the rescue is never refused (D-20); five bond weights at least 1 px apart at 540, 720 and 1080; button size at least 48 and width at least 168; the bar fits 62 % of the width; the 0.30 s guard; contrast pairs; no "home" or "stage" in the frame text; no Sankofa; measured button size, gap, equal weight, order, no clipped cost line, bar width.
- On any size the S1 checks run on the real frame. Pick Size 960, 1280 or 1920 to run them at that size.

## What each screen shows

| Screen | Shows |
|---|---|
| S1 Stop, choice bar | Board, unblocked. Efua's token has a gold ring. Four Echo cards with leans, bond lines and the open-hand mark on Efua. The bar in the Advance row, with two equal-weight buttons (arrows, costs). Disabled Advance with pause icon and "Waiting". Pack readout on the board. Click a button to play the outcome. "Choice open" in the Outcome group replays the guard and the focus. |
| S2 Leans | None, slight and strong, toward the rescue and away. Colour next to forced greyscale. |
| S3 Bond line | Five friend tiers, rival gap, cut, left-behind nick, dashed preview. On parchment and on the dark band. The real Thread rope beside it at the same pixel scale. A 28 px strip in colour and greyscale. |
| S4 Waiting arch | The arch (not waiting, waiting, static ring, card size) on parchment and on the dark band. The six live glyphs beside it. |
| S5 Benched, dead, disabled | Four cards side by side in colour and greyscale. A party row, a Resolve list row, the next fight board (no ghost token) and the fight-entry card. |
| S6 Beats | Frame strips for rescue, turn back and abandon, plus a live panel with a scrub slider and Play. Reduced motion shows first and last panel only. |
| S7 Rescue cost | Four cases: poor, empty, heavy, Standing 9. Pack before and after, the "-N" chips, damage tick, the Advance button in three states, Efua after the tick. No exposure stamp. |
| S8 Forced early leave | Resolve card with the soft-defeat strip, every Echo benched, packs settled, the compromised Thread mark. |
| S9 Party bond rows | Rows for pairs that met. Pairs that did not meet have no row. Reacts to Bond tier and Outcome. |
| S10 Resolve reasons | A floor line and a cap line, each with its own mark. The + / - ledger button works. |
| S11 Undecided options | Three options, each labelled "OPTION, Jeff accepts or cuts": rite preview, Sanctum spacing, crossing glow. Accept and Cut buttons mark the page only. |
| S12 Sizes and contrast | Share, floor, cap and value at 540, 720 and 1080. Contrast ratios computed live with the WCAG formula. |

## Placeholders and real art

| Item | Status |
|---|---|
| Echo portraits, board tiles, tokens | Placeholder shapes. |
| Bond line, nick, cut, ticks, lean chevrons, cost icons, open hand, seat icons, floor and cap marks | Placeholder SVG drawn in `mock.js`. The build draws them with `_draw()` (art-direction). |
| Stop glyphs (7 PNG), `rope.png`, `ball_ready_compromised.png` | REAL existing art, copied read-only from `assets/ui/` into `art/`. Nothing was written to `assets/`. The compromised Thread mark on S8 uses the Thread ball art as a stand-in. |
| Coin | Placeholder circle. |
| Fonts | The page uses Georgia. The game uses the theme fonts. Sizes 14, 16, 20 and 24 px do not scale with the frame. |
| All text | WORKING LABELS, agent-written. |

## What is UNDECIDED (Jeff decides)

1. The three options on S11: rite preview, Sanctum spacing, crossing glow. Each has an Accept and a Cut note. Crossing glow needs crossing hysteresis (D-50) if accepted.
2. Whether Ekwan shows on the choice bar. v1 shows one coin number (Ase) on the "Go back" button. Ekwan shows on S7 and in the pack readout.
3. Whether the abandon cost shows "Thinner" with an icon only, or also names the bond.
4. All wording (every label).
5. The bond line weights above 8 px at 1080 (see "Findings").

## Findings that Jeff or the artist should read

1. Gold focus ring fails on parchment (1.72:1). v1 draws the ring as gold with an ink ring outside it. The ink ring carries the contrast (11.35:1).
2. Five weights (D-53) need caps above 8 px: 2, 3.5, 5, 6.5, 8 px at 720 and 3, 5.3, 7.5, 9.7, 12 px at 1080. The `mockup-look.md` rail "never more than 8 px" cannot hold with five weights at 1080. The Thread rope is still far heavier (67 art px).
3. At 28 px width, Familiar and Friendly differ by 1.5 px of weight. The tick count (0 against 1) and the tier name carry the rest. Read the S3 strip and say if this is enough.
4. The V nick on a Familiar line is about 1.5 px deep at 720. It reads weakly. Options: make the nick depth a minimum of 3 px and let the line break slightly, or draw the nick as a small V above the line.
5. The benched drop (6 % of card height) is 3.5 px at 720. It cannot tell the card apart alone. v1 adds an ink edge, an ink badge, a seat bar, a striped ground and a bench plank under the card (D-54). Check the greyscale row on S5.
6. Two-row buttons (label plus cost line) need a taller button than `mockup-look.md` gave: the first build clipped the cost line. See "Sizes changed from mockup-look".
7. The cost "-N" chip rises and then fades. In full motion nothing remains on screen after 0.5 s except the new pack numbers. Reduced motion keeps the chip.
8. At 960x540 only S1 is recomposed (the bar loses its mini card, cards narrow). The other sheets can scroll or crop at that size. 960 is in the S12 table only.

## Sizes changed from mockup-look (share of logical height, floor, cap)

| Block | mockup-look | v1 | Why |
|---|---|---|---|
| Choice bar | 9 %, 64, 112 | 10.5 %, 72, 112 | Two-row buttons need more height |
| Choice button height | 7 %, 48, 72 | 8.1 %, 56, 72 | The cost line was clipped at 52 px |
| Choice button width | 14 % of width, 150, 260 | 14 %, 168, 260 | "Sits out / Thinner" did not fit 150 px at 960x540 |
| Bond line, five weights | three (2 to 8) | 0.28, 0.49, 0.69, 0.90, 1.11 %; floors 2, 3, 4, 5, 6; caps 4, 6.5, 9, 11.5, 14 | D-53 |
| Stop glyph on card | not set | 5.5 %, 32, 56 | New |

All other shares follow `mockup-look.md` section 1.4. S12 prints every value.

## How the decided items are met

| Decision | In v1 |
|---|---|
| D-07 no modal | Bar in the Advance row, board clear, no scrim |
| D-11 one arch | Same PNG, plus ring and breath (S4) |
| D-20 never refused | Poor and empty cases (S7); the button stays live |
| D-22 met pairs only | S9 has no row for unmet pairs; Ama has no line on S1 |
| D-25 reason line | S10, floor and cap marks |
| D-35, D-40 soft defeat | S8 strip, Thread mark |
| D-38 no exposure stamp | None drawn anywhere |
| D-51 guard instead of confirm | Ink underline, 0.30 s |
| D-52 focus | No focus during the guard, then Go back |
| D-53 equal weight, no Sankofa, five weights | Same style on both buttons, plain arrows, five weights |
| D-54 seat badge in fight list only, benched card clearly different | S5 |

## Not verified

- I rendered every screen as a still image in headless Firefox. I did not see the animations run (bar slide, guard fill, arch breath, rescue and abandon beats, glow pulse). They are CSS and `requestAnimationFrame` code, checked by reading only.
- I did not test keyboard traversal by hand. The focus rule (D-52) is coded with a timer and checked by reading.
- I did not use the built-in browser. Chrome-based browsers and Safari are untested. The colour-blind filters are the same matrices as stage mockup v3.
