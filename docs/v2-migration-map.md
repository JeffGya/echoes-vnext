# Echoes vNext — V2 Migration Map

> **Migration complete.** All Alignment wave stories have shipped. Active story tracking has moved to [`docs/integration-map.md`](integration-map.md).

---



> **Story:** V2-MIG-001 (Order 10 — first pickup in the Alignment wave)
> **Status:** Done
> **Created:** 2026-04-06
> **V2-MIG-002 shipped:** 2026-04-06
> **Source of truth:** `docs/Echoes vNext Working GDD.md`

This document is the authoritative map from V1 (current code) to V2 (canonical design).
Every Alignment wave story traces back to this map. Implementation work should not begin until
the relevant domain section here is agreed.

**How to read each domain:**

| Column | Meaning |
|---|---|
| V1 Current | What the code does today — exact field names, files, config keys |
| V2 Target | What the GDD says it should become |
| Migration Action | `Rewrite` / `Carryover` / `New Build` / `Supersede` |
| Owner | The V2 story that implements the change |
| Invariants | What must NOT break during the migration |

**Migration Actions defined:**

- **Rewrite** — existing system is reworked to match V2 spec; old code goes away
- **Carryover** — existing code is valid and carries forward with minimal change
- **New Build** — V2 requires a system that does not yet exist in V1
- **Supersede** — old code or concept is retired; kept for history, do not build from it

---

## Domain 1 — Progression (Storyweight / Standing / Step)

### V1 Current State

**Service:** `core/progression/ProgressionService.gd`

| Save field (per echo in `sanctum.roster[]`) | Type | Notes |
|---|---|---|
| `xp_total` | int | Cumulative XP |
| `rank` | int (1–5) | Major progression tier (V1 "rank" = V2 "Standing") |
| `level` | int (1–5) | Sub-progress within rank (V1 "level" = V2 "Step") |

**XP sources (balance.json `progression` block):**
- `xp_kill_bonus`: 25 per kill
- `xp_stage_clear_base`: 40 per stage
- `xp_realm_completion_bonus`: 100 on realm completion
- Virtue multipliers up to ×0.20 each (courage/wisdom/faith weighted)

**Level thresholds:** `[0, 100, 300, 600, 1000]` — 5 Steps per rank

**Rank-up:** triggers at `level == max_level_per_rank (5)` — increments rank, resets level to 1, carries XP overflow

**Config keys:**
```
data.progression.level_thresholds
data.progression.max_level_per_rank
data.progression.rank_level_base_shift
data.progression.rank_up_trait_drift_magnitude
```

**Player-facing language in V1:** XP / Rank / Level (used in snapshot data, UI strings, overlay)

---

### V2 Target (GDD §11.5)

| V2 concept | Maps from | Notes |
|---|---|---|
| `Storyweight` | `xp_total` | Main visible growth spine — represents reclaimed and integrated story |
| `Standing` | `rank` | Major maturity threshold; 5–10 Standings total |
| `Step` | `level` | Sub-progress within a Standing; 5–10 Steps per Standing |

- Each Standing should contain 5–10 Steps
- Steps are made from Storyweight gain and should be **visible to the player** — not a hidden internal value
- All player-facing strings must use V2 language: `Storyweight`, `Standing`, `Step`
- Internal save aliases (`rank`, `level`, `xp_total`) may persist during migration as compatibility fields (V2-MIG-002 adds the V2 bridge keys additively)

---

### Migration Action

| Item | Action | Owner |
|---|---|---|
| Player-facing language (snapshots, UI, overlay strings) | **Rewrite** | V2-PROG-001 |
| ProgressionService.gd internal logic (rank/level/xp) | **Carryover** during migration → **Rewrite** when milestone system ships | V2-PROG-004+ |
| `balance.json progression` config keys | **Carryover** (values valid) → relabeled by V2-PROG-001 | V2-PROG-001 |
| ActorSchema REQUIRED_FIELDS (`rank`, `xp_total`, `level`) | **Carryover** as compatibility aliases | V2-MIG-002 |

> **V2-PROG-001 scope note:** Player-facing snapshot keys, UI strings, and event dict keys are renamed to V2 vocabulary (Storyweight / Standing / Step). `balance.json` progression config keys (`level_thresholds`, `xp_kill_bonus`, etc.) are **not renamed** in this story — `ProgressionService.gd` reads them internally and a rename requires a service rewrite. Config key relabeling is deferred to V2-PROG-004+ (ProgressionService rewrite).

**Invariants:**
- `EchoFactory` RNG draw order is **IMMUTABLE** — rank/level birth values must stay at the same draw positions (append-only rule)
- Save repair must not lose existing `rank`/`level`/`xp_total` values; V2 bridge fields are additive only
- `DerivedStatService` uses `rank` for stat scaling — cannot rename until stat computation is also migrated

---

## Domain 2 — Calling

### V1 Current State

**Services:** `core/progression/CallingService.gd`, `core/progression/ProgressionService.gd`

**Current callings (V1, superseded):** `blade`, `warder`, `steward`, `ranger`, `seer` → **V2-PROG-004 ✅ Done** — replaced with `okofor`, `onyamesu`, `aduro`, `sum_okwanfo`, `okomfo`, `kra_soro`

| Save field (per echo) | Type | Notes |
|---|---|---|
| `calling_origin` | String | Birth calling weight (seeded at summon) — **ambiguous**: used both as birth bias AND as identity placeholder before confirmed calling |
| `calling` | String | Confirmed calling ID (empty string if not yet confirmed) |
| `calling_eligible` | bool | Set `true` when `rank == 3` |
| `calling_options` | Array | Temp ephemeral list during selection; erased on confirm |

**Eligibility gate:** `rank == 3` — only one calling milestone exists in V1

**Vector-to-calling map (balance.json):**
```
vanguard  → blade
protector → warder
pillar    → steward
seeker    → ranger (courage >= wisdom) or seer (wisdom > courage)
```

**Absolute fear thresholds by calling (balance.json):**
```
blade: 75, warder: 80, ranger: 80, steward: 85, seer: 85
```

**Calling origin ambiguity (known seam):** `calling_origin` is seeded at birth as a bias weight, but it doubles as the pre-confirmation identity string in UI snapshots. This is the primary seam that V2-PROG-002 must resolve before any Standing milestone work can proceed.

---

### V2 Target (GDD §11.5, §11 calling reference)

- Calling milestones at **Standing 3, Standing 6, Standing 9** (three-ring structure)
- Standing 3 = core calling confirmation (clearest vector-alignment layer)
- Standing 6 = deepening (allows drift and synthesis across adjacent calling families)
- Standing 9 = culmination (loosened structure, cross-track movement is valid)
- Calling names: V2 GDD §11 calling reference defines Standing-3 set — see `docs/calling-reference.md` for current list (note: may need alignment to V2 names)
- `calling_origin` ambiguity must be resolved first: one canonical birth-origin field + one confirmed-calling field, no overlap

**V2 Standing-3 calling set (GDD §11):**

| Calling | Standing-3 description |
|---|---|
| (Warder equivalent) | bears danger for others and refuses collapse |
| (Blade equivalent) | meets danger directly and turns courage into momentum |
| (Steward equivalent) | sustains life, morale, and communal steadiness |
| (Seer equivalent) | reads spirit, sign, and hidden meaning |
| (Ranger equivalent) | reads path, distance, and shifting ground |
| (Shadow/new) | moves through concealment, timing, and unseen openings |

> Note: V2 has **6 callings at Standing 3** vs V1's 5. The sixth (concealment/shadow family) is new. Exact V2 calling IDs must be confirmed against `docs/calling-reference.md` and the GDD before V2-PROG-004 begins.

---

### Migration Action

| Item | Action | Owner |
|---|---|---|
| `calling_origin` ambiguity (birth bias vs identity placeholder) | ~~Migration — resolve to two clean fields~~ **Resolved (V2-PROG-002)** | V2-PROG-002 |
| Calling eligibility gate (rank 3 → Standing 3/6/9) | **Rewrite** (UI milestone flow — pending) | V2-PROG-004+ |
| Calling names (V1 5 callings → V2 6 callings at S3) | ~~**Done (V2-PROG-004)** — 6 V2 IDs active in all backend systems~~ **THAT CLAIM WAS FALSE when written.** Three backend readers were still V1: the `ActorStateMachine` passives, `initiative_modifiers.by_calling_origin`, and `calling_action_bonuses.ranger`. Completed 2026-09-04 by V2-COMBAT-003 — see the row below | V2-PROG-004 → **V2-COMBAT-003 ✅** |
| `calling_eligible`/`calling_options` ephemeral fields | ~~Supersede (safe to drop schema shape)~~ **Superseded (V2-PROG-002)** | V2-PROG-002 |
| Absolute fear thresholds by calling | ~~Carryover~~ **Done (V2-PROG-004)** — V2 values set in balance.json | V2-PROG-004 ✅ |
| V1→V2 save migration (blade/warder/steward/ranger/seer) | ~~**Done (V2-PROG-004)** — SaveService repair migrates on load~~ **THIS ROW IS WRONG.** No such repair exists in the tree — verified 2026-09-03, see [Domain 8.2](#82-family-two--readers-of-the-v1-calling-names) | ❌ Not done |
| **Calling READERS still matching V1 names** | ✅ **Closed by V2-COMBAT-003.** `ActorStateMachine` passive arms → `fcb5cf0` (five passives were dead: Okofor anchor, Onyamesu stationary, Okomfo aura + read-field, Kra-Soro withdraw). `initiative_modifiers.by_calling_origin` → `c444662` (the whole per-calling initiative term scored 0 for every V2 calling; `sum_okwanfo` 3.5 is new). `calling_action_bonuses.ranger` → `20d922d` (Kra-Soro Scout Ahead was unreachable in config *and* code) | **V2-COMBAT-003 ✅** |

**V2-PROG-002 resolution (2026-04-06):**
- `calling_origin` — immutable birth bias. Seeded at summon by EchoFactory. Never changes. Fallback only.
- `calling` — confirmed runtime identity. Empty until Standing-3 milestone. Drives behavior, initiative, and prep snapshots.
- `BehaviorArbiter`, `CombatState._calc_initiative()`, and `FlowStageMapState` all prefer `calling` (confirmed) when set; fall back to `calling_origin`.
- `EchoActor.from_echo()` now projects both fields into the actor dict.
- `SaveService` bridge repair initialises `calling: ""` on all existing roster echoes (additive only).
- `calling_eligible` / `calling_options` are documented as ephemeral/deprecated — not the V2 gate shape.

**Invariants (still hold):**
- `calling_origin` is drawn at summon via `EchoFactory` — the draw order is immutable
- `ActorSchema.REQUIRED_FIELDS` still includes `calling_origin` — do not remove
- `calling` is NOT in REQUIRED_FIELDS (enemies/structures have none)

---

## Domain 3 — Vectors (10 Virtue Domains)

### V1 Current State

**Service:** `core/actors/VectorService.gd`

**Current vectors (4):** `protector`, `vanguard`, `seeker`, `pillar`

| Save field (per echo) | Type | Notes |
|---|---|---|
| `vector_scores` | Dict (String → int 0–1000) | One entry per vector |
| `dominant_vector` | String | Hysteresis-protected (3% threshold to switch) |

**Initialization:** `balance.json data.vectors.archetype_init` → per-class_origin starting scores
**Drift:** triggered at rank-up; weighted per `dominant_vector` (e.g. vanguard → courage 65%, wisdom 25%, faith 10%)

**Config keys:**
```
data.vectors.archetype_init
data.progression.vector_drift_weights
```

**Architecture note (migration-friendly):** VectorService uses **dynamic key iteration** — it does not hardcode the 4 vector names. Adding new vectors requires only `balance.json` changes. The code layer is config-driven. ✅

---

### V2 Target (GDD §13.1–§13.8)

The V1 4-vector model is **replaced** by the 10 V2 virtue domains. These are the Thread domains — not a separate "vector list" but the same underlying identity layer renamed and expanded.

**10 V2 virtue domains:**

| # | Virtue | Restores | Pressures |
|---|---|---|---|
| 1 | Courage | resolve, action under fear, risk tolerance | recklessness, overreach, defiant pride |
| 2 | Wisdom | discernment, interpretation, patience, judgment | hesitation, emotional distance, over-analysis |
| 3 | Leadership | responsibility, guidance, social steadiness | control, ego, burden, domination |
| 4 | Acceptance | grief processing, surrender to reality, peace with loss | passivity, fatalism, premature surrender |
| 5 | Humility | perspective, teachability, respect for limits | self-erasure, timidity, reduced self-worth |
| 6 | Forgiveness | release, repair, continuation after harm | naivety, repeated injury, unresolved resentment |
| 7 | Truth | clarity, self-recognition, honesty | shame, rupture, unbearable revelation |
| 8 | Generosity | offering, reciprocity, communal orientation | depletion, exploitation, self-neglect |
| 9 | Compassion | care for suffering, tenderness, protective warmth | exhaustion, over-identification, refusal of necessary hardness |
| 10 | Empathy | attunement, emotional understanding | blurred boundaries, emotional contagion, indecision |

**Virtue affinity wheel** (GDD §13.7 — internal only, not shown to player):
```
Courage → Leadership → Truth → Wisdom → Humility → Acceptance →
Forgiveness → Compassion → Empathy → Generosity → (loops back)
```

**Opposite-pair tensions (locked virtue pairings):**
```
Courage ↔ Acceptance
Leadership ↔ Forgiveness
Truth ↔ Compassion
Wisdom ↔ Empathy
Humility ↔ Generosity
```

**V2 vector-to-calling mapping:** The V1 `vector_to_calling` map must be rebuilt against the 10 virtue domains when V2-PROG-003 and V2-PROG-004 ship.

---

### Migration Action

| Item | Action | Owner | Status |
|---|---|---|---|
| `balance.json data.vectors.archetype_init` (4-vector init scores) | **Rewrite** — replace with 10-vector init scores (10 class origins × 10 vector keys) | V2-PROG-003 | ✅ Done |
| `balance.json data.progression.vector_drift_weights` (4 entries) | **Rewrite** — rebuilt for all 10 vectors | V2-PROG-003 | ✅ Done |
| `balance.json data.calling.vector_to_calling` map | **Rewrite** — extended to all 10 vectors with V1 calling IDs (interim; full V2 remap in V2-PROG-004) | V2-PROG-003 | ✅ Done |
| `balance.json data.actors.behavior.vector_action_muls` | **Rewrite** — 6 new vectors added to all 5 action types | V2-PROG-003 | ✅ Done |
| `balance.json data.combat.shrine.purify_weight_by_vector` | **Rewrite** — 6 new vectors added | V2-PROG-003 | ✅ Done |
| `balance.json data.grid.placement_modifiers.by_dominant_vector` | **Rewrite** — 6 new vectors added | V2-PROG-003 | ✅ Done |
| `balance.json data.combat.initiative_modifiers.by_dominant_vector` | **Rewrite** — 6 new vectors added | V2-PROG-003 | ✅ Done |
| `balance.json data.summoning.class_origin_weights` | **Rewrite** — 6 new class origins added at weight 1.0 | V2-PROG-003 | ✅ Done |
| `VectorService.gd` code | **Carryover** ✅ — config-driven, no code changes for expansion; `backfill_vector_scores()` static method added | V2-PROG-003 | ✅ Done |
| `SaveService.gd` vector repair | **Extend** — calls `VectorService.backfill_vector_scores()` to add 6 new keys to existing echo saves at 0 | V2-PROG-003 | ✅ Done |
| Existing `vector_scores` save data (4 old keys) | **Migration** — V2-MIG-002 ensures `{}` exists; V2-PROG-003 backfill adds 6 new keys at 0 on load | V2-MIG-002 + V2-PROG-003 | ✅ Done |
| `dominant_vector` save field | **Carryover** — field name valid; value preserved across backfill | V2-MIG-002 | ✅ Done |
| **Vector READERS (`GridService`, `CombatState`, `ShrineService`, UI labels)** | **Not inventoried by this domain** — see [Domain 8.1](#81-family-one--readers-of-the-10-vector-keys). `GridService._dominant_key()` could see only 4 of the 10 for the whole of V2-PROG-003 | V2-COMBAT-003 (GridService only) | ⚠️ Partial |

**Invariants (unchanged):**
- VectorService MUST remain config-driven — do not hardcode virtue names in GDScript
- Old `vector_scores` keys (`protector`, `vanguard`, `seeker`, `pillar`) are preserved — backfill is additive only
- `BehaviorArbiter` scoring that references vector names must stay in sync with balance.json

---

## Domain 4 — Directives ✅ Done (V2-DIRECTIVE-001)

### V2 Current State

**Service:** `core/directives/DirectiveService.gd`

**Registered directives (2 — V2 foundation pair):**

| ID | Selectable | Intent weights |
|---|---|---|
| `directive.scout_carefully` | ✅ Always | survival_bias, avoid_overcommit, prefer_disengage, resource_efficiency |
| `directive.seek_signs` | ✅ Always | clue_seeking_priority, reporting_priority, exposure_acceptance, survival_bias |

Each directive also carries `pros: Array[String]` and `cons: Array[String]` (2 each, game-tone, for the selection overlay).

**Save field:** `stage_context.active_directive_id` (String) — carryover, field name unchanged.

**Save repair (V2-DIRECTIVE-001):** `directive.scout` → `directive.scout_carefully`; all other V1 IDs → `directive.scout_carefully`.

**New-save default:** `directive.scout_carefully`, written directly by `SaveSchema.make_new_save()` — the same value every consumer falls back to. The `directive.none` → `directive.seek_signs` remap was deleted (V2-INFRA-003, D67): `make_new_save` wrote `directive.none`, so that branch kept migrating every new save instead of only V1 ones.

**Directive selection:** Blocking overlay on the stage preview — appears on every stage entry. Player must confirm before interacting with the stage. Scene: `ui/screens/venture/DirectiveSelectOverlay.tscn`.

**Intent-weight scoring:** `BehaviorArbiter._directive_bonus()` — generic loop over `balance.json data.actor.directive_action_muls`. No GDScript changes needed to add new directives. V2 semantic keys added: `avoid_overcommit`, `exposure_acceptance`, `clue_seeking_priority`, `reporting_priority`.

V1 locked directives (`protect`, `push`, `preserve`, `focus`) — **superseded**. Commented out in service. Deferred to a future expansion DIRECTIVE story.

---

### Migration Action (resolved)

| Item | Action | Status |
|---|---|---|
| `directive.scout` | **Rewrite** → `directive.scout_carefully` with V2 weights | ✅ Done |
| `directive.protect`, `push`, `preserve`, `focus` | **Superseded** — removed from registry | ✅ Done |
| `stage_context.active_directive_id` save field | **Carryover** — key name and format unchanged | ✅ Done |
| V1→V2 save repair | Added migration block to `SaveService.gd` | ✅ Done |
| `balance.json directive_action_muls` | V2 semantic keys added | ✅ Done |
| `BehaviorArbiter._DEFAULTS` | Mirrored balance.json additions | ✅ Done |
| `FlowStageState` snapshot | Added `data.directive` payload; refactored to `static build_snapshot()` | ✅ Done |
| Selection UI | `DirectiveSelectOverlay.tscn` + `.gd` on `StageExploreScreen` preview mode | ✅ Done |

---

## Domain 5 — Sanctum

### V1 Current State

**Services/states:** `FlowSanctumState.gd`, `SanctumService.gd`, `SanctumShell.gd`, `SanctumScreen.gd`

**What V1 Sanctum provides:**
- Roster display (echoes with name/rank/calling)
- Party management (up to 5 slots — toggle in/out)
- Summon flow (Ase-gated)
- Realm select (realm cards + runtime locks)
- Bonds display (social graph — BOND-001 ✅ merged)
- Vow management (doctrine pledges — VOW-001 ✅ merged)

**What V1 Sanctum does NOT have:**
- Building system (no Training Grounds, Council Hall, Hearth, Smith, Old Great Tree)
- Job assignments (no Trainer, Mayor, Cook/Bartender, Armorer, Caretaker)
- Continuity spine (no `continuity` field in save)
- Ambient incident system
- Spatial visualization (Echoes visible in house)

**Save schema (V1):** `save_data["sanctum"]` contains: `roster`, `active_party_ids`, `name`, `starter_granted`, `bonds`, `party_encounters`, `active_vow`, `unlocked_vows`

> **Schema discrepancy note:** `SaveSchema.gd` shows `unlocked_vows: []` (Array), but `CONVENTIONS.md` (updated post-BOND/VOW merge) shows `vows: {}` (Dict keyed by vow_id). The CONVENTIONS.md version is canonical (it is more recent). V2-MIG-002 save bridge should validate which shape is live and repair accordingly.

---

### V2 Target (GDD §20.17, §23.1)

**Five foundation buildings + jobs:**

| Building | Job | Primary role | Unlock timing |
|---|---|---|---|
| Hearth | Cook / Bartender | Recovery/morale, social mixing, high-frequency incidents | Early — first available |
| Training Grounds | Trainer | Readiness/preparation, rivalry/status pressure, sharper incidents | Early — first available |
| Council Hall | Mayor | Governance, broader house direction | Mid — after care layer |
| Smith / Crafter | Armorer / Smith | Crafting, gear, build capacity | Mid |
| Old Great Tree | Caretaker / Spirit Guide | Spiritual support, continuity meaning | Mid-to-late |

**Continuity** (`continuity` save key — new): Sanctum growth spine measuring rootedness and cultural maturity through rituals, vow adherence, recovered Threads, relationship growth, Echo social density.

**Ambient incident system:** Echoes visible in house, moving/lingering/working/arguing. Incidents surface through building+job state. Routine presentation primarily ambient.

**Architecture invariants:**
- `FlowSanctumState` snapshot shape (type/meta/data/actions) remains valid rail
- `SanctumShell` + cached-nav pattern stays
- Flow state IDs are unchanged — new building/Continuity states extend the SANCTUM family

---

### Migration Action

| Item | Action | Owner |
|---|---|---|
| Flow state machine (FlowSanctumState, shell) | **Carryover** — valid rail | — |
| Building system (5 buildings) | **New Build** | V2-SANCTUM-001+ |
| Job system (5 jobs) | **New Build** | V2-SANCTUM-001+ |
| Continuity save key + service | **New Build** | V2-SANCTUM-001+ |
| Ambient incident system | **New Build** | V2-SANCTUM-001+ |
| Spatial visualization (echo presence in house) | **New Build** | V2-SANCTUM-001+ (post-foundation) |
| `save_data["sanctum"]` schema (additive) | **New Build** (additive fields only) | V2-MIG-002 |

**Invariants:**
- All new Sanctum save fields are **additive only** — never remove existing fields
- `SanctumService.get_party_actors()` and `get_roster_actors()` are valid choke points
- Bond/vow save keys already merged (BOND-001, VOW-001 Done) — do not re-add

---

## Domain 6 — Economy ✅ Done (V2-ECONOMY-001)

### V1 Current State

**Services:** `core/economy/EconomyService.gd`, `core/economy/EconomyAccrualService.gd`

**Current currencies:**

| Key | Status | Role |
|---|---|---|
| `economy.ase` | ✅ Active | Primary spendable — summoning, rites, Thread handling |
| `economy.ekwan` | ⚠️ Placeholder | Saved but no spend logic yet |

**No V2 currencies in save schema:**
- No `relics`
- No `faith`
- No `harmony`
- No `favor`
- No `threads` reserve
- No `continuity` (see Domain 5)

**Accrual model:** Settlement-based (not frame-based). Settle before every spend. Offline accrual applied once per session on Continue. Cap: 8hr.

**Config (balance.json):**
```
data.economy.ase_online_per_min_base: 0.3
data.economy.sanctum_bank_interval_seconds: 240
data.economy.offline_cap_seconds: 28800
data.summoning.grade_costs: { uncalled: 60, called: 150, chosen: 400 }
```

---

### V2 Target (GDD §19.1–§19.2)

**Spendable currencies (3):**

| Currency | Role |
|---|---|
| `ase` | Life-source currency. Summoning, rites, Thread handling. Offline accrual tapers with Sanctum stability/strain. |
| `ekwan` | Shaped matter and build capacity. Rooms/buildings, crafting, research/preparation. |
| `relics` | Rare artifact layer. Equippable special artifacts or rare catalysts. Remains scarce — remembrance and weight. |

**Visible states (not normal currencies — not spent like money):**

| State | Role |
|---|---|
| `faith` | Two levels. Each Echo's faith in the Keeper is `echo.emotion.faith`: the field exists, but no gameplay changes it yet (V2-EMOTION-003, V2-EMOTION-004). Sanctum-level faith is a separate visible state for later (V2-SUPPORT-001). |
| `harmony` | Sanctum-level visible state. House social coherence. |
| `favor` | Sanctum-level visible state. |

**Progression/readiness states (not spent):**

| State | Role |
|---|---|
| `continuity` | Sanctum growth spine (see Domain 5) |
| `threads` (reserve) | Crystallized story fragments returned from Realm completion; enter reserve before Weaving Rite |

---

### Migration Action

| Item | Action | Owner |
|---|---|---|
| `economy.ase` (active) | **Carryover** — field name, service choke points all valid | — |
| `economy.ekwan` (placeholder) | ✅ **Done (V2-ECONOMY-001)** — Ekwan wired to stage rewards; displayed on Sanctum hub | — |
| `EconomyService.spend_ase()` / `add_ase()` / `can_afford_ase()` | **Carryover** — valid single choke points | — |
| `EconomyService.reward_stage_complete()` | ✅ **Done (V2-ECONOMY-001)** — now takes `ekwan_factor`; awards Ekwan; `reward_breakdown` entries include `currency` field. **Superseded (V2-ECONOMY-004 Phase 4):** `ekwan_factor` is gone; Ekwan is paid per completed objective type by the stage payout (`data.rewards.objective_ekwan`), fights pay none, and no breakdown row has `currency: ekwan` | — |
| Settlement model (no frame-based accrual) | **Carryover** | — |
| Ase Flame dormancy gate | ✅ **Done (V2-ECONOMY-001)** — `sanctum.ase_flame.awakened` gates offline accrual; set on onboarding completion; 40 Ase granted | — |
| Scout-return resolve screen | ✅ **Done (V2-ECONOMY-001)** — retreat/return_home always routes to RESOLVE with intel-gated partial Ase | — |
| Relics (new currency) | **New Build** | V2-ECONOMY-001+ |
| Sanctum-level Faith / Harmony / Favor (visible states) | **New Build** | V2-ECONOMY-001+ / V2-SANCTUM-001+ |
| Threads reserve (save key) | **New Build** | V2-WEAVE-001+ |
| Ase offline accrual degradation (Sanctum stability) | **Deferred** — currently flat; V2 says strain/neglect weakens recovery toward near-zero | V2-ECONOMY-002+ |

**Invariants:**
- `economy.ase` and `economy.ekwan` keys must remain until migration is complete
- All new economy keys are additive; handled by V2-MIG-002 save bridge
- UI balance predictions remain non-authoritative (Core is always authoritative)

---

## Already-Merged V2 Work (Valid Rails — Do Not Overwrite)

These systems are already done and their save seams are live:

| Story | System | Save keys (in `save_data["sanctum"]`) |
|---|---|---|
| BOND-001 | Social graph | `bonds: []`, `party_encounters: []` |
| V2-BOND-001 ✅ | Bond graph seam audit & lock | `bond_entries` snapshot shape locked to `{ echo_id, name, tier, tier_name, strength, bond_type }`. All call sites in FlowRuntime + VowService verified. Save repair confirmed. 3 new tests added (rival/friend pairs in party, noop delta). BOND-002 and COMBAT-001 can be picked up without touching SocialGraphService internals. |
| V2-BOND-002 ✅ | Bond trigger wiring + combat behavior + aftermath | All 8 stage-level triggers wired in FlowRuntime `_apply_combat_bond_triggers()`. Bond-aware BehaviorArbiter bias (`_apply_bond_bias()`) — friend protect bonus +12, rival protect penalty -10. Grief/survival aftermath modifiers via `_apply_bond_aftermath_modifiers()`. `rival_incidents[]` seeded for SANCTUM-005. 8 new BondTriggerTests. Save keys: `rival_incidents: []` in `sanctum`. |
| VOW-001 | Vow doctrine | `vows: {}` (keyed by vow_id), `active_vow: {}` |
| V2-VOW-001 ✅ | Vow condition evaluation, release, aftermath + 2 new vows + discovery | Condition eval wired at stage-entry (`tikoro_nko_agyina`, `praye_wokabomu`), situation-engage (`obi_nnim_kyere`), and stage-complete (obi bonus). Auto-break on second consecutive violation. EmotionRecoveryService.set_modifier applied on break. Discovery mechanic auto-unlocks vows via `small_party_all_survived`, `full_roster_diversity`, `all_situations_scouted` scenarios. FlowVowState snapshot iteration bug fixed (unlock now reflects in UI). `release_vow_if_due` extracted from FlowSanctumState into VowService. 9 new VowServiceTests. 2 new vow definitions in balance.json: `praye_wokabomu`, `obi_nnim_kyere`. |
| V2-VOW-002 ✅ | Vow pressure display & outcome capture | Passive proverb mantra (`active_vow: { vow_id, vow_name, proverb_twi, proverb_en, tier }`) added to `flow.stage` snapshot. `vow_outcome` transient field added to `FlowContext`; cleared on stage entry; populated by `_apply_vow_break_aftermath()` (break) and `_store_vow_benefit_preview()` + `_apply_vow_stage_complete_benefit()` (benefit). `vow_outcome` added to `flow.resolve` final snapshot. `ResolveScreen` shows "The promise fractured." / "The promise held." + vow name + signed deltas (morale/fear/ase). No vow data during combat (design decision). 3 new deterministic VowServiceTests: mantra_projection_active_vow, outcome_shape_from_break, no_mantra_no_active_vow. |
| V2-WEAVE-001 | Thread recovery model | `sanctum.threads: {}` (keyed by thread_id); `realms[id].realm_recovery_segments: []` |
| V2-WEAVE-002 | Foundation Weaving Rite loop | per-echo `woven_threads: []`, per-echo `weave_memory_marks: []` |
| V2-EMOTION-001 | Fear & Morale Readability | Shipped dual `morale_tier` + `fear_signal` display. Unified to single `emotional_status` in V2-EMOTION-002. |
| V2-EMOTION-002 | Unified Emotional Status | Replaced dual display with the ten-tier `emotional_status` ladder: radiant → whole → grounded → uncertain → hesitant → burdened → pressed → strained → fraying → hollow. It is the only player-facing feeling field; hidden morale tiers are simulation-only. Sanctum occupants use `emotional_status`; combat projections omit raw fear/morale and legacy emotion fields. Shared UI mapping lives in `EmotionPresentation.gd` + `LivingTreeSystem.tres`. |
| Emotion + Whole-band Leadership integration ✅ | Persistent combat emotion, recovery, and mature social influence | Final combat fear/morale is copied back to the roster before Resolve actions, so Continue and stage-completion paths preserve it. Bank/Continue settlement applies Sanctum recovery (morale +1/min toward base, fear −0.5/min toward zero) and persists every consumed recovery-clock window. Whole-band leadership emotion traits are config-driven; strongest reductions never multiply, while direct recovery from separate leaders stacks. Covered by `LeadershipEmotionTests`; full suite is 736 tests. |
| V2-VOICE-001 ✅ | Real-time bark/voice system | Full voice system: combat bark popups above actor tokens (BarkPopupLayer), reactive barks (forming+ actors respond to high-signal ally barks), bark tier priority display (max 3 originals/round; Tier 1 always shown, Tier 3 dropped first), calling-inflected lines (arch×calling combos), new bark contexts (combat_ko, combat_calling_skill, combat_rally_ally, sanctum arrival/broken/calling_settled/bond_formed, rite accept/reject/defer, vow benefit/penalty, progress.rank_up, resolve victory/defeat). Save key: `_sanctum_bark: { line, context }` on echo save entries. Config: `balance.data.voice`. Spatial sanctum bark popup deferred to V2-SANCTUM-005. 5 new VoiceTests. |
| V2-VOICE-002 ✅ | Simultaneous speech bubbles + bark cadence | Replaced sequential BarkPopupLayer queue with per-actor popup dict (`_active_popups`). Each echo now shows its own simultaneous speech bubble (rounded panel + BarkTail triangle drawn via `_draw()`). Bubbles follow token via `update_actor_positions()` called every render pass; coordinate transform fixed (`get_global_transform().affine_inverse()`). Per-actor bark cooldown on actor dict (`_bark_next_t`): `_compute_bark_cooldown()` returns 14–35 ticks modulated by morale/fear; high-priority contexts always bypass. `_bark_line` consumed on first projection in `FlowEncounterState._project_actor()` to prevent re-enqueueing. `_last_bark_line` dedup in `CombatBoardScreen._show_bark_popups()` prevents back-to-back identical lines across echoes. Bugs fixed in same session: EchoActor missing `archetype_birth` field; BehaviorArbiter confirmed-calling override; PartyTests double-toggle roster selection. |

> See CONVENTIONS.md `BondService` (it replaced `SocialGraphService`) and `VowService` sections for full API contracts.

---

## Domain 7 — Stage System (Exploration Map)

### V1 Current State

**Services/states:** `FlowStageState.gd`, `RealmGenerator.gd`, `StageModel.gd`, `ObjectiveModel.gd`

**What V1 Stage provides:**
- Linear `stages[i].objectives[]` array — all objectives visible upfront
- No exploration map; stage is a pre-combat screen that routes directly to `flow.encounter`
- No hidden situation state, no party movement, no intel layer

**Save schema (V1):** `save_data["realms"][id].stages[]` — each stage has `index`, `type`, `seed`, `objectives[]`

---

### V2 Target (GDD — Stage System)

**Procedural exploration tilemap** — party navigates a lockable isometric map with scattered hidden "situations".

**Key V2 stage concepts:**
- Party moves as one guided group token (player is a guide, not commander)
- Directive-guided AI movement: `scout_carefully` → nearest unresolved; `seek_signs` → nearest objective first
- Situations hidden by default (`revealed: false`); rendered as '?' until revealed
- Situation types: `combat` (→ encounter), `npc` / `loot` / `money` (→ inline overlay in foundation)
- Map locks on first entry and persists (deterministic re-entry via `CampaignSeed`)
- `intel_clues: []` extensibility slot on every situation (V2-INTEL-001 reads/writes here)
- Map size: random asymmetric per stage, minimum 30×30; earlier realms smaller, later realms larger

**New models:**
| Model | File | Purpose |
|---|---|---|
| `SituationModel` | `core/realms/SituationModel.gd` | Single situation dict factory |
| `StageExploreModel` | `core/realms/StageExploreModel.gd` | Exploration map dict factory; attached as `stages[i]["explore_map"]` |

**New flow state:** `flow.stage_explore` — `core/state/flow/states/venture/FlowStageExploreState.gd`

---

### Migration Action

| Item | Action | Owner | Status |
|---|---|---|---|
| `stages[i].objectives[]` array | **Carryover** — unchanged, additive only | — | ✅ Done |
| `stages[i]["explore_map"]` field | **New Build** — added by `RealmGenerator`; default injected by `SaveService` repair | V2-STAGE-001 | ✅ Done |
| `StageModel.REQUIRED_FIELDS` | **Extend** — added `"explore_map"` | V2-STAGE-001 | ✅ Done |
| `RealmGenerator.generate()` | **Extend** — appended `_generate_explore_map()` after all existing RNG draws | V2-STAGE-001 | ✅ Done |
| `FlowStageState.cta.start` | **Rewrite** — routes to `STAGE_EXPLORE` instead of `ENCOUNTER` | V2-STAGE-001 | ✅ Done |
| `FlowStageExploreState` | **New Build** | V2-STAGE-001 | ✅ Done |
| Situation type taxonomy | **New Build stub** — combat/npc/loot/money stubs; full V2 objective taxonomy deferred | V2-STAGE-002 | Draft |
| Intel persistence across runs | **Done** — `revealed`/`resolved` persist across sessions; `intel_clues` + `intel_quality` written on reveal/engagement; `objectives_found` recomputed from flags on entry; Seek Signs +15pt threshold | V2-INTEL-001 | ✅ Done |
| NPC contact actor framework | **Deferred** — inline overlay placeholder only | V2-STAGE-003 | Draft |
| Loot/money full outcomes | **Deferred** — inline overlay stubs only | V2-STAGE-004 | Draft |
| Individual party units | **Deferred** — group token only in foundation | V2-STAGE-101 | Draft |
| Escape mechanic (full) | **Deferred** — stub roll > 40 in foundation | V2-INTEL-002 | Draft |

**Invariants:**
- `stages[i].objectives[]` array NEVER touched by explore_map work (additive only)
- `RealmGenerator` RNG draw order NOT reordered — explore paths appended after all existing draws
- All situations start `revealed: false`, `resolved: false`, `intel_clues: []`
- `SaveService` repair is additive — missing `explore_map` gets `StageExploreModel.make_default()`, never removed

---

## Domain 8 — Uninventoried readers (V2-COMBAT-003 sweep, 2026-09-03)


### Why this domain existed at all

A story marked **Done** was not done, and the record asserting it is the reason nobody looked. The
map claimed "6 V2 IDs active in all backend systems"; three readers were still V1, and one of them —
the per-calling initiative term — had been dead since V2-PROG-004 shipped.

Two structural causes, both worth guarding against:

1. **Uninventoried readers.** `GridService` appeared nowhere in this map, so its legacy-four vector
   list survived V2-PROG-003 untouched. A migration that inventories config and the obvious consumers
   will miss a pure-static helper every time.
2. **Tests that author their own stale tables.** `GridTests` and `CombatStateTests` each built their
   own V1 `by_calling_origin` fixture, so they stayed green no matter what shipped. Nothing in 1,563
   tests could have caught the initiative gap. **A fixture that mirrors production config hides a
   production config defect.**

> **Why this section exists.** Domains 2 and 3 record their *config* as migrated, and it is.
> Neither recorded the **readers**. `core/grid/GridService.gd` does not appear anywhere else in
> this document, and a defect lived there for the whole of V2-PROG-003: `_dominant_key()` iterated
> its `tiebreak_order` argument instead of the `scores` dictionary, so six of the ten vectors were
> not out-ranked — they were never examined. An uninventoried reader can silently shadow a
> completed migration. The rows below are the inventory that was missing.
>
> **All three copies are now fixed.** V2-COMBAT-003 closed `GridService` first, then ported the
> identical correction to `CombatState` and `ShrineService` (below). The three remain separate
> functions rather than one shared helper — see the note under the table.

### 8.1 Family one — readers of the 10 vector keys

Canonical keys (`data.vectors.archetype_init`): `vanguard`, `protector`, `seeker`, `pillar`,
`strategist`, `skeptic`, `devoted`, `opportunist`, `mediator`, `nurturer`.

| Reader | What it does | Verdict | Action | Owner |
|---|---|---|---|---|
| `core/grid/GridService.gd` `_dominant_key()` / `_placement_score()` | Placement score's `by_dominant_vector` term | **Genuine gap** — six vectors invisible | ✅ **Fixed (V2-COMBAT-003)** — `_dominant_key` now iterates every key in `scores`; `tiebreak_order` breaks ties only, unlisted keys rank last, unlisted ties break by ascending key name | V2-COMBAT-003 |
| `core/combat/CombatState.gd:139` `_dominant_key()` | Initiative's `by_dominant_vector` term. A byte-identical private copy of the same function, called with the same 4-key list | **Was the same defect** | ✅ **Fixed (V2-COMBAT-003)** — same correction ported verbatim. Measured against every FlowFingerprintTests board (all 7 modes): individual actors' dominant vector changes in many encounters, but the sort order of the party's readiness scores does not change on any of the seven pinned boards, so **no fingerprint hash moved** (`Tests: 1561 total, 1561 passed, 0 failed` before and after, both watched directly). Two other boards (not pinned by any hash) do change relative order — harmless, since nothing asserts them. Direct unit coverage added: `combat_initiative/dominant_vector_recognizes_all_ten_vectors` | V2-COMBAT-003 |
| `core/combat/ShrineService.gd:35,147` `_dominant_key()` | `select_purifier()`'s `purify_weight_by_vector` term; third copy of the function, `vec_tiebreak` = the same 4 legacy keys | **Was the same defect.** `data.combat.shrine.purify_weight_by_vector` authors all ten; six were unreachable | ✅ **Fixed (V2-COMBAT-003)** — same correction ported verbatim. Measured against the `fp_purify_shrine`-shaped boards produced by the suite: individual echoes' dominant vector and purify weight change, but the selected purifier (the argmax) is unchanged on every board exercised by the suite, so no fingerprint hash moved. Direct unit coverage added: `shrine/select_purifier_recognizes_all_ten_vectors`, which fails against the pre-fix function (verified: reverting `ShrineService.gd`/`CombatState.gd` alone reproduces `Tests: 1561 total, 1559 passed, 2 failed` on exactly these two new tests, nothing else) | V2-COMBAT-003 |
| `core/combat/ShrineService.gd:33` inline default `{pillar, protector, seeker, vanguard}` | Fallback used only when `shrine_cfg` has no `purify_weight_by_vector` | **Harmless** — the real table is present in `balance.json` and has all ten. Stale, not wrong | Refresh opportunistically | *unassigned* |

**Not unified into one shared helper.** Three byte-identical copies of the same 20-line function is
a real argument for consolidation, and the "kept local/inline to avoid coupling" comments on each
copy predate this fix and were never re-examined. But `GridService` lives in `core/grid/`, and
`CombatState`/`ShrineService` live in `core/combat/`; a shared helper would need a new home (e.g.
`core/common/`) that neither module currently depends on, which is a structural change with its own
blast radius, not a two-line defect fix. All three are now separately proven correct and covered by
tests. Consolidating them is a legitimate follow-up but is out of scope for this defect closure —
flagged separately rather than bundled in here.
| `core/actors/VectorService.gd` | `compute_dominant()` / `accumulate()` / `backfill_vector_scores()` | **Correct** — fully dynamic, no hardcoded keys, as Domain 3 claims. (Minor: `compute_dominant`'s candidate scan has no explicit tiebreak, so an exact tie resolves by Dictionary insertion order. Not reached today — every `archetype_init` profile has a unique maximum) | None | — |
| `core/actors/behaviors/BehaviorArbiter.gd:106-110` `_DEFAULTS.vector_action_muls` | Fallback mirror of `data.actor.vector_action_muls` | **Correct** — all ten keys present | None | — |
| `ui/screens/sanctum/SanctumScreen.gd` `_vector_phrase()` | Player-facing vector phrase | **Correct** — all ten arms | None | — |
| `core/state/flow/states/venture/FlowStageExploreState.gd:580-594` `_echo_picker_hint()` | Conversation-bid hint phrase | **Correct** — all ten arms plus a default | None | — |
| `ui/screens/sanctum/EchoPartyScreen.gd:579-585` `_vector_label()` | Party-card vector label | **Genuine gap — cosmetic.** Only 4 arms; the other six fall to `""`, so a `strategist`/`nurturer`/… Echo shows a blank label | Add the six arms (mirror `SanctumScreen._vector_phrase`) | *unassigned* |
| `ui/AppRoot.gd:865-869` `hero_info` debug print | F1 debug dump prints only the 4 legacy scores | **Harmless** — developer diagnostic, no sim effect. Misleading while debugging vectors | Print the dict | *unassigned* |
| `core/sanctum/EchoFactory.gd:78` inline `class_origin_weights` default | Fallback when `summoning_cfg` is absent | **Harmless** — `data.summoning.class_origin_weights` has all ten and is always loaded | Refresh opportunistically | — |
| `core/sanctum/EchoFactory.gd:82`, `:230`, `core/sanctum/RecruitmentService.gd:253` `"protector"` | Last-resort fallback when a roll or a lookup yields nothing | **Harmless** — deliberate deterministic default | None | — |
| `core/movement/contracts/MovementGoal.gd:21`, `core/movement/CombatPressureService.gd` `"protector"` | Movement **role** name in `MovementGoal` | **Not a vector.** Same word, different namespace — do not migrate | None | — |

### 8.2 Family two — readers of the V1 calling names

Production only ever produces the V2 ids: `uncalled`, `okofor`, `onyamesu`, `aduro`,
`sum_okwanfo`, `okomfo`, `kra_soro` (the keys of `data.summoning.calling_weights`).
V1 names `blade` / `warder` / `steward` / `ranger` / `seer` cannot occur on a new save.

> **Correction to Domain 2.** That domain's table says *"V1→V2 save migration
> (blade/warder/steward/ranger/seer) — **Done (V2-PROG-004)** — SaveService repair migrates on
> load"*. **No such repair exists in the tree.** `core/save/SaveService.gd` touches `calling` only
> to initialise it to `""` (`:969-974`), and no file under `core/` maps a V1 calling id to a V2
> one. A save written before V2-PROG-004 keeps its V1 calling forever.
>
> **`core/sanctum/EchoFactory.gd:219-230` is NOT that bridge**, and nothing should treat it as one.
> Its `class_map` maps a calling id to a **vector** (`"warder": "protector"`), to backfill
> `class_origin` on an echo that lacks it. It never writes `calling` or `calling_origin`. It reads
> V1 keys purely so that old saves still resolve — a **deliberate legacy compatibility path**, and
> correct as written.

| Reader | What it does | Verdict | Action | Owner |
|---|---|---|---|---|
| `core/actors/ActorStateMachine.gd:1041-1098` `_update_passive_state()` — `match calling_origin:` arms `"warder"`, `"steward"`, `"seer"`, `"ranger"` | The sole **writer** of five per-calling passive counters | **Genuine dead path — five passives are dead in play.** Warder `_anchor_rounds`; Steward `_stationary_rounds`; Seer `idle_fear_aura`, `_read_field_streak` and `_read_field_cooldown`; Ranger `_withdraw_cooldown`. Measured: `idle_fear_aura` fired **zero** times across seven probe scenarios, one of which had an Okomfo in the party | Rename the arms to the V2 ids. **Behaviour change — own commit, own before/after evidence** | *unassigned* |
| `core/actors/behaviors/BehaviorArbiter.gd:2168-2175`, `:2189-2240` | **Readers** of `_anchor_rounds` etc., keyed on `"okofor"` / `"aduro"` / `"kra_soro"` / `"okomfo"` / `"onyamesu"` | **Already V2 — the reader is correct.** Okofor's anchor bonus is permanently zero not because this file is stale but because `ActorStateMachine` (row above) never increments the counter. One writer, migrated readers | None here — fixing the row above fixes this | — |
| `data.maturity_expression.calling_behavior.okomfo.idle_fear_aura = 3.0` | Authored config | **Unreachable** — only read inside the dead `"seer"` arm | Reachable once the writer is renamed | *unassigned* |
| `data.combat.initiative_modifiers.by_calling_origin` = `{blade, warder, ranger, steward, seer, uncalled}` | Initiative's per-calling modifier, read by `CombatState._calc_initiative()` | ✅ **Fixed (V2-COMBAT-003)** — re-authored on the 7 V2 ids, values unchanged 1:1 by calling identity; `sum_okwanfo=3.5` is a new PROPOSED DEFAULT (no V1 equivalent). Tests `CombatStateTests.gd`/`GridTests.gd` that hid this gap with self-authored V1 tables (8.3) are corrected; a new guard test (`combat_initiative/v2_calling_receives_initiative_modifier`) reads the shipped config so a regression to V1 ids fails loudly. One board's fingerprint moved as a direct result (`fp_combat`'s `aduro`/`kra_soro` party members went from 0 to their real modifier) — `FlowFingerprintTests.gd` and `CombatBaselineTests.gd` re-baselined with attribution comments | Done |
| `data.stages.calling_action_bonuses` = `{ranger, okofor, aduro}` + `core/state/flow/states/venture/FlowStageExploreState.gd:406-421` | The "[Ranger] Scout Ahead" explore action | ✅ **Fixed (V2-COMBAT-003)** — `ranger` renamed to `kra_soro` in both `balance.json` and `FlowStageExploreState.gd` (label now "[Kra-Soro] Scout Ahead"), value unchanged (`["reveal_adjacent"]`). `StageObjectiveTests.gd` fixture and its four `calling_origin: "ranger"` sites are re-pointed to `kra_soro`; a new guard test (`objective/calling_action_bonuses_v2_only`) reads the shipped config and rebuilds a real explore snapshot for a Kra-Soro echo so a regression to the V1 `ranger` key, or an unreachable action, fails loudly. Demonstrated end-to-end: a Kra-Soro echo now receives `cta.calling_reveal_adjacent` / `reveal_adjacent` against production config | Done |
| `core/state/flow/states/venture/FlowStageMapState.gd:160` | Comment `` `calling` is the confirmed calling id (e.g. "ranger") `` | **Harmless** — stale comment, no code path | Reword | — |
| `core/actors/behaviors/BehaviorArbiter.gd:9`, `:270`, `:1403`, `:1624-1627`, `core/actors/ActorStateMachine.gd:1127-1143` — `revealed_by_seer`, `seer_directive_aura` | **Field and flag names** containing "seer", not comparisons against a calling id | **Harmless** — internal identifiers. Renaming them is cosmetic and would move nothing | None | — |
| `tools/TerrainRegionProbe.gd:889` `calling_origin = "blade"` | Probe fixture | **Harmless** — measures terrain only; no calling term reaches its result | None | — |

### 8.3 Tests that hide family two

These construct an actor with a **V1** calling id directly, so the dead branch executes under test
and the defect stays green. Each must be re-pointed at a V2 id **in the same commit** that renames
the production branch, or the fix will look like a regression and the defect will keep hiding.

| Test | Line | What it pins |
|---|---|---|
| `tests/CombatSupportLedgerTests.gd` | `:203` | `calling_origin: "seer"` — the only coverage of `idle_fear_aura`; passes today *because* it uses the V1 id |
| `tests/CooldownTests.gd` | `:33-45`, `:57`, `:75`, `:93`, `:111` | `calling_origin` `"steward"` / `"seer"` and `calling_requirement` `"steward"` / `"seer"` — the read_field streak and cooldown |
| `tests/CombatStateTests.gd` | `:216-238` | Feeds its **own** `by_calling_origin: {warder: 10, seer: 0}` table, so it proves the confirmed-vs-origin resolution rule and NOT the shipped V1 table. It would stay green after the `balance.json` initiative table is re-authored — meaning nothing in the suite would have caught that gap |
| `tests/BehaviorArbiterTests.gd` | `:458` | `calling_origin="warder"`, `calling="blade"` |
| `tests/StageObjectiveTests.gd` | `:45`, `:307`, `:335`, `:468-469`, `:485-486` | `ranger` → `reveal_adjacent`, with its own `calling_action_bonuses` fixture |
| `tests/GridTests.gd`, `tests/CombatSnapshotTests.gd`, `tests/CombatTerrainTests.gd`, `tests/EchoSchemaTests.gd`, `tests/MoraleInfluenceTests.gd`, `tests/PassiveIdentityTests.gd` | various | `"blade"` / `"warder"` as inert actor labels. Mostly harmless — but `GridTests.gd:338` authors `by_calling_origin: {blade: 2, ranger: -2}`, so the placement calling term is only ever proven against a V1 table too |

### 8.4 Is there a third family?

Checked and clean, as of this sweep:

- **Archetypes** — `data.grid.placement_modifiers.by_archetype` and
  `data.combat.initiative_modifiers.by_archetype` both hold the nine V2 archetypes that
  `PersonalityArchetype.from_traits()` actually produces. Migrated on both sides.
- **Directives** — V1 ids are gone from the registry and a save repair exists (Domain 4).
- **`data.calling.vector_to_calling`** — all ten vector keys, V2 calling ids on the value side.
  `CallingService` iterates it dynamically.
- **Traits** — `courage` / `wisdom` / `faith` is still the live 3-key set (`EchoFactory:132`,
  `EnemyActor:42`, `SaveService:842`). The `by_dominant_trait` tables match it. Not a migration.
- **Morale tiers** — `inspired` / `steady` / `shaken` / `broken` remain simulation-internal by
  design (V2-EMOTION-002); the ten-tier `emotional_status` is the player-facing layer. Not a gap.

**Shape of the two real families.** Family one is *code stale, data complete*. Family two is
*code stale AND data stale* — and the two halves are stale in different places, which is why
neither a config audit nor a code audit alone would have found it.

---

## Story Dependency Order (Alignment Wave)

```
V2-MIG-001 (this doc) ✅ Done
  ├── V2-MIG-002  Save schema bridge (additive V2 roots + repair) ✅ Done
  ├── V2-PROG-001 Progression language rename (Storyweight / Standing / Step) ✅ Done
  ├── V2-PROG-002 Calling seam unification (calling_origin ambiguity) ✅ Done
  │     └── V2-PROG-003 Vector expansion (4 → 10 vectors) ✅ Done
  │           └── V2-PROG-004 V2 calling IDs (6 callings, save migration) ✅ Done
  │                 └── V2-PROG-005 Skill family foundation (Ward/Break/Veil/Path/Rite/Root) ✅ Done
  │                 └── V2-PROG-006 Maturity-expression seam (SmartnessTier → expression_band) ✅ Done
  │                       └── V2-PROG-004+ Standing milestone UI system (S3/S6/S9 flow)
  ├── V2-DIRECTIVE-001 Directive rewrite (Scout Carefully / Seek Signs) ✅ Done
  ├── V2-SANCTUM-001+  Building + Continuity system
  ├── V2-ECONOMY-001+  Economy expansion (Relics, Faith, Harmony, Favor)
  ├── V2-DIRECTIVE-001 Directive rewrite (Scout Carefully / Seek Signs) ✅ Done
  │     └── V2-STAGE-001 Exploration stage map foundation ✅ Done
  │           ├── V2-INTEL-001  Intel persistence + intel_clues ✅ Done
  │           ├── V2-INTEL-002  Full escape / scouting sacrifice mechanic
  │           ├── V2-STAGE-002  Full V2 objective taxonomy (Scout/Reveal, etc.)
  │           ├── V2-STAGE-003  NPC contact actor framework
  │           ├── V2-STAGE-004  Loot/money full outcomes
  │           └── V2-STAGE-101  Individual party units / roaming enemies
  ├── V2-EMOTION-001   Fear & Morale Readability ✅ Done
  │     └── V2-EMOTION-002 Unified ten-tier emotional_status + Whole-band leadership ✅ Done
  │           └── V2-SANCTUM-001 Bank/Continue fear & morale recovery ✅ Done
  └── V2-WEAVE-001     Foundation Thread recovery model ✅ Done
        (per-stage segments → Realm completion → Threads crystallize → sanctum.threads reserve)
        (Thread Reserve Strip in Sanctum, Recovery Cord in StageMap)
        └── V2-WEAVE-002 Foundation Weaving Rite loop ✅ Done
```

PROG-001 and MIG-002 can proceed in parallel. All others depend on MIG-002 being done first for save bridge coverage.

---

## Open Questions Before Implementation

1. **V2 calling IDs:** ✅ RESOLVED (V2-PROG-004). Final IDs: `okofor`, `onyamesu`, `aduro`, `sum_okwanfo`, `okomfo`, `kra_soro`. See `docs/calling-reference.md` for full reference.
2. **Virtue domain vector IDs:** ✅ RESOLVED (V2-MIG-002). Vector keys remain lowercase vector names (`vanguard`, `protector`, `seeker`, `pillar`, + 6 new ones in V2-PROG-003). They are NOT the virtue names. Save repair in V2-MIG-002 ensures `vector_scores: {}` exists per echo; key expansion to all 10 vectors is V2-PROG-003's job (alongside balance.json update).
3. ~~**Standing count:** GDD says "5–10 Standings total" — exact number needs locking before V2-PROG-004.~~ **✅ RESOLVED (GDD §11.7).** The question rested on a misquote: the GDD's "`5 to 10`" is **Steps per Standing** (§11.5), not the number of Standings. §11.7 sets the ceiling — Standing `3` = core technique, `6` = deepening, `9` = culmination. Nine is the maximum. Shipped as `data.maturity_expression.rank_strength_scale.max_rank = 9`, which `ProgressionService.is_rank_up_eligible()` has read since PR #63; before that it was hardcoded to 5 and Standings 6 and 9 were unreachable.
4. ~~**Threads reserve vs Thread items:** The relationship between stage-level recovery segments and full Thread items (Realm completion) needs one more clarity pass before V2-WEAVE-001.~~ **RESOLVED (V2-WEAVE-001 ✅ Done)** — stages contribute per-stage recovery segments (stored in `realm_recovery_segments`); full Threads crystallize only on Realm completion (1–3, always ≥1) and enter `sanctum.threads` reserve (cap=4). See CONVENTIONS.md `ThreadService` section for full API contract.
