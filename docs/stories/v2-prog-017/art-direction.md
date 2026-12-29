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
| Bar groove, fill, ends | **Painted** (BAR-01, BAR-02) | An inked dark groove with a painted fill that the game tints. See section 4A | `rope.png` method, outlined text from V2-BOND-004 |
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

The bar is painted (section 4A). An earlier draft said "theme only". That was wrong. A flat bar beside the painted glyphs, tiles and thread looks like a part of another game. Only fine detail turns to mud at 20 units. A broad contour and broad brush strokes survive.

This differs from `feedback.md` item 5. It proposes that the token settles down. ACTION-24 approves a dim in place. Use the dim.

## 4. Choices

### 4.1 Bar colour

The approved roles stay: green, yellow, red (UI-08, D-21). The hues become pigments. They replace the pure RGB values of the HTML mockups. Section 4A.3 gives the values.

Red starts below 35% on all bars, tokens too. This fixes F2. It changes built behaviour, so Jeff decides. Yellow is then 35% to 50%.

## 4A. The painted health bar

### 4A.1 Traits to match

| Trait | Seen in | On the bar |
|---|---|---|
| Thick dark brown contour, slightly uneven | stop glyphs, `rope.png`, the approved pouch | Keep. 3 units on a 20 unit bar. Wobble of 1 unit at most |
| Matte gouache fill with brush grain | stop glyphs, floor and hazard tiles | Keep broad horizontal strokes, 8 units long or more, 3 units high or more, within 7% of the mean value |
| One or two flat value planes, lighter rim | tiles, `rope.png` | One thin lighter band along the top of the fill |
| Greyscale master that the game tints | `rope.png` with `gradient_map.gdshader` | Same method for the fill. A multiply tint is enough |
| Warm ochre, clay, earth | glyphs, tiles | All pigments |
| Cream sticker rim | arrived and capacity glyphs | **Remove.** It makes the bar a token that stands out |
| Fine speckle, paper fibre, cracks, pattern | tiles, glyph edges | **Remove.** It is noise at 20 units |

### 4A.2 Parts

| Part | Image? | Stretch method | Slice margins at 1x |
|---|---|---|---|
| BAR-01 groove with contour and ends, 256x20 | Yes, full colour | 9-slice. Middle repeats (`TILE_FIT`), no stretch | left 12, right 12, top 6, bottom 6 |
| BAR-02 fill with leading edge, 256x14, inset 3 | Yes, greyscale | 9-slice. Middle repeats (`TILE`), anchored left | left 4, right 10, top 4, bottom 4 |
| Number | No | Cream #FFF8DC with 2 unit ink outline #2A1A14 | n/a |
| Low mark HM-01 | Small SVG | Not stretched | n/a |

- Margins hold the ends. The ends never distort.
- The middle repeats. The grain never smears.
- `TILE` for the fill keeps each stroke in place while the width changes. `TILE_FIT` rescales the tiles, so the grain would swim. Do not use `TILE_FIT` on the fill.
- On the 22 unit popover bar only the middle row grows by 2 units.
- Two textured styleboxes on the `ProgressBar`, with `modulate_color` for the tint, can do this with no shader and no new node. I infer this from the engine API. I did not test it. `technical-artist` confirms.
- The built hit flash changes `_fill.bg_color.a` (`EchoCardItem.gd`). A textured fill needs `modulate_color` there.

### 4A.3 Pigments and contrast

Groove inside: #2A1A14. Contour: #3D2817. Ratios are computed. "Grain" is the darkest stroke (86% value).

| Role | Recommended | On groove | With grain | Quiet | On groove | With grain |
|---|---|---|---|---|---|---|
| High (green), "leaf" | #8DB255 | 6.9 | 5.2 | #8FA376 | 6.1 | 4.6 |
| Middle (yellow), "ochre" | #F0B429 | 9.0 | 6.6 | #D3AE6B | 8.0 | 6.0 |
| Low (red), "clay" | #D9603F | 4.5 | 3.5 | #C0705A | 4.5 | 3.5 |

All pass 3:1. The groove against the card #F2E5D0 is 13.4.

Between states (normal vision / simulated red-green deficiency):

| Pair | Recommended | Quiet |
|---|---|---|
| green, yellow | 1.3 / 1.4 | 1.3 / 1.4 |
| yellow, red | 2.0 / 1.9 | 1.8 / 1.7 |
| green, red | 1.5 / 1.3 | 1.3 / 1.2 |

The three colours do not separate well from each other. No three hues can, when all must pass on one dark groove. So colour is the third cue. Fill length, the number and the low mark carry the state.

### 4A.4 Recommended and quiet direction

| | **Painted (recommended)** | Quiet |
|---|---|---|
| Player sees | An inked groove with a rich painted fill, like the glyphs beside it | A thinner, calmer bar that sits back in the card |
| Contour | 3 units, uneven | 2 units, nearly even |
| Grain | Within 7% of the mean | Within 4% of the mean |
| Pigments | Recommended column | Quiet column |
| Risk | Five party cards give five strong stripes | It can look flat, and the complaint returns |

### 4A.5 Real size by place

The desktop UI scale is 1.0 at 960x540 and 1280x720, and 1.25 at 1920x1080 (`ResponsiveLayoutController.gd`). Numbers are screen pixels.

| Place | Units | 960x540 | 1280x720 | 1920x1080 | Form |
|---|---|---|---|---|---|
| Echo card (path, fight, Resolve) | 20 | 20 | 20 | 25 | Painted |
| Echo popover | 22 | 22 | 22 | 28 | Painted |
| Party screen details | 20 | 20 | 20 | 25 | Painted |
| Sanctum party rows (new) | 20 | 20 | 20 | 25 | Painted |
| Fight token | 4 | 4 x zoom | 4 x zoom | 5 x zoom | Code: 1 unit ink edge, dark groove, flat pigment. No image |

The bar keeps its fixed height. This is an exception to the share rule, because the card band is capped at 88 units and the number must fit. A 1x texture is scaled up 1.25 at 1920x1080. A soft painted edge accepts this. If it looks soft, `technical-artist` uses the 2x export.

The token bar is too small for paint. It stays in the family by its ink edge, groove colour and pigments.

### 4A.6 Not a button

No ring, gold border, bevel, inner shadow, gloss, handle or carved end knob. Ends are plain and slightly rounded (radius about 6). The groove is dark. Buttons are parchment with an even ink border, so the two do not look alike.

### 4A.7 States and motion

| State | Bar |
|---|---|
| Low | Clay tint, HM-01 before the number. No pulse |
| Colour change | Snaps when the fill crosses the threshold. No slow blend |
| Out card | The whole bar at 70% opacity (built). The number stays full |
| Rise | The fill grows to the right. Strokes stay still. The painted leading edge moves with the end |
| Loss | The fill shrinks from the right. Strokes stay still. A short brighten of the tint (built flash) |
| Heal wash | The green inward wash lies over the fill only |
| Zero | No fill is drawn |
| Very low | The end pieces set a minimum fill of about 14 units. Check that 10% on the narrowest card is longer than that |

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

| | BAR-01 Groove | BAR-02 Fill | HM-01 Low mark | HM-02 Fell mark (only with choice 4.2 B) |
|---|---|---|---|---|
| Meaning | The full health of an Echo | Health now | Below 35% | She fell and can come back |
| Where | All bars except fight tokens | Same | Before the number, and on the warning line | "Fell" pill |
| Size on screen 1280x720 / 1920x1080 | 20 / 25 high, width of the card | 14 / 18 high | 14 / 20 (14 units, then 16) | 18 / 23 |
| Background | Transparent | Transparent | Transparent | Transparent |
| File | PNG `assets/ui/health/bar_groove.png` 256x20, plus 2x | PNG `assets/ui/health/bar_fill.png` 256x14, greyscale, plus 2x | SVG `assets/ui/path_icons/icon_health_low.svg`, cream fill, ink edge, not tinted | SVG `icon_fell.svg`, white fill |
| States | One | One image, three tints | One | One |
| Rejected existing art | No bar art exists. `rope.png` is a thread and means a Story Thread | Same | `icon_arrow`, `icon_spark_ring`, heart, pouch (other meanings) | `icon_seat` (means sits out), arch, pouch |

Painted items: two. Icons: one, or two with choice 4.2 B.

HM-01 judged again: keep it flat. A gouache fill and a thick contour fill up a 14 px shape. Its hand-cut edge and its ink edge tie it to the painted bar.

## 9. Prompts

### 9.0 Use game images as style references

Attach these images in the tool before the prompt. Say which is for what.

| Attach | For |
|---|---|
| `assets/ui/stage_stop_glyphs/stop_held_up.png` | Contour and gouache grain |
| `assets/ui/thread/rope.png` | Greyscale tintable painting with a dark contour |
| `docs/stories/v2-bond-004/mockups/v3/art/floor_base.png` | Broad brush strokes |

Add this line: `Use the attached images only for painting style, line quality and grain. Do not copy their shapes or subjects.` Generate BAR-01 and BAR-02 in one chat. Use 1536x1024. The tool will not give an exact ratio. Crop later.

### 9.1 BAR-01 Groove

```
Paint one long empty horizontal channel for a game health bar, centered on a plain flat bright green background (#00FF00). Canvas 1536x1024. The channel is very long and thin, about 1400 pixels wide and 110 pixels high (about 12 to 1).
Style: flat matte hand-painted gouache with a thick hand-inked contour. The contour is dark brown (#3D2817), about 16 pixels thick, slightly uneven like a brush line, continuous all around. The inside is a very dark warm brown (#2A1A14), flat, with only faint broad horizontal brush strokes. Both ends are the same: plain, gently rounded corners. The top and bottom edges run straight and parallel. The middle is uniform along its whole length, with no unique marks, so it can repeat.
Front view, completely flat. Empty: no liquid, no fill. One object only.
Use the attached images only for painting style, line quality and grain. Do not copy their shapes or subjects.
```

### 9.2 BAR-02 Fill

```
Paint one long horizontal band of paint in PURE GREYSCALE, centered on a plain flat bright green background (#00FF00). Canvas 1536x1024. The band is about 1400 pixels wide and 80 pixels high.
Style: flat matte gouache, very light grey, almost white (average value 95 percent), with broad long horizontal brush strokes that are only a little darker. A thin lighter line runs along the top. No outline on the top, bottom or left side. The left end is gently rounded. The right end is a slightly uneven brush-cut edge with one dark inked line about 14 pixels thick, like the end of a level of paint. The middle is uniform along its whole length, with no unique marks, so it can repeat.
Front view, completely flat. Greyscale only on the band.
Use the attached images only for painting style, line quality and grain. Do not copy their shapes or subjects.
```

Quiet direction: in 9.1 change the contour to `about 11 pixels thick, nearly even`. In 9.2 change to `strokes that are barely visible`.

Variation lines: `V1: Make the brush strokes wider and fewer.` `V2: Make the contour a little more uneven, with no breaks.` `V3: Make both ends squarer.`

### 9.3 Negative list for BAR-01 and BAR-02

```
Avoid: button, bevel, emboss, 3D, gloss, shine, glow, drop shadow, gold, metal, wood carving, rope, weave, pattern, knobs, caps, handles, decorations, cream or white sticker rim around the outline, cracks, speckles, paper texture, fine detail, segments, tick marks, perspective, text, numbers, icons, Adinkra or any cultural symbol, more than one bar.
```

### 9.4 Judge the bar at real size

| Step | Reject when |
|---|---|
| Shrink to 20 px high | The contour breaks, or the grain becomes noise or vanishes |
| Put beside `stop_held_up.png` at 32 px | Contour weight or finish looks from another set |
| Tint the fill with the three pigments on the groove | A tint looks dirty, neon or flat grey |
| Put "Health 100/100" on it at 20 px | The number is hard to read |
| Repeat the middle three times | A seam or a repeated blot is visible |
| Show five bars in a party column | The bars pull the eye before the names |
| View it cold | It looks like something to press |

### 9.5 Clean-up to 9-slice

Use Photopea or GIMP.

1. Remove the green background. Check that no green edge remains.
2. Crop tight to the paint.
3. BAR-02 only: desaturate. Set Levels so the average is about 242 of 255 and the darkest stroke is not below 219. Keep the inked right edge dark.
4. Scale to 512x40 (groove) and 512x28 (fill). Save these as the 2x files.
5. Make the middle seamless: select the part between the end margins (2x margins: groove 24 and 24, fill 8 and 20). Offset it by half its width. Paint out the seam. Offset it back.
6. Scale to 256x20 and 256x14. Save as the 1x files.
7. Test: tile the middle three times. Test the fill with a Multiply layer of each pigment.
8. Give the files to the main chat for approval. `technical-artist` sets margins and tint.

### 9.6 HM-01 Low mark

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

### 9.7 HM-02 Fell mark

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

### 9.8 How to judge the icons

| Step | Reject when |
|---|---|
| 1. Shrink to the real size (14 for HM-01, 18 for HM-02) | The shape is a blob, or the gap closes |
| 2. Invert to cream #F5F1E7 on ink #3D2817 | It becomes hard to read |
| 3. Put it beside the heart, swords and seat icons at 18 | It looks like one of them, or much heavier or lighter |
| 4. HM-01 on the dark track beside "Health 12/48" | It reads as a digit, or as "press to open" |
| 5. HM-02 asked of a person who does not know it | They say "dead", "cane" or "question" |
| 6. Culture and symbol | It looks like a known symbol or logo |

### 9.9 Clean-up for the icons

1. Save the PNG at 1024x1024. Name it `health_low_<n>.png` or `fell_<n>.png`. Mark keep, maybe or reject.
2. Trace the kept image to SVG. Delete the parchment background.
3. Set viewBox `0 0 20 20`, or crop tight as the built path icons do. HM-01: fill #FFF8DC with a 1.5 unit edge #2A1A14. HM-02: one fill #FFFFFF. No filters, no gradients.
4. Make gaps at least 2 units at 20 units.
5. Check again at 14, 15 and 18, on the track, on the ink pill and on parchment.
6. Give the SVG to the main chat for Jeff's approval. Then `ui-ux-designer` imports it.

## OPEN — questions and assumptions

ASSUMED: The approved green, yellow and red roles apply to card bars, and painted pigments may replace the mockup hex values. | WHY: D-21 keeps the roles. Jeff asked for a fit with the other art. | WRONG IF: Jeff wants the exact mockup colours, or approved the roles for tokens only.
ASSUMED: Textured styleboxes on `ProgressBar` can tile and tint the parts. | WHY: the engine offers these settings. | WRONG IF: `technical-artist` finds that the grain moves or the ends distort. Then the fill becomes its own node.
ASSUMED: This story keeps the built fight footer cards. | WHY: the UI-06 removal is not in this story. | WRONG IF: Jeff wants UI-06 built first.
ASSUMED: Today's card fill contrast is about 1.5:1. | WHY: computed from the theme files and the engine default track. | WRONG IF: the running game draws another fill or track.
BLOCKED: Painted or quiet bar? | CHECKED: D-21, the built art | NEED: Jeff, after he sees both in the mockup.
BLOCKED: Does red start below 35% on all bars, tokens too? | CHECKED: D-08, UI-08, CombatTokenLayer.gd | NEED: Jeff.
BLOCKED: Choice 4.2, word only or word and reed? Is "Fell" the word? | CHECKED: tone-of-voice.md, D-01 to D-21 | NEED: Jeff.
