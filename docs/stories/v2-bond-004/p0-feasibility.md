# V2-BOND-004 P0: feasibility findings (mechanics-developer, read-only, 2026-12-11)

Notes file; cleaned up at Phase E. Evidence is file:line from the agent's report.

| Item | Answer | Status |
|---|---|---|
| a. stamp and pack shrink | Possible with no moved value and no seed change. Stamp as specified has almost no effect (a-4). | NEEDS JEFF |
| b. on-path consumable | None exists. | CLEAR |
| c. ally edges after promotion | Orphaned: edges sit under `ally_<contact_id>`, promotion mints `echo_%04d` and moves nothing. | Phase B decision |
| d. benched Echo | One file, two loops (`EncounterSetupService.gd:216-222, 226-233`). Stipend and rank tallies break. | NEEDS JEFF |
| e. refusal getter | None. Inline in `ActorStateMachine.gd:219-249`. Owner: static fn on `MaturityExpressionService`. | NEEDS JEFF (new step C0) |
| f. popup vs bond stop | No guard. `disabled` is snapshot-only; dispatch does not enforce it. | NEEDS JEFF |
| g. forced leave, soft defeat | Parts reusable; one extraction; `stage_defeat_shared` has no production caller; Thread segment permanent per stage. | NEEDS JEFF |
| h. tending Advance | Set `commitment_depth = 0` while a counter is armed; `turn_count` rises normally. | CLEAR |
| i. action count | 96. Extra pin: `tests/StageHazardEffectsTests.gd:570-571`; `FlowTransactionTests.gd:30, 40, 296`; docs AGENTS.md:293, CONVENTIONS.md:1403, MEMORY.md, integration-map. No fingerprint pins the count. | CLEAR |
| j. fingerprint | Unchanged if keys appear only while pending. Traps: unconditional `data` key; always-present disabled slots; new keys in `data.stages.presentation` or `data.ui.camera_shake`. | CLEAR |

## Key facts
- Stamp: add a 4th map to `StageExposureMap.price_map` only (not `build`, which feeds the pause check). Store `{col,row,value,expires_turn}` in `explore_map.exposure_stamps`; filter at read. Call sites `StageExploreTurnService.gd:259, 406, 421`, `StageCounterfactualService.gd:56-58`.
- Session reset (`FlowStageExploreState.gd:99-126`) drops unknown `explore_map` keys. Copy each new key only if the old map has it (pending_bond_interrupt, exposure_stamps, cooldown stamp, tending counter, benched ids). Follow the `carry_journey` rule.
- Pack loss: one negative "loss" row per rescue (id `rescue:<turn>:<echo>`, source `loss`) through a dedicated `EarningsService` writer. Must be in `ids` so `settle_leave` settles it. Do not add `loss` to the `plan()` sources map. Rounding: base units, replay factor 0.35 can make "at least 1" display 0.
- Escape seed `"stage.escape.%s.%d"` reads `turn_count` (`VentureController.gd:342`); packs and stamp cannot touch it. Settle seed `"stage.settle.%s.%d.%d"`: nothing-new case skips the draw only on its own stream.
- Combat spawn loops: skip a benched Echo in BOTH. Stipend/rank: add benched to `started` and `alive` (`StageSettlementService.gd:276-296`, `FlowEncounterState.gd:140-148`, `RewardCalc.echo_tally`). Pickup chooser can pick a benched Echo (`PickupEventService.gd:106-114`).
- Refusal level: C0 = extract `MaturityExpressionService.refusal_threshold(...)`; `ActorStateMachine` calls it; no fingerprint may move (opus proof). Path passes `last_echo_standing=false`.
- Order: bond stop evaluated once per Advance after the walk loop, before the arrival check; popup returns on the next Advance (needs a probe). Guard needed inside `handle_advance_turn`.
- Forced leave: extract `VentureController.gd:366-388` into a private `_finish_leave`; no escape roll. Soft defeat card needs `PendingResultService.classify` change and `bond_outcome` pass-through (`:351`). `stage_defeat_shared` (-3) must be a BondService situation taking party ids. Thread: `RealmService.contribute_segment(flow_ctx, "C", ...)` gives compromised; first segment per `stage_index` is final (`RealmService.gd:332-338`).
- Probes needed in Godot: distance-0 targeting (f), depth-0 snapshot clamp (h), ally edges (c).
