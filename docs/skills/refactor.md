# Extraction and refactor rules

Read before you move or split code. Learned in V2-INFRA-003 (`FlowRuntime.gd`, 10,061 to 1,972 lines).

### Extract shared services BEFORE the controllers that need them
Dependencies point from controllers to services, so services must exist first. If you extract a
controller while a helper it needs is still private on `FlowRuntime`, that controller has no legal
option — reaching back is forbidden, and so is duplicating. It will invent a workaround.

### A helper used by two or more domains has an owner. Find it.
- Reads a named subtree of `balance.json` → a static getter on `ConfigService`, beside
  `get_bond_thresholds_cfg` and friends. **Not** on a pure domain service: `EmotionService`,
  `BondService` and `MaturityExpressionService` all document that they never read
  `ConfigService` and only accept passed-in dicts. Giving them one breaks their own invariant.
- Reads save data for a domain → a **static** function on that domain's service.
- Wraps a domain class → a service placed **beside** that class
  (`VowConsequenceService` with `VowService`, `NarrativeVoiceService` with `ShoutBank`).

### Never duplicate a helper. Never substitute a lookalike API either.
Copying is banned — two copies drift. But the second-order mistake is worse: when copying is
forbidden, the tempting move is to reach for an existing public API that *looks* equivalent.
A real example: `_get_active_party_echoes()` (a pure `.get()` read, roster order) was swapped for
`SanctumService.new(save_data).get_party_actors()`. That changed iteration order, changed the data
shape, and introduced a **constructor that can write to save data**. Every test still passed.

If a helper has no clean owner, **stop and report a blocker.** Do not work around it.

### Constructing a service can mutate. Prefer static reads.
`SanctumService.new(save_ref)` builds `SanctumState`, which can call
`_ensure_sanctum_dict_exists()` and write to `save_data`. Never construct a service merely to read.
Use a static reader, or add one.

### Controllers vs services
- **Controller** — owns dispatched actions for one domain. Returns a `FlowActionOutcome` describing
  transition / snapshot / save intent. `FlowRuntime.dispatch()` applies that intent. Give it no
  `flow_machine`, so it *cannot* transition by itself.
- **Service** — consequence hooks and shared logic called from several domains. Any controller or
  service may call it.
- **Controllers must never call one another.** If two controllers need the same behaviour, it is a
  service.
- Neither may call `SaveService`. Request a save with `flow_ctx.request_save(reason)`.

### Tests that reach in by string name break silently
`runtime.call("_private_name", …)` is invisible to `--check-only`, so moving that method fails only
at runtime. Find these before extracting, and **rewrite the call site in the same change**. Do not
leave a delegating shim on `FlowRuntime` — a shim keeps the test green while proving nothing.
