# Thread art package: complete image prompts (V2-WEAVE-003)

Status: PROPOSAL for Jeff. Nothing here is approved. Written 2026-12-03.
Method: attach the named source image, paste ONE prompt, check the result with the checklist, then go on.
Language: STE for this document. The prompts are written for an image tool, in plain sentences.

## Why these pieces

The shader adds the colour. So every piece here is a NEUTRAL GREYSCALE VALUE MASTER on a flat magenta
background. We cut the magenta out after the export. Pieces: 9 ball masters, 2 bubble pieces,
1 tassel, 1 tie mark. Marks per virtue come later, only if the 32 px test passes.

## Rules that hold for every piece

1. Every file to attach is in `docs/concept_art/threads/prompt-sources/`. The file name starts with the piece number, for example `piece-01_USE-THIS_loose_clean.webp`. The approved originals stay unchanged in `docs/concept_art/threads/`.
2. Flat pure magenta (#FF00FF) background. No shadow, glow or gradient. Hard clean edge.
3. Greyscale only. No colour at all. Outline darkest. Full value range.
4. Same canvas size, same centre and same object size as the source image. Do not crop or zoom.
5. One change set per prompt. If the tool changes anything else, say so in the next prompt:
   "Edit the attached result. Make exactly one change: restore <the thing> exactly as in the source image."
6. Export lossless (PNG, or lossless WebP). Name: `thread_<piece>_<state>_<tier>_master_v01`.
7. Save in `docs/concept_art/threads/masters/` (new folder). Do not overwrite the approved Acceptance images.

## Judge checklist (use it for every result)

- [ ] Silhouette: same shape and same position as the source image.
- [ ] Greyscale: no colour tint anywhere (zoom to the edge: no cream or magenta halo inside the object).
- [ ] Background: one flat magenta, no soft edge.
- [ ] Values: outline near-black, highlights near-white, three clear grey steps between.
- [ ] 32 px test: shrink to 32 px. The state and the tier are still clear (knot, cut, loose loop, sag).
- [ ] Greyscale test: the object still reads without any colour (it is already grey, so check the values).

## Order

Do Piece 1 (Loose clean) first. Send it to Claude. Claude checks it and the next pieces follow the same way.

## Part A: Ball masters (9 pieces)

### Piece 1: ball master, Loose, clean

Attach this file: `docs/concept_art/threads/prompt-sources/piece-01_USE-THIS_loose_clean.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is loose and the tier is clean (no knot, no cut): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

### Piece 2: ball master, Loose, compromised

Attach this file: `docs/concept_art/threads/prompt-sources/piece-02_USE-THIS_loose_compromised.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is loose and the tier is compromised (the knot stays): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

### Piece 3: ball master, Loose, broken

Attach this file: `docs/concept_art/threads/prompt-sources/piece-03_USE-THIS_loose_broken.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is loose and the tier is broken (the cut gap stays): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

### Piece 4: ball master, Ready, clean

Attach this file: `docs/concept_art/threads/prompt-sources/piece-04_USE-THIS_ready_clean.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. The attached image shows the ball of thread inside a glass bubble. Remove the bubble completely: its glass, its rim, its dark hole and its string. Keep only the ball of thread, in exactly the same position and size as in the attached image. Where the bubble covered a part of the ball, show the ball as if there were no bubble. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is ready and the tier is clean (no knot, no cut): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

### Piece 5: ball master, Ready, compromised

Attach this file: `docs/concept_art/threads/prompt-sources/piece-05_USE-THIS_ready_compromised.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. The attached image shows the ball of thread inside a glass bubble. Remove the bubble completely: its glass, its rim, its dark hole and its string. Keep only the ball of thread, in exactly the same position and size as in the attached image. Where the bubble covered a part of the ball, show the ball as if there were no bubble. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is ready and the tier is compromised (the knot stays): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

### Piece 6: ball master, Ready, broken

Attach this file: `docs/concept_art/threads/prompt-sources/piece-06_USE-THIS_ready_broken.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. The attached image shows the ball of thread inside a glass bubble. Remove the bubble completely: its glass, its rim, its dark hole and its string. Keep only the ball of thread, in exactly the same position and size as in the attached image. Where the bubble covered a part of the ball, show the ball as if there were no bubble. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is ready and the tier is broken (the cut gap stays): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

### Piece 7: ball master, Coming undone, clean

Attach this file: `docs/concept_art/threads/prompt-sources/piece-07_USE-THIS_undone_clean.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is coming undone and the tier is clean (no knot, no cut): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

### Piece 8: ball master, Coming undone, compromised

Attach this file: `docs/concept_art/threads/prompt-sources/piece-08_USE-THIS_undone_compromised.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is coming undone and the tier is compromised (the knot stays): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

### Piece 9: ball master, Coming undone, broken

Attach this file: `docs/concept_art/threads/prompt-sources/piece-09_USE-THIS_undone_broken.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The state is coming undone and the tier is broken (the cut gap stays): keep exactly that look. Keep the shape, the details, the position, the size and the canvas exactly as they are in the attached image. Do not add, remove or redraw any other part.
```

## Part B: Bubble pieces (2 pieces)

The bubble must be separate from the ball, so the bubble can turn with the rope and the ball can stay upright.

### Piece 10: empty bubble master (also the empty slot)

Attach this file: `docs/concept_art/threads/prompt-sources/piece-10_USE-THIS_empty_slot.webp`

```text
Edit the attached image. Make exactly these changes and nothing else. Turn the bubble 90 degrees, so its long axis is vertical and the dark hole for the string is at the top. Keep the bubble the same size and the same style (glass oval with a rim, styled after Ghanaian beads). Replace the whole background with one flat, pure magenta colour (#FF00FF). The magenta has no shadow, no glow, no gradient, no texture and no soft edge. The edge of the object is hard and clean. Convert the object to a neutral greyscale value master. Use no colour at all: only grey values from near-black to near-white. Make the outline the darkest value (near-black). Make the shadows dark grey, the body mid grey and the highlights near-white. Use the full value range, so the darkest and the lightest parts are clearly different. The inside of the bubble stays empty and shows the flat magenta through the glass. Keep the position of the bubble in the middle of the canvas. Do not add a ball, a string or any other part.
```

### Piece 11: bubble glass highlight layer (the front layer)

Attach this file: the result of Piece 10 (your own export, from `masters/`).

```text
Edit the attached image. Make exactly this change. Keep only the glass highlights and the light edge of the bubble: the bright reflections on the glass and the light rim. Remove the dark rim, the dark hole and the body of the bubble. Paint the remaining highlights in near-white on the flat pure magenta background (#FF00FF). The highlights keep exactly the same position and size as in the attached image. Use no colour, no shadow and no glow. The edge of every highlight is hard and clean.
```

If the tool cannot make a clean highlight layer, skip Piece 11. Claude draws the highlight in code instead.

## Part C: Tassel and tie mark (2 pieces)

These two have no source image. Use the Loose clean ball as a style reference only.

### Piece 12: tassel (the bottom end of the rope)

Style reference file: `docs/concept_art/threads/prompt-sources/piece-12_STYLE-REFERENCE_loose_clean.webp`

```text
Create a new object in the same hand-drawn style as the attached image: the same dark brown outline, the same soft painted shading and the same warm hand-spun cotton thread look. The object is a small tassel that hangs from a short knot at the top. The top is a tight wrapped knot of thread. Below the knot, 7 to 9 loose strands of the same thread fall straight down and fan out a little at the ends. The tassel is vertical and symmetrical. Its total width is about the same as the width of the ball of thread in the attached image. Its total height is about 2.5 times its width. Convert it to a neutral greyscale value master: no colour, outline near-black, shadows dark grey, body mid grey, highlights near-white. Place it in the middle of a square canvas of the same size as the attached image. Use one flat pure magenta background (#FF00FF) with no shadow, no glow and no gradient. The edge is hard and clean. Do not add a string, a ball or any text.
```

### Piece 13: tie mark for bare balls

Style reference file: `docs/concept_art/threads/prompt-sources/piece-13_STYLE-REFERENCE_loose_clean.webp`

```text
Create a new object in the same hand-drawn style as the attached image: the same dark brown outline and the same warm hand-spun thread look. The object is a short wrap of thread, a small lashing, as if a rope is tied around a rope: a short horizontal band of about 4 turns of thread with a tiny knot in the middle. It is about as wide as half of the ball of thread in the attached image and about one eighth as high as it is wide. Convert it to a neutral greyscale value master: no colour, outline near-black, body mid grey, highlights near-white. Place it in the middle of a square canvas of the same size as the attached image. Use one flat pure magenta background (#FF00FF) with no shadow, no glow and no gradient. The edge is hard and clean. Do not add a rope, a ball or any text.
```

## After the export (Claude does this)

1. Put the files in `docs/concept_art/threads/masters/`.
2. Claude keys out the magenta, cleans the edge (no halo), checks the canvas, centre and size match across states, and checks the value range.
3. Claude shows you a matrix of all 13 pieces at 32 px and 96 px, in the Round 2 colours, with the colour-vision toggles.
4. You approve each piece, or ask for one more edit. Then the approval record is written.

## Open points

- The Ready ball behind the bubble: the tool must invent the hidden part of the ball. Check Pieces 4 to 6 for a believable ball.
- Piece 12 and Piece 13 are new designs, not edits. Expect more than one try.
- Marks per virtue: not part of this package. They wait for the 32 px test.

## Round 2 fixes for the bubble (Jeff chose version 2, 2026-12-03)

Decisions: use version 2 (the hand-made bead shape). Draw TWO string holes in code (top and bottom).
Add a pale glass tint behind the ball. Claude makes the tint mask in code from the bubble, so no prompt is needed for it.

Files: `docs/concept_art/threads/masters/thread_bubble_empty_slot_master_v02.png` and
`thread_bubble_glass_highlights_master_v02.png`.

### Piece 10b: bubble without the hole

Attach this file: `docs/concept_art/threads/masters/thread_bubble_empty_slot_master_v02.png`

```text
Edit the attached image. Make exactly one change and nothing else. Remove the small dark grey oval at the top of the bubble (the string hole). Where the oval was, show the same flat pure magenta (#FF00FF) as the rest of the inside of the bubble. The dark outline, the light inner rim, the shape, the position, the size and the magenta background stay exactly as they are. Do not add any other mark, hole or shadow.
```

### Piece 11b: glass highlight layer that follows the bubble edge

Attach TWO files: first the result of Piece 10b, second `docs/concept_art/threads/masters/thread_bubble_glass_highlights_master_v02.png`.

```text
Edit the SECOND attached image. Make exactly this one change. The thin white rim line must follow the inner edge of the dark outline of the bubble in the FIRST attached image exactly: the same wobbles and the same curve all the way round, kept at an even distance of about 6 pixels inside the dark outline. Keep the white highlight strokes at the top right and the small white dot at the bottom left in the same position, the same size and the same shape as they are now. Keep the same flat pure magenta (#FF00FF) background. Use no colour, no shadow and no glow. The canvas, the size and the position of the bubble stay the same as in the FIRST attached image.
```

If the tool cannot attach two images, use this single-image prompt. Attach the result of Piece 10b only:

```text
Edit the attached image. Make exactly these changes. Keep only the glass highlights and the light edge of the bubble. Remove the dark outline and the dark body. Paint a thin white rim line that follows the inner edge of the dark outline exactly, at an even distance of about 6 pixels inside it, with the same wobbles all the way round. Add the white highlight strokes at the top right and a small white dot at the bottom left. Paint everything in near-white on the flat pure magenta background (#FF00FF). Use no colour, no shadow and no glow. The canvas, the size and the position of the bubble stay the same.
```

### What Claude does in code (no prompt)

1. Draw two dark string holes, one at the top and one at the bottom of the bubble.
2. Make the glass tint: fill the inside of the bubble from its outline, and tint it pale with a low opacity.
3. Put the layers in this order: tint, bubble outline, ball, highlights, holes.

## Piece 14: rope segment (added 2026-12-03, optional but recommended)

The rope runs through every bead. The code can draw a plain line, but a painted rope matches the painted balls.
The picture is a short straight piece of rope that tiles along the bent rope in the game.

Style reference file: `docs/concept_art/threads/prompt-sources/piece-12_STYLE-REFERENCE_loose_clean.webp`

```text
Create a new object in the same hand-drawn style as the attached image: the same dark brown outline, the same soft painted shading and the same warm hand-spun cotton thread look. The object is one straight, vertical piece of twisted rope, made of 3 strands twisted together, with a clear diagonal twist pattern. The rope is centred horizontally. It runs from the very top edge to the very bottom edge of the canvas, and it is cut straight across at the top and the bottom, so the top and the bottom of the picture continue into each other and can repeat without a visible seam. The twist pattern at the top edge must match the twist pattern at the bottom edge. The rope is about one eighth as wide as the canvas. Convert it to a neutral greyscale value master: no colour, outline near-black, shadows dark grey, body mid grey, highlights near-white. Use a square canvas of the same size as the attached image. Use one flat pure magenta background (#FF00FF) on both sides of the rope, with no shadow, no glow and no gradient. The edge is hard and clean. Do not add a ball, a bead, a knot, a tassel or any text.
```

If the tool cannot make a perfect seam, that is fine. Claude blends the seam in code.
