# Canon Index — look up, then read only that range

**Grep this file; do not read it.** One lookup costs ~50 tokens:

```bash
grep -i "snapshot shape" docs/canon-index.md   # -> | `79-89` | ... | Snapshot Shape |
sed -n '79,89p' CONVENTIONS.md                  # read ONLY the range the lookup returned
```

Use the range the lookup actually returns. The two steps are one operation — a hardcoded range
from a different section defeats the point.

**Never read `CONVENTIONS.md` or the Working GDD end to end** — ~43,000 tokens each. They will
exhaust an agent's budget before it does any work. `~tok` below is the cost of one section alone.

## CONVENTIONS.md  (47,787 tokens total)

| lines | ~tok | section |
|---|---|---|
| `1-7` | 51 | Echoes vNext — Conventions & Contracts |
| `8-22` | 182 | &nbsp;&nbsp;V2 Migration in Progress (Alignment Wave — started 2026-04-06) |
| `23-24` | 10 | &nbsp;&nbsp;Architecture Principles (Non-Negotiable) |
| `25-30` | 82 | &nbsp;&nbsp;&nbsp;&nbsp;Determinism |
| `31-35` | 66 | &nbsp;&nbsp;&nbsp;&nbsp;Code Boundaries |
| `36-41` | 76 | &nbsp;&nbsp;&nbsp;&nbsp;Single Choke Points |
| `42-49` | 138 | &nbsp;&nbsp;&nbsp;&nbsp;Save Discipline |
| `50-55` | 58 | &nbsp;&nbsp;&nbsp;&nbsp;Naming Conventions |
| `56-76` | 671 | &nbsp;&nbsp;&nbsp;&nbsp;Reachability (added V2-PROG-012 — every new derived value, config key, or seam) |
| `77-78` | 4 | &nbsp;&nbsp;Core Contracts |
| `79-89` | 82 | &nbsp;&nbsp;&nbsp;&nbsp;Snapshot Shape |
| `90-101` | 90 | &nbsp;&nbsp;&nbsp;&nbsp;Action Shape |
| `102-113` | 139 | &nbsp;&nbsp;&nbsp;&nbsp;Slot-Keyed Actions (Feb 2026 — REQUIRED for all bespoke screens) |
| `114-131` | 236 | &nbsp;&nbsp;&nbsp;&nbsp;Bespoke Screen Contract (UI-001) |
| `132-151` | 282 | &nbsp;&nbsp;&nbsp;&nbsp;Shell Routing Model (INFRA-001) |
| `152-269` | 1628 | &nbsp;&nbsp;&nbsp;&nbsp;Responsive UI, Safe Area, and Layer Contract |
| `270-278` | 68 | &nbsp;&nbsp;&nbsp;&nbsp;State Machine Transition Logging (required for all SM transitions) |
| `279-280` | 4 | &nbsp;&nbsp;System Contracts |
| `281-286` | 102 | &nbsp;&nbsp;&nbsp;&nbsp;CampaignSeed (`core/CampaignSeed.gd`) |
| `287-293` | 235 | &nbsp;&nbsp;&nbsp;&nbsp;FlowRuntime + FlowContext (`core/runtime/FlowRuntime.gd` + `core/state/flow/FlowContext.gd`) |
| `294-321` | 446 | &nbsp;&nbsp;&nbsp;&nbsp;Actor Contract (`core/actors/`) |
| `322-336` | 437 | &nbsp;&nbsp;&nbsp;&nbsp;BehaviorModule (`core/actors/BehaviorModule.gd`) |
| `337-378` | 1152 | &nbsp;&nbsp;&nbsp;&nbsp;MaturityExpressionService — Hidden Autonomy Outputs + Divergence Contract (`core/actors/MaturityExpressionService.gd`, `core/actors/DivergenceDetector.gd`) — V2-PROG-012 |
| `379-418` | 799 | &nbsp;&nbsp;&nbsp;&nbsp;EmotionService (`core/emotion/EmotionService.gd`) |
| `419-439` | 485 | &nbsp;&nbsp;&nbsp;&nbsp;LeadershipEmotionService (`core/combat/LeadershipEmotionService.gd`) |
| `440-442` | 148 | &nbsp;&nbsp;&nbsp;&nbsp;EmotionRecoveryService (`core/emotion/EmotionRecoveryService.gd`) |
| `443-457` | 644 | &nbsp;&nbsp;&nbsp;&nbsp;GridService (`core/grid/GridService.gd`) |
| `458-537` | 3997 | &nbsp;&nbsp;&nbsp;&nbsp;Combat resolution modes & boards (V2-STAGE-004 P3a) |
| `538-599` | 3290 | &nbsp;&nbsp;&nbsp;&nbsp;V2-STAGE-004 Phase 4 — Conversation→Combat Seams, Earned Return Recruitment & Contribution Ledger (STORY NOW DONE) |
| `600-624` | 682 | &nbsp;&nbsp;&nbsp;&nbsp;SanctumLayoutService (`core/sanctum/SanctumLayoutService.gd`) |
| `625-678` | 1100 | &nbsp;&nbsp;&nbsp;&nbsp;BondService (`core/sanctum/BondService.gd`) |
| `679-711` | 1105 | &nbsp;&nbsp;&nbsp;&nbsp;VowService (`core/sanctum/VowService.gd`) |
| `712-728` | 307 | &nbsp;&nbsp;&nbsp;&nbsp;ThreadService (`core/progression/ThreadService.gd`) |
| `729-749` | 541 | &nbsp;&nbsp;&nbsp;&nbsp;WeavingRiteService (`core/progression/WeavingRiteService.gd`) |
| `750-789` | 649 | &nbsp;&nbsp;&nbsp;&nbsp;CombatState (`core/combat/CombatState.gd`) |
| `790-855` | 4803 | &nbsp;&nbsp;&nbsp;&nbsp;Shared Movement Contract, Pressure + Route-Arbitration Foundation (V2-COMBAT-002 Slices 1–5) |
| `856-900` | 813 | &nbsp;&nbsp;&nbsp;&nbsp;Save Schema (`core/save/SaveSchema.gd` + `SaveService.gd`) |
| `901-927` | 595 | &nbsp;&nbsp;&nbsp;&nbsp;ContinuityService (`core/sanctum/ContinuityService.gd`) — V2-CONTINUITY-001 |
| `928-938` | 270 | &nbsp;&nbsp;&nbsp;&nbsp;Economy Settlement (`core/economy/EconomyService.gd` + `EconomyAccrualService.gd`) |
| `939-968` | 720 | &nbsp;&nbsp;&nbsp;&nbsp;DirectiveService (`core/directives/DirectiveService.gd`) — V2 (V2-DIRECTIVE-001) |
| `969-1008` | 5179 | &nbsp;&nbsp;&nbsp;&nbsp;Stage Exploration — Terrain, Traversal & Fog-of-War (V2-STAGE-004 Phase 2 + 2.5 + 5) |
| `1009-1032` | 1988 | &nbsp;&nbsp;Per-Screen Snapshot Summaries |
| `1033-1034` | 5 | &nbsp;&nbsp;Flow Architecture |
| `1035-1041` | 42 | &nbsp;&nbsp;&nbsp;&nbsp;Macro Loop |
| `1042-1044` | 44 | &nbsp;&nbsp;&nbsp;&nbsp;Save Triggers (no manual save in MVP) |
| `1045-1053` | 75 | &nbsp;&nbsp;&nbsp;&nbsp;Encounter Resolution |
| `1054-1135` | 3342 | &nbsp;&nbsp;Action Type Registry |
| `1136-1157` | 342 | &nbsp;&nbsp;Log Event Type Registry |
| `1158-1174` | 236 | &nbsp;&nbsp;Summoning Contract |
| `1175-1176` | 7 | &nbsp;&nbsp;Decisions Made vs Deferred |
| `1177-1233` | 5054 | &nbsp;&nbsp;&nbsp;&nbsp;Made (locked) |
| `1234-1329` | 3395 | &nbsp;&nbsp;&nbsp;&nbsp;V2-STAGE-001 + V2-STAGE-002 — Stage Exploration + Objective Taxonomy |
| `1330-1338` | 183 | &nbsp;&nbsp;&nbsp;&nbsp;Deferred |
| `1339-1342` | 45 | &nbsp;&nbsp;Item Containers, Item Text and One-Shot Snapshot Fields (V2-ITEM-001a) |
| `1343-1350` | 270 | &nbsp;&nbsp;&nbsp;&nbsp;Player-facing item text (ANSWERS #89, decisions D-49, D-51) |
| `1351-1361` | 322 | &nbsp;&nbsp;&nbsp;&nbsp;Slot model of the item containers |
| `1362-1370` | 269 | &nbsp;&nbsp;&nbsp;&nbsp;One-shot snapshot field pattern |
| `1371-1377` | 211 | &nbsp;&nbsp;&nbsp;&nbsp;Panels are UI-local state, not flow states |
| `1378-1389` | 910 | &nbsp;&nbsp;&nbsp;&nbsp;Recipe price records (`core/economy/RecipeCostService.gd`) |
| `1390-1394` | 273 | &nbsp;&nbsp;&nbsp;&nbsp;Thread rope lane (V2-WEAVE-003, D-53) |
| `1395-1397` | 266 | &nbsp;&nbsp;&nbsp;&nbsp;Zoom cards (V2-WEAVE-003, D-54) |
| `1398-1404` | 740 | &nbsp;&nbsp;&nbsp;&nbsp;Thread moments (D-55) |
| `1405-1409` | 236 | &nbsp;&nbsp;&nbsp;&nbsp;Keeper intro Thread and approved Thread copy (V2-WEAVE-003, D-41d, S12) |
| `1410-1421` | 818 | &nbsp;&nbsp;&nbsp;&nbsp;Pickup event (V2-ITEM-001b) |
| `1422-1437` | 1413 | &nbsp;&nbsp;&nbsp;&nbsp;Stage hazards (V2-STAGE-010) |
| `1438-1523` | 2062 | &nbsp;&nbsp;&nbsp;&nbsp;Bond stop on the path (V2-BOND-004) |
| `1438-1523` | 2123 | &nbsp;&nbsp;&nbsp;&nbsp;Bond stop on the path (V2-BOND-004) |

## docs/Echoes vNext Working GDD.md  (41,923 tokens total)

| lines | ~tok | section |
|---|---|---|
| `1-14` | 201 | Echoes vNext GDD V2.5 |
| `15-26` | 103 | 1. What This Document Is |
| `27-43` | 316 | &nbsp;&nbsp;1.1 V2.5 amendment scope and evidence |
| `44-47` | 120 | 2. Core Concept |
| `48-55` | 60 | &nbsp;&nbsp;Short player-facing pitch |
| `56-65` | 81 | 3. Story Backbone |
| `66-79` | 87 | &nbsp;&nbsp;Anansi’s role |
| `80-96` | 154 | &nbsp;&nbsp;Cultural intent |
| `97-98` | 7 | 4. Player Role and Fantasy |
| `99-108` | 58 | &nbsp;&nbsp;Player role |
| `109-114` | 40 | &nbsp;&nbsp;Primary fantasy |
| `115-124` | 72 | &nbsp;&nbsp;Secondary fantasies |
| `125-132` | 59 | 5. Sanctum and Realms |
| `133-147` | 102 | &nbsp;&nbsp;Sanctum |
| `148-160` | 92 | &nbsp;&nbsp;Realms |
| `161-173` | 95 | &nbsp;&nbsp;Balance target |
| `174-186` | 79 | 6. Echoes as Returning Names |
| `187-215` | 155 | &nbsp;&nbsp;What “becoming whole” should mean |
| `216-217` | 5 | 7. Design Priorities |
| `218-227` | 103 | &nbsp;&nbsp;7.1 Stolen stories are the true progression spine |
| `228-243` | 105 | &nbsp;&nbsp;7.2 Relationships are core progression, not flavor |
| `244-260` | 239 | &nbsp;&nbsp;7.3 Guidance over control must stay playable |
| `261-272` | 68 | &nbsp;&nbsp;7.4 Myth must be systemic |
| `273-279` | 47 | &nbsp;&nbsp;7.5 The game must steer, not restart |
| `280-295` | 114 | 8. vNext Principles To Preserve |
| `296-299` | 41 | 9. Existing vNext Systems To Keep Available |
| `300-307` | 42 | &nbsp;&nbsp;Flow and UI structure |
| `308-316` | 43 | &nbsp;&nbsp;Sanctum layer |
| `317-324` | 34 | &nbsp;&nbsp;Realm and tactical layer |
| `325-332` | 47 | &nbsp;&nbsp;Echo progression layer |
| `333-344` | 67 | &nbsp;&nbsp;Economy and support systems |
| `345-348` | 22 | 10. Immediate Design Consequences |
| `349-352` | 45 | &nbsp;&nbsp;10.1 Storyweight is no longer generic progression |
| `353-356` | 29 | &nbsp;&nbsp;10.2 Bonds are part of wholeness |
| `357-360` | 27 | &nbsp;&nbsp;10.3 Vectors are part of self-shape |
| `361-364` | 30 | &nbsp;&nbsp;10.4 Callings are remembered or claimed identity |
| `365-368` | 33 | &nbsp;&nbsp;10.5 Mythic status is a narrative-mechanical threshold |
| `369-382` | 57 | &nbsp;&nbsp;10.6 Recovered stories must have visible consequences |
| `383-388` | 64 | 11. The Wholeness Model |
| `389-405` | 98 | &nbsp;&nbsp;11.1 Core principle |
| `406-447` | 497 | &nbsp;&nbsp;11.2 What an Echo is at summon |
| `448-475` | 145 | &nbsp;&nbsp;11.3 What restores wholeness |
| `476-1223` | 7592 | &nbsp;&nbsp;11.4 The six layers of wholeness |
| `1224-1446` | 2703 | &nbsp;&nbsp;11.5 System mapping to current vNext work |
| `1447-1465` | 96 | &nbsp;&nbsp;11.6 Wholeness is social, not only individual |
| `1466-1482` | 128 | &nbsp;&nbsp;11.7 What a “whole” Echo is |
| `1483-1668` | 1712 | &nbsp;&nbsp;11.8 What makes an Echo mythic |
| `1669-1685` | 102 | &nbsp;&nbsp;11.9 Design constraints for implementation |
| `1686-1710` | 100 | &nbsp;&nbsp;11.10 What this means for future sections |
| `1711-1723` | 71 | 12. The Weave System |
| `1724-1791` | 475 | &nbsp;&nbsp;12.1 Core terms |
| `1792-1801` | 67 | &nbsp;&nbsp;12.2 High-level structure |
| `1802-1830` | 130 | &nbsp;&nbsp;12.3 Progression model choice |
| `1831-1836` | 42 | 13. Thread Domains and Structure |
| `1837-1849` | 36 | &nbsp;&nbsp;13.1 Current Thread domains |
| `1850-1879` | 247 | &nbsp;&nbsp;13.2 What a Thread is as a design object |
| `1880-1898` | 166 | &nbsp;&nbsp;13.3 Expression families within a virtue |
| `1899-1911` | 114 | &nbsp;&nbsp;13.4 Why Threads are Realm-aligned |
| `1912-1920` | 54 | &nbsp;&nbsp;13.5 Virtue pattern |
| `1921-1974` | 345 | &nbsp;&nbsp;13.6 Current restore / pressure direction |
| `1975-2023` | 374 | &nbsp;&nbsp;13.7 Working virtue affinity map |
| `2024-2059` | 219 | &nbsp;&nbsp;13.8 Hidden virtue temperament profile |
| `2060-2066` | 61 | 14. Thread Recovery and the Weaving Rite |
| `2067-2085` | 179 | &nbsp;&nbsp;14.1 Realm recovery track |
| `2086-2097` | 105 | &nbsp;&nbsp;14.2 Why partial recoveries are not inventory items |
| `2098-2118` | 222 | &nbsp;&nbsp;14.3 Segment quality and Realm performance |
| `2119-2142` | 226 | &nbsp;&nbsp;14.4 From Realm recovery to full Threads |
| `2143-2166` | 201 | &nbsp;&nbsp;14.5 Omen rites and preview use |
| `2167-2179` | 152 | &nbsp;&nbsp;14.6 High-level flow |
| `2180-2232` | 467 | &nbsp;&nbsp;14.7 Threads in reserve |
| `2233-2254` | 171 | &nbsp;&nbsp;14.8 Resonance and contest |
| `2255-2284` | 284 | &nbsp;&nbsp;14.9 Detrimental effects for non-chosen Echoes |
| `2285-2305` | 122 | 15. Thread Integration Outcomes |
| `2306-2315` | 37 | &nbsp;&nbsp;15.1 Accept |
| `2316-2334` | 116 | &nbsp;&nbsp;15.2 Partially Integrate |
| `2335-2360` | 170 | &nbsp;&nbsp;15.3 Reject |
| `2361-2409` | 454 | &nbsp;&nbsp;15.4 Distort |
| `2410-2428` | 137 | &nbsp;&nbsp;15.4.1 What distortion is allowed to touch |
| `2429-2446` | 108 | &nbsp;&nbsp;15.4.2 Distortion structure per event |
| `2447-2465` | 217 | &nbsp;&nbsp;15.4.3 Distortion severity and persistence |
| `2466-2477` | 106 | &nbsp;&nbsp;15.4.4 Preferred remedy logic |
| `2478-2555` | 310 | &nbsp;&nbsp;15.4.5 Priority distortion families |
| `2556-2573` | 225 | &nbsp;&nbsp;15.4.6 Distortion in ongoing play |
| `2574-2593` | 141 | &nbsp;&nbsp;15.5 Defer |
| `2594-2616` | 189 | &nbsp;&nbsp;15.6 Remedy and recovery direction |
| `2617-2622` | 46 | 16. Readiness, Resolution, and Ambiguity |
| `2623-2631` | 40 | &nbsp;&nbsp;16.1 Why clue-based readability |
| `2632-2660` | 227 | &nbsp;&nbsp;16.2 Rite phases: invitation and resolution |
| `2661-2698` | 254 | &nbsp;&nbsp;16.3 Hidden resolution order |
| `2699-2713` | 151 | &nbsp;&nbsp;16.4 Current readiness factors and priority |
| `2714-2731` | 218 | &nbsp;&nbsp;16.5 Outcome tendencies |
| `2732-2793` | 444 | &nbsp;&nbsp;16.6 Player-facing clue surface |
| `2794-2818` | 131 | &nbsp;&nbsp;16.7 Weaving Rite aftermath |
| `2819-2892` | 582 | &nbsp;&nbsp;16.8 Repeated virtue Threads |
| `2893-2916` | 168 | &nbsp;&nbsp;16.9 What balancing support means |
| `2917-2929` | 152 | &nbsp;&nbsp;16.10 Resistance to balancing Threads |
| `2930-2948` | 140 | &nbsp;&nbsp;16.11 Visible player-facing consequences |
| `2949-2973` | 246 | &nbsp;&nbsp;16.12 Relation to mythic shaping |
| `2974-2979` | 40 | 17. Fear and Morale in the Weave |
| `2980-2989` | 49 | &nbsp;&nbsp;17.1 Fear |
| `2990-3001` | 70 | &nbsp;&nbsp;17.2 Morale |
| `3002-3011` | 43 | &nbsp;&nbsp;17.3 Why this matters |
| `3012-3017` | 42 | 18. Continuity: Sanctum Progression |
| `3018-3038` | 134 | &nbsp;&nbsp;18.1 What Continuity measures |
| `3039-3065` | 221 | &nbsp;&nbsp;18.2 What Continuity should not be |
| `3066-3094` | 254 | &nbsp;&nbsp;18.3 Feed sources currently agreed |
| `3095-3206` | 797 | &nbsp;&nbsp;18.4 One visible spine, hidden sublayers |
| `3207-3230` | 215 | &nbsp;&nbsp;18.5 Buildings, rooms, and institutions |
| `3231-3310` | 821 | &nbsp;&nbsp;18.6 Unlock logic |
| `3311-3328` | 187 | &nbsp;&nbsp;18.7 Virtue-shaped development |
| `3329-3340` | 138 | &nbsp;&nbsp;18.8 High Continuity through different house shapes |
| `3341-3358` | 150 | &nbsp;&nbsp;18.9 Fraying, stagnation, and damage |
| `3359-3370` | 97 | &nbsp;&nbsp;18.10 What Continuity primarily unlocks |
| `3371-3393` | 224 | &nbsp;&nbsp;18.11 Mythic Echoes and Continuity |
| `3394-3407` | 100 | &nbsp;&nbsp;18.12 Open Continuity questions |
| `3408-3418` | 108 | 19. Currencies, Items, and Equipment |
| `3419-3457` | 213 | &nbsp;&nbsp;19.1 Core economy split |
| `3458-3519` | 623 | &nbsp;&nbsp;19.2 Currency roles |
| `3520-3534` | 105 | &nbsp;&nbsp;19.3 Item categories and slots |
| `3535-3579` | 301 | &nbsp;&nbsp;19.4 Item role by category |
| `3580-3599` | 116 | &nbsp;&nbsp;19.5 Item sources and cadence |
| `3600-3618` | 154 | &nbsp;&nbsp;19.6 Crafting and upgrade baseline |
| `3619-3645` | 189 | &nbsp;&nbsp;19.7 Anti-hoarding structure |
| `3646-3660` | 141 | &nbsp;&nbsp;19.8 Claimed gear and emotional attachment |
| `3661-3678` | 161 | &nbsp;&nbsp;19.9 Relics and remembrance |
| `3679-3692` | 74 | &nbsp;&nbsp;19.10 Open economy questions |
| `3693-3703` | 121 | 20. Starter Flow, Tutorial, and Early Game |
| `3704-3723` | 112 | &nbsp;&nbsp;20.1 Opening design goals |
| `3724-3748` | 149 | &nbsp;&nbsp;20.2 Starting state |
| `3749-3765` | 169 | &nbsp;&nbsp;20.3 Opening sequence |
| `3766-3777` | 114 | &nbsp;&nbsp;20.4 First rite and first player choice |
| `3778-3802` | 210 | &nbsp;&nbsp;20.5 Tutorial mini-trial |
| `3803-3822` | 163 | &nbsp;&nbsp;20.6 Starter Realm |
| `3823-3841` | 170 | &nbsp;&nbsp;20.7 First proper Realm stage |
| `3842-4007` | 1744 | &nbsp;&nbsp;20.8 Stage structure, scouting, and reruns |
| `4008-4023` | 111 | &nbsp;&nbsp;20.9 First-stage hidden information |
| `4024-4100` | 524 | &nbsp;&nbsp;20.10 Failure and withdrawal in early stage play |
| `4101-4119` | 128 | &nbsp;&nbsp;20.11 Directives in the opening slice |
| `4120-4139` | 197 | &nbsp;&nbsp;20.12 Summoning unlock timing |
| `4140-4156` | 119 | &nbsp;&nbsp;20.13 First social beat |
| `4157-4176` | 149 | &nbsp;&nbsp;20.14 First 30 minutes target |
| `4177-4193` | 146 | &nbsp;&nbsp;20.15 Early-game unlock layering |
| `4194-4209` | 160 | &nbsp;&nbsp;20.16 Opening slice and foundation implications |
| `4210-4456` | 2790 | &nbsp;&nbsp;20.17 Current foundation cutline |
| `4457-4471` | 99 | 21. Remaining Open Questions |
| `4472-4481` | 55 | &nbsp;&nbsp;21.1 Early economy and inventory pressure |
| `4482-4491` | 100 | &nbsp;&nbsp;21.2 Sanctum incidents, routines, and institutions |
| `4492-4502` | 154 | &nbsp;&nbsp;21.3 Behavior and autonomy pressure-testing |
| `4503-4511` | 99 | &nbsp;&nbsp;21.4 Thread reserve, rite surfacing, and integration tuning |
| `4512-4519` | 91 | &nbsp;&nbsp;21.5 Continuity milestones and institution cadence |
| `4520-4527` | 83 | &nbsp;&nbsp;21.6 Mythic and high-end progression |
| `4528-4541` | 104 | &nbsp;&nbsp;21.7 Final stretch sequence |
| `4542-4561` | 169 | 22. Current Build Reality (April 4, 2026) |
| `4562-4578` | 155 | &nbsp;&nbsp;22.1 Current playable loop in the build |
| `4579-4598` | 290 | &nbsp;&nbsp;22.2 Systems already real enough to design around |
| `4599-4611` | 147 | &nbsp;&nbsp;22.2.1 Technical rails to accept as implementation infrastructure |
| `4612-4630` | 363 | &nbsp;&nbsp;22.3 Highest mismatches between target fantasy and current build |
| `4631-4661` | 394 | &nbsp;&nbsp;22.4 Foundation cutline and first-session proof |
| `4662-4680` | 209 | &nbsp;&nbsp;22.5 Systems that should be treated as post-foundation expansion |
| `4681-4684` | 31 | 23. Immediate Steering Priorities |
| `4685-4703` | 156 | &nbsp;&nbsp;23.1 What should be strengthened first |
| `4704-4718` | 182 | &nbsp;&nbsp;23.2 Current implementation steering rule |
| `4719-4733` | 144 | &nbsp;&nbsp;23.3 Current design warning |

