# res://ui/screens/venture/StageExploreScreen.gd
# Merged screen for both flow.stage (preview mode) and flow.stage_explore (explore mode).
# One Board TileMapLayer serves both modes; no scene swap occurs. The board, fog, situation markers
# and party token live in WorldLayer/BoardRoot, a CanvasLayer that follows the viewport camera.
#
# Preview mode  (snap.type == "flow.stage"):
#   The camera is off. BoardRoot is scaled and placed to fit the safe body; every situation is a grey
#   ?-circle at a fixed screen size; the directive overlay shows. Begin zooms BoardRoot x3, then emits
#   cta.start and the backend moves to flow.stage_explore.
#
# Explore mode (snap.type == "flow.stage_explore"):
#   BoardRoot sits centred on the world origin at scale 1 and the shared BoardCameraController
#   (ui/shared/BoardCamera.gd) shows it: tap to lock the party or a situation, tap empty board to go
#   FREE, drag to pan, wheel/pinch/Z to zoom. Advance locks the party; the camera follows it cell by
#   cell during the walk and stays locked after it.
#   Engagement popup offers "Enter" and "Pass"; Pass auto-advances to next situation.
#   Situation shapes differentiate type: combat=square, shrine=triangle, loot/money=diamond, other=circle.
#   Resolved objectives are gold; resolved encounters are grey.
#
# Contract (UI-001): set_snapshot / action_requested signal. No sim state access.

class_name StageExploreScreen
extends Control

const EmotionPresentation := preload("res://ui/components/EmotionPresentation.gd")
const BondAnswerMoment := preload("res://ui/screens/venture/BondAnswerMoment.gd")

signal action_requested(action: Dictionary)
signal modal_requested(modal_id: StringName, payload: Dictionary)
## The player pressed Advance. RealmShell dims the old stop mark.
signal advance_started
## A tap on the party token. RealmShell opens the why card.
signal why_requested
## A travel snapshot arrived. Fires before RealmShell draws the stop mark, so the mark can wait for its beat.
signal travel_started
## A stop beat is due: `&"mark"` (the glyph appears) or `&"pulse"` (the named Echo's portrait).
signal stop_beat(beat: StringName)
## A noticed hazard is released on the board. RealmShell pulses the card of the noticing Echo. The id is never shown.
signal hazard_noticed(echo_id: String)
## An unstable, binding or burning effect will fire in this walk. RealmShell holds every card's word from before.
signal hazard_effect_planned
## The effect fires now (push settled, or impact). RealmShell plays the dim pulse and the chip on every Echo card. It carries no
## hazard type: the chip shows the card's own status word.
signal hazard_effect_fired
## A beat of the moment after a bond stop answer (BondAnswerMoment), plus `end` (finished early) and `gone` (screen freed).
## RealmShell draws the card side; `answer` is data.bond_answer.
signal bond_answer_beat(beat: StringName, answer: Dictionary)

# ─── Tile constants ───────────────────────────────────────────────────────────
const _TILE_SOURCE_ID:    int      = 0
const _TILE_ATLAS_COORDS: Vector2i = Vector2i(0, 0)
# Padding around map_to_local() cell centres for the preview rect. Not derived from the atlas cell size.
const _TILE_VISUAL_LEFT := 64.0
const _TILE_VISUAL_TOP := 64.0
const _TILE_VISUAL_RIGHT := 64.0
const _TILE_VISUAL_BOTTOM := 32.0
const _CONTENT_EDGE := 16.0
const _CHROME_SEPARATION := 12.0
const _BOTTOM_HUD_HEIGHT := 100.0
const _TOP_HUD_HEIGHT := 56.0
const _TOP_HUD_SEPARATION := 12.0
const _TOP_HUD_COMPACT_WIDTH := 520.0
const _TOP_HUD_STANDARD_WIDTH := 620.0
const _TOP_HUD_WIDE_WIDTH := 720.0
const _DIRECTIVE_BADGE_WIDTH := 204.0
const _DIRECTIVE_BADGE_HEIGHT := 36.0
const _STAGE_INFO_COMPACT_HEIGHT := 96.0
const _STAGE_INFO_DEFAULT_HEIGHT := 96.0
const _STAGE_INFO_MAX_WIDTH := 1120.0
const _PREVIEW_INFO_SEPARATION := 16.0

# ─── Zoom tween constants (preview → explore transition) ─────────────────────
const _ZOOM_SCALE_MUL: float = 3.0

# ─── Explore camera zoom (same numbers as CombatBoardScreen; decisions.md #70, #71) ──────────
# min_zoom derives from the real board span so the whole board fits at full zoom-out.
const _ZOOM_FIT_FACTOR: float  = 0.90
const _ZOOM_MIN_FLOOR: float   = 0.05
const _ZOOM_MIN_CEILING: float = 0.35
const _ZOOM_MAX: float         = 2.2
const _ZOOM_DEFAULT: float     = 1.3
# Camera target ids. Any echo card and a tap on the party both mean the party.
const _PARTY_TARGET := "party"

# ─── Travel animation ─────────────────────────────────────────────────────────

# snapshot.presentation. A literal passed to _pres() is the fallback for a snapshot without the key.
var _presentation: Dictionary = {}

# ─── Cached actions ───────────────────────────────────────────────────────────
var _cached_start_action:   Dictionary = {}
var _cached_back_action:    Dictionary = {}
var _cached_stage_complete_action: Dictionary = {}
var _cached_advance_action: Dictionary = {}
var _cached_return_action:  Dictionary = {}
# The two answers of a waiting bond stop, from the snapshot's cta slots: choice id -> slot. Empty when no stop waits.
var _bond_actions: Dictionary = {}
var _cached_carry_preview:  Dictionary = {}
# The standoff card asked for the return confirmation: it opens once per request, not on every refresh.
var _return_confirm_opened := false
var _cached_overlay_action: Dictionary = {}
var _cached_ignore_action:  Dictionary = {}

# ─── Preview state ────────────────────────────────────────────────────────────
var _preview_scale:  float   = 1.0
var _preview_center: Vector2 = Vector2.ZERO
var _is_zooming:     bool    = false
var _preview_transition_tween: Tween = null
var _preview_fade_tween: Tween = null

# ─── Situation marker tracking ────────────────────────────────────────────────
var _situation_markers: Array = []

# ─── V2-STAGE-004 Phase 5 explore-bundle state ───────────────────────────────
# Previous-snapshot revealed situation ids, for reveal-flash diffing.
var _prev_revealed_ids: Dictionary = {}   # situation_id → true
# situation_id → SituationMarkerDraw node, rebuilt each explore render.
var _marker_by_sit_id: Dictionary = {}
# Choice actions authored per pending situation: choice_id → { situation_id, choice_id }.
var _choice_actions: Array = []
# Bark/snippet tween handles so travel updates can supersede stale ones.
var _snippet_tween: Tween = null
# V2-STAGE-004 P5 (playtest fix): last travel_snippet text actually presented, so an
# event-driven snippet (which now arrives on ANY explore snapshot, not just travel) is
# played exactly once even though FlowRuntime only clears explore_map["travel_snippet"]
# at the START of stage.advance_turn — non-advance rebuilds (dismiss_overlay, ignore,
# resolve_choice, engage, disengage_contact, etc.) call build_snapshot() directly and the
# field lingers unchanged, so without this guard the same line would replay on every
# subsequent non-advance re-render.
var _last_played_snippet: String = ""
# Baseline step budget for this turn (the diamonds the bar draws).
var _step_budget: int = 0
var _advance_pending: bool = false
# From a travel snapshot until the walk gives input back: a later snapshot must not enable Advance in the middle of it.
var _walk_holds_advance := false
# Type of the currently-pending situation, used to gate the pre-combat transition beat.
var _pending_sit_type: String = ""
# Ambush hand-off (D-98): the id the screen already engaged, the banner delay, and the input lock.
var _ambush_latch: String = ""
var _ambush_tween: Tween = null
var _ambush_locked: bool = false
var _ambush_sent: bool = false
# Combat-track situation types that warrant the pre-combat transition beat.
const _COMBAT_TRACK_TYPES := {
	"combat": true, "shrine": true, "recover": true, "protect": true,
	"endure": true, "pursue": true, "guide_spirit": true,
}

# ─── Travel animation state ───────────────────────────────────────────────────
var _last_party_col:          int        = -1
var _last_party_row:          int        = -1
var _travel_tween:            Tween      = null
var _stop_tween:              Tween      = null
var _cross_tween:             Tween      = null
# Beat times in seconds from the end of the walk; built per travel snapshot by _build_stop_plan().
var _stop_plan:               Dictionary = {}
# What the snapshot says about the Advance button; a walk holds it disabled until the walk ends.
var _advance_allowed:         bool       = true
var _pending_overlay_data:    Dictionary = {}
var _pending_overlay_actions: Dictionary = {}

# ─── Bond stop answer (D4-3) ──────────────────────────────────────────────────
var _moment := BondAnswerMoment.new()
var _answer: Dictionary = {}
# True while snapshots carry data.bond_answer: a refresh repeats it, and it plays once.
var _answer_seen := false
# Step diamonds spent after the answer. A refresh shows them again.
var _answer_spent := 0
var _answer_tending := false
var _answer_open_overlay := true
# A press that began while the moment ran finishes it and sends nothing.
var _swallow_advance := false
var _tend_tween: Tween

# ─── Board repaint guard ──────────────────────────────────────────────────────
# Single composite key that encodes every dimension that can change the painted
# board: realm_id · stage_id · terrain content hash · mode · walkable cell count
# · explored cell count. Any single change forces a clean repaint + fog rebuild.
# Using a content hash of the full terrain dict means different realms/reruns with
# the same walkable-cell count (but different island shapes) always get a fresh
# paint, eliminating the cross-realm/cross-rerun stale-board bug (Finding 1).
var _last_paint_key: String = ""

# ─── Hazard beats (V2-STAGE-010 U4) ───────────────────────────────────────────
# Board cell key "col,row" -> true while a beat has not released the cell: the board shows the old tile there.
var _held: Dictionary = {}
# Beats of the walk that no tween callback has released yet.
var _pending_beats: Array = []
# Cell key -> seconds of the reveal before the party enters it, for the missed beats of this walk.
var _beat_lead: Dictionary = {}
# Tween steps that enter a hazard cell known from an earlier Advance: the step is lengthened like a missed one, with no reveal.
var _known_steps: Dictionary = {}
# Cell key -> true while a known untriggered binding cell still shows the relaxed frame, until the party enters it.
var _relaxed: Dictionary = {}
# Board cell key -> atlas coord of the resolved hazard tile, from the latest snapshot, before any held cell.
var _hazard_final: Dictionary = {}
# The turn_count whose beat set has played. hazard_beats persist until the next Advance (D-19).
var _beats_turn: int = -1
# One tween and one cell key per pooled slot of HazardFx. A slot is free when its key is "".
var _fx_tweens: Array = []
var _fx_keys: Array = []
# What the party token does in the walk being built (BoardHazardCue.token_plan), and whether this walk plays it. A walk that
# does not play it (replay, reduced motion) still treats the slip as a push, but jumps.
var _token_plan: Dictionary = {}
var _token_play := false
# True from hazard_effect_planned until hazard_effect_fired, so the effect fires once per walk.
var _fx_pending := false
# [cell, step] of an unstable hit with no side cell: its camera shake plays when the walk ends. Empty when none.
var _end_shake: Array = []
# While a push plays, the camera follows `_cam_focus` (board-local) instead of the token: it lingers on the hazard cell.
var _cam_hold := false
var _cam_focus := Vector2.ZERO

# ─── @onready refs ────────────────────────────────────────────────────────────
# WorldLayer.follow_viewport_enabled (in the .tscn) is what lets the Camera2D move the board.
# Without it the camera changes only the viewport canvas transform, which a CanvasLayer ignores.
@onready var _world_layer:        CanvasLayer    = $WorldLayer
# Content is centred on the world origin in explore mode, because the camera bounds are symmetric about it.
@onready var _board_root:         Node2D         = %BoardRoot
@onready var camera:              BoardCameraController = %BoardCamera
@onready var _board:              TileMapLayer   = %Board
@onready var _fog_layer:          TileMapLayer   = %FogLayer
# V2-COMBAT-003 terrain commit 4 (decision 16) — a bridge is its own tile. A CHILD of Board,
# so it inherits every pan/zoom/preview transform with no sync code, and it draws a tinted
# overlay ON TOP of the ordinary ground tile rather than replacing it. FogLayer is a later
# SIBLING of Board, so fog still darkens a bridge exactly as it darkens any other ground.
# The tint is a PLACEHOLDER for the real bridge art.
@onready var _bridge_layer:       TileMapLayer   = %BridgeLayer
@onready var _situation_layer:    Node2D         = %SituationLayer
# Preview-mode marker templates (Control nodes)
@onready var _hidden_template:    Control        = %HiddenMarkerTemplate
@onready var _revealed_template:  Control        = %RevealedMarkerTemplate
@onready var _resolved_template:  Control        = %ResolvedMarkerTemplate
@onready var _party_layer:        Node2D         = %PartyTokenLayer
# Board-local ghost trail, a child of Board so ghosts stay glued to the terrain.
@onready var _ghost_layer:        Node2D         = %GhostFootprintLayer
# Hidden, pooled Slot nodes authored in the scene. The script sets texture region, position, modulate and visible only.
@onready var _hazard_fx:          Node2D         = %HazardFx
@onready var _hud_strip:          PanelContainer = $HudStrip
@onready var _hud_vignette:       TopLeftVignette = %HudVignette
@onready var _pack_hud:           Control        = %PackHudButton
@onready var _turn_label:         Label          = %TurnLabel
@onready var _objectives_label:   Label          = %ObjectivesLabel
@onready var _party_state_label:  Label          = %PartyStateLabel
@onready var _stage_complete_btn: Button         = %StageCompleteButton
@onready var _advance_btn:        Button         = %AdvanceButton
@onready var _advance_icon:       ButtonPairIcon = %AdvancePairIcon
@onready var _return_btn:         Button         = %ReturnButton
@onready var _bar_slot:           Control        = %BarSlot
@onready var _begin_btn:          Button         = %BeginButton
@onready var _bottom_hud_region:  Control        = %BottomHudRegion
@onready var _action_bar:         HBoxContainer  = %ActionBar
@onready var _stage_info:         PanelContainer = $StageInfoPanel
@onready var _stage_title:        Label          = %StageTitleLabel
@onready var _obj_title:          Label          = %ObjectiveTitleLabel
@onready var _directive_label:    Label          = %DirectiveLabel
@onready var _preview_info_scroll: ScrollContainer = %PreviewInfoScroll
@onready var _info_columns:       HBoxContainer  = %InfoColumns
@onready var _stage_summary:      VBoxContainer  = %StageSummary
@onready var _vow_summary:        VBoxContainer  = %VowSummary
@onready var _vow_proverb_label:  Label          = %VowProverbLabel
@onready var _vow_hint_label:     Label          = %VowConditionLabel
@onready var _back_btn:           Button         = %BackButton
@onready var _sit_overlay:          PanelContainer = $SituationOverlay
@onready var _sit_header_label:     Label          = %SituationHeaderLabel
@onready var _sit_type_label:       Label          = %SituationTypeLabel
@onready var _sit_result_label:     Label          = %SituationResultLabel
@onready var _intel_clue_label:     Label          = %IntelClueLabel
@onready var _enemy_estimate_label: Label          = %EnemyEstimateLabel
@onready var _dismiss_btn:          Button         = %DismissButton
@onready var _ignore_btn:           Button         = %IgnoreButton
@onready var _directive_overlay:  Control        = %DirectiveSelectOverlay

# ─── V2-STAGE-004 Phase 5 explore-bundle refs ────────────────────────────────
@onready var _step_budget_row:    HBoxContainer  = %StepBudgetRow
@onready var _step_progress_bar:  Control        = %StepProgressBar
@onready var _directive_badge:    PanelContainer = %DirectiveBadge
@onready var _travel_snippet_lbl: Label          = %TravelSnippetLabel
@onready var _bond_notice:        PathNotice     = %BondNotice
@onready var _bark_layer:         Control        = %BarkPopupLayer
@onready var _choice_container:   VBoxContainer  = %ChoiceButtonsContainer
@onready var _choice_btn_0:       Button         = %ChoiceButton0
@onready var _choice_btn_1:       Button         = %ChoiceButton1
@onready var _transition_flash:   ColorRect      = %TransitionFlash
@onready var _transient_layer:    CanvasLayer    = $TransientLayer
@onready var _choice_bar:         BondChoiceBar  = %BondChoiceBar

# ─── Contact conversation @onready refs ──────────────────────────────────────
@onready var _dim_overlay:             ColorRect      = $DimOverlay
@onready var _contact_panel:           PanelContainer = $ContactPanel
@onready var _npc_zone:                PanelContainer = %NPCZone
@onready var _npc_role_badge:          Label          = %NPCRoleBadge
@onready var _npc_name_label:          Label          = %NPCNameLabel
@onready var _npc_disposition_lbl:     Label          = %NPCDispositionLabel
@onready var _npc_line_label:          Label          = %NPCLineLabel
@onready var _npc_reaction_label:      Label          = %NPCReactionLabel
@onready var _turn_counter_label:      Label          = %TurnCounterLabel
@onready var _disengage_btn:           Button         = %DisengageButton
@onready var _echo_chips_container:    HBoxContainer  = %EchoChipsContainer
@onready var _confirm_selection_btn:   Button         = %ConfirmSelectionButton

# ─── Contact conversation state ───────────────────────────────────────────────
var _contact_disengage_action:  Dictionary = {}
var _contact_speak_actions:     Dictionary = {}   # echo_id → action dict
var _contact_consult_action:    Dictionary = {}
var _picker_selected_ids:       Array      = []   # consultation picker selection
var _picker_chip_nodes:         Dictionary = {}   # echo_id → chip PanelContainer
var _is_picker_mode:            bool       = false
var _layout: Dictionary = {}
var _current_mode: StringName = &""
var _current_map_size: Vector2i = Vector2i.ZERO

# ─── Board camera state ───────────────────────────────────────────────────────
# Tells a board tap from a drag from a pinch (explore mode only).
var _pointer := BoardPointerTracker.new()
# Unscaled visual extent of the painted board in pixels.
var _board_span_px: Vector2 = Vector2(1280.0, 640.0)
var _party_cell: Vector2i = Vector2i(-1, -1)
# situation_id → cell, for the revealed situations of the latest explore snapshot.
var _situation_cells: Dictionary = {}
# Keeps the icon's room on the button; %AdvancePairIcon draws the pause beside the word.
const _BLANK_ICON := preload("res://ui/components/ButtonPairIconBlank.tres")
@onready var _advance_text: String = _advance_btn.text
var _last_bark_anchor: Vector2 = Vector2.INF

# ─────────────────────────────────────────────────────────────────────────────

func _ready() -> void:
	_fx_tweens.resize(_hazard_fx.get_child_count())
	_fx_keys.resize(_hazard_fx.get_child_count())
	_fx_keys.fill("")
	_pointer.tap.connect(_on_pointer_tap)
	_pointer.drag_pan.connect(camera.drag_pan)
	_hidden_template.visible   = false
	_revealed_template.visible = false
	_resolved_template.visible = false
	_sit_overlay.visible       = false
	_ignore_btn.visible        = false
	_directive_overlay.visible = false

	_dim_overlay.visible           = false
	_contact_panel.visible         = false
	_npc_reaction_label.visible    = false
	_confirm_selection_btn.visible = false

	# V2-STAGE-004 Phase 5 explore-bundle nodes start hidden; shown by data when present.
	_step_budget_row.visible    = false
	_directive_badge.visible    = false
	_travel_snippet_lbl.visible = false
	_choice_container.visible   = false
	_choice_btn_0.visible       = false
	_choice_btn_1.visible       = false
	_transition_flash.modulate  = Color(1, 1, 1, 0)
	_choice_btn_0.pressed.connect(_on_choice_pressed.bind(0))
	_choice_btn_1.pressed.connect(_on_choice_pressed.bind(1))

	_stage_complete_btn.pressed.connect(_on_stage_complete_pressed)
	_advance_btn.pressed.connect(_on_advance_pressed)
	_advance_btn.button_down.connect(func() -> void: _swallow_advance = _moment.running())
	_return_btn.pressed.connect(_on_return_pressed)
	_choice_bar.answered.connect(_on_bond_answered)
	_action_bar.item_rect_changed.connect(_place_choice_bar)
	_bar_slot.item_rect_changed.connect(_place_choice_bar)
	for neighbour: Control in [_hud_strip, _pack_hud, _directive_badge]:
		neighbour.item_rect_changed.connect(_replace_bond_notice)
	_pack_hud.set_on_dark(true)
	_pack_hud.toggle_requested.connect(func() -> void:
		if not _ambush_locked:
			action_requested.emit({ "type": "ui.toggle_pack_panel" }))
	_begin_btn.pressed.connect(_on_begin_pressed)
	_back_btn.pressed.connect(_on_back_pressed)
	_dismiss_btn.pressed.connect(_on_dismiss_pressed)
	_ignore_btn.pressed.connect(_on_ignore_pressed)
	_directive_overlay.action_requested.connect(_on_overlay_action)
	_disengage_btn.pressed.connect(_on_disengage_pressed)
	_confirm_selection_btn.pressed.connect(_on_confirm_selection_pressed)
	visibility_changed.connect(_sync_world_visibility)
	visibility_changed.connect(_end_bond_answer_when_hidden)
	_sync_world_visibility()

func set_layout(layout: Dictionary) -> void:
	if not _layout.is_empty() and layout.get("logical_size") != _layout.get("logical_size"):
		finish_bond_answer()
	_layout = layout.duplicate(true)
	_apply_responsive_layout()
	_place_choice_bar()
	# Preview is a fit-to-safe-body composition, so live profile changes refit it.
	if _current_mode == &"preview" and _current_map_size.x > 0 and _current_map_size.y > 0:
		_build_preview(_current_map_size.x, _current_map_size.y)
	elif _current_mode == &"explore" and camera != null:
		# The viewport may have changed, and min_zoom depends on it. The camera keeps its world point
		# and the player's zoom.
		var min_zoom := _min_zoom_for_span(_board_span_px)
		camera.configure_zoom_range(min_zoom, _ZOOM_MAX, clampf(camera.zoom.x, min_zoom, _ZOOM_MAX))
		camera.reclamp()
	# Last: a layout can arrive before the nodes, and the refit above must still run.
	_replace_bond_notice()


# The bark bubble is screen-space, so it follows the token only if it is re-anchored when the token
# or the camera moves.
func _process(_delta: float) -> void:
	if _current_mode != &"explore" or _bark_layer == null or not is_visible_in_tree():
		return
	# The party token walks cell by cell, so a lock follows the drawn token each frame.
	_push_camera_follow_target()
	var anchor := _party_bark_anchor()
	if anchor == _last_bark_anchor:
		return
	_last_bark_anchor = anchor
	_bark_layer.call("update_actor_positions", { "party": anchor })


# ─── Bespoke Screen Contract ─────────────────────────────────────────────────

func _pres(key: String, fallback: float) -> float:
	var v: Variant = _presentation.get(key, fallback)
	return float(v) if v is int or v is float else fallback


func set_snapshot(snap: Dictionary) -> void:
	# The new snapshot draws its own popups, so the old moment opens none.
	finish_bond_answer(false)
	var snap_type := str(snap.get("type", ""))
	var data: Dictionary    = snap.get("data", {})
	var pres_v: Variant = data.get("presentation", {})
	_presentation = pres_v if pres_v is Dictionary else {}
	var shake_v: Variant = data.get("camera_shake_cfg", {})
	if camera != null:
		camera.shake_cfg = shake_v if shake_v is Dictionary else {}
	_advance_pending = false
	var actions: Dictionary = snap.get("actions", {})
	if _ambush_running() and StageAmbushHandoff.ambush_id(data, actions) != _ambush_latch:
		_cancel_ambush_handoff()
	if _ambush_sent:
		# The engage did not leave this screen: the first snapshot after it removes the banner.
		_ambush_sent = false
		_travel_snippet_lbl.visible = false

	match snap_type:
		"flow.stage":
			_enter_preview_mode(data, actions)
		_:  # flow.stage_explore
			_enter_explore_mode(data, actions)


# ─── Preview mode ─────────────────────────────────────────────────────────────

func _enter_preview_mode(data: Dictionary, actions: Dictionary) -> void:
	_cancel_preview_transition()
	_is_zooming = false
	_current_mode = &"preview"
	_answer_seen = false
	# Coming back to preview means the next explore entry is a first entry again.
	_last_party_col = -1
	_last_party_row = -1
	_pointer.reset()
	_bond_actions = {}
	_choice_bar.dismiss()
	_party_layer.call("set_waiting", false)
	_sync_world_visibility()
	_stage_info.modulate = Color.WHITE
	_stage_info.mouse_filter = Control.MOUSE_FILTER_STOP
	_back_btn.modulate = Color.WHITE
	_back_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_responsive_layout()

	# Clear any lingering travel ghosts when returning to the (non-scrolling) preview.
	if _ghost_layer != null:
		_ghost_layer.call("clear_all")

	var cols := int(data.get("map_width",  30))
	var rows := int(data.get("map_height", 30))
	_current_map_size = Vector2i(cols, rows)
	_fill_board(cols, rows, data, "preview")
	_build_preview(cols, rows)

	var raw_sits: Variant = data.get("map_situations", [])
	var map_sits: Array   = raw_sits if raw_sits is Array else []
	_rebuild_situations_preview(map_sits)

	var entry_v: Variant    = data.get("map_entry_pos", { "col": 0, "row": 0 })
	var entry: Dictionary   = entry_v if entry_v is Dictionary else { "col": 0, "row": 0 }
	var entry_local: Vector2 = _board.map_to_local(Vector2i(int(entry.get("col", 0)), int(entry.get("row", 0))))
	_party_layer.call("set_token_scale", 1.0 / maxf(_board_root.scale.x, 0.0001))
	_party_layer.call("init_position", entry_local)

	_stage_title.text = str(data.get("stage_name", "Stage"))
	var obj_count := int(data.get("objective_count", 0))
	_obj_title.text   = "%d Objective%s" % [obj_count, "s" if obj_count != 1 else ""]
	var dir_v: Variant      = data.get("directive", {})
	var dir_data: Dictionary = dir_v if dir_v is Dictionary else {}
	_directive_label.text   = "Directive: " + _active_directive_label(dir_data)

	var av_sf_v: Variant = data.get("active_vow", {})
	var av_sf: Dictionary = av_sf_v if av_sf_v is Dictionary else {}
	var _sf_twi := str(av_sf.get("proverb_twi", ""))
	var _sf_en  := str(av_sf.get("proverb_en", ""))
	var has_proverb := not av_sf.is_empty() and (not _sf_twi.is_empty() or not _sf_en.is_empty())
	_vow_proverb_label.text = (
		"%s — \"%s\"" % [_sf_twi, _sf_en]
		if not _sf_twi.is_empty()
		else '"%s"' % _sf_en
	)
	_vow_proverb_label.visible = has_proverb
	var _sf_status := str(av_sf.get("condition_status", "none"))
	var _sf_hint   := str(av_sf.get("condition_hint", ""))
	var has_condition := _sf_status != "none" and not _sf_hint.is_empty()
	_vow_hint_label.text = _sf_hint
	_vow_hint_label.visible = has_condition
	_vow_summary.visible = has_proverb or has_condition

	var start_v: Variant = actions.get("cta.start", {})
	_cached_start_action = start_v if start_v is Dictionary else {}
	var back_v: Variant  = actions.get("nav.back", {})
	_cached_back_action  = back_v if back_v is Dictionary else {}

	_hud_strip.hide()
	_hud_vignette.hide()
	_pack_hud.hide()
	_hud_strip.modulate = Color.WHITE
	_hud_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_complete_btn.hide()
	_advance_btn.hide()
	_return_btn.hide()
	_bar_slot.hide()
	_begin_btn.show()
	_begin_btn.disabled = _cached_start_action.is_empty()
	_stage_info.show()
	_back_btn.show()
	_begin_btn.grab_focus()
	_sit_overlay.hide()
	_ignore_btn.visible = false

	# Phase 5 explore-only chrome is hidden in preview; reset reveal-diff so the first
	# explore render pops newly-revealed markers correctly.
	_step_budget_row.hide()
	_directive_badge.hide()
	_travel_snippet_lbl.hide()
	if _bond_notice != null:
		_bond_notice.clear()
	_choice_container.visible = false
	_transition_flash.modulate = Color(1, 1, 1, 0)
	_prev_revealed_ids = {}
	_last_played_snippet = ""
	if _bark_layer != null:
		_bark_layer.call("clear_all")

	if not dir_data.is_empty():
		_directive_overlay.hide()
		modal_requested.emit(&"realm.directive", {
			"directive": dir_data.duplicate(true),
		})

	# modulate on this Control does not reach the WorldLayer, so the board fades with it.
	modulate = Color(1, 1, 1, 0)
	_board_root.modulate = Color(1, 1, 1, 0)
	if _preview_fade_tween != null and _preview_fade_tween.is_valid():
		_preview_fade_tween.kill()
	_preview_fade_tween = create_tween()
	_preview_fade_tween.set_parallel(true)
	var fade := _pres("preview_fade_seconds", 0.25)
	_preview_fade_tween.tween_property(self, "modulate", Color(1, 1, 1, 1), fade)
	_preview_fade_tween.tween_property(_board_root, "modulate", Color(1, 1, 1, 1), fade)


# ─── Explore mode ─────────────────────────────────────────────────────────────

func _enter_explore_mode(data: Dictionary, actions: Dictionary) -> void:
	_cancel_preview_transition()
	var bond_pending := not _dict_or_empty(data.get("bond_interrupt", {})).is_empty()
	var answer := _dict_or_empty(data.get("bond_answer", {}))
	var new_answer := not answer.is_empty() and not _answer_seen
	_answer_seen = not answer.is_empty()
	if new_answer:
		_answer = answer
		_choice_bar.fade_out(_pres("reduced_motion_fade_seconds", 0.15) if StopMarkMotion.reduced else _pres("bond_answer_bar_fade_seconds", 0.2))
	if not bond_pending:
		_bond_actions = {}
		_choice_bar.dismiss()
		_party_layer.call("set_waiting", false)
	_current_mode = &"explore"
	_stage_info.hide()
	_stage_info.modulate = Color.WHITE
	_stage_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_btn.hide()
	_back_btn.modulate = Color.WHITE
	_back_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _begin_btn.has_focus():
		_begin_btn.release_focus()
	if _back_btn.has_focus():
		_back_btn.release_focus()
	var cols := int(data.get("map_width",  30))
	var rows := int(data.get("map_height", 30))
	_current_map_size = Vector2i(cols, rows)

	var ppos_v: Variant    = data.get("party_pos", { "col": 0, "row": 0 })
	var ppos: Dictionary   = ppos_v if ppos_v is Dictionary else { "col": 0, "row": 0 }
	var pcol := int(ppos.get("col", 0))
	var prow := int(ppos.get("row", 0))

	var party_cell := Vector2i(pcol, prow)
	var prev_cell := Vector2i(_last_party_col, _last_party_row)
	var is_first_entry := (_last_party_col < 0)
	# Go back moves the party (D-141): that is the answer's walk, not an Advance.
	var is_travel := (not is_first_entry) and party_cell != prev_cell and answer.is_empty()
	# Before the board is painted: a hit hazard stays an old tile until its beat releases it.
	_plan_hazard_beats(data, is_travel)
	_fill_board(cols, rows, data, "explore")
	_last_party_col = pcol
	_last_party_row = prow
	_party_cell = party_cell

	_board_root.modulate = Color.WHITE
	_frame_world()
	_party_layer.call("set_token_scale", 1.0)
	_sync_world_visibility()
	var party_local := _board.map_to_local(party_cell)
	var party_world := _board.to_global(party_local)

	# First entry (from preview, and after every combat that rebuilt this screen): centre on the
	# party at the default zoom, FREE.
	if is_first_entry:
		camera.deselect()
		camera.configure_zoom_range(_min_zoom_for_span(_board_span_px), _ZOOM_MAX, _ZOOM_DEFAULT)
		camera.position = party_world
		camera.reclamp()

	var sits_v: Variant   = data.get("situations", [])
	var situations: Array = sits_v if sits_v is Array else []
	_rebuild_situations(situations)

	if is_travel:
		_ambush_latch = ""
		if _travel_tween != null and _travel_tween.is_valid():
			_travel_tween.kill()
		_cut_effects()
		_stop_plan = _build_stop_plan(data)
		travel_started.emit()
		_walk_holds_advance = true

		# An Advance locks the camera on the party. The lock stays after the walk, until the player
		# taps away.
		camera.select(_PARTY_TARGET)

		# V2-COMBAT-002 slice 5: traveled_path is DESTINATIONS ONLY (one entry per cell entered,
		# origin excluded); the departure cell arrives separately as traveled_origin.
		var tp_v: Variant = data.get("traveled_path", [])
		var traveled_path: Array = tp_v if tp_v is Array else []
		var to_v: Variant = data.get("traveled_origin", {})
		var traveled_origin: Dictionary = to_v if to_v is Dictionary else {}
		var origin_cell := prev_cell
		if not traveled_origin.is_empty():
			origin_cell = Vector2i(int(traveled_origin.get("col", 0)), int(traveled_origin.get("row", 0)))
		var origin_local := _board.map_to_local(origin_cell)
		_party_layer.call("init_position", origin_local)

		# The tween only sequences the walk: the party token, the follow target, the ghost trail and
		# the step diamonds. It never writes the camera, so it cannot fight the camera's own follow.
		_travel_tween = create_tween()
		var walk_seconds := _pres("walk_seconds", 0.5)
		var seg_total := maxi(traveled_path.size(), 1)
		# The plan comes first: _beats_at reads it to place the beat on the slip cell.
		var known_v: Variant = data.get("known_hazards", [])
		var why_hz_v: Variant = data.get("travel_why", {})
		var hazard_note := str((why_hz_v as Dictionary).get("hazard_note", "")) if why_hz_v is Dictionary else ""
		_token_plan = BoardHazardCue.token_plan(traveled_path, known_v if known_v is Array else [], hazard_note)
		_plan_effect_feedback(why_hz_v if why_hz_v is Dictionary else {}, traveled_path, known_v if known_v is Array else [])
		var holds := _beat_holds(seg_total)
		var hold_total := 0.0
		for h in holds.values():
			hold_total += float(h)
		var is_push: bool = _token_plan["push"]
		var token_seconds := 0.0
		var walk_total := walk_seconds
		_add_beat_release(0, seg_total, holds)
		if traveled_path.size() >= 1:
			var seg_count: int = traveled_path.size()
			# The slip is a push, not a walked step: the walk time is shared by the cells the party walks.
			var base_dur: float = walk_seconds / float(maxi(seg_count - (1 if is_push else 0), 1))
			var entering: Array = []
			for i in range(seg_count):
				entering.append(not (is_push and i == seg_count - 1) and (_has_missed_beat_at(i + 1, seg_total) or _known_steps.has(i + 1)))
			var seg_durs := BoardHazardCue.segment_seconds(base_dur, entering, is_push, _presentation)
			walk_total = 0.0
			for d in seg_durs:
				walk_total += d
			for _seg_i in range(seg_count):
				var seg_dur: float = seg_durs[_seg_i]
				var step_v: Variant = traveled_path[_seg_i]
				var step: Dictionary = step_v if step_v is Dictionary else {}
				var step_local: Vector2 = _board.map_to_local(
					Vector2i(int(step.get("col", 0)), int(step.get("row", 0)))
				)
				# Board-local pixel of the cell this segment vacates, dropped as a ghost when the
				# segment completes.
				var vacated_cell := origin_cell
				if _seg_i > 0:
					var prior_v: Variant = traveled_path[_seg_i - 1]
					var prior: Dictionary = prior_v if prior_v is Dictionary else {}
					vacated_cell = Vector2i(int(prior.get("col", 0)), int(prior.get("row", 0)))
				var vacated_local: Vector2 = _board.map_to_local(vacated_cell)
				if is_push and _seg_i == seg_count - 1:
					var hz_beats_v: Variant = data.get("hazard_beats", [])
					token_seconds += _add_push(step_local, BoardHazardCue.is_trapped(hz_beats_v if hz_beats_v is Array else [], _token_plan["from"]), _seg_i)
				else:
					_travel_tween.tween_callback(_on_travel_segment.bind(step_local, seg_dur))
					if entering[_seg_i]:
						_add_approach(_seg_i + 1, seg_total, seg_dur)
					else:
						_travel_tween.tween_interval(seg_dur)
					_travel_tween.tween_callback(_on_step_consumed.bind(_seg_i + 1))
				_travel_tween.tween_callback(_drop_travel_ghost.bind(vacated_local))
				_add_beat_release(_seg_i + 1, seg_total, holds)
				if is_push and _seg_i == seg_count - 1:
					token_seconds += _add_camera_catchup(step_local)
				if _token_play and _seg_i + 1 == int(_token_plan.get("impact_step", -1)):
					var wait := BoardHazardCue.binding_shake_wait(_presentation) if _token_plan["impact"] == "binding" and (_beat_lead.has("%d,%d" % [int(step.get("col", 0)), int(step.get("row", 0))]) or _relaxed.has("%d,%d" % [int(step.get("col", 0)), int(step.get("row", 0))])) else 0.0
					token_seconds += _add_token_impact(str(_token_plan["impact"]), wait, Vector2i(int(step.get("col", 0)), int(step.get("row", 0))), _seg_i + 1)
		else:
			# Fallback: one straight segment (no path data or single-cell move).
			_travel_tween.tween_callback(_on_travel_segment.bind(party_local, walk_seconds))
			_travel_tween.tween_interval(walk_seconds)
			_travel_tween.tween_callback(_on_step_consumed.bind(1))
			_add_beat_release(1, seg_total, holds)

		# Travel-beat presentation: ghost-text snippet + party-token speech bubble. The snippet waits
		# for the last stop beat.
		_maybe_play_travel_snippet(str(data.get("travel_snippet", "")), walk_total + hold_total + token_seconds + float(_stop_plan["snippet_at"]))
		_play_travel_bark(data)
		_travel_tween.tween_callback(_begin_stop_beats)

		# The mark lands first: an overlay opens when the stop beats end, and never before the hold.
		if _explore_requests_modal(data, actions) or bond_pending:
			_travel_tween.tween_interval(maxf(_pres("overlay_hold_seconds", 0.0), float(_stop_plan["ready_at"])))
		_pending_overlay_data    = data
		_pending_overlay_actions = actions
		_travel_tween.finished.connect(_apply_pending_overlay, CONNECT_ONE_SHOT)
	else:
		# Parked/idle refresh — no travel this snapshot; bar shows full budget. The camera keeps
		# the view the player has (a locked camera keeps following its target).
		if not _is_travelling():
			_party_layer.call("init_position", party_local)
		_pending_overlay_data    = {}
		_pending_overlay_actions = {}
		# V2-STAGE-004 P5 (playtest fix): Anansi snippets are event-driven and can arrive
		# on a non-travel snapshot (notably the stage first-entry render). Gate through
		# _maybe_play_travel_snippet so it still presents here — not just during travel —
		# while the exactly-once guard skips lingering/unchanged text on later rebuilds.
		_maybe_play_travel_snippet(str(data.get("travel_snippet", "")))
		# A snapshot in the middle of a walk replaces what the walk's end will show. A popup or an ambush that comes with
		# the answer waits for the ready beat.
		if _is_travelling() or (new_answer and (_explore_requests_modal(data, actions) or not _ambush_to_handle(data, actions).is_empty())):
			_pending_overlay_data = data
			_pending_overlay_actions = actions
		else:
			_apply_overlay_from(data, actions)
	_push_camera_follow_target()

	# ── V2-STAGE-004 Phase 5: directive badge (HUD) ──────────────────────────
	# Data-driven {id,label}; badge hides itself when the field is absent/empty.
	var dir_snap_v: Variant  = data.get("directive", {})
	var dir_snap: Dictionary = dir_snap_v if dir_snap_v is Dictionary else {}
	_directive_badge.call("set_directive", dir_snap)

	# Step row: baseline diamonds, every step the Advance cannot use crossed out. The walk dims them
	# tile by tile; on a travel snapshot the crosses appear in the stop beat.
	var spent_before := int(_step_progress_bar.call("spent"))
	_step_budget = int(data.get("step_budget", 0))
	if _step_budget > 0:
		_step_budget_row.visible = true
		# set_budget clears the spent steps and shows the crosses: a walk in progress keeps its row.
		if is_travel or not _is_travelling():
			_step_progress_bar.call("set_budget", _step_budget, _step_counts(data)[2])
		if is_travel and float(_stop_plan.get("cross_at", -1.0)) >= 0.0:
			_step_progress_bar.call("hide_crosses")
	else:
		_step_budget_row.visible = false
	# The steps walked stay marked after the answer, one fewer after the step back (mockup X.ST.set(3)).
	if new_answer:
		_answer_spent = maxi(spent_before - (0 if _dict_or_empty(answer.get("step", {})).is_empty() else 1), 0)
		_step_progress_bar.call("set_spent", spent_before)
	elif not answer.is_empty():
		_step_progress_bar.call("set_spent", _answer_spent)

	_turn_label.text       = "Turn %d" % int(data.get("turn_count", 0))
	_objectives_label.text = "Objectives: %d / %d" % [
		int(data.get("objectives_found", 0)),
		int(data.get("objectives_total", 0)),
	]
	_party_state_label.text = str(data.get("party_state", "exploring")).capitalize()

	var adv_v: Variant   = actions.get("cta.advance_turn", {})
	var adv: Dictionary  = adv_v if adv_v is Dictionary else {}
	_advance_allowed = not bool(adv.get("disabled", false))
	_ambush_locked = not _ambush_to_handle(data, actions).is_empty()
	_advance_btn.disabled = not _advance_allowed or is_travel or _ambush_locked or (_walk_holds_advance and _is_travelling())
	_return_btn.disabled = _ambush_locked or bond_pending
	_answer_tending = bool(data.get("tending", false))
	# During the answer's moment the button reads Advance; "Rest here" arrives with the ready beat (mockup v4).
	_show_advance_state(bond_pending, _answer_tending and not new_answer)
	_cached_advance_action = { "type": "stage.advance_turn" }
	_cached_return_action  = { "type": "stage.return_home" }
	_cached_carry_preview  = _dict_or_empty(data.get("carry_home_preview", {}))

	# Stage Complete button — shown when all required objectives are done.
	var sc_v: Variant = actions.get("cta.proceed_to_stage_map", {})
	_cached_stage_complete_action = sc_v if sc_v is Dictionary else {}
	_stage_complete_btn.visible = not _cached_stage_complete_action.is_empty()

	_hud_strip.modulate = Color.WHITE
	_hud_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_strip.show()
	_hud_vignette.show()
	var inventory_v: Variant = data.get("inventory", {})
	_pack_hud.visible = inventory_v is Dictionary and not (inventory_v as Dictionary).is_empty()
	if _pack_hud.visible:
		_pack_hud.set_inventory(inventory_v as Dictionary)
	_stage_complete_btn.show() if not _cached_stage_complete_action.is_empty() else _stage_complete_btn.hide()
	_advance_btn.show()
	_return_btn.show()
	_bar_slot.show()
	_begin_btn.hide()
	_stage_info.hide()
	_back_btn.hide()
	_directive_overlay.hide()
	_apply_responsive_layout()
	_sync_return_confirm(data)
	if not new_answer and not _explore_requests_modal(data, actions):
		if _stage_complete_btn.visible and not _stage_complete_btn.disabled:
			FocusReturn.give(_stage_complete_btn)
		elif _advance_btn.visible and not _advance_btn.disabled:
			FocusReturn.give(_advance_btn)
	if new_answer:
		_start_bond_answer()


# ─── After a bond stop answer (D4-3) ──────────────────────────────────────────

func _start_bond_answer() -> void:
	_answer_open_overlay = true
	var from := _answer_cell("from")
	if from.x >= 0:
		_party_layer.call("init_position", _board.map_to_local(from))
	_moment.start(self, BondAnswerMoment.plan(_answer, _presentation, StopMarkMotion.reduced), _on_answer_beat)


## The `from` or `to` cell of data.bond_answer.step; (-1, -1) when the party stayed.
func _answer_cell(end: String) -> Vector2i:
	var cell := _dict_or_empty(_dict_or_empty(_answer.get("step", {})).get(end, {}))
	return Vector2i(-1, -1) if cell.is_empty() else Vector2i(int(cell.get("col", 0)), int(cell.get("row", 0)))


func _on_answer_beat(beat: StringName) -> void:
	match beat:
		&"walk":
			if _answer_cell("to").x >= 0:
				var to := _board.map_to_local(_answer_cell("to"))
				if StopMarkMotion.reduced:
					_party_layer.call("init_position", to)
				else:
					_party_layer.call("set_party_position", to, _pres("bond_answer_walk_seconds", 0.35))
			_step_progress_bar.call("set_spent", _answer_spent)
		&"settle":
			_show_bond_line()
		&"ready":
			_show_advance_state(false, _answer_tending)
			var opens := not _pending_overlay_data.is_empty()
			# A hidden screen opens nothing: the next snapshot carries the pending popup again.
			if opens and _answer_open_overlay and _ancestors_visible():
				_apply_pending_overlay()
			elif opens:
				_pending_overlay_data = {}
				_pending_overlay_actions = {}
			if not opens and _advance_btn.is_visible_in_tree() and not _advance_btn.disabled and get_viewport().gui_get_focus_owner() == null:
				FocusReturn.give(_advance_btn)
	bond_answer_beat.emit(beat, _answer)


## Ends the moment in its end state. No-op when none runs.
func finish_bond_answer(open_overlay: bool = true) -> void:
	if not _moment.running():
		return
	_answer_open_overlay = open_overlay
	_moment.finish()
	_choice_bar.finish_fade()
	_party_layer.call("init_position", _board.map_to_local(_party_cell))
	bond_answer_beat.emit(&"end", _answer)


## Not is_visible_in_tree(): while a parent handles its own hide (RealmShell ends the moment there), that still reads true.
func _ancestors_visible() -> bool:
	var node: Node = self
	while node is CanvasItem:
		if not (node as CanvasItem).visible:
			return false
		node = node.get_parent()
	return true


func _end_bond_answer_when_hidden() -> void:
	if is_visible_in_tree() or not _answer_seen:
		return
	finish_bond_answer()
	_bond_notice.drop_moving()


## The one line that names the bond change (D-143), as a notification: Anansi says nothing here (D-169).
func _show_bond_line() -> void:
	var change := _dict_or_empty(_answer.get("bond_change", {}))
	var direction := str(change.get("direction", ""))
	var line := StageWhyText.text("ui", "answer_bond_" + direction) \
		.replace("{a}", str(change.get("a_name", ""))).replace("{b}", str(change.get("b_name", "")))
	if change.is_empty() or line.is_empty():
		return
	var tone: String = str({ "closer": "positive", "apart": "negative" }.get(direction, "neutral"))
	_bond_notice.show_line(line, tone, StopMarkMotion.reduced, _presentation)
	_place_bond_notice()


## Its neighbours size themselves late, so it follows them. A screen that is not ready has no notice yet.
func _replace_bond_notice() -> void:
	if _bond_notice != null and _bond_notice.visible:
		_place_bond_notice()


func _place_bond_notice() -> void:
	var screen_v: Variant = _layout.get("logical_size", size)
	_bond_notice.place(screen_v, _hud_strip.get_global_rect(), _pack_hud.get_global_rect(), _directive_badge.get_global_rect())


## "Rest here" answers its press with a small pulse (mockup tend()).
func _pulse_tend() -> void:
	_kill_tend_pulse()
	if StopMarkMotion.reduced:
		return
	_advance_btn.pivot_offset = _advance_btn.size * 0.5
	var half := _pres("bond_answer_tend_seconds", 0.2) * 0.5
	_tend_tween = create_tween()
	_tend_tween.tween_property(_advance_btn, "scale", Vector2.ONE * _pres("bond_answer_tend_scale", 0.97), half)
	_tend_tween.tween_property(_advance_btn, "scale", Vector2.ONE, half)


func _kill_tend_pulse() -> void:
	if _tend_tween != null and _tend_tween.is_valid():
		_tend_tween.kill()
		_advance_btn.scale = Vector2.ONE


# ─── Overlay helpers ─────────────────────────────────────────────────────────

func _apply_pending_overlay() -> void:
	_apply_overlay_from(_pending_overlay_data, _pending_overlay_actions)
	_pending_overlay_data    = {}
	_pending_overlay_actions = {}


func _apply_overlay_from(data: Dictionary, actions: Dictionary) -> void:
	_sync_choice_bar(data, actions)
	# Contact conversation takes priority over all other overlays
	var cp_v: Variant = data.get("contact_pending", {})
	var cp: Dictionary = cp_v if cp_v is Dictionary else {}

	if not cp.is_empty():
		_hide_contact_panel()
		_sit_overlay.hide()
		_ignore_btn.visible = false
		_choice_container.visible = false
		modal_requested.emit(&"realm.contact", {
			"contact": cp.duplicate(true),
			"data": data.duplicate(true),
			"actions": actions.duplicate(true),
		})
		return

	_hide_contact_panel()

	var rhr_v: Variant      = data.get("return_home_result", {})
	var rhr: Dictionary     = rhr_v if rhr_v is Dictionary else {}
	var pending_v: Variant  = data.get("situation_pending", {})
	var pending: Dictionary = pending_v if pending_v is Dictionary else {}
	var eng_v: Variant      = actions.get("cta.engage_situation", {})
	var eng: Dictionary     = eng_v if eng_v is Dictionary else {}

	if not rhr.is_empty():
		_sit_overlay.hide()
		_ignore_btn.visible = false
		_choice_container.visible = false
		modal_requested.emit(&"realm.return_home", {
			"result": rhr.duplicate(true),
		})
	elif _begin_ambush_handoff(data, actions):
		_sit_overlay.hide()
	elif not pending.is_empty() and not eng.is_empty():
		var ign_v: Variant  = actions.get("cta.ignore_situation", {})
		var ign: Dictionary = ign_v if ign_v is Dictionary else {}
		_sit_overlay.hide()
		_ignore_btn.visible = false
		_choice_container.visible = false
		_pending_sit_type = str(pending.get("type", "")) if bool(pending.get("revealed", false)) else ""
		modal_requested.emit(&"realm.engagement", {
			"pending": pending.duplicate(true),
			"engage_action": eng.duplicate(true),
			"ignore_action": ign.duplicate(true),
		})
	elif data.has("situation_overlay"):
		var ov_v: Variant   = data.get("situation_overlay", {})
		var ov: Dictionary  = ov_v if ov_v is Dictionary else {}
		_sit_overlay.hide()
		_ignore_btn.visible = false
		_choice_container.visible = false
		modal_requested.emit(&"realm.situation", {
			"result": ov.duplicate(true),
		})
	else:
		_sit_overlay.hide()
		_ignore_btn.visible = false
		_choice_container.visible = false


# ─── Bond stop choice (D-07) ─────────────────────────────────────────────────

## The choice bar shows while the snapshot holds data.bond_interrupt and leaves when a snapshot does not. Nothing here uses a timer,
## so no hold cap can cut the stop (D-13). It is an overlay on layer 30: it moves no layout, camera or HUD rect.
func _sync_choice_bar(data: Dictionary, actions: Dictionary) -> void:
	var bond := _dict_or_empty(data.get("bond_interrupt", {}))
	var rescue := _dict_or_empty(actions.get("cta.bond_rescue", {}))
	var abandon := _dict_or_empty(actions.get("cta.bond_abandon", {}))
	if bond.is_empty() or rescue.is_empty() or abandon.is_empty():
		_bond_actions = {}
		_choice_bar.dismiss()
		_party_layer.call("set_waiting", false)
		return
	_party_layer.call("set_waiting", true)
	_bond_actions = { BondChoiceBar.RESCUE: rescue, BondChoiceBar.ABANDON: abandon }
	_choice_bar.presentation = _presentation
	var rows_v: Variant = data.get("party_preview", [])
	_choice_bar.present(bond, rows_v if rows_v is Array else [], str(rescue.get("label", "")), str(abandon.get("label", "")))
	_place_choice_bar()


## Mockup v4 (D-94): the bar fills the slot between the quiet Sanctum button and Advance, centred on the row. Both buttons stay in view.
func _place_choice_bar() -> void:
	if _choice_bar == null or not _choice_bar.is_shown() or _action_bar.size.x < 1.0:
		return
	_choice_bar.place(_bar_slot.get_global_rect(), _action_bar.get_global_rect().get_center().y, _logical_height())


## The clear space above the band: the mockup's room for the card barks and the choice bar while exploring; the preview has
## neither, so its Begin row keeps the plain chrome gap.
func _band_gap(logical_height: float) -> float:
	return _CHROME_SEPARATION if _current_mode == &"preview" else PathHudSizes.band_gap(_presentation, logical_height)


func _logical_height() -> float:
	var size_v: Variant = _layout.get("logical_size", Vector2.ZERO)
	return (size_v as Vector2).y if size_v is Vector2 and (size_v as Vector2).y > 0.0 else get_viewport_rect().size.y


## While a bond stop waits, Advance stays in view, disabled, with the pause icon and the waiting word (mockup v4, D-11). After a
## rescue the next Advance is the tending one (data.tending, D-43): it reads "Rest here" with the pause icon. The action is the same.
func _show_advance_state(waiting: bool, tending: bool) -> void:
	_advance_btn.theme_type_variation = &"PathAdvanceWaiting" if waiting else (&"PathAdvanceRest" if tending else &"RealmModalPrimaryButton")
	_advance_btn.icon = _BLANK_ICON if waiting or tending else null
	_advance_btn.text = StageWhyText.text("ui", "advance_waiting") if waiting \
		else (StageWhyText.text("ui", "advance_rest_here") if tending else _advance_text)
	_advance_icon.follow()


func _on_bond_answered(choice: String) -> void:
	var slot: Dictionary = _dict_or_empty(_bond_actions.get(choice, {}))
	if slot.is_empty():
		return
	action_requested.emit({ "type": str(slot.get("type", "")), "choice": str(slot.get("choice", choice)) })


# ─── Ambush hand-off (D-97, D-98) ────────────────────────────────────────────

## The pending ambush id this screen engages itself, "" when the normal popup applies. A contact or a
## return result outranks it, as in _apply_overlay_from. Once the engage was sent, the id is spent.
func _ambush_to_handle(data: Dictionary, actions: Dictionary) -> String:
	var cp_v: Variant = data.get("contact_pending", {})
	var rhr_v: Variant = data.get("return_home_result", {})
	if (cp_v is Dictionary and not (cp_v as Dictionary).is_empty()) or (rhr_v is Dictionary and not (rhr_v as Dictionary).is_empty()):
		return ""
	var sid := StageAmbushHandoff.ambush_id(data, actions)
	if StageAmbushHandoff.is_claimable(_ambush_latch, sid) or (_ambush_running() and sid == _ambush_latch):
		return sid
	return ""


func _ambush_running() -> bool:
	return _ambush_tween != null and _ambush_tween.is_valid() and _ambush_tween.is_running()


## True when the screen took the ambush: the banner shows, then the engage is sent once. A rebuild during
## the delay only keeps waiting. False hands the situation to the normal popup.
func _begin_ambush_handoff(data: Dictionary, actions: Dictionary) -> bool:
	var sid := _ambush_to_handle(data, actions)
	if sid.is_empty():
		return false
	if _ambush_running():
		return true
	_ambush_latch = sid
	var reduced := StopMarkMotion.reduced
	if _snippet_tween != null and _snippet_tween.is_valid():
		_snippet_tween.kill()
	_travel_snippet_lbl.text = StageWhyText.pick("ambush", "banner", sid)
	_travel_snippet_lbl.visible = true
	_travel_snippet_lbl.modulate = Color.WHITE if reduced else Color(1, 1, 1, 0)
	var wait := _pres("reduced_motion_fade_seconds", 0.15) if reduced else _pres("ambush_banner_seconds", 0.8)
	_ambush_tween = create_tween()
	if not reduced:
		_ambush_tween.tween_property(_travel_snippet_lbl, "modulate:a", 1.0, minf(_pres("snippet_fade_in_seconds", 0.4), wait * 0.4))
		wait -= minf(_pres("snippet_fade_in_seconds", 0.4), wait * 0.4)
	_ambush_tween.tween_interval(wait)
	_ambush_tween.tween_callback(_send_ambush_engage.bind(_dict_or_empty(actions.get("cta.engage_situation", {}))))
	return true


func _send_ambush_engage(engage: Dictionary) -> void:
	if not StopMarkMotion.reduced:
		_play_transition_flash()
	_ambush_sent = true
	action_requested.emit(engage)


## The snapshot no longer holds the pending ambush: stop the wait, hide the banner, give the buttons back.
func _cancel_ambush_handoff() -> void:
	_ambush_tween.kill()
	_ambush_tween = null
	_ambush_locked = false
	_travel_snippet_lbl.visible = false
	_advance_btn.disabled = not _advance_allowed
	_return_btn.disabled = false


# ─── Situation overlays ──────────────────────────────────────────────────────

func _show_pending_overlay(pending: Dictionary, engage_action: Dictionary, ignore_action: Dictionary = {}) -> void:
	var revealed     := bool(pending.get("revealed", false))
	var is_objective := bool(pending.get("is_objective", false)) and revealed
	_pending_sit_type = str(pending.get("type", "")) if revealed else ""

	# Header distinguishes objectives (required stage goals) from regular encounters.
	if is_objective:
		_sit_header_label.text = "Objective"
		_sit_header_label.add_theme_color_override("font_color", Color("#C8A96E"))  # Akan Gold
	else:
		_sit_header_label.text = "Encounter"
		_sit_header_label.remove_theme_color_override("font_color")

	if revealed:
		_sit_type_label.text   = str(pending.get("type", "")).capitalize()
		_sit_result_label.text = "The party stands before the situation. Commit to engage?"
	else:
		_sit_type_label.text   = "Unknown"
		_sit_result_label.text = "The party senses something ahead. Enter to discover what awaits."

	var intel_clues_v: Variant = pending.get("intel_clues", [])
	var intel_clues: Array = intel_clues_v if intel_clues_v is Array else []
	_intel_clue_label.text    = str(intel_clues[0]) if not intel_clues.is_empty() else ""
	_intel_clue_label.visible = not intel_clues.is_empty()
	var enemy_est := str(pending.get("enemy_estimate", ""))
	_enemy_estimate_label.text    = enemy_est
	_enemy_estimate_label.visible = not enemy_est.is_empty()

	# V2-STAGE-004 Phase 5: per-choice CTAs (obstacle/structure). When choices are
	# present the plain Enter button is hidden and one button per choice is shown.
	# When absent (all other types / old snapshots) the Enter button behaves as today.
	var choices_v: Variant = pending.get("choices", [])
	var choices: Array = choices_v if choices_v is Array else []
	var sit_id := str(pending.get("situation_id", ""))
	_populate_choice_ctas(choices, sit_id)
	var has_choices := not _choice_actions.is_empty()

	_dismiss_btn.visible   = not has_choices
	_dismiss_btn.text      = "Enter"
	_cached_overlay_action = engage_action
	_cached_ignore_action  = ignore_action
	_ignore_btn.visible    = not ignore_action.is_empty()
	_sit_overlay.show()


## Populate the two authored choice buttons from the pending situation's choice list.
## Hides the container + both buttons when there are no choices.
func _populate_choice_ctas(choices: Array, situation_id: String) -> void:
	_choice_actions = []
	var btns: Array = [_choice_btn_0, _choice_btn_1]
	# Guard: only two authored choice buttons exist. Config currently authors exactly 2;
	# this warns (and drops the extras) should future content author more.
	if choices.size() > btns.size():
		push_warning("StageExploreScreen: situation '%s' has %d choices; only %d shown, %d dropped." % [
			situation_id, choices.size(), btns.size(), choices.size() - btns.size()
		])
	for i in range(btns.size()):
		var btn: Button = btns[i]
		if i < choices.size():
			var choice_v: Variant = choices[i]
			var choice: Dictionary = choice_v if choice_v is Dictionary else {}
			var choice_id := str(choice.get("id", ""))
			var label     := str(choice.get("label", ""))
			if choice_id.is_empty():
				btn.visible = false
				continue
			btn.text    = label if not label.is_empty() else choice_id.capitalize()
			btn.visible = true
			_choice_actions.append({
				"type":         "stage.resolve_situation_choice",
				"situation_id": situation_id,
				"choice_id":    choice_id,
			})
		else:
			btn.visible = false
	_choice_container.visible = not _choice_actions.is_empty()


func _show_result_overlay(result: Dictionary) -> void:
	_sit_header_label.text  = "Situation"
	_sit_header_label.remove_theme_color_override("font_color")
	_sit_type_label.text    = str(result.get("type", "")).capitalize()
	_sit_result_label.text  = str(result.get("result_text", ""))
	_intel_clue_label.visible     = false
	_enemy_estimate_label.visible = false
	_dismiss_btn.visible    = true
	_dismiss_btn.text       = "Continue"
	_cached_overlay_action  = { "type": "stage.dismiss_overlay" }
	_ignore_btn.visible     = false
	_choice_container.visible = false
	_sit_overlay.show()


# ─── Hazard beats (V2-STAGE-010 U4) ───────────────────────────────────────────

## Holds the cell of every beat of a travel snapshot as its old tile, before the board is painted. A beat set plays
## once per turn_count. Reduced motion and a snapshot without a walk show the resolved board at once.
func _plan_hazard_beats(data: Dictionary, is_travel: bool) -> void:
	if not is_travel:
		return
	_finish_hazard_beats()
	var turn := int(data.get("turn_count", 0))
	var play := BoardHazardCue.should_play(turn, _beats_turn)
	_beats_turn = turn
	_token_play = play and not StopMarkMotion.reduced
	if not play or StopMarkMotion.reduced:
		return
	var known_v: Variant = data.get("known_hazards", [])
	var known := BoardHazardTiles.known_cells(known_v if known_v is Array else [])
	var beats_v: Variant = data.get("hazard_beats", [])
	var beat_cells := {}
	for b_v in (beats_v if beats_v is Array else []):
		if not (b_v is Dictionary):
			continue
		var key := "%d,%d" % [int((b_v as Dictionary).get("col", 0)), int((b_v as Dictionary).get("row", 0))]
		beat_cells[key] = true
		if known.has(key):
			_pending_beats.append(b_v)
			_held[key] = true
	# A hazard known from an earlier Advance has no beat. A binding the board still shows relaxed tightens after the entry.
	var path_v: Variant = data.get("traveled_path", [])
	var why_v: Variant = data.get("travel_why", {})
	var note := str((why_v as Dictionary).get("hazard_note", "")) if why_v is Dictionary else ""
	for e in BoardHazardCue.known_approach(path_v if path_v is Array else [], known_v if known_v is Array else [], note, beat_cells):
		_known_steps[int(e["step"])] = true
		if e["type"] == "binding" and known.get(e["key"]) == BoardHazardTiles.BINDING_TIGHT_COORD \
				and _hazard_final.get(e["key"]) == BoardHazardTiles.hazard_coord("binding"):
			_relaxed[e["key"]] = true
			var cell := _key_cell(str(e["key"]))
			_pending_beats.append({ "col": cell.x, "row": cell.y, "type": "binding", "step_index": int(e["step"]), "mode": "missed", "echo_id": "", "known": true })


## A beat on the slip cell waits for the push to land: the party is not there before.
func _beats_at(step: int, seg_total: int) -> Array:
	var slip: Vector2i = _token_plan.get("to", Vector2i(-1, -1)) if _token_plan.get("push", false) else Vector2i(-1, -1)
	return _pending_beats.filter(func(b: Dictionary) -> bool:
		if Vector2i(int(b.get("col", 0)), int(b.get("row", 0))) == slip:
			return step == int(_token_plan["step"])
		return BoardHazardCue.release_step(int(b.get("step_index", 0)), seg_total) == step)


## Step -> seconds the walk pauses there for a noticed beat. The cap is the pause-fatigue guard (D-120).
func _beat_holds(seg_total: int) -> Dictionary:
	var steps: Array = []
	var raw: Array = []
	for step in range(seg_total + 1):
		var hold := BoardHazardCue.hold_seconds(_beats_at(step, seg_total), _presentation)
		if hold > 0.0:
			steps.append(step)
			raw.append(hold)
	var capped := BoardHazardCue.cap_holds(raw, BoardHazardCue.num(_presentation, "hazard_hold_cap_seconds"))
	var out := {}
	for i in steps.size():
		out[steps[i]] = capped[i]
	return out


## Adds the release of the beats of `step` to the walk tween, and the hold that follows it.
func _add_beat_release(step: int, seg_total: int, holds: Dictionary) -> void:
	if _beats_at(step, seg_total).is_empty():
		return
	_travel_tween.tween_callback(_release_beats.bind(step, seg_total))
	if holds.has(step):
		_travel_tween.tween_interval(float(holds[step]))


func _has_missed_beat_at(step: int, seg_total: int) -> bool:
	return _beats_at(step, seg_total).any(func(b: Dictionary) -> bool: return str(b.get("mode", "")) == "missed")


## The segment that enters a missed hazard cell: the party walks toward the tile, and half a tile before it the tile starts to
## reveal (`BoardHazardCue.reveal_lead`). The reveal ends when the party enters.
func _add_approach(step: int, seg_total: int, seg_dur: float) -> void:
	var reveals := _beats_at(step, seg_total).filter(func(b: Dictionary) -> bool: return str(b.get("mode", "")) == "missed" and not b.get("known", false))
	if reveals.is_empty():
		_travel_tween.tween_interval(seg_dur)
		return
	var lead := BoardHazardCue.reveal_lead(seg_dur, _presentation)
	for b in reveals:
		_beat_lead["%d,%d" % [int(b.get("col", 0)), int(b.get("row", 0))]] = lead
	_travel_tween.tween_interval(seg_dur - lead)
	_travel_tween.tween_callback(_release_beats.bind(step, seg_total, true))
	_travel_tween.tween_interval(lead)


func _release_beats(step: int, seg_total: int, missed_only: bool = false) -> void:
	for b in _beats_at(step, seg_total):
		if missed_only and (str(b.get("mode", "")) != "missed" or b.get("known", false)):
			continue
		_pending_beats.erase(b)
		_release_beat(b)


func _key_cell(key: String) -> Vector2i:
	var parts := key.split(",")
	return Vector2i(int(parts[0]), int(parts[1]))


## Sets the resolved tile of a cell: the hazard tile, the tightened frame for a triggered binding hazard.
func _paint_final(key: String) -> void:
	if not _hazard_final.has(key):
		return
	var cell := _key_cell(key)
	_board.set_cell(cell, BoardHazardTiles.HAZARD_SOURCE_ID, _hazard_final[key])
	_bridge_layer.erase_cell(cell)


## The cell shows its hazard tile from now on; a pooled slot fades the old tile and plays the cue over it. A binding
## hazard is relaxed first and crossfades to the tightened frame (D-41). The slot ends on the resolved tile (D-35).
func _release_beat(beat: Dictionary) -> void:
	var key := "%d,%d" % [int(beat.get("col", 0)), int(beat.get("row", 0))]
	_held.erase(key)
	_relaxed.erase(key)
	if not _hazard_final.has(key):
		return
	var type := str(beat.get("type", ""))
	var mode := str(beat.get("mode", ""))
	var tighten: bool = _hazard_final[key] == BoardHazardTiles.BINDING_TIGHT_COORD
	var cell := _key_cell(key)
	_board.set_cell(cell, BoardHazardTiles.HAZARD_SOURCE_ID, BoardHazardTiles.hazard_coord(type) if tighten else _hazard_final[key])
	_bridge_layer.erase_cell(cell)
	var echo_id := str(beat.get("echo_id", ""))
	if mode == "noticed" and echo_id != "":
		hazard_noticed.emit(echo_id)
	var slot := _fx_keys.find("")
	if slot < 0:
		_paint_final(key)
		return
	var tile_set := _board.tile_set
	var node := _hazard_fx.get_child(slot) as Node2D
	node.position = BoardHazardCue.art_centre(_board.map_to_local(cell), tile_set.tile_size)
	var old := node.get_node("Old") as Sprite2D
	old.texture = (tile_set.get_source(BoardHazardTiles.FLOOR_SOURCE_ID) as TileSetAtlasSource).texture
	old.region_rect = BoardHazardCue.face_region(BoardHazardTiles.floor_coord_at(tile_set, cell.x, cell.y), tile_set.tile_size)
	old.position = BoardHazardCue.face_offset(tile_set.tile_size)
	(old.material as ShaderMaterial).set_shader_parameter("half_diamond", Vector2(tile_set.tile_size) / 2.0)
	var tight := node.get_node("Tight") as Sprite2D
	tight.texture = (tile_set.get_source(BoardHazardTiles.HAZARD_SOURCE_ID) as TileSetAtlasSource).texture
	tight.region_rect = BoardHazardCue.face_region(BoardHazardTiles.BINDING_TIGHT_COORD, tile_set.tile_size)
	tight.position = BoardHazardCue.face_offset(tile_set.tile_size)
	node.visible = true
	_fx_keys[slot] = key
	var lead: float = _beat_lead.get(key, 0.0) if mode == "missed" else 0.0
	var spec := { "type": type, "mode": mode, "tighten": tighten, "lead": lead, "known": bool(beat.get("known", false)) }
	var total := BoardHazardCue.total_seconds(type, mode, tighten, _presentation, lead)
	_apply_fx(0.0, slot, spec)
	var tw := create_tween()
	tw.tween_method(_apply_fx.bind(slot, spec), 0.0, total, total)
	tw.tween_callback(_end_fx.bind(slot))
	_fx_tweens[slot] = tw


func _apply_fx(q: float, slot: int, spec: Dictionary) -> void:
	var f := BoardHazardCue.frame(str(spec["type"]), str(spec["mode"]), bool(spec["tighten"]), q, _presentation, float(spec.get("lead", 0.0)))
	var node := _hazard_fx.get_child(slot)
	if spec.get("known", false):
		f["old"] = 0.0   # the cell is shown already: only the tighten plays
	for pair in [["Old", "old"], ["Tight", "tight"], ["CueUnstable", "unstable"], ["CueBurnGouache", "burn_a"], ["CueBurnPlain", "burn_b"]]:
		var sprite := node.get_node(pair[0]) as Sprite2D
		var a := float(f[pair[1]])
		sprite.visible = a > 0.0
		sprite.modulate.a = a
	(node.get_node("CueUnstable") as Sprite2D).scale = Vector2.ONE * float(f["unstable_scale"])


func _end_fx(slot: int) -> void:
	var key := str(_fx_keys[slot])
	_fx_keys[slot] = ""
	_fx_tweens[slot] = null
	(_hazard_fx.get_child(slot) as Node2D).visible = false
	if key != "":
		_paint_final(key)


## Adds the hit of the last cell (hit-stop, camera shake, plus a token flash for burning) to the walk tween, after `wait`
## seconds. Returns its seconds.
func _add_token_impact(type: String, wait: float, cell: Vector2i, step: int) -> float:
	var total := BoardHazardCue.impact_seconds(_presentation)
	if wait > 0.0:
		_travel_tween.tween_interval(wait)
	_travel_tween.tween_callback(_fire_effect_feedback)
	_travel_tween.tween_callback(_shake_camera.bind(type, cell, step))
	_travel_tween.tween_method(_apply_token_impact.bind(type), 0.0, total, total)
	_travel_tween.tween_callback(Callable(_party_layer, "set_flash").bind(0.0))
	return wait + total


## The camera shake of one hazard hit, or of a readiness loss (D-119, D-120). The jitter key is kind, cell, turn and step.
## Unstable shakes along the push (down when there is no side cell), binding down, burning and readiness sideways.
func _shake_camera(kind: String, cell: Vector2i, step: int, push_dir := Vector2.ZERO) -> void:
	var key := "%s|%d|%d|%d|%d" % [kind, cell.x, cell.y, _beats_turn, step]
	var dir := push_dir
	if kind == "burning" or kind == "readiness":
		dir = Vector2(ImpactShake.side(key), 0.0)
	elif dir == Vector2.ZERO:
		dir = Vector2.DOWN
	camera.shake(BoardHazardCue.shake_motion(kind, _presentation), key, BoardHazardCue.shake_strength(kind, _presentation), dir)


## Announces the emotion feedback of this walk when an effect will fire and the walk plays its token reaction (not a replay,
## not reduced motion). A slip with no side cell ("slipped") and an unstable hold with no side cell ("held" on an unstable end cell,
## told apart by StageWhyText) have no push and no impact: the latch in _begin_stop_beats fires them. A "held" note from any
## other cell does not plan.
func _plan_effect_feedback(why: Dictionary, path: Array, known: Array) -> void:
	_fx_pending = false
	_end_shake = []
	var note := str(StageWhyText.with_ground_note(why, path, known).get("hazard_note", ""))
	if not _token_play or not (bool(_token_plan["push"]) or str(_token_plan["impact"]) != "" or note == "slipped" or note == "unstable_held"):
		return
	if not bool(_token_plan["push"]) and (note == "slipped" or note == "unstable_held") and path.back() is Dictionary:
		_end_shake = [Vector2i(int(path.back().get("col", 0)), int(path.back().get("row", 0))), path.size()]
	_fx_pending = true
	hazard_effect_planned.emit()


func _fire_effect_feedback() -> void:
	if _fx_pending:
		_fx_pending = false
		hazard_effect_fired.emit()


func _apply_token_impact(q: float, type: String) -> void:
	var flash := BoardHazardCue.flash_alpha(type, q, _presentation)
	_party_layer.call("set_flash", flash, BoardHazardCue.label_dark(flash, _presentation))


## Adds the push to the slip cell: the party stops, slides, settles. A walk that does not play it jumps. The push is not a
## step, so it spends no step diamond. `step` is the walk step of the hazard cell. Returns its seconds.
func _add_push(slip_local: Vector2, trapped: bool, step: int) -> float:
	if not _token_play:
		_travel_tween.tween_callback(Callable(_party_layer, "init_position").bind(slip_local))
		return 0.0
	var slide := BoardHazardCue.num(_presentation, "hazard_push_slide_seconds")
	_travel_tween.tween_callback(_hold_camera)
	var from: Vector2i = _token_plan["from"]
	_travel_tween.tween_callback(_shake_camera.bind("unstable", from, step, (slip_local - _board.map_to_local(from)).normalized()))
	_travel_tween.tween_interval(BoardHazardCue.push_stop_seconds(trapped, _presentation))
	_travel_tween.tween_callback(_on_travel_segment.bind(slip_local, slide))
	_travel_tween.tween_interval(slide + BoardHazardCue.num(_presentation, "hazard_push_settle_seconds"))
	_travel_tween.tween_callback(_fire_effect_feedback)
	return BoardHazardCue.push_total_seconds(trapped, _presentation)


## The camera keeps looking at the hazard cell: from the push on, the follow target is `_cam_focus`, not the token.
func _hold_camera() -> void:
	_cam_focus = _cam_focus_from()
	_cam_hold = true


## After the push: the rest of the linger, then the focus eases out to the slip cell and the follow returns to the token.
## Returns its seconds. The stop beats start after it, so they never run while the camera is still moving.
func _add_camera_catchup(slip_local: Vector2) -> float:
	if not _token_play:
		return 0.0
	var total := BoardHazardCue.camera_extra_seconds(_presentation)
	# Parallel to the beat hold of the slip cell: the linger counts from the slide end whatever the hold is. The walk goes on after the later of the two.
	_travel_tween.parallel().tween_method(_ease_camera.bind(_cam_focus_from(), slip_local), 0.0, total, total)
	_travel_tween.tween_callback(_release_camera)
	return BoardHazardCue.camera_extra_seconds(_presentation)


func _cam_focus_from() -> Vector2:
	return _board.map_to_local(_token_plan["from"])


func _ease_camera(q: float, from: Vector2, to: Vector2) -> void:
	_cam_focus = from.lerp(to, BoardHazardCue.camera_t(q, _presentation))


func _release_camera() -> void:
	_cam_hold = false


## Ends every beat at once: slots stop on the resolved tile and held cells show it. A new walk starts from this.
func _finish_hazard_beats() -> void:
	for slot in _fx_keys.size():
		if _fx_tweens[slot] != null and (_fx_tweens[slot] as Tween).is_valid():
			(_fx_tweens[slot] as Tween).kill()
		if str(_fx_keys[slot]) != "":
			_end_fx(slot)
	for key in _held:
		_paint_final(str(key))
	for key in _relaxed:
		_paint_final(str(key))
	_held.clear()
	_relaxed.clear()
	_pending_beats.clear()
	_beat_lead.clear()
	_known_steps.clear()
	_party_layer.call("set_flash", 0.0)
	if camera != null:
		camera.cancel_shake()
	_cam_hold = false


# ─── Board rendering ─────────────────────────────────────────────────────────

func _fill_board(cols: int, rows: int, data: Dictionary = {}, mode: String = "") -> void:
	# Compute the walkable set from terrain data (if any).
	# StageTerrain.walkable_set returns {} when terrain is absent/empty — that is
	# the legacy sentinel meaning "all cells walkable".
	var terrain_v: Variant = data.get("terrain", {})
	var terrain: Dictionary = terrain_v if terrain_v is Dictionary else {}
	var walkable: Dictionary = StageTerrain.walkable_set(terrain)
	# Which cells to PAINT as a bridge (V2-COMBAT-003, decision 16). Load-bearing spans
	# only, plateau ground subtracted — see StageTerrain.bridge_tile_cell_set.
	var bridge_cells: Dictionary = StageTerrain.bridge_tile_cell_set(terrain)

	# Fog-of-war: explored_cells is the discovered tile set.
	# Empty dict = no explored data (treat as all discovered for legacy stages).
	var explored_v: Variant = data.get("explored_cells", {})
	var explored: Dictionary = explored_v if explored_v is Dictionary else {}

	# Known hazards swap their cell on the Board layer; hidden ones never reach the snapshot (D-12).
	# A held cell is left out of `hazard_cells` here, so the paint key below hashes the held set.
	var known_v: Variant = data.get("known_hazards", [])
	var hazard_cells: Dictionary = BoardHazardTiles.known_cells(known_v if known_v is Array else [])
	_hazard_final = hazard_cells.duplicate()
	if mode == "explore":
		for key in _held:
			hazard_cells.erase(key)
		for key in _relaxed:
			hazard_cells[key] = BoardHazardTiles.hazard_coord("binding")
	var base_only: bool = mode == "preview"   # the preview keeps the plain base floor

	# Determine how many cells will be painted so we can detect change.
	var expected_count: int
	if walkable.is_empty():
		# Legacy path: full cols×rows rectangle.
		expected_count = cols * rows
	else:
		expected_count = walkable.size()

	# Composite change-detection guard.
	# Encodes: realm_id · stage_id · terrain content hash · mode · walkable count · explored count.
	# terrain content hash catches different island shapes that happen to share the same
	# walkable-cell count (e.g. two realms, two reruns) — prevents stale-board bleed across
	# realm switches or rerun regenerations.
	var stage_id:       String = str(data.get("stage_id", ""))
	var realm_id:       String = str(data.get("realm_id", ""))
	var terrain_sig:    int    = str(terrain).hash()   # deterministic content signature
	var explored_size:  int    = explored.size()
	var hazard_sig: int = str(hazard_cells).hash()   # cell, atlas coord and triggered, after any held cell
	var paint_key: String = "%s|%s|%d|%s|%d|%d|%d" % [realm_id, stage_id, terrain_sig, mode, expected_count,
		explored_size, hazard_sig]
	if paint_key == _last_paint_key:
		return

	_board.clear()
	_fog_layer.clear()
	if _bridge_layer != null:
		_bridge_layer.clear()
	_last_paint_key = paint_key

	if walkable.is_empty():
		# Legacy / no-terrain path: paint every cell in the bounding rectangle.
		# No fog — all cells treated as discovered (backward compat).
		for c in range(cols):
			for r in range(rows):
				_paint_board_cell(Vector2i(c, r), hazard_cells, base_only)
		# FogLayer stays empty: legacy mode has no fog.
	else:
		# THREE-STATE RENDER:
		#   Void (not in walkable)      → no tile on Board, no tile on FogLayer.
		#   Walkable + discovered       → normal tile on Board only.
		#   Walkable + undiscovered     → normal tile on Board (so it's a dim land shape,
		#                                  not void) + fog tile on FogLayer (dark overlay).
		#
		# When explored is empty (terrain present but no explored data yet — shouldn't
		# happen in practice because the backend seeds entry vicinity on lock, but handle
		# gracefully): all walkable cells rendered as fogged.
		#
		# The FogLayer sits at z_index=1 above the Board, modulated to Color(0,0,0,0.65),
		# so fogged cells look dark while discovered cells are clear.
		# Void stays completely absent (no tile = transparent gap).
		var all_fog: bool = explored.is_empty()

		for key_v in walkable:
			var key: String = str(key_v)
			var parts := key.split(",")
			if parts.size() != 2:
				continue
			var c: int = int(parts[0])
			var r: int = int(parts[1])
			var cell_v: Vector2i = Vector2i(c, r)
			# Paint land tile on Board for every walkable cell (discovered or not).
			# This ensures fog cells are visually land-shaped, never invisible (void).
			_paint_board_cell(cell_v, hazard_cells, base_only)
			# A bridge is its own tile: same ground tile underneath, tinted overlay above.
			# A hazard cell takes no bridge cell: the hazard tile shows alone.
			if _bridge_layer != null and bridge_cells.has(key) and not hazard_cells.has(key):
				_bridge_layer.set_cell(cell_v, _TILE_SOURCE_ID, _TILE_ATLAS_COORDS)
			# Fog overlay: paint on FogLayer if NOT discovered.
			var is_discovered: bool = (not all_fog) and explored.has(key)
			if not is_discovered:
				_fog_layer.set_cell(cell_v, _TILE_SOURCE_ID, _TILE_ATLAS_COORDS)


## One Board cell: the hazard tile when the cell holds a known hazard, else the floor tile the shared TileSet picks.
func _paint_board_cell(cell: Vector2i, hazard_cells: Dictionary, base_only: bool) -> void:
	var key := "%d,%d" % [cell.x, cell.y]
	if hazard_cells.has(key):
		_board.set_cell(cell, BoardHazardTiles.HAZARD_SOURCE_ID, hazard_cells[key])
	else:
		_board.set_cell(cell, BoardHazardTiles.FLOOR_SOURCE_ID,
			BoardHazardTiles.floor_coord(0) if base_only else BoardHazardTiles.floor_coord_at(_board.tile_set, cell.x, cell.y))


func _build_preview(cols: int, rows: int) -> void:
	var visual_rect := _preview_visual_rect(cols, rows)
	var map_pixel_w: float = visual_rect.size.x
	var map_pixel_h: float = visual_rect.size.y
	var preview_rect := _preview_safe_rect()
	var available_w: float = preview_rect.size.x
	var available_h: float = preview_rect.size.y

	if map_pixel_w <= 0.0 or map_pixel_h <= 0.0 or available_w <= 0.0 or available_h <= 0.0:
		return

	_preview_scale = min(available_w / map_pixel_w, available_h / map_pixel_h)
	_board_root.scale = Vector2(_preview_scale, _preview_scale)

	_preview_center = preview_rect.get_center()
	_board_root.position = _preview_center - visual_rect.get_center() * _preview_scale

func _preview_safe_rect() -> Rect2:
	var logical_size: Vector2 = _layout.get("logical_size", Vector2.ZERO)
	if logical_size.x <= 0.0 or logical_size.y <= 0.0:
		logical_size = get_viewport_rect().size
	var insets: Vector4 = _layout.get("safe_insets", Vector4.ZERO)
	var edge_left := maxf(_CONTENT_EDGE, ceilf(insets.x))
	var edge_top := maxf(_CONTENT_EDGE, ceilf(insets.y))
	var edge_right := maxf(_CONTENT_EDGE, ceilf(insets.z))
	# Derive the field boundary from the actual laid-out banner so the authored
	# preview card and map fit cannot drift apart as profiles change.
	var preview_top := maxf(edge_top, _stage_info.offset_bottom) + _PREVIEW_INFO_SEPARATION
	var preview_bottom := (
		ceilf(insets.w)
		+ PathHudSizes.band_height(_presentation, logical_size.y)
		+ _CHROME_SEPARATION
		+ 56.0
		+ _CHROME_SEPARATION
	)
	return Rect2(
		Vector2(edge_left, preview_top),
		Vector2(
			maxf(0.0, logical_size.x - edge_left - edge_right),
			maxf(0.0, logical_size.y - preview_top - preview_bottom)
		)
	)


func _preview_visual_rect(cols: int, rows: int) -> Rect2:
	var used_rect := _board.get_used_rect()
	var first_cell := Vector2i.ZERO
	var last_cell := Vector2i(maxi(0, cols - 1), maxi(0, rows - 1))
	if used_rect.size.x > 0 and used_rect.size.y > 0:
		first_cell = used_rect.position
		last_cell = used_rect.end - Vector2i.ONE

	var tl: Vector2 = _board.map_to_local(first_cell)
	var tr: Vector2 = _board.map_to_local(Vector2i(last_cell.x, first_cell.y))
	var bl: Vector2 = _board.map_to_local(Vector2i(first_cell.x, last_cell.y))
	var br: Vector2 = _board.map_to_local(last_cell)
	var center_min := Vector2(
		minf(minf(tl.x, tr.x), minf(bl.x, br.x)),
		minf(minf(tl.y, tr.y), minf(bl.y, br.y))
	)
	var center_max := Vector2(
		maxf(maxf(tl.x, tr.x), maxf(bl.x, br.x)),
		maxf(maxf(tl.y, tr.y), maxf(bl.y, br.y))
	)
	var visual_min := center_min - Vector2(_TILE_VISUAL_LEFT, _TILE_VISUAL_TOP)
	var visual_max := center_max + Vector2(_TILE_VISUAL_RIGHT, _TILE_VISUAL_BOTTOM)
	return Rect2(visual_min, visual_max - visual_min)


# ─── Situation markers ───────────────────────────────────────────────────────

## Preview mode — uses existing Control templates. BoardRoot is scaled to fit, so each marker is
## placed in board space and scaled by the inverse to keep its screen size. All situations appear
## hidden (grey ?) so the player cannot identify objectives or types before entry.
func _rebuild_situations_preview(map_situations: Array) -> void:
	for m in _situation_markers:
		if is_instance_valid(m):
			m.queue_free()
	_situation_markers.clear()
	_situation_cells.clear()

	for sit_v in map_situations:
		var sit: Dictionary   = sit_v if sit_v is Dictionary else {}
		var pos_v: Variant    = sit.get("pos", { "col": 0, "row": 0 })
		var pos_d: Dictionary = pos_v if pos_v is Dictionary else { "col": 0, "row": 0 }
		var revealed: bool    = bool(sit.get("revealed", false))
		var resolved: bool    = bool(sit.get("resolved", false))
		var template: Control
		if resolved:
			template = _resolved_template
		elif revealed:
			template = _revealed_template
		else:
			template = _hidden_template
		var marker: Control  = template.duplicate() as Control
		var board_local := _board.map_to_local(Vector2i(int(pos_d.get("col", 0)), int(pos_d.get("row", 0))))
		marker.position      = board_local
		marker.scale         = Vector2.ONE / maxf(_board_root.scale.x, 0.0001)
		marker.visible       = true
		if revealed and not resolved:
			var type_lbl: Label = marker.get_node_or_null("RevealedCircle/TypeLabel")
			if type_lbl != null:
				type_lbl.text = str(sit.get("type", "")).capitalize()
		_situation_layer.add_child(marker)
		_situation_markers.append(marker)


## Explore mode — uses SituationMarkerDraw (Node2D with custom shape drawing), placed in board-local
## space under SituationLayer, so they move with the board and the camera.
## Shape by type: combat=square, shrine=triangle, loot/money=diamond, other=circle.
## Color: grey=hidden, blue=revealed, gold=resolved-objective, grey=resolved-encounter.
func _rebuild_situations(situations: Array) -> void:
	for m in _situation_markers:
		if is_instance_valid(m):
			m.queue_free()
	_situation_markers.clear()
	_marker_by_sit_id.clear()
	_situation_cells.clear()

	# Newly-revealed situations get a scale-pop; diff current vs previous revealed set.
	var next_revealed: Dictionary = {}
	var newly_revealed: Array = []

	for sit_v in situations:
		var sit: Dictionary   = sit_v if sit_v is Dictionary else {}
		var pos_v: Variant    = sit.get("pos", { "col": 0, "row": 0 })
		var pos_d: Dictionary = pos_v if pos_v is Dictionary else { "col": 0, "row": 0 }
		var revealed: bool    = bool(sit.get("revealed", false))
		var resolved: bool    = bool(sit.get("resolved", false))
		var is_obj: bool      = bool(sit.get("is_objective", false))
		var sit_type: String  = str(sit.get("type", ""))
		var sit_id: String    = str(sit.get("id", ""))

		var marker := SituationMarkerDraw.new()
		marker.setup(sit_type, not revealed, resolved, is_obj)
		marker.position = _board.map_to_local(Vector2i(int(pos_d.get("col", 0)), int(pos_d.get("row", 0))))

		_situation_layer.add_child(marker)
		_situation_markers.append(marker)

		if not sit_id.is_empty():
			_marker_by_sit_id[sit_id] = marker
			if revealed:
				_situation_cells[sit_id] = Vector2i(int(pos_d.get("col", 0)), int(pos_d.get("row", 0)))
				next_revealed[sit_id] = true
				if not _prev_revealed_ids.has(sit_id):
					newly_revealed.append(sit_id)

	# Fire reveal-flash on markers that flipped to revealed this snapshot.
	for sid_v in newly_revealed:
		var sid: String = str(sid_v)
		var mk: Variant = _marker_by_sit_id.get(sid, null)
		if mk != null and is_instance_valid(mk):
			mk.call("play_reveal_flash")

	_prev_revealed_ids = next_revealed


# ─── Button handlers ─────────────────────────────────────────────────────────

func _on_stage_complete_pressed() -> void:
	if not _cached_stage_complete_action.is_empty():
		action_requested.emit(_cached_stage_complete_action)
		_cached_stage_complete_action = {}


## The compute blocks the main thread, so the pressed state must be drawn once before it starts.
func _on_advance_pressed() -> void:
	if _swallow_advance or _moment.running():
		_swallow_advance = false
		finish_bond_answer()
		return
	if _cached_advance_action.is_empty() or _advance_pending:
		return
	_advance_pending = true
	_ambush_latch = ""
	_advance_btn.disabled = true
	_cut_effects()
	if _advance_btn.theme_type_variation == &"PathAdvanceRest":
		_pulse_tend()
	advance_started.emit()
	await RenderingServer.frame_post_draw
	if is_inside_tree():
		action_requested.emit(_cached_advance_action)


## data.return_confirm_requested is a one-shot from the standoff card: open the same confirmation the
## Return button opens. A refresh that still carries the flag does not open it again.
func _sync_return_confirm(data: Dictionary) -> void:
	var requested := bool(data.get("return_confirm_requested", false))
	if requested and not _return_confirm_opened:
		_on_return_pressed()
	_return_confirm_opened = requested


## The Return button only opens the confirmation. The modal's Confirm button sends the action.
func set_pack_open(open: bool) -> void:
	_pack_hud.set_open(open)


func _on_return_pressed() -> void:
	if _cached_return_action.is_empty():
		return
	modal_requested.emit(&"realm.return_home", {
		"confirm": true,
		"action": _cached_return_action.duplicate(true),
		"carry": _cached_carry_preview.duplicate(true),
	})


func _on_begin_pressed() -> void:
	if _cached_start_action.is_empty() or _is_zooming:
		return
	_cancel_preview_transition()
	_is_zooming         = true
	_begin_btn.disabled = true
	if _begin_btn.has_focus():
		_begin_btn.release_focus()
	if _back_btn.has_focus():
		_back_btn.release_focus()

	_preview_transition_tween = create_tween()
	_preview_transition_tween.set_ease(Tween.EASE_IN)
	_preview_transition_tween.set_trans(Tween.TRANS_QUAD)

	var zoom_seconds := _pres("zoom_seconds", 0.35)
	var target_scale := Vector2(_preview_scale * _ZOOM_SCALE_MUL, _preview_scale * _ZOOM_SCALE_MUL)
	var current_pos  := _board_root.position
	var map_offset   := _preview_center - current_pos
	var target_pos   := _preview_center - map_offset * _ZOOM_SCALE_MUL

	_preview_transition_tween.parallel().tween_property(_board_root, "scale",    target_scale,      zoom_seconds)
	_preview_transition_tween.parallel().tween_property(_board_root, "position", target_pos,        zoom_seconds)
	_preview_transition_tween.parallel().tween_property(_stage_info, "modulate", Color(1, 1, 1, 0), zoom_seconds)
	_preview_transition_tween.parallel().tween_property(_back_btn,   "modulate", Color(1, 1, 1, 0), zoom_seconds)

	_preview_transition_tween.finished.connect(_on_zoom_finished)


func _on_zoom_finished() -> void:
	_preview_transition_tween = null
	action_requested.emit(_cached_start_action)


func _cancel_preview_transition() -> void:
	if _preview_transition_tween != null and _preview_transition_tween.is_valid():
		_preview_transition_tween.kill()
	_preview_transition_tween = null


func _on_back_pressed() -> void:
	if not _cached_back_action.is_empty():
		action_requested.emit(_cached_back_action)


func _on_choice_pressed(index: int) -> void:
	if index < 0 or index >= _choice_actions.size():
		return
	var act_v: Variant = _choice_actions[index]
	var act: Dictionary = act_v if act_v is Dictionary else {}
	if act.is_empty():
		return
	_sit_overlay.hide()
	_choice_container.visible = false
	_ignore_btn.visible       = false
	_choice_actions = []
	action_requested.emit(act)


func _on_dismiss_pressed() -> void:
	_sit_overlay.hide()
	_ignore_btn.visible = false
	_choice_container.visible = false
	if not _cached_overlay_action.is_empty():
		# Pre-combat transition beat: brief flash when handing off to a combat-track
		# situation. Purely cosmetic; the action still dispatches immediately after.
		if str(_cached_overlay_action.get("type", "")) == "stage.engage_situation" \
				and _COMBAT_TRACK_TYPES.has(_pending_sit_type):
			_play_transition_flash()
		action_requested.emit(_cached_overlay_action)
		_cached_overlay_action = {}
		_pending_sit_type = ""


func _on_ignore_pressed() -> void:
	_sit_overlay.hide()
	_ignore_btn.visible = false
	_choice_container.visible = false
	if not _cached_ignore_action.is_empty():
		action_requested.emit(_cached_ignore_action)
		_cached_ignore_action = {}


func _on_overlay_action(action: Dictionary) -> void:
	action_requested.emit(action)


# ─── Helpers ─────────────────────────────────────────────────────────────────

# ── V2-STAGE-004 Phase 5 travel-beat helpers ─────────────────────────────────

## Called after each travel tween segment: dims one more step diamond.
func _on_step_consumed(spent: int) -> void:
	if _step_budget > 0:
		_step_progress_bar.call("set_spent", spent)


## Drop a fading ghost footprint at a vacated cell (board-local pixel). Called from the
## travel-tween segment chain so the trail appears along the traveled path and fades out.
func _drop_travel_ghost(vacated_local: Vector2) -> void:
	if _ghost_layer != null:
		_ghost_layer.call("drop_ghost", vacated_local)


## Gate for _play_travel_snippet: presents a given snippet text at most once.
## FlowRuntime clears explore_map["travel_snippet"] only at the START of
## stage.advance_turn; every other action handler (dismiss_overlay, ignore_situation,
## resolve_situation_choice, engage_situation, disengage_contact, ...) rebuilds the
## snapshot via StageExploreSnapshotBuilder.build() directly, which re-projects
## whatever text is still sitting in explore_map — so without this de-dupe the same
## line would replay on every subsequent non-advance re-render. Comparing against the
## last-presented text (updated on every call, including the "" clear case) keeps
## presentation exactly-once while still allowing a genuinely new/different snippet
## (or the field going back to empty) to be picked up immediately.
func _maybe_play_travel_snippet(snippet: String, delay: float = 0.0) -> void:
	if snippet == _last_played_snippet:
		return
	_last_played_snippet = snippet
	_play_travel_snippet(snippet, delay)


## Ghost-text snippet fading in/out during the travel tween. No-op when empty.
func _play_travel_snippet(snippet: String, delay: float = 0.0) -> void:
	if _snippet_tween != null and _snippet_tween.is_valid():
		_snippet_tween.kill()
	if snippet.is_empty():
		_travel_snippet_lbl.visible = false
		return
	_travel_snippet_lbl.text     = snippet
	_travel_snippet_lbl.visible  = true
	_travel_snippet_lbl.modulate = Color(1, 1, 1, 0)
	_snippet_tween = create_tween()
	if delay > 0.0:
		_snippet_tween.tween_interval(delay)
	_snippet_tween.tween_property(_travel_snippet_lbl, "modulate:a", 1.0, _pres("snippet_fade_in_seconds", 0.4))
	_snippet_tween.tween_interval(_pres("snippet_hold_seconds", 2.1))
	_snippet_tween.tween_property(_travel_snippet_lbl, "modulate:a", 0.0, _pres("snippet_fade_out_seconds", 0.5))
	_snippet_tween.tween_callback(func() -> void: _travel_snippet_lbl.visible = false)


## Party-token speech bubble during travel, fed to the instanced BarkPopupLayer. _process keeps it on the token.
## Builds one synthetic event for the "party" actor. No-op when travel_bark is empty.
func _play_travel_bark(data: Dictionary) -> void:
	if _bark_layer == null:
		return
	var tb_v: Variant  = data.get("travel_bark", {})
	var tb: Dictionary = tb_v if tb_v is Dictionary else {}
	var line := str(tb.get("line", ""))
	if line.is_empty():
		return
	_bark_layer.call("show_barks", [{
		"actor_id":    "party",
		"bark_line":   line,
		"screen_pos":  _party_bark_anchor(),
		"is_response": false,
	}])


## 200ms flash/fade overlay when handing off to combat. Cosmetic only.
func _play_transition_flash() -> void:
	_transition_flash.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	var half := _pres("flash_half_seconds", 0.1)
	tw.tween_property(_transition_flash, "modulate:a", 1.0, half)
	tw.tween_property(_transition_flash, "modulate:a", 0.0, half)


## The label of the active Directive, read from the snapshot's own list. "None" when it has none.
func _active_directive_label(dir_data: Dictionary) -> String:
	var entries_v: Variant = dir_data.get("directives", [])
	for entry_v in (entries_v if entries_v is Array else []):
		var entry: Dictionary = entry_v if entry_v is Dictionary else {}
		if str(entry.get("id", "")) == str(dir_data.get("active_id", "")) and not str(entry.get("label", "")).is_empty():
			return str(entry["label"])
	return "None"


# ─── Contact conversation ─────────────────────────────────────────────────────

func _show_contact_panel(contact: Dictionary, data: Dictionary, actions: Dictionary) -> void:
	var role        := str(contact.get("role", ""))
	var role_label  := str(contact.get("role_label", role.capitalize()))
	var npc_name    := str(contact.get("name", "Unknown"))
	var disposition := str(contact.get("disposition", ""))
	var fear        := int(contact.get("fear",   50))
	var morale      := int(contact.get("morale", 50))
	var turn_cur    := int(contact.get("turn_current", 0))
	var turn_tot    := int(contact.get("turn_count",   2))

	_npc_role_badge.text         = role_label
	_npc_name_label.text         = npc_name
	_npc_disposition_lbl.text    = _disposition_cue(disposition)
	var npc_line := str(contact.get("npc_line", ""))
	_npc_line_label.text         = npc_line if not npc_line.is_empty() else "..."
	_turn_counter_label.hide()

	# Ambient tint on NPC zone — emotional state communicated as colour, no numbers
	var npc_style := StyleBoxFlat.new()
	npc_style.bg_color = _npc_ambient_color(fear, morale)
	npc_style.set_corner_radius_all(6)
	npc_style.content_margin_left   = 12.0
	npc_style.content_margin_top    = 10.0
	npc_style.content_margin_right  = 12.0
	npc_style.content_margin_bottom = 10.0
	_npc_zone.add_theme_stylebox_override("panel", npc_style)

	# Show reaction word (NPC's emotional response from previous turn) with fade-in
	var reaction_word := str(contact.get("npc_reaction_word", ""))
	if not reaction_word.is_empty():
		_npc_reaction_label.text      = reaction_word
		_npc_reaction_label.modulate  = Color(1.0, 1.0, 1.0, 0.0)
		_npc_reaction_label.visible   = true
		var rw_tween := create_tween()
		rw_tween.tween_property(_npc_reaction_label, "modulate:a", 1.0, _pres("reaction_fade_in_seconds", 0.35))
	else:
		_npc_reaction_label.visible = false

	# Determine echo chip mode
	var responses_v: Variant = data.get("contact_responses", [])
	var responses: Array = responses_v if responses_v is Array else []
	var bids_v: Variant = data.get("contact_echo_bids", [])
	var bids: Array = bids_v if bids_v is Array else []

	var consult_v: Variant = actions.get("cta.consult_echoes", {})
	_contact_consult_action = consult_v if consult_v is Dictionary else {}
	var dis_v: Variant = actions.get("cta.disengage_contact", {})
	_contact_disengage_action = dis_v if dis_v is Dictionary else {}

	_is_picker_mode = responses.is_empty() and not _contact_consult_action.is_empty()
	if _is_picker_mode:
		_build_picker_chips(bids)
		_confirm_selection_btn.visible = true
	else:
		_build_response_chips(responses, actions)
		_confirm_selection_btn.visible = false

	# Disable advance/return while conversation is active
	_advance_btn.disabled = true
	_return_btn.disabled  = true

	_dim_overlay.visible   = true
	_contact_panel.visible = true


func _hide_contact_panel() -> void:
	_dim_overlay.visible    = false
	_contact_panel.visible  = false
	_contact_disengage_action.clear()
	_contact_speak_actions.clear()
	_contact_consult_action.clear()
	_picker_selected_ids.clear()
	_picker_chip_nodes.clear()
	_is_picker_mode = false


func _npc_ambient_color(fear: int, morale: int) -> Color:
	if fear > 65:
		return Color(0.20, 0.06, 0.06, 0.90)   # deep red — frightened
	elif fear > 45:
		return Color(0.20, 0.12, 0.04, 0.90)   # amber — unsettled
	elif morale >= 60 and fear <= 30:
		return Color(0.05, 0.18, 0.10, 0.90)   # jade — settled / calm
	else:
		return Color(0.07, 0.07, 0.12, 0.90)   # neutral dark


func _disposition_cue(disposition: String) -> String:
	match disposition:
		"bold":       return "speaks directly"
		"reflective": return "chooses words carefully"
		"protective": return "stands with arms crossed"
		"wary":       return "eyes keep moving"
		"grieving":   return "voice is very still"
		"proud":      return "holds their ground"
		_:            return ""




func _build_response_chips(responses: Array, actions: Dictionary) -> void:
	for child in _echo_chips_container.get_children():
		child.queue_free()
	_contact_speak_actions.clear()
	_picker_chip_nodes.clear()

	for resp_v in responses:
		var resp: Dictionary = resp_v if resp_v is Dictionary else {}
		var echo_id           := str(resp.get("echo_id", ""))
		var calling           := str(resp.get("calling", ""))
		var emotional_status  := str(resp.get("emotional_status", ""))
		var response_text     := str(resp.get("response_text", ""))
		var stat_texture      := str(resp.get("stat_texture", ""))
		var bid_type          := str(resp.get("bid_type", ""))

		if echo_id.is_empty():
			continue

		var act_v: Variant = actions.get("cta.speak_response." + echo_id, {})
		var act: Dictionary = act_v if act_v is Dictionary else {}
		_contact_speak_actions[echo_id] = act

		var chip: PanelContainer = _build_echo_chip(
			echo_id, calling, emotional_status, response_text, stat_texture, bid_type, false
		)
		_echo_chips_container.add_child(chip)
		_picker_chip_nodes[echo_id] = chip

		var chip_btn: Button = chip.get_node_or_null("ChipButton") as Button
		if chip_btn != null:
			chip_btn.pressed.connect(_on_chip_speak.bind(echo_id))


func _build_picker_chips(bids: Array) -> void:
	for child in _echo_chips_container.get_children():
		child.queue_free()
	_contact_speak_actions.clear()
	_picker_chip_nodes.clear()
	_picker_selected_ids.clear()
	_confirm_selection_btn.disabled = true

	for bid_v in bids:
		var bid: Dictionary = bid_v if bid_v is Dictionary else {}
		var echo_id          := str(bid.get("echo_id",          ""))
		var echo_name        := str(bid.get("echo_name",        ""))
		var calling          := str(bid.get("calling",          ""))
		var emotional_status := str(bid.get("emotional_status", ""))
		var hint             := str(bid.get("hint",             ""))
		var bid_type         := str(bid.get("bid_type",         ""))

		if echo_id.is_empty():
			continue

		# Build chip — calling in calling slot, hint in response_text slot, emotional_status drives dot.
		var chip: PanelContainer = _build_echo_chip(
			echo_id, calling, emotional_status, hint, "", bid_type, false
		)

		# Inject echo name as the first label in the chip's content VBox.
		var content_vbox: VBoxContainer = chip.get_child(0) as VBoxContainer
		if content_vbox != null:
			var name_lbl := Label.new()
			name_lbl.text = echo_name
			name_lbl.add_theme_font_size_override("font_size", 13)
			name_lbl.add_theme_color_override("font_color", Color("#E8D8B0"))
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
			content_vbox.add_child(name_lbl)
			content_vbox.move_child(name_lbl, 0)

		_echo_chips_container.add_child(chip)
		_picker_chip_nodes[echo_id] = chip

		var chip_btn: Button = chip.get_node_or_null("ChipButton") as Button
		if chip_btn != null:
			chip_btn.pressed.connect(_on_chip_toggle_picker.bind(echo_id))


func _build_echo_chip(
	echo_id:       String,
	calling:       String,
	emotional_status: String,
	response_text: String,
	stat_texture:  String,
	bid_type:      String,
	_selected:     bool
) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(140, 190)

	var chip_style := StyleBoxFlat.new()
	chip_style.bg_color = Color(0.08, 0.08, 0.14, 1.0)
	chip_style.set_corner_radius_all(6)
	chip_style.content_margin_left   = 10.0
	chip_style.content_margin_top    = 10.0
	chip_style.content_margin_right  = 10.0
	chip_style.content_margin_bottom = 10.0
	chip.add_theme_stylebox_override("panel", chip_style)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	chip.add_child(content)

	# Portrait placeholder — the status treatment below carries emotional meaning.
	var portrait_holder := Control.new()
	portrait_holder.custom_minimum_size = Vector2(56, 56)
	portrait_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(portrait_holder)

	# Calling label beneath portrait
	var calling_lbl := Label.new()
	calling_lbl.text = calling
	calling_lbl.add_theme_font_size_override("font_size", 11)
	calling_lbl.add_theme_color_override("font_color", Color("#A8865A"))
	calling_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	calling_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	content.add_child(calling_lbl)

	var emotion_dot := Label.new()
	emotion_dot.text = "● %s" % EmotionPresentation.display_name(emotional_status)
	emotion_dot.add_theme_font_size_override("font_size", 10)
	emotion_dot.add_theme_color_override("font_color", EmotionPresentation.color(emotional_status))
	emotion_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(emotion_dot)

	# Response text
	var response_lbl := Label.new()
	response_lbl.text = response_text
	response_lbl.add_theme_font_size_override("font_size", 12)
	response_lbl.add_theme_color_override("font_color", Color("#D0C0A0"))
	response_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	response_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	response_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(response_lbl)

	# Stat texture pill
	if not stat_texture.is_empty():
		var pill_lbl := Label.new()
		pill_lbl.text = stat_texture
		pill_lbl.add_theme_font_size_override("font_size", 10)
		pill_lbl.add_theme_color_override("font_color", Color(0.533, 0.533, 0.6, 1.0))
		pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(pill_lbl)

	# Bid badge
	if not bid_type.is_empty():
		var bid_badge := Label.new()
		bid_badge.text = "⬥"
		bid_badge.add_theme_font_size_override("font_size", 10)
		bid_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		match bid_type:
			"alignment": bid_badge.add_theme_color_override("font_color", Color("#C8A96E"))
			"reactive":  bid_badge.add_theme_color_override("font_color", Color("#C87830"))
			_:           bid_badge.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5, 1.0))
		content.add_child(bid_badge)

	# Invisible full-coverage button on top — tap portrait = tap button
	var chip_btn := Button.new()
	chip_btn.name = "ChipButton"
	chip_btn.flat = true
	chip_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chip.add_child(chip_btn)

	# Store echo_id as metadata for later reference
	chip.set_meta("echo_id", echo_id)

	return chip


func _refresh_picker_chip_states() -> void:
	var selected_count: int = _picker_selected_ids.size()
	for eid_v: Variant in _picker_chip_nodes:
		var eid: String = str(eid_v)
		var chip_v: Variant = _picker_chip_nodes[eid]
		var chip: PanelContainer = chip_v as PanelContainer
		if chip == null or not is_instance_valid(chip):
			continue
		var chip_style := StyleBoxFlat.new()
		chip_style.set_corner_radius_all(6)
		chip_style.content_margin_left   = 10.0
		chip_style.content_margin_top    = 10.0
		chip_style.content_margin_right  = 10.0
		chip_style.content_margin_bottom = 10.0
		if eid in _picker_selected_ids:
			chip_style.bg_color = Color(0.15, 0.28, 0.20, 1.0)
			chip.modulate.a = 1.0
		elif selected_count >= 3:
			chip_style.bg_color = Color(0.08, 0.08, 0.14, 1.0)
			chip.modulate.a = 0.4
		else:
			chip_style.bg_color = Color(0.08, 0.08, 0.14, 1.0)
			chip.modulate.a = 1.0
		chip.add_theme_stylebox_override("panel", chip_style)


# ─── Contact button handlers ──────────────────────────────────────────────────

func _on_chip_speak(echo_id: String) -> void:
	var act_v: Variant = _contact_speak_actions.get(echo_id, {})
	var act: Dictionary = act_v if act_v is Dictionary else {}
	if act.is_empty():
		return
	# Dim unchosen echo chips
	for eid_v: Variant in _picker_chip_nodes:
		var eid: String = str(eid_v)
		if eid != echo_id:
			var chip_v: Variant = _picker_chip_nodes[eid]
			var chip: PanelContainer = chip_v as PanelContainer
			if chip != null and is_instance_valid(chip):
				chip.modulate.a = 0.4
	action_requested.emit(act)


func _on_chip_toggle_picker(echo_id: String) -> void:
	if echo_id in _picker_selected_ids:
		_picker_selected_ids.erase(echo_id)
	elif _picker_selected_ids.size() < 3:
		_picker_selected_ids.append(echo_id)
	_refresh_picker_chip_states()
	_confirm_selection_btn.disabled = _picker_selected_ids.is_empty()


func _on_confirm_selection_pressed() -> void:
	if _picker_selected_ids.is_empty() or _contact_consult_action.is_empty():
		return
	var act: Dictionary = _contact_consult_action.duplicate()
	act["echo_ids"] = _picker_selected_ids.duplicate()
	action_requested.emit(act)
	_picker_selected_ids.clear()


func _on_disengage_pressed() -> void:
	if not _contact_disengage_action.is_empty():
		action_requested.emit(_contact_disengage_action)
	_hide_contact_panel()

func _apply_responsive_layout() -> void:
	var insets: Vector4 = _layout.get("safe_insets", Vector4.ZERO)
	var top := maxf(_CONTENT_EDGE, float(ceilf(insets.y)))
	var left := maxf(_CONTENT_EDGE, float(ceilf(insets.x)))
	var right := maxf(_CONTENT_EDGE, float(ceilf(insets.z)))
	var chrome_exclusion := ceilf(insets.w)
	var logical_size_v: Variant = _layout.get("logical_size", Vector2.ZERO)
	var logical_size: Vector2 = logical_size_v if logical_size_v is Vector2 else Vector2.ZERO
	if logical_size.x <= 0.0 or logical_size.y <= 0.0:
		logical_size = get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	var profile := str(_layout.get("profile", "standard"))
	var target_hud_width := _TOP_HUD_STANDARD_WIDTH
	match profile:
		"compact":
			target_hud_width = _TOP_HUD_COMPACT_WIDTH
		"wide":
			target_hud_width = _TOP_HUD_WIDE_WIDTH
	var available_hud_width := maxf(
		0.0,
		logical_size.x - left - right - _DIRECTIVE_BADGE_WIDTH - _TOP_HUD_SEPARATION
	)
	var hud_width := minf(target_hud_width, available_hud_width)
	_hud_strip.offset_left = left
	_hud_strip.offset_top = top
	_hud_strip.offset_right = left + hud_width
	_hud_strip.offset_bottom = top + _TOP_HUD_HEIGHT
	if _pack_hud != null:
		_pack_hud.offset_left = left
		_pack_hud.offset_top = top + _TOP_HUD_HEIGHT + 8.0
		_pack_hud.offset_right = left + 300.0
		_pack_hud.offset_bottom = _pack_hud.offset_top + 106.0
	var stage_info_height := (
		_STAGE_INFO_COMPACT_HEIGHT
		if profile == "compact"
		else _STAGE_INFO_DEFAULT_HEIGHT
	)
	_back_btn.offset_left = left
	_back_btn.offset_top = top
	_back_btn.offset_right = _back_btn.offset_left + 80.0
	_back_btn.offset_bottom = _back_btn.offset_top + 48.0
	var stage_info_safe_left := left
	if profile == "compact":
		stage_info_safe_left = _back_btn.offset_right + 16.0
	var available_info_width := maxf(0.0, logical_size.x - stage_info_safe_left - right)
	var stage_info_width := minf(_STAGE_INFO_MAX_WIDTH, available_info_width)
	var stage_info_left := stage_info_safe_left + maxf(0.0, (available_info_width - stage_info_width) * 0.5)
	_stage_info.offset_left = stage_info_left
	_stage_info.offset_right = stage_info_left + stage_info_width
	_stage_info.offset_top = top
	_stage_info.offset_bottom = top + stage_info_height
	if _info_columns != null:
		# ScrollContainer does not guarantee an HBox child receives the viewport
		# width when its wrapped labels report a tiny intrinsic minimum. Give the
		# authored two-column body and its children concrete widths so autowrap
		# cannot feed an artificially tall minimum back into the container.
		var info_body_width := maxf(0.0, stage_info_width - 48.0)
		var column_content_width := maxf(0.0, info_body_width - 24.0)
		var stage_summary_width := floorf(column_content_width / 3.0)
		var vow_summary_width := column_content_width - stage_summary_width
		_info_columns.custom_minimum_size.x = info_body_width
		_stage_summary.custom_minimum_size.x = stage_summary_width
		_stage_title.custom_minimum_size.x = stage_summary_width
		_vow_summary.custom_minimum_size.x = vow_summary_width
		_vow_proverb_label.custom_minimum_size.x = vow_summary_width
		_vow_hint_label.custom_minimum_size.x = vow_summary_width
	_bottom_hud_region.offset_left = left
	_bottom_hud_region.offset_right = -right
	_bottom_hud_region.offset_bottom = -chrome_exclusion - PathHudSizes.band_height(_presentation, logical_size.y) - _band_gap(logical_size.y)
	_bottom_hud_region.offset_top = _bottom_hud_region.offset_bottom - _BOTTOM_HUD_HEIGHT
	_apply_action_bar_sizes(logical_size.y)
	# A layout can arrive before the nodes.
	if _bar_slot == null:
		return
	# Explore: the row is the mockup's compact centred group (Sanctum, bar slot, Advance). Preview: Begin spans the region.
	var spare := maxf(0.0, logical_size.x - left - right - _action_bar.get_combined_minimum_size().x) * 0.5 if _bar_slot.visible else 0.0
	_action_bar.offset_left = spare
	_action_bar.offset_right = -spare
	_apply_hud_text_sizes(logical_size.y)
	_directive_badge.offset_right = -right
	_directive_badge.offset_left = _directive_badge.offset_right - _DIRECTIVE_BADGE_WIDTH
	_directive_badge.offset_top = top + (_TOP_HUD_HEIGHT - _DIRECTIVE_BADGE_HEIGHT) * 0.5
	_directive_badge.offset_bottom = _directive_badge.offset_top + _DIRECTIVE_BADGE_HEIGHT

## Top-left card without a panel: the outline width and the vignette are shares of the logical height, with a floor and a cap.
func _apply_hud_text_sizes(logical_height: float) -> void:
	var outline := int(ShareSize.px(_presentation, "hud_outline", logical_height, 0.0028, 2.0, 4.0))
	for label: Label in [_turn_label, _objectives_label, _party_state_label]:
		label.add_theme_constant_override("outline_size", outline)
	_hud_vignette.fit(_presentation, "hud_vignette", logical_height, Vector3(0.778, 480.0, 840.0), Vector3(0.264, 150.0, 285.0))


## Path button widths, the bar slot and the quiet button height: a share of the logical height, with a floor and a cap. The primary height
## stays 56 (the project CTA height): the bottom region is 32 step row + 12 gap + 56, and the camera frame reads that budget.
func _apply_action_bar_sizes(logical_height: float) -> void:
	var quiet_h := ShareSize.px(_presentation, "path_quiet_height", logical_height, 0.0667, 48.0, 56.0)
	_advance_btn.custom_minimum_size.x = ShareSize.px(_presentation, "path_advance_width", logical_height, 0.236, 160.0, 260.0)
	_stage_complete_btn.custom_minimum_size.x = ShareSize.px(_presentation, "path_complete_width", logical_height, 0.25, 180.0, 300.0)
	_return_btn.custom_minimum_size = Vector2(ShareSize.px(_presentation, "path_quiet_width", logical_height, 0.208, 140.0, 220.0), quiet_h)
	if _bar_slot != null:
		_bar_slot.custom_minimum_size.x = PathHudSizes.bar_width(_presentation, logical_height)


func _explore_requests_modal(data: Dictionary, actions: Dictionary) -> bool:
	if bool(data.get("return_confirm_requested", false)):
		return true
	var contact_v: Variant = data.get("contact_pending", {})
	if contact_v is Dictionary and not (contact_v as Dictionary).is_empty():
		return true
	var return_v: Variant = data.get("return_home_result", {})
	if return_v is Dictionary and not (return_v as Dictionary).is_empty():
		return true
	var pending_v: Variant = data.get("situation_pending", {})
	var engage_v: Variant = actions.get("cta.engage_situation", {})
	if pending_v is Dictionary and engage_v is Dictionary \
			and not (pending_v as Dictionary).is_empty() \
			and not (engage_v as Dictionary).is_empty():
		return true
	return data.has("situation_overlay")


## The shell hands focus back here after a card bubble is dismissed.
func focus_advance() -> void:
	if _advance_btn.is_visible_in_tree() and not _advance_btn.disabled:
		FocusReturn.give(_advance_btn)


func _explore_spatial_rect(layout: Dictionary) -> Rect2:
	var logical_size: Vector2 = layout.get("logical_size", Vector2.ZERO)
	if logical_size.x <= 0.0 or logical_size.y <= 0.0:
		logical_size = get_viewport_rect().size
	var insets: Vector4 = layout.get("safe_insets", Vector4.ZERO)
	var left := maxf(_CONTENT_EDGE, ceilf(insets.x))
	var top := maxf(_CONTENT_EDGE, ceilf(insets.y)) + _TOP_HUD_HEIGHT + _TOP_HUD_SEPARATION
	var right := maxf(_CONTENT_EDGE, ceilf(insets.z))
	var bottom := (
		logical_size.y
		- ceilf(insets.w)
		- PathHudSizes.band_height(_presentation, logical_size.y)
		- PathHudSizes.band_gap(_presentation, logical_size.y)
		- _BOTTOM_HUD_HEIGHT
		- _CHROME_SEPARATION
	)
	return Rect2(
		Vector2(left, top),
		Vector2(maxf(0.0, logical_size.x - left - right), maxf(0.0, bottom - top))
	)

# ─── Board camera ─────────────────────────────────────────────────────────────

# CanvasLayer visibility and Camera2D.enabled do not follow this Control. A hidden screen draws no
# world and drives no camera, and the preview has no camera at all (it fits BoardRoot itself).
func _sync_world_visibility() -> void:
	var shown := is_visible_in_tree()
	if _transient_layer != null:
		_transient_layer.visible = shown
	if _world_layer != null:
		_world_layer.visible = shown
	if camera != null:
		camera.enabled = shown and _current_mode == &"explore"
	if not shown:
		_pointer.reset()
		if camera != null:
			camera.cancel_shake()


# A release lost to a focus change would leave a finger counted or a drag owned. Both notifications
# are handled; the reset is idempotent.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pointer.reset()


## Counts fingers for the pinch rule. Never marks the event handled.
func _input(event: InputEvent) -> void:
	# The Advance key is not lost while the moment runs, although the button has no focus yet.
	if _moment.running() and is_visible_in_tree() and event.is_action_pressed("ui_accept"):
		var owner_node := get_viewport().gui_get_focus_owner()
		if owner_node == null or owner_node == _advance_btn:
			# The shell never sees this key, and the moment's end gives focus back.
			FocusReturn.note(event, owner_node)
			finish_bond_answer()
			get_viewport().set_input_as_handled()
			return
	if _current_mode == &"explore" and is_visible_in_tree():
		_pointer.note_touch(event)


# This root is a full-rect STOP Control, so it only sees presses on open board: buttons, panels and
# the action bar sit above it and take their own presses.
func _gui_input(event: InputEvent) -> void:
	if _current_mode == &"explore" and _pointer.handle_event(event):
		accept_event()


func _on_pointer_tap(pos: Vector2) -> void:
	var target := _target_at_cell(_cell_at_viewport_point(get_global_transform_with_canvas() * pos))
	if target.is_empty():
		camera.deselect()
	else:
		select_board_target(target)
		if target == _PARTY_TARGET and not _is_travelling() and not _ambush_locked:
			why_requested.emit()


## Locks the camera onto the party ("" and "party", which is what any echo card sends) or onto a
## revealed situation by id. Any other id does nothing. Public: RealmShell forwards echo-card taps here.
func select_board_target(target_id: String) -> void:
	if _current_mode != &"explore" or _party_cell.x < 0:
		return
	var target := _PARTY_TARGET if target_id.is_empty() else target_id
	if target != _PARTY_TARGET and not _situation_cells.has(target):
		return
	camera.select(target)
	_push_camera_follow_target()


## The party wins a shared cell. Returns "" on empty board.
func _target_at_cell(cell: Vector2i) -> String:
	if cell == _party_cell:
		return _PARTY_TARGET
	for sit_id in _situation_cells:
		if _situation_cells[sit_id] == cell:
			return str(sit_id)
	return ""


func _cell_at_viewport_point(viewport_point: Vector2) -> Vector2i:
	return _board.local_to_map(_board.get_global_transform_with_canvas().affine_inverse() * viewport_point)


## Pushes the lock target for the current camera mode. Called on select, on every snapshot and every
## frame in explore, so the camera's own follow chases the drawn party token.
func _push_camera_follow_target() -> void:
	if camera == null:
		return
	match camera.mode:
		BoardCameraController.Mode.FOLLOW_ACTOR:
			if camera.target_id == _PARTY_TARGET:
				camera.set_follow_target_local(_party_token_world())
			elif _situation_cells.has(camera.target_id):
				camera.set_follow_target_local(_board.to_global(_board.map_to_local(_situation_cells[camera.target_id])))
			else:
				# The locked situation is gone: follow the party.
				camera.follow_party()
				camera.set_follow_target_local(_party_token_world())
		BoardCameraController.Mode.FOLLOW_PARTY:
			camera.set_follow_target_local(_party_token_world())


func _on_travel_segment(step_local: Vector2, duration: float) -> void:
	_party_layer.call("set_party_position", step_local, duration)


## Where the party token is drawn now, in world space. At rest it is its cell centre. During a walk it
## is the drawn position, so the camera never gets ahead of the token.
func _party_token_world() -> Vector2:
	# A hold needs a running walk: whatever ended it, the camera never stays off the token.
	if _cam_hold and not _is_travelling():
		_cam_hold = false
	return _board.to_global(_cam_focus if _cam_hold else _party_layer.call("display_position") as Vector2)


# ─── Stop beats: one clock, started by the walk tween ────────────────────────

## [budget, lost to readiness, crossed out]. `commitment_depth` already includes the readiness loss, so
## crossed >= lost; a snapshot without it falls back to effective_steps.
func _step_counts(data: Dictionary) -> Array[int]:
	var budget := maxi(int(data.get("step_budget", 0)), 0)
	var effective := clampi(int(data.get("effective_steps", budget)), 0, budget)
	var depth := clampi(int(data.get("commitment_depth", effective)), 0, effective)
	return [budget, budget - effective, budget - depth]


## Beat times in seconds from the end of the walk. The mark and the pulse are played by RealmShell on
## `stop_beat`; the shake and the crosses are played here. Presentation only.
func _build_stop_plan(data: Dictionary) -> Dictionary:
	var reduced := StopMarkMotion.reduced
	var fade := _pres("reduced_motion_fade_seconds", 0.15)
	var gap := _pres("beat_gap_seconds", 0.05)
	var stop_v: Variant = data.get("stop", {})
	var stop: Dictionary = stop_v if stop_v is Dictionary else {}
	var why_v: Variant = data.get("travel_why", {})
	var why: Dictionary = why_v if why_v is Dictionary else {}
	var has_mark := StopGlyphs.texture(str(stop.get("kind", ""))) != null
	var named := has_mark and str(why.get("named_echo_name", "")) != "" and str(stop.get("echo_id", "")) != ""
	var steps := _step_counts(data)
	var lost: int = steps[1]
	var crossed: int = steps[2]
	var t := 0.0 if reduced else _pres("stop_rest_seconds", 0.1)
	var plan := { "lost": lost, "crossed": crossed, "named": named, "cross_at": -1.0, "mark_at": -1.0, "pulse_at": -1.0 }
	var any_beat := false
	if crossed > 0:
		plan["cross_at"] = t
		var crosses := float(crossed - 1) * _pres("cross_stagger_seconds", 0.06) + _pres("cross_in_seconds", 0.12)
		var shake := BoardHazardCue.num(_presentation, "readiness_shake_seconds") if lost > 0 else 0.0
		t += fade if reduced else maxf(shake, crosses)
		any_beat = true
		if has_mark:
			t += gap
	if has_mark:
		plan["mark_at"] = t
		t += StopMarkMotion.settle_seconds(_presentation, named)
		any_beat = true
	plan["ready_at"] = t
	if named and not reduced:
		plan["pulse_at"] = t + gap
	plan["snippet_at"] = t + (gap if any_beat else 0.0)
	return plan


## The walk has ended. Advance is ready now; the stop beats never block a press (a press cuts them).
func _begin_stop_beats() -> void:
	if _fx_pending and not _end_shake.is_empty():
		_shake_camera("unstable", _end_shake[0], _end_shake[1])
	_end_shake = []
	_fire_effect_feedback()
	_on_input_ready()
	if _stop_plan.is_empty():
		return
	if _stop_tween != null and _stop_tween.is_valid():
		_stop_tween.kill()
	_stop_tween = create_tween()
	var cursor := 0.0
	var events: Array = []
	if float(_stop_plan["cross_at"]) >= 0.0:
		events.append([float(_stop_plan["cross_at"]), _play_cross_beat])
	if float(_stop_plan["mark_at"]) >= 0.0:
		events.append([float(_stop_plan["mark_at"]), _emit_beat.bind(&"mark")])
	if float(_stop_plan["pulse_at"]) >= 0.0:
		events.append([float(_stop_plan["pulse_at"]), _emit_beat.bind(&"pulse")])
	for e in events:
		_stop_tween.tween_interval(maxf(0.0, float(e[0]) - cursor))
		_stop_tween.tween_callback(e[1])
		cursor = maxf(cursor, float(e[0]))


func _emit_beat(beat: StringName) -> void:
	stop_beat.emit(beat)


## Crosses every step the Advance cannot use. Only readiness (lost > 0) also shakes the camera.
func _play_cross_beat() -> void:
	var reduced := StopMarkMotion.reduced
	_cross_tween = create_tween().set_parallel(true)
	var cross_in := _pres("reduced_motion_fade_seconds", 0.15) if reduced else _pres("cross_in_seconds", 0.12)
	for i in int(_stop_plan["crossed"]):
		var delay := 0.0 if reduced else float(i) * _pres("cross_stagger_seconds", 0.06)
		_cross_tween.tween_method(Callable(_step_progress_bar, "set_cross_alpha").bind(i), 0.0, 1.0, cross_in) \
			.set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if reduced or int(_stop_plan["lost"]) == 0:
		return
	_shake_camera("readiness", Vector2i(_last_party_col, _last_party_row), 0)


func _on_input_ready() -> void:
	_walk_holds_advance = false
	_advance_btn.disabled = not _advance_allowed or _ambush_locked
	if _advance_btn.visible and not _advance_btn.disabled and get_viewport().gui_get_focus_owner() == null:
		FocusReturn.give(_advance_btn)


## Stops every stop effect and puts the board back to rest. The snippet fades out fast.
func _cut_effects() -> void:
	for t in [_stop_tween, _cross_tween]:
		if t != null and t.is_valid():
			t.kill()
	if camera != null:
		camera.cancel_shake()
	_step_progress_bar.call("show_crosses")
	_bond_notice.cut(_pres("reduced_motion_fade_seconds", 0.15))
	if _snippet_tween != null and _snippet_tween.is_valid():
		_snippet_tween.kill()
		if _travel_snippet_lbl.visible and _travel_snippet_lbl.modulate.a > 0.0:
			_snippet_tween = create_tween()
			_snippet_tween.tween_property(_travel_snippet_lbl, "modulate:a", 0.0, _pres("reduced_motion_fade_seconds", 0.15))
			_snippet_tween.tween_callback(func() -> void: _travel_snippet_lbl.visible = false)
		else:
			_travel_snippet_lbl.visible = false


func _exit_tree() -> void:
	if _moment.running():
		_moment.cancel()
		bond_answer_beat.emit(&"gone", _answer)
	_kill_tend_pulse()
	for t in [_travel_tween, _stop_tween, _cross_tween, _snippet_tween, _ambush_tween] + _fx_tweens:
		if t != null and t.is_valid():
			t.kill()
	if camera != null:
		camera.cancel_shake()


func _is_travelling() -> bool:
	return _travel_tween != null and _travel_tween.is_valid() and _travel_tween.is_running()


## Top edge (viewport y) of the Advance bar and its step row. RealmShell stops the why card above it.
func advance_bar_top() -> float:
	var top := _action_bar.get_global_rect().position.y
	if _step_budget_row.visible:
		top = minf(top, _step_budget_row.get_global_rect().position.y)
	return top


## Centres the painted board on the world origin at scale 1 and hands its extent to the camera.
func _frame_world() -> void:
	var rect := _preview_visual_rect(_current_map_size.x, _current_map_size.y)
	_board_root.scale = Vector2.ONE
	_board_root.position = -rect.get_center()
	_board_span_px = rect.size
	camera.configure_bounds(_board_span_px)
	camera.reclamp()


## decisions.md #70: the whole board fits the shorter viewport side, with a 10% margin.
func _min_zoom_for_span(span: Vector2) -> float:
	var view := get_viewport_rect().size
	var fit := minf(view.x, view.y) / maxf(maxf(span.x, span.y), 1.0)
	return clampf(fit * _ZOOM_FIT_FACTOR, _ZOOM_MIN_FLOOR, _ZOOM_MIN_CEILING)


## The party token's screen position in BarkPopupLayer space. The bark layer does not follow the
## camera, so the bubble keeps a readable size at any zoom.
func _party_bark_anchor() -> Vector2:
	var viewport_pos: Vector2 = _party_layer.get_global_transform_with_canvas() * (_party_layer.call("display_position") as Vector2)
	return _bark_layer.get_global_transform_with_canvas().affine_inverse() * viewport_pos


func _dict_or_empty(v: Variant) -> Dictionary:
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}

