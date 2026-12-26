> Input by `mechanics-developer`, 2026-12-26, before the balance change #159. Line numbers can have moved. `decisions.md` and `plan.md` win where they differ. The question about a won fight in which every Echo fell is settled by default 1 in `plan.md`.

# V2-PROG-017: technical input for the build plan

I read code only. I edited no file and ran no test and no Godot.

All paths are under ``. Short names used below:

| Short | Path |
|---|---|
| FR | `core/runtime/FlowRuntime.gd` |
| VC | `core/runtime/controllers/VentureController.gd` |
| FES | `core/state/flow/states/venture/FlowEncounterState.gd` |
| ESB | `core/state/flow/states/venture/EncounterSnapshotBuilder.gd` |
| SBI | `core/realms/StageBondInterrupt.gd` |
| SHS | `core/realms/StageHazardService.gd` |

## Read first: six findings

1. A combat defeat applies no bond change and no Thread segment. The design says it applies both.
2. A won fight can leave every Echo dead. The next fight then has no Echo.
3. Back in a fight goes to the Sanctum. The design says the fight restarts without the fallen Echo.
4. Continue does not always open the Sanctum. A pending result opens the Resolve card (FR:318-331).
5. A party can start another path without the Sanctum.
6. The distress check reads damage on this path. Persistent health needs a stored start value per path.

## 1. Combat defeat flow

| Step | What happens | Evidence |
|---|---|---|
| Check | No living Echo gives `all_echoes_dead`. Spirits and allies do not count. | `core/combat/CombatState.gd:282-291` |
| Order | "All enemies dead" is checked first and is a victory. | `CombatState.gd:258-266` |
| Deaths | Stored on the stage as `lost_echo_ids`. | `core/realms/ActiveStageService.gd:376-392` |
| Emotion | Written to the roster. | FES:261 |
| Pay | One consolation per situation. Unsettled packs are lost. | FES `build_final_snapshot`, `claim_situation_defeat_consolation` and `lose_unsettled_packs` |
| Card | Type `flow.resolve`. The machine stays in ENCOUNTER. One action: `flow.go_state` to SANCTUM. | ESB:530-536 |
| Bonds | Victory only. | FR:1892-1900 |
| Thread segment | Victory only. | FR:1910-1919 |
| Leaving | Run emotion modifier `defeat`, then vow release. | FR:222-238, FR:989-996 |

The player can then select the Realm and Stage again. The situation stays unresolved.

**Match.** "All fall = the Sanctum" already matches. "Compromised Thread segment" and "shared-defeat bond change" do not happen. Only the all-Out leave does both (VC:545-556).

**Proposal.** Change nothing for a combat defeat. D-14 limits this story to health. Jeff can add the two effects later.

**Required change.** A victory with all party Echoes dead keeps the party on the path. `CombatRoundGuideSpiritService.gd:319` also records this case. After the card, run the all-Out leave when `out_ids` covers the whole party. Put the check where `_apply_victory_return_to_explore` and `handle_complete_stage` run.

## 2. Where Out lives

**Store:** `fallen: true` on the roster Echo. Absent means false.

**One replace point:** `HealthService.apply_fall(echo, cfg)`. It sets 10% health and `fallen`. V2-INFRA-005 replaces its body.

**One read point:** `StageBondInterrupt.out_ids(save, stage)` = benched ids plus fallen ids, limited to the party. Change these readers:

| Reader | Evidence |
|---|---|
| Fight seats and pre-fight emotion | `core/combat/EncounterSetupService.gd:221-240` |
| Stop eligibility and candidates (design F2) | SBI `after_walk`, the `standing` and `candidates` loops |
| All-Out result of "Keep going" | SBI `bench` |
| Out cards and Resolve rows | SBI `benched_cards`, `benched_out_rows` |
| Rank counts | FES `_benched_n` |
| Path party preview | `StageExploreSnapshotBuilder.gd` (`pp_benched`) |
| Pickup chooser | `core/inventory/PickupEventService.gd:108-111` |
| Burn targets | SHS:263 |

The pickup chooser already excludes Echoes that fell in this stage. It does not know about an earlier stage.

`fallen` counts in the rank as benched Echoes do now (home and alive). Confirm that this is wanted for a fall in an earlier fight.

**Clear:** `FlowSanctumState.enter`, next to `clear_path_state` (`FlowSanctumState.gd:26-28`). Every Sanctum entry passes there.

**Paths without the Sanctum: yes.**

| Route | Evidence |
|---|---|
| `cta.next_stage` goes to STAGE_MAP | ESB:517-521, VC `handle_complete_stage` (`dest` default) |
| Realm complete goes to REALM_SELECT | VC, end of `handle_complete_stage` |
| Reload with a pending victory, then `cta.next_stage` | FR:318-331 |

Therefore `fallen` must not be in `explore_map`.

## 3. Healing model (D-04, D-05)

### Stored fields

| Where | Field | Meaning when absent |
|---|---|---|
| Echo | `health_lost: int` | 0, full |
| Echo | `health_carry: float` | 0.0 |
| Echo | `fallen: bool` | false |
| Sanctum | `health_clock_unix: int` | set to now, heal nothing |
| Sanctum | `health_away: { echo_id: health_lost_at_departure }` | nobody away |

Store lost health, not current health. Current health is `clamp(max - lost, 1, max)`. This gives three results with no extra code:
- A new Echo is full, with no `EchoFactory` change.
- A Step adds its points to current health (D-11), including mid-fight (`ProgressionService.gd:470-494`) and at settlement.
- Current health is never above max.

One clock is enough. Per-Echo seconds are not needed, because the clock settles before each change of the away set.

### Rules

1. Settle means: heal all Echoes that are not away for `[clock, now]`, then set `clock = now`.
2. Settle on each bank tick.
3. Settle, then mark the party away, when the party enters STAGE_EXPLORE.
4. Settle, then empty the away set, when the flow reaches the Sanctum.
5. On `flow.continue`, apply the offline curve to all Echoes for `[clock, now]`, then set `clock = now`. Keep the away set unless the flow reaches the Sanctum.
6. A negative interval heals 0 and resets the clock.
7. Clamp an online interval to 3600 s, as Ase does (`EconomySettlementService.gd:200-201`).

**Fractions.** `gain = max * share + carry`. Apply `floor(gain)` and keep the rest. At full health, set the carry to 0.

**Offline share.** `open_per_second * start_factor * (e - e*e / (2*cap))`, with `e = min(elapsed, cap)`. This is the formula in `EconomyAccrualService.gd:45-57` without the integer floor. It gives about 52% at 8 h and 151% at 42 h.

**No second counted twice.** Online and offline use the same clock. Each call consumes the interval and moves the clock. The offline window starts at the last tick, so it excludes the previous session's playing time. At most 240 s of unsettled playing time is paid at the offline rate, once.

**Time injection.** FlowRuntime gets `var clock: Callable` with the OS time as default. It writes `flow_ctx.now_unix` at the top of `dispatch`. `economy.settle_time` keeps its own `now_unix`. HealthService only receives the value. Tests set the callable.

**Hook points.**
- Tick: `EconomySettlementController.handle_settle_time`, before the Sanctum rebuild (`EconomySettlementController.gd:74-83`).
- Offline: beside FR:283. Do not put it in `OfflineAccrualService`, which returns early while the flame is dormant.
- Departure: `FlowStageExploreState.enter`.
- Return: `FlowSanctumState.enter`, before the snapshot build.

The Sanctum snapshot is the only one rebuilt on a tick. An open Echo party screen does not move until the next action.

**Adjacent defect, report only.** `last_offline_unix` changes only on Continue (`OfflineAccrualService.apply_if_needed`). The Ase offline window therefore includes the previous session's playing time.

## 4. Save at each round (D-06)

| Moment | Action | New save reason |
|---|---|---|
| Round end, fight continues | `_end_round`, the last `else` branch: write health, request save | `combat.round_health` |
| Round end, fight over | Write after `record_fight_deaths` (FR:1843) | none, `encounter.reward` saves |
| Standoff | Write beside `sync_emotion_to_roster` (FR:1401) | none |
| Back during a fight | Write before `encounter_ctx = null` (FR:233) | `combat.left` |
| Retreat | none, it is possible before the first round only | none |
| Trial | never write (D-10) | none |

Write only Echo actors whose id is in the roster. A dead actor goes to `apply_fall`. Do not write when `combat_state` is empty or, on Back, when `combat_over` is true.

**Cost.** One extra save per round. Each save duplicates the whole save, validates it, writes it, reads it back, reads the existing artifacts and rotates three backups (`core/save/SaveService.gd:27-100`). All of this is synchronous. I did not measure it. Measure it on a large save in step 4. A second effect: the three backups then cover about three rounds, so recovery depth gets shorter. The one-flush rule holds (FR:771-788).

**Recorded counts.** `FLUSH_CONFIRM_ROUND_REASONS` and `FLUSH_NEXT_ACTOR_REASONS` are empty (`tests/CombatBaselineTests.gd:582-584`). The measured dispatches do not end a round, so they do not move. `encounter.complete` must not write health (`CombatBaselineTests.gd:814`).

**Reload of a fallen Echo in an unfinished fight.** Continue opens the Sanctum. The Echo is not Out. Health is 10% plus the offline amount. The fight restarts from the beginning later. `lost_echo_ids` is not written, because it is written at fight end only.

## 5. One health service

**File:** `core/sanctum/HealthService.gd`, `class_name HealthService`, pure static. A new class name needs `--import` first.

| Function | Callers |
|---|---|
| `max_of(echo)` | all below. V2-ITEM-003 adds gear here. |
| `current_of(echo)` | `EchoActor.from_echo` (`EchoActor.gd:56`), path preview, stop logic, snapshots |
| `lose(echo, amount)`, floor 1 | burns (SHS:146-162). V2-STAGE-011 later. |
| `gain(echo, amount)`, capped | `heal_elapsed`. V2-ITEM-003 and V2-STAGE-011 later. |
| `restore_full(echo)` | Standing rise, accepted rite |
| `write_fight(save, actors, cfg)` | the four rows in section 4 |
| `apply_fall(echo, cfg)` | `write_fight` only |
| `clear_fallen(save)` | `FlowSanctumState.enter` |
| `heal_elapsed(save, cfg, now, offline, rate_mul := 1.0)` | tick, continue, depart, return |
| `depart(save, cfg, now)`, `return_home(save, cfg, now)` | the two state entries |

**The heal-once call.** `heal_elapsed` is the only healing path. It returns rows `{echo_id, gained, became_full}` for V2-SANCTUM-004. `rate_mul` is the only hook for V2-SANCTUM-004 and V2-ECONOMY-002. Build no more.

Making `from_echo` read `current_of` corrects every party-actor consumer at once, including spawn. It changes nothing for a full Echo.

**Config:** `data.sanctum.health`: `open_share_per_min` 0.02, `fallen_share` 0.10, `low_share` 0.35. Reuse the Ase `offline_start_factor` and `offline_cap_seconds`. Health ignores the Ase continuity and stability modifiers.

## 6. Trial and full heals

| Case | Call site | Note |
|---|---|---|
| Standing rise | Inside `ProgressionService.execute_rank_up`, at the stat recompute | Covers the Keeper action (`ProgressionController.gd:150`) and the debug command. Add `health_before`, `health_max` to the event. Take `health_before` before the stats change. |
| Accepted rite | `WeaveController.gd`, after `apply_outcome` (line 174), when `outcome == "accept"` | Add `health_before`, `health_max` to `weave_resolution`. The rite consumes its Thread (`WeavingRiteService.gd`, `_remove_thread`), so it cannot repeat on one Thread. |
| Trial | `OnboardingController.handle_trial_finish`, before `encounter_ctx = null` (about line 292) | Set `flow_ctx.pending_recovery = {echo_id, from, to, max}`. Write no roster health. |

Use `restore_full` to erase the two keys, not to set them to 0. Recorded save data then does not change.

**One-shot.** Publish `data.health_recovery` in the Sanctum snapshot only when it is set. Clear it in the dispatch closure, like `show_awakening_overlay` (FR:797-808). It is memory only: a quit before the first Sanctum visit loses the animation. That is acceptable, because it is display only.

## 7. Recorded values

| Suite | What it hashes | Result |
|---|---|---|
| `FlowFingerprintTests` | Rounds: turns, positions, mode state. Final: result values and data key NAMES (`:348-395`). Save: Ase, Ekwan, XP, level, rank (`:407-428`). | No move. Fresh Echoes are full. A new top-level key in the combat resolve data would move the final hashes, so add none. |
| `FlowFingerprintSeekTests` | Same harness | No move, same reason |
| `FlowSnapshotFingerprintTests`, Sanctum | All `data` except inventory, plus action keys (`:204-219`) | Moves in step 8 (new health fields and presentation keys). Not for the absent one-shot. |
| `FlowSnapshotFingerprintTests`, stage explore | Same | `party_preview` already has `hp` and `max_hp`. Moves only when step 8 adds keys such as `health_low`. |
| `CombatBaselineTests` | Emotion traces, transitions, flush reasons | No move |
| `PickupCharacterizationTests` | Resolve data, stage record, inventory, pending result (`:395-404`) | `stage` moves in step 2, when `explore_map.stage_damage` is removed. Prove it: add the empty key back and the old hash returns. Others do not move. |
| `TraversalModelTests` | Path, stop reason, fog (`:2138-2236`) | No move |
| Hazard suites | Direct values, not hashes | Rewrite in step 2. `hazard_char` asserts `stage_damage == {}`. `StageHazardCombat`, `StageHazardEffects` and `StageHazardSnapshot` read it. Also `stage_bond_interrupt`, `venture_char`, and the pickup and pack suites that mention it. |

## 8. `risk_probe`

Today each fight builds a new runtime, forces one mode on `realm.01` `stage.0`, and uses 3 or 5 new rank 1 Echoes (`tests/RiskProbeTests.gd:67-133`).

**Changes for chains.**
1. Split setup into "make campaign" and "start fight". Keep the runtime and roster for the chain.
2. Give each link its own `encounter_id` (`<seed>_<k>`).
3. Let production write health, emotion and falls. Skip fallen Echoes in later links.
4. Add an arm flag: `full` calls `restore_full` and `clear_fallen` before each link. `lasting` does nothing. Pair the arms by seed.
5. Run 5 links and also report the state after link 3. One run then gives both lengths.
6. Vary the Realm: set earlier Realms `is_completed` (it drives enemy count and group, `EncounterSetupService.gd` `completion_index`) and use the stage index.
7. Report per link: win, falls, health left, refusals, average fear, health stops.
8. Heal nothing between links (the party never heals on a path).

**Match real play first (D-12).**

| Gap | Fix |
|---|---|
| Mode is forced | One test drives the production `stage.engage_situation` route, as `PickupCharacterizationTests._won_fight` does, and compares it with the probe. |
| Party is generic (no skills, bonds, vows, growth, starter Echo) | Add party profiles that copy what Jeff plays. |
| Full health and fresh emotion | The chain arm carries both. |
| No ambush and no burns | Add them as rows, or state that they are excluded. |

`test_mirrors_harness` proves only that the probe equals the fingerprint harness. It does not prove that it equals play. That needs data from Jeff: the log lines of a few fights that he judged impossible (Realm, stage, mode, party, Standing, emotion). Then run those cases. Do not read his save.

**Cost.** The file states about 0.3 s per actor turn. The full matrix is several thousand fights at 5 seeds or more. Expect hours. The main chat runs it in slices through environment variables. Add `RISK_PROBE_CHAIN`, `RISK_PROBE_REALM`, `RISK_PROBE_SIZE`.

## 9. Build order

Each step is one commit and passes the compile check. Add a new suite `health` and put it in `scripts/test-shard-map.sh`.

| # | Step and files | Tests | Can break | Prove by breaking |
|---|---|---|---|---|
| 1 | HealthService, config, `EchoActor.gd:56` | `health`, `actor`, `fingerprint_combat`, `snapshot` | A consumer assumes full health | Make `from_echo` return max: the hurt-spawn test fails |
| 2 | Burns write roster health. Delete `consume_spawn_damage`, `clear_all_stage_damage`, `stage_damage` (SHS, `StageExploreModel.gd:82`, `FlowStageExploreState.gd:127`, SBI:57,366-376, `BondService.gd:561-665`, `StageExploreSnapshotBuilder.gd:232-254`, `EncounterSetupService.gd:216-233`). Store the path baseline in `health_away`. Keep a temporary `restore_full` at Sanctum entry. | `hazard_*`, `stage_bond_interrupt`, `venture_char`, `pickup_char` | Double damage at spawn. Distress fires for an Echo sent out hurt. | Skip the roster write: burn-then-fight test fails. Ignore the baseline: sent-out-hurt test fails. |
| 3 | Healing clocks, clock injection, continue, depart, return. Remove the temporary restore. | `health`, `economy`, `venture_char` | Double count, away Echo healed | Do not advance the clock: double-count test fails. Ignore the away set: return test fails. Floor each tick without carry: low-max test fails. |
| 4 | Round write, standoff, Back, `apply_fall` at 10% | `health`, `combat_baseline`, `flow_transaction`, `combat_roundtrip` | Trial damage saved, save counts | Remove the mid-fight write: reload test fails. Remove the trial guard: trial test fails. |
| 5 | `fallen`, `out_ids`, all-Out after a victory | `health`, `stage_bond_interrupt`, `pickup_flow`, `out_card_ui` | A fallen Echo raises a stop or takes a seat | Return only benched ids: seat test fails. Remove the all-Out check: all-dead-victory test fails. |
| 6 | Full heals and trial one-shot | `health`, `prog`, `weave`, `onboarding` | Heal on reject or defer | Heal on every outcome: reject test fails |
| 7 | Probe chains and the match test. Main chat runs the matrix. | `risk_probe` | Probe drifts from production | Change the probe setup: mirror test fails |
| 8 | Health stop: personal line and seeded chance (D-15) in `BondService` and SBI. Remove `hp_share_min` (`data/balance.json:3265`). | `stage_bond_interrupt`, `bond_system` | Roll changes after reload; no friend gate | Use an unseeded value: reload test fails. Set line to 35 for all: kind-of-Echo test fails. |
| 9 | Snapshot fields for UI: health rows on stage map, stage, Echo party, Sanctum; `health_low`; `out_reason` | `snapshot_fingerprint`, `snapshot_contract`, `snapshot_purity` | Recorded hashes | Remove the new keys: old hashes return |

UI work follows step 9. Run step 7 before step 8 if Jeff wants the 10% and heal speed settled first (D-07).

**Seed for D-15.** `after_walk` has no seed today. Pass the campaign seed. Use `bond.health_stop.<realm_id>.<stage_id>.<echo_id>`. The stage id repeats in each Realm, so the Realm id is required. A replay of the same stage then gives the same roll.

## 10. Where the proposals do not fit the code

| # | Proposal says | Code | Alternative |
|---|---|---|---|
| 1 | All fall gives a compromised segment and a bond change | Neither happens on a combat defeat | Keep today's behaviour |
| 2 | Back: fight restarts without the fallen Echo, with an Out card | Back goes to the Sanctum (ESB:402-406), which ends Out | Echo is present at 10% and may join |
| 3 | No case for all dead in a victory | It exists | Section 1 |
| 4 | Seconds present for each Echo | One clock does it | Section 3 |
| 5 | Close on a path: Continue opens the Sanctum | Not with a pending result | Offline rate for all; party stays away |
| 6 | Threshold "damage share" becomes "health missing" | Total missing health would include old wounds | Require `health_lost > baseline`, then compare to the line |
| 7 | Rule A or C is open | D-15 settles it | Build D-15 |
| 8 | Feel: fallen detection needs `out_reason` | Agreed. Fallen wins over stayed. | `fell` or `stayed` |
| 9 | Feel: `flow.stage_map` cards have no health | Confirmed (`FlowStageMapState.gd:150-166`). Echo party sends `hp_max` only (`FlowEchoPartyState.gd:65,107`). | Add in step 9 |
| 10 | Feel: presentation keys under `data.sanctum.health.presentation` | This moves the Sanctum hash once | Add them in step 9 with the other fields |
| 11 | Feel: 0.4 s hold in fight playback | I did not read the UI playback | The UI agent must confirm |
| 12 | Design: heal function takes a house multiplier and the rates take a condition factor | Two hooks for two unbuilt stories | One `rate_mul` |

Not checked: contact bids by an Out Echo, and party stance effects of a fallen Echo (the design keeps the stance).

## OPEN — questions and assumptions

ASSUMED: A combat defeat stays as today (no Thread segment, no bond change). | WHY: D-14 limits the story to health. | WRONG IF: Jeff wants "all fall" to equal the all-Out leave.
ASSUMED: A victory with all party Echoes dead ends the path as the all-Out leave does. | WHY: nobody can continue. | WRONG IF: Jeff wants the Sanctum with victory rewards and no soft defeat. Show him this case, because the existing leave adds a compromised segment and a shared-defeat bond change.
ASSUMED: A fallen Echo counts in the rank like a benched Echo. | WHY: the code counts seatless party Echoes that way. | WRONG IF: a fall in an earlier fight must lower later ranks.
ASSUMED: "Away" starts at STAGE_EXPLORE and ends at any Sanctum entry, including the screens between paths. | WHY: D-05. | WRONG IF: Jeff counts the stage map between paths as rest.
ASSUMED: Health uses the base Ase offline factor and cap, without continuity or stability changes. | WHY: D-04 gives 6% and 42 h. | WRONG IF: "the Ase curve" includes those modifiers.
ASSUMED: A "successful Thread rite" is the `accept` outcome only. | WHY: reject and defer do not integrate the Thread. | WRONG IF: Jeff includes defer.
ASSUMED: Burns skip Out Echoes. | WHY: design section 3. | WRONG IF: Jeff keeps the current burn rule for Echoes that stayed behind.
ASSUMED: An online health interval is clamped to 3600 s. | WHY: Ase does this. | WRONG IF: a long sleep with the game open must heal fully.
BLOCKED: What play data shows the fights that cannot be won? | CHECKED: D-12, `RiskProbeTests.gd` | NEED: Jeff gives Realm, stage, party and log lines of a few such fights.
BLOCKED: Is one extra synchronous save per round acceptable on the target device? | CHECKED: `SaveService.gd:27-100` | NEED: a timing measurement in step 4.

Skills used: none. I read the code directly. I did not load ponytail, because this task writes no code; the smallest-change rule shaped sections 3, 5 and 10.

Skipped on purpose: per-Echo presence timers, separate house and condition hooks, a health store outside the roster Echo, and any save repair.
