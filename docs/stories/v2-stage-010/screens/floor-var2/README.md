# Floor var 2 regenerated (replaces U1 var 2 art)

Subtask label: **floor var 2 regenerated (replaces U1 var 2 art)**.

Source: `docs/concept_art/hazards/base-tiles-gouache/base-tile-variation-2-continuous-top.png` (main checkout).
Processing (D-14): background key by flood fill from the border, crop to the slab box (928x696), one area-average scale to 128x100. No redraw, no repaint, no recolour.

**The art is stretched 4.2 percent vertically (0.750 to 0.781) by Jeff's decision. D-14 allows scaling.** The base tile was stretched 0.5 percent.

| Row measure (cell 128x100) | base | var 1 | var 3 | var 2 old | var 2 new |
|---|---|---|---|---|---|
| top vertex row | 0 | 0 | 0 | 0 | 0 |
| side vertex row | 33 | 33 | 33 | 36 | 33 |
| wall bottom at side | 66 | 66 | 66 | 62 | 66 |
| wall height at side | 33 | 33 | 33 | 26 | 33 |
| last opaque row | 99 | 99 | 99 | 98 | 99 |

| Picture | What to look at |
|---|---|
| `floor_base_left_var2_right_zoom4x.png` | One base cell (left) beside one var 2 cell (right), 4x, nearest. Same top vertex, same diamond, same wall height. Var 2 has a clean top face with two small rim marks (top vertex, left vertex). |
| `stage_floor_var2_only_1920x1080.png`, `_1280x720.png` | Whole board is var 2 (tile set copy, no-repeat flag off). Check seams between var 2 tiles. |
| `stage_floor_var2_mixed_1920x1080.png`, `_1280x720.png` | Var 2 and base mixed 50/50 (no-repeat flag off). Check for a step where var 2 meets base. |
| `stage_hazards_known_1920x1080.png`, `_1280x720.png` | The normal board with the real probabilities (55/15/15/15). |

The "only" and "mixed" pictures come from temporary fixtures in `scripts/screenshot.gd`. The `.tres` is not changed.
