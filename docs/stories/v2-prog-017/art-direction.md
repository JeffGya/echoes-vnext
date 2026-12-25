# V2-PROG-017: art direction for lasting health (PROPOSAL, not approved)

Author: sr-game-artist. Date: 2026-12-26. `decisions.md` and `plan.md` win where they differ.
No asset is made. No game file is changed. All player words are proposals.

## 1. The idea: what is lost stays empty

Health is a level in one bar. A loss leaves an empty part. The empty part stays until rest fills it.

| Point | Rule |
|---|---|
| Carrier | The bar. No new health symbol. No portrait damage. |
| Fit with Living Grove | A quiet ledger mark. The Sanctum restores slowly. The player sees the level come back. |
| Fit with approved combat work | One bar, the approved green, yellow and red roles (UI-08), the red loss and green inward gain (ACTION-08), the dim on a fall (ACTION-24), no permanent badge (ACTION-23). |
| Not a red cross or heart | No health icon. The word "Health" and the number name the bar (D-09). The heart stays the friend icon. |
| Not a wound system | No cracks, bandages, blood, skulls, graves or stools. A crack already means a weak Thread. |

## 2. What I saw, and what I infer

| # | Saw in a file | Infer |
|---|---|---|
| F1 | The card bar fill is white at 40% (`EchoCardHpFill.tres`). The theme has no `ProgressBar` entry. The dark-card track is #B3A99B. | On a card, fill against track is about 1.5:1. It fails the 3:1 rule for a meaningful graphic. A player cannot read a level well. |
| F2 | Fight token bars change at 50% and 25% (`CombatTokenLayer.gd:453`). The low look starts below 35% (D-08). | At 30% the token is yellow while the card says "low". |
| F3 | UI-06 and UI-08 approve no sidebar health and no party footer in fights. `RealmShell.gd` still builds the footer cards. | That approved change is not built. This story keeps the built cards. The mockup must not remove them. |
| F4 | The approved HTML mockups draw token and card bars in #0b7d12, #FFFF00, #FF0000. The game uses `Color.GREEN` (#00FF00). | The roles are approved. The exact green is not settled. |
| F5 | The Out pill loses its icon first on a narrow card (`EchoCardItem.gd`, `_fit_row`). | An icon alone cannot separate "fell" from "stayed behind". The word must do it. |

## 3. Moments

| Moment | Art kind | What the player sees | Reuse |
|---|---|---|---|
| Bar track, fill, ends | Theme only | Dark carved groove #2A1A14, rounded ends, flat fill, cream number with ink outline | Outlined text pattern from V2-BOND-004 |
| Low, below 35% | Code drawing (item HM-01) | Red fill plus two solid down marks before the number. No loop, no ring | ACTION-23 for the first crossing |
| Fell (Out) | Theme only | Out card: ink edge, lowered, grey portrait, empty-to-10% bar, pill word | Built Out look |
| Stayed behind (Out) | Nothing new | Built Out card with the seat icon and "Out" | Built |
| Warning before the path | Theme only | One text line with the HM-01 mark beside Enter | HM-01 |
| Low-health stop | Nothing new | "Needs help" pill, the low bar, the arch glyph | `stop_held_up.png`, built pill |
| Healing in the Sanctum | Motion only | The bar rises. No number, no sound | none |
| Recovery after the trial | Motion only | The bar rises with the green inward wash | ACTION-08 |
| Full health, Standing rise | Motion only | The same rise and wash on the result view | Shared bar |
| Full health, Thread rite | Motion only | The same | Shared bar |
| Fall in a fight | Motion only | Red loss, bar empties, token dims on its cell. No collapse | ACTION-08, ACTION-24 |
| Resolve card after a fall | Nothing new | The Out card, still | Built |

No painted art and no 9-slice frame. A bar is 20 to 22 units high. A painted texture there turns to mud. A carved frame also reads as a button.

This differs from `feedback.md` item 5. It proposes that the token settles down. ACTION-24 approves a dim in place. Use the dim.

## 4. Choices

### 4.1 Bar colour

| Direction | What the player sees | Cost |
|---|---|---|
| **A. Approved fight colours everywhere (recommended)** | Green, then yellow, then red, on tokens, cards, popover and Sanctum rows | Pure colours are louder than Living Grove |
| B. Warm Grove fill | Gold (#D4AF37) fill. Terracotta (#C85A54) when low | One calm look. It breaks the approved colour roles, and tokens differ from cards unless tokens change too |

Why A: D-21 says to reuse the approved health work. One health language serves the fight and the village.

With A, two more points:

1. Red starts below 35%, on tokens too. Yellow is 35% to 50%. This fixes F2. It changes built behaviour, so Jeff decides.
2. Use #0b7d12 or `Color.GREEN` as Jeff sees them in the mockup. Both pass on the dark track.

Contrast on track #2A1A14 (computed): #00FF00 12.2, #0b7d12 3.2, yellow 15.6, red 4.2, gold 8.0, terracotta 4.0. Cream #FFF8DC on ink is 15.7. Yellow and #00FF00 on parchment are about 1.1, so the dark track is necessary.

Colour never carries the state alone. The fill length, the number and the HM-01 mark carry it.

### 4.2 Fell or stayed behind

| Direction | What the player sees | Cost |
|---|---|---|
| **A. Word only (recommended)** | Pill "Fell" or pill "Out", both with the seat icon | No new art. The two cards look alike at a glance |
| B. Word plus new mark | Pill "Fell" with a bent reed (HM-02). Pill "Out" with the seat | One more small icon. The icon can be hidden on a narrow card (F5) |

Both need `out_reason` from core. "Fell" is a proposal.

### 4.3 Healing motion

| Direction | What the player sees |
|---|---|
| **A. Two strengths (recommended)** | The 4-minute update is a quiet rise. The trial recovery and full heals add the green inward wash |
| B. Wash on every heal | Every update glows. It repeats often and pulls the eye from other things |

## 5. Meaning map

| Cue | State it marks |
|---|---|
| Fill length and number | Health now |
| Green, yellow, red | High, middle, low (roles from UI-08) |
| Two down marks | Below 35% |
| Green inward wash | Health came back (ACTION-08) |
| Red outward loss | Health was lost (ACTION-08) |
| Dim token | Fallen in this fight (ACTION-24) |
| Lowered card, ink edge, grey portrait, pill word | Cannot fight on this path |
| Seat icon | Sits out |
| Arch glyph | The party is held up |

## 6. Do not

1. No red cross, heart, skull, grave, blood, bandage, crack or stool.
2. No outline, ring or pulse loop on a bar, mark or pill. These say "press me".
3. No permanent low badge on a fight token (ACTION-23).
4. No state by colour only.
5. No "+N" or rate timer in the Sanctum.
6. No dim of the whole Out card. It then reads as disabled.
7. No Adinkra or other cultural symbol on a health cue.
8. No second bar style on any screen.

## 7. Extension rule

A new health source or effect uses the same bar, the same loss and gain motion, and a word. It adds no new bar, colour or badge. A new state gets a pill word first. It gets an icon only if the word cannot serve.

## 8. New art list

| | HM-01 Low mark | HM-02 Fell mark (only with choice 4.2 B) |
|---|---|---|
| Meaning | Health is below 35% | This Echo fell. She can come back |
| Where | Before the number on every card, popover and row bar. Beside the warning line | In the "Fell" pill |
| Size at 1280x720 / 1920x1080 | 14 / 18 (share 0.019, floor 14, cap 18) | 18 / 18 (share 0.025, floor 15, cap 18) |
| Background | Transparent. Sits on the dark track (cream) or parchment (ink) | Transparent. Cream on the ink pill |
| File | SVG, viewBox 20x20, one white fill, `assets/ui/path_icons/icon_health_low.svg` | SVG, same rules, `icon_fell.svg` |
| States | One. Tint by `modulate`. One pop on the first crossing | One |
| Rejected existing art | `icon_arrow` turned down: it is an answer chip arrow. `icon_spark_ring`: it means fear and hazard damage. Heart: friend. Pouch: steps used up | `icon_seat`: it means "sits out" (direction A accepts that). Arch: waiting. Pouch: steps |
| Image needed? | No. Code or a hand-written SVG is better. The prompt is for a hand-cut version | Yes, if choice B |

Total painted art: none. Total new icons: one, or two with choice 4.2 B.

## 9. Prompts

Generate one icon per image. Generate large, then shrink. Expect 1 good result in 4.

### 9.1 HM-01 Low mark

Style block and item prompt (paste all):

```
Create a single flat game icon, centered, on a plain flat parchment background (#F3E7D3). One icon only. Square, 1024x1024.
Style: bold, simple, flat vector shape in ONE solid colour, dark ink brown (#3D2817). Thick shapes with rounded corners, very slightly hand-cut edges, like a mark cut into wood. No outline around the shape, no second colour. It must read when shrunk to 14 pixels.
The icon means "running low". Draw exactly two thick chevrons that point straight down, stacked one above the other, with a clear wide gap between them. The gap is at least as thick as one chevron stroke. Both chevrons are the same size. Together they fill about 75 percent of the square.
```

Variation lines (add one per run): `V1: Make the arms shorter and much thicker.` `V2: Make the ends of the arms squared like chisel cuts.` `V3: Make the lower chevron slightly smaller than the upper one.`

Negative list:

```
Avoid: heart, cross, plus sign, drop of blood, skull, bandage, crack, warning triangle, exclamation mark, circle, ring, frame, border, button shape, outline, gradient, shadow, glow, bevel, 3D, texture, thin lines, text, numbers, Adinkra or any cultural symbol, more than one icon.
```

### 9.2 HM-02 Fell mark

Style block and item prompt (paste all):

```
Create a single flat game icon, centered, on a plain flat parchment background (#F3E7D3). One icon only. Square, 1024x1024.
Style: bold, simple, flat vector shape in ONE solid colour, dark ink brown (#3D2817). Thick shapes with rounded ends, very slightly hand-cut edges. No outline around the shape, no second colour. It must read when shrunk to 18 pixels.
The icon means "knocked down, but still alive, and will stand again". Draw one thick young reed that rises from a short flat ground line and bends over sharply, so its tip points down but does not touch the ground. One stem only, not broken, with one small solid leaf near the bend. Original form. Large empty space between the tip and the ground.
```

Variation lines: `V1: No leaf. Stem and ground line only.` `V2: Put a solid seed bud on the drooping tip.` `V3: Make the bend a smooth wide arch.`

Negative list:

```
Avoid: broken or snapped stem, dead plant, falling leaf, grave, cross, tombstone, skull, skeleton, blood, lying body, person, stool, chair, heart, question mark shape, walking cane, frame, border, ring, outline, gradient, shadow, glow, 3D, texture, thin lines, text, numbers, Adinkra or any cultural symbol, more than one icon.
```

### 9.3 How to judge

| Step | Reject when |
|---|---|
| 1. Shrink to the real size (14 for HM-01, 18 for HM-02) | The shape is a blob, or the gap closes |
| 2. Invert to cream #F5F1E7 on ink #3D2817 | It becomes hard to read |
| 3. Put it beside the heart, swords and seat icons at 18 | It looks like one of them, or much heavier or lighter |
| 4. HM-01 on the dark track beside "Health 12/48" | It reads as a digit, or as "press to open" |
| 5. HM-02 asked of a person who does not know it | They say "dead", "cane" or "question" |
| 6. Culture and symbol | It looks like a known symbol or logo |

### 9.4 Clean-up after generation

1. Save the PNG at 1024x1024. Name it `health_low_<n>.png` or `fell_<n>.png`. Mark keep, maybe or reject.
2. Trace the kept image to SVG. Delete the parchment background.
3. Set viewBox `0 0 20 20`, or crop tight as the built path icons do. Set one fill #FFFFFF. No stroke filters, no gradients.
4. Make gaps at least 2 units at 20 units.
5. Check again at 14, 15 and 18, on the track, on the ink pill and on parchment.
6. Give the SVG to the main chat for Jeff's approval. Then `ui-ux-designer` imports it.

## OPEN — questions and assumptions

ASSUMED: The approved green, yellow and red roles apply to card bars too. | WHY: D-21, and the approved mockups draw card bars that way. | WRONG IF: Jeff approved them for token bars only.
ASSUMED: This story keeps the built fight footer cards. | WHY: the UI-06 removal is not in this story. | WRONG IF: Jeff wants UI-06 built first.
ASSUMED: The card fill contrast of about 1.5:1 (F1). | WHY: computed from the theme files. I took no game screenshot. | WRONG IF: the running game draws another fill or track.
BLOCKED: Does red start below 35% on all bars, tokens too? | CHECKED: D-08, UI-08, CombatTokenLayer.gd | NEED: Jeff.
BLOCKED: Choice 4.1, A or B? | CHECKED: D-21, art-direction.md | NEED: Jeff.
BLOCKED: Choice 4.2, word only or word plus reed? And the word "Fell"? | CHECKED: tone-of-voice.md, D-01 to D-21 | NEED: Jeff.
