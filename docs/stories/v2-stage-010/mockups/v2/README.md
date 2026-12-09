# V2-STAGE-010 mockup v2 (round 2): stage-map hazards

Status: round 2.1. Gate 1 PASSED on 2026-12-06 (Jeff approved v2 with the D-29 card glyph token). Gate 2 (art) is open. Everything here is a proposal. Hazard art is PLACEHOLDER.
Every player line is a WORKING LABEL, AGENT-WRITTEN, not approved.
v1 is unchanged in `../v1/`. This file lists what changed. Sections that did not change are kept from v1 below. The "Comparison with the combat references" table is not repeated: see v1.

## Open it

Open `index.html` in a browser. No server and no network are needed. URL hash example: `index.html#s=S3&type=unstable&t=0.4`. Add `&shot=1` to hide the strip. Add `&review=1` to switch the review tick on.

## What changed from v1

| Decision | State | Change |
|---|---|---|
| D-21 | S2, S3, S4, S5, S7, S9, S11 | The bark bubble has no name tag. The "name tag" control and the `name` URL parameter are removed. The noticing Echo shows only by the card pulse and by the name in the why card. |
| D-26 | S3 (also S9, S11 when the type is unstable) | Unstable ground: the party slips SIDEWAYS, to a side cell of its walk direction (cell 14,13 in this mock). It loses every step left (step 5 is crossed out) and the Advance stops with the arch (held_up). The real side is a seeded pick between the two legal side cells. This mock shows one fixed example. If only one side is legal, the party goes there. A design note on the frame says: "combat displaces forward, the stage slips sideways: different rules". The note is marked "not in the game". |
| D-26 | S4, S7 | These do not show a slip. No change. |
| D-22 | S10 | Text only. The tile-art option is removed. |
| D-25 | S10 | Hazard names are lowercase: "unstable ground", "binding growth", "burning ground". Marked WORKING LABEL. They come from one shared string source in `data/ui/`, for stage and combat. |
| D-23 | S11 | The chip shows a real status word from the status ladder. Example: Sena "Hesitant" (better), Ama "Pressed", Kweku "Strained" (worse). The words are examples only. The Echo's fear and morale choose them, not the hazard. The chip border is neutral (#6F7180) for this flash. There is no red. There are no HP numbers. The status line on the card changes to the same word. Existing chips elsewhere keep their red border (#C85A54) for pressed, strained and shaken. This story does not change them. |
| D-24 | S4 sheet, party card, why card | All seven glyphs use one size: 4 percent of the logical height, floor 28, cap 40. See "Glyph sizes". Replaced by v2.1 (D-29): two tokens. |
| v2.1 (D-29) | S4 sheet, party card, why card | Two glyph tokens: party-card glyph 3.0 percent, floor 24, cap 32; why-card glyph stays 4.0 percent, floor 28, cap 40. PROPOSED DEFAULT, Jeff sets them. The S4 sheet shows both at 1280x720 and 1920x1080. Test mode checks both. |
| D-20 | S5, S8 | Caption: at full zoom-out on a very large map a tile reads only as "not a path tile". Accepted. No camera change. The zoom button reads "0.35 (full zoom-out, large map)". The minimum-zoom question is removed. |
| D-18 | S4, S7, review tick | The ring is invisible in the game. The review tick now also draws the ring (8 cells around each known hazard, dashed) as a design tool. It is marked "not in the game". S4 and S7 have a diagram: where each party stops. See "Stop positions". |
| D-19 | none | No visible change. Beats stay until the next Advance. The UI plays each beat set once per `turn_count`. No state in this mock is affected. |
| D-27 | none | BM is not edited. BM revision 2 is not part of this mockup. |

## Glyph sizes (D-24, changed by v2.1 D-29)

Two tokens. All numbers are PROPOSED DEFAULT, Jeff sets them. The mock rounds to whole pixels. All seven glyphs use the token of the place where they sit.

| Token | Share of logical height | Floor | Cap |
|---|---|---|---|
| Party-card glyph (party card and Echo cards) | 3.0 percent | 24 px | 32 px |
| Why-card glyph (why card header) | 4.0 percent | 28 px | 40 px |

| Screen size | Logical height | Party-card glyph | Why-card glyph |
|---|---|---|---|
| 960x540 (smallest desktop) | 540 | 24 px (floor; 3 percent is 16.2) | 28 px (floor; 4 percent is 21.6) |
| 1280x720 | 720 | 24 px (floor; 3 percent is 21.6) | 29 px (28.8) |
| 1920x1080 (wide profile, 1.25 scale) | 864 | 26 px (25.9) | 35 px (34.6) |
| Cap reached | 1067 and above (card), 1000 and above (why card) | 32 px | 40 px |

Which live sizes change (read from the live scenes). PROPOSED DEFAULT, Jeff sets them:

| Place | Live file | Live size | New size at 720 | At 864 |
|---|---|---|---|---|
| Glyph on the Echo and party card | `ui/components/EchoCardItem.tscn`, node `StopGlyph` | 24x24 at offset 1,1 | 24 px (no change) | 26 px |
| Glyph in the why card header | `ui/components/StageWhyCard.tscn`, node `HeaderGlyph` | 28x28 | 29 px | 35 px |

Notes:
- The test `tests/StageStopUITests.gd` line 348 asserts the card glyph is 24 px. It stays true at 720 and must change to the new rule at 864 (26 px).
- The party card stays 280x58. The card glyph is 26 px at 1920x1080, not 35 px. It covers a corner of the party token (the blue P), not about half of it. S4 at 1920x1080 shows this. The glyph is not a separate target. The card is the target.
- The glyph is not pressable on its own. The pressable targets keep 48x48 or more: card 280x58, close button 48x48, Advance 56 high, Continue 56 high.
- The S4 sheet shows all seven glyphs for both tokens, each at 1280x720 and 1920x1080.

## Stop positions (D-18)

The stop fires once. The plan rule is "before stepping on a cell with hazard exposure above 0 (a ring cell or the hazard cell)". The guard key is then written. The next Advance walks on through the ring and the hazard with no second stop.

| Party | Where it stands when it stops | Why (plan pause table) |
|---|---|---|
| Scout Carefully, calm | Cell 12: before the ring cell (13). The hazard is on 14. | Ring value reaches the trigger. |
| Seek Signs, calm | Never stops. It goes around. | Value is below the trigger. |
| Seek Signs, shaken | Cell 13 (the ring cell): it passed the ring without a stop. It stops before the hazard cell (14). | Ring value is below the trigger. Hazard value reaches it. |

This changes S4 from v1. In v1 the Scout party stood on cell 13. Now it stands on cell 12. See question 1.

## Controls strip

| Control | Use |
|---|---|
| S1 to S11 | Go to a state. Each state sets sensible defaults for the other controls. |
| Hazard type | Unstable, Binding, Burning. Changes the hazard in S2 to S5, S7, S9 and S11, and the cue in S3. |
| Directive | Scout Carefully (reach 3) or Seek Signs (reach 1). These are the live Directive names. |
| Party | Calm or Shaken (shaken x0.6). |
| Colour | Normal, Greyscale, Deuteranopia, Protanopia. Filters the whole screen. Works in every state. |
| Motion | Animated or Reduced. Reduced shows the resolved state and turns the playback controls off. The system setting `prefers-reduced-motion` does the same. |
| Size | 1280x720, or 1920x1080 (the wide profile: 1536x864 logical at 1.25). |
| Board zoom | 2.2 (the camera maximum), 1.3 (the default), 0.7, 0.35 (full zoom-out on a large map). |
| Replay, Pause, 0.25x, time slider | Play, hold, slow down, or scrub one Advance. The slider gives a still frame at any moment. |
| Review tick | Shows hidden hazards, bridge prices and the exposure ring. A design tool. Not in the game. Magenta dashed marks. Available in S1 to S8. |
| Emotion feedback on | S3 and S11. Adds the dim pulse and the chip flash to the missed beat. |
| Open or close the why card | Opens the card without a tap on the party card. |
| Hazards listed (0, 1 or 3) | S10 only. |



## What each state shows

| ID | Shows | Decision |
|---|---|---|
| S1 | The map with three known hazards (each is its own art tile: unstable, binding, burning) and three hidden hazards (plain path tiles, one of each type). Nothing else marks the board: no glyph, no label, no pattern. The review tick shows where the hidden ones are. | D-04, D-12 |
| S2 | Noticed beat. The party looks, notices, holds 0.4 s. Ama's card pulses first. The ground swaps in 0.2 s. A bark shows. Seek Signs (default): the look comes at 1 cell and the party goes around. Switch to Scout Carefully: the look comes at 3 cells and two tiles swap. | D-07, D-09 |
| S3 | Missed beat. The party steps on a hidden hazard. The tile swaps in 0.08 s and a cue plays: fault flash #F5D8A6 (unstable), taut cords #FFF0BE (binding), ember flare #F5B95F (burning). Unstable: the party slips one cell sideways (fixed example; the real side is seeded), the last step is crossed out, the Advance stops with the arch. Binding: the party stays, the last step is crossed out, the walk stops. Burning: the party keeps walking, no stop. A sheet under the frame shows the three cues at their peak. | D-07, D-08, D-26 |
| S4 | `held_up` stop. Scout Carefully notices the hazard and holds back on cell 12, before the ring cell. The arch sits on the party card (no Echo is named, so it goes on the party card, as in the v4 rule). The why card opens 0.4 s after the arch settles. Players tap the party card to open it. A sheet shows the seven glyphs at their new size, and a diagram of where each party stops. | D-03, D-09, D-13, D-18, D-24 |
| S5 | Scout vs Seek reach. Caption on full zoom-out (D-20). The same walk, two Directives. Fog lifts 3 cells (Scout) or 1 cell (Seek). Scout gets up to 3 looks and shows two hazards. Seek gets 1 look and shows one. Toggle the Directive in the big frame. Two half-size frames below play side by side. | D-07 |
| S6 | Exposed bridge. A bridge never holds a hazard. It keeps its tint. The player sees no price. The review tick shows the price: Scout 2, Seek 1 per bridge cell. A known hazard sits on land beside the bridge. | D-06 |
| S7 | Calm vs shaken. Two half-size frames, Seek Signs. The calm party goes around. The shaken party holds 0.6 as long, passes the ring and stops on cell 13 with the arch. The cards read Shaken. A bar chart shows the beat lengths. The stop diagram is repeated. | D-09, D-18, A1 |
| S8 | Colour-blind modes. The strip filter is on (deuteranopia). A sheet shows each tile at 96 px and 28 px in all four modes. It prints the measured lightness of each top face. | D-12 |
| S9 | Reduced motion. The resolved state at once: tile swapped, party moved, arch on the party card, why card open. No pulse, no cue, no bark. | Feel review |
| S10 | Combat briefing. The situation card lists the hazards the party learned. Text only, lowercase names. Choose 0, 1 or 3 hazards. Nothing is drawn on a combat board. | D-02, D-11, D-22, D-25, A11 |
| S11 | Emotion feedback. After the burning ground every Echo dims for a moment and its chip flashes with a real status word (example: hesitant, pressed, strained). Neutral border. No HP number. No red. | D-23 |

## Timings (PROPOSED DEFAULT, Jeff sets every number)

| Beat | Value | Source |
|---|---|---|
| Walk, whole Advance | 0.5 s | Existing `presentation.walk_seconds` |
| Noticed: hold, tile swap | 0.4 s, 0.2 s | Plan, Design Brief |
| Noticed: spotter pulse | 0.5 s, peak 1.25 | Existing `portrait_pulse_seconds` and `portrait_pulse_peak` |
| Missed: tile swap | 0.08 s | Plan, A1 |
| Cue length | 0.82 s | Combat reference `encounter.html`, line 2020 (event duration) |
| Stop glyph settle | 0.25 s, 0.95 to 1.1 to 1.0 | Existing `glyph_settle_*` |
| Lost step cross | 0.12 s | Existing `cross_in_seconds` |
| Shaken factor | 0.6 on hold, swap and pulse | Plan |
| Hold cap | 0.8 s per Advance | Plan. The mock never reaches the cap (one beat). A second beat would shrink. |
| Slip, dim pulse, chip flash, bark length | 0.12 s, 0.5 s, 0.8 s, 1.7 s | New. My values. They need Jeff's approval before they go into `data.stages.presentation`. |

## Reused blocks (LESSONS #47)

| Block | Where | Change |
|---|---|---|
| `StageExploreScreen` layout: board, Directive badge, step row, Advance, To the Sanctum | All frames | None. Bottom action bar copied from the approved v3 mockup. |
| Path tile `sanctum_tile_floor_clay_base_128x96.png` | Board | None. The real PNG is embedded. |
| Fog layer (black 65 percent), bridge tint (0.87, 0.58, 0.24, 0.55) | Board | None. |
| `PartyTokenLayer` token (blue P) | Board | None. |
| Echo bar (RealmShell, 88 units), `EchoCardItem` (280x58), party card (V1, v4) | Frame bottom | None. The party card carries the stop glyph top-left, as in v4. |
| `StopGlyphs` and the six PNG glyphs | S4 sheet, party card, why card | One new shape added: the arch. All seven move to one share-of-height size (D-24). |
| `StageWhyCard` (360 wide, header glyph, close 48x48, rows) | S4, S9 | One new row: the hazard note. |
| Why text (`stage_why_text.json`, FINAL) | Why card cause row, route row, party label | None. Hazard lines are new working labels. |
| `BarkPopupLayer` bubble (green) | Barks | None. No name tag (D-21). |
| `EmotionChip` (84x28), neutral border style | S11 | Shows the real status word. Neutral border for this flash (D-23). |
| `SituationOverlay` ("Situation Ahead", Continue 140x56) | S10 | One new block: the list of known hazards, text only. |
| Portrait pulse, step diamonds with crosses | S2 to S5 | None. |

## Placeholders

- Hazard tiles are flat SVG in the path-tile clay family (#AF4D37 top, #5D231A side, 128x96, 2:1 diamond). Subjects follow the three concept prompts: split fissure, straw cords on dark clay, charred patch with ember cracks. The real art is generated later and is not repainted (D-14).
- The three cues are flat SVG shapes. The real cue art is generated later.
- The arch is a flat gold shape with a brown bar. The six real glyphs are painted gouache. The real arch must match them.
- Map data comes from two real stage maps (Vale of Dust field for S1 to S5, S7 to S11; the bridge map for S6). Hazard cells were placed by hand, not by the generator.
- The camera stays still during a walk. The game camera follows the party. This keeps the beats easy to read.

## Sizes

New blocks use a share of the logical screen height with a floor and a cap. Logical height is 720 at 1280x720 and 864 at 1920x1080.

| Block | Share, floor, cap | At 720 | At 864 |
|---|---|---|---|
| Hazard tile on the board | Follows the board zoom. Width = 128 x zoom. | See next table | See next table |
| Briefing list row (S10) | 4.2 percent, floor 28, cap 40 | 30 px | 36 px |
| Party-card stop glyph | 3.0 percent, floor 24, cap 32 (D-29, PROPOSED DEFAULT) | 24 px | 26 px |
| Why-card stop glyph | 4.0 percent, floor 28, cap 40 (D-24, D-29, PROPOSED DEFAULT) | 29 px | 35 px |
| Emotion chip, bark, why card, pulse | Existing sizes, no change | n/a | n/a |
| Pressable targets in the frame | 48x48 minimum (tested: pass). Party card 280x58, close 48x48, Advance 56 high, Continue 56 high. | | |

Hazard tile on the board, by zoom:

| Zoom | Tile width | Share of height at 720 | Share at 864 | Diamond height | Share at 720 | Share at 864 |
|---|---|---|---|---|---|---|
| 2.2 (camera maximum) | 282 px | 39.1 percent | 32.6 percent | 141 px | 19.6 percent | 16.3 percent |
| 1.3 (default) | 166 px | 23.1 percent | 19.3 percent | 83 px | 11.6 percent | 9.6 percent |
| 0.7 | 90 px | 12.4 percent | 10.4 percent | 45 px | 6.2 percent | 5.2 percent |
| 0.35 (largest minimum zoom) | 45 px | 6.2 percent | 5.2 percent | 22 px | 3.1 percent | 2.6 percent |

D-20: no camera change. At full zoom-out on a very large map a tile reads only as "not a path tile". Accepted.

## Colour-blind evidence (placeholder tiles, mean lightness of the top face, 0 to 100)

| Mode | Path | Unstable | Binding | Burning |
|---|---|---|---|---|
| Normal | 45 | 46 | 66 | 33 |
| Greyscale | 40 | 43 | 65 | 32 |
| Deuteranopia | 44 | 45 | 67 | 34 |
| Protanopia | 36 | 41 | 65 | 31 |

Filters use the Machado matrices in sRGB. This is a close simulation, not a clinical one.
Finding: the placeholder unstable tile has almost the same mean lightness as the path. It reads only by its black fissure line. The real unstable tile needs a high-contrast internal edge. A mean-lightness test alone would pass a tile that fails by eye. Test at 28 px with the eye as well.

## Remaining assumptions

| ID | Assumption | Wrong if |
|---|---|---|
| M1 | The unstable slip example goes to cell 14,13. The side is only an example. | The seeded pick must never pick this side on this map. |
| M2 | The stop on the ring follows the plan rule "before stepping on". The Scout party stands on cell 12 (two cells before the hazard). | Jeff means "one cell before the hazard": Scout then stands on the ring cell (13). Then the shaken Seek party has no cell between ring and hazard. See question 1. |
| M3 | Two glyph tokens (D-29): card 3.0 percent, floor 24, cap 32; why card 4.0 percent, floor 28, cap 40. PROPOSED DEFAULT, Jeff sets them. | Jeff sets other numbers. |
| M4 | Chip words (hesitant, pressed, strained) are examples. They come from the existing status ladder. | The words for a real state differ. Fear and morale choose them. |
| M5 | The review ring marks all 8 neighbour cells that are path cells. | The ring is drawn differently in real data (for example not across a map edge). |
| M6 | Timings, colours, placeholder art, the arch, the cues: as in v1. All are PROPOSED DEFAULT. | Jeff changes a number. |

## Questions for Jeff

1. Stop position of the Scout party. The plan text says "before stepping on a ring cell". On a straight walk this puts the Scout party on cell 12, two cells before the hazard. The decision text says "one step before the hazard". Which one is right? The mock follows the plan text. The shaken Seek party then stands on the ring cell and stops before the hazard cell.
2. Answered by D-29: two tokens. Jeff sets the card glyph numbers (PROPOSED DEFAULT: 3.0 percent, floor 24, cap 32).
3. Real status words for the S11 flash: confirm the chip may show any ladder word, including the better ones (hesitant), with a neutral border. The mock shows hesitant, pressed and strained.

## What was tested

- Test mode (`#test=1`) in headless Firefox: 13 checks, all passed (re-run after v2.1). They are: frame is 1280x720; no external request; every pressable target in the frame is 48x48 or larger; all 11 states build; card glyph is 24 px at 1280x720; card glyph is 26 px at 1920x1080; why-card glyph is 35 px at 1920x1080; why-card glyph is 29 px at 1280x720; no name tag in a bark; S10 lists lowercase names and has no tile art; unstable slips sideways and stops with held_up; no page error; three tile drawings build.
- Screenshots of S1 to S11 at 1280x720 and 1920x1080 (headless Firefox, still frames at 2.4 s). Full-page screenshots of S4, S7, S10 and S11 with the review tick on. I read S2, S3, S4, S7, S9, S10, S11 and fixed nothing further. The other states are unchanged from v1 and built without error.
- Not tested: animation at real speed. Real touch. Chrome and Safari. Keyboard and gamepad (Jeff does that pass later).
- The colour-blind lightness table is from v1. The tiles did not change.
