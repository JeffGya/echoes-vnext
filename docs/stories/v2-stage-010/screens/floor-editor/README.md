# Screenshots: floor choice editable in the Godot editor (V2-STAGE-010)

Made 2026-12-09 with `scripts/screenshot.gd` (real Godot render, real scenes, hand-built snapshots).
Base commit: `37c1b47b`. The change is not committed yet.

Subtask labels:
- floor-editor (weights and no-repeat in TileSet; replaces D-40)
- U3 (known hazards drawn)
- U2 (combat shares the tile set)

| Picture | What to look at | Subtask |
|---|---|---|
| `stage_hazards_known_1920x1080.png` | Floor now comes from `BoardTileSet.tres` (Probability 55/15/15/15, no-repeat flag). Few variation tiles, none touch the same variation on the left or above. | floor-editor |
| same picture | The unstable, binding and burning hazard tiles still draw on their cells. | U3 |
| `stage_hazards_known_1280x720.png` | Same board at the small size. | floor-editor, U3 |
| `stage_hazards_hidden_control_1280x720.png` | Hazards exist only in `hidden_hazards`. The board must show no hazard tile. Floor variation tiles still show, as on any board. | U3 |
| `combat_board_new_floor_1920x1080.png` | Combat paints only the base cell (0,0). Not changed by this work. | U2 |
| `stage_floor_all_base_prob0_1920x1080.png` | Fixture `stage_floor_all_base_prob0`. A temporary copy of the tile set has Probability 0 on the three variations. Every cell is the base tile. The `.tres` file on disk is not changed. This shows the editor value drives the picture. | floor-editor |

Judge colour yourself. The builder did not judge colour by eye.
