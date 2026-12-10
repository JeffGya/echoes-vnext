# V2-STAGE-010 mockup v3 (round 3): real art

Status: round 3. Gate 2 (art) is open. This is a MOCKUP only. No game file is changed.
Every player line is a WORKING LABEL, AGENT-WRITTEN, not approved. v1 and v2 were deleted at story close (2026-12-10); they stay in git history.
Only the ART changed from v2.1. All states, controls, timings and texts of v2.1 stay (the v2 README was deleted at story close; see git history).

## Open it

Open `index.html` in a browser. No server and no network are needed. All PNGs of `art/` are embedded in `index.html`.
URL hash example: `index.html#s=S3&type=burning&t=0.5&cue=plain&floor=base&bind=stay`. Add `&shot=1` to hide the strip. Add `&test=1` for the test mode.

## What changed from v2.1

| Item | v2.1 | v3 |
|---|---|---|
| Floor | One old path tile (atlas 2x2 of 128x96) | Base tile and 3 variations, 128x99.5 on the board. Chosen per cell by a fixed integer hash of (col,row). Visual only. No RNG draw. New control "Floor: base only / with variations". |
| Known hazard tiles | Flat SVG placeholders | Real tiles: ground-that-gives-way-v2 (unstable), palm-root-trap (binding), charred-ground-concept-a-v2 (burning). 128x97 on the board. |
| Hidden hazards | Plain path tile | Plain floor tile (any variation). Same as before. |
| Cue, unstable | Flat SVG | Fault-flash overlay (real art). Fades and scales in 0.88 to 1.0 over 0.15 s, holds to 0.40 s, fades out by 0.82 s. |
| Cue, burning | Flat SVG | Two crackle overlays alternate every 0.082 s with an alpha pulse, 0.82 s. The chosen style shows first at full alpha. The other style shows at 70 percent. |
| Cue, binding | Flat SVG | The whole tile crossfades to palm-root-trap-tightened-frame in 0.18 s. It holds to 0.50 s. Then it settles back by 0.82 s. New control "Binding cue ends: settles back / stays tightened". |
| Cue style | none | New control "Cue overlay style: gouache / plain" for unstable and burning. Default gouache. |
| Reduced motion | Resolved state | Same. No cue. With "stays tightened" the resolved binding tile stays tightened. |
| Arch | Flat gold placeholder | Real sign art (`glyph_held_up_arch.png`), 256x256, shown at both glyph tokens. S4 has a comparison strip against the six live glyphs. |
| S8 | Placeholder tiles, 4 columns | Real tiles, 7 columns (floor base, 3 variations, 3 hazards), at 96 px and 28 px, 4 modes. Measured lightness, pass or fail, pair table. |
| Cue sheet (S3, S11) | Peak frames | Frame-by-frame filmstrip of all three cues, and both overlay styles side by side. |
| Captions | "Hazard art is PLACEHOLDER" | Removed for tiles, cues and arch. The review tick stays. |
| Test mode | 13 checks | 12 old checks plus: floor hash, cue curves, all 13 images load with right size, tile alignment, no external request. |

Review tick: its hidden-hazard preview now draws the real hazard art at 55 percent with a magenta dashed diamond. It is a design tool. Not in the game.
When a hazard tile fades in, the floor tile under it fades out (a crossfade). The floor is 2.5 px taller than a hazard tile, so it must not stay under it.

## Processing log (per image)

Originals are read only, in `docs/concept_art/hazards/` of the main checkout. Tools: Node scripts in the scratchpad (own PNG decode, area-average resample with premultiplied alpha, flood-fill key). No redraw, repaint, trace or pixel replacement (D-14). Output size is 2x the game size.

| Output in `art/` | Source | Steps |
|---|---|---|
| `floor_base.png` | `base-tiles-gouache/base-tile-gouache.png` 1024x796 RGBA | Already transparent. Scale 0.25 to 256x199. |
| `floor_var1.png`, `floor_var2.png`, `floor_var3.png` | `base-tile-variation-1/2/3-gouache.png` 1024x796 | Same. Scale 0.25 to 256x199. |
| `hz_unstable.png` | `aligned-tiles/ground-that-gives-way-v2.png` 1536x1024 | The file had alpha but was opaque. Background is flat (31,58,68). Flood fill from the border, tolerance 6: 1,144,359 px removed. 5 edge pixels softened. Crop x304 y159, 927x704 (the slab box). Scale to 256x194. |
| `hz_binding.png` | `aligned-tiles/palm-root-trap.png` | Same steps. 0 edge pixels softened. |
| `hz_burning.png` | `aligned-tiles/charred-ground-concept-a-v2.png` | Same steps. 0 edge pixels softened. |
| `hz_binding_tight.png` | `aligned-tiles/cues/palm-root-trap-tightened-frame.png` | Same steps. |
| `cue_unstable_gouache.png`, `cue_unstable_plain.png` | `cues/ground-gives-way-impact-cue-fitted-gouache-overlay.png`, `...-fitted-overlay.png` | Already transparent. No keying. Same crop and same scale as the tile (x304 y159, 927x704 to 256x194), so they stay aligned. Overlay content spans x314..1220, y164..627, all inside the crop. |
| `cue_burning_gouache.png`, `cue_burning_plain.png` | `cues/ground-heat-flare-impact-cue-crackling-gouache-overlay.png`, `...-crackling-overlay.png` | Same as above. |
| `glyph_held_up_arch.png` | `held-back-at-gate-sign.png` 1024x1024 RGB | Paper colour (245,226,197) from the border. Flood fill key, tolerance 22, soft edge to 70. 797,956 px removed, 978 softened (3 px band, colour un-mixed). Crop to glyph box x251..766, y221..771 (516x551). Scale 0.4537 to 234x250. Centre on 256x256 (offset 11,3). This copies the live glyph rule: the largest side fills about 250 of 256. |

Not done: recolouring. No tile needed it.
All 4 tile files had the same slab box (x304..1230, y159..862 in 1536x1024). They are aligned to each other.

## Alignment measurements (at 128 px game scale, = PNG px / 2)

Measured from the alpha of each output PNG. Test mode repeats it.

| Tile | Image size | Top vertex y | Side vertices y (top of wall) | Wall bottom at the side | Front vertex y (bottom) |
|---|---|---|---|---|---|
| Floor base and 3 variations | 128 x 99.5 | 0 | 33 | 66 | 99.5 |
| Unstable, binding, burning, binding tightened | 128 x 97 | 0 | 33.5 | 63.5 | 97 |
| Offset to base | | 0 | 0.5 | 2.5 | 2.5 |

Result, stated plainly:
- The top face lines up. Width is equal. Top vertex offset 0. Side vertex offset 0.5 px. This passes the 2 px rule.
- The slab is thinner on the hazard tiles. The bottom edge is 2.5 px higher than on the floor tile. This FAILS the 2 px rule for the slab bottom. Test mode shows 4 FAIL lines for this (one per hazard tile file). I did not repaint or stretch to fix it. Cause: the hazard tiles are 927x704 (ratio 0.759). The floor tile is 1024x796 (ratio 0.777).
- Effect on screen: small. Tiles in front cover most of the wall. It shows only at the edge of the field.
- Concern for the build plan: D-14 and U1 say "scaling to 128x96". The real floor is 128x99.5 and the hazard tiles are 128x97. The atlas cells in U1 need new sizes.
- The cue overlays carry a faint cream line round the tile diamond. It sits about 10 px (at 1536 scale) inside the slab edge. It is in the art. I left it.

## Colour-blind numbers (measured in the page, top-face diamond only)

L* = CIE lightness of the mean luminance (0 to 100). Gap = tile L* minus floor base L*. D and B = share (percent) of top-face pixels more than 15 L* darker (D) or lighter (B) than the floor base mean. Margin = (D+B) minus the highest (D+B) of the 3 floor variations.
Filters: Machado matrices in sRGB (close simulation, not clinical).

Rule used (my proxy, see Questions): a tile "reads" if |gap| is 8 or more, OR the margin is 10 points or more. A pair of hazards is "told apart" if the mean L* differs by 5, or the dark share or light share differs by 10 points.

96 px wide:

| Mode | Floor base L* | Unstable L* (gap) D/B | Binding L* (gap) D/B | Burning L* (gap) D/B |
|---|---|---|---|---|
| Normal | 43.7 | 43.2 (-0.5) 12/4 | 45.7 (+2.0) 14/18 | 34.2 (-9.5) 63/4 |
| Greyscale | 38.1 | 37.8 (-0.4) 12/5 | 41.8 (+3.7) 14/20 | 31.6 (-6.6) 61/7 |
| Deuteranopia | 41.8 | 41.4 (-0.4) 12/5 | 45.1 (+3.3) 15/20 | 33.8 (-8.0) 62/6 |
| Protanopia | 33.7 | 33.6 (-0.1) 11/5 | 38.7 (+4.9) 12/21 | 29.1 (-4.6) 56/8 |

28 px wide:

| Mode | Floor base L* | Unstable L* (gap) D/B | Binding L* (gap) D/B | Burning L* (gap) D/B |
|---|---|---|---|---|
| Normal | 43.6 | 42.7 (-1.0) 11/3 | 45.5 (+1.8) 14/18 | 34.7 (-8.9) 61/3 |
| Greyscale | 38.0 | 37.2 (-0.9) 11/4 | 41.6 (+3.6) 14/19 | 32.1 (-6.0) 60/8 |
| Deuteranopia | 41.7 | 40.8 (-0.9) 11/4 | 44.9 (+3.2) 14/19 | 34.3 (-7.4) 60/5 |
| Protanopia | 33.6 | 33.0 (-0.6) 11/4 | 38.5 (+4.8) 10/19 | 29.6 (-4.0) 57/9 |

Floor variations stay within +/-1 L* of the base. Their dark share is 0 to 10, light share 0 to 2.

Verdict (same at 96 px and 28 px, in all 4 modes):

| Tile | Reads against the floor? | Why |
|---|---|---|
| Burning | PASS | Dark top. Margin 54 to 59 points. Gap up to 9.5 L*. In greyscale, deuteranopia and protanopia the mean gap alone is under 8, but the dark patch is large. |
| Binding | PASS | Light cords. Light share 18 to 21 percent against 0 to 2 for the floor. Margin 21 to 26. Mean gap only +1.8 to +4.9. |
| Unstable | FAIL (SUPERSEDED: Jeff accepted it, D-32) | Mean gap under 1.1 L* in every mode. Margin 3 to 8 (needs 10). It reads only by one dark crack and a step. Floor variations 2 and 3 have cracks too, so they look like it. |

Eye check (I read the screenshots): at 96 px unstable shows as a raised plate with a dark fault line. It is visible but quiet. At 28 px it is a dark line across the tile, close to floor variation 2. I judge it the weakest tile. It is not a safe read in protanopia at 28 px.

Are unstable, binding and burning told apart from each other? Yes in every mode, at 96 px and at 28 px (all pair tests PASS). They differ by kind of mark: burning is a large dark patch (D about 46 to 51 points above the others), binding has light cords (B about 10 to 16 points above unstable), unstable is a thin dark line. Smallest margins: unstable vs binding at 28 px in normal, light share 15 vs 3 (12 points), and unstable vs burning in protanopia (mean 3.4, dark share 46 points). The dark-patch vs cords vs line difference is carried by shape. No red-green hue is needed. The red base colour of all tiles turns olive-brown in deuteranopia and protanopia; shape and lightness still carry type.

Floor finding: the floor is busy. Every base tile carries dark cracks. Variation 2 has one long bold crack. This competes with the unstable fault line.

## Arch against the six live glyphs

Measured on the 256x256 files:
- Gold fill: arch (230,164,23). Live six 220 to 227, 152 to 155, 14 to 32. Matches. The arch is slightly lighter and yellower.
- Dark outline: arch (77,34,5). Live six about (70,33,9). Matches.
- Gouache texture: matches.
- Differs: the six have a cream halo round the outline (about 246,231,212). The arch has none (I removed the paper; the halo in the six is part of their art).
- Differs: the arch outline is heavier. Dark pixels are 33 percent of its canvas. For the six it is 10 to 21 percent.
- Verdict: same family, gold, brown, gouache. It does not clash. It reads a bit heavier and flatter, and it has no halo. On parchment (party card, why card) it looks right. On the dark band it has no halo to lift it. The S4 sheet shows the strip at 96 px on both backgrounds and at 32 px.

## Gate 2 checklist for Jeff

| Asset | Readable | Matches base tile | Greyscale | Deuteranopia | Protanopia | Open concern |
|---|---|---|---|---|---|---|
| Floor base + 3 variations | Yes | Same set | n/a | n/a | n/a | Busy. Variation 2 has a long crack like the unstable fault. Equal use (25 percent each) in this mock (SUPERSEDED: weights are 55 / 15 / 15 / 15, D-36, D-40; variation 2 is replaced by `base-tile-variation-2-continuous-top.png`). |
| Unstable tile | Weak (accepted, D-32) | Top face aligned. Slab 2.5 px thinner | FAIL proxy (SUPERSEDED by D-32) | FAIL proxy (SUPERSEDED by D-32) | FAIL proxy (SUPERSEDED by D-32) | Reads by one dark line. Needs a stronger tone change, or a calmer floor. |
| Binding tile | Yes | Top face aligned. Slab 2.5 px thinner | PASS | PASS | PASS | Light cords carry it. |
| Burning tile | Yes | Top face aligned. Slab 2.5 px thinner | PASS | PASS | PASS | Strongest tile. |
| Binding tightened frame | Yes | Same box | n/a | n/a | n/a | Top-face L* drops about 6 points when tight (45.9 to 39.7, normal). Reads as a tile change, not an overlay. |
| Unstable cue overlays | Quiet | Same box | n/a | n/a | n/a | Thin cream line on red. Gouache and plain look almost the same. |
| Burning cue overlays | Yes | Same box | n/a | n/a | n/a | Orange branches on a dark patch. Two styles differ in line weight. |
| Arch | Yes | n/a | n/a | n/a | n/a | No halo. Heavier outline. |

Cue timing is in the page (time slider, 0.25x). The motion is only checked in still frames. See "What was tested".

## Questions for Jeff

1. Cue overlay style, gouache or plain? Default is gouache because the base tiles are gouache. For unstable the two look almost the same. For burning the plain one has thinner lines.
2. Burning flicker: I alternate the two overlay files. The style toggle decides which one is brighter. Is that what you want, or one style only?
3. Binding cue end: settles back (default) or stays tightened for the hold?
4. Unstable fails my proxy. Do you accept it, or ask for a stronger version? D-14 says a failing tile is regenerated.
5. Floor variation weights: equal (25 percent each) in this mock (SUPERSEDED: Jeff decided 55 / 15 / 15 / 15, D-36, D-40). Should the base tile be more common?
6. Arch: accept the missing halo and the heavier outline, or ask for a regenerated sign?
7. Slab thickness: hazard tiles are 2.5 px thinner at 128 px. Accept, or regenerate to match?

## What was tested

- Test mode (`#test=1&shot=1`) in headless Firefox 161: 32 checks. 28 PASS, 4 FAIL. The 4 FAIL are the measured slab-bottom offsets (2.5 px, one per hazard tile file). They are real, not a script fault. All other PASS: the 13 v2.1 checks, floor hash uses all 4 tiles, cue curves, 13 images load, sizes, top-face alignment, no external request, no page error.
- Screenshots of S1 to S11 at 1280x720 and 1920x1080 (still frames at 2.4 s). Cue frames of S3 for unstable, binding, burning (gouache and plain). Full-page captures of S3, S4, S7, S8. I read S1, S2, S3 cues, S4, S6, S7, S8, S10, S11 and the S4, S3, S8 sheets. I fixed one defect: the "Normal" row of the S8 sheet showed the page filter. I read the S5, S9 and S1080 shots of other states only by size and build. No error showed.
- Not tested: animation at real speed. Real touch. Chrome and Safari. Keyboard and gamepad.

## Gate 2 decisions (2026-12-06)

Jeff answered the questions above. The statements above stay as the v3 record; where Jeff decided otherwise they are marked SUPERSEDED.

- Unstable tile: accepted (D-32). The "FAIL" proxy result above is superseded. A calmer floor variation 2 is now received: `docs/concept_art/hazards/base-tiles-gouache/base-tile-variation-2-continuous-top.png` (1422x1106; one continuous top face with short edge cracks). Jeff passed Gate 2 (D-46). The two tiny dark rim marks (top right and left edge) are checked at game size in U1. The old `base-tile-variation-2-gouache.png` is superseded and kept.
- Floor weights: 55 / 15 / 15 / 15 (D-36, D-40). The "equal 25 percent" statements above are superseded.
- Cues: gouache (D-33). Burning alternates the two overlays (D-34). Binding stays tightened and shows after the cue (D-35, D-41).
- Arch: accepted as generated (D-37).
- Anchor: by the top face (D-38).
