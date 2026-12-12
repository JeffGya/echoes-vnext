# V2-BOND-004 mockup look (P2 stage 1)

Notes file. Author: sr-game-artist. Date: 2026-12-11. Cleaned up at Phase E.
Status: PROPOSED. Jeff approves the look through the mockup review (D-07).
Every number is a PROPOSED DEFAULT. Every player line is a WORKING LABEL, AGENT-WRITTEN, not approved (ANSWERS #89).
No asset is generated here. No file in `assets/` or the theme changes.

Sources read: `AGENTS.md` (UI Rules), `plan.md` (P2, Art list, Phase D), `decisions.md` (D-07, D-10, D-11, D-13, D-22, D-25, D-27, D-35, D-36, D-41), the stage-010 mockup v3 `README.md` and `index.html`, the `combat-*-approval.md` notes, `docs/art-direction.md`, `docs/Living_Grove_Design_System.md`, `assets/theme/LivingTreeSystem.tres`, `assets/ui/thread/`, `assets/ui/stage_stop_glyphs/`.
Contrast ratios below are computed by me with the WCAG formula, not copied from a doc.

---

## 1. The look in words

### 1.1 One sentence

The choice is a small parchment note laid on the path. It reads like a page in a family ledger, not like an alarm.

### 1.2 Surfaces and palette (existing tokens only)

The mockup reuses the v3 stage-mockup tokens (`index.html` `:root`) and the Living Grove colours. No new colour is added.

| Role | Token | Value | Used for here |
|---|---|---|---|
| Ground | `--ground` | #120E0C | Mockup page and board dark |
| Band | `--band` | #1A271E | Dark UI band (Advance row, party strip) |
| Parchment | `--parch` | #F3E7D3 | Choice bar, why card, Resolve card, party rows |
| Card | stage card | #E0D5C3 | Echo cards |
| Ink | `--ink` | #3D2817 | All text and all lines on parchment |
| Deep ink | (existing brown in the Thread palette) | #5C4020 | Bond line on parchment (7.8:1) |
| Gold | `--gold` | #D4AF37 | Focus ring, waiting ring, "can act" fills. Never text on parchment |
| Step tan | `--step` | #C8A96E | Bond line on the dark band (6.9:1) |
| Cream | `--cream` | #F5F1E7 | Text and bright bond line on the dark band |
| Panel edge | v3 `.why` | rgba(160,125,62,.72), 2 px, radius 16/5/12/8 | Edge of the choice bar, same asymmetric corners as the why card |

Contrast I measured (WCAG ratio):

| Pair | Ratio | Rule |
|---|---|---|
| Ink on parchment | 11.35 | Text OK |
| Ink on Echo card #E0D5C3 | 9.56 | Text OK |
| Ink on gold | 6.59 | Text on a gold fill OK |
| Deep ink #5C4020 on parchment | 7.78 | Line OK |
| Gold on dark band | 7.38 | Line and ring OK |
| Cream on dark band | 13.76 | Text OK |
| Tan #C8A96E on dark band | 6.92 | Line OK |
| Gold on parchment | 1.72 | FAIL. Never gold text or gold thin line on parchment |
| Step tan on parchment | 1.84 | FAIL. No line in tan on parchment |
| Warm tan #8B7355 on parchment | 3.67 | Fails for text under 18 px. OK only for a 3:1 line or a large label |
| Terracotta #C85A54 on parchment | 3.40 | OK for a 3:1 graphic. Not for text |

Colour rule for this story: hue never carries bond meaning. Meaning sits in weight, shape, position and a label. The only hue use is the existing one: gold marks "focus or can act", ink marks "the record".

### 1.3 Type

Use the theme sizes. No new size.

| Use | Theme type | Size |
|---|---|---|
| Choice buttons | `Button` | 20 |
| Cost line, row text | `ContentBase` | 16 |
| Chips, tier name, small cost labels | `EmotionChipLabel*` size | 14 |
| Banner title on Resolve | `HeaderMedium` | 24 |

Floor: 14 px at 1280x720. Nothing smaller.

### 1.4 Sizes: share of logical height, with floor and cap

Per root `AGENTS.md` "Relative sizing". All values go in a theme or config resource (ANSWERS #83), not in a script. Checked at the two profiles. The share must hold at both. The mockup page uses a 1280x720 and a 1920x1080 frame like v3.

| Block | Share of height | Floor | Cap | At 720 | At 1080 |
|---|---|---|---|---|---|
| Choice bar height | 9.0 % | 64 | 112 | 65 | 97 |
| Choice button height | 7.0 % | 48 (touch floor) | 72 | 50 | 76 -> 72 (cap) |
| Choice button width | 14 % of width | 150 | 260 | 180 | 269 -> 260 |
| Echo card height (stage card) | 8.0 % | 56 | 96 | 58 | 86 |
| Benched drop (card moves down) | 6 % of card height | 3 | 8 | 3.5 | 5 |
| Cost icon | 3.2 % | 20 | 32 | 23 | 35 -> 32 |
| Lean mark | 3.3 % | 24 | 40 | 24 | 36 |
| Bond line, light | 0.30 % | 2 | 4 | 2.2 | 3.2 |
| Bond line, steady | 0.50 % | 3 | 6 | 3.6 | 5.4 |
| Bond line, deep | 0.75 % | 4 | 8 | 5.4 | 8 (8.1 capped) |
| Notch width | 1.4 % | 8 | 20 | 10 | 15 |
| Party bond row height | 7.5 % | 52 | 84 | 54 | 81 |
| Soft-defeat strip on Resolve | 10 % | 72 | 128 | 72 | 108 |
| Cost chip travel ("-N" floats) | 6 % | 24 | 64 | 43 | 65 -> 64 |

The bar width is the Advance row width minus the Advance button. It never goes above 62 % of the width. On wide views the surplus stays empty (AGENTS.md: spatial surplus, not scale).

### 1.5 Motion character

Living Grove tone: reverent, warm, no flash. Motion is a slow settle. No bounce. No overshoot. No new shake. The beats use the single shake system (plan D4) and the existing hazard damage feedback.

| Element | Motion | Time (PROPOSED) | Easing |
|---|---|---|---|
| Choice bar enters | Slides up 40 % of its height and fades in. Board does not move, dim or blur | 0.22 s | ease-out |
| Input guard (0.30 s, plan D2) | A thin ink underline fills across each button. Buttons keep full look. They just do not accept input | 0.30 s | linear |
| Arch waiting | Glyph breathes: scale 1.00 to 1.06. A gold ring behind it fades 0 to 0.35 alpha. Repeats | 1.6 s period | sine |
| Rescue beat | Bond line grows one weight step, brightens one step, then settles. "-N" coin chip rises 6 % of height and fades | 0.35 s + 0.5 s | ease-out |
| Abandon beat | Bond line thins one step. The left-behind nick appears (a 0.12 s cut). The abandoned card drops by the benched drop | 0.5 s | ease-out |
| Turn-back beat | The existing party walk, reversed one cell. No new motion | existing | existing |
| Damage tick | The existing hazard damage feedback and "-N" | existing | existing |
| Crossing glow (undecided) | One pulse along the bond line, then rest | 0.6 s once | sine |

No loop other than the arch breath. The breath stops the moment the player answers.

Reduced motion (flag set directly, like the other mockups use `prefers-reduced-motion`): every move above becomes a cut to the end state in 0 s. Specifically:

- Bar: appears in place. No slide.
- Guard: the underline is drawn full and static. Input still waits 0.30 s.
- Arch: no breath. A static gold ring (3 px, gold on the dark band, 7.4:1) stays round the glyph while waiting. The ring is the cue, not the motion.
- Rescue and abandon: end weights show at once. The "-N" chip appears in place and stays until the next Advance.
- Crossing glow: a static small ring mark on the bond line instead of a pulse.

### 1.6 The bond line is not the Thread rope

The Thread rope (`ThreadString`, `assets/ui/thread/rope.png`, `thread_rope_tuning.tres`) is a thick, twisted, tinted, physics-driven rope. It is the story-fragment rope (V2-WEAVE-003). The word "Thread" is not used for the bond (D-10).

| Property | Thread rope | Bond line (PROPOSED) |
|---|---|---|
| Weight | `rope_art_width` 67 art px, a physical rope | 2 to 8 px (section 1.4) |
| Form | Twisted strands, shading, tassel, beads, a knot | One smooth hand-inked stroke. No strands, no tassel, no bead, no knot |
| Colour | Virtue ramps (courage gold, wisdom green and so on), tier tints | Ink or tan only. Never a virtue ramp. No hue |
| Direction | Vertical lane, hangs from above | Horizontal, a shallow bracket arc under or between two portraits |
| Motion | Physics sim, sway, tap | No physics. Only thickness steps and a fade |
| Place | Sanctum and Weave lane | Echo cards, party rows, rite preview. Never in the rope lane |
| What it says | A story fragment | A relationship between two Echoes |

Three guard rails:

1. A bond line never uses the rope texture, the cotton ramp or any `thread_palette.tres` colour.
2. A bond line never has more than 8 px weight at any size. The thinnest rope is far heavier.
3. The two never share a screen area at the stop. At the Resolve card the compromised Thread segment (soft defeat) is a Thread item and keeps the Thread look. The bond rows on the same card keep the bond look.

Bond line tiers. The code has five friend tier cuts (10 Familiar, 30 Friendly, 50 Trusted, 70 Bonded, 90 Kindred). The plan wants three weights.

| Line weight | Tiers it covers (ASSUMED) | Extra shape cue |
|---|---|---|
| Light | Familiar, Friendly | Single stroke |
| Steady | Trusted, Bonded | Single stroke, one small tick mark at the middle |
| Deep | Kindred | Single stroke, a tick at the middle and a short second stroke parallel under it |

A tier is told by weight AND tick count AND the tier name. Never by number.
Rival and negative bonds (Wary down to Nemesis) draw NO bond line. They show a gap mark (two short stubs facing each other, a flat end, not a V). ASSUMED. See OPEN.

Bond line events:

| State | Look | Cue that is not hue |
|---|---|---|
| Rest | Weight by tier | Weight and ticks |
| Brighten (rescue gain) | Up one tier look for 0.35 s, then back to the new rest | A short rise in weight, then a halo-free brighter stroke |
| Thin (abandon loss) | Down one weight step at rest | Weight |
| Nick (left behind) | A small V bite in the top edge of the line at the middle, line stays whole | Shape. Stays until a repair clears it (D-31) |
| Cut with notch (collapse, BOND-003 hook) | The line breaks at the middle. Two stubs end in a V notch each | Gap and V shape. Different from the rival gap mark: V ends, not flat |
| Dashed (rite preview, undecided) | Same weight, dash 6 px on 4 px off at 720 (scales with the share) | Dash pattern. "If you do this" |

The nick and the cut are not Adinkra. They are plain tally cuts. No pseudo-Adinkra form is drawn.

### 1.7 Benched, dead and dimmed-disabled

Three states must never look alike. The benched Echo is alive and counts as home (D-36, D-41).

| Property | Benched (alive, sits out) | Dead (combat, ACTION-24 rule) | Disabled / dimmed (control) |
|---|---|---|---|
| Colour | Full colour. Portrait and chip keep full alpha | Circle dimmed, identity kept | 45 % alpha, desaturated |
| Posture | Card drops by the benched drop. Portrait looks forward, seated | Stays in cell, no posture | None |
| Shape cue | A seat bar under the portrait: a short cream bar with two short legs, ink outline | None, or the combat dim | None |
| Badge | One small seat badge top-right, with the label "Sitting out" (WORKING LABEL) | Combat only, no badge here | None |
| Emotion chip | Live. Still shows the feeling | Gone | Greyed with the rest |
| Edge | Normal 2 px gold card edge becomes 2 px ink edge | None | Edge fades with the card |
| Interactable | Card still opens detail | No | No |
| Where seen | Echo card at the stop, party screen row, Resolve card list | Combat board | Any control |

Rule: a benched card is never dimmer than 100 % alpha. If the seat badge fails to read, the card is wrong. Dim means disabled. Seat means benched. A grave or a cross is never used.

### 1.8 How the choice bar sits (no modal, board visible)

- Layer: the transient layer 30 inside the Advance row (D-07, plan D2). No scrim. No blur. No dim of the board or the cards.
- Place: the bottom band, in the same row as the Advance button. The Advance button stays on screen, disabled, with a pause icon and the label "Waiting" (WORKING LABEL). That is the second cue for D-11.
- The board is fully visible above the bar. The distressed Echo's token on the board gets one thin gold ring (3 px, 7.4:1 on the dark board). It is the pointer from the bar to the world.
- The bar is a parchment strip using the v3 why-card edge. Left: the distressed Echo mini card with its posture mark. Centre: one cost line. Right: two buttons.
- Buttons: fixed order. "Go back" (arrow pointing left) then "Keep going" (arrow pointing right). The arrow shape carries the choice. Both use existing styles `RealmModalSecondaryButton` and `RealmModalPrimaryButton` (see section 4, the weight question). Min 48x48.
- Both choices show their cost. Rescue: coin, pause bars, spark ring. Abandon: seat icon and a thinner bond line. Each cost has an icon and a short label (WORKING LABELS). Equal information for both. Nothing hides the abandon cost.
- Keyboard: focus ring is gold, 3 px, offset 2 px (matches `.strip button:focus-visible` in v3). Focus lands on neither button until the 0.30 s guard ends (see OPEN).
- The bar never covers the party cards. At 1280x720 the bar uses the Advance row only (65 px).

### 1.9 Colour-blind and meaning map

Every meaning has a shape, a position or a label. No state relies on hue.

| Meaning | Shape or symbol | Label (WORKING) | Colour (support only) |
|---|---|---|---|
| Stop is waiting for you | Existing arch glyph plus a gold ring (breath, or static ring if reduced) | "Waiting" on the Advance button | Gold |
| Echo is in distress | A small open-hand mark (a plain reaching hand shape, not Adinkra) on its card | none (short line from the Echo on the card) | none |
| Lean toward rescue | Chevron pointing at the distressed card, one (slight) or two (strong), plus a 6 or 12 degree tilt of the portrait toward it | none | none |
| Lean to keep going | Chevron pointing away, same counts, tilt away | none | none |
| Bond tier | Line weight plus tick count | Tier name | Ink or tan |
| Bond thinned | One weight step down | none | none |
| Left behind | V nick in the line | none | none |
| Bond cut | Gap with two V ends | none | none |
| Bond rival or tense | Gap with two flat stubs | Tier name | none |
| Benched | Seat bar plus seat badge, drop, full colour | "Sitting out" | none |
| Rescue cost: lighter pack | Coin icon with minus sign | "-N" | none |
| Rescue cost: tending pause | Two pause bars | "Rest here a moment" | none |
| Rescue cost: damage tick | Spark ring icon with minus sign (reuse hazard damage mark) | "-N" | none |
| Forced early leave | Wavy double-line mark (the existing compromised "≋" legend shape) in the banner | "The party pulled back" | none |
| Floor reached (Resolve reason) | A flat bar under a short line mark | short reason line | none |
| Cap reached (Resolve reason) | A flat bar over a short line mark | short reason line | none |

The lean marks and the open-hand mark are original plain shapes. They are not symbols from a tradition.

### 1.10 Do-not list

1. No modal, no scrim, no dimmed board for the choice (D-07).
2. No gold text or gold thin lines on parchment (1.72:1). No tan lines on parchment.
3. No hue as the only cue. No red-for-abandon and green-for-rescue.
4. No rope texture, strands, beads or tassels on a bond line. No Thread palette colour on a bond line.
5. No skull, cross, grave, black out, grey out or red tint for a benched Echo. No dimmed card.
6. No new arch glyph and no new stop shape (D-11). Waiting is motion and a ring only.
7. No numbers, ids or code words on screen: no "-60", no "cap 25", no "strength 42", no "lean 0.5", no "tier 3", no "stage", no "home" (ANSWERS #86).
8. No Adinkra for decoration, and no invented Adinkra. If Jeff wants a Sankofa mark on "Go back", use it only for that meaning (see OPEN).
9. No per-scene restyle. Use the theme styles (section 1.11).
10. No flashing, no bounce, no screen shake of our own. Use the single shake system.
11. No soft-defeat styling that reads as death or shame (no black, no red, no broken marks).
12. No text that explains the system. Visuals carry the meaning (AGENTS.md visual-first rule).

### 1.11 Extension rule

A new element joins the system in this order:

1. Name the meaning in one sentence. Add it to the meaning map (1.9) with a shape, a position and a label.
2. Look for an existing theme style: `RealmModalPrimaryButton`, `RealmModalSecondaryButton`, `RealmContactOptionButton`, `ContentBase`, `EmotionChipLabel*`, the why-card edge, the stage card.
3. If none fits, add ONE named style to `assets/theme/LivingTreeSystem.tres` and reuse it. Never style in a scene.
4. Check the contrast table (1.2). Check the size rule (1.4). Check the do-not list (1.10).
5. Add a reduced-motion version and a colour-blind cue before it enters a mockup.

---

## 2. New art items (first guess, ALL PROPOSED)

Jeff makes the assets. Agents do not generate. Nothing enters `assets/` before Jeff approves this note and the mockup.
Common style line for every prompt: "hand-inked gouache on warm paper, ink brown #3D2817 outline, matte, slightly rough edge, flat shapes, no gradient glow, no drop shadow, no text, transparent background". This matches the retained gouache look of the stage tiles and stop glyphs.
Common output rules: PNG, transparent background, 2x the game size, no halo, trimmed to the shape box, name in snake_case. Draw at neutral ink on transparent so the game can tint it with a theme colour where allowed. Check the result on parchment, on the dark band and in greyscale before you accept it.

Items are numbered like the plan Art list.

### Item 1: Bond line set (PROPOSED)

| Field | Value |
|---|---|
| What | A short, hand-inked horizontal stroke with three weights, plus the end caps |
| Where | Stop Echo cards, party bond rows, rite preview, Resolve card |
| States | Light, steady (1 tick), deep (tick plus second stroke); rival gap (flat stubs); cut (V stubs); dashed variant |
| Build from existing? | Partly. The plain stroke is a `_draw()` line in the theme ink and tan colours (art-direction: `_draw()` for palette-driven shapes). Only the tick, the second stroke and the end caps need art. Prefer `_draw()` for the whole line. Art is optional |
| Style | Calm, even, slightly rough ink stroke. Not rope. No twist |

Prompt (only if drawn as art):
"A horizontal calligraphic ink stroke, hand-inked gouache on warm paper, ink brown, even weight with slightly rough edges, rounded caps, flat, no twist, no strands, no texture of rope, no tassel, no bead, transparent background, 512x32 px. Variant A single stroke. Variant B with one small vertical tick at the centre. Variant C with a tick and a second shorter parallel stroke beneath."
Instructions: make the three weights as separate files at 4, 6 and 10 px stroke thickness in a 512x32 canvas. Keep the left and right ends identical so the line can be mirrored. Reject any file that looks twisted.

### Item 2: Left-behind nick and cut notch (PROPOSED)

| Field | Value |
|---|---|
| What | A small V bite mark (nick) and a pair of V-ended stubs (cut) |
| Where | On the bond line and the pair row |
| States | Present or absent (nick). Cut: two stubs |
| Build from existing? | Yes, best as `_draw()` geometry (a V polygon and a gap). Art only if Jeff wants a hand-cut look |
| Style | Plain tally cut. Not a symbol |

Prompt: "A single small V-shaped notch cut into the top edge of a thick ink stroke, hand-inked gouache, ink brown, rough paper edge, no ornament, no symbol, transparent background, 128x64 px. Second image: the same stroke broken in the middle with two stubs each ending in a V notch, gap between them equal to the stroke length."
Instructions: both images use the same stroke weight as Item 1 steady. Never add a pattern, a face or a knot.

### Item 3: Benched badge and seat bar (PROPOSED)

| Field | Value |
|---|---|
| What | A small round badge with a seat icon, and a seat bar for under a portrait |
| Where | Echo card, party screen row, Resolve card list |
| States | Present or absent. Card treatment (drop and seat bar) is layout, not art |
| Build from existing? | Badge: reuse the round chip style with a new small icon. The seat bar can be a `_draw()` shape |
| Style | Warm, calm. A bench or low stool in side view. Not a lock, not a bed, not a grave |

Prompt: "A tiny low wooden bench seen from the front, two short legs and a flat seat, hand-inked gouache, ink brown outline, cream fill, flat, rough edge, centred in a circle badge, transparent background, 128x128 px, readable at 24 px."
Instructions: test at 24 px on a cream card and in greyscale. It must read as a seat. If it reads as a table or a coffin, redraw.

### Item 4: Arch waiting ring (PROPOSED)

| Field | Value |
|---|---|
| What | A soft gold ring behind the existing arch glyph. No new glyph shape (D-11) |
| Where | Stop mark on the Echo card |
| States | Breathing (motion), static ring (reduced motion) |
| Build from existing? | Yes. A `_draw()` ring in `--gold`, or a theme style. No image needed |
| Style | Thin ring, 3 px at 720, no glow blur |

Prompt: none. This item is motion and a drawn ring only. Send it to technical-artist and game-feel-developer.
Instructions: do not redraw `stop_held_up.png`. Note: the arch has no cream halo and a heavy outline (v3 finding), so on the dark band the ring is what lifts it.

### Item 5: Lighter-pack readout (PROPOSED)

| Field | Value |
|---|---|
| What | A "-N" chip with a coin icon that rises and fades |
| Where | The path pack readout after a rescue |
| States | Hidden, shown, settled |
| Build from existing? | Yes. Reuse the existing coin and pack art. No new image |
| Style | The pack readout style already in the stage HUD |

Prompt: none. Reuse. If the pack icon is missing a small coin variant at 23 px, make it: "a small round coin, hand-inked gouache, gold fill, ink brown outline, flat, transparent, 64x64 px, readable at 20 px".

### Item 6: Soft-defeat banner (PROPOSED)

| Field | Value |
|---|---|
| What | A parchment strip header on the Resolve card |
| Where | Resolve screen when every Echo is benched |
| States | One |
| Build from existing? | Mostly yes. The Resolve card, the compromised "≋" mark and the Thread compromised look exist. A banner image is optional |
| Style | Quiet withdrawal. The party pulled back and did not fall. Cream and ink. No red, no black |

Prompt (optional): "A narrow horizontal parchment banner, warm cream paper, torn-free clean ends, one wavy double line at the left, hand-inked gouache, ink brown, soft shadow-free, transparent background, 1024x128 px, empty centre for text."
Instructions: leave the centre empty so text is drawn by the game. Check it does not read as an error.

### Item 7: Choice bar look (PROPOSED, theme work, not art)

Use `RealmModalPrimaryButton`, `RealmModalSecondaryButton`, the v3 why-card edge (a new named StyleBox `StageChoiceBarPanel`, if no existing panel style matches) and `ContentBase`. Propose the style to `technical-artist` or `ui-ux-designer`. I propose one new StyleBox only.

### Item 8: Crossing glow (PROPOSED, undecided, VFX)

| Field | Value |
|---|---|
| What | One pulse along the bond line |
| Where | Resolve card |
| States | One pulse, or a static ring when reduced |
| Build from existing? | Yes. A `_draw()` alpha pulse. No image |
| Style | 0.6 s, gold at 0.35 alpha |

Send to technical-artist only if Jeff accepts it. No prompt.

### Items I add (PROPOSED)

| # | Item | Why | Build |
|---|---|---|---|
| 9 | Distress mark (open reaching hand) | The stop needs a non-hue "this Echo needs help" cue on its card | Small icon, 64x64. Plain hand shape. Prompt: "an open hand reaching forward, side view, simple flat shape, hand-inked gouache, ink brown outline, cream fill, no ornament, no symbol, transparent, 64x64, readable at 24 px." Test in greyscale |
| 10 | Lean chevrons | Show lean direction and level | `_draw()` chevrons. No art |
| 11 | Cost icons: pause bars, spark ring | The cost line needs icons | Pause bars and spark ring by `_draw()`. Reuse the hazard damage mark for the spark ring |

I propose to CUT nothing from the plan list.

---

## 3. What the mockup must show (HTML, placeholders only)

Style: like v3 (`index.html`, `README.md`, `art/`, one page, no network, hash controls, a strip of state buttons, dark page, a 1280 and a 1920 frame, a test mode). Add a colour-blind filter row (greyscale, deuteranopia, protanopia) and a reduced-motion toggle like v3. Placeholders: flat SVG shapes and plain ink strokes for the new items. Real art only for what exists (arch glyph, cards, coin). Every line of text is a WORKING LABEL.
Controls to add: size (1280 or 1920), reduced motion, colour-blind mode, speed, bond tier, lean level.

| Screen | Must show |
|---|---|
| S1 The stop, choice bar | Board visible and unblocked. Distressed token ringed. Bar in the Advance row. Disabled Advance with pause icon. Party cards with lean marks. One cost line. Both buttons with arrows and costs. Guard underline filling. Both sizes with the share table values |
| S2 Leans on Echo cards | Cards at slight and strong lean, toward and away. Posture tilt and chevrons. No hue difference. Greyscale view passes |
| S3 Bond line | Tier strip: light, steady, deep, rival gap, cut, nick, dashed. Beside it the rope art, to show the difference at the same scale. A strip at 28 px width and in greyscale |
| S4 Waiting arch | Glyph, breath loop, static ring (reduced). On parchment and on the dark band. Beside the six live glyphs |
| S5 Benched Echo | Benched, dead (combat dim) and disabled side by side, in colour and greyscale. Card, party row and Resolve row |
| S6 Rescue, abandon, turn-back beats | Frame strips and a playable timeline. Line grows or thins, nick appears, card drops, party steps back. Reduced-motion end states |
| S7 Rescue cost | Pack readout before and after, "-N" chip, pause icon on Advance for the tending Advance, damage tick on the Echo. Case with a poor pack (smaller or zero chip, rescue still allowed, D-20) |
| S8 Forced early leave | Resolve card with the soft-defeat strip, all Echoes benched in a row, compromised Thread segment mark, packs settled line. Not clear, not death |
| S9 Party screen bond rows | Rows for pairs that met. A row for an unmet pair is absent (D-22). Tier name, line, nick, benched seat. Both sizes |
| S10 Resolve card reason line | One reason line for floor reached and for cap reached with their flat-bar marks. Ledger +/- affordance as in the accepted objectives mockup |
| S11 Undecided options, labelled "OPTION, Jeff accepts or cuts" | (a) Rite preview with dashed bond lines. (b) Sanctum spacing of an abandoned pair: A with spacing, B without. (c) Crossing glow: pulse and static ring. Each with Accept and Cut notes |
| S12 Sizes and contrast | Table of shares at 720 and 1080 with floor and cap. Measured contrast for every pair in 1.2 |

Approval note after Jeff's pass: a `docs/visual-plans`-style `bond-rescue-approval.md`, like the `combat-*-approval.md` notes (the file layout of plan P2). Only Jeff writes the lock sentence.

---

## 4. Conflicts with existing art and docs (FINDINGS, not fixed)

| # | Finding | Where | Effect |
|---|---|---|---|
| 1 | `docs/Living_Grove_Design_System.md` says "Gold border on warm panel 4.8:1 AA". My computation is 1.72:1 (#D4AF37 on #F5E6D3). It also says "Warm tan on warm panel 5.2:1". I get 3.67:1 on #F3E7D3. Both rows are wrong | `Living_Grove_Design_System.md` "Contrast Ratios" | A gold edge on parchment is decoration only. It cannot be the only edge of a meaningful control. This look uses ink or deep ink lines on parchment |
| 2 | `docs/art-direction.md` Screen-Level UI Invariant 2: "Destructive actions need confirmation". "Keep going" (abandon) benches an Echo and thins a bond, and D-07 says no blocking modal | `art-direction.md` | The look replaces the confirm step with a 0.30 s input guard, fixed order, and a visible cost on both buttons. Needs Jeff to accept the exception (see OPEN) |
| 3 | Art direction says custom graphics use `_draw()`, not Texture2D, where palette-driven rendering is needed | `art-direction.md` "Component Conventions" | Bond line, nick, cut, chevrons, ring, cost icons: build with `_draw()`. Only the seat badge and the hand mark are image art |
| 4 | The arch glyph has no cream halo and a heavier outline than the six live glyphs (v3 README) | `assets/ui/stage_stop_glyphs/stop_held_up.png` | On the dark band it does not lift. The waiting ring and the parchment chip fix this. No redraw (D-11) |
| 5 | The Thread rope is virtue-hued, thick and physical. Any hue or twist in the bond line will make the two read as one family | `assets/ui/thread/` | Guard rails in 1.6 |
| 6 | The combat dead state is "dim the circle" (ACTION-24). A benched dim would read as dead | `combat-visual-inventory.md` ACTION-24 | Benched stays full alpha with a seat cue (1.7) |
| 7 | Gold is the "hero" button colour in the Living Grove. A gold fill on "Go back" would steer the choice | `Living_Grove_Design_System.md` Primary Button | See OPEN rank 3 |
| 8 | The theme has no bond, bench or choice-bar style. `RealmModalPrimaryButton`, `RealmModalSecondaryButton`, `RealmContactOptionButton` exist | `LivingTreeSystem.tres` | One new StyleBox proposed (Item 7) |
| 9 | v3 uses Georgia serif on the mockup page. The game uses the theme fonts | v3 `index.html` | The mockup is a placeholder. Fonts follow the theme in the build |
| 10 | The code tier names (`TIER_NAMES` in `SocialGraphService`) run Nemesis to Kindred. D-16 deletes that service. The tier names move to `BondService` | `core/sanctum/SocialGraphService.gd` | The mockup uses the same eleven names. Mechanics-developer keeps them |

---

## OPEN — questions and assumptions
ASSUMED: The five friend tiers map to three line weights (light: Familiar and Friendly; steady: Trusted and Bonded; deep: Kindred) | WHY: Plan Art item 1 says "three tier thicknesses"; the code has five cuts (10, 30, 50, 70, 90) | WRONG IF: Jeff wants five distinct weights, or a different grouping. Then the weight table and tick rule change. Small rework.
ASSUMED: Rival and negative bonds draw a gap mark and no bond line | WHY: The plan lists tiers and "cut with notch" only for friend bonds; a line implies closeness | WRONG IF: Jeff wants rivals to show a line too (for example a thin barbed line). Then item 1 gains a variant.
ASSUMED: Both choices show their cost (rescue: coin, pause, spark; abandon: seat icon, thinner bond) | WHY: D-18 and D-26 define costs for both; hiding one would bias the choice | WRONG IF: Jeff wants the abandon cost hidden until it happens. Then the bar shows only the rescue cost.
ASSUMED: Under reduced motion the "-N" chip stays until the next Advance | WHY: A fade needs motion; staying keeps the fact readable | WRONG IF: Jeff wants a timed disappear. Then a 2 s cut is used.
ASSUMED: Player-facing words used here ("Waiting", "Sitting out", "Go back", "Keep going", "Rest here a moment", "The party pulled back") are WORKING LABELS only | WHY: ANSWERS #89, Jeff owns copy. "Go back" and "Keep going" are quoted in D-09 and D-21 | WRONG IF: Jeff rejects any label. The mockup swaps the text, the look stays.
ASSUMED: The size shares in 1.4 are starting values for the mockup | WHY: Root `AGENTS.md` demands a share, a floor and a cap; no profile exists yet for this bar | WRONG IF: The mockup review shows a block too big or small. Then change the share, not the layout.
ASSUMED: The arch breath (1.6 s) is the only looping motion | WHY: Reverent tone; the choice waits for the player (D-13) | WRONG IF: Jeff wants more life on the cards while waiting.

BLOCKED (ranked by effect):

1. BLOCKED: Does Jeff accept an exception to art-direction invariant 2 ("Destructive actions need confirmation") for "Keep going"? | CHECKED: `docs/art-direction.md` Screen-Level UI Invariants; D-07 (no blocking modal); plan D2 (0.30 s input guard, fixed order). The repo does not say whether the guard replaces the confirm. | NEED: Jeff's yes or no. RECOMMENDED: Yes, accept. Reason: a confirm step is a modal in disguise and D-07 forbids it. The abandon is not permanent loss: the Echo is benched for the path only (D-26, D-41) and is alive. Replace the confirm with three things: the 0.30 s guard, a fixed button order, and the abandon cost shown on the button. If Jeff says no, the alternative is a second press on the same button inside the bar (the label changes to "Sure?" for 2 s). That is still non-modal but slower. Full picture: with the exception, the choice is fast and the board stays readable. Without it, the abandon needs two presses and the bar needs one more state in the mockup (S1).

2. BLOCKED: Where does initial keyboard focus land when the bar opens? | CHECKED: plan D2 ("focus and keyboard"), `AGENTS.md` UI rules, D-07. No decision exists. | NEED: Jeff. RECOMMENDED: Focus lands on no button during the 0.30 s guard. After the guard, focus lands on "Go back". Reason: it is the reversible, willing-party-safe act, and a stray Enter press then does not bench an Echo. Full picture: focusing "Keep going" first would make the harmful act the default. Focusing neither forces a deliberate move. If Jeff prefers neutral, use "focus stays on the Advance button, disabled, so the first arrow key picks a side".

3. BLOCKED: Do the two buttons carry equal visual weight, or does "Go back" get the gold primary fill? | CHECKED: `Living_Grove_Design_System.md` (gold is the hero button), `LivingTreeSystem.tres` (`RealmModalPrimaryButton`, `RealmModalSecondaryButton`), D-07, D-21 (the Keeper is obeyed on rescue). | NEED: Jeff. RECOMMENDED: Equal weight. Use the secondary style for both, with a gold focus ring only. Reason: the design says the choice is the Keeper's; a gold fill nudges toward rescue and makes abandon look like a mistake, which cuts the cost of the abandon story. Full picture: if Jeff wants rescue favoured, use the primary style for "Go back" and keep the arrows and costs on both. The cost to the look is small; the cost to the drama is that abandon stops feeling like a real option.

4. BLOCKED: Is a Sankofa mark wanted on "Go back" (the rescue)? | CHECKED: `art-direction.md` Adinkra rules (Sankofa fits "story recovery" and "looking back to move forward"); D-11 (no new glyph for the stop). | NEED: Jeff. RECOMMENDED: No. Use the plain left arrow only. Reason: the stop mark must stay one arch (D-11), and Sankofa means returning for what was left behind, which also fits a later "recover an abandoned Echo" row (D-26). Keep the mark in reserve for that meaning. Full picture: using it now on a button spends the meaning. Using it later on the recovery step makes it a strong payoff.

5. BLOCKED: Does Jeff accept the five-to-three tier grouping for line weights (see the first ASSUMED)? | CHECKED: `SocialGraphService.TIER_NAMES`, p1-numbers tier cuts (A1), plan Art item 1. | NEED: Jeff's yes, or the grouping he wants. RECOMMENDED: Accept three weights. Reason: five weights at 2 to 8 px cannot be told apart at 28 px and in greyscale; tick count plus the tier name carry the rest. Full picture: five weights would fail the colour-blind rule at the small size, and the party row already prints the tier name.

6. BLOCKED: Should "Sitting out" and the seat badge also show on the board token in the next fight? | CHECKED: D-36 (card, party screen, Resolve card), D-41 (the benched Echo is skipped in combat spawn). No board token exists for a skipped Echo. | NEED: Jeff. RECOMMENDED: No, the Echo is absent from the board, so there is no token. The Echo card list on the combat entry shows the seat badge only. Full picture: showing a ghost token would break the combat board rule that a token is a unit in the fight.
