# Phase A playtest tracker (Jeff)

Updated: 2026-12-12. Notes file; delete at Phase E. Status marks: `[ ]` to do, `[~]` started, `[x]` done on BOTH trees.
Source of the scenarios: `plan.md`, section "Phase A playtest". Pass rule: the two runs match in every scenario.
D-66: a different order of same-tier party rows is NOT a failure.

## Setup (once per tree)
- [ ] Old saves moved away (`saves` renamed to `saves.backup`).
- [~] Branch: game started with `ECHOES_BOND_LEDGER=branch` (running; 2 launches seen in the log).
- [ ] Main: game started from `/Users/jeffreygyamfi/Sites/echoes-vnext-main-ledger` with `ECHOES_BOND_LEDGER=main`.
- [ ] Same seed and same actions on both trees. Write the actions you take in the "Action note" column.

## Scenarios
| # | Scenario | Branch | Main | Compared | Action note |
|---|---|---|---|---|---|
| 1 | New game, party screen bond rows | [x] | [ ] | [ ] | first run (new game): party screen opened (`flow.echo_party`). Ledger of that run is lost (file overwritten at the next launch). |
| 2 | Combat win, 2+ bonded Echoes: bond lines on Resolve card | [x] | [ ] | [ ] | launch 3, t:155: Akosua and Emefa Amoako beat a Dust Wanderer; "Bond edge updated" twice, "Combat bond triggers fired". Resolve card lines are on screen, not in the log; Jeff confirms them. |
| 3 | Combat with a KO: grief and survivor recovery | [~] | [ ] | [ ] | launch 3, t:1028: a DEFEAT. "Edinam Antwi" (killed by Ashen Revenant, with a GUIDE_SPIRIT line) died; Emefa refused at fear 100; Akosua idle. "Recovery modifier set" twice at t:1029. Not clear that Edinam was a party Echo (party in ledger: Emefa, Akosua), so grief is not confirmed. |
| 4 | Near-wipe victory: shared survival | [ ] | [ ] | [ ] | |
| 5 | Fight with a rival pair: rival incident seeds | [ ] | [ ] | [ ] | |
| 6 | Contact conversation, consulted and not-consulted Echoes | [x] | [ ] | [ ] | log: conversation started, 2 turns won, "NPC conversation resolved" (launch 3, t:27 to t:30). Not checked whether a not-consulted Echo was in the party. |
| 7 | Recruit a companion, read bond rows (row order may differ, D-66) | [ ] | [ ] | [ ] | |
| 8 | Break a vow | [x] | [ ] | [ ] | ledger (combat_result block, launch 3): all three Echoes show `_last_drift` cause `vow.break`, delta -10 morale. Vow was pledged at t:16. Bond effect of the break is in the pair lines of that block (pairs at -6, -6, -2). |
| 9 | Weaving Rite with a non-chosen Echo | [x] | [ ] | [ ] | launch 3, t:397: "Weaving outcome applied", "Reject penalty applied", "Applied non-chosen weave consequences", two "Bond edge updated". A first rite opened at t:383 and was left at t:390 without an outcome. |
| 10 | Path walk with the party and a stage objective | [x] | [ ] | [ ] | first run: walks, a fight, stage cleared, Realm complete; launch 3: another walk |
| 11 | Toggle Echoes in and out of the party, open the party screen (row order D-66) | [x] | [ ] | [ ] | first run: "Party toggled", then party screen opened |
| 12 | Early leave, then save and load round trip | [ ] | [ ] | [ ] | |

`[~]` on the branch column comes from the game log only. It means the step started, not that it was checked.

## After both runs
- [ ] Run the diff (command in `ledger-main-patch.md` and in the chat). Only the `met_only` lines and the record counts may differ.
- [ ] Send the scenario number and the differing lines for any other difference. Each is a defect.
- [ ] Restore the saves (`saves.backup` back to `saves`).
- [ ] Say "Phase A passes". Then Jeff decides the pull request.

## FOLLOW-UPS found in the playtest (outside this story; Jeff: fix later, not here, no new session now)
- F-1 Fight bar visuals: 2026-12-12, branch, launch 3, defeat at t:1028 (Ashen Revenant): Jeff saw the FIGHT BAR show the Echoes as whole and radiant, but they came out hollow. Ledger around it (Emefa / Akosua, fear, morale): before the fight 20/13 and 3/95; after the defeat 100/0 and 42/0. The ledger holds no UI state, so it cannot show what the screen said. Needs its own diagnosis (status labels in `core/emotion/EmotionStatusLean.gd`, `EmotionService.gd`). Not a bond defect and not caused by this story as far as the log shows; confirm with the `main` run.
- F-2 Vows: Jeff saw vows that were already unlocked keep showing up as newly unlocked (2026-12-12, branch, launch 3). No log or ledger evidence yet. Check on `main` to see whether the branch causes it; the vow files changed in A4 (`VowService`) but only the bond reads moved. Details to collect later: which screen (vow manage list, Realm complete, Sanctum) and how often.
