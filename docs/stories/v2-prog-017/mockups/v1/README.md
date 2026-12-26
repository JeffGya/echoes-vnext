# V2-PROG-017 mockup v1: lasting Echo health

**APPROVED by Jeff on 2026-12-26 (D-24 to D-28). Settled switches: Health text C, Bar colour A, Fell mark A, Heal motion A, text candidate A. The page keeps the other values for reference only. Do not edit this version.**

Open `index.html` in a browser. It is one file and loads nothing from the network. It is not the game. All numbers and names are examples. All player text is a PROPOSAL, except the word "Health" (D-09).

## Page controls

| Control | Values (first value is the default) |
|---|---|
| Scene | 1 Health bar, 2 Sanctum, 3 Party screen, 4 Before the path, 5 Path, 6 Fight, 7 Results, 8 Text, 9 Compare surfaces |
| Size | 1280x720, 960x540 (reference only, D-39), 1920x1080 |
| Motion | Normal, Reduced. Replay starts the scene again |
| Health text | C number with small max, B numbers, A "Health x/y" |
| Bar colour | A fight colours, B Grove gold |
| Fell mark | A word only, B bent reed |
| Heal motion | A two strengths, B wash on every heal |
| Colour vision | Normal, Deutan, Protan, Grey (a simulation filter) |

## Motion (PROPOSED, Normal speed)

| Moment | Order and time | Reduced motion |
|---|---|---|
| Burn on a card | 0.06 s + 0.06 s per card place, then number, squash and bar drop together. Drop 0.35 s + recoil 0.2 s (built). Mood at 0.3 s | New number and mood at once. A still loss number for 1.5 s |
| Drop below 35% | The drop, then the low mark pops (0.25 s) | The mark is there at once |
| Healing update | All bars rise together, 0.8 s | New value at once |
| Trial recovery | 0.5 s wait, 1.4 s rise with wash, one pulse | Full bar at once |
| Standing rise, Thread rite | 0.4 s wait, 1.0 s rise with wash, one pulse. Continue ends it | Full bar at once |
| Fight hit | Contact at 0.14 s. Token bar, number and recoil at contact. Card 0.12 s later | No lunge or recoil. Values at once. A still loss number |
| Low in a fight | One emphasis at contact, 1.5 s | A still emphasis, 1.5 s |
| Fall | Token dims from 0.25 s after contact (0.3 s), then the Out card (0.3 s), then a 0.4 s hold | Dim and Out card at once. The hold stays |

A press on a card ends its motion and shows the real value. Replay and a scene switch stop all motion.

## Art

| Kind | Items |
|---|---|
| Final, in use | `assets/ui/health_bar/channel.png` (1088x116), `fill.png` (1400x80, greyscale), geometry of `rounded_fill.gdshader`. They replace the old BAR-01 and BAR-02 placeholders |
| Existing | `assets/ui/path_icons/icon_seat.svg`, `icon_bond_friend.svg`, `icon_bond_rival.svg`, `icon_coin.svg`; `assets/ui/stage_stop_glyphs/stop_held_up.png`; `assets/ui/thread/rope.png` and `ball_ready_clean.png` (comparison only); floor and hazard tiles; fonts |
| Code or theme, no image | Number and its outline, pills, loss number, card response, heal wash, low emphasis in the fight, token bar (4 units), warning line |
| NEW ART still open | HM-01 low mark; HM-02 bent reed only if the Fell mark is B. Both are SVG placeholders in the page. HM-02 size 15 / 15 / 23 px |

"Painted" uses the final art in every scene. Quiet and Flat are drawn by code and show only in scene 9. The page holds the images at 75% of the source size. This is 3 to 4 times the shown pixels.

## Sizes (logical units; 1920x1080 is 1.25 pixels per unit)

| Item | Units | 960x540 px | 1280x720 px | 1920x1080 px |
|---|---|---|---|---|
| Bar (popover 22) | 20 | 20 | 20 | 25 |
| Low mark in the bar | 11 | 11 | 11 | 14 |
| C: value / "/max" | 13 / 10 | 13 / 10 | 13 / 10 | 16 / 12.5 |
| B: all text | 12 | 12 | 12 | 15 |
| A: all text | 11 | 11 | 11 | 14 |

Digit height is about 0.72 of the font size: C 9.4 / 9.4 / 11.8 px, B 8.7 / 8.7 / 10.8, A 8.0 / 8.0 / 9.9. The Xbox guideline asks for 18 px on PC at 1080p. All forms are below it.

B and C drop the word "Health" on the small cards only. The popover, the details panel, the list rows, the result views and the accessible name keep it. The ink outline is 2.5 units.

## Minimum fill

The shader adds `32*exp(-span/58)*(1-fraction)` art pixels to the fill. On the narrowest card (bar 116 units) 10% draws about 13 units long instead of 11. At 1% it draws about 6 units. Zero draws no fill.

## What the shared component needs in Godot

These points are inferences. I did not run Godot.

1. Two `NinePatchRect` nodes, horizontal stretch `TILE_FIT`. Channel margins 64/40/64/40. Fill margins 32/16/24/16. Fill inset 18 at 116 high.
2. The margins are texture pixels. A node 20 units high cannot hold margins of 40 + 40. Either build the bar at 116 high and scale it by height/116, or export smaller images. Smaller exports also need new constants in the shader (80, 26, 23, 1280, 1400, 14).
3. Turn mipmaps on in both `.import` files. They are off now. Without them a scaled-down bar can alias.
4. One material per bar. Set `extent` and `fraction`. Hide the fill at zero.
5. Tint with `self_modulate`.

At 20 units the brush grain of the fill is almost invisible. The contour and the rounded paint end stay visible.

## The shared bar, for the later fight layout (UI-06, UI-08)

This story keeps the built fight layout with the bottom cards. The shared bar must allow the later layout to use it above each actor:

1. Width comes from the parent. No minimum width from the text.
2. A switch hides the number.
3. A switch turns the low mark off (ACTION-23: no permanent badge in the fight).
4. Zero draws no fill.
5. Values change from outside; the bar owns only the drop and rise motion.
6. A form below 20 units uses the code version (ink edge, groove, flat pigment), not the painted images.
7. A setting for the word "Health": off on small cards, on elsewhere.

## Differences from the approved treatments

| Moment | feedback.md | This mockup | Source |
|---|---|---|---|
| Fall in a fight | Token turns grey and settles down | Token dims to 35% in place | ACTION-24 |
| Low in a fight | Low glyph on every bar | No glyph on token or fight card; one emphasis on the token bar | ACTION-23 |
| Damage | Bar drop, flash, recoil | Also a red signed loss number and a red card response | ACTION-08 |
| Heal | Rise and pulse | Green wash over the fill. No number | Art direction |
| Low mark size in the bar | 14 to 18 | 11 units | Smaller bar text, 2026-12-26 |
