# V2-BOND-004 P1: numbers proposal (mid-game-designer, 2026-12-11)

All numbers are PROPOSED DEFAULTS. Jeff sets them (ANSWERS #83). Nothing is written to `data/balance.json` until the step that reads the key. Notes file; cleaned up at Phase E.

## Config layout (additive)
| Block | Holds |
|---|---|
| `data.stages.bond_interrupt` | distress, cooldown, cost, stamp, tick |
| `data.sanctum.bond_pull` | weights, band edges, override ceiling, reluctance, split chance |
| `data.sanctum.bond_situations` | rescue, abandon, forced-rescue deltas |
| `data.sanctum.bond_limits` | floor, cap, rings, hysteresis |
| `data.emotion.recovery.bonds` | optional rescue relief modifier |

## Scenario parties (max health estimated, not run)
S1: Standing 1, refusal base 65, ~90 HP, packs 22 Ase / 2 Ekwan. S6: Standing 6, 88, ~140, 156 / 18. S9: Standing 9, 95, ~180, 408 / 48.

## 1 and 2: distress, cooldown
`distress.hp_share_min` 0.25 (D-01 said 0.50; 0.50 needs 9-10 burns, 0.25 needs 5; floor 0.10, cap 0.95). `distress.fear_margin` 0 (0..10). `cooldown_advances` 3 (1..12); the tending Advance counts. Burn is the same for every active Echo, so a burn distress hits the whole party; a tie rule for D-12 is the mechanics developer's.

## 3: pull
`pull = 0.45 bond + 0.20 lean + 0.15 emotion + 0.20 judgment(without bond term)`; weights sum to 1.0 (config check). bond = strength/100 for friend pairs; lean = (lean+1)/2 from new `rescue_willingness` (anchor +1.0, sight +0.5, edge -0.5, morale +0.25); emotion = (band_lean+1)/2; judgment scaled by the other weights (0.80). Edges: weak < 0.40 (0.25..0.55), strong >= 0.70 (0.55..0.90, at least weak+0.10). `override_max_per_echo` 1 per path (0..3). Reluctant if pair strength < 15 (-30..30) or own fear at refusal level. Worked: S1 friend 35 = 0.37 weak; S6 friend 70 = 0.66 medium; S9 friend 95 = 0.885 strong.

## 4: rescue and abandon (`bond_situations`)
Rescue friend +8 (2..15); rescue neutral willing +3 (0..8); gain limit per pair per path 16 (8..30). Abandon friend -10, neutral -2, rival 0. Rescued morale +6 / fear -8. Abandoned morale -10 / fear +10. Witness friend rescue +3/-2; abandon -5/+4. Witness other abandon -1/+1. Optional relief modifier 1.25 / 0.85 / 2 ticks.

## 5: forced rescue
Bond drop X-R -3 (-8..0); morale drop -3; split drop X-W -2 (-6..0). `A = 0.7 A_bond + 0.3 (1 - E)`, `A_bond = (15 - strength)/75`; `p = clamp((A - 0.25)/0.5, 0, 1)`. Seeded via new `CampaignSeed.derive` path per pair, no EchoFactory draw. Mild never splits, firm always splits.

## 6: rescue cost (`bond_interrupt`)
Stamp peaks light/heavy/severe 0.35/0.50/0.65 for 3 Advances; ring reuses `hazards.stamp`. Tending Advances 1. Ase shares 10/15/25% round up, min 1 if held. Ekwan shares same, round down. Damage tick 0.03 of max HP (0.01..0.05), min 1, cap max-1. Discount: two of three traits (anchor Calling present; steady status; top Standing >= 6) drop one band. Band by state: fear only light, burn only heavy, both severe (ASSUMED mapping).
Loss table: S1 light 3/0, heavy 4/0, severe 6/0. S6 16/1, 24/2, 39/4. S9 41/4, 62/7, 102/12. Never refuses. Weakest number: late severe rescue at S9 (25% of the pack). Open check: stamp must not feed the hazard stop (pause_trigger 0.08).

## 7: aftermath
Reuse `stage_defeat_shared` -3. Early-leave roll unchanged. Do not read `rewards.defeat_factor`.

## 8: limits
`auto_floor` -60 (-90..-35). `dispatch_cap` 25 (10..50). Automatic deltas only; named events (vow break, rupture) exempt. Best combat sum on one pair +24; worst net -17 (-5 for a rival pair with a KO, because sacrifice +12 fires for any non-neutral pair).

## 9: rings
events ring 12 (8..16); event-key ring 12 (8..16); crossing hysteresis 5 only if the crossing glow is accepted; no contact cap.

## Blocked list from the designer
1 burn share 0.50 vs 0.25. 2 floor and cap reach (named events exempt?). 3 D-04 vs D-34 on one pair. 4 pull inputs (Judgment direction, lean coefficients). 5 late severe rescue size (QA measure). 6 stamp vs hazard stop (P0 a). 7 tending Advance counts in cooldown. 8 hysteresis and contact cap.
