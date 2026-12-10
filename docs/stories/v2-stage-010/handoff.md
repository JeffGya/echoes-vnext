# V2-STAGE-010: handoff (summary at close)

Written in STE. Last update: 2026-12-10. Branch `claude/v2-stage-010-ui`. Commit list: `git log --oneline origin/main..HEAD`.

## 1. What shipped
- Backend: PR #147 (steps B0 to B10). Hazards are placed, hidden, revealed, stop the party and hurt it.
- UI PR: hazards stop (`held_up`), the party slows before a known hazard, reveal at half a tile, trigger cues.
- Tiles for the three hazards (unstable, binding, burning) and floor variants, shared by stage and combat.
- Why card lines, log row, slowing row. Ambush banner in Anansi's voice (3 rotating lines).
- Emotion chip, HP drop and floating damage number on the Echo cards. Camera shake. Hold cap 0.8 s per Advance.
- Hazard spread set B (D-127): patch sizes 85/10/4/1, depth bands 30/40/30. New realms only.

## 2. Where the code lives
- `core/realms/StageHazardPlacement.gd`, `StageHazardService.gd`, `StageHazardGeometry.gd`: placement, effects, trap.
- `core/movement/StageHazardPerception.gd`: reveal rolls. `StageStopPolicy.gd`: the seventh stop kind and the log token.
- `core/movement/StageExposureMap.gd`: exposure of hazard cells.
- `core/state/flow/states/venture/StageExploreSnapshotBuilder.gd`: all snapshot keys (list in `CONVENTIONS.md`, "Stage hazards (V2-STAGE-010)").
- `ui/shared/BoardTileSet.tres`, `BoardHazardTiles.gd`, `BoardHazardCue.gd`, `ImpactShake.gd`, `BoardCamera.gd`: tiles, cue timing, shake.
- `ui/screens/venture/StageExploreScreen.gd`: playback. `ui/components/StageWhyText.gd` with `data/ui/stage_why_text.json`: why card text.
- `data/balance.json`: `data.stages.hazards`, `data.stages.presentation`, `data.ui.camera_shake`.
- Approved player lines: `tests/fixtures/StageHazardApprovedCopy.json`. Mockup (final, approved): `mockups/v3/`.

## 3. Decisions
All 127 are in `decisions.md`. Most important:
- D-12: no label on the board. D-25: lowercase hazard names from one shared source (not built; see section 6).
- D-47, D-48, D-56, D-57: burning costs 5 percent of `max_hp` per Advance; saved counter; cleared on return to the Sanctum; never kills.
- D-78: stage hazards and combat hazards are separate.
- D-83: burning stops the party like binding. D-84: burn damage is shown.
- D-88, D-90, D-97: unstable ground can hide an ambush. It goes straight to combat with a banner.
- D-92: remembered Echo health is a separate story.
- D-101, D-107, D-108, D-109: why card log token rules and `hazard_log_echo_id`.
- D-112: narrowed hide rule for the log row. JEFF TO CONFIRM.
- D-119, D-120, D-122: generic camera shake, strengths, config path. D-123: weak colour items stay.
- D-124: a fired hazard stays dangerous. D-126: debug commands removed at close.

## 4. Fingerprint golden chain
`snapshot_fingerprint/stage_explore` (`STAGE_EXPLORE_FINGERPRINT_HASH`, `tests/FlowSnapshotFingerprintTests.gd`). Re-recorded once, at story end.
1. `5645fd6c243ba76d4233e82a4367a0f992c0741e7252cc61e66f2777784c9eb1` (golden after B6) to `6693a25486ca2664b0bbe91f87434372096cd259da871d4b2d360c44bdeaca30`: D-91, D-93 (burn keys).
2. `6693a254...` to `316babac4c7ff1a69013695be7a187acc4df86ee26d2d686168ebe87ecccb019`: not attributed. No document records the cause. U5 is likely; nobody measured it.
3. `316babac...` to `f535459a04a836d688fb7cf300aeb1fdb8051d7a9990574cc22d34971cae62fb`: D-101 (`hazard_log`, `known_slowing`).
4. `f535459a...` to `574d4ae715ad89935e68f5370014dac82a3df88a5af25739008d23a0d503466c`: D-109 (`hazard_log_echo_id`).
5. `574d4ae7...` to `5b3b9c16d455e8de6281d6dae4ffed03e1590285134dbc8ae016d5542920eb62`: U6b, U7a, U7b and `data.camera_shake_cfg` (D-122). Only the end value is known. Do not trust the short hashes `ac0de124`, `b2286d42`, `585e408e` (chat only).
D-127 and the debug removal moved nothing. A later change that shows a hazard on entry would let set B move this hash.

## 5. Test suites added
`hazard_char`, `hazard_place`, `hazard_geom`, `hazard_exposure`, `hazard_reveal`, `hazard_stop`, `hazard_effects`, `hazard_snap`, `hazard_combat`, `hazard_guard`, `hazard_tiles`, `hazard_ui`, `hazard_cue`, `hazard_feel`, `board_tileset`, `board_camera.shake`. Shard map check: 187 suites, OK (2026-12-10).

## 6. Open items
1. Notion notes D3, only on Jeff's yes. Show the text in the chat first.
   - STAGE-010 page: final Story line and exits; link D-01 to D-29; note the shared tile component for COMBAT-004 and COMBAT-005.
   - BOND-004 page: exit 1 (stop contract, `held_up`, cause `party`); add dependency V2-STAGE-010; overlap (shared kind and guard set).
   - V2-SANCTUM-004 note: "Note from V2-STAGE-010 (2026-12-06). Burning ground on the stage adds stage damage to each Echo: 5 percent of its max health per Advance. The counter is saved in `explore_map.stage_damage`. The next combat spawn applies it and resets it. STAGE-010 clears any unused counter when the party returns to the Sanctum (D-56). Gradual healing is out of scope for STAGE-010. This story should add it: the counter recovers over time, like fear and morale in `EmotionRecoveryService`, instead of clearing at once. The place of the clear is `FlowSanctumState.enter`; re-check the line."
2. Backlog row for the health story (D-92), only on Jeff's yes.
3. D-112 narrowed hide rule: Jeff to confirm.
4. Hazard type names ("unstable ground", "binding growth", "burning ground", D-25) are in no `data/ui/` file. Names for lists such as the combat briefing are not built. They were only in the deleted `copy.md` and in `mockups/v3/index.html`.
5. Reduced motion: `StopMarkMotion.reduced` (`ui/components/StopMarkMotion.gd`) is unwired. Owner: V2-INFRA-013.
6. Weak U9 colour items stay (D-123): chip labels Burdened and Radiant, unstable tile at 28 px, HP bar rest alpha 0.40.
7. Jeff checks in the Godot editor that tile set labels read "Probability" and "Custom Data > No Repeat Neighbour" (open since D-81). QA finding F1 (paint key has no tile set identity) is open.
8. Play test: hazard count on large maps (D-125) and the feel of set B (D-127).
9. CI must confirm golden `5b3b9c16d455e8de6281d6dae4ffed03e1590285134dbc8ae016d5542920eb62` and action count 95. If CI shows another hash, the chain above is wrong; stop and investigate.

## 7. Deleted at close (2026-12-10)
All are in git history before the cleanup commit.
- `screens/`: 390 pictures and clips of U1 to U9 and the debug menu.
- `mockups/v1/`, `mockups/v2/`: early mockups. Only `mockups/v3/` stays.
- `build-plan.md`: the plan, 810 lines.
- `snapshot-contract.md`: key contract. Now in `CONVENTIONS.md`.
- `copy.md`: approved player lines. Now in `tests/fixtures/StageHazardApprovedCopy.json`.
- `scripts/screenshot.gd`: the 343 added lines (all story fixtures and helpers) were removed. The file is back to `origin/main`.
