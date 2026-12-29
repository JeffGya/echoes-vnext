# Echoes vNext — Conventions & Contracts

> Bird's eye view of architecture choices made and choices deferred.
> Full codebase status: see `MEMORY.md`. Game design intent: use the `echoes-sankofa-gdd` skill.

---

## V2 Migration in Progress (Alignment Wave — started 2026-04-06)

The codebase is currently being migrated from V1 design idioms to V2 canonical design.
This file still documents V1 contracts — **the live running code**. As each system story ships,
its section here will be updated to reflect V2 truth.

**Migration map:** `docs/v2-migration-map.md` — authoritative domain-by-domain map of V1 → V2 targets.

**Terminology reminder:**
- `rank` / `level` / `xp_total` are V1 internal aliases — V2 player-facing terms are `Standing`, `Step`, `Storyweight`
- 4 legacy vectors (`protector`, `vanguard`, `seeker`, `pillar`) are being replaced by 10 virtue domains
- Each system story owns its own update to this file when the system is migrated

---

## Architecture Principles (Non-Negotiable)

### Determinism
- No `OS.get_unix_time()`, `randf()`, `randomize()`, or global RNG in core sim
- All randomness via `CampaignSeed.derive("dot.separated.path")` → seeded `RandomNumberGenerator`
- Sim tick `t: int` always injected by caller — never generated internally
- All state changes logged via `StructuredLogger` with injected `t`

### Code Boundaries
- **Core** (`core/`): deterministic sim. No UI node refs. Outputs snapshots + logs.
- **UI** (`ui/`): renders snapshots. Dispatches actions. Never reads sim internals.
- **Data** (`data/`): read-only JSON configs. Schema changes are additive only.

### Single Choke Points
- `FlowRuntime.dispatch(action)` — only entry for all state mutations
- `EconomyService` — only entry for Ase/Ekwan changes
- `EmotionService` — only entry for emotion mutations (except mid-combat direct writes)
- `SaveService` — only entry for persistence; one flush per dispatch tick

### Save Discipline
- Additive-only schema — never remove or rename existing fields
- Add new fields with safe defaults; old fields stay until migration
- `flow_ctx.save_request = true` → FlowRuntime flushes once per dispatch tick
- Transactional: verify alternating `.pending_a`/`.pending_b`, rotate three validated backups, then promote; legacy `.tmp` remains recoverable
- Boot loads the highest valid `meta.save_generation`; invalid saves are never replaced by a new campaign
- Failed flushes remain queued for retry; tests must inject an isolated save path

### Naming Conventions
- Folders: `snake_case` (e.g. `core/state`, `ui/screens`)
- Scripts: `PascalCase.gd` — one primary class per file
- Data files: `snake_case.json`
- IDs and action types: `snake_case` strings / `domain.subdomain.verb`

### Reachability (added V2-PROG-012 — every new derived value, config key, or seam)

**Prove reachability, not just execution.** A green test proves code ran, not that the value reaches anyone. Every new derived value, config key, or seam must additionally show:

- **(a) It is read from where it is authored.** Override with a sentinel and assert the consumer reflects it — proving the value is not silently falling through to a hardcoded default.
- **(b) It discriminates across production-shaped data, never calibrated against a test fixture.** A fixture that omits a real field (e.g. no `archetype_birth`) can sit at the bottom of the real production range and make a whole grading pass look active while it is actually saturated/dormant for every real case.
- **(c) It survives every hop to wherever it becomes player-facing, proven by a real `FlowRuntime` session — not a hand-built dict.** A hand-built dict can skip exactly the lookup, overwrite, or truncation that breaks it in play.

**Why this is a hard requirement, not a suggestion:** V2-PROG-012 shipped with seven confirmed defects that were each authored, wired, passing tests, and structurally unreachable in real play:
1. Seven `balance.json` tuning keys the arbiter could never read — they silently fell through to `_DEFAULTS`, so editing them did nothing (violates (a)).
2. Composure flooring to `0.0` for a whole cohort of Echoes (a fixture-calibration blind spot — violates (b)).
3. Presence grading saturating to no-effect for every real archetype (the same class of fixture-calibration blind spot — violates (b)).
4. Divergence detection firing only for enemies, never for the Echoes it exists to voice (violates (c) — a hand-built test dict never exercised the `faction` gate the real combat seam applies).
5. 32KB of authored NPC opening lines silently overwritten with `""` by an unauthored fallback lookup (violates (c) — every unit test constructed its own line and never round-tripped through the real `FlowRuntime._start_contact_conversation()` path).
6. Conversation Storyweight truncated by `int(0.2)` → `0` and never actually awarded (violates (c) — tests asserted the formula, not the post-`int()` grant).
7. The Absolute Fear Rule's per-calling override made "nascent breaks sooner, whole holds longer" inert for 6 of 7 callings (violates (a) — the override replaced the band table it was meant to compose with).

None of these were caught by a green test suite. Each was caught only by tracing the value to its actual consumer under production-shaped inputs. Treat this checklist as mandatory for any story that adds a derived value, a new config key, or a new cross-system seam — it is cheaper than the defect.

---

## Core Contracts

### Snapshot Shape
```
{
  "type":    String,      // e.g. "flow.sanctum", "flow.encounter", "flow.resolve"
  "meta":    Dictionary,  // { t: int, ... }
  "data":    Dictionary,  // state-specific payload
  "actions": Dictionary   // slot-keyed (see below) — NEVER an Array
}
```
Snapshots are the **only** source of truth for UI rendering.

### Action Shape
```
{
  "type":     String,   // e.g. "flow.go_state", "sanctum.party.toggle"
  "label":    String,   // optional UI label
  "to":       String,   // optional (flow.go_state)
  "disabled": bool,     // optional — slot present but inactive
  "slot":     String,   // matches its key in snapshot.actions
  "payload":  {}        // optional extra params
}
```

### Slot-Keyed Actions (Feb 2026 — REQUIRED for all bespoke screens)
`snapshot.actions` is a **Dictionary keyed by slot name → action**. Never an Array.
```
{
  "nav.back":   { "type": "flow.go_state", "to": "flow.sanctum", "slot": "nav.back" },
  "cta.summon": { "type": "sanctum.summon", "slot": "cta.summon", "disabled": false }
}
```
Slot naming: `nav.*` (navigation), `cta.*` (primary call-to-action), `overlay.*` (overlay controls)

**Per-row interactions** (e.g. party toggle) are dispatched directly by the UI row component — NOT listed in `snapshot.actions`.

### Bespoke Screen Contract (UI-001)

**Entry:** `func set_snapshot(snap: Dictionary) -> void`
**Exit:** `signal action_requested(action: Dictionary)`

Rules:
- Screens read `snap["data"]` for display; `snap["actions"]` (typed as Dictionary) for slots
- Screens **never** call `dispatch()` directly
- Screens **never** read `FlowContext`, `SanctumState`, `SaveService`, or any sim internal
- `UISnapshotRenderer` is fallback-only for unknown snapshot types — **not** a base class
- All new screens implement the bespoke screen contract directly

**UI node discipline (short form):**
- Prefer scene-authored structure + theme variations over runtime-created UI nodes.
- Use lightweight nodes for lightweight jobs: status badges as `Label` variants, HP bars as `ProgressBar`.
- Avoid spacer-only `Control` nodes when container `separation`/margins can express the layout.
- Use specific node names (avoid generic `PanelContainer`) to keep styling/refactors safe.

### Shell Routing Model (INFRA-001)
AppRoot routes `snapshot.type` → shell → bespoke screen.

| Shell | File | Snapshot types |
|-------|------|---------------|
| `SanctumShell` | `ui/shells/SanctumShell.gd` | flow.sanctum, flow.summon, flow.echo_party, flow.realm_select, flow.vow_manage, flow.weaving_rite |
| `RealmShell` | `ui/shells/RealmShell.gd` | flow.stage_map, flow.stage, flow.stage_explore, flow.encounter, flow.keeper_trial, flow.pickup, flow.resolve |

`AppRoot` remains the application composition root. It owns runtime boot/dispatch,
shell and onboarding routing, save recovery, economy timing, debug/test entry points,
responsive layout coordination, and the single app-wide blocking `ModalHost`.
`ScreenHost` is full viewport; shells own their content-safe frames and persistent
chrome reservations.

`flow.resolve` remains a flow state because its core transition still owns combat
teardown, emotion drift, and progression side effects. Its UI is presented through
the AppRoot `ModalHost` as modal id `realm.resolve`, over the still-mounted Realm
screen. Do not remove the state until those core responsibilities have another
explicit owner.

### Responsive UI, Safe Area, and Layer Contract

**Runtime:** Godot 4.6.1. Landscape-only. Design base `1280×720`; initial desktop
window `1600×900`; desktop minimum `960×540`. The window is resizable and HiDPI
aware, using `canvas_items`, fractional scaling, and `expand`.

`ResponsiveLayoutController` owns window-to-layout conversion and emits:

```gdscript
signal layout_changed(layout: Dictionary)

{
  "profile": StringName,   # compact | standard | wide
  "logical_size": Vector2,
  "safe_insets": Vector4,  # left, top, right, bottom in logical units
  "ui_scale": float,
  "is_mobile": bool,
}
```

- Desktop scale: `clamp(min(width / 1280, height / 720), 1.0, 1.25)`.
- Phone landscape targets about `960×540` logical space, capped at `2.0`.
- Tablet/foldable landscape targets about `1280×720`, capped at `1.5`.
- Mobile profile detection prefers physical size/DPI and falls back to aspect ratio.
- Physical OS safe-area rectangles are converted through the inverse viewport
  stretch transform before logical margins are applied.
- Profile thresholds use safe logical space: compact below `1200×680`, standard
  below `1440×810`, otherwise wide.
- Wide layouts stop enlarging capped panels/chrome and give surplus room to the
  Sanctum, exploration, and combat spatial fields.

**Composition rule:** responsive means recomposition through authored containers,
profile-specific columns/visibility/margins/wrap widths, and readable maximum panel
widths. Do not uniformly scale individual screen roots, reparent UI dynamically, or
solve ordinary primary layouts by adding scroll containers everywhere. Scroll only
bounded long-content regions where content can genuinely exceed the available space.

**Safe-content rule:**
- Actionable content keeps at least `max(16, OS safe inset)` from each edge.
- Screen content excludes persistent bottom chrome plus an 8-unit gap.
- Persistent `EchoBar` and `BottomRail` are inset from the bottom and sides; neither
  is full-width edge-to-edge.
- All interactive targets are at least `48×48`; primary CTAs are 56 high; adjacent
  targets keep at least 8 units separation.
- Full-bleed spatial/world presentation may extend outside the safe frame; actionable
  content may not.

**Canonical layers:**

| Layer | Responsibility |
|---:|---|
| 0 | Full-bleed world/spatial presentation |
| 10 | Active screen content |
| 20 | Persistent EchoBar, Sanctum rail, and navigation chrome |
| 30 | Non-modal transients: barks, transitions, placement controls, notifications |
| 31 | Pickup details card and the stage's one `CauseTooltip` (both in `CardLayer` in `PickupEventStage`): above the bark layer, below the modal |
| 40 | AppRoot blocking `ModalHost` |
| 128 | Recovery, debug, and emergency UI |

Every shell-owned `CanvasLayer` must mirror `is_visible_in_tree()`. Hiding a shell or
one of its ancestors must disable both drawing and input for its world, content,
chrome, and transient layers before another shell becomes interactive.

**UI-only interfaces:**
- `ResponsiveLayoutController.layout_changed(layout)`
- `ResponsiveLayoutController.current_layout()`
- `Shell.set_layout(layout)`
- `Screen.modal_requested(modal_id, payload)`
- Modal scenes implement `present(payload)`, emit `action_requested(action)`, and
  may emit `dismiss_requested()`.

These interfaces do not alter snapshots, action dictionaries, simulation state, or
core contracts. Scene structure stays authored in `.tscn`; scripts set responsive
values and rendered state only.

**Blocking modal contract:**
- Exactly one blocking modal may be active.
- The layer-40 root and dim backdrop cover the full viewport, including shell chrome
  and device cutouts. The decorative backdrop ignores input; the full modal input
  root stops it.
- Modal cards remain inside the logical safe area. Long bodies may scroll while
  authored headers, footers, and required CTAs stay reachable.
- Opening records prior focus, moves focus to an authored safe action, contains focus
  within the modal, and restores prior focus on dismissal.
- Re-presenting the same modal id updates its payload; a different blocking modal is
  rejected until the active one closes.

**Responsive verification:** run both commands behind the exact 200-second watchdog:

```bash
/usr/bin/perl -e 'alarm shift; exec @ARGV' 200 /opt/homebrew/bin/godot --headless --check-only --quit --path /Users/jeffreygyamfi/Sites/echoes-vnext
/usr/bin/perl -e 'alarm shift; exec @ARGV' 200 /opt/homebrew/bin/godot --headless --quit --path /Users/jeffreygyamfi/Sites/echoes-vnext -- tests
```

Desktop resize acceptance uses a standalone/editor-launched OS window. The embedded
Godot game dock follows editor-dock sizing and is not evidence that standalone
window resizing works.

**Shell-cached nav pattern (UI-002):**
- SanctumShell owns the persistent bottom rail — NOT injected into every sanctum-family snapshot
- On `flow.sanctum`: shell caches all `nav.*` and `cta.*` slots from `snap.actions` → `_cached_nav`
- All other sanctum-family screens inherit the cached rail actions unchanged
- This keeps SummonState, EchoPartyState, etc. free from nav injection

**RealmShell echo bar pattern (UI-005):**
- RealmShell owns the persistent EchoBar (88 logical units high) — NOT rendered by individual screens
- The bar is horizontally centered, keeps safe side/bottom insets, and caps at 1440
  logical units. Overflow is clipped and horizontally scrollable.
- `_update_echo_bar(snap)` is called on **every** `set_snapshot()` — always reflects latest HP + emotional state
- Data source by snapshot type:
  - `flow.encounter` / `flow.resolve` → filters `data.actors` by `faction == "echo"`
  - `flow.stage` / `flow.stage_map` / `flow.stage_explore` → reads `data.party_preview`
- HP label shown only when `hp`/`max_hp` fields are present (encounter/resolve only)
- Emotion label: `emotional_status` in combat; `calling_origin` pre-combat (defaults to "Ready")
- Realm screens receive the persistent-chrome exclusion and reserve content above it.
- **GUIDE_SPIRIT spirit slot (V2-STAGE-004 P3c):** when `data.actors` contains an actor with `is_spirit == true`, RealmShell appends it as a **distinct last EchoBar slot** via `EchoCardItem.setup_spirit()` — a ◆ SPIRIT badge, gold accent StyleBox (`EchoCardSpiritAccent.tres`), and an HP + objective-progress line. It reads as "one of the party" but stays visually distinct.
- **Temporary Ally slot (V2-STAGE-004 P4):** when an actor carries `is_ally == true`, `EchoCardItem.setup_ally()` promotes its card to the Mist Blue `#7AB5C8` "⊕ ALLY" badge + `EchoCardAllyAccent.tres` border — the same "one of the party but visually distinct" treatment as the spirit slot, in a different accent family. Never applied together with `setup_spirit()` on the same card.

### State Machine Transition Logging (required for all SM transitions)
Every `transition()` MUST emit:
```
{ "type": "state.transition", "t": int, "data": { machine_id, from_state, to_state, reason } }
```
`t` always injected. No-op transitions log at debug and return `false`.

---

## System Contracts

### CampaignSeed (`core/CampaignSeed.gd`)
- Single persisted root seed. `derive("dot.separated.path")` → `RandomNumberGenerator`
- Reserved namespaces: `campaign.starter.*`, `campaign.summon.*`, `encounter.retreat.*`
- New Game: generates root once. Continue: loads from save. Never regenerated automatically.
- Stored in save: `campaign.seed_root` (String), `campaign.seed_source` ("random" | "debug" | "repair")

### FlowRuntime + FlowContext (`core/runtime/FlowRuntime.gd` + `core/state/flow/FlowContext.gd`)
- `FlowRuntime.dispatch(action)` — single choke point for all state mutations
- Key FlowContext fields: `sim_tick`, `last_snapshot`, `pending_party_ids`, `selected_summon_grade`, `encounter_ctx`, `encounter_machine`, `encounter_id`, `save_data`, `save_request`, `logger`, `dev_combat_objective`, `vow_outcome` (V2-VOW-002: transient vow break/benefit dict for ResolveScreen; cleared on every stage entry)
- `encounter_id` format: `"realm_id.stage_id"` (e.g. `"realm.01.stage.0"`). Set in `flow.select_stage` handler before transition. Used to derive unique placement seed path `"combat.placement.<encounter_id>"`. Never assign in FlowEncounterState — read-only there.
- `refresh_snapshot()` reads `ctx.last_snapshot` as-is for non-SANCTUM states
- For mid-state snapshot updates: use static `build_snapshot()` pattern, then call `refresh_snapshot()`

### Actor Contract (`core/actors/`)
Actor dicts are **read-only views** of save data. Deep-copied at construction. Mutating them must not mutate save data.

**18 REQUIRED_FIELDS** (checked by `ActorSchema.validate()`):

| Field | Notes |
|-------|-------|
| `id`, `name`, `rarity`, `rank`, `calling_origin` | Identity |
| `stats` | Sub-dict: `max_hp, atk, def, agi, int, cha, speed` (7 fields — DerivedStatService) |
| `traits` | Sub-dict: `courage, wisdom, faith` |
| `xp_total`, `level`, `actor_type` | Progression + type |
| `current_hp`, `speed`, `morale`, `fear` | Top-level runtime fields — **not** inside `stats` |
| `is_structure` | `true` for StructureActor only. Immutable after construction. Prevents movement. |
| `is_dead` | `false` at spawn. Set `true` by ActorStateMachine. Immutable once true. |
| `death_round` | `0` (alive). Set to the combat round at KO. Never reset. RecruitmentService divides it by `rounds_total`, so it must be a round and not a tick. |
| `grid_pos` | `{ "col": int, "row": int }` |
| `resilience_traits` | `Array[String]` — seeded personal traits (1–2, e.g. `["resist_fear"]`). Default `[]`. EchoActor only; `[]` for enemies/structures. |
| `leadership_traits` | `Array[String]` — seeded calling-pool traits (1–2). Default `[]`. EchoActor only; `[]` for enemies/structures. |

`guard_state: false` — in `get_defaults()` only (runtime, not saved, not in REQUIRED_FIELDS)

Access top-level fields directly: `actor["speed"]`, `actor["current_hp"]`. NOT via `actor["stats"]`.

**Mappers:**
- `EchoActor.from_echo(echo)` → actor dict (deep copy from save, reads `echo["emotion"]` for morale/fear)
- `EnemyActor.from_definition(defn, t)` → actor dict (level-scaled via DerivedStatService)
- `StructureActor.from_definition(defn)` → actor dict (`is_structure=true`, idle behavior)

### BehaviorModule (`core/actors/BehaviorModule.gd`)
Interface:
- `get_module_id() -> String` — stable, not generated at runtime
- `select_intent(context: Dictionary) -> Dictionary` — pure. No side effects, no RNG, no OS time.

Context dict: `{ actor, all_actors, t, board_cfg }`
Intent dict: `{ action_type: String, target_id?, target_pos?, target_distance? }`

Default module assignment (ActorStateMachine._init()):
- `actor_type == "echo"` or `"enemy"` → `BehaviorArbiter` (data-driven weighted scoring)
- all others (incl. `"structure"`) → `IdleBehaviorModule`
- Explicit module passed to `_init()` always overrides the default

**Absolute Fear Rule:** `fear ≥ 80` → returns `actor.refuse` immediately, before module is called. After `refusal_max_in_row` refusals in a row (2) the Echo acts for `refusal_free_turns` turns (2). Then the count restarts. It clears when fear is below the threshold (`data.maturity_expression`, 0 = no limit). **PROG-010 tier override:** Veteran+ last-echo-standing raises threshold to 88; Elite raises to 95. `suppress_panic_spiral` resilience trait adds +5 on top of tier baseline. **PROG-012 Phase 7:** the base-80 figure above is the `grounded`-band baseline of `data.maturity_expression.refusal_thresholds_by_band`; the real per-calling threshold is `clamp(band_base + calling_behavior.<calling>.absolute_fear_offset, 0, 100)` — offset composes with the band instead of replacing it, so "nascent breaks sooner, whole holds longer" (GDD:1422) now holds for every calling. **Measured: refusal is unreachable in natural play** — 0 refusals in 439 measured rounds across all bands, fresh and veteran Echoes, and tripled enemy counts; fear peaks ~27 against thresholds of 60–90 because recovery outpaces accumulation. This fix is correct but its effect cannot be observed until the fear economy is rebalanced — do not tune these thresholds expecting a visible change in play. See `ANSWERS.md` and `docs/integration-map.md`'s V2-PROG-012 row.

### MaturityExpressionService — Hidden Autonomy Outputs + Divergence Contract (`core/actors/MaturityExpressionService.gd`, `core/actors/DivergenceDetector.gd`) — V2-PROG-012

**Four named hidden outputs** (GDD §11.5, §7.3), derived **per-activation** by `MaturityExpressionService.derive_expression()` from the GDD's eight named inputs — **never persisted, never saved, recomputed fresh every turn**:

| Output | Range | What it grades |
|---|---|---|
| `judgment` | `0.0`–`1.0` | how strongly the Echo can hold, interpret, and assert self under pressure — drives `interpretation_width` (how literally she weighs the Directive; see `BehaviorArbiter._directive_bonus()`) |
| `presence` | `0.0`–`1.0` | how strongly her current state presses onto nearby/bonded others — grades `LeadershipEmotionService` Whole-band trait strength and radius via `leadership_presence_scaling` |
| `composure` | `0.0`–`1.0` | resistance to noise vs. sharper reaction to true contradiction — drives `composure_dampen_scale` (fear-disruption dampening) and raises/sharpens the divergence-detection bar |
| `legibility` | `0.0`–`1.0` | how specific and readable the Echo's intent is — drives `primary_reason` specificity in the divergence contract and the `combat_divergence` bark |

All four are flat weighted sums, clamped `0.0`–`1.0` — GDD:1438-1442 forbids growing this into a broad hidden stat-bonus tree. Do not add a fifth output or thread any of the four into a persisted save field without a design decision.

**Divergence contract** (`DivergenceDetector.detect()`, called by `BehaviorArbiter` after normal scoring — pure, static, no RNG/state):

```gdscript
{
  "diverged":          bool,
  "divergence_kind":   String,   # "interpretation" | "judgment" | ""
  "overrule_strength": float,    # diagnostic only — see contest_ratio for the actual trigger
  "directive_pull":    float,
  "self_margin":       float,
  "decision_scale":    float,
  "contest_ratio":     float,    # directive_pull / decision_scale — the actual trigger, vs. min_contest_ratio
  "threshold":         float,    # effective_min_contest_ratio (min_contest_ratio scaled by composure)
  "severity":          float,
  "primary_reason":    String,   # player-readable, no IDs; specificity scales with legibility
  "directive_action":  String,
  "chosen_action":     String,
}
```

This vocabulary is **deliberately not** the five Keeper-guidance responses. `V2-COMBAT-003` owns mapping `diverged`/`divergence_kind`/`severity` onto Align/Interpret/Hesitate/Object/Refuse (deterministic pressure collision + reason-bearing outcomes). `V2-VOICE-002` owns aggregating these per-Echo outputs into the GDD's party-level `aligned/strained/hesitant/refusing` pre-run forecast (`docs/Echoes vNext Working GDD.md:1329-1338`) — that ladder is NOT this contract; do not conflate the two. PROG-012 ships inputs and thresholds only, per `docs/proposals/keeper-tactical-guidance-promotion.md:520`.

**Locked invariant — `directive_bonus` placement in `BehaviorArbiter._score()`:** `directive_bonus` MUST stay a flat additive term **outside** the fear/calling bracket:
```gdscript
return (base + trait_bonus + vector_bonus + archetype_bonus + morale_bonus) * fear_factor * calling_mul + directive_bonus + situational_bonus
```
This is what makes `self_score(c) = c.score - directive_bonus(c)` recover "the Echo's own judgment with the Directive's voice removed" by simple subtraction, with no re-scoring — the entire divergence detector depends on this exact placement. Do **not** "tidy" `directive_bonus` inside the bracket; that silently breaks divergence detection with no test failure to catch it (the algebra just stops meaning what it claims to mean).

Live effect: `contest_ratio = directive_pull / decision_scale` — a proportion, not a raw margin, so one `min_contest_ratio` threshold (`data.maturity_expression.divergence.min_contest_ratio`, currently `0.28`, PROPOSED DEFAULT) generalises across directives regardless of how large that directive's raw score swing happens to be. A diverged turn emits `actor.divergence` at info severity and (gated to `faction == "echo"`) a band-tiered `combat_divergence` bark whose specificity *is* Legibility — nascent gives a bare impulse, whole gives reason plus a counter-offer. **Measured: divergence is effectively single-directive today** — under `directive.seek_signs`, only 4 of 535 Echo turns showed any contest, because what that directive asks for already matches unprompted Echo behavior. This is a property of that directive's content, not a detector defect (confirmed by data-driven coverage enumerating `DirectiveService.get_registry()` at runtime).

### EmotionService (`core/emotion/EmotionService.gd`)
Single choke point for all emotion mutations (outside of mid-combat direct writes).

Emotion block stored at `echo["emotion"]`:
```
{ faith: int, morale_base: int, morale_current: int, fear_current: int }
```
- `init_echo(echo, logger, t)` — idempotent. `morale_base` = 25–74 from `traits.courage` + archetype modifier
- `apply_morale_delta(echo, delta, cause, logger, t)` — only valid drift entry
- `apply_fear_delta(echo, delta, cause, fear_threshold, logger, t)` — only valid drift entry
- `get_morale_tier(morale_current)` → `"inspired"` / `"steady"` / `"shaken"` / `"broken"` — **internal sim use only** (`EmotionService` snapshot and the debug `emotion` command; the combat layer and the bark triggers read the emotional status instead). Do NOT use for player-facing display.
- `get_emotional_status(morale, fear)` → unified player-facing tier (V2-EMOTION-002) — **the only emotion display field**. It is also the one fear-and-morale reading for the simulation. Every caller passes the larger of `fear` and `fear_base`; use `EmotionStatusLean.status_from/status_of/status_of_emotion` (`core/emotion/EmotionStatusLean.gd`) and never call it with raw `fear`. `EmotionService.STATUS_LADDER` holds the ten statuses worst to best.

**Emotional status tiers (10, best → worst):** derived from both `morale_current` and `fear_current`. The derivation evaluates the five severe conditions first, then the positive conditions, with `hesitant` as fallback. This ordering means severe fear or low morale always overrides a positive threshold. The fear input is the larger of `fear_current` and `fear_base`. `EmotionService.STATUS_LADDER` is the order of the ten statuses, worst to best (the table above lists them best to worst).

| Order | Tier | Exact derivation condition |
|---:|---|---|
| 1 | `radiant` | morale ≥ 70 and fear ≤ 15 |
| 2 | `whole` | morale ≥ 55 and fear ≤ 30 |
| 3 | `grounded` | morale ≥ 40 and fear ≤ 40 |
| 4 | `uncertain` | morale ≥ 35 and fear < 45 |
| 5 | `hesitant` | fallback after all other conditions |
| 6 | `burdened` | fear ≥ 45 or morale ≤ 24 |
| 7 | `pressed` | fear ≥ 55 or morale ≤ 20 |
| 8 | `strained` | fear ≥ 65 or morale ≤ 15 |
| 9 | `fraying` | fear ≥ 75 or morale ≤ 10 |
| 10 | `hollow` | fear ≥ 85 or morale ≤ 5 |

**Rule: Never build separate morale and fear display fields.** `emotional_status` is the single player-facing emotion field in all snapshots. All screens read this one field. Dual display (morale_tier + fear_signal) is explicitly forbidden.

**Snapshot contract:** every actor/echo/party entry that surfaces emotion to the UI carries:
```
"emotional_status": String  # one of the 10 tiers above
```
The `refused` bool in `emotion_summary` (Resolve) is kept as a factual combat outcome — it is not a display tier.

**Combat persistence and projection:** mid-combat morale/fear mutate runtime actor dicts directly. `FlowEncounterState.build_final_snapshot()` copies each Echo actor's final `fear` and `morale` back to the roster before resolve actions are offered, so both `cta.continue` and stage-completion/next-stage paths retain the combat state. Combat actor projections expose `emotional_status` only: raw `fear`/`morale` and legacy `morale_status`, `fear_signal`, `emotional_readiness`, `morale_tier`, and `refuse_cause` are omitted. Projected `status` is operational only: `dead`, `guarding`, or `alive`; fear never changes that field.

**Shared UI presentation:** `ui/components/EmotionPresentation.gd` is the single status normalizer and maps all ten statuses to display names and theme variations. Colors and chip/text treatments come from `assets/theme/LivingTreeSystem.tres` (`EmotionChip*`, `EmotionChipLabel*`, `EmotionStatus*`, `EmotionStatusInk*`). Status words use the darker `EmotionStatusInk*` (`text_theme()`); dots, fills and tokens use the bright `EmotionStatus*` (`color()`). Resolve Echo rows use no status colour, and ally and spirit cards write the word in cream (D-158). UI screens and token layers must use this shared presentation source, not local status palettes. On those two cards the name is cream too, and the empty part of the HP bar is the opaque `EchoCardDarkHpBack.tres` (D-160).

### LeadershipEmotionService (`core/combat/LeadershipEmotionService.gd`)
Pure deterministic helpers for configured Whole-band combat emotion effects. A leader must be a living Echo whose hidden maturity-expression band resolves to `whole`; leaders never affect themselves, dead actors, non-Echo actors, or allies outside the configured Chebyshev radius. A trait-specific `radius` overrides the calling's `leadership_radius`.

Configured emotion traits:

| Trait | Effect |
|---|---|
| `inspire_aura` | +3 morale per leader turn to nearby living Echo allies |
| `steady_presence` | +2 morale per leader turn to nearby living Echo allies within radius 2 |
| `calm_fear` | −15 fear from the most fearful nearby living Echo ally |
| `fear_read` | −5 fear per leader turn from the most fearful nearby living Echo ally |
| `rally_call` | +10 morale to nearby living Echo allies, once per combat |
| `kill_momentum` | +8 morale to living Echo allies within radius 1 when the leader gets a kill |
| `fearless_example` | incoming fear ×0.7 for living Echo allies within radius 2 |
| `calm_transmission` | propagated fear ×0.3 for living Echo allies within radius 3 |
| `block_contagion` | blocks propagated fear for living Echo allies within radius 2 |
| `morale_anchor` | morale loss ×0.5 for living Echo allies within radius 2 |
| `morale_forecast` | prevents morale loss for three inclusive rounds, once per combat |

**Combination rules:** overlapping fear/morale reductions use the strongest applicable factor; they never multiply. `block_contagion` therefore wins for propagated fear, and an active `morale_forecast` wins over `morale_anchor`. Positive direct recovery from separate leaders stacks, while all values remain clamped to 0–100. The shared fear-gain path covers hit fear, surprise fear, round fear, near-death fear, ally-KO/witness propagation, and overwhelm; the shared morale-loss path covers shrine drain, periodic decay, and idle-round helplessness (a round counts only when the Echo's result is `actor.idle`).

### EmotionRecoveryService (`core/emotion/EmotionRecoveryService.gd`)
Sanctum recovery piggybacks on `economy.settle_time`, including the four-minute bank interval and Continue/session settlement. Base rates are config-driven: +1 morale/min toward `morale_base` and −0.5 fear/min toward zero. Recovery uses the offline cap/decay model, per-Echo recovery modifiers, and the configured maturity fear-recovery bonus. `economy.last_emotion_settle_unix` is persisted whenever an elapsed window is consumed—even when rounding or clamps produce no emotion delta—so that window cannot be settled twice.

### GridService (`core/grid/GridService.gd`)
Pure static. Default board 10×10 (from `balance.json data.grid`); **irregular landscape boards** since V2-STAGE-004 P3a (see below).
- `place_actors(echo_actors, enemy_actors, board_cfg, rng)` → deterministic faction placement
- `manhattan_distance(a, b) -> int` — direction heuristic used by `_greedy_step()` internally; do NOT use for range checks
- `chebyshev_distance(a, b) -> int` — true step cost for 8-dir movement; use for all range checks and AI distance awareness
- `is_adjacent(a, b) -> bool` — Chebyshev == 1; use for melee range, engagement checks
- `move_toward(actor, target_pos, board_cfg) -> { from_pos, to_pos }` — 8-dir greedy, mutates `actor["grid_pos"]`
- `is_valid_pos(pos, board_cfg) -> bool`

**Walkable terrain (V2-STAGE-004 P3a):** combat boards are now irregular `StageTerrain` landscapes. The walkable set rides inside `board_cfg["walkable"]` — a `Dictionary` of `"col,row"` string keys (output of `StageTerrain.walkable_set(terrain)`). **Empty/absent `"walkable"` ⇒ LEGACY all-walkable rectangle, byte-identical to before (the regression keystone).** When present:
- `place_actors` packs each faction onto walkable cells only (echoes leftmost cols, enemies rightmost); the walkable branch makes **zero RNG draws** (the placement `rng` is not reused downstream — no draw-order shift).
- **Region guard (V2-COMBAT-003 phase 2c/2c-region):** passes 1–2 restrict BOTH factions to the board's single largest connected region — computed once per `place_actors` call via `StageTerrain.legal_neighbors` flood fill, ties broken by the numerically-lowest `col,row` cell — so an actor is never placed in a cut-off pocket the party (or the enemies) cannot reach, and the two factions can never end up split across separate regions. Pass 3 is an unfiltered last resort over the full walkable set so no actor is ever dropped. `place_actors` returns `{echo,enemy}_outside_region_fallback` (that faction's share of the main region ran out, though the walkable set had room elsewhere) and `{echo,enemy}_walkable_exhausted_fallback` (more actors than walkable cells, board-wide — a plain shortage, not a connectivity defect) — kept distinct because collapsing them into one flag was a measured defect.
- `move_toward` steps over walkable terrain via `StageTerrain.bfs_distance_field`/`next_step` (never enters void; routes over bridges).
The walkable set is threaded by `FlowEncounterState.enter()` (placement) and `FlowRuntime._resolve_next_actor()` (movement). See "Combat resolution modes & boards" below and `docs/combat-modes.md`.

### Combat resolution modes & boards (V2-STAGE-004 P3a)
`EncounterResolutionModes.gd` defines the **closed set of seven** combat modes, one `combat` family, const names = string values **1:1 with objective types**: `COMBAT`, `PURIFY_SHRINE`, `RECOVER`, `PROTECT`, `ENDURE`, `PURSUE`, `GUIDE_SPIRIT`. (Renamed from V1 stubs: `SURVIVAL`→`ENDURE`, `PROTECT_TOTEM`→`PROTECT`.) Authored per-mode mechanics live in `docs/combat-modes.md`. `FlowEncounterState._resolve_mode_from_stage()` maps `objective.type` → mode. All seven modes now have live win/lose conditions: shrine→PURIFY_SHRINE, recover→RECOVER, protect→PROTECT, endure→ENDURE (Phase 3), pursue→PURSUE (Phase 3b), guide_spirit→GUIDE_SPIRIT (Phase 3c), all else→COMBAT.

**Irregular combat boards:** `FlowEncounterState.enter()` generates the board via `StageTerrain.generate(realm_seed, stage_index, signature, bounds, "combat.terrain." + encounter_id)` — same generator as exploration, append-only RNG namespace, keyed to the realm's **virtue signature** (`data.stages.map_shape.by_virtue`). **Board size** (owner: `CombatBoardRules`, config `data.combat.board`, checked by `ConfigValidator.validate_board`): `side_by_position` gives the side for the Realm position, 13 to 28 (position 0 uses the first entry). `shape_by_virtue` `w` and `h` multiply it into width and height. The land pieces scale with `side / piece_reference_side`: always below 18, by `piece_growth` above. Below 18 the main land also leaves `island_strip` rows or columns free on a board that asks for islands (stream `<prefix>.island.reserve`), and an island has at most `small_island_max` cells. Pieces are added until they cover `min_land_per_side * side` cells. These keys reach `StageTerrain` only in the fight signature; the explore maps never get them. Without `side_by_position` the older `base_cols`, `growth_per_completion` and `max_cols` sizing applies. **Long boards** use the side without `w` and `h`, randomised wide or tall per encounter seed. PURSUE: `long_multiplier` 4.0 times the side, at least `min_long_side` 76. **PURSUE extraction:** After actor placement, setup fixes a walkable 2×2 area near the edge farthest from the quarry’s start. It leaves one or two tiles of ground beyond the area and adds a narrow bridge if terrain cuts off the route. The quarry targets the lowest-cost reachable extraction tile. The same four cells drive escape, Echo urgency, and the board cue. The area and any terrain repair live in the encounter context for that fight. Objective-actor placement (shrine now; relic/entity/quarry/npc later) scales **depth by completion order** via `data.combat.objective_placement` (early realm → central/reachable; late realm → deep among enemies). `CombatBoardScreen` paints only walkable cells (void = no tile, no fog), plus a tinted `BridgeLayer` overlay on the cells `StageTerrain.bridge_cell_set` reports (V2-COMBAT-003 terrain commit 4 — a bridge is its own tile). **PURSUE camera:** there is no auto-follow in PURSUE. The quarry is a selection target like any other actor. Combat uses the shared `BoardCamera` under `WorldLayer` (see the CombatBoardScreen row in the screen table); the camera is `FREE` by default. `CombatState.create(..., objective_params={})` carries per-mode tuning.

**Per-mode win/lose conditions (V2-STAGE-004 Phase 3 + Distinctiveness — `CombatState.check_end_condition(actors, objective, combat_state={})`):**

`all_echoes_dead` runs **before every win** (V2-PROG-017 D-29): when no Echo in the fight stands at the end of the round, it is a loss, also when the last enemy died or the goal was reached in that round. Only `quarry_escaped` and `spirit_killed`, two other losses, run before it. `all_enemies_defeated` is the **universal first win** check — fires before any mode-specific check **except ENDURE**, the escort win, and the PURIFY_SHRINE rite (see below) and any mode whose `objective_params.all_enemies_defeated_wins` is false (RECOVER, PROTECT). COMBAT, and PURIFY_SHRINE without the rite, are byte-identical to pre-P3 (pass empty `combat_state={}`). Mode-specific branches:

| Mode | Win condition | Lose condition |
|------|--------------|---------------|
| RECOVER | `combat_state["relic_secured"]` = true (`hold_counter ≥ hold_rounds`). The counter resets with no Echo next to the relic and is **slowed** while contested (at least one Echo and one enemy next to it, enemies ≥ Echoes; structures and spirits do not count): every `contest_rounds_per_point` contested rounds add 1 (0 = a full stop). A free round between them does not clear `hold_contest_rounds`; the reset does | `all_echoes_dead` |
| PROTECT | `combat_state["protected"]` = true (`protect_counter ≥ duration_turns`); **proximity-gated** — counter advances only when a living echo is within `protect_guard_radius` (Chebyshev, default 2) of entity, **resets to 0 when unguarded**; if `totem_stolen` at win moment → `totem_taken` defeat | `combat_state["entity_lost"]` = true (entity hp → 0) OR `all_echoes_dead` |
| ENDURE | `round_counter ≥ duration_turns` (reason `endured`); `all_enemies_defeated` victory is **suppressed until `all_waves_spawned`** = true (the last half of the last attack is on the board); `all_echoes_dead` defeat fires even in a quiet round | `all_echoes_dead` |
| PURIFY_SHRINE with the rite (`objective_params.rite_enabled`) | `hold_counter ≥ hold_rounds` (reason `rite_complete`); `all_enemies_defeated` is **suppressed until `all_waves_spawned`**. The count is the slowed count of RECOVER (`CombatRoundSpawnService.objective_contact`, `is_contested`, `add_hold_round`) without its reset, party Echoes only | `shrine_destroyed` (checked **before both wins**) OR `all_echoes_dead` |
| PURSUE | contain the quarry — hold an echo adjacent for `contain_rounds` consecutive rounds before the escape window closes (Phase 3b) | `quarry_escaped` (the quarry ends its activation on one of the four extraction tiles) OR window timer expires OR `all_echoes_dead` |
| GUIDE_SPIRIT | **escort:** `combat_state["destination_reached"]` = true → `spirit_escorted` (priority over `all_enemies_defeated`, mirrors PURSUE). **protect:** `guide_protect_counter ≥ duration_turns` → `spirit_protected` — **guard-to-count**: the counter advances only on rounds a living echo is within `escort_radius` (Chebyshev, default 2) of the living spirit and **NEVER resets** (accumulates), so a bare round timer no longer wins — the party must actually reach the spirit. On `spirit_protected` win the final snapshot sets `guide_spirit_protected: true` (V2-ITEM-002 free-summon seam, flag only) | `spirit_killed` (spirit dead — early guard, takes priority over kill-win) OR `all_echoes_dead` (a **joined** spirit is excluded from the `all_echoes_dead` check) |

**Objective-actor spawn (`FlowEncounterState`):** RECOVER relic placed **deep** (high `objective_depth`); PROTECT entity placed **mid-field**; both spawn as `StructureActor` on walkable cells. GUIDE_SPIRIT spirit placed **deep** — `StructureActor` (non-joining escort, faction `"structure"`) or `EnemyActor` with faction `"echo"` when it **joins** (Phase 3c, below). Depth scales via `data.combat.objective_placement` by realm completion order. Unscouted approach triggers a **surprise party-fear bump** (`data.combat.encounter_approach.surprise_fear`, fear only — NO initiative re-sort).

**`_resolve_mode_from_stage(stage)` mapping:** `recover` → RECOVER; `protect` → PROTECT; `endure` → ENDURE; `pursue` → PURSUE; `guide_spirit` → GUIDE_SPIRIT; all others → COMBAT (shrine handled separately in encounter_approach routing). `resolve_objective_params(mode_key, mode_cfg, completion_index, stage_params)` is pure static — floats scaled by completion order, clamped, stage `params` override. Optional last argument `growth` lays the Realm growth values over them (below).

**Realm growth (`data.combat.realm_growth`, checked at load by `ConfigValidator.validate_realm_growth`; block absent = off):**
- **Position** 1 to 10 = "the player's nth Realm", in any order: 1 + the other Realms finished at least once (`RealmService.compute_position`). The opening Realm, the keeper intro and a fight without a Realm have position 0 and keep the `enemy_spawn_config` path. From position 1 the position replaces `completion_index` for board size, depth and ally level. `guide_spirit_growth` false: a GUIDE_SPIRIT fight keeps the `enemy_spawn_config` count, group and level 1, with the finished Realms as index (until the new Escort rules are built).
- **Level and objectives** (`RealmGrowthRules`, pure): one enemy level for the whole fight = base by position + stage share + replay + party Standing against the norm; later arrivals read it from `objective_params.enemy_level`. The RECOVER, PROTECT and ENDURE values grow with the position. **Enemy count** (`party_enemy_ratio`): `clampi((P × pct + 50) / 100, 1, max)`, `pct = base_pct + roundi(stage_pct × t) + position_pct × (position − 1)`, P = the player's own Echoes in the fight (no ally, spirit or structure; the P of ENDURE); the ambush share applies after. Block absent: `enemy_spawn_config` count plus the mid and late stage bonus, cap `max_count`. ENDURE keeps its own attack size; PURSUE has no group. Log: `encounter.strength`.
- **Which enemies** (`EnemyForceService`, pure): 1 point = 1 level on 1 enemy; allowance = `max(min_points, strong_share × enemies × full_type_points)`. Order: the addition of the Realm's virtue (cost = form × price; at most one unit when the fight has 2 enemies or less), one guest type from a finished Realm if points are left, then plain enemies pay or receive levels. `form` blends the traits from `base_template` (0) to the type (1) in `EnemyActor.from_definition`. Kind `last_stage` (Hollow Golem): one fight only, the last-stage objective with the highest index that the party can engage (a situation of the stage carries it; not the boss stub, not PURSUE); the earlier stages pay its excess. No such objective: no Golem, and no earlier stage pays. ENDURE: the last attack carries the force (`objective_params.strong_units`). PURSUE: none. An ambush never has a `last_stage` unit. Log: `encounter.force`. No RNG.

**ENDURE attack and survive phases:** `attack_count` pairs of one attack phase (`attack_rounds`) and one survive phase (`survive_rounds`). Each attack brings `attack_size = floor(enemies_per_echo × P + enemies_base + 0.5)` enemies (P = party Echoes at the fight start, no spirit and no Temporary Ally), plus 1 after a failed Charge. An attack that starts in round s arrives in two halves, at the end of rounds s−1 and s (first half = ceil(size/2)). The first half of attack 1 replaces the normal start enemies and is placed at encounter setup. `CombatRoundSpawnService.endure_attack_size` and `endure_schedule` run once at setup and write `objective_params.attack_size`, `arrivals`, `relief_rounds`; `duration_turns` = total rounds. **Early clear:** when no enemy lives and the next arrival starts a new attack, one quiet round passes and the attack comes at the end of it; later arrivals, reliefs and `duration_turns` move earlier by the same number. **Relief:** at the end of each survive phase but the last, each living party Echo loses up to `phase_fear_relief` fear through the recovery taper, before new arrivals. Arrivals go to the END of `initiative_order`. No RNG. `combat_state` tracks `endure_next`, `waves_spawned` (attacks started), `total_waves`, `all_waves_spawned`.

**~~Known limitation~~:** ~~ENDURE can end early on an empty-wave-lull~~ — **RESOLVED** by the Distinctiveness pass. `all_enemies_defeated` is now suppressed for ENDURE until `all_waves_spawned = true`.

**Mode-distinctiveness mechanism (V2-STAGE-004 Distinctiveness pass):** per-mode "directive-weight context" is **injected additively** into `BehaviorArbiter.select_intent()` — merged onto the player's current directive `intent_weights`, never mutating the directive itself. Dormant situational conditions (`objective_in_range`, `objective_threatened`) are activated with real multipliers. Per-turn ctx carries `resolution_mode`, `totem_stolen`, `totem_carrier_id` which the arbiter reads.

- **RECOVER:** designated holder (deterministic: speed→agi→id, stored as `recover_holder_id`) gets advance/hold directive weights via injected context; `objective_in_range` situational fires when holder is adjacent to relic (digs in); enemies get `prefer_objective_target`; **relic-seeking reinforcement** arrives near the relic (see Arrivals) each `reinforce_interval` rounds (`reinforce_size` actors per wave, up to `reinforce_max_total`), appended to END of initiative_order (no re-sort, no new RNG draws beyond existing wave namespace). **Relic: invulnerable + no HP bar** (UI draw-gated on `is_objective_relic`).
- **PROTECT:** echoes interpose via `objective_threatened` situational + target overrides (intercept nearest-to-totem enemy; focus-fire carrier when stolen). **Theft:** enemy ending adjacent to an unguarded totem rolls `theft_chance` (RNG `combat.theft.<encounter>.<round>`, ≤1 draw/round) → becomes carrier + deals `double_damage_mult` damage; echoes focus-fire to recover it; carrier death clears theft. `totem_stolen` / `totem_carrier_id` written to `combat_state` and threaded to ctx each turn.
- **PROTECT hold the line (`ProtectLineRules`, pure, no RNG; the one owner of the anchor and of the contact rule):** `FlowRuntime` calls `refresh_anchor` at the start of each activation; it writes `combat_state.protect_anchor_id`, which `LiveMovementContextService` gives to the goals as role `holder`. The anchor is leashed to the cells next to the object and gets no `withdraw`; the other party movers get only engage goals while a hostile is within the PROTECT `engage_radius`. `held_enemies` = a maximum matching of enemies to the Echoes next to them (id order), computed again at each activation, so a dead Echo frees its enemy at once. `turn_facts` puts `held_by_echo_id` or `anchor_attacks` into the turn ctx for `BehaviorArbiter`. `CombatRoundSpawnService.place_start_enemies` moves the start enemies after the seeded placement, by the arrival rule. Then `ProtectLineRules.place_line` sets the start cells of the party Echoes (`anchor_starts_at_object`, `line_start_distance`), before pace par and the spawn log. `LiveMovementContextService._protect_pressure_cfg` copies `hold_line`, `chase_carrier` and `enemy_strikes_object` into the pressure config of `CombatPressureService`: `chase_carrier` removes the `cut_off` goal while the carrier lives; `enemy_strikes_object` gives a hostile next to the object (not the carrier) one DIRECT, CRITICAL `breaker` engage from its own cell in place of `advance`, and no `withdraw`. Each key absent = that rule is off (`ConfigValidator.validate_protect`).
- **Arrivals (RECOVER, PROTECT, ENDURE, shrine rite):** RECOVER and PROTECT share the `reinforce_*` spawn; `CombatRoundSpawnService.endure_schedule` and `reinforcement_due` are the schedules. A new enemy takes the free cell closest to `arrival_distance` (Chebyshev) from the structure, or from the centre of the living Echoes; with no free cell at that distance it takes the nearest one farther away, then the nearest one closer. Between cells at the same distance, a cell within `arrival_spread_distance` of an earlier pick costs `arrival_spread_penalty`. ENDURE adds the distance error and that cost together, so there the spread can win over the distance. Ties take the enemy-side cell order. `arrival_distance` 0 = that order alone. `objective_state.arrivals_next_round` (these modes only) is true when enemies arrive at the end of the next round.
- **Defence engage (RECOVER, PROTECT, GUIDE_SPIRIT):** a party mover gets a DIRECT, CRITICAL `breaker` engage against a hostile within `data.combat.movement.pressure.objective_engage_radius` of the living relic, object or spirit (not while the totem is stolen). Besides the PROTECT anchor (above), two movers are **leashed**: the RECOVER holder (to the cells next to the relic) and, in a started GUIDE_SPIRIT escort, the only living Echo (not the spirit) within `escort_radius` of the spirit (to that radius). A leashed mover keeps its own duty goal in the DIRECT bucket; its near engage is TACTICAL; its `engage` and `intercept` goals and options end only on leash cells (`build_goals` returns `bound_goal_ids`). The `withdraw` goal under collapse is not leashed. The holder is designated again at the round end when the holder is dead.
- **ENDURE:** no defensive-default bias injected. Dual-win: survive every phase OR clear the field after the last arrival.
- **PURIFY_SHRINE:** ring-defend `directive_intent_weights` injected for **NON-purifier echoes only** (purifier target selection untouched).
- **PURIFY_SHRINE rite** (from Realm position 1, with `rite_enabled`; `ShrineService.rite_enabled` is the one test). Without it `objective_params` is `{}` and every older rule stands. `EncounterSetupService._setup_shrine_rite` writes `objective_params.arrivals` ([{ round, count, last }], `CombatRoundSpawnService.shrine_schedule`) and `strong_units` (the last wave) once; `apply_shrine_wave_spawn` runs after the ENDURE spawn and never moves the schedule. `CombatRoundShrineService` owns the count: it runs first in `_end_round`, so it reads a purify stack of this round before the tick. **Line:** the rules of PROTECT (`protect_anchor_id`, role `holder`, leash, `place_start_enemies`, `place_line`, `held_enemies`, `turn_facts`), first anchor `purifier_id`. A ready purify comes before the attack of the anchor. **Health:** `objective_params.shrine_max_hp` replaces the structure value (200) at setup. In a rite the movement snapshot publishes no `purifier_id`, because one mover has one role. **Purify:** the turn ctx key `purify_open` is false while the shrine is not contested; `ShrineService.purify_ready` is the one readiness test. **Pace:** par = `hold_rounds`; the rank counts reached enemies. **Stalemate:** the countdown to the last wave (`objective_countdown`) and the count are progress.

**New `combat_state` fields (Distinctiveness):** `recover_holder_id` (String), `recover_reinforce_count` (int), `waves_spawned` (int), `total_waves` (int), `all_waves_spawned` (bool), `totem_stolen` (bool), `totem_carrier_id` (String), `protect_counter` (int), `hold_contest_rounds` (int), `hold_contested` (bool — RECOVER and the shrine rite, the last round), `protect_anchor_id` (String — PROTECT with `hold_line`, and the shrine rite).

**New `objective_state` snapshot fields (Distinctiveness):** `objective_invulnerable` (bool — suppresses HP bar draw), `waves_remaining` (int), `wave_total` (int), `totem_stolen` (bool), `protect_progress` (int), `protect_required` (int). ENDURE only: `phase_kind` ("attack" or "survive"), `phase_index` (1 to 3), `phase_rounds_left` (includes the round in progress, or the next round between rounds); `waves_remaining` = attacks not started. RECOVER and the shrine rite only: `hold_contested` (bool), `hold_contest_rounds` (int), `contest_rounds_per_point` (int, 0 = no slowed count). PROTECT and the shrine rite only, each with its rule on: `anchor_id` (String, "" = none), `held_enemies` ({ enemy id: Echo id }). Shrine rite only: `last_wave_next_round` (bool), `last_wave_arrived` (bool); `hold_progress` and `hold_required` are its count.

**New balance keys (Distinctiveness — under `data.combat.objective_modes`):**
- `recover`, `protect`, `endure`: `arrival_distance`, `arrival_spread_distance`, `arrival_spread_penalty`
- `recover`, `protect`: `all_enemies_defeated_wins`, `reinforce_interval`, `reinforce_size`, `reinforce_group`, `reinforce_max_total`
- `recover`: `directive_intent_weights {}`, `contest_pauses_hold`, `contest_rounds_per_point`
- `protect`: `directive_intent_weights {}`, `objective_threatened_radius`, `theft_chance`, `double_damage_mult`, `protect_guard_radius`, `start_distance`, `hold_line`, `enemies_held_per_echo`, `engage_radius`, `anchor_starts_at_object`, `line_start_distance`, `anchor_guards_object`, `chase_carrier`, `enemy_strikes_object` (from `start_distance` on, each is optional: absent, 0 or false = that rule is off; checked at load by `ConfigValidator.validate_protect`)
- `endure`: `attack_count`, `attack_rounds`, `survive_rounds`, `enemies_per_echo`, `enemies_base`, `phase_fear_relief`, `wave_group` (checked at load by `ConfigValidator.validate_endure`)
- `purify_shrine`: `directive_intent_weights {}`, `rite_enabled`, and with the rite: `contest_rounds_per_point`, `wave_interval`, `wave_pct`, `wave_max`, `wave_group`, `arrival_*`, `last_wave_delay`, `last_wave_extra_min`, `start_keeps_strong_units`, `anchor_starts_at_shrine`, `start_distance`, `line_start_distance`, `enemies_held_per_echo`, `anchor_guards_object`, `contested_morale_loss`, `purify_clears_contest`, `drain_per_round`, `morale_loss_per_round` (checked at load by `ConfigValidator.validate_purify_shrine`). The rite length is in `realm_growth.objectives.shrine_rite_base` and `shrine_rite_max`, the shrine health in `shrine_hp_by_position`
- `data.actor.situational_muls.objective_in_range` and `objective_threatened` (real non-stub multipliers)

**Known limitations (Distinctiveness):** `objective_threatened_radius` defaults to 3 in the arbiter — tuning `data.combat.objective_modes.protect.objective_threatened_radius` in the JSON has no effect until that key is threaded from `data.combat` into the arbiter's `data.actor` `_cfg`. RECOVER holder gets no directive weight on round 1 (designated at first `_end_round`). PURIFY sharpen applies to non-purifier echoes only. A pre-existing PURIFY purifier-passivity bug (morale collapse → idle) is tracked as a separate future fix.

**GUIDE_SPIRIT mode (V2-STAGE-004 Phase 3c):** find a **NameBank-named spirit** (`is_spirit: true`, id `guide_spirit_01`), then either **protect it in place** or **escort it to a destination**. The `guide_mode` (protect|escort) is **seeded 50/50 per encounter**; whether the spirit **joins the battle** is a second seeded 50/50 roll.

- **Spirit actor.** Spawned **deep** (same depth scaling as RECOVER). Non-joining → `StructureActor` (faction `"structure"`, board movement owned by `_end_round`). Joining → `EnemyActor` with faction `"echo"` — a **fully-active ally** driven by `BehaviorArbiter`, with `_spirit_damage_mul` (0.75) applied in `CombatService._resolve_melee`. A joined spirit's HP bar is **NOT** suppressed.
- **PROTECT variant — guard-to-count.** A skittish spirit flees **1 deterministic away-step** when an enemy is within `skittish_radius` (3) and no echo is adjacent. Win = `guide_protect_counter ≥ duration_turns`; the counter advances **only** on rounds a living echo is within `escort_radius` (2, Chebyshev) of the living spirit and **NEVER resets** (accumulates). Reason `"spirit_protected"` sets `guide_spirit_protected: true` in the final snapshot (V2-ITEM-002 free-summon seam — flag only; reward wiring deferred).
- **ESCORT variant.** The spirit steps **1 cell/round** via `StageTerrain.next_step` toward the destination **only** when `escort_started` (a first-adjacency latch) AND a living echo is within `escort_radius`; if the next cell is occupied it waits. Win `"spirit_escorted"` on `destination_reached` (priority over `all_enemies_defeated`, mirrors PURSUE). Destination = a **seeded random walkable EDGE cell**, min-distance-guarded.
- **Both variants.** Spirit killed → `"spirit_killed"` defeat (early guard, priority over kill-win). A **joined** spirit is excluded from the `all_echoes_dead` check.
- **End-priority ladder:** 0 PURSUE `quarry_escaped` → **0b GUIDE_SPIRIT `spirit_killed`** → **0c `all_echoes_dead`** → **0d GUIDE_SPIRIT `spirit_escorted`** → 1 `all_enemies_defeated` → … → 9 GUIDE_SPIRIT protect guard-to-count win.

**GUIDE_SPIRIT board override:** long/winding board via `data.combat.board.guide_spirit_override.long_multiplier` (5.0), randomised wide-or-tall per encounter seed (same POST-clamp exception as PURSUE — intentionally exceeds `max_cols`/`max_rows`).

**New `combat_state` fields (GUIDE_SPIRIT):** `guide_mode` (String), `spirit_id` (String), `spirit_joins_battle` (bool), `escort_started` (bool), `destination_col` (int), `destination_row` (int), `destination_reached` (bool), `guide_protect_counter` (int). `guide_mode` / `spirit_joins_battle` / destination are seeded via `objective_params` into `CombatState.create()`.

**New `objective_state` snapshot fields (GUIDE_SPIRIT):** `guide_mode`, `spirit_alive`, `spirit_hp`, `spirit_name`, `spirit_joins_battle`, `destination_reached`, `destination_pos`, `rounds_remaining` (= `duration_turns − guide_protect_counter`).

**New RNG namespaces (GUIDE_SPIRIT, append-only):** `combat.guide_mode.<enc>`, `combat.guide_spirit_joins.<enc>`, `combat.spirit_name.<enc>`, `combat.spirit_destination.<enc>`, `combat.guide_spirit_board.<enc>` (all seeded per encounter; dev overrides use draw-then-override to preserve RNG order).

**New balance keys (GUIDE_SPIRIT):** `data.combat.objective_modes.guide_spirit` block (incl. `escort_radius`, `skittish_radius`, `spirit_damage_mul` 0.75, `spirit_def_id`, `duration_turns`, growth keys), `data.combat.board.guide_spirit_override.long_multiplier`, `data.stages.objective_types.guide_spirit` (UI entry). `pursue` + `guide_spirit` appended to both realms' `objective_pool` and the `foundation_objective_pool`. `resolve_objective_params` `"guide_spirit"` arm propagates ALL balance keys.

**GUIDE_SPIRIT barks:** `data/bark/spirit_barks.json` — 4 contexts (`spirit_first_adjacency`, `spirit_escort_start`, `spirit_guide_win`, `spirit_killed`), loaded via `FlowRuntime._load_spirit_barks()` (contact_responses lazy-load pattern), fired via `_fire_spirit_bark` (posmod variation) into `round_bark_events`.

**GUIDE_SPIRIT dev override:** `combat_objective guide_spirit [protect|escort] [join|nojoin]` sets `FlowContext.dev_guide_mode` / `dev_guide_joins`; both use draw-then-override so the seeded RNG order is preserved.

**Known limitations (GUIDE_SPIRIT):** escort has no timeout — a permanently blocked path (should not occur given `StageTerrain` guarantees ≥2-wide bridges) would stall the escort. `ActorService.get_threatened_ally` may select the joined spirit as a guard target (accepted as thematic). Board movement is owned by `_end_round` only for STRUCTURE spirits. A joined spirit moves under the arbiter. In escort mode it gets an `advance` goal (DIRECT, CRITICAL) to the destination cell while the escort is started and a living non-spirit Echo is within `escort_radius`; its combat goals stay.

**`next_step` target-directed pathing contract (V2-STAGE-004 Phase 3, `StageTerrain.next_step(from, dist_field, walkable, target={})`):**
Among neighbours that share the minimum BFS distance, `next_step` tiebreaks **toward the target** (chebyshev-distance → then manhattan → then stable sort). The `target` dict (`{"col":int,"row":int}`) is threaded from both callers — `GridService.move_toward` (combat movement) and `FlowRuntime._handle_stage_advance_turn` (exploration). Without the target, equal-BFS neighbours were resolved by sort order, producing a systematic up-left/top-left drift visible in both game modes. **Contract: never call `next_step` without a target when directional fidelity matters.**

**Actor-id uniqueness invariant (V2-STAGE-004 Phase 3):**
Combat requires every actor to have a **unique, non-empty id**. Duplicate or empty ids freeze the id-keyed round loop. Enforcement is three-layer:
1. `SaveService` — repairs empty/duplicate echo ids at load, preserving id→roster attribution.
2. `ActorSchema.validate()` — fails on empty `id` field (use `has_all_required_fields()` for structural-only checks that should not fail on empty id).
3. `FlowEncounterState._ensure_unique_actor_ids()` — guards at encounter assembly before actors are passed to `CombatState.create()`.

`EchoActor.from_echo(echo)` uses `has_all_required_fields()` as a build-assert (structural check only). Never call `validate()` on a freshly-built EchoActor dict before its id is assigned.

### V2-STAGE-004 Phase 4 — Conversation→Combat Seams, Earned Return Recruitment & Contribution Ledger (STORY NOW DONE)

Closes the last STAGE-004 gap: STAGE-003 conversation outcomes now reach combat, and a surviving companion can be earned into the roster. **Suite: 882 tests, all passing.**

**Temporary Ally auto-join (`core/actors/ContactActorBuilder.gd`, pure static, mirrors the P3c joined-spirit build):**
- `ContactActorBuilder.build(contact: Dictionary, cfg: Dictionary, t: int, level: int) -> Dictionary` — builds an echo-faction combat actor from a good `temporary_ally` `ContactModel` via `EnemyActor.from_definition(defn, t, actor_cfg)` (`data.actor.enemy_types.temporary_ally` is the stat template — a `ContactModel` carries no combat stats of its own). Sets `faction:"echo"`, `is_ally: true`, `_ally_damage_mul` (config `data.contact.ally.damage_mul`, default 0.75, applied in `CombatService._resolve_melee` the same way `_spirit_damage_mul` is), and a deterministic `archetype_birth` (`PersonalityArchetype.from_traits`) so `RecruitmentService` never has to re-derive it later.
- `FlowEncounterState.enter()` injects the built ally PARTY-SIDE on a walkable cell when `explore_map.ally_contact` is set and `ally_consumed_in_encounter` is false.
- `CombatState.check_end_condition`'s `all_echoes_dead` check excludes `is_ally == true` actors, the same way it already excludes `is_spirit == true` (P3c).
- Consumed after exactly ONE battle: `explore_map.ally_consumed_in_encounter` set `true` once the ally has fought.
- Ally death → a small party morale/fear knock, applied to all OTHER living echoes (never to spirit/ally recipients themselves).
- Visual: ⊕ ALLY badge in Mist Blue `#7AB5C8`, `EchoCardAllyAccent.tres` board-token ring — same visual family as the P3c spirit gold accent, distinct color.

**Failed Claimant → immediate combat:** on a hostile Claimant outcome, `FlowRuntime._apply_contact_outcome()` sets `flow_ctx.active_encounter_objective_index = -1` (forces `COMBAT` mode, bypassing the stage's normal objective) and `explore_map.combat_intro_reason = "claimant_hostile"`, then transitions to `flow.encounter`. `FlowEncounterState` reads `combat_intro_reason` and, when it equals `"claimant_hostile"`, surfaces `data.contact.claimant.combat_intro_line` on the pre-battle panel.

**Failed non-objective Charge → pressure (not immediate combat):** a failed non-objective Charge conversation instead sets `explore_map.hostile_charge_sit_id` (no immediate transition). The marker is consumed **exactly once**, by the objective-params of the first PROTECT or ENDURE combat fought afterward (`FlowEncounterState`, reads `data.combat.charge_pressure`): PROTECT gets `+protect_duration_bonus` added to `duration_turns`; ENDURE gets `+endure_wave_bonus` enemies in each attack. PROTECT is clamped to `duration_max`. `flow_ctx.encounter_ctx.charge_pressure_applied` is set on the encounter that consumes it and surfaces as `objective_state.charge_pressure_applied`; `ObjectiveBanner` shows an Amber "Pressure raised" marker. Parallels the existing unscouted-approach `surprise_fear` modifier (P3a) as a second config-driven pre-combat pressure lever.

**RecruitmentService (`core/sanctum/RecruitmentService.gd`, pure static) — "Earned Return":**
- `compute_recruit_chance(ally_actor, source_contact, party_echoes, contribution_entry, rounds_total, cfg) -> { chance, conversation, combat, fit }` — additive, base 0, `chance = clampi(conversation + combat + fit, 0, cfg.cap)` (`cap` default 75). Three components, each a POINT allocation (not a fraction) capped at its own `cfg.*_max`:
  - `conversation` ∈ `[0, conversation_max]` — blend of talk-quality (final morale/fear vs. `conversation_good_fear_max`/`conversation_good_morale_min`) and engagement (`conv_score_sum` / `winning_turns` ratio).
  - `combat` ∈ `[0, combat_max]` — remaining-HP ratio, rounds-survived ratio, offensive output (`damage_dealt + kills×baseline`) normalized against `combat_subweights.offensive_damage_baseline` — **this is the contribution ledger's first consumer**.
  - `fit` ∈ `[0, fit_max]` — vector-profile cosine similarity (contact virtue wheel → `vector_scores` keyspace via `cfg.virtue_vector_key`, canonically `data.contact.virtue_vector_key` — V2-PROG-012 Phase 9), archetype match/rival bonus (`BondService.is_rival_archetype_pair`), and derived-stat closeness vs. the party average.
  - **Invariant:** the three returned ints always sum to exactly `chance`. When the raw sum exceeds `cap`, components are rescaled down via the largest-remainder method (floor each exact share, hand out the leftover one unit at a time to the largest fractional remainders) — never via independent rounding, which could break the sum.
- `roll(chance: int, rng: RandomNumberGenerator) -> bool` — single seeded draw (`rng.randi_range(1,100) <= chance`); `rng` must already be seeded by the caller under the append-only namespace `combat.<encounter_id>.ally_recruit`. Honors `FlowContext.dev_force_recruit` via draw-then-override (RNG order preserved even when the debug override fires).
- `promote_ally_to_echo(ally_actor, source_contact, save_data, cfg_data, logger, t) -> String` (returns new `echo_id`) — a **direct builder, NOT `EchoFactory`** (EchoFactory's v1/v2 RNG draw order is immutable and a recruited companion has no RNG-driven birth). Mints a roster echo: `origin: "recruited_ally"`, `rarity: "uncalled"`, `rank: 1` / `level: 1` (Standing 1), traits carried from the ally's battle build, stats re-derived fresh via `DerivedStatService.compute_stats()`, `vector_scores` built from the source contact's `virtue_primary`/`virtue_secondary`. **Seeds a NEGATIVE companion bond debuff** (`data.contact.recruitment.companion_bond_debuff`, default −30) against every roster echo that existed before the promotion, via `BondService.apply_pair_changes()`.
- **Gate (enforced by the caller, not this service):** ally must be ALIVE at battle end AND the encounter must be a VICTORY.

**Companion invite is a SANCTUM EVENT — design change from the original plan (a Resolve-panel accept/decline).** A successful `roll()` writes a durable `sanctum.companion_invite` dict (ONE pending max — a no-stack guard discards a second success while one is already pending, logged `sanctum.companion_invite.discarded`). `FlowSanctumState.build_snapshot()` projects it as `data.companion_invite` (`{}` when none pending). `SanctumScreen` requests modal id `companion_invite`; AppRoot presents the blocking `CompanionInviteModal` on every Sanctum entry until the player decides, including across sessions. Actions `sanctum.companion.accept` (`FlowRuntime._handle_companion_accept`, calls `promote_ally_to_echo()` then clears the invite) / `sanctum.companion.decline` (`FlowRuntime._handle_companion_decline`, clears with no roster mutation) — both no-payload. **Removed from Resolve:** the old plan's `cta.recruit_accept`/`cta.recruit_decline` + `ally_recruit_offer` resolve-snapshot projection do not exist — recruitment offers never appear on `flow.resolve`.

**Combat Contribution Ledger (Tier 1):** `EncounterContext.echo_action_logs` (previously echo-only, keyed by echo id for XP contribution) is generalized to **all factions** (echo/enemy/spirit/ally). Every entry now carries `damage_dealt: int, damage_taken: int, kills: int` (plus the pre-existing `melee_count`/`guard_count`/`kill_count`/`total_count`/`survived` XP fields) via `FlowRuntime._new_contribution_ledger_entry()`. Populated at the single melee resolution choke in `FlowRuntime._resolve_next_actor()` — `kills` increments when `defender_hp_after <= 0`. Projected into the final resolve snapshot as a `contribution` sub-dict (per actor). **`ProgressionService` is byte-identical** — it already read this dict by keyed lookup, so widening it to non-echo factions is purely additive; XP math is unaffected. This is the ledger `RecruitmentService`'s `combat` component reads.

**Combat Contribution Ledger (Tier 2 — support/defensive, S14b):** the same ledger entry gains five additive fields. `guards_granted`, `morale_given`, `fear_relieved`, `support_actions` are **support** metrics, **echo-gated** (attributed only to echo-faction acting actors); `morale_given`/`fear_relieved` are **effective post-clamp** points delivered to *allies* (self-effects excluded). `fear_inflicted` is an **offensive** metric (fear dealt to whoever the actor hits), **all-faction**, written directly at the per-hit fear choke (mirrors `damage_dealt`). Unlike offensive damage (one choke), support effects live at ~10 scattered inline sites — `ActorStateMachine` (`hold_ground`/`steady_call`/`interpose`/Seer `idle_fear_aura`/leadership auras `inspire_aura`/`steady_presence`/`calm_fear`/`fear_read`/`rally_call`) and `FlowRuntime` (kill ripple + `kill_momentum`). Each site accumulates onto a transient `actor["_support_tally"]` dict during the actor's turn (the established `_expression_band`-on-actor-dict pattern — `ActorStateMachine` never references `EncounterContext`); a **single fold** `FlowRuntime._fold_support_tally(actor, ectx)` merges the tally into `echo_action_logs` once per turn (echo-gated) and **always erases it** so a stale tally can never double-count. **Zero behaviour change** to the effects themselves; **`ProgressionService` and `RecruitmentService` remain byte-identical** (they read only their named fields; the new keys are ignored). Excluded from attribution: passive/environmental sites with no acting actor (round fear tick, periodic morale decay, shrine drain, ally-KO contagion, near-death self-reaction, idle-round helplessness, witness/overwhelm).

**Companion origin tag:** the additive `echo["origin"]` field (`"recruited_ally"` for companions, absent/empty for summoned echoes) is projected in every sanctum-family snapshot and drives a ⊕ Companion badge on every Sanctum echo surface: `SanctumScreen` hub strip + echo detail, `EchoPartyScreen` list/cards/detail.

**Debug commands (F1 panel, dev-only; see Action Type Registry for exact types):** `spawn_ally`, `force_claimant_combat`, `force_charge_pressure [on|off]`, `force_recruit <success|fail|clear>`.

**guide_spirit routing fix (pre-existing Phase 3c soft-lock, discovered and fixed while wiring these seams):** `SituationResolutionService._ASYNC_OBJ_TYPES` was missing `"guide_spirit"`. A guide_spirit **OBJECTIVE** situation therefore fell through to the `"in_explore"` flavor-text branch instead of routing to real combat, and never set `completed` — silently soft-locking stage advancement whenever a guide_spirit objective was rolled. Fixed by appending `"guide_spirit"` to the array (it was already present in the sibling `_ASYNC_SIT_TYPES`-adjacent combat routing everywhere else in the P3c contract above).

**Historical Phase 4 workaround — superseded:** Phase 4 temporarily bounded the
Resolve body and raised a RealmShell-owned overlay above the EchoBar to unblock its
playtest. The general responsive/layering refactor supersedes that add-order fix:
Resolve now requests `realm.resolve` from the AppRoot layer-40 `ModalHost`. Its
full-viewport blocker covers persistent chrome, while its authored safe card uses a
bounded body and reachable footer actions.

**New save fields (all additive):**
- `explore_map.ally_contact` (Dictionary), `explore_map.ally_contact_id` (String), `explore_map.ally_consumed_in_encounter` (bool), `explore_map.hostile_charge_sit_id` (String), `explore_map.combat_intro_reason` (String), `explore_map.ally_recruit_rolled_encounter_id` (String — guards a single recruit roll per encounter).
- `sanctum.companion_invite` (Dictionary, `{}` = none pending).
- per echo: `echo.origin` (String, additive companion marker).

**New action types:** `sanctum.companion.accept`, `sanctum.companion.decline` (see Action Type Registry).

**New config (`data/balance.json`):** `data.contact.ally` (`def_id`, `damage_mul`), `data.contact.recruitment` (cap/component weights/subweights — see `RecruitmentService` doc comment for the full formula), `data.contact.claimant.combat_intro_line`, `data.combat.charge_pressure` (`protect_duration_bonus`, `endure_wave_bonus`), `data.actor.enemy_types.temporary_ally`.

**New tests:** `tests/RecruitmentServiceTests.gd`, `tests/ContactActorBuilderTests.gd`, `tests/Stage004SeamTests.gd`; extended `tests/CombatStateTests.gd`, `SituationResolutionServiceTests.gd`.

**Visual language:** ally/companion = Mist Blue `#7AB5C8` + ⊕ Odo Nnyew glyph — a third combat-visual family distinct from the P3c spirit gold nimbus and standard enemy red.

**Deferrals (tracked, not blocking):** Tier-2 support-attribution ledger (guard/heal/utility contribution, not just damage); `is_kill` dead-code fix (pre-existing, unrelated to this phase); recruitment-config de-duplication (`conversation_good_fear_max`/`conversation_good_morale_min` duplicate thresholds `ConversationService` already defines elsewhere); in-explore objective-completion guard (defense-in-depth beyond the guide_spirit fix above). Plus the original STAGE-004 deferrals carried forward: item rewards → V2-ITEM-002, enemy pressure roles → V2-COMBAT-002.

**V2-STAGE-004 is now fully DONE.** All phases shipped: P0–P3c (PRs #27/#28/#29/#30/#33/#36/#37), P3a, P5 (#38), P4 (this phase).

### SanctumLayoutService (`core/sanctum/SanctumLayoutService.gd`)
Pure-static `RefCounted`. V2-SANCTUM-002. No Nodes, no UI refs.

**Signatures:**
- `snapshot_layout(save_data, inst_snapshot: Array = []) -> Dictionary` — returns `{ tiles: Array }`. Each tile: `{ x, y, kind }`. Kind values: `"floor"`, `"ase_flame"`, `"institution"`.
- `snapshot_occupants(save_data, roster: Array = [], active_party_ids: Array = [], inst_snapshot: Array = []) -> Array` — returns Array of occupant dicts. Each occupant carries `kind`, `id`, `name`, `x`, `y`. Echo occupants also carry `emotional_status: String`.
- `compute_valid_placement_cells(save_data, inst_snapshot: Array = []) -> Array` — returns `Array[Vector2i]`. Valid cells are adjacent (8-dir) to an existing floor tile, not occupied, not already a floor tile, and not within Chebyshev-2 of any institution or the Ase Flame.
- `ensure_layout(save_data, inst_snapshot: Array = []) -> void` — ensures Ase Flame tile at (0,0), institution tiles at their stored positions, and bridge floor tiles.
- `ensure_starter_occupant(save_data, roster: Array = [], active_party_ids: Array = [], inst_snapshot: Array = []) -> void`
- `check_placement_validity_from_data(cell: Vector2i, floor_cells: Array, occupied_cells: Array) -> Dictionary` — returns `{ "valid": bool, "reason": String }`. Checks 4 rules in order: occupied → already floor → exclusion zone (Chebyshev-2 from any occupied cell) → not adjacent to any floor tile. No save_data needed — operates on pre-computed arrays from snapshot.
- `get_bridge_preview_from_floor(target: Vector2i, floor_cells: Array) -> Array` — returns `Array[Vector2i]` of bridge floor cells that would be auto-generated if an institution were placed at `target`. Up to 2 cells. No state mutation. No save_data needed.

**`sanctum_occupants` kind values:**
| Kind | Meaning |
|---|---|
| `"ase_flame"` | Permanent spiritual anchor at (0,0). Always first entry. |
| `"institution"` | Established or candidate institution marker. |
| `"echo"` | Roster echo. Carries the canonical player-facing `emotional_status` field. |

**`emotional_status` in echo occupants:** computed at snapshot time via `EmotionStatusLean.status_of_emotion(emotion)` (`EmotionService.get_emotional_status` with the larger of `fear_current` and `fear_base`) — not stored in save. `SanctumOccupantLayer` resolves token fill through `EmotionPresentation`; `morale_tier` must not appear in the occupant projection.

**Ase Flame:** hardcoded at `Vector2i(0, 0)`. Never goes through `InstitutionService`. Never in valid placement cells.

**Institution positions:** stored in `save_data.sanctum.institutions[inst_id].position` as `{ "x": int, "y": int }`. Added by `InstitutionService.establish()` when placement is confirmed. Safe default `{ x:0, y:0 }` added by `SaveSchema` repair.

### BondService (`core/sanctum/BondService.gd`)
Pure-static `RefCounted`. It is the one bond API: a signed score (-100..+100) between two Echoes, with 11 tiers. The explanation is in `docs/bond-system.md`.

`cfg` is `ConfigService.get_bond_cfg(config_service)`: `thresholds`, `tier_cuts`, `triggers`, `behavior`, `recovery`, `rival_archetypes`, `bond_scale`, `limits`, `pull`, `situations`. The service never reads config itself.

**Three faces.** Ask: pure reads. Resolve: a situation and its inputs give an Outcome, and nothing changes. Apply: the only writer of `bonds[]`. No function saves. The caller applies emotion, saves and logs its own events.

**Ask: pairs and tiers**
- `canonical_pair(a, b) -> Array`, `get_edge(bonds, a, b) -> Dictionary` (`{}` when none), `get_bonds_for_actor(bonds, actor_id) -> Array`
- `get_tier(strength, cuts = DEFAULT_TIER_CUTS) -> int`, `get_tier_name(tier)`, `get_tier_phrase(tier)`, `tier_entry_strength(tier, cfg) -> int`
- `get_bond_type(strength, thresholds) -> String` ("friend", "neutral" or "rival"), `side_of(bond_type) -> String` ("" for neutral)
- `view(bonds, cfg, a, b) -> { exists, strength, tier, tier_name, type }`, `type_of(bonds, cfg, a, b)`, `connected(bonds, cfg, a, b) -> bool`
- `web(bonds, cfg, echo_ids)`, `near(bonds, cfg, echo_id, ids)`, `pairs_in_party(bonds, party_ids, thresholds, bond_type)`
- `rival_count(bonds, cfg, echo_id, ids) -> int`, `support_and_density(bonds, cfg, actor_id, ids)`, `support_and_density_of(edges, cfg)`
- `is_rival_archetype_pair(arch_a, arch_b, rival_pairs) -> bool`

**Ask: what the player sees**
- `met_partners(bonds, actor_id)`, `shown_partners(bonds, actor_id)`, `has_met(edge)`, `met_source(edge)`, `is_met_only(edge)`
- `entries_for(actor_id, partner_ids, roster, bonds, cfg)`, `shown_rows(actor_id, roster, bonds, cfg)`
- `side_counts(rows)`, `level_counts(rows)`, `strongest_first(rows)`, `best_first(rows)`
- `left_behind_lines(bonds, echo_id, roster)`, `left_behind_words()`, `rite_fallout_words()`, `them_word(echo_id, roster)`, `their_word(echo_id, roster)`

**Ask: path distress and pull**
- `distress_of(echo, path_losses, cfg_data, rolls = {})`, `distressed_ids(party, path_losses, cfg_data, rolls = {})`, `health_line(echo, cfg_data) -> int`, `strongest_distress(distressed_ids, party, ctx, cfg) -> String`. `cfg_data` is the balance `data` block, not `cfg`.
- `pull_of(rescuer_id, rescued_id, ctx, cfg)`, `pulls_for(rescued_id, party, ctx, cfg)`, `pull_from_parts(parts, cfg)`, `pull_band(pull, cfg)`, `sure_override_strength(cfg)`
- `override_pick(record, party, bonds, cfg, used) -> { echo_id, band, break_away }` or `{}`
- `split_chance(strength, emotion_term)`, `split_seed_path(stage_id, turn, rescuer_id, rescued_id)`, `split_roll(p, seed_root, path) -> bool` (the only random draw)
- `situation_numbers(cfg, block)`, `left_behind_mark(echo_id)`, `break_away_mark(echo_id)`

**Resolve**
- `resolve(situation, inputs, bonds, cfg) -> Outcome`. Situations: `combat_triggers`, `combat_aftermath`, `rival_seeds`, `contact_effects`, `rite_non_chosen`, `vow_break`, `companion_join`, `party_met`, `distress_rescue`, `distress_abandon`, `soft_defeat`. The doc comment on `resolve` lists the inputs of each.
- Outcome keys: `pair_changes`, `emotion_deltas`, `recovery_modifiers`, `marks_add`, `marks_remove`, `incident_seeds`, `health_delta`, `bark_requests`, `info`, `event_key`. An unknown situation sets `info.unknown_situation`.
- `new_outcome(event_key = "")`, `entries_at_step(entries, step)`. A caller with ordered steps applies the emotion of one step, then its pair changes.

**Apply**
- `apply_pair_changes(bonds, pair_changes, cfg, logger = null, t = 0, budget = null) -> Array`. It creates a missing record, clamps to ±100, and logs `sanctum.bond_updated` and `sanctum.bond_limited`.
- `apply_marks(bonds, marks_add) -> Array`, `record_met(bonds, pairs, source, t) -> Array`
- `new_pair_record(canon_a, canon_b) -> Dictionary` (the record shape; it writes nothing)

**Floor and cap** (`data.sanctum.bond_limits`). A change is automatic when it has an `event_key` that is not in `exempt_events` (`vow.break`, `recruit.companion_join`, `bond.rupture`). An automatic drop stops at `automatic_floor` (-60). A pair below the floor is not raised. One dispatch moves a pair by at most `per_dispatch_cap` (25) in net. Callers share one `budget` Dictionary for each dispatch.

**Saved:** `save_data["sanctum"]["bonds"]`, an Array of pair records. `actor_a < actor_b`.

| Field | Content |
|---|---|
| `actor_a`, `actor_b`, `strength` | the pair and its score |
| `events` | ring of `{ t, delta, reason, event_key, clamped? }` |
| `event_keys` | ring of the keys of `once` changes |
| `marks`, `mark_seq` | directed marks and the number of each one; `mark_seq` exists only after a mark |
| `last_changed_t` | tick of the last strength change; -1 when none |
| `met` | `{ source, t }`, or `{}` before the pair meets |

Ring sizes come from `events_ring_size` and `event_keys_ring_size` (8..16). A pair meets when its party enters a stage (`source` `"deployed"`), not on a party toggle.

**Derived, never saved:** tier, tier name, bond type, pull, distress, all display rows and lines.

**Words.** Tier names, tier phrases, the left-behind words, the rite preview words and the cap and floor reasons live in `BondService` (D-101). `ui/` types no bond level word. Screen sentences are in `data/ui/stage_why_text.json`. The spoken answers of the bond stop are in `StageBondInterrupt.ANSWER_LINES`.

**Tier table:**
| Tier | Name | Strength range | bond_type |
|------|------|----------------|-----------|
| +5 | Kindred | 90..100 | friend |
| +4 | Bonded | 70..89 | friend |
| +3 | Trusted | 50..69 | friend |
| +2 | Friendly | 30..49 | friend (friend_min=30) |
| +1 | Familiar | 10..29 | neutral |
| 0 | Indifferent | -9..9 | neutral |
| -1 | Wary | -10..-29 | neutral |
| -2 | Tense | -30..-49 | rival (rival_max=-30) |
| -3 | Resentful | -50..-69 | rival |
| -4 | Rival | -70..-89 | rival |
| -5 | Nemesis | -90..-100 | rival |

**`bond_entries` per echo** (in `flow.echo_party` snapshot): `Array[{ echo_id, name, tier, tier_name, strength, bond_type, left_behind?, left_behind_word? }]` — sorted by tier ascending (most negative first). Empty when no bond is shown. The two `left_behind` keys exist only when the pair carries a left-behind mark; both Echoes' rows get them (D-130). A marked pair is shown even when it never met (D-133). The word comes from `BondService`; `ui/` types no bond word.

**`left_behind_lines` per echo** (V2-BOND-004; `flow.echo_party` `echoes[]` and `flow.sanctum` `echo_detail_roster[]`): `Array[{ dir, text }]`, `dir` = `"left"` (this Echo left others behind; one line, up to 4 names, most recent first, then "and N more") or `"was"` (this Echo was left behind). The key exists only when there is a line. Built by `BondService.left_behind_lines`.

**Left-behind mark** (saved on the pair in `bonds[]`): `marks[]` holds `left_behind:<abandoned echo id>`; `mark_seq[mark]` is its number, written once by `BondService.apply_marks` (every new mark gets one, `break_away:` too): one more than the highest number in `bonds[]`, so the order survives a restart. It is not a time. A mark stays until a repair clears it (D-129).

**Combat triggers** (`data.sanctum.bond_triggers`; situation `combat_triggers`, run by `BondConsequenceService.apply_combat_bond_triggers` at the end of a won Realm fight):

| Trigger key | Delta | Condition |
|---|---|---|
| `shared_combat_proximity` | +1 | Each Echo pair in the fight |
| `shared_stage_win` | +3 | Each Echo pair on victory |
| `stage_defeat_shared` | -3 | Each pair of the party when all Echoes are benched and the party leaves (`soft_defeat`). A lost fight fires no bond hook. |
| `archetype_incompatible_shared_stage` | -5 | Incompatible archetype pair |
| `ko_incompatible_no_protect` | -10 | Incompatible pair, one or both KO'd, neither guarded |
| `protect_action_for_ally` | +8 | Friend pair where either has guard_count > 0 |
| `witnessed_ally_sacrifice` | +12 | Pair is not neutral, exactly one KO'd |
| `near_wipe_survival_together` | +10 | Victory, at least one KO, both of the pair survive |

Nine keys are in config and nothing reads them: `same_calling_shared_stage`, `adjacent_calling_shared_stage`, `shared_stage_win_streak_3`, `guard_withheld_ally_endangered`, `reckless_advance_ally_exposed`, `vector_opposition_shared_stage`, `directive_deviation_repeated`, `morale_contagion_negative`, `three_plus_stages_incompatible`.

**`rival_incidents`** (BOND-002, seed for SANCTUM-005): canonical `[a_id, b_id]` pairs appended to `sanctum["rival_incidents"]` when a rival-type pair shares a won fight. Never cleared. Never duplicated.

### VowService (`core/sanctum/VowService.gd`)
Pure-static `RefCounted`. VOW-001 vow doctrine system.

- `unlock_vow(vow_id, discovered_realm, save_data, ctx, logger, t) -> bool` — marks vow as discovered in `sanctum.vows[vow_id]` at tier 1. Idempotent.
- `pledge_vow(vow_id, tier, cfg, save_data, ctx, logger, t) -> bool` — sets `sanctum.active_vow`. Fails if vow already active or vow not unlocked. Records `pledged_at_realm` (empty string if pledged from Sanctum) and `runs_at_pledge` (total run_count across all realms at pledge time).
- `break_vow(cfg, save_data, ctx, econ, logger, t) -> Dictionary` — clears `sanctum.active_vow`. Returns `{ morale_delta, fear_delta, ase_cost }` for caller to apply. Returns `{}` if no active vow.
- `release_vow(save_data, ctx, logger, t) -> void` — clears `active_vow` with no penalty. Used by natural release path.
- `release_vow_if_due(save_data, ctx, logger, t) -> bool` — called on every `flow.sanctum` enter. Checks if vow release condition is met; if so calls `release_vow()` and returns `true`. Release condition: if `pledged_at_realm` is non-empty → that realm is no longer `"active"`; if empty → total `run_count` across all realms > `runs_at_pledge`.
- `evaluate_stage_condition(save_data, party_echo_ids, cfg) -> Dictionary` — called at stage entry. Returns `{ status, morale_delta, fear_delta, should_auto_break }`. `status` is `"compliant"`, `"violated"`, or `"none"` (no active vow). Mutates `active_vow.consecutive_small_deployments` / `consecutive_same_calling_deployments` in save_data. Supports `tikoro_nko_agyina` and `praye_wokabomu`.
- `evaluate_engage_condition(save_data, situation, stage_id, cfg) -> Dictionary` — called at situation engagement (before `revealed` is set). Returns `{ status, morale_delta, fear_delta, should_auto_break }`. Tracks `consecutive_blind_engagements` in `active_vow`; resets on new `stage_id` via `blind_stage_id`. Supports `obi_nnim_kyere`.
- `evaluate_stage_complete_benefit(save_data, situations, cfg) -> Dictionary` — called at stage completion. Returns `{ morale_delta, fear_delta }`. Grants bonus morale if all situations were revealed before engagement (`obi_nnim_kyere`).
- `get_vow_snapshot_data(save_data, cfg) -> Dictionary` — returns `{ can_pledge, active_vow, available_vows[] }` for snapshot injection.

**Save fields** (inside `save_data["sanctum"]`):
- `vows: {}` — Dict keyed by vow_id → `{ tier: int, discovered_realm: String }`. One entry per unlocked vow.
- `active_vow: {}` — `{ vow_id, tier, pledged_at_realm, runs_at_pledge }` + runtime tracking fields `consecutive_small_deployments`, `consecutive_same_calling_deployments`, `consecutive_blind_engagements`, `blind_stage_id`. All tracking fields default to `0`/`""` via `.get(..., 0)` — no new top-level save keys needed.

**Balance fields** (inside `data.vows.definitions[vow_id]`):
- `vow_name`, `proverb_twi`, `proverb_en`, `description`, `benefit_label`, `tradeoff_label`, `breaking_cost_hint`, `unlock_description`, `unlock_scenario`
- `benefit`, `tradeoff` — Dicts with vow-specific condition thresholds and deltas
- `tier_effects` — Dict keyed by tier string → `{ multiplier: float }` (scales deltas)
- `breaking_costs` — Dict keyed by tier string → `{ ase, morale_delta, fear_delta, bond_score_delta, ekwan }`

**Vow definitions (V2-VOW-001):**
- `tikoro_nko_agyina` — "One head does not constitute a council". Stage-entry check: party ≥ 3 → morale bonus; party < 3 → fear penalty. Auto-break on second consecutive small deployment. Unlock: `small_party_all_survived`.
- `praye_wokabomu` — "When you remove one broomstick it breaks, but together they do not break". Stage-entry check: 2+ distinct `calling_origin` values → morale bonus; all same calling → fear penalty. Unlock: `full_roster_diversity`.
- `obi_nnim_kyere` — "If someone does not know, someone teaches". Engage check: revealed situation → morale bonus, blind → fear penalty. Stage-complete bonus if all situations scouted. Auto-break on second consecutive blind engagement in same stage. Unlock: `all_situations_scouted`.

**Release timing:**
- Pledged during a realm: released when that realm's status is no longer `"active"` (i.e. completed or abandoned).
- Pledged from Sanctum (no active realm): released when total `run_count` across all realms increases past `runs_at_pledge`.
- Early break: always available via `cta.break` — applies full penalty + EmotionRecoveryService.set_modifier on all roster echoes.

### ThreadService (`core/progression/ThreadService.gd`)
Pure-static `RefCounted`. V2-WEAVE-001 Thread crystallization and per-stage recovery utilities.

- `crystallize_threads(realm_id, save_data, cfg, t, logger) -> Array` — deterministic; no RNG. Reads `realm_recovery_segments`, derives weighted quality float, resolves count (1–3) and tier, writes Thread dicts into `save_data["sanctum"]["threads"]`. Returns Array of added Thread dicts. GDD §14.4: always ≥1 thread (`max(1, _resolve_count())`).
- `get_recovery_band(segments, cfg) -> String` — returns `"strong"` / `"compromised"` / `"weak"` for display. Used by stage-map snapshots.

**Call order:** `RealmService.contribute_segment()` BEFORE `RealmService.advance_stage()`. Then `ThreadService.crystallize_threads()` AFTER realm is confirmed complete (inside `FlowRuntime._handle_complete_stage()`).

**Config block:** `balance.json data.threads` — `segment_quality_by_grade`, `quality_tiers` (min_quality + weight per tier), `count_thresholds` (three/two/one).

**Thread dict shape:**
```
{ "id": "thread.realm.01.0", "virtue": "courage", "quality_tier": "clean", "realm_id": "realm.01", "run_index": 0 }
```

**Save location:** `save_data["sanctum"]["threads"]` — Dict keyed by thread ID.

### WeavingRiteService (`core/progression/WeavingRiteService.gd`)
Pure-static `RefCounted`. V2-WEAVE-002 foundation rite loop (deterministic; no RNG; no OS time).

- `get_candidates(thread, roster, save_data, cfg) -> Array` — candidate list sorted by fit, capped at `cfg.max_candidates`
- `resolve_outcome(echo, thread, save_data, cfg) -> "accept" | "reject" | "defer"`
- `apply_outcome(outcome, echo_id, thread_id, save_data, logger, t) -> void`
- `get_non_chosen_consequences(candidates, chosen_id, outcome, cfg) -> Array[{echo_id, name, morale_delta, fear_delta, bond_delta}]`
- `apply_non_chosen(non_chosen, chosen_id, sanctum, config_service, logger, t) -> int` — the one writer of the fallout (roster emotion and `sanctum.bonds`); `WeaveController` calls it on the save, the preview calls it on a copy.
- `preview_non_chosen(thread, chosen_id, save_data, config_service) -> Dictionary` — pure (V2-BOND-004, D-162). Runs `apply_non_chosen` on a copy for `accept`, `reject` and `defer`. It returns `{}` when no Echo can be affected.

**`data.fallout_preview`** (`flow.weaving_rite`, only in phase `invitation`; the key is absent when there is nothing): `{ <selected echo_id>: { title, title_note, heading, note, rows, more, more_text? } }`.
- `rows`: `[{ echo_id, name, tier?, tier_name?, bond_type?, effect, effect_text }]`. The three bond keys exist only when `BondService.shown_partners` lists the Echo for the selected Echo (D-190).
- `effect`: `"strain"` (some outcome lowers the bond) or `"unsettled"` (only morale or fear can change; today this is a pair at the bond floor).
- Order: `strain` first, then the strongest bond (an unlisted pair counts as strength 0), then roster order. At most `data.weaving_rite.fallout_preview_max_rows` rows (4). `more` counts the rows left out; `more_text` is present only when `more` > 0.
- The words come from `BondService.rite_fallout_words()` (approved, D-166). The UI writes no bond word.

**Outcome write contract:**
- `accept` — removes thread from `sanctum.threads`, appends `{id, virtue, quality_tier}` to chosen echo `woven_threads`
- `reject` — removes thread from `sanctum.threads`
- `defer` — keeps thread in reserve, appends mark to chosen echo `weave_memory_marks`

### CombatState (`core/combat/CombatState.gd`)
- `create(actors, objective, initiative_seed, init_cfg) -> Dictionary`
- `check_end_condition(actors, objective) -> { over: bool, victory: bool, reason: String }`

End condition priority:
1. `all_echoes_dead` → defeat (before every win, V2-PROG-017 D-29)
2. `all_enemies_defeated` → victory (not when `all_enemies_defeated_wins` is false; see the per-mode table). In a shrine rite, `shrine_destroyed` comes before it
3. `shrine_destroyed` → defeat (purify_shrine objective only)

**Standoff and last stand.** Checked last, in every mode: `no_progress_streak >= data.combat.stalemate.no_progress_round_limit` ends the fight as a standoff (`no_progress_forced_retreat`). The streak counts rounds with no damage and no new board state. In COMBAT, a streak of `stalemate.last_stand_streak` (3) sets `combat_state["last_stand"]` for all fighters (log `combat.last_stand`). While it is true, a badly hurt fighter gets no board fall-back `withdraw` goal, and `own_hp_low`, `own_hp_critical`, `outnumbered` and `last_echo_standing` give no situational score. It stays true until damage occurs. Fear, refusal and the retreat button do not change, so a fight with refusing Echoes can still end as a standoff. 0 or no key = off. The code also reads the streak in ENDURE, but there the countdown makes each board state new, so the streak stays 0 and the last stand does not start.

**Readiness score** (V2-COMBAT-001): determines turn order — asks "how ready is this Echo *right now*?"

Formula: `score = (speed × 3 + agi × 2) + archetype_mod + calling_mod + trait_mod + vector_mod + state_mod + seed_nudge`

- `state_mod` — `afraid × afraid_points + bold × bold_points`, from `data.combat.initiative_modifiers` (`afraid_points` −6.0, `bold_points` +5.0, PROPOSED DEFAULT). `afraid` and `bold` (0 to 1) come from the unsoftened emotional-status lean (`data.combat.movement.felt_state.band_lean`) at combat start, linear, no composure. The result may be a fraction. Code: `CombatState.initiative_cfg`, `CombatState.gd:180`.
- `seed_nudge` — `CampaignSeed.derive_from(seed, actor_id) % 10` (deterministic tiebreak, 0–9)
- **Calculated once at combat start — mid-combat morale recovery does NOT re-sort.**

Sort: descending by score. Tiebreak: input list position (stable — party echoes act before enemies on a tie).

**Morale vs fear — design split:**
- `state_mod` in readiness uses the **emotional status** (fear and morale together, read once at combat start). A bold Echo is more ready to act; an afraid Echo is less ready.
- Hesitation status uses **fear** (immediate threat response during the encounter). Fear accumulates in combat and degrades intent.
- **Do not conflate these axes.** A broken Echo can have low fear at combat start; a high-morale Echo can accumulate fear mid-fight.

**Consequence bands** (three named tiers — do not collapse):

| Consequence type | Trigger | Effect |
|---|---|---|
| **Normal** | fear < 40 | Full intent scoring; no modifier. |
| **Hesitating** | 40 ≤ fear < 80 (display boundary) | `_derive_status()` returns "hesitating"; `fear_factor` already degrades aggressive scoring in BehaviorArbiter. |
| **Refusing** | fear ≥ fear_threshold (dynamic per-actor) | Absolute Fear Rule fires; `actor.refuse` returned before behavior module called, except in the free turns after `refusal_max_in_row` refusals. |

Guard consequence types:
- **Guard** — `actor.guard` intent → `guard_state = true` on the acting Echo (self)
- **Interpose** — `actor.interpose` intent → `guard_state = true` on the protected ally

A guard stops a share of a melee blow (`CombatService.guard_share`, values in `data.combat.melee_damage`) and holds until the guard's own next turn. Damage is `atk x defence_k / (defence_k + def)`, then the morale, fear and other multipliers.

**V2-INFRA-005 dependency:** Must ship before any permadeath story. Owns `fear_base` permanent raise, grief consequences, and the emotional safety net after Echo death. Do not ship permadeath without it.

**V2-COMBAT-002 dependency:** Required for tonal realm differentiation. V2-COMBAT-001 scales enemy count only — type variety (making realms feel distinct in pressure and tone) belongs to V2-COMBAT-002.

### Shared Movement Contract, Pressure + Route-Arbitration Foundation (V2-COMBAT-002 Slices 1–5)

Slice 1 establishes deterministic movement vocabulary and topology primitives only. It does **not** switch combat, exploration, actor behavior, initiative, objectives, snapshots, saves, or UI to a new movement executor. Existing live behavior remains the regression baseline; V2-COMBAT-002 slices 2–6 own all later integration and player-facing behavior.

**Contracts (`core/movement/contracts/`, pure `RefCounted` data seams):**
- `MovementContext` separates authoritative topology/occupancy from planner-visible cells, actors, hazards, relationships, pressure, and history.
- `MovementProfile` records capacity provenance and control state. Capacity is capped at 6; structures use 0; capacity 1 is valid only with an exact, matching authored override (the approved non-joining GUIDE seam). Slice 1 validates these values but does not derive live actor capacity.
- `MovementGoal`, `MovementOption`, and `MovementIntent` preserve goal/option correlation, destination regions, truthful route cost, bounded slack, commitment, pressure/control sources, planned action, and declared fallback.
- `MovementEvent` and `MovementResult` preserve one strictly ordered authoritative history. Event projection must exactly match traversed cells, voluntary cost, forced steps, hazards, final destination, and terminal stop reason.
- Builders deep-copy mutable inputs. Validators accept exact field sets and return stable `{valid, reason, field}` diagnostics. Paths always contain destinations only and therefore exclude their origin.

**Weighted paths (`core/movement/MovementPathService.gd`, pure-static):** `shortest_path`, `reachable_cost_region`, and `validate_route` use positive integer destination-entry costs (default 1), never consume RNG, and never depend on Dictionary insertion order. Equal-cost routing prefers cumulative origin-to-destination line deviation, then relative progress, with numeric `(col,row)` ordering only as the irreducible final fallback. Returned paths exclude origin; unreachable and invalid inputs return explicit reason codes.

**Shared terrain edge authority (`StageTerrain`):** `is_legal_edge(from_cell, to_cell, walkable, bounds={})` and `legal_neighbors(...)` define stable 8-direction, bounds-aware topology for the new path service. Source and destination must be walkable. A diagonal is blocked only when **both** orthogonal side cells are solid; one open side permits it. Actor occupancy is intentionally not terrain solidity and never creates a solid corner. Empty `walkable` retains the legacy all-walkable sentinel, clipped when bounds are supplied.

**Accepted verification:** 1011/1011 full-suite tests; focused suites: movement contracts 33/33, movement paths 10/10, StageTerrain 27/27, combat terrain 16/16. Jeff's manual in-game regression pass confirmed the game behaves as before. Slices 2–6 remain deferred.

**Slice 2 exact planning contracts:** `MovementActionPlan` requires explicit internal `{type, target_id, payload}` actions; empty never means idle. `MovementPerceivedActorFact`, `MovementKnownHazardFact`, and `CombatPressureSnapshot` keep planning on exact perceived facts. `MovementGoal.validate(goal, mover_origin)` owns the rule that only a truthful `hold` region may contain the mover origin. Context/goal/option/intent validators remain exact-field, finite-number, stable-diagnostic boundaries; constructors deep-copy.

**Dormant combat pressure (`CombatPressureService.build_goals`):** validates context and the seven-mode pressure snapshot before producing at most one direct-objective, one tactical-alternative, and one combat-safety goal. Goal IDs, pressure sources, region order, urgency, and tie-breaking are canonical. The service reads perceived facts only and never owns mutation, target custody, mode progress, escape, kill-all, win, or loss authority.

**Dormant route options (`MovementOptionService.generate_options`):** plans only through cells that are both authoritatively walkable and perceived as plannable, with occupied destinations removed except the mover origin for truthful hold. It returns at most four mechanically distinct options using frozen style precedence. Terrain destination-entry cost plus validated directed edge surcharges determines route cost and commitment. Living perceived hostile controllers add a one-point surcharge to a controlled edge; known hazards are reported but do not add cost in Slice 2. Route metrics expose progress, exposure, congestion, cohesion, and commitment without embedding Calling/archetype/virtue identity in path generation.

**Directed path costs:** all three `MovementPathService` APIs accept optional `edge_costs`, keyed exactly `from_col,from_row>to_col,to_row`. Keys must be canonical adjacent directed edges and values must be nonnegative integers. The complete map is validated in sorted order before routing, preserving deterministic failures and insertion-order-independent results.

**Dormant complete-candidate arbitration (`BehaviorArbiter.select_movement_intent`):** validates the whole goal/option pool before caps or scoring, filters actor context to perceived IDs, and compares complete route-plus-action candidates. Existing visible Calling, trait, ten-virtue, fear, morale, maturity, Directive, situation, skill, vow, bond, and purifier layers remain operative. Spatial utility from `data.combat.movement.spatial_utility` is bounded and applied after existing action scoring but before vow/bond adjustments; purifier authority remains the final exact override. Route generation stays identity-neutral. The production `select_intent()` behavior is unchanged.

**Slice 2 acceptance:** 1081/1081 full-suite tests; focused suites: Slice 2 contracts 12/12, pressure 23/23, options/path 23/23, arbiter/legacy 70/70. Jeff's manual regression confirmed unchanged live behavior. Slice 3 owns movement-profile derivation, shared execution, fixed hazard fixtures/effects, forced displacement, and ordered movement-plus-action activation. Special carry/retreat/interpose/protect/pursue mechanics, party stage movement, and player-facing presentation remain assigned to Slices 4, 5, and 6 respectively.

**Slice 3 — profile derivation, shared executor, fixed hazards, ordered activation (dormant).** Five new pure/static services under `core/movement/`, all deterministic, none wired into live combat (live cutover is Slice 6):

- **`MovementProfileService.derive_profile(actor, capacity_cfg, options={})`** — the single dormant source of live movement capacity. Capacity formula is **FROZEN**: `final = clamp(max(standing_capacity, aptitude_capacity), 2, 6)` (a `max()`, never a sum). `standing_capacity` bands S1–2 → 2, S3–5 → 3, S6–9 and above → 4 (ceiling 4; Standing 9 gets **no** auto-increase). `aptitude_capacity = 2 + (agi≥12:+1) + (agi≥18:+1) + Calling kra_soro (+1) + skill kra_soro_open_ground (+1)`; there is **no Standing term in aptitude** and `sum_okwanfo_shadow_step` is deferred. Reads Standing from `actor["standing"]` (falls back to `rank`), agi from `actor["stats"]["agi"]`, Calling from `actor["calling"]`, skills from `actor["equipped_skills"]`. Structures → capacity 0. A non-joining GUIDE spirit gets a capacity-1 authored override **only via an explicit `options.authored_override`** (never inferred from `is_spirit`). No `max_movement` is persisted to save; equipment-driven capacity is deferred to V2-ITEM-003. `derive_profile` stays state-blind (the par reads it). Live capacity is `derive_profile` followed by `apply_state_steps(profile, delta, capacity_cfg)` in `LiveMovementContextService`, with `delta` from `data.combat.movement.felt_state.steps`.
- **`MovementHazardService`** (+ fixed fixtures in `MovementHazardFixtures.gd`) — three fixed hazard types (`unstable`, `binding`, `burning`) with `resolve_cell_entry` and `resolve_end_activation`. A once-per-type-per-activation ledger (`{triggered:{unstable,binding,burning}}`) guarantees each hazard type fires at most once per activation. Unstable displacement is ranked by outward-progress, then angular deviation, with **no row/col bias**; a genuine tie yields `fallback_damage`. Forced displacement is free and cannot recursively retrigger Unstable.
- **`MovementExecutor.execute(context, intent, profile, hazard_ctx)`** — pure edge-by-edge traversal. Two-solid-corners diagonal legality goes through `StageTerrain.is_legal_edge` (occupancy is never terrain solidity — same rule as Slices 1–2). Dynamic occupancy is honored per edge; a hostile-controlled edge adds a once-per-edge `+1` surcharge (control sources sorted). Forced displacement is free. Events are emitted in one strictly ordered sequence; stop reasons are `reached_destination`, `commitment_spent`, `capacity_spent`, `no_route`, `blocked_edge`, `occupied`, `binding_stop`.
- **`CombatActivationService.activate(context, intent, profile, hazard_ctx, action_ctx={})`** — the ordered movement-plus-action pipeline: executor → action revalidation at the final cell → purpose-restricted fallback → declared resolved action (**declared, not executed**) → Burning end-of-activation resolution → KO/death truth → exactly one validated `MovementResult`.
- **Additive edits:** `HAZARD_TYPES` const added to `MovementKnownHazardFact.gd`; `data.combat.movement.{capacity, hazards}` added to `balance.json` (the `3/3` hazard damages are **PROPOSED DEFAULTS** pending Jeff's Slice-6 tuning); Slice-3 test suites registered in `AppRoot`.

**Slice 3 acceptance:** 1149/1149 full-suite tests (baseline 1083 → 1149), 0 failed; compile clean; five independent reviews all SHIP (0 blockers, 0 majors). **Dormant only** — nothing is wired into live combat; the live cutover is Slice 6. **Slice-6 carry-forward guardrails surfaced by review (NOT Slice-3 defects):** reconcile the `controlling_state` default between `MovementExecutor` (false) and `MovementProfileService` (true); guard `hazard_ctx.config` presence at the live call site; drive `mover_ko_only` from live actor state; ratify `_PURPOSE_FALLBACK_ALLOW`; ensure the live caller declares the guard/observe fallback; and confirm the `3/3` hazard damage against tuning. Special carry/retreat/interpose/protect/pursue mechanics → Slice 4, party stage-movement adapter → Slice 5, playable presentation + live cutover → Slice 6.

**Slice 4 — escape authority, guide-spirit activation, protect custody, board fall-back (dormant).** Three new pure/static services under `core/movement/` plus two additive extensions, all deterministic, none wired into live combat (live cutover is still Slice 6):

- **`PursueEscapeService`** — the **single escape authority** for PURSUE. Exposes `escape_cells`, `is_escaped`, `escape_graph`, and `cutoff_cells`. The `>= max - 1` **band** is the one escape predicate (`_is_escape_geometry`) along the board's long axis; `is_escaped` byte-replicates the live rule at `FlowRuntime.gd:2082-2087` so the Slice-6 cutover is **behavior-preserving**. `cutoff_cells` projects a shortest-route corridor off the escape graph — cells where `cost_to_quarry + cost_to_escape == min_escape_cost` — filtered to those a pursuer can reach no later than the quarry. This consolidates **four previously inconsistent inline escape computations** into one seam. **PURSUE quarry timing and economy are preserved unchanged; only cutoff *targeting* moves.**
- **`GuideSpiritActivationService.activate_spirit(spirit_actor, context, guide_state, hazard_ctx, capacity_cfg)`** — the non-joining spirit's objective-phase movement expressed as an explicit NPC activation through `CombatActivationService` plus hazards, rather than bespoke board movement. Authored one-cell pace comes from an `authored_override` capacity of 1. A hard `joined` precondition **refuses** joined spirits (they remain arbiter-driven). Escort takes the first step of `shortest_path`; skittish picks a neighbour ranked Chebyshev → Manhattan → threat-distance vector → obstruction-distance vector → numeric, which is **reflection-covariant** (no board-orientation bias). The spirit scores **no** objective progress (forced `0.0`) — objective truth stays with the existing round-end authority.
- **`ProtectCustodyService`** — PROTECT custody mechanics over an **immutable** `custody_state`. **Pickup IS the activation's single primary action** (`protect.totem_pickup`, `pickup_range` 1) — it is never a free side effect of moving. The totem follows its carrier across **both** voluntary and forced steps. Carrying costs **−1 carrier capacity**, applied so that the capacity-1-requires-`authored_override` invariant from Slice 1 still holds. **Theft transfers only on a successful ATTACK** (roll injected by the caller, strict `<`, **no internal RNG**) and **never on cell entry** — the no-op on entry is explicitly tested. An enemy carrier is move- and action-restricted and takes **double damage** via the existing `double_damage_mult` (no new multiplier invented). Drop/recovery cell is the carrier's current cell.
- **`CombatPressureService` extensions** — board fall-back reuses the **existing `withdraw` purpose**; no new purpose or option style was invented and `RetreatService` is untouched (see the design decisions below). For PURSUE the escape-graph cutoff is **PRIMARY**, overriding the authored `fallback_region`. For PROTECT, a stolen-totem cutoff projects from the **carrier's own** escape graph. Interposition/screen regions come from a Chebyshev-geodesic predicate, bounds- and walkability-filtered.
- **`MovementExecutor` extension (reaches into Slice-3 code).** Authored-override movers now get a **one-STEP pace that is independent of edge cost**: `step_allowance = mini(authored_override.capacity, commitment)` counted in **EDGES**, so a single edge is always affordable regardless of terrain cost or the `+1` hostile-control surcharge. Normal movers keep **byte-identical** cost-budget semantics. `voluntary_cost` still records the true spend and `remaining_capacity` clamps at 0.

**Slice 4 approved design decisions (Jeff):**
1. Custody model as above, including pickup-as-primary-action and theft-only-on-attack.
2. Board retreat reuses the existing `withdraw` purpose. "Withdraw from combat entirely" remains the separate `RetreatService` and is **out of scope**.
3. PURSUE quarry timing/economy is **preserved**; only cutoff targeting changed.
4. PURSUE cutoff is an escape-graph projection and is **primary over authored terrain**.
5. **Authored one-cell pace is a STEP COUNT, not a cost budget** (`docs/movement-model.md` §13.7). This pins a **confirmed bug**: under a cost budget the non-joining spirit could never move when a hostile was adjacent or terrain cost was ≥ 2 — PROTECT mode was inert exactly when it mattered, and it was a regression against V1's cost-free BFS.
6. That pace rule keys off the `authored_override` **contract**, so it also covers burdened PROTECT carriers (including enemy carriers capped to 1). Jeff explicitly confirmed this broader application.
7. **Action economy is UNCHANGED** — capacity governs movement only, and one primary action follows movement. A unified action-point pool was proposed and **deferred to its own story** (see `docs/proposals/action-point-economy.md`, untracked planning area).

**Slice 4 acceptance:** **1233/1233 full-suite tests** (baseline 1149 → 1233, **+84**), 0 failed; compile clean. Five independent reviews (architecture, determinism, movement-design, mode-correctness, test-coverage) plus a **targeted second pass** over the surface the first pass never reached (`GuideSpiritActivationService` and the four new test suites). Three genuine defects were caught and fixed: (a) a malformed ternary that made `escape_cells` return the far-end line instead of the band, (b) the authored-pace step-count pin above, (c) two un-reverted mutation-test edits left in the tree. Jeff's manual in-game regression pass confirmed nothing regressed. **Dormant only** — nothing is wired into live combat; the live cutover is Slice 6. Slice-6 carry-forward items surfaced by review (**NOT Slice-4 defects**) are recorded in `docs/integration-map.md`. Party stage-movement adapter → Slice 5; playable presentation + live cutover → Slice 6.

**Slice 5 — party stage adapter (dormant) + the `traveled_path` convention correction (LIVE).** One new pure/static file plus one authorized live correction:

- **`core/movement/StagePartyMovementAdapter.gd` (new, dormant)** — converts party/directive state into the slice-1..4 contract shapes for STAGE traversal: `build_profile` / `build_goal` / `build_intent` / `build_result` / `select_frontier` / `select_objective_target`. Static functions only, plain Dictionaries in and contract Dictionaries out, no RNG, no `OS` time, zero references to `FlowRuntime` / `FlowContext` / `SaveService` / any UI node, and **zero production callers**. **Stage traversal is ONE PARTY TOKEN** (`MOVER_ID = "party.token"`): the API deliberately exposes no per-Echo seam — no `mover_id` parameter, no actor array, no per-actor capacity. Adding one would be a design change, not a refactor. Capacity is the **directive `step_budget`** (Scout Carefully 3 / Seek Signs 6), not the clamp(2,6) COMBAT capacity formula; a budget below 2 yields capacity 1 plus an `authored_override` naming `directive.step_budget` rather than silently clamping up. `controlling_state` is false — a party token projects no hostile control. Reachability routes through `MovementPathService`, so the shared two-solid-corners diagonal rule applies; `StageTerrain.bfs_distance_field` is **deliberately not used** because it expands neighbours with a raw `walkable.has()` test and therefore ignores that rule. Every returned dict passes the corresponding slice-1..4 `validate()`.
- **`MovementGoal.MODES` gained `"explore"`** — an allowlist append, so it cannot invalidate a goal that validated before the entry existed. It replaces the false `recover` segment in stage `goal_id`s (thread recovery is the run's reward, not the movement mode).
- **`traveled_path` convention correction (LIVE, Jeff-approved).** Stage traversal now obeys the movement contracts' path-excludes-origin rule — see § Stage Exploration above for the full snapshot/save/UI contract. Save change is **additive**: `explore_map.last_traveled_origin` is new with a `{}` default and a `SaveService` repair alongside the existing `last_traveled_path` backfill; `last_traveled_path` is neither removed nor renamed. On-screen behaviour is unchanged.

**Slice 5 acceptance:** **1256/1256 full-suite tests** (baseline 1233 → 1256, **+23**), 0 failed. **Everything dormant except the path-convention correction**, which is the one live behaviour change in the slice and is presentation-only. Live exploration ROUTING is untouched: `StageTerrain.nearest_unexplored`, `StageTerrain.next_step`, and `FlowRuntime._find_explore_target` tiers 1–2 were **not** modified — the corrected edge/tie-break rules exist only inside the dormant adapter and go live at the Slice-6 cutover. **Known bias, pinned not fixed:** the frontier tie-break's final determinism guard is reachable and currently governs selection on symmetric boards, because no `heading` value is produced anywhere in `core/` today. A characterisation test pins the current biased answers; it is scheduled for **removal, not repair**, at Slice 6. Slice-6 carry-forward items surfaced by this slice (**NOT Slice-5 defects**) are recorded in `docs/integration-map.md`, led by the `heading` risk. Playable presentation + live cutover → Slice 6.

### Save Schema (`core/save/SaveSchema.gd` + `SaveService.gd`)
9 top-level keys: `schema_version`, `first_boot`, `meta`, `campaign`, `flow`, `economy`, `sanctum`, `stage_context`, `realms`

Transactional persistence uses `slot_01.json`, alternating verified `.pending_a`/`.pending_b`, recoverable legacy `.tmp`, and `.bak1`–`.bak3`. Each successful write increments additive `meta.save_generation`, updates `meta.last_saved_at_unix`, writes to the absent or older pending slot, verifies it before rotation, and retains the newest pending source across interruption points. Boot scans all artifacts and recovers the highest valid generation without rewriting its source; corrupt primaries are archived as `.corrupt`. A new campaign is created only when no save artifacts exist. Additive repairs run only after structural validation.

**V2-MIG-002 additive keys (added 2026-04-06):**

| Location | Key | Type | Default | Purpose |
|---|---|---|---|---|
| `economy` | `relics` | int | 0 | V2-ECONOMY-001+: rare artifact currency stub |
| `economy` | `faith` | int | 0 | V2-ECONOMY-001+: visible state stub |
| `economy` | `harmony` | int | 0 | V2-ECONOMY-001+: visible state stub |
| `economy` | `favor` | int | 0 | V2-ECONOMY-001+: visible state stub |
| `sanctum` | `continuity` | int | 0 | V2-SANCTUM-001+: Sanctum growth spine stub |
| `sanctum` | `threads` | Dict | {} | V2-WEAVE-001+: Thread reserve stub |
| `stage_context` | `intel` | Dict | {} | V2-INTEL-001+: stage-intel persistence stub |
| per echo | `storyweight` | int | mirrors `xp_total` | V2 bridge field (V2-PROG-001 uses for display) |
| per echo | `birth_traits` | dict | copy of `traits`, written before the first trait change | Balance core: growth reads these, never the later traits |
| per echo | `calling_fit`, `calling_step` | string, int | absent | Balance core: written at the Calling choice (`ProgressionService.apply_calling_choice`); an Echo with a Calling and without them counts as a Strong Pull chosen at Standing 3 |
| per echo | `standing` | int | mirrors `rank` | V2 bridge field (V2-PROG-001 uses for display) |
| per echo | `step` | int | mirrors `level` | V2 bridge field (V2-PROG-001 uses for display) |
| per echo | `woven_threads` | Array | `[]` | V2-WEAVE-002: accepted Threads integrated into Echo identity |
| per echo | `weave_memory_marks` | Array | `[]` | V2-WEAVE-002: deferred rite memory marks |

**V2-CONTINUITY-001 additive keys (added 2026-05-21):**

| Location | Key | Type | Default | Purpose |
|---|---|---|---|---|
| `sanctum` | `rejection_counts` | Dict | `{}` | V2-CONTINUITY-001: per-echo Thread rejection counts for escalating penalty calculation |

**V2-STAGE-004 Phase 1 additive keys:**

| Location | Key | Type | Default | Purpose |
|---|---|---|---|---|
| `explore_map` | `loot_results` | Array | `[]` | V2-STAGE-004: loot accumulation seam — consumed by V2-ITEM-002 |
| `stage_context` | `encounter_approach` | Dict | `{}` | V2-STAGE-004: async-route situation context passed to ENCOUNTER (objective type, sit_id, etc.) |
| per objective | `params` | Dict | `{}` | V2-STAGE-004: extension point for post-MVP objective content; read via `.get("params", {})` |
| per Realm model | `difficulty_position` | int | -1 | Realm growth position, set once at creation. Absent or -1 (older save): `RealmService.difficulty_position()` computes it and writes nothing. Not in `REQUIRED_FIELDS` |

**V2-ECONOMY-001 additive keys (added 2026-05-10):**

| Location | Key | Type | Default | Purpose |
|---|---|---|---|---|
| `sanctum` | `ase_flame` | Dict | `{awakened:false, boost_remaining_seconds:0, boost_per_bank_tick:0}` | V2-ECONOMY-001: Ase Flame dormancy gate; awakened by onboarding completion |

**Vow key (canonical):** `sanctum.vows` — Dict keyed by `vow_id` → `{ tier: int, discovered_realm: String }`.
The old `unlocked_vows: []` Array key is superseded. SaveService repair migrates old saves on load.

### ContinuityService (`core/sanctum/ContinuityService.gd`) — V2-CONTINUITY-001
Pure-static `RefCounted`. Single choke point for all Continuity mutations.

- `get_points(save_data) -> int` — reads `save_data["sanctum"]["continuity"]`
- `add_points(save_data, delta, reason, logger, t) -> void` — adds delta; clamps to ≥ 0; logs `sanctum.continuity.change`
- `apply_penalty(save_data, delta, reason, logger, t) -> void` — subtracts delta; clamps to ≥ 0
- `apply_reject_penalty(save_data, echo_id, cfg, logger, t) -> void` — escalating penalty per echo, capped by config; increments `sanctum.rejection_counts[echo_id]`
- `get_echo_rejection_count(save_data, echo_id) -> int` — reads `sanctum.rejection_counts.get(echo_id, 0)`
- `get_band(save_data, bands_cfg) -> String` — returns band name for current continuity_points (e.g. `"awakening"`, `"habit"`, `"role"`, `"governance"`, `"differentiation"`, `"cultural_maturity"`)

**Save keys (added V2-CONTINUITY-001):**
- `sanctum.continuity` — `int`, default `0`. Never shown as raw number to player.
- `sanctum.rejection_counts` — `Dict` keyed by `echo_id`, default `{}`. Tracks per-echo rejection count for escalating penalty calculation.

**Continuity drivers:**
| Event | Delta | Notes |
|-------|-------|-------|
| Thread accept (Weaving Rite) | +5 | Primary growth driver |
| Thread reject | Escalating per echo | Capped; penalises repeated rejection by the same echo |
| Vow break | −3 | Costs continuity when the house breaks its word |

**Band config:** `balance.json → data.continuity.bands` — Array of `{ name, threshold }` objects sorted ascending by threshold. Six bands: Awakening (0), Habit (5), Role (15), Governance (30), Differentiation (50), Cultural Maturity (75).

**Gating:** `InstitutionService.get_snapshot_data()` adds `blocker_reason: String` per institution entry when `continuity_points < threshold`. UI reads this field to show lock state — no other gating mechanism exists at this layer.

**Visual:** `ContinuityFlameControl` (`ui/screens/sanctum/ContinuityFlameControl.gd`) — ember-toned flame indicator in TitleRow beside Sanctum name. API: `set_band(band: String)`, `set_settled(t: float)`. Hidden when `continuity_points == 0`. Asset migration path: drop `res://ui/assets/continuity/flame_{band}.png` — auto-activates. See `docs/continuity-visual-design.md` for full design rationale, band characters, and Ase Flame distinction.

### Economy Settlement (`core/economy/EconomyService.gd` + `EconomyAccrualService.gd`)
- No frame-based accrual. **Settle before every Ase spend.**
- `economy.settle_time` action: computes elapsed, applies math, updates `last_settle_unix`. Does NOT save.
- Offline accrual: 50% decay → 0 over 8hr cap. Applied once per session on Continue. **Gated by `sanctum.ase_flame.awakened`** — no Ase accrues while house is dormant (V2-ECONOMY-001).
- UI may predict/animate balance; Core commits. Core is authoritative if they disagree.
- **Ase summon price by village size** (V2-ECONOMY-004 5.5): `SummonService.price_for(cfg, grade, echo_number)` is the one price function. `data.summoning.price_by_echo_number` gives the uncalled price for Echo 2 to 14 (60, 60, 70, 85, 100, 120, 145, 175, 210, 250, 300, 360, 430), flat from Echo 14 (`village_ceiling`). Called adds `called_extra` (90), chosen adds `chosen_extra` (340). A batch pays the sum of the in-turn prices. A skill unlock costs 60 Ase (`unlock_conditions.ase_cost`).
- **Ekwan** is awarded on stage completion only. It is the sum of `data.rewards.objective_ekwan` over the COMPLETED objectives, times the realm scale and the replay factor, rounded once (V2-ECONOMY-004 Phase 4, 5.3). Fights pay none. **Stage Ase** follows the same rule with `data.rewards.objective_weights` (boss weight 0), plus an Echoes-home stipend (`echo_home_ase` 2 per Echo, cap `echo_home_cap` 10, 5 on a replay) that scale and replay factor do not touch. A won normal fight adds a 6 Ase row to the packs (`data.rewards.encounter_weights.fight`; an objective fight adds none; Ase only); found Ase (money, good Claimant `contact_claimant_good_ase`) adds a `found:` row and never pays the balance at the event. A defeat loses the unsettled packs every time (`ActiveStageService.lose_unsettled_packs`) and pays the small consolation once per situation (`data.rewards.defeat_factor` of the fought objective's weight, stamp `consolation_paid`). **The packs (Phase 7, D-113 to D-115, ANSWERS #87):** stage field `earnings`, a list of rows `{id, source, kind, ase, ekwan, scaled, keep_on_defeat, settled, settled_share, lost, items}` (`items` reserved, empty). `id` is the exactly-once stamp (`obj:<stage.index>:<position>`, `enc:<situation_id>`, `enc:<situation_id>:claimant`, `found:<situation_id>`). A row holds the BASE weight; the payers multiply the SUM of unsettled scaled rows by realm scale and replay factor and round once. A row of 0 Ase and 0 Ekwan is not written. `EarningsService` is the only writer; a new source adds a row and never pays the balance. Path-end ledger rows: `objectives_overcome`, `encounters_overcome` (`params.count`), `found_banked` (`params.count`); the rows add to the payout. One producer, `EconomyService.stage_payout_rows`, serves the payer and the preview.
- **Settle on leaving** (return home only, V2-ECONOMY-004 D-104 to D-106) pays by ONE roll: none, some (half) or all of the unsettled rows of the packs (objectives, fights, found Ase; Ase and Ekwan share it). Odds are weights in `data.rewards.carry_odds` and shares in `carry_shares`; Scout (`intel_retention_bonus`) multiplies the weights of outcomes that pay, then renormalises. What the roll does not pay is lost. Each settled row gets `settled` and `settled_share`; the stage gets `settled_ase`, `settled_ekwan`, `settle_count`. Roll stream: `stage.settle.<stage_id>.<run_count>.<settle_count>`, one draw, only after the escape succeeds and only with something new to settle. The stage end pays only unsettled rows plus the stipend and adds a zero-delta `settled_on_leave` memo row. A retreat settles nothing. The Resolve payload carries `settle_outcome` (a word) and no percent or odds. A missing `carry_odds` or `carry_shares` logs `economy.settle.config_error` and settles nothing. Helpers: `StageSettlementService.settle_plan` (pure), `settle_leave`.
- **reward_breakdown** entries carry `"currency": "ase"`. No row has `currency: "ekwan"` (V2-ECONOMY-004 D-32); the stage Ekwan is `stage_payout_ekwan` on the stage-ending victory card.
- **Pay an Ase and an Ekwan price together: `EconomyService.pay_cost(cost, reason, logger, t, context = {})`.** `cost` is `{ ekwan, ase }` (whole numbers of 0 or more; the `cost` of a recipe record, see "Recipe price records" in the item section). It checks both balances first, then spends both through `spend_ase` and `spend_ekwan`, or spends nothing. It returns a `RecipeCostService` reason key: `ok`, `short_ase`, `short_ekwan`, `short_both` or `bad_cost` (also for a `cost` that is not a Dictionary; it logs `economy.pay.config_error` and pays nothing). A side that costs 0 is skipped and is never short, even on a negative stored balance. A short payment logs `economy.pay.denied`. A paid two-currency price writes three lines: one from each `spend_*` method and one `economy.pay` line. Optional `context` entries (for example `type_id`, `route`) are added to the `economy.pay` line as fields and never replace its own. The method requests no save; the caller does that.

### DirectiveService (`core/directives/DirectiveService.gd`) — V2 (V2-DIRECTIVE-001)

**V2 registry (2 entries only):**
| ID | Label | Fallback |
|----|-------|---------|
| `directive.scout_carefully` | Scout Carefully | ✓ default |
| `directive.seek_signs` | Seek Signs | — |

The 4 locked V1 entries (`protect`, `push`, `preserve`, `focus`) and `directive.none` / `directive.scout` are removed. A comment in the registry marks them as deferred to a future expansion DIRECTIVE story.

**Required keys per entry:** `id`, `label`, `description`, `pros` (Array[2]), `cons` (Array[2]), `intent_weights`, `unlock_condition`. Full schema: `DirectiveService.ENTRY_SCHEMA` (adds the traversal fields); optional: `contact_effects` (`CONTACT_EFFECT_KEYS`: `bid_suppression`, `bid_boost`, `conversation_resonance_bonus`, `guide_reveal_bonus`), authored in `data.directives.<id>`, no longer in `data.contact`. **Entry schema guard (V2-DIRECTIVE-002 A):** `DirectiveService.validate_entry_schema()` rejects a missing key, a wrong kind, an unknown key or an `unlock_condition` outside `KNOWN_UNLOCK_CONDITIONS`; `ConfigService.directives_block_is_loadable()` makes `load_balance` abort (`config.balance.directives_invalid`). Degenerate `intent_weights` stays warn-only.

**V1→V2 save migration:** `SaveService.gd` repair block migrates old IDs on load:
- `directive.none` → `directive.seek_signs`
- `directive.scout`, `directive.protect`, `directive.push`, `directive.preserve`, `directive.focus` → `directive.scout_carefully`
- Any id in the registry (`data.directives`; `FlowRuntime.boot` passes it to `SaveService.load_from_file`) is kept. Any other id resets to `DirectiveService.DEFAULT_DIRECTIVE_ID` (`directive.scout_carefully`) with a repair note

**Directive selection UI:** Stage preview requests modal id `realm.directive` at every
stage entry. AppRoot presents the authored `DirectiveSelectOverlay` through
`ModalHost`, blocking the preview and persistent EchoBar until the player confirms.
Confirmation emits the unchanged `directive.select` action.

**Intent weights → BehaviorArbiter:** Semantic keys in `intent_weights` match keys in `balance.json → directive_action_muls`. Scout Carefully favours `survival_bias`, `avoid_overcommit`, `prefer_disengage`. Seek Signs favours `clue_seeking_priority`, `reporting_priority`, `exposure_acceptance`. The intent weight `exposure_acceptance` serves action choice only. Combat route scoring reads the Directive `exposure_tolerance` (acceptance = tolerance minus `data.combat.movement.exposure_acceptance.offset`).

**V2-STAGE-004 P2 — registry now data-driven + extensible:** The registry moved from the GDScript `const _REGISTRY` to `balance.json → data.directives`. `DirectiveService.load_from_config(cfg)` loads it at boot (wired right after each `DirectiveService.new(...)` in `FlowRuntime`); the const stays as a boot-order fallback. **No directive ID may be named in exploration/traversal GDScript** — all behaviour reads directive *fields* with `.get(field, default)`. Adding a directive is a new JSON block, zero code (guarded by a `DirectiveConfigTests` synthetic-directive case). **Canonical accessor (V2-DIRECTIVE-002 A):** read the active Directive only through the static `DirectiveService.active_id(save)`, `resolve(save, directives_cfg)` (the config subtree comes from `ConfigService.get_directives_cfg`); they read `stage_context.active_directive_id` (`flow.active_directive` is a dead key; no reader may use it). Picker and Sanctum lists come from `available_ids(directives_cfg)` over the registry, not from literals; no code may name or substring-match a Directive id (guarded by `directive_char/no_id_literal_in_core`). `ConversationService.compute_bids` takes the resolved `contact_effects` dict. `intent_weights`/`pros`/`cons`/`unlock_condition` are preserved verbatim → combat (V2-DIRECTIVE-001) is byte-identical.

**V2-STAGE-004 P2.5 — directives are exploration STYLE (not combat-only — Lesson #18):** new traversal fields per directive: `step_budget`, `reveal_radius` (fog-lift lever), `passive_reveal`, `target_preference` (per-`situation_category` weights — light bias over *discovered* nodes only), `exposure_tolerance`, `escape_bonus` (→ `_handle_stage_return_home` threshold), `intel_retention` + `intel_retention_bonus` (→ partial-run reward). Scout Carefully = short steps / wide `reveal_radius` / safe escape / keeps intel; Seek Signs = long steps / narrow radius / high exposure / worse escape. (`reveal_threshold` was removed — discovery is now unconditional within radius.)

---

### Stage Exploration — Terrain, Traversal & Fog-of-War (V2-STAGE-004 Phase 2 + 2.5 + 5)

**Terrain (`core/realms/StageTerrain.gd`, pure-static):** stages are irregular landscapes — 2–4 organic plateaus (seeded border-erosion blobs, `plateau.cells`), ≥2-wide connectivity bridges, **islands**; everything else is **uncrossable void**. **Connectivity is judged by a full SHARED SIDE** (V2-COMBAT-003 terrain commit 2) — two cells are in one region only when they share a side, never at a corner. This is deliberately stricter than `is_legal_edge`, which permits a diagonal unless BOTH orthogonal sides are solid; strict is the safe direction, because everything the generator calls connected is certainly traversable in play. The repair bridges every cut-off region of **`connect_min_region_cells`** (default 6) cells or more into the **host region** (largest, ties by numerically lowest col,row — the same host rule `GridService._largest_walkable_region` uses to place actors). Smaller regions are **left alone on purpose**: small islands are terrain variety. Before this change the region test was plain 8-direction, so two plateaus touching at one corner counted as connected and the repair never fired — measured cut-off regions reached 176 cells. Generated deterministically from a **per-realm landscape signature**. `walkable_set(terrain)` (empty terrain ⇒ legacy full-rect), `bfs_distance_field`/`next_step` (walkable-aware pathing — the party never enters void or dead-ends), `cells_within_radius`, `nearest_unexplored`. New append-only RNG: `stage.N.explore.terrain.{bounds,plateau.K,plateau.K.shape,bridge.K,island.count,island.K,island.K.bridge}`, `…sit.N.wpos.K`. **V2-COMBAT-003 terrain commit 3 RENAMED `straggler.count`/`straggler.K` to `island.count`/`island.K`** and an island now makes MORE than one draw on its stream (size, seed cell, one per growth step) where a straggler made exactly one — each island still derives its OWN stream, so one island's draws can never shift another's. **No namespace was added, renamed or reordered by the shared-side change** — but the repair now fires where it used to be blind, so a board consumes MORE `bridge.K` streams than before and the density-driven extra bridges continue from a higher K. Every board in the project therefore differs from its pre-commit-2 shape; the fingerprints were re-recorded once, deliberately.

**Islands (`StageTerrain`, V2-COMBAT-003 terrain commit 3 — replaces "stragglers"):** an island is a **deliberate design feature**, not a defect (handoff decision 14). It is minted **after** the connectivity repair, so the repair's "exactly one region of ≥ `connect_min_region_cells` cells" guarantee covers **plateaus plus bridges, never the whole walkable set** — a test that asserts it against `walkable_set` is testing the island pass by mistake. Three properties hold **by construction**, each asserted by a test: (1) **moated** — no island cell is adjacent in **any of the 8 directions** to a cell of any other region, island or mainland, because an island may only occupy cells outside the 8-direction dilation of everything walkable so far; a corner touch is impossible, not merely rare; (2) **multi-cell and shared-side contiguous** — growth only adds cells sharing a full side, minimum **4** cells, and a blob that cannot reach 4 is discarded rather than emitted; (3) **sized to the board** — authored `island_size_min/max` is a **request**, clamped to at most `area/16` per island and `area/4` for all islands together (floor 4), so `wisdom`'s authored 8–50 gives ≤ 9 cells per island on a 12×12 combat board and the full range on an explore map. Growth prefers the frontier cell with the most 8-direction contacts, so islands are blobs and not one-cell-wide worms. **Before the change, 819 of 865 cut-off regions were a single cell and 838 of 865 touched the main ground at a corner** — a straggler was one cell taken from the 8-direction neighbours of existing ground, so it could never be an island and realms differentiated only by *how many* single-cell bumps they got. **`StageTerrain.walkable_set` reads BOTH `islands` and the legacy `stragglers` key**: terrain is persisted (`FlowStageExploreState` calls it permanent geometry), and dropping the old key would make an already-saved board silently lose ground with no error and no failing test. **`entry_cell` now anchors to the host region** (largest shared-side region, ties by lowest col,row) — the leftmost walkable column can be an island, and a moated island is cut off under the explore layer's 8-direction fill too, so the old rule would have started the party on ground with no route off it. **Host-region placement landed in terrain commit 5** (below), and **island bridging in terrain commit 4** (below) — some islands are now reachable, and the moat survives for every island that is not.

**Host-region placement and the objective site (`GridService`, `RealmGenerator`, `StageTerrain`, V2-COMBAT-003 terrain commit 5 — decisions 22, 24, 25):** **nothing spawns outside the host region** — no Echo, no enemy, no objective, no situation. Islands are pure scenery. There is **exactly one host-region authority**, `GridService.largest_walkable_region(walkable, bounds)` (largest region under `StageTerrain.legal_neighbors`, ties by numerically lowest `col,row`); `RealmGenerator._place_situations` calls that same function, so the explore layer and the combat layer can never disagree about which region is the host. Measured on 1,800 boards per regime, ten virtue signatures: a shared-side host cell outside the legal-edge host on **0 of 1,800** boards, both regimes, so `StageTerrain.entry_cell`'s shared-side host is always inside it. `GridService.collect_unoccupied_cells(walkable, occupied, region_set)` takes the region as an **optional third argument** — every one of the six post-placement spawns (shrine, RECOVER relic, PROTECT entity, PURSUE quarry, GUIDE_SPIRIT spirit and its escort destination, the temporary ally) passes it; omitting it restores the pre-commit-5 unfiltered behaviour byte-for-byte and exists only for a caller with no bounds to hand. **A static objective needs all EIGHT neighbouring tiles walkable and free** — a MINIMUM, not a target. `GridService.place_on_terrain(..., clearance_ctx)` adds two ranking keys when given `{ "walkable", "occupied" }`: clearance first, ahead of everything, and `openness` (walkable free cells in the 5×5 neighbourhood) as a tie-break **inside** the depth metric, so the depth intent still chooses among the cells that clear the minimum. The five objective spawns pass it; the ally does not — it is a combatant that wants the cell nearest the party. On the explore side an objective situation must clear its eight neighbours in every placement tier, the sorted last-resort pool included. **If no region can host an objective the generator builds one** (`StageTerrain._find_objective_site`): a 3×3 block, one centre with eight around it, joined to the host region, chosen with **no RNG** by most overlap with existing ground then lowest centre, and run **after** the connectivity repair and **before** the island pass so the moat is computed against it. It is recorded as `terrain["objective_site_built"]`, a key present **only when the pass fired**, so a board that never needed it is byte-identical to one generated before the pass existed. Measured on 1,800 boards per regime: it fired **0 times**, on every one of the ten virtues — every generated board already offers a legal objective site, and the compensation is a guarantee rather than a repair in daily use. Before commit 5, measured the same way: **1,146 of 9,000 situations (combat bounds) and 1,110 of 9,000 (explore bounds) landed off the host region**, 392 and 408 of them objectives, 1,629 and 2,059 objectives without clearance, and 33 and 137 of 1,800 combat objective spawns off the host region. All ten figures are **0** after.

**Island bridges and the bridge tile (`StageTerrain`, `CombatBoardScreen`, `StageExploreScreen`, V2-COMBAT-003 terrain commit 4 — decisions 15-19):** **A bridge is its own tile.** `StageTerrain.bridge_cell_set(terrain)` returns the union of the `bridges` rects as a `"col,row"` set, always a subset of `walkable_set`; both boards paint an ordinary ground tile and then a tinted **`BridgeLayer`** overlay on top of it. That layer is a **child of `Board`** in both scenes, so it inherits every pan, zoom and centring transform with no sync code, and the board silhouette and isometric overlap order are unchanged. The tint is a **PLACEHOLDER**; the art keys off the same `relief` seam. This surfaces a distinction the data already carried — `plateaus`, `bridges` and `islands` have always been separate lists and only `walkable_set` flattened them — and adds no terrain concept. **An island of 6 cells or more may be bridged**, on the per-realm **`island_bridge_chance`** (PROPOSED DEFAULT on all eleven `map_shape` entries: acceptance 0.0, truth 0.2, courage 0.3, humility 0.4, empathy 0.5, compassion 0.5, generosity 0.6, wisdom 0.6, leadership 0.7, forgiveness 0.8, default 0.3). An island of **5 cells or fewer is never bridged** — it stays pure scenery. **An island of 20 cells or more may take extra bridges**, at most **one per side**, each reaching a **different** neighbouring region, which may be another island; each additional side is offered at the same per-realm chance. Below 20 an island takes at most one bridge. **A bridge lands anywhere along an edge.** Every legal departure position on every legal side is enumerated first and **one** draw picks among them, so two islands of the same size do not produce the same picture; the ray stops one cell short of the first ground it meets, spans at least 2 cells (a 1-cell span would be a `1 x bridge_width` rect and would break `terrain/bridge_width_min2`), and joins exactly **one** region. **The unbridged moat survives by construction, not by inspection:** a candidate bridge cell is rejected when any cell of its own 3x3 neighbourhood belongs to an island other than the source and the target, so no bridge is ever adjacent — side or corner — to a third island, whatever that island's own outcome turns out to be. Ordering therefore cannot leak. **A bridged island joins the host region**, so it becomes legitimate ground to spawn on and a legal objective site; both rules are evaluated downstream on the finished walkable set. An island bridge is an ordinary bridge rect carrying three **optional** keys — `island_bridge: true`, `island_index`, `target_island` (-1 = the mainland). Nothing in the walkable path reads them; **a test that asserts terrain commit 2's guarantee against `bridges` must strip them**, because an island-to-island bridge is part of the island system and would otherwise read as a cut-off bridge region. **THE EROSION LEFTOVERS (decision 15).** Plateau erosion used to test **8-connectivity** of the candidate blob, which accepts a cell joined to the rest of the plateau by a single **diagonal**. Under the shared-side rule that cell is its own region of ONE, so the connectivity repair — which only acts on regions of `connect_min_region_cells` or more — left it alone and it shipped as ground touching a plateau **at a corner only**: measured **426 across 1,600 boards**, attributed island=0 **plateau=426** bridge=0. Erosion now tests **shared-side** connectivity, which holds the invariant at every erosion step, so a plateau blob is exactly one shared-side region and can no longer shed a corner-hung cell — the erosion that would have orphaned it is refused, and the cell is absorbed rather than removed. Board geometry moved once, on purpose. RNG: **`{prefix}.island.{k}.bridge`**, one stream per island and **separate** from `{prefix}.island.{k}`, so a bridge draw can never shift an island's shape. An island below 6 cells makes no draw there at all.

**Per-realm landscape signatures (`balance.json → data.stages.map_shape`):** `default` + `by_virtue` with all **10** virtue-keyed signatures (the 10 Realms map 1:1 to the 10 virtue domains; only realm.01 Courage + realm.02 Wisdom exist in `realms.json` today — the rest inherit by virtue). `RealmGenerator._resolve_terrain_signature(realm_cfg, stages_cfg)` order: realm-entry `terrain_signature` override → `by_virtue[virtue]` → `default`. Each signature carries plateau count/size/shape-bias, bridge width/density, **`island_count_min/max` + `island_size_min/max` + `island_bridge_chance`** (V2-COMBAT-003 terrain commits 3 and 4 — replaces `straggler_count_min/max`; all eleven entries are **PROPOSED DEFAULTS** pending Jeff's play tuning, see `docs/stories/v2-combat-003/handoff.md` §12.5), `connect_min_region_cells` (the smallest cut-off region the connectivity repair bridges back in; floor 2, default 6), and a **`relief` descriptor string RESERVED for future per-realm visual assets** — **art will key off realm.id / virtue + `relief`; do not lose or rename this seam.** Stages within a realm vary deterministically off the stage seed (no two identical) yet share the realm's character.

**Traversal (`FlowRuntime._handle_stage_advance_turn`):** "Guidance over Control" — the player sets a directive + engages/ignores/returns; the party moves **autonomously** up to `step_budget` walkable tiles per Advance along a BFS path (UI animates a chained tween that follows the path). Explore-turns never tick during combat (hard one-way door).

**Fog-of-war (P2.5):** situations AND terrain tiles start hidden; the party **discovers by exploring**. `explore_map.explored_cells` (Dict set `{ "col,row": true }`) is the single source of truth — drives both the **three-state tile render** (void = no tile; discovered = clear; undiscovered = dim `FogLayer` overlay tile, placeholder swappable for art) and **frontier targeting**. Discovery is **tile-tied**: `_reveal_explored_situations` reveals any situation whose tile is in `explored_cells`, so **tile discovered ⟺ situation revealed → the objective is always discoverable → the stage is always completable.** Discovery is unconditional within `reveal_radius` (Scout wide, Seek narrow); `precise_intel_bias` governs only intel quality.

**Frontier targeting (`_find_explore_target`, 4-tier):** (1) nearest discovered unresolved objective (not passed) → (2) light-biased discovered non-objective (not passed) → (3) nearest **unexplored** frontier cell → (4) re-offer an objective once the map is fully explored (completability guarantee). **Pass = `passed`:** ignoring a situation marks it `passed` so the party keeps exploring instead of returning; passed nodes stay visible; objectives are re-offered at full exploration; ambient passed nodes stay skipped. Walking *past* a passed node never re-prompts.

**Frontier chaining (P5, tier-3 targets only):** when the target is a **frontier** cell (tier 3), the advance lifts fog **per step** and re-computes the target (`StageTerrain.nearest_unexplored`) each time the party reaches the current frontier cell, **chaining** until `step_budget` is spent (or `nearest_unexplored` returns the current cell = map fully explored). Previously an advance stopped ~`reveal_radius`+1 tiles out (≈ 2 tiles under Seek's narrow radius); the budget now binds. **Tier-1/2 targets (discovered objective / discovered node) keep hard-stop-on-arrival** — they do not chain. Per-step fog-lift is required so the chained `nearest_unexplored` recompute sees the updated `explored_cells`.

**Mid-path stop (P5):** stepping the party **onto** an unresolved, un-passed situation parks it with `pending_situation_id` mid-advance (canon: walking onto any situation triggers the resolution flow, even with budget remaining). Passed/resolved cells are walked through. Pass invariants preserved — a `passed` node never re-prompts.

**Durable run-state:** `explored_cells`, `revealed`, `resolved`, `passed` persist across `return_home` → re-entry (and a different party) — `FlowStageExploreState._reset_session_state` carries them; only transients (`pending_situation_id`, `in_transit`, `target_situation_id`, `last_traveled_path`, `last_traveled_origin`) clear. Reset on stage regeneration (realm replay). The bond stop keys have their own rule: see "Bond stop on the path (V2-BOND-004)".

**Snapshot (`flow.stage_explore` + overview `flow.stage`):** `data.terrain`, `data.explored_cells`, `data.situations` (only **revealed** entries, each with `passed`), `step_budget`, `steps_to_target`, `in_transit`, `target_situation_id`, `traveled_path`, `traveled_origin`. The overview emits no situation markers + the discovered-fog map + objective briefing (objective positions never exposed pre-entry). The bond stop keys (`data.bond_interrupt`, `data.bond_answer`, `data.tending`, `data.card_barks`) are in "Bond stop on the path (V2-BOND-004)".

**Path excludes origin (corrected V2-COMBAT-002 slice 5 — LIVE):** a traveled path holds **destinations only**, one entry per cell actually entered; the cell departed FROM is never an element of it. This is the same rule the movement contracts enforce (`MovementContractValidation.require_path_excludes_origin`), and stage traversal now obeys it: `data.traveled_path` / `explore_map.last_traveled_path` are destinations-only, and the pre-advance cell rides alongside in the additive `data.traveled_origin` / `explore_map.last_traveled_origin`. A zero-step advance yields an EMPTY path (never `[origin]`) with `traveled_origin` = the unchanged party cell. `_project_traveled_origin` falls back to `party_pos` when the field is missing or `{}` (session reset, repaired legacy save), so the UI always has a tween anchor. The UI re-anchors segment 0 at `traveled_origin` and takes `seg_count = traveled_path.size()`; **rendered animation, ghost trail and step-diamond count are unchanged.**

**Traversed path in the encounter snapshot (V2-COMBAT-002 slice 6D — LIVE):** `snapshot.data.last_actor_action` carries two additive keys, `from_pos {col,row}` (the mover's PRE-activation cell) and `path` (Array of `{col,row}`). `path` is `MovementResult.actual_traversed_cells` **verbatim** — destinations only, origin excluded, chronological, interleaving voluntary steps and forced hazard displacements, and it MAY be empty. It is never reconstructed or normalised, so a contract violation surfaces rather than being papered over. Both keys are ALWAYS present so the shape is stable, and they are stamped for EVERY `action_type` (a move-then-melee activation reports the melee entry, which must still carry the walk). Presentation-only: no simulation, RNG, or save behaviour reads it. `snapshot.data`'s own key count is unchanged.

**Save (additive, `if not has`):** `explore_map.terrain {}`, `explored_cells {}`, `in_transit false`, `target_situation_id ""`, `last_traveled_path []`, `last_traveled_origin {}` (V2-COMBAT-002 slice 5 — **additive**; `last_traveled_path` is neither removed nor renamed); per-situation `passed` defaults false via `.get`.

**Travel beats (P5) — echo barks vs Anansi snippets are two distinct systems:**
- **Echo travel barks (cadence).** Fired once per advance when the party actually moved (`stepped` non-empty), on the **odd-t** gate (`_select_travel_beat` → `_select_travel_bark`). Deterministically picks one living party echo, then a `ShoutBank.get_expression_shout("journey.travel", archetype, band, calling, vk)` line — **no RNG**, variation-key = `posmod(t + echo.id.hash, 997)`. New authored content: `journey.travel` context in `data/shouts/journey.json` (9 archetypes × 4 expression bands × 3 lines). Projected as `travel_bark {actor_name, line}`.
- **Anansi snippets (EVENT-DRIVEN, not cadence).** Anansi is not a constant narrator — his ghost text fires only at four narrative moments, each togglable via `data.stages.anansi_snippet_events` (fires unless the key is explicitly `false`): **(a)** `stage_first_entry` and **(c)** `objectives_complete` fire from `FlowStageExploreState.enter()`; **(b)** `objective_revealed` (an objective situation revealed on an advance) and **(d)** `return_home_failed` fire from `FlowRuntime`. All four route through the shared static `FlowStageExploreState.fire_anansi_snippet(...)`: deterministic `posmod(t, pool.size())` line pick from `data/stages/anansi_travel_snippets.json` (24 lines, one moment-agnostic `"travel"` pool today — `_load_anansi_snippet_pool` carries the per-event-pool seam). `objectives_complete` is a one-shot per run via the durable `explore_map.anansi_complete_fired` flag. Projected as `travel_snippet` (String, `""` when nothing fired).

**Transient travel-field hygiene (P5):** `travel_bark` and `travel_snippet` share the **exact lifecycle of `last_traveled_path`** — written onto `explore_map` only when the beat fires, overwritten/cleared to `{}`/`""` each advance, and dropped by `_reset_session_state` on session reset. They **persist in the saved `explore_map`** (accepted, same as `last_traveled_path`) but are **never re-emitted on Continue**; the UI de-dupes any save-replay via a last-played gate.

---

## Per-Screen Snapshot Summaries
Full field shapes live in each FlowState file (`core/state/flow/states/`).

| Screen | Snapshot type | Key data fields | Action slots |
|--------|--------------|-----------------|-------------|
| SanctumScreen | `flow.sanctum` | sanctum_name, ase_balance, ekwan_balance, ase_rate_per_hour, ase_flame_awakened, show_awakening_overlay (one-shot bool), awakening_grant (int), roster_count, roster_preview (3 echoes + emotion + **origin** (V2-STAGE-004 P4, ⊕ Companion badge)), active_party_count, party_slots, **companion_invite** ({} when none pending — V2-STAGE-004 P4, requests the app-wide `companion_invite` modal and persists across Sanctum entries until decided) | nav.echo_party, nav.realm_select, nav.summon, cta.enter_stage (disabled when no realm), **sanctum.companion.accept / sanctum.companion.decline** (emitted by `CompanionInviteModal`, not slot-keyed — see Action Type Registry) |
| SummonScreen | `flow.summon` | ase_balance, selected_grade, summon_grade_options (each `ase_cost` = next price, `ase_cost_after`, `enabled`), living_count, village_ceiling, price_flat, batch_prices, batch_totals, batch_affordable_max, ase_short_by, summon_denied ({reason: insufficient_ase or grade_locked, ...}, only on a refused summon or grade select), summon_disabled, pending_summon_reveals | nav.back, cta.summon, overlay.dismiss_reveals |
| EchoPartyScreen | `flow.echo_party` | max_party_size (5), echoes (id/name/rank/level/in_party/archetype/calling/calling_eligible/stats/xp/bond_entries/left_behind_lines/**origin** — V2-STAGE-004 P4, ⊕ Companion badge on list/cards/detail), active_party_ids | nav.back (party toggles are immediate via sanctum.party.toggle) |
| CombatBoardScreen | `flow.encounter` | actors (projected, incl. `is_quarry`, `is_spirit`, **`is_ally`** — V2-STAGE-004 P4), round, round_phase, initiative_order, objective_state, retreat fields (pre_combat only: retreat_eligible, **retreat_affordable** (balance ≥ price), retreat_ase_cost (10, `RetreatService.get_ase_cost`; `cta.retreat` carries `ase_cost` and no success chance, and `retreat_success_pct` does not exist: the handler computes the chance in core with `RetreatService.chance_tier`); **retreat_denied** ({reason, ase_cost, ase_balance}) only after a refused retreat), **stall_level** (0, 1 or 2; always present in the round snapshot; derived from the quiet-round streak against `data.combat.stalemate.no_progress_round_limit` and `warn_level1_fraction` / `warn_level2_fraction`; no streak, limit or percent in the snapshot), **stall_froze_name** (name of the party Echo that refused most recently in the quiet run, or ""), **stalled_before** (bool; the engaged situation has `standoff_count` above 0); **`benched`** (only while a party Echo is benched): `[{ id, name, hp, max_hp, calling_origin, seat, emotional_status }]`, one out card per benched Echo, `emotional_status` from `EmotionStatusLean.status_of` (D-162) | nav.back, cta.retreat (when eligible). **Camera (ALL modes since P3c):** `CombatBoardScreen` extends `Control`. Its board lives under `WorldLayer` (`CanvasLayer`, `follow_viewport_enabled = true`) > `BoardRoot`, with a `BoardCamera` node (a real `Camera2D` using the shared `ui/shared/BoardCamera.gd`, also used by Sanctum; `manual_resume_delay = 3.0`). **Selection lock (every objective mode):** a tap on an echo, enemy, spirit or structure, an initiative row, or an echo card in the RealmShell echo bar locks the camera on it and follows it. A tap on empty board sets the camera `FREE`. `FREE` is the default; nothing is auto-selected at encounter start. A drag or pinch pauses a lock for 3 s, then the lock resumes. If the locked actor dies, the camera follows the party (`follow_party()`). A dead actor cannot be locked: a tap on a dead-only cell, its echo card or its initiative row does nothing (Jeff confirmed). **Pan** via drag (`BoardPointerTracker.DRAG_THRESHOLD` 8px; the screen holds one tracker in `_pointer`, decisions.md #96). **Zoom** via pinch (immediate) and mouse wheel (`wheel_zoom_step` 1.1 per notch, eased over frames in `BoardCamera._process`; zooms only when the pointer is over open board). A locked camera follows the DRAWN position of the locked token, set every frame (`CombatTokenLayer.display_cell_position`), so it never gets ahead of a moving token and waits out the telegraph delay; at rest that is the cell centre (decisions.md #105). Echo cards and the Stage cards emit `card_pressed` on release, with no drag (decisions.md #104). RealmShell keeps the cards across snapshots and updates them in place, matched by kind and actor id (by position when the id is empty), so a tap survives a snapshot (decisions.md #106). A `FREE` camera zooms toward the pointer; a locked camera zooms about the screen centre. **Z** steps through `zoom_levels` (0.5, 1.0, 1.5, 2.0, 2.2 after clamping): the next level above the current zoom (or above the ease target, so quick presses add up), wrapping to the lowest, eased like the wheel. Only a plain Z cycles; Ctrl/Cmd/Alt+Z do nothing (decisions.md #93). Sanctum uses the same shared Z (levels 0.5-2.5) and the same continuous wheel (1.1x per notch, toward the pointer). Without a `wheel_surface`, Sanctum's wheel is read in `_unhandled_input`, so its scroll panels keep the wheel (decisions.md #94, #95). Every drag pans 1:1, Space+LMB included (`space_drag_pan` is false here, so the screen's own drag handles it). Trackpad two-finger pan uses `_PAN_SPEED` 2.5. Sanctum uses the same `BoardPointerTracker`, fed from `SanctumShell._input` (the STOP chrome takes presses first): a plain or one-finger drag on open board pans 1:1, a tap needs under 8 px of movement, and a press on a button or sub-screen starts nothing (decisions.md #97). Space+drag stays with the camera there (`space_drag_pan` true). Combat buttons have `focus_mode` NONE. On a board view (Combat, and the Sanctum board with its echo detail), while the camera is enabled, `BoardCamera` also swallows Space when a button outside a modal has keyboard focus, so Space+drag never presses a button. Text fields, `ModalHost` dialogs and the Sanctum sub-screens (Summon, Vows, Weaving, Realm, Echo Party) keep Space; Enter still activates a focused button. `SanctumShell` switches this with `camera.guard_space_on_buttons` (decisions.md #87, #89-#92). Isometric-accurate pan clamp via `_board_span_px`. **⌖ RecenterButton** calls `camera.follow_party()` (party centroid). **PURSUE:** the quarry (`is_quarry` flag) is a normal selection target, not an auto-follow. The quarry has a gold-diamond badge in `CombatTokenLayer`. **GUIDE_SPIRIT (P3c):** the spirit (`is_spirit`) gets a **gold halo/nimbus** in `CombatTokenLayer` (distinct from the quarry's solid diamond; tunable via `CombatTokenVisualConfig` exports); spirit HP bar NOT suppressed. **ObjectiveBanner (P5):** an authored `%ObjectiveBanner` PanelContainer renders all per-mode objective content from `objective_state` — **7 per-mode layouts** (combat / purify / recover / protect incl. `entity_name` + STOLEN urgent state with distinct chrome / endure / pursue incl. containment progress and rounds left, with four gold extraction tiles and a separate Exit cue / guide_spirit instruction-only, detail stays in the EchoBar spirit slot). Urgent tint applied via `modulate` **plus** a text hint ("STOLEN — recover it!") so the signal is never colour-only. **Top-chrome de-overlap (P5):** round label top-center, banner below it, initiative pushed down, pace controls in a stacked bottom band. **Palette fix (P5):** theme-default dark-brown labels were 1.4:1 on the dark panel → retinted cream/gold chrome, all pairs ≥5.33:1; `RoundLabel` is cream + 4px dark outline (~17:1 governing pair, board-independent). |
| ResolveScreen | `flow.resolve` | victory, reason, round_ended, actors (projected — each entry now also carries **`contribution`**: `{damage_dealt, damage_taken, kills}` (Tier 1) plus S14b Tier-2 `{guards_granted, morale_given, fear_relieved, support_actions, fear_inflicted}`, sourced from `EncounterContext.echo_action_logs`; offensive fields are all-faction, support fields echo-gated; zeros when the actor took no logged action), objective_state, enemies_defeated, echoes_survived, ase_awarded, ekwan_awarded, rank (S/A/B/C/D/F), reward_breakdown (Array of {label, delta, currency, **cause**, **params**}; Ase rows only), xp_events (Array of XpEvent), emotion_summary (Array of per-echo emotion arc with `direction` lift/ease/steady/fall + optional `tag` ko/refused + `bark`), vow_outcome ({event, vow_id, vow_name, proverb_twi, tier, morale_delta, fear_delta, ase_delta, echoes_affected} or {}), **run_type** ("" for combat, "scout_return" for return_home, "retreat_return" for a successful combat retreat, **"standoff"** for a stalemate (D-116; replaces the removed `forced_retreat` run type), "contact_result" for NPC conversation, **"situation_result"** for in-explore resolution), **surface** (String — screen label e.g. "Combat", "Scout Return", situation type label), **verdict** (carried/passed/good/partial/missed — non-combat runs; blank for pure combat), **summary_line** (String — one-line outcome prose), **effects[]** (Array of {kind: item/intel/continuity/objective/storyweight, label, value, tone}), **V2-ECONOMY-004 fields:** on a `standoff` card `standoff_outcome` ("nobody_moved"), `standoff_count` (int), `can_go_sanctum` (bool; true from the second standoff on a fight), `cause` ("froze"|"blocked"|"unknown"; named only when a recorded event backs it), `froze_names` and `calmed_names` (0 to 2 display names each; `calmed_names` only when fear really fell), no amount key, no percent, slots `cta.continue` → `stage.standoff_return` and, from the second standoff, `cta.sanctum` → `stage.standoff_return` with `to_sanctum: true`; on a normal fight win a `reward_breakdown` row with cause `encounter_gathered` (params `kind`, `gathered_ase`; `ase_awarded` stays 0) and `ase_gathered` (int, the sum of the fight's `encounter_gathered` rows; absent when there is no such row); on a money or good-Claimant card `ase_gathered` (int, only above 0; `ase_awarded` is 0; money also gets a ledger row `found_gathered`); on a defeat card that lost packs a conditional row `packs_lost` (delta 0, params `lost_ase`, `lost_ekwan`); event cards show BASE amounts; `ledger_seen` (bool; combat, scout-return and replayed cards), on a return-home card `settle_outcome` ("none"|"some"|"all"|"nothing_new", a word, no percent or odds; ledger row causes `settle_none`, `settle_some`, `settle_all`, `settle_nothing_new`, or `nothing_overcome_yet` when nothing is completed), on a `retreat_return` card `retreat_outcome` ("pulled_back") and `can_reenter` (bool; true for an objective fight) with one slot `cta.continue` → `stage.retreat_return` and no amounts, and on the stage-ending card a zero-delta memo cause `settled_on_leave` and, when a rescue took part of the pack, a zero-delta memo cause `rescue_lost` (params `lost_ase`, `lost_ekwan`: the SCALED numbers the rescue bar showed, summed over the open rescues; read from the additive `shown_ase` and `shown_ekwan` on the rescue `loss` earnings row, no total or hash reads them; absent when both are 0; the UI shows no delta on either memo row), on the stage-ending victory card only `stage_payout_rows`, `stage_payout_ase`, `stage_payout_ekwan` (net of objectives settled at an early leave; equal to what `flow.complete_stage` pays), on a combat victory card `thread_whole` (bool, always) and `objective_overcome` ({index, type, label}, only when this fight overcame an objective), `intel_gained` (int, only above 0; dormant), **`actors[].out`** (D-110; bool, key present only when true: the Echo is benched on this path; set on every card that carries `actors[]` while an Echo is benched; a fight card has no seat row for a benched Echo, so a row with `id`, `name`, `calling_origin`, `emotional_status` and `out` is added; the retreat, standoff and situation cards carry no `actors[]`), **`actors[].hp`, `current_hp`, `max_hp`** (D-162; ints; on the `all_benched` forced-leave card only, with the numbers of the fight bar out card; the durable result and its replay keep them; a player leave card and the victory card rows added for a benched Echo carry none), **`thread_marked`** (D-110; bool, present only on the `all_benched` forced-leave card: the stored Thread segment for this stage has `quality_tier` "compromised"; false when the segment was skipped on a replayed earlier path; kept by the durable result and its replay), **`bond_changes`** (D-111; fight victory card only, key present only when non-empty: this fight's pair changes, at most 4 rows, strongest absolute change first, ties keep the order of the `bonds` array; only pairs whose two Echoes are both in `sanctum.roster` with a name; a pair gets a row when its tier changed or a cap or floor held its change back; a cap reads cap_up or cap_down from the net direction of the pair over the fight; row `{a_id, b_id, a_name, b_name, tier_from, tier_to, tier_from_name, tier_to_name, bond_type (after), crossed (tier_from != tier_to), reason ("cap"|"floor", only when held back), reason_text (from `BondService.REASON_WORDS`: cap_up, cap_down, floor; placeholders)}`; read only: built by `BondCardChanges.rows_between` from the pair bonds and pair events around `apply_combat_bond_triggers`, no bond write) and **`bond_changes_more`** (int, only when rows were left out of the cap; kept by the durable result and its replay). `ekwan_awarded` is 0 on a fight card and holds the Ekwan settled on a return-home card. Removed: `pace_bonus`, `pace_bonus_awarded`, the enemy and virtue bonus rows. Dispatched by the UI, not a slot: `resolve.ledger.mark_seen` | Victory: `cta.continue` → `flow.complete_stage` (destination=sanctum), `cta.next_stage` → `flow.complete_stage`. Defeat: `cta.continue` → `flow.go_state` (no stage advance). Scout/contact/situation return: `cta.continue` → `flow.go_state` (→ stage_explore). **V2-STAGE-004:** `run_type="situation_result"` routes back to STAGE_EXPLORE. RealmShell requests modal id `realm.resolve`; AppRoot presents it through the layer-40 `ModalHost` over the still-mounted venture screen. Four zones: Banner (surface + S–F rank for combat / verdict badge otherwise), Summary line, Echo stage (token + tier-arc + direction cue + KO/refused tag + arrival bark), Effects rail (EffectChip). Ledger (reward breakdown + stat readout + vow) still present. |
| RealmSelectScreen | `flow.realm_select` | title, current_realm_id, realms[] (id/name/virtue/description/stage_count_min/max/status/locked) | nav.back |
| ~~RealmInitScreen~~ | `flow.realm_init` | **Removed (UI-003)** — FlowRealmInitState now auto-advances to `flow.stage_map` on enter(); no screen rendered. | — |
| StageMapScreen | `flow.stage_map` | realm_id, realm_name, current_stage_id, stages_completed_count, stages[] (id, name, status, stage_type, stage_description, objective_count, objectives[{obj_index, obj_type, obj_description}]), party_preview | cta.enter_stage, nav.back |
| StageExploreScreen (preview mode) | `flow.stage` | stage_id, stage_name, stage_type, stage_description, objective_count, objectives[] ({obj_index, obj_type, obj_description}), realm_id, party_preview, directive ({active_id, directives[]}), map_width, map_height, map_entry_pos, map_situations[] ({pos}), active_vow ({vow_id, vow_name, proverb_twi, proverb_en, tier} or {}), **presentation** (V2-DIRECTIVE-002 B+C: the `data.stages.presentation` timing/look block, read by the UI; no wording) | cta.start, nav.back |
| VowScreen | `flow.vow_manage` | can_pledge (bool), active_vow ({vow_id, tier, proverb_twi, proverb_en}), available_vows[] ({vow_id, vow_name, proverb_twi, proverb_en, description, benefit_label, tradeoff_label, breaking_cost_hint, is_unlocked, max_tier_unlocked, is_active, discovered_realm, unlock_hint}) | nav.back, cta.pledge (disabled when vow already active), cta.break (disabled when no active vow) |
| WeavingRiteScreen | `flow.weaving_rite` | phase (select/invitation/aftermath), selected_echo, echo_candidates, thread_reserve, thread_loose, thread_reserve_cap, selected_thread_id, invitation_lines (prose clues), outcome, aftermath_lines, non_chosen, **fallout_preview** (invitation only; see WeavingRiteService) | nav.back, cta.begin_rite, cta.confirm |

**Projected actor shape** (FlowEncounterState._project_actor): `id, name, hp, max_hp, status` (dead/guarding/refusing/**hesitating**/alive — V2-COMBAT-001: hesitating = fear ≥ 40), `calling_origin`, `morale_status` (Normal/Shaken/Afraid/Broken from fear)

**Extended actor snapshot fields** (ActorStateMachine.get_snapshot() — PROG-010 + V2-VOICE-001):
`smartness_tier` (novice/adept/veteran/elite), `resilience_traits: Array`, `leadership_traits: Array`, `active_leadership: String` (trait fired this turn), `bark_line: String`, `bark_context: String`, `bark_tier: String`, `bark_target_id: String`, `bark_is_response: bool` (true = reactive/reply bark)

---

## Flow Architecture

### Macro Loop
```
Boot → Splash → MainMenu → Sanctum
From Sanctum: EchoParty | Summon | RealmSelect
From RealmSelect: StageMap → Stage → Encounter(s) → Resolve → Sanctum
```

### Save Triggers (no manual save in MVP)
`new_game`, `summon` (paid + starter), `realm_select`, `stage_enter`, `resolve/aftermath`, `name_confirm`, `party_toggle_immediate_apply`

### Encounter Resolution
Encounter ≠ just combat. `ObjectiveType` drives `resolution_mode`:
- ObjectiveType `shrine` → resolution_mode `purify_shrine`
- ObjectiveType `combat` → resolution_mode `combat`

EncounterStateMachine phases (scaffold): `setup → blessing → rounds → resolution → aftermath`

---

## Action Type Registry

| Domain | Action type | Notes |
|--------|------------|-------|
| **flow** | `flow.go_state` | transitions to `to` state |
| | `flow.new_game` | initializes save, goes to sanctum |
| | `flow.continue` | loads save, applies offline accrual |
| | `flow.advance` | generic advance (encounter phases) |
| **sanctum** | `sanctum.summon` | pays cost, generates echo(es), adds to roster |
| | `sanctum.grade_select` | updates `FlowContext.selected_summon_grade`, rebuilds snapshot. Grade is flat top-level field, NOT nested in payload |
| | `sanctum.party.toggle` | payload: `{ echo_id }`. Adds/removes from pending_party_ids |
| | `sanctum.name.reroll` | rerolls sanctum name suggestion |
| | `sanctum.name.confirm` | persists name to save |
| **economy** | `economy.settle_time` | settles elapsed accrual (call before every spend) |
| | `economy.ase.add` | adds Ase (debug/reward); reason `"stage_reward"` used for ECONOMY-004 stage payouts |
| | `economy.ase.spend` | spends Ase (validate first) |
| **combat** | `combat.init` | initializes combat state, places actors |
| | `combat.confirm_round` | runs full round loop |
| **actor** | `actor.taunt` | Blade Veteran+ only; sets `taunted_by` on nearest enemy actor; clears next round. Taunted enemy gets +25 melee_attack score vs taunter. |
| | `actor.retreat` | Calling-gated (Adept+): blade=never, warder/uncalled < 30% HP, ranger < 50% HP. |
| | `actor.press` | **Blade skill** (blade_resolve). Condition: hit same target last round. Extra melee candidate +15 base score. |
| | `actor.interpose` | **Warder skill** (warders_vigil). Condition: ally threatened. Move to interpose; grant guard_state to protected ally. |
| | `actor.hold_ground` | **Steward skill** (stewards_ground). Condition: adjacent to shrine OR 2+ allies within 2 tiles. +3 morale to allies in 2-tile radius; soft taunt on adjacent enemies. |
| | `actor.steady_call` | **Steward skill** (stewards_call). Once-per-combat. fear_current −20 to all allies in leadership_radius. |
| | `actor.mark` | **Ranger skill** (rangers_mark). Condition: enemy within 3 tiles AND not already marked. Sets `marked_by` → +10 all Echo attack scores vs target for 2 rounds. |
| | `actor.withdraw` | **Ranger skill** (rangers_withdraw). Condition: adjacent to 2+ enemies. Move to threat-minimising tile; −3 fear on resolve. cooldown: 1. |
| | `actor.read_field` | **Seer skill** (seers_sight). Condition: `_read_field_cooldown == 0`. Writes `_seers_blessing` to allies in radius → +10 next guard/protect_ally. Streak cap: 3 consecutive uses; 1-round cooldown after cap. |
| | `actor.reveal` | **Seer skill** (seers_reveal). Once-per-combat. Condition: enemy not yet attacked this combat. Sets `revealed_by_seer` → +15 all Echo attack scores vs target for 3 rounds. |
| | | *Calling skill action types defined in `/docs/calling-reference.md`* |
| **encounter** | `encounter.retreat` | attempts retreat; spends Ase regardless of roll outcome; the chance is computed in core and the action carries no chance (a hand-sent chance is ignored); roll key `encounter.retreat.<id>.<run_count>.<turn_count>.<attempt>` (saved `retreat_attempts`, same result after a reload); on success: +1 turn, normal fight marked passed and offered again on a later turn, shows the `retreat_return` card |
| | `encounter.complete` | signals encounter done; Flow routes to resolve |
| | `encounter.advance` | advances encounter phase (`to: String`) |
| **stage** | `stage.advance_turn` | moves party, reveal check, parks at next situation |
| | `stage.engage_situation` | routes by type: async → ENCOUNTER; in_explore → resolve or choice (V2-STAGE-004) |
| | `stage.ignore_situation` | dismisses engagement popup; party stays; next turn skips this pos |
| | `stage.retreat_return` | action of the `retreat_return` card; back to `flow.stage_explore`; an objective fight is offered again at once (D-106) |
| | `stage.standoff_return` | action of the `standoff` card (a stalemate, D-116); back to `flow.stage_explore` without the vow entry check. `to_sanctum: true` (second standoff on a fight on) also sets the one-shot `data.return_confirm_requested` on the explore snapshot; the escape check and settle roll stay in `stage.return_home` |
| | `stage.return_home` | escape roll; success → resolve (scout return); fail → `data.return_home_result` |
| | `stage.bond_interrupt.resolve` | the answer to a bond stop. Payload: `{ choice: "rescue"\|"abandon" }`. See "Bond stop on the path (V2-BOND-004)" |
| | `stage.calling_action` | calling-qualified bonus explore action (V2-STAGE-002) |
| | `stage.consult_echoes` | payload: `{ echo_ids: Array }`. Selects ≤3 echoes to hear per contact turn (V2-STAGE-003) |
| | `stage.speak_response` | payload: `{ echo_id }`. Speaking echo advances contact turn; resolves after final turn (V2-STAGE-003) |
| | `stage.disengage_contact` | no payload. Exits mid-conversation; resolves with no outcome (V2-STAGE-003) |
| | `stage.resolve_situation_choice` | payload: `{ situation_id, choice_id }`. Resolves obstacle/structure choice; routes to situation_result overlay (V2-STAGE-004) |
| **directive** | `directive.select` | sets active directive in save |
| **ui** | `ui.dismiss_summon_reveals` | clears pending reveal queue |
| **flow** | `flow.select_realm` | selects a realm; triggers `RealmService.get_or_create`; transitions to `flow.stage_map`. Payload: `{ realm_id: String }`. Denied (log `realm.select.denied`, no state change, no save) for the prologue Realm, before the opening Realm is complete, and for a Realm that Realm Select shows as locked (`RealmService.locks_for_config`). |
| | `flow.select_stage` | sets `ctx.stage_id`, transitions to `flow.stage`. Payload: `{ stage_id: String }` |
| | `flow.complete_stage` | REALM-004: advances `current_stage_index` via `RealmService.advance_stage()`; on realm complete routes to `flow.realm_select` (clears `ctx.realm_id`+`ctx.stage_id`); else routes to `flow.stage_map`. Optional `destination` field overrides routing for non-completed stages (e.g. `"flow.sanctum"` for victory "To Sanctum" path). Gate (D-121): the handler re-checks `ObjectiveModel.stage_completable`; a stage that fails is refused with log `stage.complete.refused` and no state change (a stage with no objectives passes). |
| **sanctum (institutions)** | `sanctum.institution.establish` | payload: `{ institution_id, position: { x: int, y: int } }`. Spends Ekwan, unlocks institution at free-placed position. Gated by Continuity threshold + Ekwan affordability. Position dispatched by `SanctumScreen` confirm flow after player selects a valid cell. |
| | `sanctum.institution.assign_echo` | payload: `{ institution_id, echo_id }`. Spends Ase, adds echo to occupant_ids. Auto-removes echo from active_party_ids if present. |
| | `sanctum.institution.remove_echo` | payload: `{ institution_id, echo_id }`. Spends Ekwan, removes echo, drops condition one tier. Applies morale/fear delta if echo was natural_fit. |
| **weave** | `weave.start_for_echo` | payload: `{ echo_id }`. Starts rite from an EchoParty/Sanctum-family interaction, seeds rite context with the chosen echo, transitions to `flow.weaving_rite`. |
| | `weave.enter_rite` | No payload. Clears stale rite context (echo_id, thread_id, resolution, locked) and transitions fresh to `flow.weaving_rite`. Ignored when the rite is already open. Entry point from BottomRail Weaving button. |
| | `weave.pick_echo` | payload: `{ echo_id }`. Per-row dispatch from the echo picker. Allowed in any rite phase before the aftermath. Refused with `echo_not_found` when the Echo is not in the roster. Sets selected echo, keeps a held selected Thread, clears resolution, rebuilds rite snapshot. |
| | `weave.select_thread` | payload: `{ thread_id }`. Sets the offered Thread (held only; no Echo needed) and refreshes rite snapshot. |
| | `weave.begin_rite` | validates selection, resolves outcome, applies outcome + non-chosen consequences, locks rite until confirm. |
| | `weave.confirm` | clears rite transients and returns to Sanctum. |
| **vow** | `vow.pledge` | payload: `{ vow_id, tier }`. Calls VowService.pledge_vow(). Saves `pledged_at_realm` + `runs_at_pledge`. |
| | `vow.break` | Calls VowService.break_vow(). Applies morale/fear delta to all roster echoes. |
| **sanctum (companion, V2-STAGE-004 P4)** | `sanctum.companion.accept` | No payload. Reads `sanctum.companion_invite`, calls `RecruitmentService.promote_ally_to_echo()`, clears the invite. Handled by `FlowRuntime._handle_companion_accept()`. |
| | `sanctum.companion.decline` | No payload. Clears `sanctum.companion_invite` with no roster mutation. Handled by `FlowRuntime._handle_companion_decline()`. |
| **inventory** | `inventory.move.apply` | V2-ITEM-001a. Payload `{ from, slot, to, to_slot? }` (`from` and `to` are `"sanctum"` or `"pack"`). Moves an entry between containers, reorders it into an EMPTY slot, or merges a stack onto a same-type stack with room. `to_slot` absent = lowest free slot. No swap (`slot_taken`). Allowed on `flow.sanctum` and `flow.echo_party`, refused on the path view (`path_open`). A refusal changes nothing and sets the one-shot `data.inventory.refused` for the next snapshot. Per-row action: never in `snapshot.actions`. |
| | `inventory.discard.apply` | V2-ITEM-001a (player word: Destroy). Payload `{ item_id }` or `{ from, slot }`, plus optional `count` for a stack. Unlimited in the Sanctum and party prep. On the path view: ONE per path, on a pack entry only; the used mark is the saved stage field `discard_used`. Refusal keys include `not_in_sanctum`, `not_in_pack`, `path_used`, `no_stage`, `bad_payload`. Per-row action: never in `snapshot.actions`. |
| **pickup** | `pickup.skip`, `pickup.select`, `pickup.continue`, `pickup.swap.start`, `pickup.swap.pick`, `pickup.swap.confirm`, `pickup.swap.cancel` | V2-ITEM-001b C8. Owner `PickupController`. Seven player actions of the `flow.pickup` snapshot (section "Pickup event" at the end of this file). `pickup.select` (payload `{ find_id }` or `{ pack_id }`) and `pickup.swap.pick` (payload `{ id }`) are per-row: never in `snapshot.actions`. Every action is refused with `error_outcome(reason)` and one `inventory.pickup.denied` log when no event is open (`no_event`), when `last_snapshot.type` is not `flow.pickup` (`not_pickup`), or after the end mark (`ended`). |
| | `debug.pickup.scene.check`, `debug.pickup.scene.apply` | V2-ITEM-001b C10 (debug builds only). Owner `DebugController`. F1 console `pickup scene check` or `pickup scene apply` with `event_now` or `arm`. `check` changes nothing. `apply` needs `confirm: true`. Results come back as log lines (`debug.pickup.scene.check`, `.apply`, `.denied` and `.frozen_not_reached`). Both scenes need the path view. |
| **debug** | `debug.seed.show/set/reset` | seed tooling (dev only). Like every action, it runs at the tick `dispatch()` computes for it — not `t = -1`. |
| | `debug.realm.select` | payload: `{ realm_id }`. F1 console `realm select <id>`. The `flow.select_realm` handler without the lock of the Realm card, so it can jump while another Realm is active. The prologue and opening-Realm denials stay (dev only) |
| | `debug.echo.gen_test` | generates test echo (dev only) |
| | `debug.vow.unlock` | payload: `{ vow_id }`. Unlocks a vow at tier 1 without scenario trigger (dev only) |
| | `debug.vow.pledge` | payload: `{ vow_id }`. Pledges a vow directly (dev only) |
| | `debug.vow.break` | Breaks active vow without confirmation (dev only) |
| | `debug.vow.status` | Logs current vow state to debug panel (dev only) |
| | `debug.ally.spawn` | V2-STAGE-004 P4 (S12). `spawn_ally` debug-panel command. Only usable in `flow.stage_explore`; forces the next objective encounter's `temporary_ally` join path for manual testing (dev only). |
| | `debug.claimant.force_combat` | V2-STAGE-004 P4 (S13). `force_claimant_combat` debug-panel command. Only usable in `flow.stage_explore`; sets `explore_map.combat_intro_reason="claimant_hostile"` and routes to `flow.encounter` (dev only). |
| | `debug.charge_pressure.set` | V2-STAGE-004 P4 (S13). `force_charge_pressure [on|off]` (default `on`) debug-panel command; payload `{ on: bool }`. Only usable in `flow.stage_explore`; sets/clears `explore_map.hostile_charge_sit_id` (dev only). |
| | `debug.bond.set`, `debug.bond.list` | `bond set <echo> <echo> <friend\|close\|none\|number\|level>`, `bond set party <value>`, `bond list` (debug builds only). `<echo>` is an id or a unique name part. `friend` is the friend threshold; a level is one of `BondService.TIER_NAMES` (case ignored; the first strength of that level from the tier cuts, so `rival` is -70); `close` is `BondService.sure_override_strength` (a willing friend then acts against Keep going, once for each Echo until the party returns to the Sanctum). Writes through `BondService.apply_pair_changes` with no event key (no floor, no cap) and marks the pair met. Rebuilds the Sanctum, party or path snapshot. |
| | `debug.emotion.set` | `emotion set <echo_id> <fear|fear_base|morale> <0-100>` debug-panel command; payload `{ echo_id, field: "fear"|"fear_base"|"morale", value }` (clamped 0-100). Writes through `EmotionService`; denied (logged, no change) for an unknown Echo or field. Combat actors copy the values at fight start, so the change shows from the next combat. Requests a save (dev only). |
| | `debug.stop_short.set` | `stopshort [on|off]` debug-panel command; payload `{ mode: "on"|"off" }`. Overrides `data.actor.stop_short.enabled` through `FlowContext.dev_stop_short`. Runtime-only: not saved, and applies from the NEXT encounter start, not the current fight. Any other mode is denied (logged, no change) (dev only). |
| | `debug.inventory.produce` | V2-ITEM-001a play-test producer. `inventory produce [direct|gather]` debug-panel command (debug builds only); payload `{ mode: "direct"|"gather", ids? }`. `direct` places the fixture items (`tests/fixtures/inventory_placeholders.json`) through intake, Sanctum first. `gather` writes item rows into the packs of a live path. The definitions are laid over a COPY of the config for one call and are never saved. |
| | *(no action type)* `force_recruit <success\|fail\|clear>` | V2-STAGE-004 P4 (S14). Debug-panel command handled entirely client-side in `AppRoot._run_force_recruit_command()` — sets `runtime.flow_ctx.dev_force_recruit` directly ("success"/"fail"/"") without dispatching an action. The next `RecruitmentService.roll()` draws-then-overrides so the seeded RNG order is preserved (dev only). |

---

## Log Event Type Registry

| Namespace | Key event types |
|-----------|----------------|
| `state.transition` | Required for every SM transition. Payload: machine_id, from_state, to_state, reason |
| `save.*` | save.load, save.write, save.schema.repair |
| `economy.*` | economy.ase.add/spend/add_denied/spend_denied, economy.offline.apply/noop, economy.time_anomaly |
| `sanctum.*` | sanctum.summon.bark, sanctum.party.toggle, sanctum.rank_up, sanctum.calling.confirm, sanctum.summon.start/complete |
| `actor.*` | actor.intent, actor.action, actor.moved, actor.purified_shrine, actor.died, actor.divergence (V2-PROG-012 — Echo/Directive divergence; see `DivergenceDetector` contract under BehaviorModule) |
| `combat.*` | combat.round_start, combat.shrine_drain, combat.last_stand, combat.end |
| `realm.*` | realm.created — Payload: `realm_id, virtue, seed, stage_count, run_index, run_count, stage_types: Array[String], stage_seeds: Array[int]` |
| `encounter.*` | encounter.retreat.attempted, encounter.retreat.failed |
| `snapshot.*` | snapshot.emitted (includes `field_count: data.size()`) |
| `debug.cmd.*` | debug.cmd.in/out/err (`t = -1` — outside sim tick space) |

Rules:
- `type` must be namespaced. `msg` is short human-readable. `data` is JSON-safe Dictionary.
- Logger never generates `t`. No `print()` in core for meaningful events.
- All SM transitions must emit `state.transition`.

---

## Summoning Contract

Core rules:
- Paid summons: Sanctum Summon screen only
- Cost comes from `SummonService.price_for` (see Economy Settlement): it rises with the number of living Echoes. The legacy keys `ase_cost_per_summon` and `ase_cost_per_summon_by_grade` are removed from config. A grade is usable only when `data.summoning.grade_enabled[grade]` is true (`SummonService.grade_enabled`; today only `uncalled`).
- Settle before spend. Transactional: settle → validate → spend → generate → append → save
- Grade defaults to `"uncalled"` on every Sanctum Summon screen entry. `selected_summon_grade` is transient.
- Bulk: 1–10 per call. Each echo gets unique seed path `campaign.summon.<summon_index>`.
- Reveal queue is **transient** (not saved). Summon does NOT cause a flow transition.

EchoFactory RNG draw order v1 — **IMMUTABLE. Never reorder. Append new draws at end only (bump to v2):**
`rarity_tier → calling_origin → gender → name → traits → archetype_birth → derived_stats`

Echo traits (resilience + leadership) use a **separate derived RNG** at path `<seed_path>.echo_traits.v1` — they are NOT part of the v1/v2 draw sequence. This derived RNG is also immutable once assigned.

---

## Decisions Made vs Deferred

### Made (locked)
- Slot-keyed actions Dictionary — no going back to Array-style
- Shell-cached nav: SanctumShell owns the BottomRail; sanctum-family states do NOT inject nav
- Two-shell router: SanctumShell (hub) vs RealmShell (venture)
- EmotionService as single choke point outside combat
- Direct dict writes for mid-combat emotion (EmotionService not called during rounds)
- EchoFactory RNG draw order v1 immutable
- Absolute Fear Rule: `fear ≥ 80 → actor.refuse` before module is called, limited by `refusal_max_in_row`
- `is_dead` and `is_structure` are immutable once set
- One save slot forever. Auto-save only at sanctioned boundaries (no manual save in MVP)
- `static build_snapshot()` pattern for mid-state snapshot updates
- `MaturityExpressionService` is the single lookup point for expression_band (Standing-based) + calling_behavior config. Expression bands: nascent (S1), forming (S2), grounded (S3), whole (S4–5). `presence_strength`: 0.1 / 0.25 / 0.5 / 1.0. All downstream systems (BehaviorArbiter, EmotionService, ShoutBank) read `expression_band` from actor context — never `smartness_tier`. Config lives under `balance.data.maturity_expression`. (V2-PROG-006)
- Echo traits (`resilience_traits` + `leadership_traits`) seeded at EchoFactory via derived RNG `.echo_traits.v1` — immutable, separate from v1/v2 draw sequence. Never reorder v1/v2.
- **Sanctum spatial layer architecture (V2-SANCTUM-002):** Three dedicated `Node2D` layers defined in `SanctumSpatialRenderer.tscn` (never created in code). `SanctumBuildingLayer` (z=1): Ase Flame marker + institution established/candidate markers. `SanctumOccupantLayer` (z=2): echo tokens only — combat-board circle style with morale_tier fill color. `SanctumPlacementLayer` (z=3): isometric diamond grid overlay (Akan Gold 18%, ~200ms fade-in via Tween on `_grid_alpha`); ghost building (valid = semi-transparent, invalid = red-tinted, 44×28px rect); bridge tile preview (light gold filled diamonds); last-tapped cell highlight (36% alpha gold ring); shown/hidden atomically during placement mode. `SanctumSpatialRenderer.gd` coordinates all three — receives snapshot data, pre-converts tile coords to pixel positions, calls each layer's setter. `SanctumGroundScene` was deleted — do not recreate it.
- **Voice system (V2-VOICE-001):** Real-time bark display + reactive barks + priority display. Full contracts below.
  - **Actor dict bark fields** (written by `ActorStateMachine.advance_turn()` + `finalize_combat_bark()`; reset at turn start): `_bark_line: String`, `_bark_context: String`, `_bark_tier: String` (1/2/3), `_bark_target_id: String`, `_bark_is_response: bool`.
  - **`round_bark_events: Array`** on `EncounterContext` — reset at round start; each entry `{ actor_id, faction, bark_context, grid_pos }`. Appended to by `FlowRuntime._resolve_next_actor()` for high-signal barks (`combat_last_stand`, `combat_fear_extreme`, `combat_resilient`, `combat_taunt`, `combat_ko`). Passed to every actor's `advance_turn()` ctx so forming+ band actors can react.
  - **`_sanctum_bark: Dictionary`** on echo save-data entries — shape: `{ "line": String, "context": String }`. Written by `FlowRuntime._select_sanctum_bark_for_*()` helpers. Read by `FlowSanctumState` (→ `roster_preview[i].sanctum_bark`), `FlowEncounterState.build_final_snapshot()` (→ actor `arrival_bark`), and `SanctumScreen` (text quote below emotional_status). Spatial popup above echo tokens deferred to V2-SANCTUM-005.
  - **`data.voice` config** (balance.json): `reactive_range` (4), `reactive_high_signal_contexts[]`, `reactive_min_expression_band` ("forming"), `reactions_exceed_cap` (true), `max_reactions_per_original` (1), `max_barks_per_round` (3), `bark_tiers` (1/2/3 keyed → context arrays), `sanctum_max_barkers` (2).
  - **Bark tier system** — Tier 1 (critical: always show), Tier 2 (emotional: max 2/round), Tier 3 (situational: max 1/round, dropped first); `combat_rally_ally` reaction barks bypass cap entirely. Per-round cap = `max_barks_per_round` originals; reactions are interleaved after their trigger (up to 1 per original shown).
  - **New bark contexts** — `combat_ko` (killing blow), `combat_calling_skill` (calling ability used), `combat_rally_ally` (reactive response), `sanctum.arrival_victory`, `sanctum.arrival_defeat`, `sanctum.broken`, `sanctum.calling_settled`, `sanctum.bond_formed`, `sanctum.idle` (stub only), `rite.thread_accept`, `rite.thread_reject`, `rite.thread_defer`, `vow.benefit`, `vow.penalty`, `progress.rank_up`, `resolve.victory`, `resolve.defeat`.
  - **ShoutBank variation** — `get_expression_shout(ctx, arch, band, calling, variation_key: int = 0)`. Array data entries → `variation_key % size()`. Deterministic selection; no RNG. `variation_key = (t + str(actor_id).hash()) % 997`. All contexts have ≥3 lines per arch/band combo. Arch×calling combos in `data/bark/combat_callings.json`.
  - **`finalize_combat_bark(is_kill, variation_key)`** — separate method on `ActorStateMachine`, called by `FlowRuntime` AFTER `CombatService.resolve_action()` returns (kill only known post-resolution). Promotes bark to `combat_ko` context if `is_kill=true`.
- `StageModel` + `ObjectiveModel` are immutable data contracts after REALM-002. Adding new objective types = add a constant + TYPE_DESCRIPTIONS entry in `ObjectiveModel.gd` only. Generator pre-boss pool (`_PRE_BOSS_POOL` in `RealmGenerator.gd`) must never be reordered (determinism). Append new types at the end only.
- `objective_params: {}` on ObjectiveModel is the extension point for post-MVP stage content (roaming intel map, escort targets, etc.). Not in REQUIRED_FIELDS — always read via `.get("params", {})`.
- Stage IDs use format `"stage.%d"` (zero-based index), e.g. `"stage.0"`, `"stage.1"`. Set on `flow_ctx.stage_id` by `flow.select_stage` action handler in FlowRuntime.
- ECONOMY-004: Stage reward is paid once inside `build_final_snapshot()` — no `reward_paid` guard needed since this function is called exactly once per combat end. `RewardCalc` is a pure static helper with zero side effects. Rank uses board totals (`total_enemies`, `total_echoes`) for `max_possible` so rank reflects missed opportunities. Defeat uses `base × defeat_factor` as rank numerator — defeat naturally scores C or lower. All reward config lives in `balance.data.rewards`.
- REALM-003 delivered as part of REALM-002: deterministic stage generation (`RealmGenerator.generate()`), stage progression UI (`StageMapScreen` plus the shared `StageExploreScreen` preview/explore flow), and `LOG_REALM_CREATED` with full stage list are all complete. REALM-003 Notion card is Done — no additional code needed.
- REALM-004: `RealmService.advance_stage(ctx, t) → Dictionary` increments `current_stage_index` in save; detects realm complete (`new_index >= stage_count`) and writes `is_completed=true`, `status="completed"`; always sets `save_request=true`; idempotent if already complete. Called by `flow.complete_stage` handler in FlowRuntime. `cta.next_stage` in resolve snapshot dispatches `flow.complete_stage` (not `flow.go_state`). On realm complete, FlowRuntime clears `ctx.realm_id`+`ctx.stage_id` before routing to `REALM_SELECT`. `FlowStageMapState` emits `stages_remaining`, `realm_complete`, `stage_count` in snapshot data; gates `cta.enter_stage` when `realm_complete==true`; guards empty model with redirect snapshot (not scaffold).
- REALM-005 (removed by V2-ECONOMY-004 D-40): the realm-virtue bonus, the stage-index bonus and the realm-order multiplier (`RealmService.calculate_stage_reward`, `virtue_bonuses`, `stage_index_bonus_per`, `realm_order_multiplier_*`) pay no Ase. The stage payout is the completed-objective base times the redo multiplier. `formula_inputs` stays in the `flow.resolve` snapshot data as `{}`; `relics: []` stays (ITEM-001 attachment point). `StructuredLogger.warn()` (maps to `info` severity) stays.
- Combat-stage pipeline fixes (post REALM-004): Three bugs fixed. (1) `_handle_complete_stage()` now nulls `encounter_ctx`+`encounter_machine` before advancing stage — fixes stale board actors on next stage entry. (2) `FlowEncounterState.enter()` now calls `_resolve_mode_from_stage()` instead of hardcoding `PURIFY_SHRINE` — reads stage's first objective type (`combat`→`COMBAT`, `shrine`→`PURIFY_SHRINE`) from the realm model. (3) `flow.select_stage` handler now sets `encounter_id = realm_id + "." + stage_id` — fixes identical actor placement across all encounters. Win-path emotion drift (`_apply_encounter_emotion_drift("win", t)`) is now called in `_handle_complete_stage()` before nulling the encounter, wiring the EMOTION-002 drift that was silently skipped in the `build_final_snapshot()` path.
- **V2-STAGE-002 encounter lifecycle fix:** `FlowEncounterState.exit(ctx, t)` now nulls `flow_ctx.encounter_ctx`, `flow_ctx.encounter_machine`, and resets `flow_ctx.active_encounter_objective_index = -1`. **Principle: state-specific teardown belongs in `exit()`, not scattered across action handlers.** Previously only the `flow.go_state → SANCTUM` path nulled the encounter context; the new multi-objective path (`flow.go_state → STAGE_EXPLORE` after partial victory) was missing the cleanup, causing the old encounter (dead enemies, `combat_over=true`) to be reused on the next combat engagement.
- **V2-STAGE-002 multi-objective resolve routing:** `FlowEncounterState._build_resolve_actions(victory, objectives_remaining)` now checks `objectives_remaining`. Victory + objectives remain → `cta.continue = flow.go_state → STAGE_EXPLORE` ("Return to Exploration"). Victory + all done → `cta.continue` (To Sanctum) + `cta.next_stage` (advance stage). Defeat unchanged. `objectives_remaining` also surfaces in resolve snapshot `data` field for UI display.

- **V2-STAGE-004 Phase 1 — unified situation resolver + unified resolve surface:**
  - `SituationResolutionService.route()` is the single decision point for async-vs-in_explore. Never inline this routing logic.
  - `flow.resolve` payload extended **additively** (no field renamed/removed). Fields added: `surface`, `verdict`, `summary_line`, `emotion_summary[].direction` + `.tag`, `effects[]`. All existing producers enriched. Existing combat/scout consumers zero regression.
  - `EffectChip` (`ui/components/EffectChip.gd/.tscn`) — atomic rail chip for the effects zone. Carries: `kind`, `label`, `value`, `tone`. Reused by all resolve producers. Never instantiate inline — scene instanced.
  - `ResolveScreen` is now a **single parametric component** for all resolution surfaces (combat, scout, contact, situation). Four display zones: Banner, Summary, Echo stage, Effects rail. Do not add a fifth zone without review.
  - `RealmShell` keeps `flow.resolve` out of `_scene_by_flow_type` and requests
    modal id `realm.resolve`; AppRoot presents the parametric ResolveScreen through
    its layer-40 `ModalHost` over the still-mounted venture screen.
  - `run_type="situation_result"` — cta.continue routes back to STAGE_EXPLORE (not sanctum/stage_map).
  - Four objective-type combat scenarios (recover/protect/endure/pursue as distinct fight shapes) deferred to V2-STAGE-004 Phase 3. The four types do run real combats now, but use the generic layout.

- PROG-003 post-implementation fixes: (1) Stage completion on "To Sanctum" — victory `cta.continue` now dispatches `flow.complete_stage` with `destination="flow.sanctum"` so `advance_stage()` is called on both victory exit paths; defeat `cta.continue` unchanged (`flow.go_state`, no advance). (2) Party toggles are accepted from `flow.echo_party` and rebuild via `FlowEchoPartyState.build_snapshot()`. (3) Final combat emotion state is synced back to `save_data["sanctum"]["roster"]` in `build_final_snapshot()` before returning the resolve snapshot — win/loss drift in `_apply_encounter_emotion_drift()` then applies on top.
- PROG-003: XP accrual, level-up, and EchoParty screen. `ProgressionService` (pure static, `core/progression/ProgressionService.gd`) — `award_post_combat_xp(save_data, echo_action_logs, victory, realm_completed, prog_cfg, birth_stats_cfg, logger, t) → Array[XpEvent]`. XP sources: kill bonus (attacker only), stage clear (all party), realm completion bonus (all party, final stage only). Virtue multiplier: courage-based, max +20%, scales on `melee_share × (courage/100) × max_mult`. Level-up triggers `DerivedStatService.compute_stats()` recompute. Cap: `max_level_per_rank=5`. `EncounterContext.echo_action_logs: Dictionary` accumulates `{ melee_count, guard_count, kill_count, total_count }` per echo in `FlowRuntime._resolve_next_actor()`. XP award called in `FlowEncounterState.build_final_snapshot()` after Ase reward block; `xp_events` added to snapshot data. Config in `balance.data.progression`. Snapshot building is now owned by `FlowEchoPartyState` and rendered by `EchoPartyScreen`.
- PROG-004: Rank-up logic, trait drift, wisdom/faith virtue multipliers, and EchoParty UI additions. **Rank-up contract:** `ProgressionService.execute_rank_up(echo, campaign_seed, prog_cfg, birth_stats_cfg, logger, t) → event_dict`. Eligible when `level == max_level_per_rank` and `rank < 5` (MVP cap). Execution: increment rank, reset level to 1, carry XP overflow (`xp_total = max(0, xp_total - level_thresholds[-1])`), apply seeded trait drift, recompute derived stats via `DerivedStatService.compute_stats()`, log `"progression.rank_up"`. **Drift seed path:** `"echo.{id}.rank_up.rank_{new_rank}"` → `CampaignSeed.derive()` → `int` → seed a `RandomNumberGenerator`. Trait selection: weighted roll from `vector_drift_weights[dominant_vector]` (config-driven in `balance.data.progression`). Direction: `+1` or `-1`, second seeded roll. Magnitude: `±rank_up_trait_drift_magnitude` (default 1), clamped `[1, 100]`. `calling_eligible = true` when `new_rank == 3` (PROG-007 attachment point). **Virtue multiplier formulas (full set):** courage: `melee_share × (courage/100) × virtue_xp_multiplier_max`; wisdom: `guard_share × (wisdom/100) × wisdom_xp_multiplier_max`; faith: `survived_factor (1 or 0) × (faith/100) × faith_xp_multiplier_max`. Survival tracked via `echo_action_logs[id]["survived"]` — set to `false` when echo is KO'd (`is_dead=true`) in `FlowEncounterState.build_final_snapshot()`. **Dominant vector display:** surfaced descriptively only (e.g. "Vanguard spirit") — never shown numerically (GDD §5.4). **EchoParty UI:** `DominantVectorLabel`, `CallingEligibleBadge` ("★ Calling awaits"), `AscendButton` ("▲ Ascend to Rank N"), and the rank-up overlay (`ui/overlays/RankUpOverlay.tscn`) are wired through `EchoPartyScreen`.

- PROG-007: **Calling Determination at Rank 3.** `CallingService` (`core/progression/CallingService.gd`) — pure static. `compute_all_options(echo, calling_cfg) → Array[OptionDict]` — always returns one entry per id in `calling_cfg.all_callings` (never filtered). Compatibility tier (first match wins): `"preferred"` (calling maps from dominant vector), `"compatible"` (non-dominant vector score ≥ `compatibility_threshold × total_score`), `"incompatible"` (vector score = 0), `"ambivalent"` (catch-all: score > 0 but below threshold). Seeker special rule: seeker vector maps to TWO callings (ranger + seer); preferred one determined by trait split (courage ≥ wisdom → ranger; wisdom > courage → seer); the other seeker-vector path is `"compatible"`. `confirm_calling(echo, chosen_calling_id, calling_cfg, logger, t) → String` — stores `echo["calling"]` permanently, erases `echo["calling_options"]`, applies emotional consequence matching tier: preferred → morale +10; compatible → morale −5; ambivalent → morale −3 AND fear +3; incompatible → fear +10. `is_calling_pending(echo) → bool` — true when `calling_eligible=true` and `calling` is empty. **Storage lifecycle:** `echo["calling_options"]` (Array) written at rank 3 in `execute_rank_up()` if `calling_cfg` provided; erased on confirm. `echo["calling"]` is permanent once set. **Action:** `sanctum.calling.confirm { echo_id, chosen_calling_id }` — handled by `FlowRuntime._handle_sanctum_calling_confirm()`. **Deferral contract:** calling is never forced; `calling_options` persists in save; EchoParty shows `⚡ Path Awaits` on pending echoes and opens `RankUpOverlay.show_calling(echo_id, options)` directly (no rank-up flow). **Post-rank-up overlay flow:** `show_reveal()` checks `calling_options`; ContinueButton label becomes "Choose a Path" if pending; tapping routes to CallingPanel; "Choose Later" (DeferButton) dismisses without confirming. **Config:** `balance.data.calling` — `compatibility_threshold`, per-tier emotion deltas, `vector_to_calling`, `seeker_trait_split`, `all_callings`, `definitions` (with `display_name`, `icon_key`, `description`, `benefits`, `downsides`, `vector`). **Extensibility rule:** adding a new calling = append to `all_callings` + `definitions` only; no code changes needed. `ProgressionService.execute_rank_up()` now takes `calling_cfg: Dictionary` as 5th param (after `birth_stats_cfg`); existing callers pass `{}` to skip calling_options generation.

- SANCTUM-005: **Echo Profile & Archetype Display.** Pure UI story — no new services or save_data keys. Three-tier calling display applied to all Sanctum-facing echo lists: (1) confirmed `echo["calling"]` → show calling name; (2) `calling_eligible=true` + no confirmed calling → "Calling Undecided"; (3) not yet eligible → hide calling section, archetype only. `calling_description` (one-liner from `balance.data.calling.definitions[id].description`) is surfaced in `flow.echo_party` per-echo detail data. `FlowEchoPartyState` rows include `archetype`, `calling`, and `calling_eligible`, and `EchoPartyScreen` detail panel renders the full profile.

- XP Tuning (post PROG-004): **Option A thresholds** `[0, 100, 300, 600, 1000]` — all XP config is tunable in `balance.data.progression`. **Rank base shift:** `rank_level_base_shift` (default 50) — each per-level step cost is increased by `(rank-1) × shift`; first step for rank 2 = 150, rank 3 = 200. `ProgressionService.get_effective_thresholds(rank, prog_cfg) → Array` is the single source of truth for thresholds — **never** use the raw `level_thresholds` array directly for a rank > 1. **Realm XP multiplier:** `realm_xp_multiplier_per_realm` (default 0.15) applied to `clear_xp` and `realm_xp` in `award_post_combat_xp()`; multiplier = `1.0 + run_index × rate` where `run_index` comes from the realm model in `save_data["realms"]`. **Mid-combat kill XP:** `ProgressionService.apply_mid_combat_kill_xp(echo, actor, prog_cfg, birth_stats_cfg, realm_xp_multiplier, logger, t) → event_dict`. Called from `FlowRuntime._resolve_next_actor()` immediately after `kill_count += 1` — only for `echo`-faction actors. If a level threshold is crossed, `DerivedStatService.compute_stats()` runs on both the save_data roster entry and the live `actor` dict; `current_hp` raised by hp_gained, capped at new `max_hp`. **No double-counting:** `award_post_combat_xp()` accepts `skip_kill_xp: bool = false`; `build_final_snapshot()` passes `true` because kill XP was already applied mid-combat. Stage and realm completion XP are still awarded post-combat. **Snapshot XP fields:** `FlowEchoPartyState` includes `xp_in_level` and `xp_per_level` per echo so `EchoPartyScreen` can render the XP bar without client-side threshold math.

- BOND-001: **Bond contracts.** `BondService` is the one bond API (see "BondService" above). `bonds[]` lives inside `save_data["sanctum"]`; additive, no schema_version bump. `bond_type` ("rival"/"neutral"/"friend") and `tier` are derived at read time, never stored. The Bonds tab in EchoPartyScreen is always enabled (not gated by calling like Skills) and shows `bond_entries[]`, most negative first. `BondTierBar.tscn` authors the 11-cell bar; its script types no tier word.

### V2-STAGE-001 + V2-STAGE-002 — Stage Exploration + Objective Taxonomy

`SituationModel` (`core/realms/SituationModel.gd`) — pure data factory.
- `make(id, type, col, row, seed, is_objective, objective_index=-1) → Dict` — produces one situation dict.
- Fields: `id`, `type`, `pos: {col, row}`, `seed`, `revealed: false`, `resolved: false`, `is_objective`, `intel_clues: []`, `objective_index` (-1 = non-objective, ≥0 = index into `stage.objectives[]`).
- Types: `TYPE_COMBAT`, `TYPE_NPC`, `TYPE_LOOT`, `TYPE_MONEY`. `SITUATION_TYPE_POOL` weighted array (combat×3, npc×2, loot×2, money×1). **V2-STAGE-002:** objective situations inherit type from the matching objective (combat/shrine/recover/protect/endure/pursue). **V2-STAGE-004:** four additional non-objective types appended at indices 8–11 (append-only, no reorder): `TYPE_OMEN`, `TYPE_OBSTACLE`, `TYPE_RITUAL`, `TYPE_STRUCTURE`. All added to `VALID_TYPES`, `SITUATION_TYPE_POOL`, and `TYPE_DESCRIPTIONS`.
- `validate(sit) → bool` checks `REQUIRED_FIELDS`. V2-STAGE-003 `role` field deferred (comment stub).

`StageExploreModel` (`core/realms/StageExploreModel.gd`) — pure data factory.
- `make(width, height, situations) → Dict` — produces one explore_map dict (attached to `stages[i]["explore_map"]`).
- `make_default() → Dict` — safe empty defaults for SaveService repair (`locked: false`).
- Constants: `MIN_WIDTH = 30`, `MIN_HEIGHT = 30`, `STATE_EXPLORING`, `STATE_ESCAPED`, `STATE_COMPLETE`.
- `validate(map) → bool` checks `REQUIRED_FIELDS`.

`FlowStageExploreState` (`core/state/flow/states/venture/FlowStageExploreState.gd`) — flow state `flow.stage_explore`.
- `enter(ctx, t)` → locks map on first entry (`locked=true`, `save_request=true`), resets session state, builds snapshot. Re-entry from combat preserves `party_pos` and `turn_count` (lock already true).
- `static build_snapshot(flow_ctx, t) → Dictionary` — projects explore_map data; hidden situations shown as `type: "hidden"`, `is_objective: false` (never leaked while hidden). Includes `situation_pending` + `objectives[]` + `objectives_remaining` + `party_calling_actions` + `party_requesting_return`.
- Action slots: `cta.advance_turn` (disabled when not `STATE_EXPLORING` or pending), `cta.return_home` (always present), `nav.back` (disabled while exploring), `cta.engage_situation` + `cta.ignore_situation` (both when pending), `cta.proceed_to_stage_map` (when all required objectives complete + no pending), calling-bonus slots (`cta.calling_reveal_adjacent`, `cta.calling_fortify_position`, `cta.calling_inspire_push`, `cta.cautious_advance` when applicable).
- **V2-STAGE-002 completion gate:** `cta.proceed_to_stage_map` absent until `objectives_remaining == 0`. Stage advance flows through `flow.complete_stage`.

**Explore map size rules:**
- Each stage gets a random asymmetric size; width and height picked independently.
- Minimum 30 tiles per dimension. Driven by per-realm config keys in `realms.json`: `map_width_min/max`, `map_height_min/max`.
- `_MAP_SIZE_STAGE_BUMP = 2` — each subsequent stage in same realm gets +2 per min/max dimension.
- Earlier realms use smaller ranges (realm 1: 30–45 × 30–40); later realms larger (realm 2: 50–70 × 45–65).

**Dispatch actions:**
- `stage.advance_turn` — moves party toward nearest unresolved situation (directive-guided; Seek Signs prioritises objectives). `_find_target_situation` skips resolved situations **and** situations at Chebyshev distance = 0 (party already parked there after a Pass). Runs reveal check (roll > 50 base, > 35 Seek Signs → `revealed=true`; writes `intel_clues` + `intel_quality`). Parks party with `pending_situation_id` set; player confirms via popup.
- `stage.engage_situation` — sets `active_encounter_objective_index` on FlowContext, marks situation resolved/revealed, writes firsthand intel; routes by type: combat/shrine → `flow.encounter`; npc/loot/money → config-driven emotion effect (`balance.json data.stages.situation_emotion_effects`) + overlay stub; recover/protect/endure/pursue → routes through `SituationResolutionService.route()` to real combat (V2-STAGE-004). For combat/shrine, resolved state is held until victory confirmed in `_handle_complete_stage`.
- `stage.ignore_situation` — V2-STAGE-002: dismisses engagement popup without resolving. Clears `pending_situation_id`; intel preserved. Party stays parked; next `advance_turn` skips this position (distance = 0 guard) and moves to a genuinely new location.
- `stage.return_home` — escape check (roll > threshold = success → `flow.resolve` scout return; fail → `data.return_home_result` {success:false, message}). Player-initiated anytime, or party-requested when avg fear > `party_return_fear_threshold` (snapshot: `party_requesting_return: true`).
- `stage.calling_action` — V2-STAGE-002: bonus explore action for calling-qualified parties (ranger → `reveal_adjacent`, okofor → `fortify_position`, aduro → `inspire_push`; fear-gated → `cautious_advance`). V2-STAGE-003/004 will wire resolution logic.
- `stage.consult_echoes` — V2-STAGE-003: `{ echo_ids: Array }` — dispatched once per conversation turn (party > 3); selects up to 3 echoes to hear. Generates per-echo responses via `ConversationService`; stores in `explore_map.contact_responses`. Tracks ignored bids in `contact.ignored_bid_counts`.
- `stage.speak_response` — V2-STAGE-003: `{ echo_id: String }` — player picks which consulted echo speaks. Applies NPC reaction (fear/morale delta), social effects (consulted morale +3, speaker morale +5, not-consulted −1, bond deltas for rivals/friends), storyweight partial step on score ≥ threshold. Advances `turn_current`; resolves outcome when `turn_current >= turn_count`.
- `stage.disengage_contact` — V2-STAGE-003: no payload. Player exits mid-conversation; marks situation resolved with no outcome, clears `pending_contact` and `contact_responses`. Stage exploration continues normally.
- `stage.resolve_situation_choice` — V2-STAGE-004: `{ situation_id, choice_id }`. Resolves an obstacle or structure situation via the selected choice branch (fear/morale/turn deltas from config). Routes to `situation_result` resolve overlay.

**SituationResolutionService** (`core/realms/SituationResolutionService.gd`) — V2-STAGE-004. Pure-static `RefCounted`.
- `route(sit_type, is_objective) → "async" | "in_explore"` — `"async"` for combat/shrine/recover/protect/endure/pursue (→ ENCOUNTER); `"in_explore"` for all others (single-outcome or choice).
- `resolve_in_explore(sit, stages_cfg, rng) → { panel_kind, result_text, fear_delta, morale_delta, ase_delta, loot_results, choices }` — RNG injected; result-text index deterministic from situation seed. Reads `data.stages.situation_resolution` + `situation_emotion_effects`.
- `resolve_choice(sit, choice_id, stages_cfg, rng) → { result_text, fear_delta, morale_delta, turn_cost }` — choice-branch resolver for obstacle/structure types.
- New RNG namespace: `stage.resolution.<sit_id>` — append-only, no existing draw paths reordered.
- Old `_stub_situation_result` + mutate-then-undo blocks deleted. NPC-with-contact path extracted to `_start_contact_conversation`.

**Config keys added (V2-STAGE-004)** (`balance.json → data.stages`):
- `situation_emotion_effects`: omen/obstacle/ritual/structure entries added.
- `situation_resolution`: per-type block with `panel_kind`, `result_text[]`, `money.ase_min/max`, `loot.kinds[]`, obstacle/structure `choices[]` each with `id`, `label`, `fear_delta`, `morale_delta`, `turn_cost`.

**Pending situation flow (added post-foundation):**
After `advance_turn`, party is at situation but does not engage automatically. `explore_map["pending_situation_id"]` is set. Snapshot includes `data.situation_pending` `{ situation_id, revealed, type, is_objective, intel_clues, intel_quality, enemy_estimate }` and `actions["cta.engage_situation"]`. UI shows engagement popup; player presses Enter → `stage.engage_situation` dispatched. `enemy_estimate` is non-empty only for revealed combat situations (precise: figure count from seed; rough: generic language).

**Invariants:**
- `stages[i].objectives` array is unchanged (explore_map is additive only).
- Existing `RealmGenerator` RNG draw paths NOT reordered — explore seed path (`"stage.N.explore.*"`) appended after all existing draws.
- All situations start `revealed: false`, `resolved: false`, `intel_clues: []`.
- `revealed` and `resolved` persist across session entries — `_reset_session_state` carries them forward via `sit.duplicate(true)`.
- `intel_clues` (Array[String]) and `intel_quality` (`"precise"` | `"rough"`) are written at reveal time (scout roll) or on direct engagement. Never cleared on session reset.
- `objectives_found` is recomputed on every session entry from `is_objective=true AND resolved=true` — never stored stale.
- `stage_context.intel` dict is reserved for future cross-stage intel aggregation (V2-INTEL-101+). Not used in V2-INTEL-001.
- `map_to_local(Vector2i)` is the grid-to-screen conversion (same as `CombatBoardScreen`).

**Screen summary entry:**
| StageExploreScreen | `flow.stage` (preview) | stage_name, objective_count, objectives[] ({obj_index, obj_type, obj_description, reveal_hint, required, completed}), directive, map_width, map_height, map_entry_pos, map_situations[] ({pos, revealed, resolved, type}) | cta.start, nav.back |
| StageExploreScreen | `flow.stage_explore` | map_width, map_height, party_pos, turn_count, party_state, objectives_found, objectives_total, **objectives[]** ({type, label, reveal_hint, completed, required}), **objectives_remaining**, situations[] ({id, pos, revealed, resolved, type, is_objective}), party_preview (each with **`emotional_status`** — P5, and **`id`** — V2-DIRECTIVE-002 B+C: internal, the UI matches the stop glyph to a card with it, never shows it; plus **`benched: true`** on the row of an Echo abandoned on this path (V2-BOND-004 C8, D-36; from `explore_map.benched_echo_ids`; the key is absent on every other row; the bench ends with the path, so `flow.stage` and `flow.stage_map` rows never carry it)), and, **only when non-empty**, **`bond_tags`** ({friend, rival}, each key only for a count above 0: shown partners whose `bond_type` is friend (strength >= friend_min) or rival (strength <= rival_max), counted by `BondService.side_counts`; a middle bond (Wary, Indifferent, Familiar) counts as neither; V2-BOND-004 D-58, D-99); `party_preview[].bond_levels` ([{tier_name, count}] from `BondService.level_counts`, present with `bond_tags`; the UI types no bond word, D-156); in `data.bond_interrupt`, `bonds` (the stopped Echo's `bonds` rows to party members, no tier-0 tie, strongest first by absolute strength, equal strength in party order; `BondService.strongest_first`) and **`bonds`** (rows from `BondService.entries_for` over `shown_partners`, the party screen call: {echo_id, name, tier, tier_name, strength, bond_type} in tier order, plus `left_behind: true` only on a pair with the `left_behind` mark; the UI shows both on the Echo popover and card tags and never reads the save; built once per snapshot; no row appears for a party with no bonds), **party_calling_actions[]**, **party_requesting_return**, **directive** ({id, label} — P5 composite for UI display; individual directive-derived fields like `step_budget` unchanged), **travel_bark** ({actor_name, line} or {} — P5 transient echo journey bark, present only on advance turns where the party moved), **travel_snippet** (String — P5 transient Anansi ghost text, "" when no event fired), **card_barks** (Array of {echo_id, line} — lines SPOKEN BY one Echo, drawn above that Echo's card with no name; the key is ABSENT when empty; saved as `explore_map.card_barks`, max `data.stages.card_barks.max` entries (default 3), written only by `StageBarks.set_card_barks`; cleared by the next accepted Advance, kept by a refused one (`bond_pending`), kept on re-entry, dropped on return home; the UI may hide one bubble locally; no action), **tending** (`true`, only while `explore_map.bond_tending_advances` > 0, so the next Advance is the tending one (V2-BOND-004 D-43, D-94); the key is ABSENT otherwise; read only, no action, no player words), **stop** (V2-DIRECTIVE-002 B+C: {kind, col, row, echo_id} of the last Advance; `kind` is one of `arrived_at`, `capacity_spent`, `interrupted`, `spotted_ahead`, `paused_to_read`, `no_route`, or "" before any Advance; `echo_id` is "" when no Echo is named; saved as `explore_map.last_stop`), **travel_why** ({cause, purpose_family, route_character, stop_kind, echo_reason_class, named_echo_name}; slot values only, from `StageStopPolicy.sanitise_why`; no id and no number; saved), **effective_steps** (int, steps the last Advance could use after readiness; defaults to `step_budget`; saved as `last_effective_steps`), **commitment_depth** (int 0..`step_budget`, steps the party would commit to; the step row crosses out the rest; saved as `last_commitment_depth`), **presentation** (the `data.stages.presentation` timing block), **carry_home_preview** ({ase, ekwan, overcome, total, nothing_new, **gathered** ({ase, ekwan, rows, has_fight_rows, has_found_rows}; from the same `settle_plan` the leave uses, so it equals the top-level `ase` and `ekwan`)}; the gathered, unsettled amount a return home would put to the roll; no odds, no share; V2-ECONOMY-004 6.1 and 7.C), **return_confirm_requested** (true only after a second-standoff `to_sanctum` request; the key is absent otherwise; the UI opens the return confirmation once), and `step_budget` (the Directive baseline; the step row shows it as diamonds). The `leg_start_length` save field is reserved for the C1 detour rule (D-48); nothing writes it. All wording for the stop mark and the why card lives in `data/ui/stage_why_text.json`, read directly by `ui/components/StageWhyText.gd`, not through the snapshot. The UI opens the why card itself: no new action type, [situation_pending ({situation_id, revealed, type, is_objective, intel_clues, **choices[]** ({id, label} — P5, obstacle/structure only, empty for all other types), intel_quality, enemy_estimate})], [situation_overlay], [return_home_result], **[contact_pending]** ({role, role_label, name, virtue_primary, disposition, fear, morale, turn_current, turn_count, state}), **[contact_responses]** ([{echo_id, echo_name, calling, response_text, resonance_score, emotional_readiness, stat_texture, is_calling_aligned, bid_type}]), **[contact_echo_bids]** ([{echo_id, echo_name, bid_type, bid_label}]), [contact_result] ({role, outcome, outcome_text}) | cta.advance_turn, cta.return_home, nav.back, [cta.engage_situation], [cta.ignore_situation], **[cta.resolve_situation_choice.{choice_id}]** (P5 — obstacle/structure choice CTAs → `stage.resolve_situation_choice`; >2 choices warned + dropped), [cta.proceed_to_stage_map], [calling-bonus slots], **[cta.disengage_contact]**, **[cta.speak_response.{echo_id}]**, **[cta.consult_echoes]** |

**V2-STAGE-002 UI additions (`StageExploreScreen.gd` + `.tscn`):**
- Travel animation: board tweens to new party position (`_TRAVEL_DURATION = 0.5 s`, SINE ease). `SituationLayer` position mirrors `_board.position` in `_process()` so markers travel with the board.
- `SituationMarkerDraw.gd` — custom `Node2D` that draws typed shapes per situation: combat = square, shrine = triangle, loot/money = diamond, other = circle. Hidden = grey circle+?. Resolved objective = gold shape+✓. Revealed objective = blue shape + gold ring (+3.5 px arc).
- Engagement popup header: "Objective" (Akan Gold) vs "Encounter" (white) based on `is_objective`.
- "Pass" button (`IgnoreButton`) in the popup → dispatches `stage.ignore_situation`.
- "Stage Complete" button (`StageCompleteButton`) in action bar → shown when `cta.proceed_to_stage_map` present → dispatches `flow.complete_stage`.

**V2-STAGE-004 Phase 5 UI additions (`StageExploreScreen.gd` + `.tscn` + new venture components):**
- `StepProgressBar.gd` (new) — kente-segment bar; segments = the ACTUAL steps taken this advance, depleting per tile with the travel tween; at rest shows the full budget; "Steps x/y" readout where y = active directive's `step_budget` (data-driven).
- `DirectiveBadge.gd` (new) — glyph + label + tint, dict-driven: Mist Blue scout / Akan Gold seek.
- `GhostFootprintLayer.gd` (new) — fading trail on traveled cells; board-parented so it tracks board pan/zoom.
- TravelSnippetLabel — Anansi ghost text (cream + dark outline, ~17.5:1); driven by `data.travel_snippet`. The bond change line is a `PathNotice` in the Sanctum notice look, never this label (D-169).
- Travel echo barks via an instanced BarkPopupLayer above the party token; driven by `data.travel_bark`. UI de-dupes replay via a last-played gate (the transient fields persist in the saved `explore_map`).
- Reveal scale-pop on situation markers; 200ms transition flash into combat-track engagements.

**Responsive exploration composition:** Explore mode uses a capped Living Tree HUD
card for Turn / Objectives / Party State with the directive badge on the same top
row. The cluster is informational and ignores input. The spatial field begins below
that row; Step budget and action controls occupy a separate bottom region above the
EchoBar exclusion. Stage preview hides the explore HUD and refits its authored
briefing plus map to the safe body. Live profile changes preserve the explored
world point and player zoom rather than resetting the camera.

**RealmShell routing:** Both `flow.stage` AND `flow.stage_explore` → `StageExploreScreen.tscn`. Shell scene-reuse logic ensures the same instance persists across the preview→explore transition; the zoom tween plays on the actual board.

**Board tile sizes and camera edge:** Sanctum tiles are 72x36 (`ui/sanctum/SanctumSpatialRenderer.tscn`). Combat and Stage tiles are 128x64. The shared camera can reach the content edge on any axis (`BoardCameraController.configure_bounds`, pad 0 by default).

**Stage board camera (Story 3, decisions.md #100-#103):** the board, fog, situation markers and party token sit in `WorldLayer/BoardRoot` (a `CanvasLayer` with `follow_viewport_enabled`). In explore the shared `BoardCameraController` shows them with Combat's numbers (min zoom by the board-fit formula, default 1.3, max 2.2, same Z levels, `manual_resume_delay` 3.0, `wheel_surface` the screen root, `space_drag_pan` false) and the shared `BoardPointerTracker` (`_pointer`). The camera is off in `flow.stage`: preview fits and fades `BoardRoot` itself. Tap targets are the party and revealed situations (the party wins a shared cell); tap empty board for FREE; `select_board_target("")` and `("party")` both mean the party, which is what every echo card sends. An Advance locks the party and the lock stays after the walk; the travel tween only sequences the token, ghosts and step diamonds, and never writes the camera. A lock follows the drawn token every frame (decisions.md #105, which replaced the per-cell target). A new Stage instance (after every combat) starts FREE at the default zoom, centred on the party.

---

### Deferred
- Full art: StageExploreScreen preview/explore states, StageMapScreen (scaffolds built; deferred to UI-006+)
- HP progress bar in RealmShell EchoBar (text label is current; bar deferred to UX pass)
- Sanctum bark spatial popup above echo tokens: deferred to V2-SANCTUM-005 (Phase D Alive Layer). Data pipeline (`_sanctum_bark` dict on echo save entries + `roster_preview.sanctum_bark`) is fully built by V2-VOICE-001. Text display in SanctumScreen roster cards ships in VOICE-001. Spatial positioning requires per-echo node identity which doesn't exist until SANCTUM-005.
- Multiple save slots (one slot is the current contract)
- Sanctuary upgrades affecting trait rolls (`generation_context` reserved for future modifiers)

---

## Item Containers, Item Text and One-Shot Snapshot Fields (V2-ITEM-001a)

No earlier section covers these four conventions, so they sit here. Story record: `docs/stories/v2-item-001/`.

### Player-facing item text (ANSWERS #89, decisions D-49, D-51)
- All item text lives in one file: `ui/components/ItemUiText.gd`. A scene (`.tscn`) holds no item words. A screen shows no item text of its own.
- Jeff approves every player-facing line. An agent proposes wording and stops. Text marked `PLACEHOLDER` still shows in the game and then reads as final, so do not ship it.
- Each approved line ends with the marker `# APPROVED (Jeff <date>)`. Today the date is `2026-11-08`.
- The fixture `tests/fixtures/ItemUiApprovedCopy.json` holds the approved text. The test `inventory_ui/approved_copy_matches_the_fixture_word_for_word` compares every constant and every built line with the fixture. It fails when a line changes without a new approval, when a constant has no fixture key, and when a fixture key has no constant. A second test fails when a line has neither marker.
- To change a line: get Jeff's new approval, change the string, change the fixture, change the date in the marker.
- No id is ever shown as text. A row shows `name` from the item definition, or the kind word.

### Slot model of the item containers
| Rule | Detail |
|---|---|
| Containers | The Sanctum inventory (`inventory.items`, `inventory.stacks`; size `data.inventory.unique_cap`) and the party pack (`inventory.pack`, `inventory.pack_stacks`; size `pack_capacity`). |
| Slot | Each entry has a saved integer `slot` inside its container. A piece and a stack each fill one slot. No two entries of one container share a slot. A slot is a whole number from 0 and below the container size. |
| Placement | An intake or a move takes the first free slot of the container. A caller may give a target slot (`to_slot`); it is used if free. |
| No swap | A move onto an occupied slot is refused with `slot_taken`. There is no swap. The player reorders by moving an entry into an empty slot. |
| Merge | A stack dropped on a stack of the same type merges up to the stack limit. The rest stays in the source slot. An emptied source is removed. A merge needs no free slot. |
| Reads | A read never repairs an entry. `InventoryService.validate` lists problems. A stored slot at or above the size is kept; the UI draws `max(size, highest slot + 1)` slots. |
| Owners | `InventoryService` (containers), `InventoryRules` (which screen allows which action; the `data.inventory` builder), `InventoryController` (actions). |

### One-shot snapshot field pattern
Use this pattern when a snapshot must show a fact once and the fact must not be saved. Reference case: `data.inventory.refused`.
1. Keep the fact in a volatile `FlowContext` field. Here: `FlowContext.pending_inventory_refusal` `{ action, reason }`. FlowContext is not in the save.
2. The controller sets the field when it refuses an action (`InventoryController._deny`). It changes nothing else and requests no save.
3. The snapshot builder adds the key only while the field is set (`InventoryRules.projection` adds `data.inventory.refused`).
4. `FlowRuntime.dispatch` spends the field after the snapshot is published. The caller gets a copy that carries the key. `last_snapshot` loses it. The next snapshot has no key.
5. A test proves three things: the key is in exactly one snapshot, it is never in the save, and it is gone after a reload (`inventory_paths/a_refusal_key_is_in_the_next_snapshot_only`, `.../the_refusal_key_is_never_saved_and_does_not_survive_a_reload`).
`FlowContext.pending_return_confirm` is an earlier case of the same pattern.

### Panels are UI-local state, not flow states
- The Storehouse panel, the Travel pack panel and the destroy modal add no flow state, no snapshot type and no `snapshot.actions` slot (decisions D-33, D-35; AGENTS.md, Shell Routing).
- The panels read `data.inventory` from the snapshot of the current screen. Each panel opens alone. No panel starts open. The open or closed state lives in the panel and the shell, and is not saved.
- The party pack button and the path HUD button emit `ui.toggle_pack_panel`. The shell intercepts it and never forwards it to `FlowRuntime`.
- A move or a discard is a per-row action: `inventory.move.apply` and `inventory.discard.apply`. The panel emits it and `AppRoot` dispatches it. Neither is in `snapshot.actions`.
- The shared scene `ui/components/InventoryPanels.tscn` serves both `SanctumShell` and `RealmShell`.

### Recipe price records (`core/economy/RecipeCostService.gd`)
- A recipe is the price of making or upgrading one item. It lives in `data.inventory.recipes` (empty in shipping; read with `ConfigService.get_recipes_cfg`, which returns `{}` when the block is missing). An item definition holds no price: the old reserved definition `cost` was removed, and no code reads a `cost` on a definition.
- Shape: `recipes[<output type_id>][<grade key>]["make" | "upgrade"] = { "inputs": [ { "type_id": String, "count": int >= 1 } ], "cost": { "ekwan": int, "ase": int } }`. The grade key is a grade of `data.inventory.grades`, or the key `ungraded`. A price is flat across realms and has no gate field (Part B).
- Lookup: `RecipeCostService.cost_of(inv_cfg, output_type, grade_key, route)` returns `{ reason_key, cost }`. `cost` is `{ ekwan, ase }` when the key is `ok`, else `{}`. A missing grade is never free and never read from another grade.
- Reason keys: `ok`, `short_ase`, `short_ekwan`, `short_both`, `unknown_recipe`, `bad_cost`. `cost_of` returns only `ok`, `unknown_recipe` or `bad_cost`; the `short_*` keys come from `RecipeCostService.afford(cost, ase_balance, ekwan_balance)` and `EconomyService.pay_cost`. The key `short_items` is reserved for V2-ECONOMY-003 and does not exist in code.
- Check order in `cost_of`: (1) a route that is not `make` or `upgrade`, or no record: `unknown_recipe`. (2) Any "unknown" problem: `unknown_recipe`. These are: the output type has no definition, the output is a relic, the grade key is not on the ladder, the key `ungraded` on a type whose definition grade is not `""`, an input type with no definition. (3) Any "bad" problem: `bad_cost`. These are: the record is not a Dictionary, `cost` is not exactly `{ ekwan, ase }` in whole numbers of 0 or more, `inputs` is not an Array, an input is not `{ type_id: String, count: 1 or more }`, a duplicate input type, an upgrade with no gear or relic input. Step 2 wins over step 3.
- Whole-number rule: JSON gives floats, so `10.0` reads as `10`; `10.5`, a negative number, a string and a float above 2^53 are refused (`bad_cost`).
- Rules: a relic cannot be made or upgraded (a relic may be an input). An upgrade needs a gear or relic input, listed as an ordinary input. The key `ungraded` is only for an output type whose definition grade is `""`; the validator does not check the opposite (a ladder key on a type with no grade is accepted). Inputs are never a price: an item is not a currency, and the pack rows keep 0 Ase and 0 Ekwan.
- `RecipeCostService.validate(inv_cfg)` returns every problem of the block as text; empty means valid, and a missing or empty block is valid. A recipe with price 0 and 0 is valid in core; the shipping data test (`recipe_cost`) fails a both-zero recipe in `data/balance.json`.
- Nothing calls these in play yet. V2-ECONOMY-003 builds crafting on them (held-item check, item consumption, screen, text). Placeholder recipes exist in `tests/fixtures/recipe_placeholders.json` only and never ship.
- Debug action `debug.recipe.run` (owner `DebugController.handle_recipe_run`; payload `{ op: "check" | "pay", type_id, grade, route }`, route default `make`): F1 console `recipe check|pay <type_id> <grade|ungraded> [make|upgrade]`, debug builds only. It builds a copy of the config from the fixtures and the grades `g1` and `g2`, prices the recipe and, for `pay`, pays through `EconomyService.pay_cost` with reason `craft.<route>.<type_id>`. `check` changes nothing and requests no save. `pay` requests one save only when the payment happened. The gate for the console is in `ui/AppRoot.gd`; the core action itself has no build check.

### Thread rope lane (V2-WEAVE-003, D-53)
- One rope at the right edge on the green background of both Sanctum and Weave. The rope centre is the same x on both: `viewport width - ThreadRopeTuning.edge_lane_width(h) / 2` (the Weave lane). Cards on both screens end left of that lane. The Weave lane also holds the name tag room; the tag sits on the background, never in a card.
- Weave: `ThreadLane` (a `ScrollContainer`, full height, no scrollbar) holds the string. The pin top is `weave_pin_top(h)` below the screen top (5.6 percent, floor 24, cap 64). The rope runs past the bottom and scrolls out of the top; the Echo card does not scroll. Weave bead 16 percent of height (floor 56, cap 160); Sanctum bead 8 percent. There is no compact Weave size.
- Zoom: one path. `ThreadZoom` grows the Sanctum string about its pin and moves the pin to the Weave pin; the rope x never changes. The Sanctum string shows every loose ball during the zoom (`ThreadString.show_all_loose`) so its nodes equal the Weave string; the extra balls and the tassel fade in (`zoom_reveal_share`). All values are in `thread_rope_tuning.tres`.

### Zoom cards (V2-WEAVE-003, D-54)
- During the zoom the Sanctum cards (`SanctumScreen.zoom_fade_cards()`) fade out over `zoom_sanctum_fade_share` (0.33) of the eased progress and the Weave overlay fades in over the last `zoom_weave_fade_share` (0.33); the shares must not overlap, so no Sanctum card or panel and Weave card are both above alpha `zoom_ghost_alpha` (0.05). The fade list is built at call time and holds the three cards plus every visible direct child of the screen and of `LayoutRoot` (Institutions overlay, detail panel, assign picker, effect detail, companion invite and so on), except the rope, its containers and the Ase card. Each faded node returns to the alpha it had before the zoom. `ThreadZoom._capture` records the Sanctum string base offsets BEFORE `show_all_loose(true)`, so Back gives the Sanctum rope its own size. The Ase card (`zoom_slide_card()`) slides out of the top over the whole zoom (distance = its bottom edge y) and Back reverses it. Reduced motion has no slide. `ThreadZoom._end()` restores the Ase card position and all alphas on every exit path.

### Thread moments (D-55)
- Presentation only: the moment memory has no save field and no core change; it reads the D-37 seen count (`sanctum.thread_events_seen`, `thread_unseen_events`). `ThreadMomentMemory` (RefCounted) holds the last displayed held keys, loose keys, cap, the high `arrived_seq` and the played event keys; only `observe(snapshot)` changes it. `ThreadMomentPlan.plan(memory, snapshot)` is pure: promotion, cap growth, arrival and woven removal come from the difference; unravel and forgiveness come from `thread_unseen_events`. The same data gives an empty plan. A missing key at or below the high key means a new campaign: the plan skips every diff moment (promotion, cap, arrival, removal) and the baseline resets; unseen events still play, because the plan builds them before this check. The invariant cannot see a new campaign with the same or fewer Threads: only the campaign id check (below) protects that case.
- `ThreadString.play_moments(plan)` plays events (max `moment_events_max`), one reserve glide, arrivals, then the notice tag. Rows glide by key from the old rest layout to the new one with the `RopeSim` offset on top. Reduced motion: a 120 ms nudge, then the final state. All times are tuning keys in group "Moments".
- The tag (`set_notice`, `notice_dismissed(kind)`) stays until tapped. A tap on the strip sends `notice_dismissed` before `action_requested`. Suite `thread_moments`.
- Wiring (S8 B1): `SanctumShell` owns one `ThreadMomentMemory` and is its only observer. For each displayed Sanctum snapshot: plan, string shows it, `play_moments`, `observe`. Guards: zoom idle, no blocking modal, string visible, `can_play_moments()`. A blocked plan waits and starts at the zoom end or modal close. `finish_moments()` runs before a zoom, a modal and a layout change. `notice_dismissed` dispatches `sanctum.thread.events_seen` (before the zoom request when the tap was on the string). A new Sanctum screen with unseen events shows the tag again. `AppRoot._render_snapshot` calls `SanctumShell.note_campaign(AppRoot.campaign_id_of(runtime.get_save_data()))` before each Sanctum-family snapshot (id = `campaign.seed_root` + `meta.created_at_unix`). The memory, the waiting plan and the tag reset only when the id changes (New Game). The menu then Continue of the same campaign is NOT a restart: no replay, no reset. There is no in-session Load (one slot, loaded at boot). A new Sanctum screen queues its settle with the settle count and drops it when a newer snapshot settled first.
- Stage B2: the tag keeps `moment_tag_min_gap` (floor 8, share 0.011, cap 16) below every card in `ThreadString.tag_avoid` and moves down only. Realm Select: `SanctumShell` plays `ThreadResultBlock.play_arrival` once for result beads above `arrival_high_seq`, then `ThreadMomentMemory.announce`; the Sanctum plan skips announced keys. The high-water mark is not raised by `announce`. No rope, no shiver. Reduced motion: final state at once. `thread moment arrival` plays on the Realm Select block when it is on screen.

### Keeper intro Thread and approved Thread copy (V2-WEAVE-003, D-41d, S12)
- Keeper intro (`KeeperIntroScreen`): the First Thread hangs on its own rope in `ThreadLane` at the right edge, steps `thread_returns` and `first_weaving`. It is one `ThreadString` in mode `weave`, one held Thread, marked selected, with the same name tag as the Weave screen. It is not in a card. An unknown virtue draws no bead (cap 0).
- Name text: `ThreadString.name_text(entry)` is the one function for the tag on the Weave screen, the Keeper intro and the bead hover text. It returns `ThreadUiText.tag(virtue, tier)`.
- Approved copy: `ThreadUiText` (`ui/components/thread/ThreadUiText.gd`) holds every approved Thread line. Each carries an `APPROVED (Jeff 2026-12-05)` marker. Record: `docs/stories/v2-weave-003/copy.md`. Fixture `tests/fixtures/ThreadUiApprovedCopy.json`; test `approved_copy` in suite `thread_string_ui` fails when a line changes without a new approval (ANSWERS #89).

### Pickup event (V2-ITEM-001b)
Design: `docs/inventory-and-items-design.md` sections 3.3 to 7 and 11.2. Decisions: `docs/stories/v2-item-001b/decisions.md`. Status: the backend is built (steps C0 to C12). The UI is built for steps U1 to U9; steps U10 to U12 are not built.
- **Snapshot type `flow.pickup`.** It is a snapshot type only. There is no machine state: the machine stays in ENCOUNTER (live) or RESOLVE (after a reload) while the event is open (D-58). The shape is defined in the header of `PickupSnapshotBuilder` (`core/state/flow/states/venture/`). Each `row[]` entry and each `finds[]` entry carries `tile = {col,row}`, a board tile derived by `PickupPlacement` (D-72; never saved); `finds[].cell` stays the index in the record. `data.camera_frame` { floor_zoom, margin_px, tween_seconds } carries the camera tunables from `data.inventory.pickup.camera` (D-73). `data.pointer_look` { path, tables, mote, items, reduced, buttons, timing, reasons, tempo, swap, close } carries the pointer feel values from `data.inventory.pickup.pointer_look` (D-77; presentation only). There is no `data.pointer`. `snapshot.actions` is slot-keyed. Phases: `intro` (`overlay.skip`), `idle` (`cta.continue`, and `cta.swap` when a swap is offered), `swap_pick` (`back`), `swap_preview` (`cta.confirm`, `back`). The event has no `nav.back`.
- **Actions.** Seven player actions, owner `PickupController`: `pickup.skip`, `pickup.select`, `pickup.continue`, `pickup.swap.start`, `pickup.swap.pick`, `pickup.swap.confirm`, `pickup.swap.cancel`. `pickup.select` and `pickup.swap.pick` are per-row actions and are never in `snapshot.actions`. Two debug actions, owner `DebugController`: `debug.pickup.scene.check` and `debug.pickup.scene.apply`. The dispatch guard (`flow_transaction/dispatch_action_count_is_99`) counts 99 labels: 83, then 90 at C8 (seven pickup labels), then 92 at C10 (two debug labels), then 94 at WEAVE-003 step 4b (`debug.thread.grant`, `debug.thread.age`), then 95 at WEAVE-003 step 7 (`sanctum.thread.events_seen`), then 96 at V2-BOND-004 C4 (`stage.bond_interrupt.resolve`), then 98 at V2-BOND-004 D-168 (`debug.bond.set`, `debug.bond.list`), then 99 with `debug.realm.select` (pull request 158). The debug producer is `debug.inventory.produce` with modes `event` and `arm`.
- **State.** The saved record is `stage.pickup` (`phase` is `idle` while open and `done` after Continue; `done` is the durable end mark) and the saved flag `stage.swap_used`. Both are erased at a path end by `InventoryRules.clear_path_marks`. The volatile session is `FlowContext.pickup_session` (never saved; a reload resumes at idle). Debug finds are in `FlowContext.pickup_armed` (never saved).
- **Pending result.** A result held behind an event also has the top-level keys `terrain`, `placement_seed` (a String) and `bounds { w, h }` (D-66). `PendingResultService.capture_or_consume` never consumes a result while the snapshot type is `flow.pickup`.
- **Resolve.** Block 18 `pickup_result` is added when the player presses Continue (`docs/resolve-snapshot-block-spec.md`). A win with no event is unchanged byte for byte.
- **Random numbers.** The finds roll uses `inventory.finds.<stage_id>.<run_count>.<situation_id>`. The chooser draw uses `inventory.pick.<stage_id>.<run_count>.<situation_id>`. The pointer plan draws nothing. Neither stream touches `stage.settle`. The event opens once per situation; the record is the exactly-once stamp.
- **Reaction.** The core stores a reaction class only. The key values are `plus`, `none` and `minus`. The design document wrote "neutral" for `none`; the code key is `none`. No `EmotionService` call applies it yet.
- **Unwired register.** Every part that is built but not wired has a row in `docs/stories/v2-item-001b/follow-ups.md` and, where it has a code site, a comment marker `# UNWIRED (target: <story code or NEW "title">): <what>` in `core/`. Five rows are exempt because they have no code site: row 3 (placement of finds, built differently by D-72), row 8 (use of materials; crafting does not exist), row 11 (cell limit and piles, built by D-72), row 14 (a UX redesign) and row 15 (debug-only code that stays). An exempt row starts its "Marker site" cell with `none` and a reason. The suite `pickup_unwired` (`tests/PickupUnwiredTests.gd`) checks the markers (comment line, valid target, description) and checks every table line, every Target cell and the marker-to-row match in both directions. The word UNWIRED must not appear in any other comment in `core/` or `ui/`.
- **Suites.** `pickup_char`, `finds_rules`, `directive_leave_flag`, `pickup_pick`, `pickup_rules`, `pickup_state`, `pickup_snapshot`, `pickup_actions`, `pickup_flow`, `pickup_debug`, `pickup_probe` (probes P1 to P3, env-gated) and `pickup_unwired`.

### Stage hazards (V2-STAGE-010)
Records: `docs/stories/v2-stage-010/decisions.md` (D-01 to D-127) and `handoff.md`. The key contract, build plan and copy file were deleted at story close; they stay in git history before the cleanup commit. Facts below were checked against the code at HEAD `77cbd388`.
- **Snapshot keys of `flow.stage_explore` (`data`).** Built in `StageExploreSnapshotBuilder.gd` (`:453-460`): `known_hazards` (flat `{type, col, row, triggered}`, no id), `hazard_beats` (`{col, row, type, step_index, mode, echo_id, trapped}`), `hazard_damage` (rows of burn damage), `travel_why` (gains `hazard_note`, `hazard_log`, `known_slowing`, `hazard_log_echo_id`), `camera_shake_cfg`. `party_preview[i]` gains `hp` and `max_hp` (`:245-246`). `situations[i].ambush` (`:82`). A hidden hazard and a hazard id never reach a snapshot.
- **Hazard tokens and damage.** `travel_why.hazard_note` is one of `noticed`, `missed`, `slipped`, `held`, `burned` or `""`. `travel_why.hazard_log` is one of `missed_triggered`, `missed_binding`, `missed_burning`, `noticed_avoided` or `""` (`StageStopPolicy.HAZARD_LOGS`). The builder derives `hazard_log`, `known_slowing` (true when `stop.kind == "held_up"` and `hazard_note == ""`) and `hazard_log_echo_id` after `sanitise_why`. None of the three is in `WHY_SLOTS`, and none is stored. `noticed_avoided` rule: `StageStopPolicy.avoided_beat` (D-107, D-108). `travel_why.stop_kind` and `last_stop.kind` gain `held_up`. `hazard_beats[i].echo_id` is the noticing Echo for a `noticed` beat and `""` for a `missed` beat. The UI uses it for matching only and never shows it. `hazard_beats[i].trapped` is true only on the missed beat of a trap that fired as an ambush.
- **Burn damage lasts** (V2-PROG-017; it replaced `explore_map.stage_damage`). Burning takes 5 percent of max health per party Echo per Advance, rounded up, at least 1, and leaves at least 1 (D-47, D-48, D-57). `StageHazardService` writes it to the roster Echo through `HealthService.lose`. Echoes who are Out do not burn. The snapshot carries `hazard_damage` rows, and `party_preview[i].hp` is the stored health. See "Lasting Echo health".
- **Hazard action guard.** `snapshot.actions` stays slot-keyed; the action count stays 95 (96 since V2-BOND-004 C4 added `stage.bond_interrupt.resolve`, 98 since the two debug bond actions, 99 since `debug.realm.select`, pull request 158). The stage overview snapshot must not leak hidden hazards (`hazard_guard/no_leak_*`).
- **`data.camera_shake_cfg`** exists on `flow.stage_explore` only. It is a copy of `data.ui.camera_shake` (`ConfigService.get_camera_shake_cfg`, `ConfigService.gd:207`); `{}` when the block is absent. `ConfigValidator.validate_camera_shake` (`ConfigValidator.gd:79`) checks five numbers above 0 at load. The screen passes it to `BoardCameraController.shake_cfg` (`StageExploreScreen.gd:386-388`).
- **Stop kind.** `StageStopPolicy.KINDS` has seven values (`StageStopPolicy.gd:8`). The seventh is `held_up`, with cause `terrain` for a hazard. There is no kind named `hazard`.
- **Config.** `data.stages.hazards` in `data/balance.json` (read by `ConfigService.get_stage_hazards_cfg`, `ConfigService.gd:218`). Sub-blocks: `counts`, `type_weights`, `type_weights_by_virtue`, `placement`, `retry`, `conceal`, `look`, `stamp`, `trap`, `bridge_exposure`, `stop`, `binding_ends_advance`, `burning_ends_advance`, `effects`. D-127 set B: `placement.patch_size_weights` `{1: 85, 2: 10, 3: 4, 4: 1}` and `placement.depth_band_weights` `{near: 30, mid: 40, deep: 30}`. A change affects new realms only. `data.ui.camera_shake` holds `amplitude_share`, `amplitude_floor_px`, `amplitude_cap_px`, `jitter_amplitude_share`, `jitter_angle_degrees`. Presentation timings and `hazard_shake_*` keys are in `data.stages.presentation`.
- **Seed streams** (all new, appended; no existing stream moved). Placement (`StageHazardPlacement.gd:20`): `stage.N.explore.hazard.count`, `.cut`, `.cut.1`, `.I.type`, `.I.patch`, `.I.band.A`, `.I.grow.S`, `.I.pick`, `.I.retry.A`, `.I.trap`. Perception (`StageHazardPerception.gd:8-9`): `stage.N.explore.hazard.I.look.D`, `.I.stealth`. Service (`StageHazardService.gd`, search `slip` and `ambush`): `stage.N.explore.hazard.I.slip.T`, `.I.ambush.T`. Retired, never reuse: `.zone`, `.pair`.
- **Save keys** in `explore_map` (no bridge, ANSWERS #88): `hidden_hazards`, `known_hazards`, `hazard_beats`, `stop_events_seen`. `StageHazardService` is the only reader that uses the cells of `hidden_hazards` (`StageHazardService.gd:79`, `:202`, `:282`). `_reset_session_state` only copies the key (`FlowStageExploreState.gd:122-126`, inside the map rebuild that starts at `:99`). `carry_journey` (`:174`) does not carry hazard keys.
- **Fingerprint.** `snapshot_fingerprint/stage_explore` moved once for the whole story; attribution chain in `docs/stories/v2-stage-010/handoff.md`.
- **UI.** Shared files are in `ui/shared/`. `BoardTileSet.tres` holds the floor weights and `no_repeat_neighbour` as tile data (D-81). `BoardHazardTiles.gd` holds atlas coordinates. `BoardHazardCue.gd` holds pure timing. `ImpactShake.gd` holds pure shake maths. `BoardCamera.gd` offers `shake(motion, key, strength, direction)`, `cancel_shake` and `is_shaking`. It moves only `offset`. It does not shake in reduced motion.
- **Debug.** The temporary `debug.hazard.*` commands are removed. Do not document or call them.
- **Suites.** `hazard_char`, `hazard_place`, `hazard_geom`, `hazard_exposure`, `hazard_reveal`, `hazard_stop`, `hazard_effects`, `hazard_snap`, `hazard_combat`, `hazard_guard`, `hazard_tiles`, `hazard_ui`, `hazard_cue`, `hazard_feel`, `board_tileset`, `board_camera.shake` (verify with `scripts/check-shard-map.sh`).

### Bond stop on the path (V2-BOND-004)
Records: `docs/stories/v2-bond-004/decisions.md`. Core: `core/realms/StageBondInterrupt.gd`, `VentureController.handle_bond_interrupt_resolve`, `StageExploreSnapshotBuilder.gd`. `data.stages.bond_interrupt.enabled` is `true` in `data/balance.json` (D5). With `false`, no new stop fires.

**Start and end** (`StageBondInterrupt.after_walk`, once per Advance, after the walk and the arrival check).
- Distress: fear at the refusal level, or low health after a loss on this path: at or below `BondService.health_line` always, between it and `sanctum.health.low_share` by one seeded roll per Echo per path (V2-PROG-017 D-15). The party needs two or more Echoes. A fear stop needs a friend in the party, or the last Echo that is not Out (D-176). A low-health stop needs no friend (V2-PROG-017 D-18).
- One stop per Echo: `"party:<echo_id>"` in `explore_map.stop_events_seen`. Overrides are counted there as `"override:<echo_id>"`. A return home and a Sanctum entry erase both (D-82).
- Cooldown: the answer sets `bond_interrupt_cooldown` to `cooldown_advances`. Only walking Advances count down. The Advance that ends the cooldown fires no stop.
- A popup from the same Advance waits in `deferred_situation_id`. It comes back after the answer if its situation is not resolved.
- Re-entry (`drop_stale_stop`): if the stopped Echo left the party, the stop is dropped, with no cost and no cooldown. The held popup comes back.

**Action `stage.bond_interrupt.resolve`** `{ choice: "rescue"|"abandon" }`. While a stop waits, `snapshot.actions` has `cta.bond_rescue` and `cta.bond_abandon` with this type.
- Refusals write nothing: `not_on_path`, `no_bond_stop`, `unknown_choice`.
- `rescue` (Go back): bond changes, then the cost, then the step back.
- `abandon` (Keep going): bond changes, and the Echo is benched for the rest of the path.
- An Echo can act against `abandon` (an override). The result is then a full `rescue`.
- If every party Echo is benched, the party leaves the path (`run_type` `all_benched`). There is then no `data.bond_answer` and no spoken line.
- While a stop waits, `cta.advance_turn` and `cta.return_home` are disabled, and `cta.proceed_to_stage_map` is absent.
- While a stop waits, `stage.advance_turn` does nothing. `stage.engage_situation`, `stage.ignore_situation`, `stage.resolve_situation_choice`, `stage.return_home` and `flow.complete_stage` return `bond_pending`.

**`data.bond_interrupt`** (only while a stop waits): `{ echo_id, name, cause, candidates, costs, bonds, object_word, possessive_word }`. `object_word` (`her`/`him`) and `possessive_word` (`her`/`his`) are the stopped Echo's pronouns (`ConversationService.uses_he`: only `male` is he). A stop needs a friend in the party, except for the last Echo that is not Out (D-176).
- `cause`: `"fear"`, `"damage"` or `"both"`.
- `candidates`: `[{ echo_id, name, band, reluctant }]`, in party order. Benched Echoes are left out.
- `bonds`: the bond rows of the stopped Echo with the party (the `party_preview[i].bonds` shape plus `phrase`, from `BondService.TIER_PHRASES`, D-175). No tier-0 row. Best bond first (strength high to low, ties in party order). `name` is the full name.
- `costs.rescue`: `{ ase: int, ekwan: int, tending: int, band: "light"|"heavy"|"severe" }`. `ase` and `ekwan` are the drop of the return-home preview (realm scale x replay factor). `band` includes the discount. A rescue costs no health (D-152).
- `costs.abandon`: `{ benched: bool, bond: "thinner"|"none", ends_path: bool }`. `ends_path` is true when Keep going causes the forced leave; then `benched` is false and `bond` reads the shared-defeat trigger. It does not include an override.
- `StageBondInterrupt.cost_preview` (pure) builds `costs`. It holds ids and numbers only, no player words.
- An absent bond stop key leaves the snapshot key set as it was, so it changes no fingerprint.

**Bond fields of `party_preview[i]`** (each key only when it has a value; `flow.stage_map` and `flow.stage` send only `bonds`, with the same rows from `BondService.shown_rows`; the scout-return card gives `faction: "echo"` to each `actors` row that is not Out, so the party bar draws it):
- `bonds`: `[{ echo_id, name, tier, tier_name, strength, bond_type, left_behind?, left_behind_word? }]`, lowest tier first (`BondService.entries_for` over `shown_partners`). Partners can be outside the party.
- `bond_tags`: `{ friend?: int, rival?: int }`, a count per side.
- `bond_levels`: `[{ tier_name, count }]`, the same bonds counted by level (`BondService.level_counts`): friend levels first, then rival levels, the level farthest from tier 0 first. Present with `bond_tags`. The card tooltip, the screen reader name and the choice bar fallback line use these words (D-156).
- `benched`: `true` for a benched Echo.

**`data.bond_answer`** (one time, on the snapshot that answers a stop). It is never saved, and a rebuild does not contain it. A bare refresh can publish the same snapshot again, so the UI plays it one time.

| Key | Type | Absent or empty |
|---|---|---|
| `choice` | `"rescue"`\|`"abandon"`: the Keeper's choice | always present |
| `applied` | `"rescue"`\|`"abandon"`: what happened (an override gives `rescue`) | always present |
| `echo_id` | String: the distressed Echo | always present |
| `step` | `{ from: { col, row }, to: { col, row } }` | `{}` when the party stays, and when `applied` is `abandon` |
| `reluctant_ids` | Array of Echo ids that were forced to help | `[]` when there is none |
| `cost` | `{ ase: int, ekwan: int, tending: int }`. No health field | absent when `applied` is `abandon` |
| `turned_back` | `{ echo_id, fear_delta: int, line: String }`: the override. `fear_delta` is the net change | absent with no override |
| `bond_change` | `{ a_id, b_id, a_name, b_name, direction: "closer"\|"apart" }`: the one pair that moved most | absent when no strength changed |

**`data.tending`** (bool): present and `true` only while the next Advance takes no step (`explore_map.bond_tending_advances` above 0).

**`data.card_barks`** (`[{ echo_id, line }]`, `StageBarks`): the bond stop answer is a producer. It replaces the list (`StageBondInterrupt.answer_lines`, maximum `data.stages.card_barks.max`). The next accepted Advance clears it. The lines are the `StageBondInterrupt.ANSWER_LINES` const (APPROVED, Jeff 2026-12-22, D-155; `tests/fixtures/BondApprovedCopy.json`). The turn-back line is not in this list. It is `bond_answer.turned_back.line`.

**Saved record** `explore_map.pending_bond_interrupt`: `{ echo_id, cause, candidates: [{ echo_id, band, reluctant }], col, row, turn, deferred_situation_id, back }`. `back` is the cell behind (`{ col, row }`, or `{}` when no step was walked). It is set when the stop fires.

**Other saved keys** in `explore_map`. `carry_journey` keeps them, and `pending_bond_interrupt`, on a re-entry. A return home drops all of them.

| Key | Content | Also dropped |
|---|---|---|
| `bond_interrupt_cooldown` | walking Advances left | at 0 |
| `bond_rescue_gains` | `{ "a\|b": int }`, rescue gain on this path | no other drop |
| `bond_tending_advances` | Advances left with no step | at 0 |
| `benched_echo_ids` | Echoes abandoned on this path | at a Sanctum entry, in all stages (`clear_path_state`) |
| `card_barks` | the spoken lines | at the next accepted Advance |

**Step back** (`StageBondInterrupt.step_back`, applied rescue only). It moves `party_pos` to `back` and empties the walk fields. It runs no entry effect and does not change `turn_count`. The party stays when `step_back_refusal` gives a reason, checked in this order:

| Reason | Condition |
|---|---|
| `no_walk` | `back` is `{}` |
| `held_popup` | a popup that the stop held back belongs to the present cell |
| `blocked` | the edge from `party_pos` to `back` is not legal |
| `hazard` | `back` is a known hazard |
| `situation` | `back` holds a situation that is not resolved and not passed |

**UI.** `StageExploreScreen` reads `data.bond_answer` and plays it one time (`_answer_seen`). `BondAnswerMoment` holds the beat times. `RealmShell` draws the card side from the screen signal `bond_answer_beat`, and reads `turned_back.line` for the bubble. A popup or ambush that arrives with the answer waits for the `ready` beat. A moment that ends on a hidden path opens nothing, and the waiting popup is dropped. In the same visit, the next `flow.stage_explore` snapshot carries the popup again. A re-entry clears `pending_situation_id` first.

**Sound names** (reserved, not played; names only, no audio owner, D-65):

| Name | Moment | Code point for a later story |
|---|---|---|
| `sfx.bond.distress` | the stop opens | `StageExploreScreen._sync_choice_bar`, at the first `present` (the function runs on each snapshot, so play one time) |
| `sfx.bond.rescue` | Go back, also after an override | `StageExploreScreen._on_answer_beat`, `walk` beat |
| `sfx.bond.abandon` | Keep going | `StageExploreScreen._on_answer_beat`, `out` beat |
| `sfx.bond.turn_back` | an Echo turns the party back | `StageExploreScreen._on_answer_beat`, `turn_back` beat |
| `sfx.bond.crossing` | a bond crosses a tier on the Resolve card (D-64) | `BondTierBar.mark_crossing`. Play it with reduced motion also, but not on a replay (`BondChangeRow` passes `reduced or replay`) |

`BondAnswerMoment.finish` runs all remaining beats at once (early press, hidden path). Do not play the sounds then. Put each sound where the beat runs, not in `plan()`.

### Lasting Echo health (V2-PROG-017)

`core/sanctum/HealthService.gd` is the only code that reads or changes the health of a roster Echo. Pure static, no clock: the caller passes the time in.

- **Save keys.** On the roster Echo, only while they mean something: `health_lost` (points missing from max), `health_carry` (the part of a point that healing still owes), `fallen`. On the Sanctum: `health_away` (`path`, and `lost` per party Echo at departure) and `health_clock_unix`. A full Echo saves no health key. No migration (ANSWERS #88).
- **One value everywhere.** `EchoActor.from_echo` starts a fight at the stored health. Every bar shows it. Never keep a second health counter.
- **When it is written.** Burns at once; a fight at each round end, at fight end and on Back (`write_fight`).
- **Healing.** `heal_elapsed` pays 2% of max per minute while the game is open, and the same rate on the Ase offline curve while it is closed. One clock serves both, so no second counts twice. Echoes on a path do not heal (`depart`, `return_home`).
- **Fall.** `apply_fall` is the one place: 10% health and Out until the Sanctum. V2-INFRA-005 replaces this function.
- **Full heal.** A Standing rise and an accepted Thread rite (`restore_full`). A Step adds its points to max and current health.
- **Health stop on the path.** `BondService.health_line` is the personal line (12% to 35%). At or below it the Echo always stops the party; between it and `low_share` one roll per Echo per path decides, on the seed stream `bond.health_stop.<stage>.<echo>`. The Echo must have lost health on this path. No friend is needed.
- **All Echoes fallen is a loss,** also when the last enemy fell in the same round (D-29). A new win condition is checked after `all_echoes_dead`.
- **Config.** `data.sanctum.health`, `data.stages.bond_interrupt.health`, and `data.ui.combat_damage_number` (motion of the token number).
- **UI.** `HealthBar.tscn` is the one shared bar. It shows numbers only (D-33). In a fight the damage number comes from the hit token (D-38), in the style of the card number (`StageDamageNumber`, D-39). Path burns show the number on the card.
- **Debug.** `health party <1-100>`, `health <name or id> <1-100>`, `health show`.
