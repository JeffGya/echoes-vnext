# The bond system

This document tells you how bonds work and how to add a situation.
The code is the authority. `data/balance.json` is the authority for numbers.
`CONVENTIONS.md`, section "Bond stop on the path (V2-BOND-004)", holds the snapshot key contract.

## 1. Purpose and the one rule

A bond is the relationship between two Echoes.
A bond can be positive (a friend) or negative (a rival).

**The one rule (ANSWERS #94):** a caller names a situation and gets an outcome.
A new caller keeps no bond rules, thresholds, words or effect tables.
`core/sanctum/BondService.gd` holds them.

Some older callers still compute their own amounts or bias. Section 7 marks each one.

## 2. Data

### 2.1 Pair record

The save keeps one record for each pair in `sanctum.bonds`.
The pair has no direction. `actor_a` is the lower id.
A pair with no record reads as strength 0.

| Saved field | Content |
|---|---|
| `actor_a`, `actor_b` | the two ids |
| `strength` | -100 to 100 |
| `events` | ring of `{ t, delta, reason, event_key, clamped? }` |
| `event_keys` | ring of keys, written only for a change with `once: true` |
| `marks` | lasting text marks |
| `mark_seq` | `{ mark: number }`, the order of the marks |
| `last_changed_t` | tick of the last strength change, -1 before the first |
| `met` | `{ source, t }`, or `{}` |

The save also keeps `sanctum.rival_incidents`, a list of rival id pairs.

The tick starts at 0 on each boot. Do not use `t` or `last_changed_t` to order records across boots.

### 2.2 Derived values (never saved)

| Value | Source |
|---|---|
| tier, tier name | `strength` and `bond_tier_cuts` |
| type (`rival`, `neutral`, `friend`) | `strength` and `bond_thresholds` |
| side | `friend` or `rival`; empty for `neutral` |
| pull | see section 6.3 |

### 2.3 Tiers

The words come from `BondService.TIER_NAMES`. The ranges use the shipped cuts `[10, 30, 50, 70, 90]`.
The type uses `friend_min` 30 and `rival_max` -30.

| Tier | Name | Strength | Type |
|---|---|---|---|
| +5 | Kindred | 90 to 100 | friend |
| +4 | Bonded | 70 to 89 | friend |
| +3 | Trusted | 50 to 69 | friend |
| +2 | Friendly | 30 to 49 | friend |
| +1 | Familiar | 10 to 29 | neutral |
| 0 | Indifferent | -9 to 9 | neutral |
| -1 | Wary | -29 to -10 | neutral |
| -2 | Tense | -49 to -30 | rival |
| -3 | Resentful | -69 to -50 | rival |
| -4 | Rival | -89 to -70 | rival |
| -5 | Nemesis | -100 to -90 | rival |

### 2.4 Met

`met` shows that two Echoes know each other.

| Source | Writer |
|---|---|
| `deployed` | the party enters a path (`BondConsequenceService.record_deployed_party`) |
| `debug` | the `bond set` debug command |
| `legacy` | read value for a `met` with no source |

The first meeting stays. `record_met` accepts any source string.
A record with `met`, strength 0 and no events is "met only" (`is_met_only`). A vow break skips it.

### 2.5 Marks

| Mark | Written by | Meaning |
|---|---|---|
| `left_behind:<echo_id>` | `distress_abandon` | the id names the abandoned Echo |
| `break_away:<echo_id>` | a strong override | the id names the Echo who acted |

Nothing removes a mark today.

## 3. The three faces

| Face | Functions | Writes | Use it when |
|---|---|---|---|
| Ask | `view`, `type_of`, `connected`, `web`, `near`, `rival_count`, `support_and_density`, `pull_of`, `pulls_for`, `distress_of`, `distressed_ids`, `entries_for`, `shown_rows`, `shown_partners`, `side_counts`, `level_counts`, `left_behind_lines`, the word getters | none | you read a bond |
| Resolve | `resolve(situation, inputs, bonds, cfg)` | none | an event happens, or you preview one |
| Apply | `apply_pair_changes`, `apply_marks`, `record_met` | the bonds array | you make an outcome real |

`cfg` comes from `ConfigService.get_bond_cfg`.
Apply is the only bond writer. No Apply function saves. The caller requests the save.

### 3.1 Outcome slots

| Slot | Content | Who applies it |
|---|---|---|
| `pair_changes` | `{ a, b, delta, reason, event_key, step }` | `apply_pair_changes` |
| `emotion_deltas` | `{ echo_id, morale, fear, reason, step }` | the caller, through `EmotionService` |
| `recovery_modifiers` | multipliers and ticks | the caller, through `EmotionRecoveryService` |
| `marks_add` | `{ a, b, mark }` | `apply_marks` |
| `incident_seeds` | rival id pairs | the caller |
| `info` | facts for cards, logs and the next call | the caller |
| `event_key` | the situation key | the caller |
| `marks_remove`, `health_delta`, `bark_requests` | empty in every situation today | none |

Use `entries_at_step` when the order of emotion and bond writes matters.
An unknown situation returns an empty outcome with `info.unknown_situation`.

## 4. Situations

Config paths are under `data.` in `data/balance.json`. Values in parentheses are the shipped values.

| Situation | Sender | Changes | Config |
|---|---|---|---|
| `contact_effects` | `ContactController` | strength, morale | `contact.social_effects`: `friend_pride_bond_delta` (+2), `rival_jealousy_bond_delta` (-2) |
| `rite_non_chosen` | `WeavingRiteService.apply_non_chosen` | strength with the chosen Echo, morale, fear | `weaving_rite.non_chosen_consequence_base_*`, scaled by strain and rite result |
| `vow_break` | `VowService.break_vow` | strength of every saved pair record, except met-only records | `vows.definitions.<id>.breaking_costs.<level>.bond_score_delta` |
| `companion_join` | `RecruitmentService` | strength with every roster Echo | `contact.recruitment.companion_bond_debuff` (-30) |
| `party_met` | `record_deployed_party` | none; returns pairs for `record_met` | none |
| `combat_triggers` | `BondConsequenceService`, after a won fight | strength | `sanctum.bond_triggers`, `sanctum.rival_archetypes` |
| `combat_aftermath` | the same | recovery modifiers | `emotion.recovery.bonds` |
| `rival_seeds` | the same | incident seeds | none |
| `distress_rescue` | `apply_bond_interrupt` | strength, morale, fear, `break_away` mark on a strong override | `sanctum.bond_situations.rescue`, `.forced_rescue`, `.override` |
| `distress_abandon` | `apply_bond_interrupt`, `cost_preview` | strength, morale, fear, `left_behind` mark | `sanctum.bond_situations.abandon` |
| `soft_defeat` | `apply_soft_defeat`, `cost_preview` | strength of every party pair | `sanctum.bond_triggers.stage_defeat_shared` (-3) |

### 4.1 `combat_triggers`

Only Echo-faction actors count. They include temporary allies and joined guide spirits.
Each pair gets each trigger that applies.
Records for allies and guide spirits change with D-186 (section 11).

| Trigger key | Condition | Value |
|---|---|---|
| `shared_combat_proximity` | always | +1 |
| `shared_stage_win` | the outcome is a win | +3 |
| `stage_defeat_shared` | the outcome is not a win | -3 |
| `archetype_incompatible_shared_stage` | rival archetype pair | -5 |
| `ko_incompatible_no_protect` | rival archetypes, one or both are down, neither guarded | -10 |
| `protect_action_for_ally` | one of the two guarded, and the pair is a friend pair | +8 |
| `witnessed_ally_sacrifice` | exactly one of the two is down, and the pair is a friend or rival pair | +12 |
| `near_wipe_survival_together` | a win with at least one Echo down, and both stand | +10 |

The game calls this situation only with `"win"`. The non-win branch runs only in tests (changes with D-185, section 11).
The two guard conditions change with D-187 (section 11).
A pair that becomes a friend pair gets the `sanctum.bond_formed` barks. No rival bark exists.

### 4.2 `combat_aftermath`

| Modifier | Condition on a surviving roster Echo | Effect |
|---|---|---|
| `grief` | a friend **or rival** is down | slower morale recovery, `fear_mul` 1.5 |
| `shared_survival` | no grief, near-wipe win, a friend also survived | faster morale recovery, `fear_mul` 0.7 |

`fear_mul` is a fear recovery speed. A value above 1 makes fear fall faster (D-69).

### 4.3 Path answers

| Who | `distress_rescue` |
|---|---|
| willing friend | `friend_gain` (+8) with the rescued Echo |
| willing neutral | `neutral_gain` (+3) |
| willing rival | 0 |
| reluctant | `bond_drop` (-3), `morale_drop` (-3), and a chance of a split |
| rescued Echo | `rescued_morale` (+6), `rescued_fear` (-8) |
| each friend of the rescued Echo | `witness_friend_morale` (+3), `witness_friend_fear` (-2) |

`gain_limit_per_pair_per_path` (16) limits the rescue gain of one pair on one path.

| Who | `distress_abandon` |
|---|---|
| friend candidate | `friend` (-10), witness -5 morale and +4 fear |
| neutral candidate | `neutral` (-2), witness -1 morale and +1 fear |
| rival candidate | `rival` (0), witness -1 morale and +1 fear |
| abandoned Echo | `abandoned_morale` (-10), `abandoned_fear` (+10) |

## 5. Limits

The limits are in `data.sanctum.bond_limits`.

| Limit | Value | Rule |
|---|---|---|
| Range | -100 to 100 | always applies |
| `automatic_floor` | -60 | an automatic loss stops here; a lower pair is not raised |
| `per_dispatch_cap` | 25 | the net change of one pair in one budget stays within plus or minus 25 |
| `exempt_events` | `vow.break`, `recruit.companion_join`, `bond.rupture` | no floor, no cap |
| `events_ring_size`, `event_keys_ring_size` | 12 | 8 to 16 |

A change is automatic when its `event_key` is not empty and not exempt.
A change with an empty `event_key` is a raw write for tests and debug tools.
Pass one `budget` dictionary to every apply call of one dispatch.
A limited change writes `clamped: { reason, requested, applied }` on the event, also when it applies 0.
Only the Resolve card of a won fight shows the reason to the player (changes with D-188, section 11).
No code sends `bond.rupture` today.

## 6. The bond stop on the path

`core/realms/StageBondInterrupt.gd` runs the stop. `data.stages.bond_interrupt` holds its numbers.

### 6.1 Start

The check runs once per Advance, after the walk. All conditions must hold.

| Condition | Rule |
|---|---|
| Flag | `enabled` is true |
| Cooldown | no cooldown is active (`cooldown_advances`, 3 walking Advances) |
| Distress | fear at the Echo's refusal level, or low health: the Echo lost health on this path and is at her personal line, or between it and 35% and her one seeded roll for this path says stop (`bond_interrupt.health`, V2-PROG-017 D-15) |
| Party | two or more Echoes |
| Friend | for fear: the Echo has a friend in the party, or it is the last Echo that is not Out. Low health needs no friend; without one nobody helps and no Echo overrides Keep going (V2-PROG-017 D-18) |
| Once | the Echo has not raised a stop since the last reset |

A return home and a Sanctum entry reset the "once" guard and the override count.
If several Echoes qualify, the lowest health share wins. Then fear wins over low health alone. Then the lower id wins.
A rival alone does not start a fear stop. A benched friend still counts as a friend.
A popup from the same Advance waits and returns after the answer.

### 6.2 Answers

| Answer | Bond effect | Cost | Path effect |
|---|---|---|---|
| Go back (`rescue`) | `distress_rescue` | a share of the packs, and one Advance with no step | the party moves one cell back if it can |
| Keep going (`abandon`) | `distress_abandon` | none from the packs | the Echo is Out: no fight seat for the rest of the path |

The pack share depends on the cause: fear `light` (0.10), damage `heavy` (0.15), both `severe` (0.25).
Two of three party traits lower the band by one step: an `anchor` Calling family, steady statuses, Standing 6 or more.
A rescue costs no health. Empty packs never block a rescue.

### 6.3 Who carries

Each other party Echo that is not Out is a candidate.

`pull = 0.45 bond + 0.20 lean + 0.15 emotion + 0.20 judgment` (`data.sanctum.bond_pull`)

| Term | Value |
|---|---|
| bond | strength / 100 for a friend pair; 0 for a neutral or rival pair |
| lean | the `rescue_willingness` party-stance lean |
| emotion | the party-stance emotion lean |
| judgment | Judgment without its bond term |

| Band | Pull |
|---|---|
| `weak` | below 0.40 |
| `medium` | 0.40 to below 0.70 |
| `strong` | 0.70 or more |

A candidate is **reluctant** when the pair strength is below 15, or its own fear is at its refusal level.
Each rival is therefore reluctant.

### 6.4 Reluctant, split and override

- **Forced rescue.** Go back always succeeds. A reluctant candidate is forced and pays the forced drop.
- **Party split.** A forced candidate can also drop (`split_drop`, -2) toward each willing candidate.
  The chance rises as the strength and the emotion term fall.
  The seed path is `bond.rescue_split.<stage>.<turn>.<rescuer>.<rescued>`.
- **Override.** After Keep going, one willing `medium` or `strong` candidate can turn back.
  The result is a full rescue with its cost. A reluctant candidate then has no forced drop and no split.
- **Override price.** The Echo who turns back gains fear. Each `weak` candidate with a pair record
  drops its bond toward it, also a reluctant one.
- **Break away.** A `strong` override writes the `break_away` mark. The Echo stays in the party.
- **Override limit.** `override_max_per_echo` is 1 until the reset.

### 6.5 Left behind, tending and end

- An Out Echo stays in the party data. It does not burn (V2-PROG-017 D-20). It still counts for the party stance.
- A return home and a Sanctum entry end the Out state.
- The `left_behind` mark stays after the path ends.
- After a rescue, the next Advance takes no step ("tending"). It does not count in the cooldown.
- If all party Echoes are Out, the party leaves the path. `soft_defeat` applies and the Thread gets a compromised segment.
  A replay of an earlier stage writes no segment.
- The answer ends the stop. A re-entry drops a stop whose distressed Echo left the party, with no change.

## 7. Interaction map

| System | Asks | Sends | Gets back |
|---|---|---|---|
| Sanctum screen and institutions | `entries_for`, `shown_partners`, `left_behind_lines` | nothing | rows and lines. `InstitutionService.get_ground_data` uses its own `strength > 0` test (changes with D-189, section 11) |
| Party screen | the same calls | nothing | rows and lines |
| Path, stage map, briefing | `shown_rows`, `side_counts`, `level_counts`, `distressed_ids`, `pulls_for` | `distress_rescue`, `distress_abandon`, `soft_defeat` | stop data, costs, outcomes |
| Path party stance and pickup chooser | Judgment through `MaturityExpressionService` | nothing | `support_and_density_of` |
| Contacts and conversations | `type_of` (`ConversationService` computes the amounts; changes with D-189, section 11) | `contact_effects` | pair and morale changes |
| Combat | `view` (`BehaviorArbiter`: friend protect bonus, rival protect penalty, friend movement pressure); Judgment and Presence. The bias numbers move with D-189 (section 11) | `combat_triggers`, `combat_aftermath`, `rival_seeds` | changes, modifiers, seeds |
| Resolve card | `BondCardChanges` (`view`, `get_edge`, `REASON_WORDS`) | nothing | up to 4 rows and "and N more" |
| Vows | nothing | `vow_break` | affected pairs. `VowService` reads the delta from the vow config |
| Weaving Rite | `rival_count` for readiness and strain (`WeavingRiteService` computes the amounts; changes with D-189, section 11) | `rite_non_chosen`, also on a copy for the preview | pair and emotion changes, preview rows |
| Recruitment | `is_rival_archetype_pair` for the invite chance | `companion_join` | the starting dislike |
| Emotion and recovery | nothing | nothing | `BondService` returns deltas; the caller applies them |
| Save | nothing | nothing | `SaveService` keeps `sanctum.bonds`; callers request the save |

A contact result and a lost or withdrawn fight run no combat bond situation.
The fight part changes with D-185 (section 11).

## 8. What the player sees

| Place | Content |
|---|---|
| Party screen Bonds tab, Sanctum drawer | partner name, tier name, tier bar, "Left behind" chip |
| Party screen Base tab, Sanctum Overview tab | "left behind" lines |
| Party cards on the path | one icon and count for friends, one for rivals |
| Echo popover (path, stage map, briefing) | the bond rows |
| Choice bar | name, cause line, bond phrases (best first), costs on both buttons |
| After the answer | spoken lines, and one line that names the pair that moved most |
| Resolve card after a won fight | Bonds rows with tier changes and limit reasons |
| Rite preview | "Bonds at risk" rows |
| Barks | `sanctum.bond_formed` after a fight |

**Visibility rules:**

1. The player sees no strength number. The screens show tier words and bars. Snapshot rows carry `strength` for logic.
2. A pair shows if it has met, has a visible event, or has a `left_behind` mark.
3. Visible events are `weave.non_chosen`, `bond.rescue`, `bond.rescue_forced`, `bond.abandon`, `bond.override`.
4. A contact, combat, vow or companion change does not show an unmet pair. The companion dislike stays hidden.
5. The player sees only what the party sees. Text never names an unseen thing.
6. Bond words come from `BondService`. Path labels and reason lines are in `data/ui/stage_why_text.json`.
7. Jeff approves each player-facing line (ANSWERS #89). Do not use "home" or "stage" (ANSWERS #86).

The rite preview follows rules 2 and 4 (D-190). A row for a pair that `shown_partners` does not return has no
bond level word. The row and its effect line stay.

## 9. How to add a situation

1. Name the situation id and its `event_key`. State the positive and the negative effect.
2. Put the numbers in `data/balance.json`. Read them through `ConfigService.get_bond_cfg`.
3. In `core/sanctum/BondService.gd`, add the `match` arm in `resolve` and a pure `_resolve_<id>` function.
4. Add the inputs to the comment above `resolve`. Do not draw from `EchoFactory`.
   A new random draw needs its own `CampaignSeed` path.
5. Decide if the limits apply. If not, add the key to `exempt_events`. Get Jeff's approval.
6. Decide if the player sees it. If yes, add the key to `VISIBLE_EVENT_KEYS`.
7. In the caller: call `resolve`, apply emotion through `EmotionService`, then `apply_pair_changes`
   with the dispatch budget, then `apply_marks` or `record_met`. Request the save. Log with `StructuredLogger`.
8. Pass the full `get_bond_cfg` result. A partial cfg with no `limits` turns the limits off.
9. Put new words in `BondService` or `data/ui/`. Get Jeff's approval before the player sees them.
10. If the snapshot changes, update `CONVENTIONS.md`.
11. Add tests to `tests/BondSystemTests.gd` (suite `bond_system`). Recorded caller values are in
    `tests/BondCharTests.gd` (`bond_char`). Path stop tests are in `tests/StageBondInterruptTests.gd`.
12. For a new suite, register it in `ui/AppRoot.gd` and add it to `scripts/test-shard-map.sh`.
    Bond suites are in `shard10` and `shard11`. `scripts/check-shard-map.sh` checks the map.
13. The main chat runs all suites (ANSWERS #95).

## 10. Seams for later stories

| Story | What exists today |
|---|---|
| V2-PROG-017 (lasting health) | Built. Low health on the path is one cause of distress, with a personal line per Echo (`BondService.health_line`). Distress reads the stored health and `HealthService.path_losses`. The `health_delta` outcome slot still exists, and no code reads or sets it. |
| V2-BOND-003 (mediation, rupture, repair) | `bond.rupture` is in `exempt_events`, and no code sends it. `marks_remove` is unused, and no function removes a mark. `left_behind` and `break_away` marks are saved. No code makes an Echo leave the party for a bond. |
| V2-INFRA-005 (death) | No function removes or retires an Echo from `sanctum.bonds`. A row whose partner is not on the roster reads "Unknown Echo". No situation handles a death. |
| V2-SANCTUM-005 (incidents, meeting outside a party) | `rival_incidents` is written. No code acts on it. The writer reads it to prevent duplicates. No rival pair is removed from it. `record_met` accepts any source. `party_met` builds pairs from any id list. Ask queries accept any id set. |
| Vow story (not assigned) | `bond_formation_rate_bonus` is in the vow config, and no code reads it. |
| Path rescue relief | `sanctum.bond_situations.relief.enabled` is false. Turning it on writes nothing. |

**Keys in `data.sanctum.bond_triggers` that no code reads, with the owner story (D-191):**

| Key | Owner |
|---|---|
| `same_calling_shared_stage` | V2-BOND-003 |
| `adjacent_calling_shared_stage` | V2-BOND-003 |
| `vector_opposition_shared_stage` | V2-BOND-003 |
| `three_plus_stages_incompatible` | V2-BOND-003 |
| `shared_stage_win_streak_3` | V2-BOND-003 |
| `guard_withheld_ally_endangered` | V2-COMBAT-004 |
| `reckless_advance_ally_exposed` | V2-COMBAT-004 |
| `morale_contagion_negative` | V2-EMOTION-003 |
| `directive_deviation_repeated` | V2-DIRECTIVE-003 |

## 11. Decided rules that are not built yet

These rules belong to V2-BOND-005. No code exists for them yet.
The first step of that story is D-189. The same numbers move into `BondService`, and no fingerprint may move.
The story also needs a balance check and a playtest (D-185, D-187).

| Rule | What the game does until then | Decision |
|---|---|---|
| A lost fight and a retreat both change bonds. The starting point is the built non-win rule: -3 and +1 for each pair, and the friend bonuses stay. The Resolve card shows the change. | Only a won fight changes bonds. | D-185 |
| A recruited ally starts at -30 with every Echo. It also keeps the changes from the shared fight with the Echoes that were there. The records of an ally or guide spirit that does not join are removed. | The ally gets a new id and loses its records. The old records stay. | D-186 |
| The +8 bonus counts only when an Echo really protects a friend (`actor.interpose` with that friend as target), and only for those two. `actor.guard` gives no bond change. `ko_incompatible_no_protect` uses the same real protection. | The code counts `actor.guard` of either Echo. It never counts `actor.interpose`. | D-187 |
| A limit reason shows only on the Resolve card, after every fight that changes bonds. Conversations, rites, a broken vow and path answers show none. | Only the card of a won fight shows the reason. | D-188 |
| Every bond rule and weight comes from `BondService`, with the same numbers: conversation amounts, rite amounts, the rite rival penalties and the fight bias. `InstitutionService.get_ground_data` is removed. | The callers hold these numbers. `get_ground_data` exists and has no caller. | D-189 |
