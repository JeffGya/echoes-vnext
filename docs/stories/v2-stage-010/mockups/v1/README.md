# V2-STAGE-010 mockup v1 (round 1): stage-map hazards

Status: round 1. Jeff sees it before art and feel are refined. Gate 1 is not passed.
Everything here is a proposal. Hazard art is PLACEHOLDER. Every player line is a WORKING LABEL, AGENT-WRITTEN, not approved.

## Open it

Open `index.html` in a browser. No server and no network are needed. The file holds its own tile, glyphs and map data.
The first thing on the page is the real stage screen at 1280x720 (the Echo bar, step row, Advance button, party card and why card are the live blocks). A controls strip sits above it.
A browser window of about 1300x960 shows the whole screen under the strip.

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
| Board zoom | 2.2 (the camera maximum), 1.3 (the default), 0.7, 0.35 (the largest minimum zoom). |
| Replay, Pause, 0.25x, time slider | Play, hold, slow down, or scrub one Advance. The slider gives a still frame at any moment. |
| Review tick | Shows hidden hazards, and bridge prices. A design tool. Not in the game. Magenta dashed marks. |
| Emotion feedback on | S3 and S11. Adds the dim pulse and the chip flash to the missed beat. |
| Name tag on the bark | Option. See "Questions for Jeff". |
| Open or close the why card | Opens the card without a tap on the party card. |
| Hazards listed, tile art beside each name | S10 only. |

URL hash example: `index.html#s=S3&type=burning&t=0.4`. Add `&shot=1` to hide the strip.

## What each state shows

| ID | Shows | Decision |
|---|---|---|
| S1 | The map with three known hazards (each is its own art tile: unstable, binding, burning) and three hidden hazards (plain path tiles, one of each type). Nothing else marks the board: no glyph, no label, no pattern. The review tick shows where the hidden ones are. | D-04, D-12 |
| S2 | Noticed beat. The party looks, notices, holds 0.4 s. Ama's card pulses first. The ground swaps in 0.2 s. A bark shows. Seek Signs (default): the look comes at 1 cell and the party goes around. Switch to Scout Carefully: the look comes at 3 cells and two tiles swap. | D-07, D-09 |
| S3 | Missed beat. The party steps on a hidden hazard. The tile swaps in 0.08 s and a cue plays: fault flash #F5D8A6 (unstable), taut cords #FFF0BE (binding), ember flare #F5B95F (burning). Unstable: the party slips one cell, the last step is crossed out, the walk stops. Binding: the party stays, the last step is crossed out, the walk stops. Burning: the party keeps walking, no stop. A sheet under the frame shows the three cues at their peak. | D-07, D-08 |
| S4 | `held_up` stop. Scout Carefully notices the hazard and holds back before it. The arch sits on the party card (no Echo is named, so it goes on the party card, as in the v4 rule). The why card opens 0.4 s after the arch settles. Players tap the party card to open it. A sheet shows the six existing glyphs next to the arch. | D-03, D-09, D-13 |
| S5 | Scout vs Seek reach. The same walk, two Directives. Fog lifts 3 cells (Scout) or 1 cell (Seek). Scout gets up to 3 looks and shows two hazards. Seek gets 1 look and shows one. Toggle the Directive in the big frame. Two half-size frames below play side by side. | D-07 |
| S6 | Exposed bridge. A bridge never holds a hazard. It keeps its tint. The player sees no price. The review tick shows the price: Scout 2, Seek 1 per bridge cell. A known hazard sits on land beside the bridge. | D-06 |
| S7 | Calm vs shaken. Two half-size frames, Seek Signs. The calm party goes around. The shaken party holds 0.6 as long and stops with the arch. The cards read Shaken. A bar chart shows the beat lengths. | D-09, A1 |
| S8 | Colour-blind modes. The strip filter is on (deuteranopia). A sheet shows each tile at 96 px and 28 px in all four modes. It prints the measured lightness of each top face. | D-12 |
| S9 | Reduced motion. The resolved state at once: tile swapped, party moved, arch on the party card, why card open. No pulse, no cue, no bark. | Feel review |
| S10 | Combat briefing. The situation card lists the hazards the party learned. Text only. Choose 0, 1 or 3 hazards. Nothing is drawn on a combat board. | D-02, D-11, A11 |
| S11 | Emotion feedback. After the burning ground every Echo dims for a moment and its status chip flashes. No HP number. No red. | Feel review |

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
| `StopGlyphs` and the six PNG glyphs | S4 sheet, party card | One new shape added: the arch. |
| `StageWhyCard` (360 wide, header glyph, close 48x48, rows) | S4, S9 | One new row: the hazard note. |
| Why text (`stage_why_text.json`, FINAL) | Why card cause row, route row, party label | None. Hazard lines are new working labels. |
| `BarkPopupLayer` bubble (green) | Barks | Optional name tag. See questions. |
| `EmotionChip` (84x28), existing chip style "Hesitant" | S11 | None. |
| `SituationOverlay` ("Situation Ahead", Continue 140x56) | S10 | One new block: the list of known hazards. |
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
| Tile art in the briefing row | Row height x 4/3 wide | 40 px | 48 px |
| Arch glyph | Same as the six glyphs: 24 px on the card, 28 px in the why card | 3.3 percent | 2.8 percent |
| Emotion chip, bark, why card, pulse | Existing sizes, no change | n/a | n/a |
| Pressable targets in the frame | 48x48 minimum (tested: pass). Party card 280x58, close 48x48, Advance 56 high, Continue 56 high. | | |

Hazard tile on the board, by zoom:

| Zoom | Tile width | Share of height at 720 | Share at 864 | Diamond height | Share at 720 | Share at 864 |
|---|---|---|---|---|---|---|
| 2.2 (camera maximum) | 282 px | 39.1 percent | 32.6 percent | 141 px | 19.6 percent | 16.3 percent |
| 1.3 (default) | 166 px | 23.1 percent | 19.3 percent | 83 px | 11.6 percent | 9.6 percent |
| 0.7 | 90 px | 12.4 percent | 10.4 percent | 45 px | 6.2 percent | 5.2 percent |
| 0.35 (largest minimum zoom) | 45 px | 6.2 percent | 5.2 percent | 22 px | 3.1 percent | 2.6 percent |

Finding: the tile stays at least 3.9 percent of the height (28 px at 720, 34 px at 864) only while the zoom is at least 0.22 at 720 (0.26 at 864), measured on tile width. Measured on diamond height, the zoom must be at least 0.44 (0.53 at 864). The camera code allows a minimum zoom from 0.05 to 0.35. By my estimate from the map size, a very large map (82x77) fits at about 0.11. Then the tile is about 14 px wide. Type cannot be read there, and a hazard may not read as different from a path tile at all. See question 1.

## Comparison with the combat references

| Item | Combat reference | This mockup |
|---|---|---|
| Marker style | Locked BM: full-cell material per hazard, no icon, no text. `encounter.html`: a small 25-unit flame, crack or vine marker, and a scout outline with a 10 px word label. | Full-cell tile only, as BM. No label and no outline (D-12). |
| Cue colours | BM: burning flare #F5B95F, binding taut #FFF0BE, unstable fault flash #F5D8A6. | Same three colours. I took them from the plan appendix. I did not parse the BM file for them. |
| Cue length | `encounter.html`: hazard event 0.82 s, 0.18 s with reduced motion. | 0.82 s. Reduced motion shows no cue. |
| Reduced motion | BM: show the resolved state. | Same (S9). |
| Hazard on a bridge | `encounter.html` allows it, except binding. | Never on a bridge on the stage (D-06). |
| Fill colours | BM: charcoal, olive, grey-purple. These sit about 1.1:1 against the floor. | Clay family only. The art carries the type (D-12). |

## Colour-blind evidence (placeholder tiles, mean lightness of the top face, 0 to 100)

| Mode | Path | Unstable | Binding | Burning |
|---|---|---|---|---|
| Normal | 45 | 46 | 66 | 33 |
| Greyscale | 40 | 43 | 65 | 32 |
| Deuteranopia | 44 | 45 | 67 | 34 |
| Protanopia | 36 | 41 | 65 | 31 |

Filters use the Machado matrices in sRGB. This is a close simulation, not a clinical one.
Finding: the placeholder unstable tile has almost the same mean lightness as the path. It reads only by its black fissure line. The real unstable tile needs a high-contrast internal edge. A mean-lightness test alone would pass a tile that fails by eye. Test at 28 px with the eye as well.

## Questions for Jeff

1. Minimum zoom. The tile falls below 3.9 percent of the height at full zoom-out on large maps. Raise the minimum-zoom floor to about 0.22 (the big maps then no longer fit on one screen), or accept that at full zoom-out a hazard reads only as "not a path tile"?
2. Name tag on the bark. The plan says the noticing Echo is named. The bark bubble has no name today. I added a small name line above the bark (tick to remove). It is a new visual choice. Keep it, or name the Echo only by the card pulse and the why card?
3. Tile art in the briefing list. Option in S10 (tick). New visual choice. Keep text only, or add the tile art beside each name?
4. Emotion chip. The live chips for Pressed, Strained and Shaken have a red border (#C85A54). The plan says no red. The mock uses the non-red Hesitant chip. Which status does each hazard give?
5. Arch art and size. The flat arch is a silhouette check only. The real art must match the six painted glyphs. Should all seven glyphs move to a share-of-height size, or stay at 24 and 28 px?
6. Hazard names in the briefing. BM uses capitals ("Burning Ground"). Play uses lowercase. The mock uses the BM names as working labels.
7. Slip direction. The plan says "1 cell outward". I moved the party one cell forward along its walk. Say if it must go back.

## What was tested

- Test mode (`#test=1`) ran 7 checks in headless Firefox. All passed: the frame is 1280x720; no external request in the markup; every pressable target in the frame is 48x48 or larger; all 11 states build; no page error; the three tile drawings build.
- I took screenshots of S1 to S11 and the 1920x1080 size in headless Firefox and looked at them.
- Not tested: animation at real speed. The screenshots are still frames at set times. Real touch. Chrome and Safari. Keyboard and gamepad (Jeff does that pass later).
- I had no interactive browser tool. I used headless Firefox screenshots and the in-page checks.

## OPEN: questions and assumptions

See the end of the agent report. The same list is kept there so the main chat can relay it.
