# V2-STAGE-010: handoff

Written in STE. Last update: 2026-12-09. Branch `claude/v2-stage-010-ui` (LOCAL, not pushed), HEAD `c6ef0fbc`.

## 1. Where things are
- Backend: merged as PR #147 (B0 to B10).
- UI PR (U1 to U11): in progress. Built and committed: U1, U2, U3, plus the floor-editor change (D-81) and the new floor variation 2.
- Next: U4 (beat playback and cues, with a video), then U5 to U11.
- Records: `decisions.md` (D-01 to D-81), `build-plan.md`, `snapshot-contract.md`, `copy.md`.

## 2. Commits on this branch
| Commit | Content |
|---|---|
| `3cadc422` | U1: hazard and floor atlases, `BoardHazardTiles` helper, `hazard_tiles` suite |
| `bf9ad725` | U2: shared `ui/shared/BoardTileSet.tres` for stage and combat, offset axis 0 |
| `d6ebced0` | U3: stage draws known hazards and floor variants, `hazard_ui` suite |
| `37c1b47b` | Screenshots and fixtures for U1 to U3 |
| `4bc17619` | D-81: floor weights and no-repeat rule live in `BoardTileSet.tres` |
| `24b43873` | QA fixes F2, F3, F5 |
| `c6ef0fbc` | Floor variation 2 replaced (4.2 percent vertical stretch, Jeff's decision) |

## 3. Screenshots (folder `screens/`, by subtask)
| Folder | Pictures | Subtask |
|---|---|---|
| `u1-u3/` | `stage_hazards_known_*` (four hazard tiles, floor variations, bridge next to a hazard) | U1 (art), U3 (known hazards drawn), U2 (shared tile set) |
| `u1-u3/` | `stage_hazards_known_1920x1080_zoom2x_hazard_cells` | U1, U3 (2x crop, no redraw) |
| `u1-u3/` | `stage_hazards_hidden_control_1280x720` (no hazard tile shown) | U3 (hidden hazards never drawn) |
| `u1-u3/` | `combat_board_new_floor_*` | U2 only (combat shares the tile set) |
| `floor-editor/` | same four fixtures after D-81, plus `stage_floor_all_base_prob0` (variations at Probability 0 in a temporary copy) | floor-editor (D-81) |
| `floor-var2/` | `stage_floor_var2_only_*`, `stage_floor_var2_mixed_*`, `floor_base_left_var2_right_zoom4x`, `stage_hazards_known_*` | floor variation 2 regenerated |

## 4. Decisions made in the UI phase
- D-79: two PRs (backend, UI).
- D-81: floor weights are `TileData.probability` in `BoardTileSet.tres` (55/15/15/15). The no-repeat rule is the custom data layer `no_repeat_neighbour`. Config token removed. Fingerprint `stage_explore` back at `5645fd6c...`. Jeff edits both in the Godot TileSet editor.
- Pointer ties: shared tile set uses offset axis 0 (stage value).
- Variation 2: regenerated art. D-82 replaced the 4.2 percent stretch with a plain uniform scale.
- D-82 (tile alignment): cells 128x96, origin (0,-16), every diamond exact 2:1 (side vertex row 32). Atlases are `*_128x96.png`. The hazard wall stays 4 rows shorter than the floor wall (Jeff keeps it).
- Stage preview is NOT changed. Fog and bridge art are out of scope (Jeff: leave them alone).
- No Terrain Set (Jeff: too early).

## 5. Open items
- Jeff checks in the Godot editor that the labels read "Probability" and "Custom Data > No Repeat Neighbour".
- Jeff checks the variation 2 rim marks and colour in game (red-green colour blind: not judged by the agents).
- Preview framing (`_TILE_VISUAL_*`) may clip by about 36 px; Jeff looks at it in game. Not changed.
- QA findings left: F1 (paint key has no tile set identity; matters if a later story swaps tile sets at runtime), F4 (`scripts/screenshot.gd` uses `BoardTileSetTests.tweaked_set`).
- Temporary fixtures in `scripts/screenshot.gd`: `stage_floor_all_base_prob0`, `stage_floor_var2_only`, `stage_floor_var2_mixed`. Remove at U8 if not wanted.
- Debug commands `hazard reveal|reveal all|place` are TEMPORARY. Remove in the close step.
- Cleanup at the END of the story (Jeff, 2026-12-09): remove our work files (screenshots in `screens/`, temporary fixtures, mockup work files). Until then, keep the screenshots.
- Phase D (docs close), Notion notes: only on Jeff's yes.
- Separate story (D-92): remember Echo health across stage, combat and Sanctum. Not built here. Backlog row only on Jeff's yes.
