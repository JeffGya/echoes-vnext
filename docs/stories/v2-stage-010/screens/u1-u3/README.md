# Screenshots for U1 to U3 (V2-STAGE-010)

Made 2026-12-09 with `scripts/screenshot.gd` (real Godot render, real scenes, hand-built snapshots).
Commit state: U1 `3cadc422`, U2 `bf9ad725`, U3 `d6ebced0`.

## Which subtask shows in which picture

| Picture | What to look at | Subtask |
|---|---|---|
| `stage_hazards_known_1920x1080.png` and `_1280x720.png` | The four hazard tiles: unstable (ground that gives way), binding relaxed, binding tightened, burning | U1 (art and atlas), U3 (known hazards drawn) |
| same pictures | The floor shows several variations (about 55% base, 15% each other variation) | U1 (floor atlas and weights), U3 (hash picks the variation) |
| same pictures | The binding tile with `triggered` true is the tightened frame. The one with `triggered` false is relaxed | U3 |
| same pictures | The bridge cells next to hazards show no bridge tint on the hazard cell | U3 (bridge skip) |
| same pictures | New tile size and the taller side faces, same tile set as combat | U2 (shared `BoardTileSet.tres`) |
| `stage_hazards_known_1920x1080_zoom2x_hazard_cells.png` | 2x crop of the hazard cells. A crop and a scale only. No redraw | U1, U3 |
| `stage_hazards_hidden_control_1280x720.png` | Same board. The hazards exist only in `hidden_hazards`. The board must look like plain floor. No tile may show a hazard | U3 (hidden hazards never drawn) |
| `combat_board_new_floor_1920x1080.png` and `_1280x720.png` | The combat board on the shared tile set. Only the base floor tile is painted | U2 only. Combat is not part of this story |

## Not covered here
- Cues, beat playback and motion: U4. They get a video later.
- Why card, glyph arch, copy: U5.
- Emotion feedback: U6.
- Colour-blind and greyscale evidence: U9.
- Judge colour yourself. The builder did not judge colour by eye.
