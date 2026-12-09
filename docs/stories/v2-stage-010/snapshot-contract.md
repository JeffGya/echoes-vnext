# V2-STAGE-010 — snapshot contract

**FROZEN at Gate 1 (2026-12-06).** Jeff approved mockup v2. A change needs Jeff. Reopened by Jeff for two keys: `echo_id` in `hazard_beats` (D-30) and `triggered` in `known_hazards` entries (D-39, 2026-12-06). Gate 3 confirmed `mode` (D-53) and the note slot (D-54). D-48 (stage damage) adds NO snapshot key: the counter is a save key only. Nothing here is built. Step B6 builds it and writes the tests (`hazard_snap`).
Additive only: no old key is removed or renamed. `snapshot.actions` is unchanged (slot-keyed Dictionary). No new action and no new dispatch label in the core steps. Builders are pure: no save write, no RNG, no time.
Source of every entry: `StageHazardService` writes `explore_map`; `StageExploreSnapshotBuilder.gd` (data block `:408-450`, `_project_stop` `:493-501`) reads it.

A hidden hazard never appears in any snapshot (D-04). The `id` of a hazard (`haz.<index>`) is internal and never leaves `core/`. The UI must not show any id.

## Stage explore snapshot (`data`) — `StageExploreSnapshotBuilder.build`

| Key | Type | Meaning | Source | Read by (today) |
|---|---|---|---|---|
| `known_hazards` | Array[{type, col, row, triggered}] | Hazards the party has discovered. Flat. Sorted by (col, row). No `id`. Always present, even empty. Every cell is also in `explored_cells`. `type` is `unstable`, `binding` or `burning`. `triggered` is a bool (D-39): true once the party has stepped on the hazard, false while it was only noticed. For a binding hazard the UI shows the tightened tile when it is true (D-35). | `explore_map.known_hazards` | none yet (UI step U3) |
| `hazard_beats` | Array[{col, row, type, step_index, mode, echo_id}] | Discoveries made in the latest Advance, for playback. `mode` is `noticed` or `missed` (A9, decided D-53; core decides, the screen only draws). `echo_id` is the id of the noticing Echo for a `noticed` beat and `""` for a `missed` beat (D-30); the UI uses it for the card pulse and never shows it. `step_index` 0 means before the first step (origin lift). Always present, even empty. Stays in `explore_map` until the NEXT Advance clears it (D-19), so a non-Advance refresh still carries it. The UI plays each beat set once per `turn_count`. | `explore_map.hazard_beats` | none yet (UI step U4) |
| `stop.kind` (existing key) | String | Gains the value `held_up` (seventh kind). Cause `terrain` for a hazard. Cause `party` is reserved for BOND-004. | `StageStopPolicy.kind_for` | none yet (UI step U5) |
| `travel_why.hazard_note` | String | One of `noticed`, `missed`, `slipped`, `held`, `burned`, or `""`. An enum token, not player text. Always present (`""` when empty). When a missed hazard is triggered, the note is the effect note (A10, decided D-54; the why card shows the effect line only). | `StageStopPolicy.sanitise_why`; the slot joins `WHY_SLOTS` at B6 only (B3 and B5 write the raw `explore_map.travel_why` value) | none yet (UI step U5) |
| `travel_why.stop_kind` (existing slot) | String | Gains `held_up`. | `sanitise_why` | `StageWhyText` (U5) |

## Save keys in `explore_map` (not in the snapshot; listed for the record)

| Key | Type | Meaning | Source | Read by |
|---|---|---|---|---|
| `hidden_hazards` | Array[{id, type, col, row}] | Placed hazards the party has not found. Durable, locked with the stage. | `StageHazardPlacement` at generation | `StageHazardService` ONLY |
| `known_hazards` | Array[{id, type, col, row, triggered}] | Found hazards. Durable. Carries `id`; the snapshot copy does not. `triggered` (bool, D-39): written `false` at notice, set `true` at step-on (noticed or missed), never set back. | `StageHazardService` (reveal writes false, `trigger_entry` sets true) | `StageExposureMap`, snapshot builder, approach writer |
| `stage_damage` | Dictionary `echo_id -> int` | Health lost to burning (D-47, D-48). 5 percent of `max_hp` per party Echo per Advance, round up, at least 1, never above `max_hp - 1`. Applied at the next combat spawn, then erased for that Echo. Cleared when the party returns to the Sanctum (D-56), not at stage end. NEVER in a snapshot. | `StageHazardService` (B5) | `EncounterSetupService` spawn (B7b) |
| `stop_events_seen` | Dictionary `"cause:id" -> true` | Guard set: a hazard stop fires once per hazard, at the first exposed cell (ring or hazard cell) where the value reaches the trigger (D-18). The ring is invisible. Durable per stage. | the stop rule (B4) | the stop rule |
| `hazard_beats` | Array[{col, row, type, step_index, mode, echo_id}] | Transient. Stays until the NEXT Advance clears it (D-19). Not copied by `_reset_session_state`. | `StageHazardService` | snapshot builder |
| `last_stop.kind` | String | Gains `held_up`. | `kind_for` | UI |

`_reset_session_state` (`FlowStageExploreState.gd:55`, whitelist `:99-122`) copies `hidden_hazards`, `known_hazards`, `stop_events_seen` and `stage_damage` (deep copy). It does not copy `hazard_beats`. No key goes into `REQUIRED_FIELDS` (`StageExploreModel.gd:21-24`); read code uses `.get(key, default)`. No bridge, no migration (ANSWERS #88). An old save has no `triggered` key: read with `.get("triggered", false)`.

## Rules the tests enforce

1. `data.known_hazards` has no `id` and no hidden entry (`hazard_snap/known_flat_no_id_sorted`, `hazard_snap/hidden_never_in_snapshot_json`). Every entry has a bool `triggered` (`hazard_snap/known_triggered_flag`). `triggered` stays through `_reset_session_state` and a save and load (`hazard_snap/triggered_survives_reset_and_save`). Related tests: `hazard_reveal/known_triggered_false_on_notice`, `hazard_effect/step_on_sets_triggered`, `hazard_ui/binding_triggered_shows_tightened_tile`.
2. Every known hazard cell is in `explored_cells` (`hazard_snap/known_subset_of_explored`).
3. `hazard_beats` shape and clearing (`hazard_snap/beats_shape`, `…/beats_cleared_each_advance`, `…/beats_persist_until_next_advance`). The UI replay guard is `hazard_ui/beat_replay_guard_once_per_turn_count`. The note slot is tested by `hazard_snap/hazard_note_in_why`.
4. `snapshot.actions` stays slot-keyed (`hazard_snap/actions_slot_keyed_unchanged`). The action count guard stays at 95.
5. The builder writes nothing (`hazard_snap/snapshot_pure_no_write`).
6. `stage_damage` never appears in any snapshot (`hazard_snap/stage_damage_never_in_snapshot`). It adds no key to the fingerprint.
7. The stage overview snapshot (`FlowStageState.gd:165`) is checked for leaks (`hazard_guard/no_leak_*`).

## Moved recorded values

`snapshot_fingerprint/stage_explore` (`STAGE_EXPLORE_FINGERPRINT_HASH`, `tests/FlowSnapshotFingerprintTests.gd:350`) moves once, at B6, because of three new always-present keys (D-39 adds `triggered` INSIDE the `known_hazards` entries; it adds no top-level key, so the key count is still three): `data.known_hazards`, `data.hazard_beats` and `data.travel_why.hazard_note`. `sanitise_why` loops over every `WHY_SLOTS` entry and always writes it (`StageStopPolicy.gd:74-77`), the builder always emits `travel_why` (`StageExploreSnapshotBuilder.gd:448`) and the fingerprint hashes all of `data`. B4 does not change `WHY_SLOTS`; the note slot is added at B6 so the hash moves only once. Proof: remove the three keys and the old hash returns. It moves a second time at U5, where the two glyph size tokens (D-29) enter the `presentation` block, and again at U6 only if U6 adds more tokens. Attribute each move by removing the new tokens. The contract itself (keys above) does not change at U5 or U6.

## Defaults frozen with the contract

- A9: the `mode` field of `hazard_beats` is frozen as present. Jeff confirmed it at Gate 3 (D-53).
- A10: a missed-then-triggered hazard writes the effect note. Jeff confirmed it at Gate 3 (D-54).
- Resolved: the card pulse of mockup v2 needs the noticing Echo. D-30 added `echo_id` to `hazard_beats`. D-39 added `triggered` to `known_hazards` entries (the tightened binding tile, D-35).
- Combat footprint key in the encounter snapshot: NOT here. COMBAT-004D owns it (D-17). No `approach.stage_hazards` or translated-hazard contract exists: removed by D-78 (stage and combat hazards are separate).
