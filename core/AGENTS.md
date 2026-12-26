# core/ — Agent Instructions

> Deterministic simulation layer. No UI node refs. No Godot scene tree calls. Pure GDScript logic.
> Full contracts: `../CONVENTIONS.md`. Full context: `../docs/CONTEXT.md`.

---

## What Goes Here

All game simulation: actor model, combat, economy, emotion, progression, realms, save, sanctum.
This layer outputs **snapshots** and **logs** — nothing else.

---

## Absolute Rules for core/

### No randomness except via CampaignSeed
```gdscript
# CORRECT
var rng = ctx.campaign_seed.derive("combat.placement.realm_01.stage_0")
var roll = rng.randi_range(1, 100)

# FORBIDDEN
var roll = randi()           # no global RNG
var roll = randf()           # no global RNG
randomize()                  # never
OS.get_unix_time()           # no real time in sim
```

### Sim tick `t` is always injected
```gdscript
# CORRECT — t injected by caller
func apply_morale_delta(echo: Dictionary, delta: int, cause: String, logger, t: int) -> void:

# FORBIDDEN — never generate t internally
func apply_morale_delta(echo: Dictionary, delta: int) -> void:
    var t = Time.get_ticks_msec()  # NO
```

### Logging via StructuredLogger — never print()
```gdscript
# CORRECT
logger.info(t, "emotion", "morale_shifted", { "echo_id": echo["id"], "delta": delta })

# FORBIDDEN
print("morale shifted")
```

### Single choke points — never bypass
- All state mutations via `FlowRuntime.dispatch(action)` — never mutate ctx directly from a state
- All Ase/Ekwan mutations via `EconomyService` — never write `save_data["economy"]` directly
- All emotion mutations via `EmotionService` (outside mid-combat direct writes)
- All saves via `SaveService` — never write save file directly

---

## Key Service Interfaces

### FlowRuntime (`runtime/FlowRuntime.gd`)
```gdscript
FlowRuntime.dispatch(action: Dictionary) -> void
FlowRuntime.boot() -> void
```
Single entry point for all game state mutations. Sets `save_request` flag — SaveService flushes once per tick.

### EconomyService (`economy/EconomyService.gd`)
```gdscript
EconomyService.spend_ase(amount, save_data, logger, t) -> bool
EconomyService.add_ase(amount, save_data, logger, t) -> void
EconomyService.can_afford_ase(amount, save_data) -> bool
EconomyService.get_ase(save_data) -> int
```

### EmotionService (`emotion/EmotionService.gd`)
```gdscript
EmotionService.init_echo(echo, logger, t) -> void        # idempotent
EmotionService.apply_morale_delta(echo, delta, cause, logger, t) -> void
EmotionService.apply_fear_delta(echo, delta, cause, fear_threshold, logger, t) -> void
EmotionService.get_morale_tier(morale_current) -> String # "inspired"/"steady"/"shaken"/"broken"
```
Mid-combat: direct dict writes only — EmotionService NOT called during combat rounds.

### CampaignSeed (`CampaignSeed.gd`)
```gdscript
CampaignSeed.derive("dot.separated.path") -> RandomNumberGenerator
```
Reserved namespaces: `campaign.starter.*`, `campaign.summon.*`, `encounter.retreat.*`

### EchoFactory (`sanctum/EchoFactory.gd`)
RNG draw order v1 **IMMUTABLE**: `rarity → calling_origin → gender → name → traits → archetype_birth → derived_stats`
Only append new draws at end. Bump version string if added.

### ActorSchema (`actors/ActorSchema.gd`)
```gdscript
ActorSchema.validate(actor) -> bool   # checks 18 REQUIRED_FIELDS
ActorSchema.get_defaults() -> Dictionary  # adds guard_state: false (runtime only)
```

### GridService (`grid/GridService.gd`)
```gdscript
GridService.chebyshev_distance(a, b) -> int  # use for range checks and AI distance
GridService.manhattan_distance(a, b) -> int  # direction heuristic only — not range checks
GridService.is_adjacent(a, b) -> bool        # Chebyshev == 1; use for melee range
GridService.move_toward(actor, target_pos, board_cfg) -> Dictionary
GridService.place_actors(echo_actors, enemy_actors, board_cfg, rng) -> void
```

### ThreadService (`progression/ThreadService.gd`)
```gdscript
ThreadService.crystallize_threads(realm_id, save_data, cfg, t, logger) -> Array
ThreadService.get_recovery_band(segments, cfg) -> String  # "strong"/"compromised"/"weak"
ThreadService.add_thread(save_data, realm_id, index, run_index, virtue, quality_tier) -> Dictionary  # the only intake: arrived_seq, loose_ticks 0, unique id
ThreadService.reserve_cap(threads_cfg, continuity_cfg, save_data) -> int  # max(base_reserve_cap, cap_by_band[band], cap_high_water); pure read
ThreadService.cap_for(save_data, config_service) -> int  # reserve_cap for a caller that holds the ConfigService
ThreadService.held_ids(threads, cap) -> Array  # first `cap` ids by arrived_seq
ThreadService.loose_ids(threads, cap) -> Array  # every id after the first `cap`
ThreadService.reserve_view(threads, cap, threads_cfg) -> Dictionary  # held/loose entries and counts for snapshots; never writes
ThreadService.loose_step(thread, threads_cfg) -> String  # "loose" | "last_step"
ThreadService.last_forgiven(sanctum) -> Dictionary  # last forgiven ledger entry, or {}
ThreadService.advance_reserve_loose(save_data, trigger_id, cfg, t, logger) -> Dictionary  # one loss tick; ignores a repeat of the LAST token; only the debug command calls it
ThreadService.note_weave_outcome(save_data, outcome, threads_cfg) -> void  # Accept/Reject (and a limited Defer) skip the next tick
```
Call order: `RealmService.contribute_segment()` BEFORE `advance_stage()`. Then `crystallize_threads()` AFTER realm confirmed complete.

---

## Actor Dict Rules

Actor dicts are **read-only views** — always deep-copied at construction.

```gdscript
# CORRECT — top-level fields
var hp = actor["current_hp"]
var spd = actor["speed"]

# WRONG — these are NOT inside stats
var hp = actor["stats"]["current_hp"]
```

18 REQUIRED_FIELDS: `id`, `name`, `rarity`, `rank`, `calling_origin`, `stats` (sub-dict with 7 fields), `traits`, `xp_total`, `level`, `actor_type`, `current_hp`, `speed`, `morale`, `fear`, `is_structure`, `is_dead`, `death_round`, `grid_pos`, `resilience_traits`, `leadership_traits`

**Absolute Fear Rule:** `fear ≥ 80` → actor refuses to act. Veteran+ last-echo-standing raises threshold to 88; Elite to 95. `suppress_panic_spiral` adds +5 on top. After 2 refusals in a row the Echo acts for 2 turns (`refusal_max_in_row`, `refusal_free_turns`).

---

## Adding a New Service

1. Create `XxxService.gd` in appropriate `core/` subdirectory
2. Expose via `FlowContext` or inject via constructor — never accessed directly from UI
3. All mutations dispatched via `FlowRuntime.dispatch()` — no direct state writes from UI
4. Write deterministic unit tests in `tests/XxxTests.gd`
5. Add to test runner registration

---

## Adding a New Flow State

1. Add ID constant to `FlowStateIds.gd`
2. Create `FlowXxxState.gd` in `core/state/flow/states/`
3. Implement: `enter(ctx)`, `handle(ctx, action)`, `static func build_snapshot(ctx) -> Dictionary`
4. Register in `FlowStateMachine.gd`
5. Route in `AppRoot.gd` or appropriate shell
6. Write tests

---

## Save Data Shape (top-level keys)

```
schema_version / first_boot / meta / campaign / flow / economy / sanctum / stage_context
```

Inside `sanctum`:
- `threads: []` — Thread dicts `{ id, virtue, quality_tier, realm_id, run_index }`
- `bonds: []` — Pair records `{ actor_a, actor_b, strength, events, event_keys, marks, mark_seq?, last_changed_t, met }` (`BondService.new_pair_record`). `met` = `{ source, t }` or `{}`; it replaced `party_encounters`.
- `vows: {}` — Vow dicts keyed by vow_id
- `active_vow: {}` — Current active vow or `{}`

Additive-only. Never remove or rename fields.
