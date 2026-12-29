# V2-PROG-017: lasting Echo health

## Status, 2026-12-26

- Part 0 is done. Mockup v1 is approved (D-25): `mockups/v1/index.html`.
- The branch starts from `origin/main` `9a37db69`, which contains balance step 1 (#159). Take a new baseline of the named suites in step 0. Do not use older recorded numbers.
- The painted bar art is in `assets/ui/health_bar/` with its own README and shader (D-23).
- Added by D-26 and D-27: fight bars turn red below 35%, and step 13 builds the approved hit, first-low and fall reactions of the combat visual inventory.
- Text is final: candidate A of T1 to T15 (D-28).
- Seams and call sites: `technical.md`. Check each line number again before use.

## Context

Each fight starts at full health today, and burns use a separate counter (`explore_map.stage_damage`). Damage therefore has no weight between fights. This story gives each Echo one health value that lasts across paths, fights and the Sanctum. The Sanctum heals it over time. Jeff's decisions are D-01 to D-18 in `docs/stories/v2-prog-017/decisions.md`.

**Result for the player:** you see who is hurt, choose who goes and who rests, and learn which Echoes push on and which stop the party.

**Not in this story:** permadeath, walking away (V2-EMOTION-004), enemy memory (V2-EMOTION-002), institution and house effects, healing items, enemy strength, fear balance, the lower max health at a new Standing.

## Rules to build

| Rule | Value (all in `data/balance.json`) |
|---|---|
| Healing, game open | 2% of max per minute, on the 4-minute update, for Echoes who are not on a path |
| Healing, game closed | The Ase curve: 6% start, zero after 42 hours |
| Fall | 10% health and Out until the Sanctum. One function, so permadeath can replace it |
| Full heal | Standing rise, accepted Thread rite. A Step adds its points |
| Saved | At each round end, at fight end, and on Back |
| Health stop | Personal line 12% to 35%. At or below it: always. Between it and 35%: chance `((35 - health) / (35 - line))^2`, one seeded roll per Echo per path. No friend needed. Fear stops do not change |
| Low look | Below 35%, on every bar |
| Trial | No lasting damage. A short recovery animation on the first Sanctum visit |

Line = 25 + identity (vector, or calling once confirmed) + temperament (personality) + feeling (mood). The offsets are those shown in the thread.

### Proposed defaults: approving the plan approves these

1. **A fight in which every Echo fell is a loss (D-29).** This holds also when the last enemy died or the goal was reached in the same round. The present defeat rules and card apply.
2. **A lost fight** works as today: Sanctum, no bond change, no Thread mark.
3. **Burns skip Echoes who are Out.** Today they burn too.
4. **An Echo sent out already hurt** stops only after she loses more health on that path.
5. **No healing on the screens between two paths.** Only the Sanctum heals.
6. **Stats** count through max health and personality. Courage has no extra effect. Bonds do not move the line.
7. **Guardian callings** (aduro, okofor, onyamesu) hold on longer on the path. In fights, okofor and onyamesu retreat sooner than aduro.
8. **The spoken "I can take it" line waits.** The slow rise of the bar at each healing update is in.

## Approach

- **New `core/sanctum/HealthService.gd`** (pure, static) is the only place that reads or changes health: read, lose, gain, restore full, write fight, fall, clear fallen, heal elapsed, depart, return.
- **Store lost health** (`health_lost`) on the roster Echo, not current health. A new Echo is then full without a change in `EchoFactory`, and a Step adds its points without extra code. A `fallen` flag and a fraction carry sit beside it.
- **One health clock** in the Sanctum save. It settles before the party leaves or returns, so no second counts twice. The caller passes the time in.
- **Reuse:** the offline formula in `EconomyAccrualService.gd`, `EmotionStatusLean`, `PersonalityArchetype.combat_bias`, the seed pattern of `stage.escape`, the Out state in `StageBondInterrupt.gd`, and the bar and drop motion in `EchoCardItem.gd`.
- **`EchoActor.from_echo`** reads the stored value. This feeds every fight and card.
- **No save repair or migration.** No existing random draw moves.

## Steps

Each step is one commit. The builder never checks its own work. `qa-verifier` checks after steps 5, 9 and 13. I run all suites.

### Part 0: visual mockup, before any game code (`ui-ux-designer`, with `game-feel-developer` for motion)

One clickable mockup page. It uses the game's real art, fonts and colours. It shows each changed screen and plays each changed moment.

| Group | What the mockup shows |
|---|---|
| Health bar | Full, hurt, below 35%, 10%, Out and fallen, on the small card, the popover and the details panel |
| Sanctum | Departure party rows with bars, a healing update, the recovery after the trial |
| Party screen | Every Echo in the list with real health, and the details panel |
| Before the path | Party cards with health, and the warning line beside Enter |
| Path | A burn, an Echo dropping below 35%, the low-health stop with both answers, with and without a friend, and two kinds of Echo side by side (one stops, one walks on) |
| Fight | An Echo starts hurt, then falls |
| Results | The Resolve card with a fallen Echo, full health after a Standing rise and after a Thread rite |
| Text | Every new or changed line, marked as a proposal |

Views: 960x540, 1280x720, 1920x1080, with normal and reduced motion. Outlines appear only on things that can be pressed. The numbers in it are examples.

**Stop 0: Jeff approves the look, the moments and every line.** Part 1 starts only after that. The approved mockup is then the source of truth.

### Part 1: core (`mechanics-developer`)

| # | Step | Main files | Proof that the tests work |
|---|---|---|---|
| 0 | Import the worktree. Run the named suites once for a baseline | none | none |
| 1 | HealthService, config, fights start at the stored health | `HealthService.gd`, `EchoActor.gd` | Return max health: the hurt-start test must fail |
| 2 | Burns lower the stored health. Remove `stage_damage` everywhere | `StageHazardService.gd`, `BondService.gd`, `StageBondInterrupt.gd`, `StageExploreSnapshotBuilder.gd` | Skip the write: the burn-then-fight test must fail |
| 3 | Healing: open, closed, leave, return | `FlowRuntime.gd`, `FlowSanctumState.gd`, `FlowStageExploreState.gd`, `EconomySettlementController.gd` | Do not move the clock: the double-count test must fail |
| 4 | Save health at each round, at fight end and on Back. Measure the time of one save | `FlowRuntime.gd`, `FlowEncounterState.gd` | Remove the round save: the reload test must fail |
| 5 | Fallen Echoes are Out until the Sanctum | `StageBondInterrupt.gd`, `EncounterSetupService.gd`, `CombatState.gd`, `PickupEventService.gd` | Ignore the flag: the fight-seat test must fail |
| 6 | Full heals and the trial recovery data | `ProgressionService.gd`, `WeaveController.gd`, `OnboardingController.gd` | Heal on Reject: the rite test must fail |
| 7 | Extend `risk_probe` with chains, later Realms and party sizes | `tests/RiskProbeTests.gd` | Change the setup: the mirror test must fail |
| ~~Stop A~~ | Removed (D-30). The balance work owns the difficulty numbers. The probe of step 7 stays. | | |
| 8 | Health stop with line and chance | `BondService.gd`, `StageBondInterrupt.gd` | Use an unseeded roll: the reload test must fail |
| 9 | Send health, the low flag and the reason for Out to every screen | stage map, stage, party and Sanctum snapshot builders | Remove the new keys: the old hashes must return |

### Part 2: screens (`ui-ux-designer`, then `game-feel-developer`)

| # | Step |
|---|---|
| 10 | One shared health bar component, taken from `EchoCardItem`. Same look and tests as today |
| 11 | Real bars on every screen: party list and details, stage map, the screen before the path, Sanctum party rows, popover, and both result views |
| 12 | "Health" replaces "HP" in all player text. Low look, fallen card, warning line, new stop lines |
| 13 | Motion: trial recovery on the first Echo's party row, healing rise, full-heal fill, fall in the fight. Each has a reduced-motion form |
| **Stop B** | **Jeff tests in the game.** I import and start the worktree first, with a scratch save folder |
| 14 | Update `docs/bond-system.md`, `CONVENTIONS.md`, `docs/MEMORY.md`, `docs/integration-map.md`, `ANSWERS.md`. Notion only after a yes |

I suggest two pull requests, one for each part. I push only when Jeff says so.

## Recorded values

| Value | Expected |
|---|---|
| `pickup_char` "stage" hash | Moves in step 2: one key leaves the path record |
| Sanctum snapshot hash | Moves in step 9: new health fields |
| Path snapshot hash | Moves in step 9 only if a new key is added |
| All fight fingerprints, `combat_baseline` | Must not move. A move means a defect |

I show the cause and the proof, and ask Jeff before I record any new value.

## Risks

- **The probe may not match real play (D-12).** Step 7 first compares it with the real route into a fight. Jeff's lost fights are the best test cases. I will ask the balance thread for them first.
- **The balance thread may change the same files** (`data/balance.json`, `tests/RiskProbeTests.gd`). I check main before step 7 and before each pull request.
- **One more save per round** can cause a short pause. Step 4 measures it. If it shows, I bring options.
- **The game may become much harder.** The balance work covers this (D-30). It can use the chain probe of step 7. If it changes a rule that the mockup shows, I show Jeff the change.

## Verification

1. Compile check after each step, then the named suites: new `health`, `hazard_*`, `stage_bond_interrupt`, `bond_system`, `bond_char`, `emotion`, `economy`, `recovery_compose`, `pending_result`, `flow_transaction`, `prog`, `weave`, `onboarding`, `pickup_char`, `snapshot_*`, `fingerprint_*`, `combat_baseline`, and the UI suites of each changed screen. I read the `Tests: N total` line. CI runs the full suite.
2. Reload tests: after a round, after a fall, on a path, with a result card open, and after time away. No damage or healing may apply twice.
3. Screenshots of each changed screen at three sizes, compared with the approved mockup from Part 0.
4. Play check: a hurt Echo starts the next fight hurt, falls, is Out, heals in the Sanctum while others are on a path, and returns to full after a Standing rise.
