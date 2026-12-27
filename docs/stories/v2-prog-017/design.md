> Agent proposal, 2026-12-26. `decisions.md` and `plan.md` win where they differ.

# V2-PROG-017 system design: lasting Echo health (PROPOSAL)

I edited no file, wrote no code, and ran no test and no Godot. All numbers are PROPOSED DEFAULT. All player lines are PROPOSAL, not approved.

**Player experience goal.** The player feels that health stays with each Echo. The player decides who goes, who rests, and what to do when a low Echo stops. The player learns which Echoes push on and which stop early.

**Cost and return.** A hurt Echo costs the player a choice: send another Echo, wait, or take the risk. Healing costs only time. A rested Echo returns a full bar.

## 0. Read this first: five findings

| # | Finding | Evidence | Effect |
|---|---|---|---|
| F1 | "Go back" gives no health. "Keep going" takes the Echo out of fights. So "Keep going" protects a low Echo. | D-05, D-14; `docs/bond-system.md` §6.2 | The health stop asks "keep the fighter and the bond, or keep the Echo safe". See OPEN B1. |
| F2 | The stop check does not exclude Out Echoes. Only the once-per-path guard blocks them today. A fallen Echo has no guard. | `core/realms/StageBondInterrupt.gd`, `after_walk` eligible loop | A fallen Echo could raise a stop. The check must skip Out Echoes. |
| F3 | Out is stored per path. D-03 keeps a fallen Echo Out until the Sanctum, across paths. | `StageBondInterrupt.bench` writes `explore_map` | A fall needs its own list outside one path. |
| F4 | A health tick can give away-time healing to an Echo that just returned. | `ui/AppRoot.gd:125,514`; one economy clock | Healing needs "seconds present" per Echo (section 3). |
| F5 | The left-behind line for damage says "The ground burned me". Fight damage makes it false. | `StageBondInterrupt.ANSWER_LINES` | New lines are needed (section 4). |

## 1. Research

| Game | Lesson I take | Lesson I reject | Source |
|---|---|---|---|
| Darkest Dungeon | Lasting strain makes the player rotate Echoes. The choice "strong but worn, or weak but fresh" has no clear answer. | Paid recovery in town. The GDD says healing is free. | [Game Developer](https://gamedeveloper.com/design/encouraging-the-player-to-have-a-deep-bench-darkest-dungeon) |
| XCOM 2 | Damage that follows the soldier home makes a bench matter. | A random recovery time and a full lockout. The GDD lets a hurt Echo fight. The source is a forum, so treat it as weak. | [Forum thread](https://steamcommunity.com/app/268500/discussions/0/1839063537804547781), [mod page](https://www.nexusmods.com/xcom2/mods/127?tab=posts) |
| Wildermyth | A setback that keeps the hero is strong. | Slower healing for deeper wounds. D-04 is one flat rate. | [Wiki: Hero](https://wildermyth.com/wiki/Hero), [Wiki: Maim](https://wildermyth.com/wiki/Maim) |
| Battle Brothers | Keep short wounds and long injuries separate. We have only the short kind now. | No numbers: I could not confirm them. | [Dev blog](https://www.indiedb.com/news/dev-blog-79-progress-update-injury-mechanics) |
| Slay the Spire | Health between fights is a resource that changes route choices. | Rest against upgrade at one place. I did not verify this from a primary source. | [Third-party summary](https://saschb2b.github.io/game-mechanics/games/slay-the-spire/design-tensions) |

## 2. The health stop (D-01)

### 2.1 Rules compared

| Rule | How it works | Good | Bad |
|---|---|---|---|
| **A. Personal line (recommended)** | Each Echo has a line from 12% to 35%. No dice. | The player can learn each Echo. No new stored data. | One Echo in one mood always acts the same. |
| B. Seeded chance | Below 35%, one roll per Echo per path. Chance = `50 + 3 × (line − 25)`, limits 10 to 90. Stream `bond.health_stop.<stage_id>.<echo_id>`. | Surprise. Matches "not guaranteed" as luck. | The player cannot tell kind from luck. A frightened Echo can walk on by chance. |
| C. Line plus chance | Below the line, always stop. Between the line and 35%, a roll. | Some surprise, some learning. | Two rules to explain. No screen shows the difference. |

All three are deterministic. B and C add one new derived stream and move no existing draw.

**Challenge to B and C.** Jeff said the stop "should depend on the kind of Echo". Rule A does exactly that. Rule A is not random for one Echo. If Jeff means luck, pick C.

### 2.2 Rule A in full

**The stop is possible when all of these are true.**

| Condition | Rule | New or existing |
|---|---|---|
| Lost health | The Echo lost health on this path (burn or fight) | New |
| Line | current health ÷ max health < personal line | Replaces the 25% burn share |
| Not Out | The Echo is not Out | New (F2) |
| Friend | Fear only: a friend is in the party, or the Echo is the last one not Out. Low health needs no friend (D-18). | Existing |
| Guard and cooldown | One stop per Echo per path; 3 walking Advances | Existing |
| Party | Two or more Echoes | Existing |

- An Echo sent out below its line does not stop at once. It stops only after it loses more health on this path. The Keeper chose to send it (GDD:1345).
- The check stays at its one place, after the walk. Damage from a fight counts on the next Advance.
- Fear distress stays as it is. Fear or health can start the stop.

**Formula.**

`line = clamp(round(base + identity + temperament + feeling), floor, cap)`

| Part | Source that already exists | Value in percent points |
|---|---|---|
| `base` | config | 25 |
| `floor` / `cap` | config; cap equals combat `own_hp_low` (`BoardAssessmentService.gd:63`) | 12 / 35 |
| `identity`, before a calling is confirmed | `dominant_vector` | vanguard −8, protector −6, devoted −5, pillar −3, nurturer 0, mediator +2, seeker +4, strategist +6, opportunist +6, skeptic +8 |
| `identity`, after a calling is confirmed (replaces the vector) | `calling` | aduro −8, okofor −6, onyamesu −4, okomfo +4, sum_okwanfo +4, kra_soro +6 |
| `temperament` | `PersonalityArchetype.combat_bias(archetype_birth)` (`core/echoes/PersonalityArchetype.gd:86`) | aggressive −6, steadfast −4, supportive 0, balanced 0, cautious +6 |
| `feeling` | `EmotionStatusLean` status and `band_lean` | `+10 × afraid part − 6 × bold part` |

A higher line means the Echo stops sooner.

**How no fact counts twice.**

| Jeff's input | Where it counts | Why no second term |
|---|---|---|
| Vector | `identity` | A confirmed calling grows from the vector. So the calling replaces it. |
| Calling | `identity` | See above. `calling_origin` is not used. Most birth Echoes are `uncalled`. |
| Archetype and traits (courage, wisdom, faith) | `temperament` | The archetype is derived from the three traits. |
| Stats | Max health is the divisor. Courage, wisdom and faith are in the archetype. | A courage term would count courage twice. See OPEN A2. |
| Resilience traits | Not used | They are fear traits. Fear already counts them. |
| Emotion | `feeling` | The status already joins fear, base fear and morale. |

**Config keys.** `data.stages.bond_interrupt.health`: `base`, `floor`, `cap`, `by_vector`, `by_calling`, `by_temperament`, `afraid_points`, `bold_points`. Remove `distress.hp_share_min`. No save repair.

**Determinism.** The rule uses no RNG and no clock. It reads stored fields only. No existing draw moves.

### 2.3 Examples

| Echo | Vector or calling | Temperament | Status | Sum | Line | What the player sees |
|---|---|---|---|---|---|---|
| Calm doubter | skeptic | cautious | grounded | 25+8+6+0 | **35** | Stops as soon as the low look shows |
| Frightened seeker | seeker | balanced | hesitant | 25+4+0+2.5 | **32** | Stops soon after the low look |
| Calm carer | nurturer | supportive | grounded | 25+0+0+0 | **25** | Walks a while with a low bar |
| Same carer, frightened | nurturer | supportive | strained | 25+0+0+9 | **34** | The fear changes when she stops |
| Loyal guard, Standing 3 | okofor | steadfast | burdened | 25−6−4+5.5 | **21** | Holds on, then stops |
| Proud fighter | vanguard | aggressive | grounded | 25−8−6+0 | **12** | Almost never stops |
| Same fighter, frightened | vanguard | aggressive | pressed | 25−8−6+7.5 | **19** | Stops a little sooner |
| Devoted, high spirits | devoted | steadfast | radiant | 25−5−4−4.2 | **12** | Keeps walking |

The player never sees these numbers.

### 2.4 Below 35% and no stop

| Point | Rule | Cite |
|---|---|---|
| Health bar | The low look shows | D-08 |
| Fight seat | The Echo keeps it | D-08, GDD:1345 |
| Bark (proposed) | Once per Echo per path, when the Echo drops below 35% and stays above its line | GDD silent |

The bark teaches the player the Echo's kind without a number. It uses the existing bark surface.

| Candidate (PROPOSAL) | Pattern |
|---|---|
| "I can take it. Keep walking." | 8 |
| "I'm all right. We keep going." | 7, 8 |

### 2.5 Several Echoes qualify

1. Drop each Echo that is Out or already stopped. Drop a fear-only Echo without a friend (D-18).
2. Pick the lowest health share.
3. On a tie, fear beats health only.
4. On a tie, the lower id wins.

This keeps the shape of `strongest_distress` (`BondService.gd:564`). Only "damage share" becomes "health missing". A fear-only Echo at full health ranks last, as today. The personal line does not rank.

### 2.6 Bonds

| Case | Result (existing rules) |
|---|---|
| Friend in party | The stop can fire. The friend helps on "Go back". |
| Rival only | Fear: no stop, unless the Echo is the last one not Out. Low health: the stop fires and nobody helps (D-18). |
| Friend and rival | The stop fires. The rival is reluctant. "Go back" forces the rival. A split can follow. |
| Fallen friend only | The friend still counts. The Echoes who can walk help, also reluctantly, at the present cost (D-31). |

Bonds do not change the line. An option is in OPEN A3.

**Cost band.** The health cause keeps the existing "heavy" band (0.15). Fear plus health keeps "severe" (0.25).

## 3. A fallen Echo (D-03)

**One place.** One function handles "an Echo fell". It sets health to `max(1, floor(max × 0.10))`, marks the Echo Out, and saves. V2-INFRA-005 replaces this function. Key: `data.sanctum.health.fallen_share` = 0.10.

| Edge | Rule | What the player sees |
|---|---|---|
| Several fall | Each one is Out at 10% | One Out card each |
| All fall | The party returns to the Sanctum. It counts as one defeat. The Thread gets the compromised segment, as when all are Out today (`VentureController.gd:543`). | The defeat card, then the Sanctum |
| Some stayed behind and the rest fall | Same as all fall. Echoes that stayed behind keep their health. | Same |
| The last free Echo chooses "Keep going" | Existing all-Out leave | Unchanged |
| The fallen Echo was the only friend | See section 2.6 | The others help, reluctantly (D-31) |
| Soft defeat bond effect | Apply shared-defeat bond changes once. Do not add a second set if the fight already applied one. | One bond notice |
| Player leaves the fight with Back | The fall stays (D-06). The fight restarts without that Echo. | Out card in the new fight |
| Game closed mid-round | That round is lost (D-06) | Health of the last finished round |
| Burns on Out Echoes | **Proposal:** burns skip every Out Echo | The bar of an Out Echo does not move |
| A Step while Out | Adds its points to current health (D-11) | The bar rises a little |
| Out Echo and party stance | Still counts, as today | No change |

The burn rule changes built behaviour (`docs/bond-system.md` §6.5). A burn on an Echo that stayed behind reads as a mistake.

**How the two Out states differ.**

| | Fell | "Keep going" |
|---|---|---|
| Ends | Only at the Sanctum | At the end of the path, or at the Sanctum |
| Health | 10% | Unchanged |
| Choice | None | The player chose it |
| Bond mark | None from this story (D-14) | "Left behind" |
| Card line (PROPOSAL) | "Fell. Out until the Sanctum." or "Fell. Cannot fight." (patterns 4, 17) | "Stays behind" (approved, D-155) |

## 4. Healing and full heals (D-04, D-05, D-11)

| Item | Rule | Key (PROPOSAL) |
|---|---|---|
| Open rate | 2% of max per minute, applied on the 4-minute update | `data.sanctum.health.open_share_per_min` 0.02 |
| Interval | Reuse `sanctum_bank_interval_seconds` (240) | none |
| Offline | Reuse `offline_start_factor` (0.06) and `offline_cap_seconds` (151200) | none |
| Who | All Echoes not away. The party is away while it is on a path. | none |

- Offline healing from 8 hours is about 52% of max. From 42 hours it is about 151%, so the bar is full.
- From 10% to full takes about 45 open minutes.
- Fractions must carry over. A floor on each tick loses health for low-max Echoes.
- Health must not wait for the Ase flame. It must not count the same seconds as open and offline.
- The Sanctum-entry clear of burn damage (`FlowSanctumState.gd`, D-56) must no longer restore health.
- The player sees the bar rise on each update. No timer and no rate text show.

**Exploits.**

| Exploit | Smallest fix |
|---|---|
| Return just before a tick and get 4 minutes for away time | Count seconds present for each Echo. Record them when the Echo leaves and returns. The tick turns them into health. |
| Enter the Sanctum for a moment to clear Out | No fix. The Echo returns at about 10%. A mid-path return already needs an escape roll and settlement (`VentureController.gd:334`). Between paths it is free. |
| Fall, visit the Sanctum, return as a free body, repeat | No fix. It is weak, and permadeath removes it. |
| Save a Standing rise as a free heal | No fix. It is one per Standing, and max health drops too. |
| Save a Thread rite as a free heal | No fix, if each rite spends something scarce. I did not verify this (OPEN). |
| Switch a hurt Echo for a fresh one | No fix. This is the intended choice (D-08). |
| Close the game on a path to reach the Sanctum | No fix in this story. It gives only the offline rate. It also skips the escape roll today. |
| Close mid-round to undo a fall | No fix. D-06 accepts it. |
| Later gear: equip and remove to gain health | A change of max health never adds current health. Current health is clamped to max. |

**Full heals.** A Standing rise sets current health to the new max. A successful Thread rite does the same. The player sees the bar fill on that card.

## 5. Warning, low look and recovery (D-08, D-10)

| Element | When | Must tell the player | Cite |
|---|---|---|---|
| Health bar and number | Always, in the party list and before the path | Real health now | D-08 |
| Low look | health < 35% (`data.sanctum.health.low_share` 0.35) | This Echo is at risk. It needs a cue that is not only colour. | D-08 |
| Warning line | Before departure, when a party Echo is below 35% | Who is low. The button stays active. | D-08; GDD:1345 |
| Out look | On the path and in a fight | This Echo cannot fight, and why | D-03 |
| Recovery animation | First Sanctum visit after the trial, once, only if the Echo lost health | Health is whole again. Display only. | D-10; GDD silent |

The warning line uses 35% for every Echo. It does not use the personal line.

| Slot (PROPOSAL, not approved) | Candidates | Pattern |
|---|---|---|
| Warning, one | "{name} is low on Health." / "Low Health: {name}." | 4, 13 |
| Warning, several | "{a} and {b} are low on Health." / "Low Health: {a} and {b}." | 15 |
| Recovery | No line (recommended) / "{name}'s Health is back." | 1 |
| Stays behind, health | "I can't take more. Go on without me." / "I'm worn down. Go on without me." | 17 |
| Stays behind, both | "I can't take more, and my nerves are shot. Go on without me." / "I'm worn down and my nerves are shot. Go on without me." | 17 |
| Go back, health | "Thanks. Give me a moment." / "Thanks. I can walk now." | 2, 8 |

"I need to rest" suggests healing. No healing happens on the path. So I propose new health lines.

## 6. Connection points (build nothing)

| Story | Backlog status | What it needs from this story |
|---|---|---|
| V2-SANCTUM-004 | Ready (Order 340; the 239 row is Superseded) | Each tick returns who healed, by how much, and who became full. The heal function accepts a house multiplier, default 1.0. |
| V2-ECONOMY-002 | Ready; depends on SANCTUM-004 | The open and offline rates accept a house-condition factor. If it splits the Ase curve, health needs its own curve keys. |
| V2-ITEM-003 | Ready | One function gives effective max health. One function adds health, capped at max. |
| V2-STAGE-011 | Draft; depends on PROG-017 and EMOTION-002 | The same add and remove functions, with a source name. GDD:1345 allows one-time heals on a path. |
| V2-INFRA-005 | Ready | The one "Echo fell" function. It also owns the bond retire hook (`docs/bond-system.md:356`). |
| V2-EMOTION-002 | Draft; depends on PROG-017 | Current and max health readable in a fight. Its recovery from refusal must not return a fallen Echo. |

The GDD also says a remembered enemy kind can cause fear (GDD:1345). I found no story that owns this. It is deferred.

## 7. Design pressure checks

| Question | Answer |
|---|---|
| Legible with no id or raw number? | Yes. Bars, the low look, the Out card and barks carry it. D-08 keeps the health number by decision. |
| Survives a player who never reads? | Yes. The low look and the Out card are visual. Healing needs no action. |
| Decision or only delay? | Decision: who goes, and at a stop, fighter or safety. Waiting is a delay, so the bench matters. |
| Works with fear and emotion? | Yes. Emotion moves the line by up to +10 or −4. |
| Standing 1 | The vector and temperament give contrast. No calling is needed. |
| Standing 6 | The calling replaces the vector with a close value, so the Echo stays familiar. Max health is higher. |
| Standing 9 | Same line rule. Higher Standing does not make the Echo more obedient. |
| Player ignores it | Echoes fall, get Out, and heal later. None is lost. |
| Player exploits it | See section 4. |

**Deferred.** Permadeath, injuries, enemy memory, paid or item healing, house effects, Realm difficulty.

**Measurement note for D-07 and D-12.** The probe must also count health stops for each chain. A "Keep going" answer shrinks the party and raises fight risk. I assume nothing about fight safety.

**Skill used.** `echoes-backlog` gave the status of the later stories. I read the GDD range and the tone file directly. I did not load `echoes-sankofa-gdd`.

## OPEN — questions and assumptions

BLOCKED: B1. At a health stop, "Go back" gives no health and "Keep going" keeps the Echo safe. Is that the choice you want? | CHECKED: D-05, D-14, bond-system §6.2 | NEED: Jeff. My default is to keep it, with the new lines. The other way reopens D-14 or D-05.
BLOCKED: B2. Rule A (no dice), B (chance) or C (both)? | CHECKED: D-01 | NEED: Jeff says whether "not guaranteed" means "depends on the Echo" or "luck".
ASSUMED: A1. "Below 35% on this path" means current health below the line, plus health lost on this path. | WHY: an Echo sent out hurt is the Keeper's choice. | WRONG IF: Jeff means only a fall from above 35% during the path, or 35% of max lost on the path.
ASSUMED: A2. "Stats" counts through max health and through the archetype. | WHY: a courage term would count courage twice. | WRONG IF: Jeff wants courage to move the line by itself.
ASSUMED: A3. Bonds do not change the line. Option: an Echo with a rival in the party holds on longer (−5). | WHY: D-01 does not list bonds. | WRONG IF: Jeff wants rivals to change pride here.
ASSUMED: A4. Anchor callings hold on longer. Combat does the opposite: `retreat_threshold` is okofor and onyamesu 0.45, aduro 0.30. | WHY: an anchor bears danger for others. | WRONG IF: Jeff wants one ordering in fights and on the path. Then derive the calling values from `retreat_threshold`.
ASSUMED: A5. Vector offsets are a small table, like `data.actor.stop_short.identity.vector_affinity`. | WHY: the player can learn it. | WRONG IF: the ANSWERS #82 limit (no new vector multiplier, decided for Directives) also applies here.
ASSUMED: A6. A fallen Echo stays Out on later paths until the Sanctum. | WHY: D-03 says "until the party returns to the Sanctum". | WRONG IF: Jeff means the current path only.
ASSUMED: A7. The party does not heal on the screen between two paths. | WHY: the Echoes are not in the Sanctum (D-05). | WRONG IF: Jeff counts that screen as rest.
ASSUMED: A8. Burns skip Out Echoes. | WHY: an Echo that stays behind should not burn. | WRONG IF: Jeff wants the BOND-004 behaviour kept.
ASSUMED: A9. A fight where all fall sends the party to the Sanctum as one defeat. | WHY: it matches the all-Out rule. | WRONG IF: the current combat defeat flow keeps the party on the path. `mechanics-developer` must confirm the flow and the bond defeat hooks.
ASSUMED: A10. A Thread rite spends something scarce and cannot repeat freely. | WHY: it limits the free heal. | WRONG IF: a cheap rite can repeat on one Echo. I did not check the rite cost.
ASSUMED: A11. A stop needs a friend, so early parties may rarely see a health stop. | WHY: this is the existing BOND-004 gate. | WRONG IF: Jeff wants a health stop without a friend.

Files (all under ``): `docs/stories/v2-prog-017/decisions.md`, `core/sanctum/BondService.gd`, `core/realms/StageBondInterrupt.gd`, `core/realms/StageHazardService.gd`, `core/echoes/PersonalityArchetype.gd`, `data/balance.json`.

---

# V2-PROG-017 design: changes only (PROPOSAL, not approved)

I wrote no file and ran no test.

## 1. The chance rule (D-15)

Your curve is right. It needs four exact statements and one seed correction.

**Rule, in this order**

| Step | Condition (h = health share, L = line, C = 35%) | Result |
|---|---|---|
| 1 | No health lost on this path, or a gate fails (not Out, friend or last free Echo, guard, cooldown, two or more Echoes) | No stop |
| 2 | h ≥ C | No stop |
| 3 | h ≤ L | Stop |
| 4 | L < h < C | Stop when `r < ((C − h) / (C − L))^2` |

**Edges**

| Edge | Result |
|---|---|
| L = 35% | Step 2 or 3 always decides. No roll and no division by zero. |
| h exactly on L | Stop. The design said "below the line"; it is now "at or below". |
| h exactly 35% | No stop. |
| Repeated Advances | `r` does not change. Advancing alone never adds chance. |
| Line rises (more fear) | The chance rises at the same health. She can stop on a later Advance. This is intended. |
| Line falls (better mood) | The chance falls. No new roll happens. |
| Reload | Same `r`, same result. |
| Sanctum return, then the same path | Same `r`. The guard resets, so she can stop again after a new health loss. |
| Replay of a cleared path | Same `r`. The player can learn it. |

One fact helps the build and the tests. The rule equals one hidden line per path, `T = C − sqrt(r) × (C − L)`. It lies between L and 35%, and usually nearer to L.

**Seed correction.** Use the realm seed with path `bond.health_stop.<stage_id>.<echo_id>`. This follows the `stage.escape` stream (`VentureController.gd`, `handle_return_home`). No existing draw moves.

**Exact arithmetic.** Draw `roll = randi_range(0, 9999)`. Compare with integers: `roll × ((C − L) × max)^2 < 10000 × (C × max − 100 × current)^2`. C and L are whole percents.

**Config** (`data.stages.bond_interrupt.health`): `base` 25, `floor` 12, `cap` 35, `by_vector`, `by_calling`, `by_temperament`, `afraid_points` 10, `bold_points` 6, `chance_exponent` 2 (whole number).

**Chance that she has stopped by this health.** This is a running total, not a chance per step. It assumes an unchanged mood and open gates.

| Echo | Line | 30% | 25% | 20% | 15% | 10% |
|---|---|---|---|---|---|---|
| Calm doubter | 35 | 100 | 100 | 100 | 100 | 100 |
| Frightened seeker | 32 | 100 | 100 | 100 | 100 | 100 |
| Calm carer | 25 | 25 | 100 | 100 | 100 | 100 |
| Same carer, frightened | 34 | 100 | 100 | 100 | 100 | 100 |
| Loyal guard, Standing 3 | 21 | 13 | 51 | 100 | 100 | 100 |
| Proud fighter | 12 | 5 | 19 | 43 | 76 | 100 |
| Same fighter, frightened | 19 | 10 | 39 | 88 | 100 | 100 |
| Devoted, high spirits | 12 | 5 | 19 | 43 | 76 | 100 |

Surprise comes mainly from low-line Echoes. A high-line Echo is nearly certain. I think that is correct: a careful Echo is predictable, and a proud one is not.

## 2. Corrections to my design

| Point | Correction |
|---|---|
| Enemy memory (GDD:1345) | V2-EMOTION-002 owns it, per your instruction. The repo backlog row does not mention it. It is deferred to that story. |
| V2-EMOTION-002 connection row | It also needs to know which enemy kind brought an Echo near death. This story builds nothing for that. |
| Step and current health (D-11) | A Step adds its max health points to current health, also while Out. |
| Exploit row "max health never adds current health" | That row applies only to gear, house and institution changes. It does not apply to a Step. |
| "Go back" (D-17) | Both choices stay as they work today. My B1 is closed. The new health lines stay as proposals. |
| New connection row: V2-EMOTION-004 | It builds walking away (D-16). It needs the stop cause (health) and the existing Out state. |

## 3. The eight disagreements

| # | Answer | Reason |
|---|---|---|
| 1 Full heal has no bar in the result views | **Accept** | I was wrong. Add the bar to both result views. |
| 2 The main Sanctum screen has no health bar | **Accept** | The healing must be visible. D-08 covers the party list. |
| 3 Place and order of the trial recovery | **Accept the order. Reject the popover.** | `ensure_starter_party` adds the first Echo to the party (`KeeperIntroService.gd:122`, called in `OnboardingController.gd:271,304`). So play the rise on her Departure Party row. No window opens by itself. Check that the row is visible on each supported size. |
| 4 Extract one health component | **Accept** | It follows the share-components rule. |
| 5 Fall: short pill, icon, token look, hold | **Accept** | A fall must show in the fight. The long line moves to the popover. Core sends `out_reason`. The pill word needs Jeff. |
| 6 Enemy memory owner | **Accept** | See section 2. |
| 7 The fight shows 0, then the path shows 10 | **Accept** | 10% is the true value (D-03, D-06). Show it with no rise motion. |
| 8 Low bark needs a collision rule | **Accept** | A stop must never lose its card bark. The chance rule allows a "we keep going" bark and a later stop. That reads well. Jeff decides if the bark is in this story. |

The feedback file also assumes the first Echo may not be in the party. The repo shows that she is added.

## 4. Remaining ASSUMED lines

**Answered by the repo or a decision. Close them.**

| Old line | Answer |
|---|---|
| A5 vector table against ANSWERS #82 | #82 asks only what changes a Directive. It does not limit this stop. `stop_short.identity.vector_affinity` is a precedent. |
| A6 fallen Echo stays Out on later paths | D-03 says "until the party returns to the Sanctum". The build needs a list outside one path. |
| A10 Thread rite cost | An accepted rite weaves that Thread into the Echo (`WeavingRiteService.apply_outcome`). It is a real cost. |

**Open, ranked by how much the game changes if wrong. Only Jeff can answer each one.**

| Rank | Assumption | What changes | What the repo says |
|---|---|---|---|
| 1 | The friend gate stays. D-15 says "always stops", but a friendless Echo never stops unless she is the last free one. | Early parties may never see a health stop. | The gate is built (BOND-004). D-15 does not mention it. |
| 2 | "On this path" means below the line now, plus a loss on this path. | How often hurt Echoes stop. | Silent. |
| 3 | No healing on the screen between two paths. | How long a party can chain paths. A win returns there. | D-05 does not name that screen. |
| 4 | When all fall, the party goes to the Sanctum with a compromised Thread segment. | The cost of a lost fight. | Today a lost fight can be tried again (`PendingResultService.gd:215-217`). D-03 removes every fighter, so the party must leave. The Thread cost is the open part. |
| 5 | Anchor callings hold on longer. | Which Echoes stop early. | Combat `retreat_threshold` orders them the opposite way. |
| 6 | Burns skip Out Echoes. | The health of Echoes that stayed behind. | Today they burn (`docs/bond-system.md` §6.5). |
| 7 | Stats count only through max health and archetype. | Whether courage moves the line by itself. | D-01 names stats and gives no method. |
| 8 | Bonds do not move the line. | A rival could make an Echo hold on longer. | D-01 does not list bonds. |
| 9 (new) | A replay of a path keeps the same `r`. | A replay has no new surprise. | D-15 asks only for stability across a reload. |

## OPEN — questions and assumptions

ASSUMED: The nine lines in the table above, section 4 | WHY: each is the smallest rule that fits the decisions | WRONG IF: Jeff answers otherwise.
ASSUMED: Realm seed plus stage id is the "stage seed" you meant | WHY: `stage.escape` does this | WRONG IF: a stage has its own stored seed that you want used; I did not check for one.
BLOCKED: none that stops the plan. Player lines and the fallen pill word still need Jeff's approval.
