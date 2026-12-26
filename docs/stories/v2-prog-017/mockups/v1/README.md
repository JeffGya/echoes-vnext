# V2-PROG-017 mockup v1: lasting Echo health

Open `index.html` in a browser. It is one file and loads nothing from the network. It is not the game. All numbers and names are examples. All player text is a PROPOSAL, except the word "Health" (D-09).

## Page controls

| Control | Values (first value is the default) |
|---|---|
| Scene | 1 Health bar, 2 Sanctum, 3 Party screen, 4 Before the path, 5 Path, 6 Fight, 7 Results, 8 Text, 9 Compare surfaces |
| Size | 1280x720, 960x540 (reference only, D-39), 1920x1080 |
| Motion | Normal, Reduced. Replay starts the scene again |
| Bar surface | Painted, Quiet, Flat |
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
| Existing | `assets/ui/path_icons/icon_seat.svg`, `icon_bond_friend.svg`, `icon_bond_rival.svg`, `icon_coin.svg`; `assets/ui/stage_stop_glyphs/stop_held_up.png`; `assets/ui/thread/rope.png` and `ball_ready_clean.png` (comparison only); floor and hazard tiles; fonts |
| Code or theme, no image | Number and its outline, pills, loss number, card response, heal wash, low emphasis in the fight, token bar (4 units), warning line |
| NEW ART | BAR-01, BAR-02, HM-01, and HM-02 only if the Fell mark is B |

The new art specification and the prompts are in `../../art-direction.md`, sections 4A, 8 and 9. All art in this mockup for these items is a placeholder drawn by code.

| Id | Meaning | Size on screen 960x540 / 1280x720 / 1920x1080 | Background | States | Placeholder |
|---|---|---|---|---|---|
| BAR-01 groove | Full Health | 20 / 20 / 25 high (popover 22 / 22 / 28) | Parchment card or panel | One | Canvas |
| BAR-02 fill | Health now | 14 / 14 / 18 high | The groove | One greyscale image, three tints | Canvas |
| HM-01 low mark | Below 35% | 14 / 14 / 20 | Bar fill or groove; warning line | One | SVG |
| HM-02 bent reed | Fell | 15 / 15 / 23 | Ink pill | One | SVG |

Where they appear: path, fight and Resolve cards; Echo popover; party list and details; Sanctum party rows; Standing rise; Thread rite. HM-01 also shows on the warning line. HM-02 shows on the "Fell" pill.

### How the final bar art goes in

The mockup reads `assets/ui/health/bar_groove_2x.png` (512x40) and `bar_fill_2x.png` (512x28, greyscale) when the file is built. Without them it draws the placeholder. This path was not tested. The final art applies to "Painted" only.

## The shared bar, for the later fight layout (UI-06, UI-08)

This story keeps the built fight layout with the bottom cards. The shared bar must allow the later layout to use it above each actor:

1. Width comes from the parent. No minimum width from the text.
2. A switch hides the number.
3. A switch turns the low mark off (ACTION-23: no permanent badge in the fight).
4. Zero draws no fill.
5. Values change from outside; the bar owns only the drop and rise motion.
6. A form below 20 units uses the code version (ink edge, groove, flat pigment), not the painted images.

## Differences from the approved treatments

| Moment | feedback.md | This mockup | Source |
|---|---|---|---|
| Fall in a fight | Token turns grey and settles down | Token dims to 35% in place | ACTION-24 |
| Low in a fight | Low glyph on every bar | No glyph on token or fight card; one emphasis on the token bar | ACTION-23 |
| Damage | Bar drop, flash, recoil | Also a red signed loss number and a red card response | ACTION-08 |
| Heal | Rise and pulse | Green wash over the fill. No number | Art direction |
| Low mark size at 1920x1080 | 18 | 16 (the logical height is 864) | UI scale 1.25 |
