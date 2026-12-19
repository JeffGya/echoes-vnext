# V2-BOND-004 final art list (mockup v4, LOCKED)

Author: sr-game-artist. Date: 2026-12-11. Status: PROPOSED. Jeff approves each item before any asset enters `assets/`.
Notes file. No asset generated. No game file edited. Player text in the mockup is a WORKING LABEL.
Sources read: mockups/v4 (README, bond-kit.css, bond-kit.js, s1 to s7), mockup-look.md, mockup-notes.md, decisions D-07 to D-13, D-36, D-41, D-51 to D-63, `assets/theme/LivingTreeSystem.tres`, `assets/ui/`, `ui/components/BarkTail.gd`, `FloatingNumber.gd`.

## 0. Short answer

| Question | Answer |
|---|---|
| How many NEW image items? | 3 (one conditional). Coin icon, a flat cost-icon set, and a dashed frame for the rite preview |
| What is not an image? | Everything else: out card, pills, tags, popover, bark bubble, vignette, outlined text, choice bar, buttons, focus ring, waiting ring, chips |
| Do I need to generate the cost-icon set? | No. The mockup already holds these as plain ink SVG shapes (`bond-kit.js`, `Kit.ico`). Export them. A 15 px painted icon turns to mud |
| Biggest risk | Four contrast and meaning problems in the mockup itself (section 6) |

## 1. Items in `mockup-look.md` section 2 that are now CUT

| Old item | Why cut |
|---|---|
| Bond line set, left-behind nick, cut notch | Drawn bond line cancelled (D-55, D-57) |
| Benched badge and seat bar | Replaced by the "Out" pill (D-58 to D-60) |
| Open-hand distress mark | Defined in `bond-kit.js` but NOT used in v4. "Needs help" is an outlined text pill. Cut the shape |
| Lean chevrons, wave mark, flat-bar mark | Defined in `bond-kit.js`, not used in v4. Cut |
| Soft-defeat banner | Not in v4. Forced leave uses the existing Resolve |
| Arch glyph variants | D-11: one glyph, no new shape. Reuse `assets/ui/stage_stop_glyphs/stop_held_up.png` |

## 2. NEW visual items (all PROPOSED)

Size rule: shares of logical height unless stated. Reference sizes at 1280x720 and 1920x1080 (the two supported profiles, AGENTS.md). Inside the Echo card the band is capped at 88 logical units (`RealmShell`), so pill, tag and card text keep one fixed size at both profiles.

### 2a. NEW image art

| ID | Name | Used in | States | Size 720 / 1080 (share, floor, cap) | Format and name | Contrast and colour-blind |
|---|---|---|---|---|---|---|
| N1 | Coin icon | Pack readout (top bar), "Go back" button cost, "-N" float chip | One state. Tinted by none | Pack readout 24 / 36 (3.3 %, floor 24, cap 36). Button and chip 15 / 22 (2.1 %, floor 14, cap 24) | SVG preferred (Godot 4.6 imports as DPITexture, crisp at both). PNG 256x256 if painted. `assets/ui/path_icons/icon_coin.svg` | Always shown with "-N" text. Ink outline #3D2817 on gold fill: 6.6 : 1 |
| N2 | Flat cost icons: pause bars, seat, spark ring, thinner, arrow (one file, flip for left and right) | Choice buttons, "Waiting" Advance button, "Out" pill (seat), float chip (spark) | One state each. Single colour. Tint by `modulate` (ink or cream) | 15 / 22 on buttons (2.1 %, floor 14, cap 24). Pause on Advance 20 / 30 (2.8 %, floor 20, cap 30). Seat in pill 14 / 14 (fixed, card is capped) | SVG. `icon_pause.svg`, `icon_seat.svg`, `icon_spark_ring.svg`, `icon_thinner.svg`, `icon_arrow.svg` in `assets/ui/path_icons/` | Every icon sits beside a text label or a "-N". No icon carries meaning alone. Ink #3D2817 on #E8DCC6: 10.2 : 1. Cream on ink pill: 12.3 : 1 |
| N3 | Dashed frame, 9-slice (CONDITIONAL) | D1 rite preview fallout box | One state | Box scales by content. Dash 8 px, gap 5 px, stroke 2 px at both profiles. 9-slice margin 16 | PNG 96x96, transparent. `assets/ui/frames/frame_hedge_9slice.png` | Dashed edge = "not certain". It is a SHAPE cue, so it survives colour-blind view. The text "None of this is certain" stays as the label. Ink #5C4020 on #F7EEDD: 8.5 : 1 |
| N4 | Friend icon (heart) | Echo card tag chip, friend side (D-107) | One state. Single colour. Tint by `modulate` (ink) | 12 / 12 (fixed, card is capped) | SVG placeholder. `assets/ui/path_icons/icon_bond_friend.svg`. Final art replaces the file, same name | Always beside the count, and the words are in the tooltip and the accessible name. The heart SHAPE differs from N5, so colour is never the only cue. Ink #3D2817 on card #F2E5D0: 11.2 : 1 |
| N5 | Rival icon (crossed swords) | Echo card tag chip, rival side (D-107) | One state. Single colour. Tint by `modulate` (ink) | 12 / 12 (fixed, card is capped) | SVG placeholder. `assets/ui/path_icons/icon_bond_rival.svg`. Final art replaces the file, same name | Same rules as N4. The crossed-swords SHAPE differs from the heart |

N3 reason: `StyleBoxFlat` cannot draw a dashed border. The mockup uses CSS dashes. Options: (a) N3 image, (b) solid 2 px border and rely on the text (loses the shape cue). Recommend (a).

### 2b. Theme or resource only (NO image)

| ID | Name | Used in | States | Size 720 / 1080 | Reuse | Contrast and colour-blind |
|---|---|---|---|---|---|---|
| T-out | Out card treatment | Echo card, path and fight | Out | Card 76 / 76 (existing, capped band). Drop 5 / 5 (6.5 % of card height, floor 4, cap 8). Edge 3 px ink #3D2817 (not gold). Fill #EEE2CE. Portrait at 75 % opacity, grey. Health bar at 70 % | Card = existing `EchoCardItem` | Shape and text carry it: ink edge, lowered, "Out" pill with seat icon. Not hue. Card is NOT dimmer than 70 % so it never reads as disabled. Grey portrait needs one shared desaturate material (technical-artist), not an image |
| T-pill | "Out" pill and "Needs help" pill | Echo card status row | Out (ink fill, cream text), Needs help (2 px ink outline, ink text) | 19 high, text 13, fixed at both | New | Cream on ink 12.3 : 1. Ink on card #F2E5D0 11.2 : 1. The word is the cue. The two pills differ by fill versus outline |
| T-tag | Friend and rival tag chips: icon (N4, N5) and count | Echo card (B1, D-61) | Close tag, Strained tag. Hidden when a pill shows | 19 high, text 12 in the mockup (see finding F1), fixed | New, shares size with T-pill | Ink text on parchment 11.2 : 1. Words carry meaning. Same look for both tags. No hue difference |
| T-popover | General Echo popover frame, tail, section title, summary line, close button | Card tap on path and fight (A1) | Open at a card. Section title style repeats | Width 350 / 440 (48.6 % of height, floor 320, cap 440). Header min 48. Close 48x48 | Panel = `RealmExploreHudCard` look (parchment, 2 px tan edge, radii 16/5/12/8). Close = existing `ItemCloseButton`. Tail = pattern of `PayoutTooltipArrow` | Ink on parchment 11.2 : 1. Popover needs a stronger shadow than the HUD card because it covers the board |
| T-bark-card | Card bark bubble | Above one Echo card | Shown, focused, dismissed | Min height 48 (touch floor). Max width 270 / 340 (21 % of width, floor 220, cap 340). Tail 16 wide, 9 high (1.25 % of height, floor 9, cap 14). Text 15 | Bubble = existing "Original" bark look (forest #3D5A47, 1 px gold border). Tail = existing `BarkTail` | Cream on forest 6.8 : 1. Gold border is decoration only. A "x" text mark shows it can be dismissed. No speaker name (D-59) |
| T-bark-party | Party bark | On the party token | As today | As today (min 40, no tap, fades 0.15 / 2.5 / 0.5 s) | Existing, unchanged | Same colours as T-bark-card so the two kinds read as one family. The difference is position, tail, and the "x" mark |
| T-vignette | Top-left vignette | Every path scene (general change D-63) | One state | 560x190 at 720, 840x285 at 1080 (height 26 %, floor 150, cap 300; width = 3 x height). Stops: #140C08 at 40 % alpha, 16 % at 55 %, 0 % at edge | `GradientTexture2D` resource, radial, anchored at the corner | Not a cue. Helps text only. On sand board the text passes by the outline (15.7 : 1), not the vignette (2.9 : 1 at best) |
| T-outline | Outlined text for the top-left turn card and turn order | Path HUD, fight turn order | Normal, active row (left bar 3 px gold), dim row (80 %) | Outline 2 / 3 px (0.3 % of height, floor 2, cap 4). Text 16 and 15 (HUD), 14, 13 (rows) | Same sizes as `RealmExploreHud*` labels. Colours: text #FFF8DC, outline #2A1A14 | 15.7 : 1. Active row = bar shape plus full opacity, not gold alone |
| T-choice | Choice bar panel, two equal option buttons, input-guard bar | Stop choice (scene 1, scene 3) | Normal, hover, pressed, focus, guard running, answered | Bar 80 / 120 (11.1 %, floor 72, cap 120). Button 56 / 76 (7.8 %, floor 56, cap 76). Button width 180 or 200 / 260 (14 % of width, floor 168, cap 260). Guard bar 3 px ink | Bar panel = `RealmExploreHudCard`. Buttons are NEW: parchment #E8DCC6, 2 px ink border, radius 10. Both buttons use the SAME style (D-53) | Ink on #E8DCC6 10.2 : 1. The guard state keeps the FULL look (no dim). The arrow shape and the word carry the choice. No red and green |
| T-focus | Focus ring | Choice buttons, cards, bark, close button, party card | Parchment variant, dark variant | 3 px ring, 2 px offset | New | Parchment variant: parchment gap, gold 3 px, ink hairline. Gold alone is 1.7 : 1 on parchment, so the ink is needed. Dark variant: gold only, 7.4 : 1 on band #1A271E |
| T-wait | Waiting ring for the arch glyph, and readable disabled Advance | Party card, Advance button | Waiting (breathes 1.00 to 1.06 over 1.6 s; static in reduced motion) | Glyph 32 / 44 (4.4 %, floor 32, cap 44). Ring 3 / 4 px (0.42 %, floor 3, cap 4) | Glyph = `stop_held_up.png` (existing, D-11) | See F2: ring must be INK on the parchment card. The word "Waiting" and the pause icon on Advance are the second cue |
| T-chip | Lighter-pack chip, damage-tick chip, "Left behind" label | Float over card and pack, Bonds rows | Float (rises 6 % of height, fades), static label | Chip 30 / 44 (4.2 %, floor 30, cap 44) | Reuse `PayoutChip` + `PayoutChipValue`. Do NOT add a new chip style | Always icon plus "-N" or words. Ink on cream 11 : 1 |
| T-damage | Damage tick spark | On the Echo card | The existing damage float | As today | Reuse `FloatingNumber` and `StageDamageNumber`. Spark ring icon (N2) only inside the choice button cost line and the chip | "-N" text. Not hue |
| T-glow | Crossing glow (OPEN) | Resolve tier bar | One pulse, 0.6 s | None | Tween only. No asset | See F3. Recommend CUT |
| S-names | Sound slots (names only, no audio) | Game feel | n/a | n/a | n/a | n/a |

Sound slot names (PROPOSED, ID style `domain.subdomain.verb`): `sfx.bond.distress` (stop opens), `sfx.bond.rescue` (Go back), `sfx.bond.abandon` (Keep going), `sfx.bond.turn_back` (party walks back). Add `sfx.bond.crossing` only if the glow stays. "Lean" from the plan is dropped: no lean visual remains. Owner of audio is not set.

## 3. Style definition (for generation)

| Element | Rule |
|---|---|
| Common style line | Hand-inked gouache on warm paper, ink brown #3D2817 outline, matte, flat shapes, transparent background |
| Check against | `assets/ui/stage_stop_glyphs/*.png` (the six live glyphs). Place the new item next to them at 100 % and at 16 px. Match outline weight and flatness |
| Palette | Akan Gold #D4AF37, Deep Forest #3D5A47, Terracotta #C85A54, Ivory #F5F0E8, Ink #3D2817, Parchment #F3E7D3. No new hue |
| Outline | Even thick ink brown, slightly hand-irregular on large items, clean on icons below 24 px |
| Banned | Gradients, shine, glow, drop shadow, texture inside shapes, text and letters, real-world logos |
| Symbols | No Adinkra on any of these items. If Jeff wants one later, use it only for its real meaning |

## 4. Generation prompts and checks (Jeff makes the assets)

### N1 Coin icon

Prompt:
"One small round coin seen straight on, hand-inked gouache on warm paper. Flat matte gold fill #D4AF37 with one flat darker gold plane on the lower right. A plain ring stamped in the middle, no symbol, no text. Thick even ink brown #3D2817 outline, about 8 percent of the width. Flat shapes, no gradient, no shine, no drop shadow. Centred. Transparent background. Square, 256 by 256 pixels."

Negative: "letters, numbers, face, Adinkra symbol, sparkle, 3D, bevel, glow, shadow, background."

Steps:
1. Generate four options. Pick one.
2. Remove the background. Check the alpha edge has no white halo.
3. Scale to 24 px and 15 px. Look at both.
4. Name it `icon_coin.png` (or trace to SVG). Send to the main chat for approval.

Reject if:
| Check | Reject when |
|---|---|
| Read at 15 px | It looks like a plain gold dot, or the ring is gone |
| Outline | Thinner than the glyph outlines, or not ink brown |
| Colour | Gold is orange, yellow-green or has a gradient |
| Marks | Any letter, number, face or symbol |
| Edge | White fringe on a dark board |

Fallback: use the mockup SVG coin as is. It already passes at 15 px. Painting adds style but no meaning.

### N2 Flat cost icons

Do not generate. Export the mockup shapes to SVG (one file each): pause bars, seat, spark ring, thinner (one thick and one thin stroke), arrow. They use only #3D2817, stroke 1.4 to 3.2 on a 20x20 box. Check:
1. Open each at 15 px next to its label. Reject if two icons look alike (pause versus seat bar, thinner versus arrow).
2. Single colour, no fill gradient, rounded caps.
3. The arrow file points right. The game flips it for "Go back".

Optional painted set (only if Jeff wants more hand-made feel). Prompt:
"A sheet of five tiny flat icons on a plain transparent background, each in its own 128 by 128 cell: two vertical pause bars; a short bench seat with two legs; a small ring with eight short rays; two horizontal strokes, the top one thick and the bottom one thin; a plain arrow pointing right. Hand-inked gouache on warm paper, single ink brown #3D2817, flat, matte, thick rounded strokes, no fill colour, no shadow, no text."
Reject if any cell has more than one colour, a gradient, thin hairlines (they vanish at 15 px), or two icons that look alike at 15 px.

### N3 Dashed frame (conditional)

Prompt:
"A rounded rectangle frame made only of short even dashes, hand-inked gouache on warm paper, ink brown #5C4020, dash length four times the stroke width, gap three times the stroke width, stroke about 2 percent of the width, rounded dash ends, hollow centre, transparent background and transparent centre. Flat, matte, no shadow. Square, 96 by 96 pixels, corners rounded with a 16 pixel radius."

Better route: draw it in a vector tool, because image models space dashes unevenly.

Reject if: dashes differ in length by more than 20 %, a dash lands across a corner (the 9-slice would stretch it), the centre is not transparent, or the stroke is under 2 px at 96 px.
Test: stretch to 400x120 in a 9-slice with margin 16. The side dashes must stay evenly spaced.

## 5. Theme changes (assets/theme/LivingTreeSystem.tres) — NO image

Naming follows the theme (PascalCase type variations). Every value above in section 2b is the spec. Shares live in a theme or config resource (ANSWERS #83), not in scripts.

| # | Name | Base type | Contents | Reuse note |
|---|---|---|---|---|
| 1 | `EchoCardOut` | PanelContainer | 3 px ink #3D2817 border, fill #EEE2CE, radius 12 | Variant of the existing card style |
| 2 | `EchoPillOut`, `EchoPillOutLabel` | PanelContainer, Label | Fill ink, radius 10, label cream 13 bold | |
| 3 | `EchoPillHelp`, `EchoPillHelpLabel` | PanelContainer, Label | Transparent, 2 px ink border, label ink 13 bold | Same size as 2 |
| 4 | `EchoTagChip`, `EchoTagChipLabel` | PanelContainer, Label | Transparent, 1.5 px ink border at 55 %, radius 9, label ink bold | Size per F1 |
| 5 | `EchoHpBarOut` | ProgressBar | Same bar, 70 % fill alpha | Or set by code as state |
| 6 | `EchoPopover`, `EchoPopoverArrow`, `EchoPopoverSection`, `EchoPopoverSummary` | PanelContainer, Panel, Label, Label | Parchment panel as `RealmExploreHudCard`, shadow size 12, alpha 0.5, offset (0,4). Section title 13 bold #5C4020. Summary italic 14 #5B4026 | Reuse `ItemCloseButton` for close |
| 7 | `PathHudPrimary`, `PathHudMeta`, `PathHudState` | Label | Text #FFF8DC, outline #2A1A14, outline 2 px | Replaces the dark-on-panel look for the top-left card only |
| 8 | `InitiativeTitle`, `InitiativeText` | Label | Same outline pair, sizes 12 and 14, 13 | See F1 |
| 9 | `ChoiceBarPanel` | PanelContainer | Same StyleBox as `RealmExploreHudCard` | Share the sub-resource |
| 10 | `ChoiceOptionButton` | Button | normal #E8DCC6, hover #F0E6D2, pressed #DDD0B6, 2 px ink border, radius 10. `disabled` = SAME as normal (guard keeps full look). Font 18 bold title, 14 cost | Both buttons use it |
| 11 | `ChoiceGuardBar` | ProgressBar | 3 px ink fill, no background | |
| 12 | `FocusRingParchment`, `FocusRingDark` | StyleBoxFlat (assign to `focus` slots) | Parchment: draw_center off, 3 px gold border, 2 px expand, ink shadow 1 px at no offset. Dark: gold only | Replaces ad hoc focus on new controls |
| 13 | `WaitingRing` | Panel | Transparent, 3 px ink border, radius full | Breath is a tween (game-feel) |
| 14 | `AdvanceButtonWaiting` | Button | Disabled look that reads: fill #6E5F28, text #F5F1E7 (5.6 : 1), no shadow | See F4 |
| 15 | `BarkCardPanel`, `BarkCardText`, `BarkCardClose` | PanelContainer, Label, Label | Forest 92 %, 1 px gold, radius 8, text cream 15, close mark 14 bold at 75 % | Bubble StyleBoxes live in `BarkPopupLayer.tscn` today. Moving the old ones is optional, not required |
| 16 | `PathVignette` | GradientTexture2D (own .tres) | Stops in 2b | Not a theme type |

Reused with NO change: `PayoutChip`, `PayoutChipValue` (cost chips, Left behind label), `ItemCloseButton`, `StageDamageNumber`, `RealmModalPrimaryButton` (Advance), `RealmModalSecondaryButton` is NOT reused for the choice (gold ghost on dark does not match the approved parchment buttons).

## 6. Findings (visual inconsistencies; not fixed)

| # | Finding | Effect | Recommendation |
|---|---|---|---|
| F1 | Tag text is 12 and pill text is 13. `mockup-look.md` 1.3 sets a floor of 14. Turn order title and `.e` column are also 12 | Breaks the floor. Existing card sub-text is already 13 | Use 14 for tags and pills. The status row grows by about 2 px. ui-ux-designer checks the 76 high card still fits. Or Jeff accepts 13 |
| F2 | The waiting ring is gold on the parchment party card (1.7 : 1). The mockup shows it that way | Fails 3 : 1 for meaningful UI | Ring in ink. Word "Waiting" and pause icon remain the second cue |
| F3 | Crossing glow: the glow is gold only, and the reduced-motion version is a 3 px gold outline on parchment (1.7 : 1). Hue-only cue | Breaks "no meaning by hue alone" | CUT. The tier name text already changes. If kept: ink ring, one pulse, name change is the cue |
| F4 | Existing disabled Advance (`PrimaryButtonDisabled`, text #8B7355 on a dim gold fill) is about 2.6 : 1 (computed, approximate) | "Waiting" label would be hard to read | Add `AdvanceButtonWaiting` (item 14) |
| F5 | `RealmExploreHudCard` loses its use on the path HUD (no panel now) | Style may go unused | Keep; the choice bar and popover reuse its StyleBox |
| F6 | "Thinner" label remains on "Keep going" but the drawn bond line is gone | Word may no longer match what the player sees (tier bar rows) | Jeff checks the working label. Icon stays |

## 7. Meaning map (new items only)

| State | Shape or label | Colour (support only) |
|---|---|---|
| Echo is out of the fight | Ink edge, lowered card, grey portrait, "Out" pill with seat icon | none |
| Echo needs help | Outlined "Needs help" pill | none |
| Close or strained bonds | Text tags "N close", "N strained" | none |
| Stop waits for you | Arch glyph shown only while waiting, ring, "Waiting" on Advance | none |
| Go back / Keep going | Arrow shape and word, equal buttons | none |
| Costs | Coin "-N", pause "Rest", spark "-N", seat "Sits out", thinner | none |
| About one Echo | Bubble above the card, no name, tail to the card, "x" mark | none |
| About the party | Bubble on the token, fades, no "x" | none |
| Not certain (rite preview) | Dashed frame and the text "None of this is certain" | none |
| Left behind | Text label on the Bonds row and one line on the main tab | none |

## 8. Do-not list (this story)

1. No gold text or thin gold line on parchment. Gold needs an ink partner.
2. No hue-only state. Red and green never mean abandon and rescue.
3. No dimmed card for "Out". Dim means disabled.
4. No skull, cross, grave or black-out for "Out".
5. No new arch glyph. No Adinkra decoration, no invented Adinkra.
6. No speaker name on a card bark.
7. No per-scene restyle. Every item above is a named theme entry.
8. No numbers or ids on screen except the "-N" cost text.
9. No flash, bounce or new shake.

## 9. Extension rule

A new element joins in this order: (1) state its meaning in one sentence and add it to section 7 with a shape or word; (2) look for an existing theme entry in sections 2b and 5; (3) if none fits, add ONE named entry to the theme; (4) check contrast, the size rule and section 8; (5) give it a reduced-motion version and a colour-blind cue before any mockup shows it.

## 10. Order of production and what blocks code

| Step | Items | Blocks | Notes |
|---|---|---|---|
| 1 | Theme entries 1 to 4, 6, 9, 10, 12, 13, 14, 15 (no image) | Echo card states, popover, choice bar, waiting state, card barks | technical-artist adds them. Nothing waits on Jeff's image work |
| 2 | N2 icons (export mockup SVGs), N1 coin (mockup SVG first) | Choice bar buttons, Advance "Waiting", Out pill, pack readout, float chip | Jeff approves the files. Code can start with empty icon slots |
| 3 | Theme entries 7, 8, 16 | Top-left card and turn order (general path change) | After step 1 |
| 4 | N3 dashed frame | Rite preview only | Last. Phase for the rite screen |
| 5 | Painted coin or painted icon set (optional) | Nothing | Replace the SVGs later without code change (same file name) |
| 6 | Sound slot names | Nothing | Names only |

Crossing glow: decide before step 3 ends. If cut, drop `sfx.bond.crossing` and the glow tween.

## OPEN — questions and assumptions
ASSUMED: The coin stands for Ase in the lighter-pack cost | WHY: the mockup draws it that way and no coin art exists in `assets/` | WRONG IF: Ase has an approved icon elsewhere. Then N1 is replaced by that icon.
ASSUMED: Flat SVG icons from the mockup are acceptable as final art | WHY: icons at 15 px lose gouache texture, and they sit beside text | WRONG IF: Jeff wants painted icons. Then N2 uses the optional prompt.
ASSUMED: Open-hand mark, chevrons, wave mark and flat-bar mark are cut | WHY: v4 does not draw them ("Needs help" is a text pill) | WRONG IF: Jeff wants a hand shape on distressed cards.
ASSUMED: Tags and pills move to 14 px | WHY: floor in `mockup-look.md` 1.3 | WRONG IF: Jeff accepts 12 and 13 px. Then the card keeps today's height.
ASSUMED: The waiting ring is ink, not gold | WHY: gold on the parchment party card is 1.7 : 1 | WRONG IF: the party card moves to the dark band.
ASSUMED: Left-behind label and cost chips reuse `PayoutChip` | WHY: extension rule, no new chip style | WRONG IF: Jeff wants the label to look different from payout chips.
BLOCKED 1 (highest effect): Cut or keep the crossing glow? | CHECKED: README, `s5-options.html`, decisions D-63 | NEED: Jeff. RECOMMENDED: cut. Full picture: it is a gold glow (hue-only), the reduced-motion form fails contrast on parchment, and the tier name already changes on the Resolve card. Cutting also removes one tween, one sound slot and a hysteresis tie-in (D-50 stands on its own).
BLOCKED 2: Dashed frame image (N3) or solid border for the rite fallout box? | CHECKED: `LivingTreeSystem.tres` (no dashed StyleBox exists), `s5-options.html` | NEED: Jeff. RECOMMENDED: N3 (draw in a vector tool). Full picture: a dashed edge is the only SHAPE cue for "uncertain". A solid border leaves the cue to one line of text. It costs one small image and blocks only the rite screen.
BLOCKED 3: Tag and pill size, 14 px (floor) or 13 px (as drawn)? | CHECKED: mockup-look.md 1.3, `bond-kit.css` | NEED: Jeff or ui-ux-designer. RECOMMENDED: 14. Full picture: the card is 76 high inside a capped 88 band. A 2 px growth in the status row may need the portrait row to shrink or the card to grow 2 px. ui-ux-designer measures it on the real `EchoCardItem.tscn`.
BLOCKED 4: Painted or flat icons for N1 and N2? | CHECKED: mockup `bond-kit.js`, live glyphs in `assets/ui/stage_stop_glyphs/` | NEED: Jeff. RECOMMENDED: flat SVG for N2, mockup coin first for N1, painted coin later if wanted. Full picture: a same-name file swap later needs no code change.
BLOCKED 5: Audio owner for `sfx.bond.*` | CHECKED: plan.md line 166 | NEED: Jeff. RECOMMENDED: keep names only now. Nothing blocks code.
