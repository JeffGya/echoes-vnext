# core/ — Agent Instructions

Deterministic simulation layer. No UI node refs, no scene tree calls. It outputs snapshots and logs. The root `AGENTS.md` rules apply; contracts are in `../CONVENTIONS.md` (find sections with `../docs/canon-index.md`). Read service signatures in the code.

---

## Determinism and choke points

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

## Rules the code does not show

- **Realm progress order:** `RealmService.contribute_segment()` before `advance_stage()`. Call `ThreadService.crystallize_threads()` only after the Realm is confirmed complete.
- **Mid-combat:** `EmotionService` is not called during combat rounds; write the dict directly.
- **EchoFactory RNG draw order v1 is fixed:** `rarity → calling_origin → gender → name → traits → archetype_birth → derived_stats`. Append new draws at the end and bump the version.
- **Reserved seed namespaces:** `campaign.starter.*`, `campaign.summon.*`, `encounter.retreat.*`.
- **Grid:** range checks and AI distance use `GridService.chebyshev_distance`. `manhattan_distance` is a direction heuristic only.
- **Actor dicts** are read-only deep copies. `current_hp`, `speed`, `morale` and `fear` are top-level, not inside `stats`. `ActorSchema.validate()` checks the required fields.
- **Absolute Fear Rule:** `fear >= 80` makes an actor refuse to act. Veteran+ last Echo standing raises the threshold to 88, Elite to 95. `suppress_panic_spiral` adds 5. After 2 refusals in a row the Echo acts for 2 turns (`refusal_max_in_row`, `refusal_free_turns`). Values are tuned in `data/balance.json`.
- **Save data is additive only.** `SaveSchema.gd` holds the shape.

---

## Adding things

Checklists for a flow state, action, service and test suite: `../docs/skills/godot-echoes-dev.md`.
