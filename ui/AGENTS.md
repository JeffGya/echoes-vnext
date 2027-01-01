# ui/ — Agent Instructions

Snapshot renderer. It emits actions; only `AppRoot.gd` calls `dispatch()`. It never touches sim state. Contracts: `../CONVENTIONS.md` (find sections with `../docs/canon-index.md`).

---

## Visual-first player communication

- For every player-facing fact, first ask whether world behavior, composition,
  animation, posture, orientation, proximity, lighting, VFX, sound, portraits,
  icons, gauges, or persistent world change can communicate it. Text clarifies the
  visual read; it must not carry the whole system by default.
- Follow this information order: world behavior, spatial UI, compact contextual UI,
  then optional reference UI. Use more than one channel for important outcomes.
- Protect the current critical focus area and arrange supporting information along
  the player's eye flow. Show only what matters in the current context.
- Match visual weight to urgency. A non-actionable signal cannot look blocking, and
  routine information cannot compete with a major beat.
- Judge primary compositions at 1920×1080 and test worst-case density. A short glance
  should reveal participants, direction of change, next action, and unresolved state
  without reading every sentence.
- Apply these rules to all future work, not only Sanctum or prototype UI. Review
  `prototypes/sanctum_systems_exploration/SPEC.md`, section 29, when relevant.

## Absolute Rules for ui/

### Never access sim internals
```gdscript
# FORBIDDEN in any ui/ file
FlowContext.save_data          # no
SanctumService.get_roster()    # no
FlowRuntime.dispatch(action)   # no — emit action_requested; only AppRoot.gd calls dispatch()
SaveService.flush()            # no
```

### Never build UI structure in .gd
```gdscript
# FORBIDDEN
func _ready():
    var label = Label.new()
    label.text = "Hello"
    add_child(label)           # NO — build structure in .tscn

# CORRECT
@onready var _name_label: Label = %NameLabel   # defined in .tscn
func set_snapshot(snap):
    _name_label.text = snap["data"]["name"]    # only set values
```

### Only set values in .gd — never create or layout
Allowed in `.gd`: `.text`, `.modulate`, `.visible`, `.disabled`, `.value`, and responsive profile values (margins, columns, wrap widths, min/max sizes).
Forbidden in `.gd`: `Node.new()`, `add_child()`, `reparent()`, `StyleBoxFlat.new()` (except modal overlays with no persistent scene ref)

### Theme-first styling
- Reused visual treatments belong in `assets/theme/LivingTreeSystem.tres`, not as repeated per-scene overrides.
- When adding a new surface, first check whether an existing theme variation covers it.
- If it does not, add the smallest new variation needed for the current screen story and reuse it immediately.
- Do not rebuild the same card, badge, chip, or text treatment locally across multiple scenes.

---

## Screen Contract

Every bespoke screen extends `ScreenTemplate.gd`, implements `set_snapshot(snap: Dictionary)` and emits `action_requested(action: Dictionary)`. Per-row actions are emitted by the row component, never read from `snapshot.actions`.

New screen: build `XxxScreen.tscn` first (node tree, theme properties, `unique_name_in_owner` on referenced nodes), add `XxxScreen.gd` in `ui/screens/`, route it in the shell.

---

## Layout, sizing and layers

- The responsive base is 1280×720 landscape; desktop starts at 1600×900 and may resize down to a minimum layout of 1280×720 logical, with a check at 1920×1080 (decision D-39: the game never runs at 960×540)
- Responsive means profile recomposition, capped readable UI, and spatial surplus on wide views — not uniform root scaling or scroll containers everywhere
- **Final art lives in `assets/` (Jeff, 2026-12-04).** Copy final art to `assets/` when you implement it. Game code, scenes and resources load art only from `assets/`, never from `docs/` or `prototypes/`. Sources and concept art stay in `docs/` as reference. The export excludes `docs/` and `prototypes/`.
- **Relative sizing for all new UI (Jeff, 2026-12-04).** Size new UI blocks as a share of the logical screen height, with a stated floor and cap, not as fixed units. At every supported size (1280×720 and the 1920×1080 profile at minimum) check and record what the share must be. Responsiveness is part of the design from the start, not a later fix. Keep touch floors (48×48 for pressable things). Keep the share, floor and cap in a theme or config resource (ANSWERS #83), not hard-coded in a script. First use: the V2-WEAVE-003 Thread string (`docs/weave/v2-weave-003-plan.md`).
- Screens reserve safe edges and persistent bottom chrome; full-bleed spatial presentation may extend beyond the safe frame, actionable content may not
- AppRoot owns the single layer-40 blocking `ModalHost`; shell screens request modals by id and payload
- Blocking modal roots cover all chrome, stop underlying input, contain focus, and restore prior focus on dismissal
- Minimum target 48×48; primary CTA height 56; adjacent targets keep at least 8 units separation
- Canonical layers: world 0, screen 10, persistent chrome 20, non-modal transient 30, pickup details card and the stage's one `CauseTooltip` 31 (both in the `CardLayer` inside the combat board during the pickup event; above the bark layer, below the modal), blocking modal 40, recovery/debug 128
- Every shell-owned `CanvasLayer` must mirror inherited shell visibility so hidden Realm/Sanctum layers cannot draw or intercept input
- Safe zone: 16 logical units from screen edges. Preferred primary CTA 56×56.
- Test desktop resizing in a standalone game window. The editor's embedded game dock follows editor-dock sizing and proves nothing.

---

## Shells

| Shell | Snapshot types |
|---|---|
| `SanctumShell` | `flow.sanctum`, `flow.summon`, `flow.echo_party`, `flow.realm_select`, `flow.vow_manage`, `flow.weaving_rite` |
| `RealmShell` | `flow.stage_map`, `flow.stage`, `flow.stage_explore`, `flow.encounter`, `flow.keeper_trial`, `flow.pickup`, `flow.resolve` |

AppRoot routes on `snapshot.type` to a shell; the shell routes to a screen. Shell chrome is never put in snapshots:
- `SanctumShell` owns the inset BottomRail. It caches `nav.*` and `cta.*` from `flow.sanctum` in `_cached_nav`. Do not inject nav actions into other sanctum-family states.
- `RealmShell` owns the inset, capped EchoBar (88 logical units high). `_update_echo_bar(snap)` runs on every `set_snapshot()`. Do not render it in a screen.

**Inventory panels (V2-ITEM-001a) add no snapshot type, no flow state and no `snapshot.actions` slot.** The Sanctum panel
(rail button `InventoryButton` in `SanctumShell`) and the party pack panel (`InventoryPanels.tscn`, in `SanctumShell` and
`RealmShell`) are UI-local state. The party pack button and the path HUD pack button emit `ui.toggle_pack_panel`; the shell
intercepts it and never forwards it to `FlowRuntime`. Moves and discards are per-row actions
(`inventory.move.apply`, `inventory.discard.apply`), dispatched by the panel through `AppRoot` like any row action.

---

## Player-Facing Display Rules

- Show **Standing** not `rank`, **Step** not `level`, **Storyweight** not `xp_total`
- Show the calling by its display name, not the internal ID (callings: Okofor, Aduro, Onyamesu, Okomfo, Kra-Soro, Sum-Okwanfo; see `docs/calling-reference.md`)
- Show emotion as the projected `emotional_status` (radiant, whole, grounded, uncertain, hesitant, burdened, pressed, strained, fraying, hollow) through `EmotionPresentation.gd` — not raw morale or fear, and not the morale tier
- Never show internal `id` fields to the player (names, Standings and callings only)

---

## Stage Preview Warning

`flow.stage` is the stage preview entry into `StageExploreScreen`. Do NOT add:
- Party prep UI
- Skill selection
- unrelated pre-stage management

Pre-stage prep belongs on `StageMapScreen`. When in doubt, ask Jeff before adding anything to StageScreen.
