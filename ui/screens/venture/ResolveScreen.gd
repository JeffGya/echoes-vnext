# res://ui/screens/venture/ResolveScreen.gd
# UI-003: Resolve Screen — full art implementation.
# Renders the final combat result (type "flow.resolve") emitted by
# FlowEncounterState.build_final_snapshot().
#
# Contract (UI-001):
#   set_snapshot(snap) → _clear() + _render(data, actions)
#   action_requested signal for all player interactions
#   Never reads sim internals directly
#
# Note: The echo party bar is owned by RealmShell and updated automatically
# on every snapshot. This screen only renders the result summary card.
#
# Rank colors are @export so they can be adjusted in the Godot editor
# without touching this script.
#
# V2-STAGE-004 Phase 4: the ally-recruit offer (formerly rendered here as
# %AllyRecruitOffer) now lives on SanctumScreen as the %CompanionInvite
# modal, shown on Sanctum entry. This screen no longer reads
# data.ally_recruit_offer or cta.recruit_accept/cta.recruit_decline.

class_name ResolveScreen
extends Control

signal action_requested(action: Dictionary)
signal dismiss_requested

# Purposeful informational colors — adjustable in Godot inspector per instance.
@export var rank_color_s: Color = Color("#8B6A18")  # deep gold on warm panel
@export var rank_color_a: Color = Color("#2D6A4F")  # forest green
@export var rank_color_b: Color = Color("#315E6D")  # deep mist blue
@export var rank_color_c: Color = Color("#3D2817")  # dark brown
@export var rank_color_d: Color = Color("#76562E")  # warm brass
@export var rank_color_f: Color = Color("#9B342E")  # deep terracotta

const RewardEntryScene    := preload("res://ui/components/RewardEntryItem.tscn")
const EmotionEntryScene   := preload("res://ui/components/EmotionEntryItem.tscn")
const EmotionPresentation := preload("res://ui/components/EmotionPresentation.gd")
const EffectChipScene     := preload("res://ui/components/EffectChip.tscn")
const PacePresentation    := preload("res://ui/components/PacePresentation.gd")
const PayoutCausePresentation := preload("res://ui/components/PayoutCausePresentation.gd")
const CarriedHomePresentation := preload("res://ui/components/CarriedHomePresentation.gd")
const StandoffPresentation := preload("res://ui/components/StandoffPresentation.gd")
const ActorStatusLineScene := preload("res://ui/components/ActorStatusLine.tscn")
const BondChangeRowScene := preload("res://ui/components/BondChangeRow.tscn")

# Seconds. Pacing from the approved motion mockup (stage-flow-motion.html, Direction E).
@export var home_start_delay: float = 0.5
@export var home_step: float = 0.13
@export var home_lost_hold: float = 0.55
@export var home_pause: float = 0.15
@export var rise_step: float = 0.1
@export var rise_fade: float = 0.25
@export var fade_quiet: float = 0.6
## The quiet Ase figure after the home count: smaller and muted next to the 20 px summary default.
@export var quiet_font_size: int = 16
@export var quiet_color: Color = Color("#6E6450")

## Fixed action the host dispatches once a first-time ledger is shown open (no slot, no payload).
const LEDGER_SEEN_ACTION := { "type": "resolve.ledger.mark_seen" }
## Height of the compact card without an item row: the ResultCard offsets of ResolveScreen.tscn (-238 to 238).
const CARD_BASE_HEIGHT := 476.0
## CardMargin left and right (24 each), and the room a scroll bar takes.
const BODY_SIDE_MARGINS := 48.0
const SCROLLBAR_ROOM := 16.0
## Tile flow width used only while the row has no layout yet (size 0): the 680 card less its 24 unit side margins.
const ITEM_WIDTH_FALLBACK := 632.0

@onready var _banner:            Label         = %BannerLabel
@onready var _reason:            Label         = %ReasonLabel
@onready var _outcome_line:      Label         = %OutcomeLine
@onready var _header_separator:  HSeparator    = %HeaderSeparator
@onready var _standoff_lines:    VBoxContainer = %StandoffLines
@onready var _packs_line:        Label         = %PacksLine
@onready var _open_fight_line:   Label         = %OpenFightLine
@onready var _calm_line:         Label         = %CalmLine
@onready var _repeat_line:       Label         = %RepeatLine
@onready var _fight_strip:       VBoxContainer = %FightHeader
@onready var _home_count:        Label         = %HomeCountLabel
@onready var _emotion_header:    Label         = %EmotionHeader
@onready var _story_lines:       VBoxContainer = %StoryLines
@onready var _change_line:       Label         = %ChangeLine
@onready var _objective_line:    Label         = %ObjectiveLine
@onready var _intel_line:        Label         = %IntelLine
@onready var _home_note:         Label         = %HomeNoteLabel
@onready var _marked_row:        HBoxContainer = %MarkedRow
@onready var _marked_icon:       TextureRect   = %MarkedIcon
@onready var _marked_line:       Label         = %MarkedLine
@onready var _thread_line:       Label         = %ThreadLine
@onready var _rank_chip:         PanelContainer = %RankChip
@onready var _enemies_chip:      PanelContainer = %EnemiesChip
@onready var _echoes_chip:       PanelContainer = %EchoesChip
@onready var _rounds_chip:       PanelContainer = %RoundsChip
@onready var _rank_badge:        Label         = %RankBadge
# Rank-cause note. Its text is authored in the .tscn, copy by Jeff: "The party's effort earned
# this rank" (docs/stories/pace-reward/decisions.md D-13, D-27).
@onready var _rank_cause:        Label         = %RankCauseLabel
@onready var _enemies_value:     Label         = %EnemiesDefeatedValue
@onready var _echoes_value:      Label         = %EchoesAliveValue
@onready var _rounds_key:        Label         = %RoundsKey
@onready var _rounds_value:      Label         = %RoundsValue
@onready var _summary_button:    Button        = %EarningsSummary
@onready var _item_row:          Control       = %ItemRow
@onready var _ase_total:         Label         = %AseTotalLabel
@onready var _ekwan_total:       Label         = %EkwanTotalLabel
@onready var _summary_hint:      Label         = %SummaryHintLabel
@onready var _chevron:           Label         = %ChevronLabel
@onready var _ledger:            VBoxContainer = %Ledger
@onready var _fight_header:      Label         = %FightGroupHeader
@onready var _breakdown_section: VBoxContainer = %BreakdownSection
@onready var _stage_group:       VBoxContainer = %StageGroup
@onready var _stage_section:     VBoxContainer = %StageSection
@onready var _total_value:       Label         = %TotalValue
@onready var _ekwan_line:        HBoxContainer = %EkwanLine
@onready var _ekwan_line_value:  Label         = %EkwanLineValue
@onready var _tooltip:           CauseTooltip  = %CauseTooltip
@onready var _sanctum_button:    Button        = %SanctumButton
@onready var _next_stage_button: Button        = %NextStageButton
@onready var _emotion_list:            VBoxContainer = %EmotionList
# Phase 1 Close — new nodes (authored in .tscn).
@onready var _summary_label:           Label         = %SummaryLabel
@onready var _effects_rail:            HFlowContainer = %EffectsRail
# CardContent — parent of all card sections, used for dynamic vow nodes.
@onready var _card_content:            VBoxContainer = %CardContent
# V2-VOW-002: vow outcome section nodes (authored in .tscn).
@onready var _bond_section:            VBoxContainer = %BondChangesSection
@onready var _bond_title:              Label         = %BondChangesTitle
@onready var _bond_list:               VBoxContainer = %BondChangesList
@onready var _bond_more:               Label         = %BondChangesMoreLabel
@onready var _vow_section:             VBoxContainer = %VowOutcomeSection
@onready var _vow_outcome_header:      Label         = %VowOutcomeHeader
@onready var _vow_list:                VBoxContainer = %VowOutcomeList
@onready var _vow_discovered_section:  VBoxContainer = %VowDiscoveredSection
@onready var _vow_discovered_list:     VBoxContainer = %VowDiscoveredList
@onready var _safe_frame:              MarginContainer = %SafeFrame
@onready var _result_card:             Panel = %ResultCard
@onready var _body_viewport:           Control = %BodyViewport
@onready var _scroll_body:             ScrollContainer = %ScrollContainer

var _sanctum_action:    Dictionary = {}
var _next_stage_action: Dictionary = {}
var _layout: Dictionary = {}
var _ledger_open := false
# Identity of the result on screen, without ledger_seen: the host re-renders the same result after
# the mark_seen dispatch, and that re-render must keep the ledger as the player left it.
var _result_key: int = 0
var _has_result_key := false
var _same_result := false  ## the card being drawn is the one already shown (a re-render); no second pulse
var _motion: Tween = null
var _awaiting_seen := false
var _motion_final: Callable = Callable()
# The retreat and standoff cards have no body: the card shrinks to its header and button.
var _compact_card := false
var _above_bar := false  # a scout return card ends above the party bar, so its Echo cards show
var _compact_size := Vector2(600, 320)
var _item_lines := 0
var _card_width := 680.0


# ─────────────────────────────────────────────────────────────
# UI-001 bespoke screen contract
# ─────────────────────────────────────────────────────────────

func set_snapshot(snap: Dictionary) -> void:
	assert(snap.has("type"), "ResolveScreen: snapshot missing 'type'")
	assert(snap.has("data"), "ResolveScreen: snapshot missing 'data'")
	var data: Dictionary = snap["data"]
	var key := _key_of(data)
	var same_result := _has_result_key and key == _result_key
	_has_result_key = true
	_result_key = key
	_same_result = same_result
	_clear()
	_render(data, snap.get("actions", {}))
	_present_items(data, same_result)
	_apply_profile_size()
	_finish_ledger(data, same_result)

func present(payload: Dictionary) -> void:
	var layout_v: Variant = payload.get("layout", {})
	if layout_v is Dictionary:
		set_layout(layout_v)
	var snap_v: Variant = payload.get("snapshot", {})
	if snap_v is Dictionary:
		set_snapshot(snap_v)

func set_layout(layout: Dictionary) -> void:
	_layout = layout.duplicate(true)
	if _safe_frame != null and _safe_frame.has_method("set_layout"):
		_safe_frame.call("set_layout", _layout)
	_apply_profile_size()


func _clear() -> void:
	_item_row.clear()
	_sanctum_action    = {}
	_next_stage_action = {}
	_sanctum_button.visible    = false
	_next_stage_button.visible = false
	_banner.remove_theme_color_override("font_color")
	_outcome_line.visible = false
	_standoff_lines.visible = false
	_compact_card = false
	_above_bar = false
	_body_viewport.visible = true
	_header_separator.visible = true
	_stop_motion()
	_tooltip.hide_tooltip()
	_fight_strip.visible = false
	_home_count.visible = false
	_emotion_header.text = "Echo Emotion"
	_story_lines.visible = false
	_marked_row.visible = false
	_emotion_list.remove_theme_constant_override("separation")
	for line in [_change_line, _objective_line, _intel_line, _thread_line, _home_note]:
		line.visible = false
	_ase_total.remove_theme_font_size_override("font_size")
	_ase_total.remove_theme_color_override("font_color")
	_ekwan_total.modulate.a = 1.0
	_ase_total.modulate.a = 1.0
	for chip in [_rank_chip, _enemies_chip, _echoes_chip, _rounds_chip]:
		chip.visible = true
	_rank_badge.text = "—"
	_rank_badge.remove_theme_color_override("font_color")
	_rank_cause.visible = false
	_rounds_key.remove_theme_color_override("font_color")
	_rounds_value.remove_theme_color_override("font_color")
	_summary_button.visible = false
	_ekwan_total.visible = false
	_ledger.visible = false
	_stage_group.visible = false
	_fight_header.visible = false
	_ekwan_line.visible = false
	for section in [_breakdown_section, _stage_section]:
		for row in section.get_children():
			section.remove_child(row)
			row.queue_free()
	for child in _emotion_list.get_children():
		_emotion_list.remove_child(child)
		child.queue_free()
	# Phase 1 Close: reset new nodes
	_summary_label.text    = ""
	_summary_label.visible = false
	for child in _effects_rail.get_children():
		child.queue_free()
	_effects_rail.visible = false
	_bond_section.visible = false
	_bond_more.visible = false
	for child in _bond_list.get_children():
		_bond_list.remove_child(child)
		child.queue_free()
	# V2-VOW-002: reset template-based vow sections
	_vow_section.visible = false
	_vow_outcome_header.remove_theme_color_override("font_color")
	for child in _vow_list.get_children():
		child.queue_free()
	_vow_discovered_section.visible = false
	for child in _vow_discovered_list.get_children():
		child.queue_free()


func _render(data: Dictionary, actions: Dictionary) -> void:
	# V2-ECONOMY-001: scout_return path — partial Ase, no rank/vow/next_stage
	var run_type := str(data.get("run_type", ""))
	if run_type == "scout_return" or run_type == "all_benched":
		_render_scout_return(data, actions)
		return
	if run_type == "standoff":
		_render_standoff(data, actions)
		return
	if run_type == "retreat_return":
		_render_retreat_return(data, actions)
		return
	# V2-STAGE-003: contact_result path — NPC conversation outcome
	if run_type == "contact_result":
		_render_contact_result(data, actions)
		return
	# Phase 1 Close: situation_result path — in-explore situation outcome
	if run_type == "situation_result":
		_render_situation_result(data, actions)
		return

	var victory: bool = bool(data.get("victory", false))

	_banner.text = "VICTORY" if victory else "DEFEAT"
	_reason.text = _format_reason(str(data.get("reason", "")))

	# Phase 1 Close: Summary zone
	var summary_line := str(data.get("summary_line", ""))
	if not summary_line.is_empty():
		_summary_label.text    = summary_line
		_summary_label.visible = true

	_fight_strip.visible = true
	_enemies_value.text = str(data.get("enemies_defeated", 0))
	_echoes_value.text  = str(data.get("echoes_survived", 0))
	_rounds_value.text  = str(data.get("round_ended", 0))

	# Rank badge — color is informational (S=gold, F=red)
	var rank := str(data.get("rank", "F"))
	_rank_badge.text = rank
	_rank_badge.add_theme_color_override("font_color", _rank_color(rank))

	# Pace keys exist only for a pace-mode win (decisions.md D-19); the victory check is a second guard.
	var pace_state := str(data.get("pace_state", "")) if victory else ""
	if PacePresentation.has_pace(pace_state):
		var pace_color := PacePresentation.color(pace_state, true)
		_rounds_key.add_theme_color_override("font_color", pace_color)
		_rounds_value.add_theme_color_override("font_color", pace_color)
		_rank_cause.visible = bool(data.get("pace_changed_rank", false))

	_build_ledger(data)
	if _has_cause(data.get("reward_breakdown", []), "packs_lost"):
		_outcome_line.text = PayoutCausePresentation.PACKS_LOST_LINE
		_outcome_line.visible = true

	# V2-VOICE-001: build arrival_bark lookup from actors list (echo faction only).
	var _arrival_barks: Dictionary = {}
	var _actors_v: Variant = data.get("actors", [])
	if _actors_v is Array:
		for _a_v in (_actors_v as Array):
			if _a_v is Dictionary:
				var _a: Dictionary = _a_v
				if str(_a.get("faction", "")) == "echo":
					var _ab := str(_a.get("arrival_bark", ""))
					if not _ab.is_empty():
						_arrival_barks[str(_a.get("id", ""))] = _ab

	# V2-EMOTION-002: per-echo emotion summary (unified emotional status arc).
	var emotion_summary_v: Variant = data.get("emotion_summary", [])
	var emotion_summary: Array = emotion_summary_v if emotion_summary_v is Array else []
	var _bark_rows: Array = []  # Array of [Label, String] for staggered animation
	for entry_v in emotion_summary:
		var entry: Dictionary = entry_v if entry_v is Dictionary else {}
		var row: Node = EmotionEntryScene.instantiate()
		row.get_node("%EchoNameLabel").text    = str(entry.get("name", ""))
		row.get_node("%EmotionArcLabel").text = "%s → %s" % [
			EmotionPresentation.display_name(str(entry.get("pre_emotional_status", ""))),
			EmotionPresentation.display_name(str(entry.get("post_emotional_status", ""))),
		]
		row.get_node("%RefusedLabel").visible  = bool(entry.get("refused", false))
		# Phase 1 Close: token + direction cue + KO tag
		_populate_emotion_row_extras(row, entry)
		_emotion_list.add_child(row)
		# V2-VOICE-001: add arrival bark label below this row if present.
		var _echo_id := str(entry.get("echo_id", ""))
		if _arrival_barks.has(_echo_id):
			var _bark_lbl := Label.new()
			_bark_lbl.text = "\"%s\"" % _arrival_barks[_echo_id]
			_bark_lbl.add_theme_color_override("font_color", Color("#6F5A43"))
			_bark_lbl.add_theme_font_size_override("font_size", 12)
			_bark_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
			_bark_lbl.modulate.a = 0.0  # starts invisible for stagger animation
			_emotion_list.add_child(_bark_lbl)
			_bark_rows.append(_bark_lbl)

	_add_out_rows(data)
	_build_bond_changes(data)

	# V2-VOICE-001: staggered fade-in of arrival bark labels (0.3s each, 0.6s stagger).
	if not _bark_rows.is_empty():
		for _bi in range(_bark_rows.size()):
			var _bl: Label = _bark_rows[_bi]
			var _delay: float = float(_bi) * 0.6
			var _tween: Tween = create_tween()
			_tween.tween_interval(_delay)
			_tween.tween_property(_bl, "modulate:a", 1.0, 0.3)

	# V2-VOW-002: vow outcome + discovery sections (inserted before ButtonRow).
	_build_direction_e(data)

	_build_vow_section(data)
	_build_vow_discovered_section(data)

	# Phase 1 Close: effects rail (vow + effects[] extras).
	_build_effects_rail(data)

	# Wire CTA buttons from snapshot actions.
	if actions.has("cta.continue"):
		var act_v: Variant = actions["cta.continue"]
		if act_v is Dictionary:
			_sanctum_action = act_v
			_sanctum_button.text    = str(act_v.get("label", "To Sanctum"))
			_sanctum_button.visible = true

	if actions.has("cta.next_stage"):
		var act_v: Variant = actions["cta.next_stage"]
		if act_v is Dictionary:
			_next_stage_action         = act_v
			_next_stage_button.text    = str(act_v.get("label", "Continue"))
			_next_stage_button.visible = true


# ─────────────────────────────────────────────────────────────
# Phase 1 Close: Situation Result renderer
# ─────────────────────────────────────────────────────────────

func _render_situation_result(data: Dictionary, actions: Dictionary) -> void:
	var surface := str(data.get("surface", "Situation"))
	_banner.text = surface.replace("_", " ").capitalize()
	_banner.remove_theme_color_override("font_color")

	# Verdict badge (non-combat grade slot)
	var verdict := str(data.get("verdict", ""))
	if not verdict.is_empty():
		_fight_strip.visible = true
		for chip in [_enemies_chip, _echoes_chip, _rounds_chip]:
			chip.visible = false
		_rank_badge.text    = verdict.capitalize()
		_rank_badge.add_theme_color_override("font_color", _verdict_color(verdict))

	# Summary zone
	var summary_line := str(data.get("summary_line", ""))
	if not summary_line.is_empty():
		_summary_label.text    = summary_line
		_summary_label.visible = true

	# Echo stage rows
	var emotion_summary_v: Variant = data.get("emotion_summary", [])
	var emotion_summary: Array = emotion_summary_v if emotion_summary_v is Array else []
	for entry_v in emotion_summary:
		var entry: Dictionary = entry_v if entry_v is Dictionary else {}
		var row: Node = EmotionEntryScene.instantiate()
		row.get_node("%EchoNameLabel").text   = str(entry.get("name", ""))
		row.get_node("%EmotionArcLabel").text = "%s → %s" % [
			EmotionPresentation.display_name(str(entry.get("pre_emotional_status", ""))),
			EmotionPresentation.display_name(str(entry.get("post_emotional_status", ""))),
		]
		row.get_node("%RefusedLabel").visible = bool(entry.get("refused", false))
		_populate_emotion_row_extras(row, entry)
		_emotion_list.add_child(row)
		# Per-echo bark (situation bark field)
		var bark := str(entry.get("bark", ""))
		if not bark.is_empty():
			var bark_lbl := Label.new()
			bark_lbl.text = "\"%s\"" % bark
			bark_lbl.add_theme_color_override("font_color", Color("#6F5A43"))
			bark_lbl.add_theme_font_size_override("font_size", 12)
			bark_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
			_emotion_list.add_child(bark_lbl)

	# Effects rail
	_build_effects_rail(data)

	# Found Ase waits in the packs: the Found row, the total and one plain line. The base amount shows.
	_build_ledger(data)
	var found := int(data.get("ase_gathered", 0))
	if surface == "money" and found > 0:
		_outcome_line.text = PayoutCausePresentation.SITUATION_MONEY % found
		_outcome_line.visible = true

	# Wire continue button (returns to stage explore)
	if actions.has("cta.continue"):
		var act_v: Variant = actions["cta.continue"]
		if act_v is Dictionary:
			_sanctum_action         = act_v
			_sanctum_button.text    = str(act_v.get("label", "Continue"))
			_sanctum_button.visible = true


# ─────────────────────────────────────────────────────────────
# Phase 1 Close: emotion row extras (token + direction cue + KO)
# Called for both combat and situation_result rows.
# ─────────────────────────────────────────────────────────────

func _populate_emotion_row_extras(row: Node, entry: Dictionary) -> void:
	# Token: first letter of name, colored by direction
	var token_node: Node = row.get_node_or_null("TokenCircle")
	if token_node is EchoToken:
		(token_node as EchoToken).set_echo(str(entry.get("name", "")),
			_token_color_for_direction(str(entry.get("direction", "")), str(entry.get("tag", ""))))

	# Direction cue label
	var dir_node: Node = row.get_node_or_null("%DirectionCueLabel")
	if dir_node is Label:
		var dir := str(entry.get("direction", ""))
		var cue_text: String
		match dir:
			"lift":   cue_text = "spirits lift ↑"
			"ease":   cue_text = "fear eases ↓"
			"steady": cue_text = "— steady"
			"fall":   cue_text = "shaken ↓"
			_:        cue_text = ""
		(dir_node as Label).text    = cue_text
		(dir_node as Label).visible = not cue_text.is_empty()

	# KO tag
	var ko_node: Node = row.get_node_or_null("%KoTagLabel")
	if ko_node is Label:
		(ko_node as Label).visible = str(entry.get("tag", "")) == "ko"


func _token_color_for_direction(direction: String, tag: String) -> Color:
	if tag == "ko":
		return Color("#7A5A4A")   # rust — KO / fallen
	match direction:
		"lift":   return Color("#E8A030")   # Amber — morale rising
		"steady": return Color("#E8A030")   # Amber — holding
		"ease":   return Color("#7AB5C8")   # Mist Blue — fear easing
		"fall":   return Color("#6E8FA8")   # grey-blue — shaken
		_:        return Color("#A8865A")   # Warm Brass — default


# ─────────────────────────────────────────────────────────────
# Phase 1 Close: Effects Rail builder
# Dual-source: vow_outcome + the effects[] array for item/intel/continuity extras.
# Ase, Ekwan and enemy counts live in the earnings summary and the fight strip.
# ─────────────────────────────────────────────────────────────

func _build_effects_rail(data: Dictionary) -> void:
	var chips_added := 0

	# Vow chip
	var vow_v: Variant = data.get("vow_outcome", {})
	var vow: Dictionary = vow_v if vow_v is Dictionary else {}
	var vow_event := str(vow.get("event", ""))
	if vow_event == "break":
		var chip: Node = EffectChipScene.instantiate()
		_effects_rail.add_child(chip)
		chip.call("setup", "vow", "vow fractured", "", "bad")
		chips_added += 1
	elif vow_event == "benefit" or vow_event == "compliant":
		var chip: Node = EffectChipScene.instantiate()
		_effects_rail.add_child(chip)
		chip.call("setup", "vow", "vow held", "", "good")
		chips_added += 1

	# effects[] extras (item, intel, continuity, storyweight, etc.)
	var effects_v: Variant = data.get("effects", [])
	var effects: Array = effects_v if effects_v is Array else []
	for fx_v in effects:
		var fx: Dictionary = fx_v if fx_v is Dictionary else {}
		var kind  := str(fx.get("kind",  ""))
		var label := str(fx.get("label", ""))
		var value: String = str(fx.get("value", ""))
		var tone  := str(fx.get("tone",  ""))
		if label.is_empty():
			continue
		var chip: Node = EffectChipScene.instantiate()
		_effects_rail.add_child(chip)
		chip.call("setup", kind, label, value, tone)
		chips_added += 1

	_effects_rail.visible = chips_added > 0


func _verdict_color(verdict: String) -> Color:
	match verdict:
		"carried", "good": return Color("#4CAF72")   # Akan Green
		"passed":          return Color("#C8A96E")   # Akan Gold
		"partial":         return Color("#E8A030")   # Amber
		"missed", "failed":return Color("#C05050")   # muted red
		_:                 return Color("#E8D0A0")   # Pale Kente default


# ─────────────────────────────────────────────────────────────
# Earnings summary + ledger
# ─────────────────────────────────────────────────────────────

## The earnings line and the ledger rows. The total is the data total: ase_awarded, the Ase waiting in
## the packs (_gathered_ase) and the stage payout when the card carries one. Ekwan shows only on the
## card that carries stage_payout_ekwan. The packs_lost row has no Ase to show: its line sits under the title.
func _build_ledger(data: Dictionary) -> void:
	# The outcome line names a return; its settle_* row has no label of its own on the card.
	var fight_rows := _net_consolation(_ase_rows(data.get("reward_breakdown", []))).filter(
		func(row: Dictionary) -> bool: return not str(row.get("cause", "")).begins_with("settle_") \
			and str(row.get("cause", "")) != "packs_lost")
	var stage_rows := _ase_rows(data.get("stage_payout_rows", []))
	var has_stage := not stage_rows.is_empty()
	for row in fight_rows:
		_add_row(_breakdown_section, row, PayoutCausePresentation.SCOPE_FIGHT)
	for row in stage_rows:
		_add_row(_stage_section, row, PayoutCausePresentation.SCOPE_STAGE)
	_fight_header.visible = has_stage and not fight_rows.is_empty()
	_stage_group.visible = has_stage

	var total := int(data.get("ase_awarded", 0)) + _gathered_ase(data)
	if data.has("stage_payout_ase"):
		total += int(data["stage_payout_ase"])
	_ase_total.text = "+%d Ase" % total
	_total_value.text = "= %d Ase" % total
	# The stage-ending card carries stage_payout_ekwan. A scout return carries the Ekwan it banked in
	# ekwan_awarded. A fight card has 0 there.
	var ekwan := int(data["stage_payout_ekwan"]) if data.has("stage_payout_ekwan") else int(data.get("ekwan_awarded", 0))
	_ekwan_total.text = "+%d Ekwan" % ekwan
	_ekwan_total.visible = ekwan > 0
	_ekwan_line_value.text = "+%d Ekwan" % ekwan
	_ekwan_line.visible = ekwan > 0

	var has_rows := not fight_rows.is_empty() or has_stage or ekwan > 0
	# A fight win without a packs row pays nothing and has no rows: no earnings line and no ledger.
	# A return home always shows its amounts, even +0, as a line with nothing to open.
	_summary_button.visible = has_rows or data.has("settle_outcome")
	_summary_button.disabled = not has_rows
	_summary_hint.visible = has_rows
	_chevron.visible = has_rows


## Ase found or won on this card that waits in the packs: the core key `ase_gathered` (the sum). A card
## without the key falls back to its one `encounter_gathered` row.
func _gathered_ase(data: Dictionary) -> int:
	if data.has("ase_gathered"):
		return int(data["ase_gathered"])
	for row in _ase_rows(data.get("reward_breakdown", [])):
		if str(row.get("cause", "")) == "encounter_gathered":
			return int(row.get("delta", 0))
	return 0


func _has_cause(rows_v: Variant, cause: String) -> bool:
	return _ase_rows(rows_v).any(func(row: Dictionary) -> bool: return str(row.get("cause", "")) == cause)


## Rows that show: dictionaries with a label, in Ase. Ekwan rows are ignored (no Ekwan row exists).
func _ase_rows(rows_v: Variant) -> Array:
	var out: Array = []
	if not rows_v is Array:
		return out
	for entry_v in (rows_v as Array):
		if not entry_v is Dictionary:
			continue
		var entry: Dictionary = entry_v
		if str(entry.get("label", "")).is_empty() or str(entry.get("currency", "ase")) == "ekwan":
			continue
		out.append(entry)
	return out


## A defeat sends two defeat_consolation rows (params.part base and penalty). The player sees
## one "Consolation" row with the net amount, at the place of the first.
func _net_consolation(rows: Array) -> Array:
	var out: Array = []
	var merged_at := -1
	for entry in rows:
		if str(entry.get("cause", "")) != "defeat_consolation":
			out.append(entry)
		elif merged_at < 0:
			merged_at = out.size()
			var net: Dictionary = (entry as Dictionary).duplicate(true)
			net["params"] = {}
			out.append(net)
		else:
			out[merged_at]["delta"] = int(out[merged_at]["delta"]) + int(entry.get("delta", 0))
	return out


func _add_row(section: VBoxContainer, entry: Dictionary, scope: String) -> void:
	var item: RewardEntryItem = RewardEntryScene.instantiate()
	section.add_child(item)
	item.setup(entry, scope)
	item.cause_requested.connect(_on_cause_requested)
	item.cause_released.connect(_tooltip.release)


func _on_cause_requested(anchor: Control, title: String, cause: String, params: Dictionary,
		scope: String, pinned: bool) -> void:
	_tooltip.show_for(anchor, title, PayoutCausePresentation.tooltip(cause, params, scope), pinned)


# ─────────────────────────────────────────────────────────────
# Direction E: mid-stage win card and home sequence (stage-flow-motion.html)
# ─────────────────────────────────────────────────────────────

## A fight win that ends no path: the Direction E mid-stage card. It may carry one `encounter_gathered`
## row (the fight's pay, now in the packs); any other row means the card is a ledger card.
func _is_midstage_win(data: Dictionary) -> bool:
	return bool(data.get("victory", false)) and str(data.get("run_type", "")).is_empty() \
		and _ase_rows(data.get("reward_breakdown", [])).all(
			func(row: Dictionary) -> bool: return str(row.get("cause", "")) == "encounter_gathered") \
		and _ase_rows(data.get("stage_payout_rows", [])).is_empty()


## Params of the stage `echoes_alive` row, or {} when the card has none.
func _home_params(data: Dictionary) -> Dictionary:
	for row in _ase_rows(data.get("stage_payout_rows", [])):
		if str(row.get("cause", "")) == "echoes_alive":
			var params_v: Variant = row.get("params", {})
			if params_v is Dictionary and int((params_v as Dictionary).get("started", 0)) > 0:
				return params_v
	return {}


func _echo_rows() -> Array:
	var rows: Array = []
	for child in _emotion_list.get_children():
		if child.has_node("%HomeTagLabel"):
			rows.append(child)
	return rows


func _build_direction_e(data: Dictionary) -> void:
	if not bool(data.get("victory", false)) or not str(data.get("run_type", "")).is_empty():
		return
	var home := _home_params(data)
	if _is_midstage_win(data):
		_build_midstage(data)
	elif not home.is_empty():
		_build_home(home)


## Party and state (the emotion list), then up to four lines. Each line shows only when the snapshot
## has its field: emotion_summary events, objective_overcome, intel_gained, thread_whole. No Ase
## number, no zero rows. The index and type of an objective are never shown.
func _build_midstage(data: Dictionary) -> void:
	_fight_strip.visible = false
	var summary_v: Variant = data.get("emotion_summary", [])
	_change_line.text = PayoutCausePresentation.change_line(summary_v if summary_v is Array else [])
	var objective_v: Variant = data.get("objective_overcome", {})
	var objective: Dictionary = objective_v if objective_v is Dictionary else {}
	_objective_line.text = PayoutCausePresentation.objective_line(str(objective.get("label", "")))
	_intel_line.text = PayoutCausePresentation.INTEL_LEARNED
	_thread_line.text = PayoutCausePresentation.THREAD_WHOLE
	_change_line.visible = not _change_line.text.is_empty()
	_objective_line.visible = not objective.is_empty()
	_intel_line.visible = int(data.get("intel_gained", 0)) > 0
	# Hidden when false or missing: no wording exists for a broken Thread.
	_thread_line.visible = data.get("thread_whole", false) == true
	var lines: Array = [_change_line, _objective_line, _intel_line, _thread_line].filter(func(l: Label) -> bool: return l.visible)
	_story_lines.visible = not lines.is_empty()
	var out_rows: Array = _emotion_list.get_children().filter(func(n: Node) -> bool: return n is ActorStatusLine)
	var nodes: Array = _echo_rows() + out_rows + lines
	if nodes.is_empty() or StopMarkMotion.reduced or not is_inside_tree():
		return
	_motion_final = func() -> void:
		for node in nodes:
			node.modulate.a = 1.0
	for node in nodes:
		node.modulate.a = 0.0
	_motion = create_tween()
	for i in nodes.size():
		if i > 0:
			_motion.parallel()
		var step := _motion.tween_property(nodes[i], "modulate:a", 1.0, rise_fade).set_delay(float(i) * rise_step)
		if i == 0:
			step.set_trans(Tween.TRANS_SINE)


## The party first; each Echo marked home in turn; the count completes; then the quiet Ase figure.
## A lost Echo holds a beat and is named once. No minus figure, no label for a full party.
func _build_home(home: Dictionary) -> void:
	var started := int(home["started"])
	var alive := int(home.get("alive", 0))
	var lost_names: Array = []
	var lost_v: Variant = home.get("lost", [])
	if lost_v is Array:
		for n in (lost_v as Array):
			lost_names.append(str(n))
	_echoes_chip.visible = false
	_emotion_header.text = "Echoes"
	_home_count.visible = true
	_ase_total.add_theme_font_size_override("font_size", quiet_font_size)
	_ase_total.add_theme_color_override("font_color", quiet_color)
	var plan: Array = []
	for row in _echo_rows():
		var who := (row.get_node("%EchoNameLabel") as Label).text
		var is_lost := who in lost_names
		if is_lost:
			lost_names.erase(who)
		plan.append({ "row": row, "tag": row.get_node("%HomeTagLabel"), "lost": is_lost, "name": who })
	# A name left over died in an EARLIER fight (params.lost holds the whole stage): no row of this
	# fight carries it, so one note under the rows names it. The ledger row then drops its own note,
	# so every lost Echo is named once.
	var unmatched: Array = lost_names.duplicate()
	_home_note.text = PayoutCausePresentation.lost_line_many(unmatched) if not unmatched.is_empty() else ""
	for item in _stage_section.get_children():
		if item is RewardEntryItem and (item as RewardEntryItem).cause == "echoes_alive":
			(item as RewardEntryItem).note_label.visible = false
	var final_count := PayoutCausePresentation.home_count(alive, started)
	_motion_final = func() -> void:
		for st in plan:
			if st["lost"]:
				_set_row_lost(st["row"], st["name"])
			else:
				(st["tag"] as Label).visible = true
				(st["tag"] as Label).modulate.a = 1.0
		_home_count.text = final_count
		_home_note.visible = not _home_note.text.is_empty()
		_ase_total.modulate.a = 1.0
		_ekwan_total.modulate.a = 1.0
	if StopMarkMotion.reduced or not is_inside_tree():
		_motion_final.call()
		_motion_final = Callable()
		return
	for st in plan:
		(st["tag"] as Label).text = PayoutCausePresentation.ALIVE_TAG
		if not st["lost"]:
			(st["tag"] as Label).visible = true
			(st["tag"] as Label).modulate.a = 0.0
	_home_count.text = PayoutCausePresentation.home_count(0, started)
	_ase_total.modulate.a = 0.0
	_ekwan_total.modulate.a = 0.0
	_motion = create_tween()
	_motion.tween_interval(home_start_delay)
	var count := 0
	for st in plan:
		if st["lost"]:
			_motion.tween_callback(_set_row_lost.bind(st["row"], st["name"]))
			_motion.tween_interval(home_lost_hold)
		else:
			count += 1
			_motion.tween_callback(_mark_home.bind(st["tag"], count, started))
			_motion.tween_interval(home_step)
	_motion.tween_interval(home_pause)
	_motion.tween_callback(func() -> void:
		_home_count.text = final_count
		_home_note.visible = not _home_note.text.is_empty())
	_motion.tween_property(_ase_total, "modulate:a", 1.0, fade_quiet)
	_motion.parallel().tween_property(_ekwan_total, "modulate:a", 1.0, fade_quiet)
	_motion.tween_callback(_on_motion_done)


func _mark_home(tag: Label, count: int, started: int) -> void:
	tag.modulate.a = 1.0
	_home_count.text = PayoutCausePresentation.home_count(count, started)


## The row names the lost Echo once, in place of the state arc.
func _set_row_lost(row: Node, who: String) -> void:
	for path in ["%EchoNameLabel", "%EmotionArcLabel", "%DirectionCueLabel", "%HomeTagLabel", "%KoTagLabel", "%RefusedLabel"]:
		(row.get_node(path) as Control).visible = false
	var line := row.get_node("%LostLineLabel") as Label
	line.text = PayoutCausePresentation.lost_line(who)
	line.visible = true


## A tap or a key press skips the motion to its final state. It never consumes the input.
func skip_motion() -> void:
	if _item_row.is_running():
		_item_row.finish()
	if _motion != null and _motion.is_valid():
		_motion.kill()
	_motion = null
	if _motion_final.is_valid():
		_motion_final.call()
	_motion_final = Callable()
	_on_motion_done()


func is_motion_running() -> bool:
	return _motion != null and _motion.is_valid() and _motion.is_running()


func _stop_motion() -> void:
	if _motion != null and _motion.is_valid():
		_motion.kill()
	_motion = null
	_motion_final = Callable()


func _input(event: InputEvent) -> void:
	if _item_row.is_running() and ((event is InputEventMouseButton and event.pressed) \
			or (event is InputEventKey and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		_item_row.finish()
	if is_motion_running() and ((event is InputEventMouseButton and event.pressed) \
			or (event is InputEventKey and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		skip_motion()


## The item tile row: the merge of `data.items`, the `packs_lost` row and `data.pickup_result`
## (ResolveItemBlocks: kept, left, lost). Nothing is built without rows.
func _present_items(data: Dictionary, same_result: bool) -> void:
	var blocks := ResolveItemBlocks.blocks(data)
	if blocks.is_empty():
		return
	# The explicit bed is only the way to reach the fourth argument.
	_item_row.show_report(blocks["kept"], blocks["lost"], _item_row.BED, blocks["left"])
	if same_result:
		_item_row.finish()
	else:
		_item_row.play()


func _key_of(data: Dictionary) -> int:
	var copy := data.duplicate(true)
	copy.erase("ledger_seen")
	return copy.hash()


## Opens the ledger the first time the player sees a result (ledger_seen false), then asks the
## host to record it. A re-render of the same result keeps the ledger as the player left it.
func _finish_ledger(data: Dictionary, same_result: bool) -> void:
	var can_open := _summary_button.visible and not _summary_button.disabled
	if not same_result:
		# A new result drops any open wish of the old one: no emit for it.
		_awaiting_seen = can_open and data.has("ledger_seen") and not bool(data["ledger_seen"])
		_ledger_open = false
	_set_ledger_open(_ledger_open and can_open)
	if not _awaiting_seen:
		return
	# The home sequence runs first: the ledger opens when it ends, is skipped, or never starts.
	if is_motion_running():
		return
	_open_first_time()


## Opens the ledger for a result the player has not seen, then asks the host to record it once.
func _open_first_time() -> void:
	_awaiting_seen = false
	_set_ledger_open(true)
	_keep_count_in_view.call_deferred()
	action_requested.emit(LEDGER_SEEN_ACTION.duplicate())


## The home count line and the Echo rows stay in view after the ledger opens above them.
func _keep_count_in_view() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(_home_count) and _home_count.is_visible_in_tree():
		# Last Echo row first, then the count line: the count stays in view when both fit.
		var rows := _echo_rows()
		if not rows.is_empty():
			_scroll_body.ensure_control_visible(rows[rows.size() - 1])
		_scroll_body.ensure_control_visible(_home_count)


## The motion ended or was skipped: a waiting first-time ledger opens now.
func _on_motion_done() -> void:
	_motion = null
	_motion_final = Callable()
	if _awaiting_seen:
		_open_first_time()


func _set_ledger_open(open: bool) -> void:
	_ledger_open = open
	_ledger.visible = open
	_chevron.text = "▴" if open else "▾"
	if not open:
		_tooltip.hide_tooltip()


func _on_summary_pressed() -> void:
	_set_ledger_open(not _ledger_open)


# ─────────────────────────────────────────────────────────────
# V2-STAGE-003: Contact Result renderer
# ─────────────────────────────────────────────────────────────

func _render_contact_result(data: Dictionary, actions: Dictionary) -> void:
	var outcome    := str(data.get("outcome",    ""))
	var role_label := str(data.get("role_label", "Contact"))
	var outcome_text := str(data.get("outcome_text", "The conversation has ended."))

	_banner.text = role_label.to_upper()
	match outcome:
		"good":    _banner.add_theme_color_override("font_color", Color("#2D6A4F"))
		"partial": _banner.add_theme_color_override("font_color", Color("#76562E"))
		"failed":  _banner.add_theme_color_override("font_color", Color("#9B342E"))
		_:         _banner.remove_theme_color_override("font_color")

	_reason.text = outcome_text

	# Phase 1 Close: optional summary_line enrichment (harmless if absent)
	var summary_line := str(data.get("summary_line", ""))
	if not summary_line.is_empty():
		_summary_label.text    = summary_line
		_summary_label.visible = true

	# A good Claimant gives Ase that waits in the packs.
	var given := int(data.get("ase_gathered", 0))
	if given > 0:
		_outcome_line.text = PayoutCausePresentation.SITUATION_CLAIMANT_GOOD % given
		_outcome_line.visible = true

	# Wire continue button (reuses _sanctum_button)
	if actions.has("cta.continue"):
		var act_v: Variant = actions["cta.continue"]
		if act_v is Dictionary:
			_sanctum_action         = act_v
			_sanctum_button.text    = str(act_v.get("label", "Continue"))
			_sanctum_button.visible = true


# ─────────────────────────────────────────────────────────────
# V2-ECONOMY-001: Scout Return renderer
# ─────────────────────────────────────────────────────────────

func _render_scout_return(data: Dictionary, actions: Dictionary) -> void:
	var all_benched := str(data.get("run_type", "")) == "all_benched"
	_banner.text = CarriedHomePresentation.RETREAT_TITLE if all_benched else "Scout Return"
	_banner.add_theme_color_override("font_color", Color("#315E6D"))  # Deep Mist Blue on warm panel

	var intel := int(data.get("intel_count", 0))
	_reason.text = "%d situation%s revealed" % [intel, "s" if intel != 1 else ""]

	# Phase 1 Close: optional summary_line enrichment (harmless if absent)
	var summary_line := str(data.get("summary_line", ""))
	if not summary_line.is_empty():
		_summary_label.text    = summary_line
		_summary_label.visible = true

	_next_stage_button.visible = false
	_build_ledger(data)
	# D-110 F1: a leave with nothing completed shows only the "Nothing overcome yet" row, no outcome line.
	var nothing_completed := _ase_rows(data.get("reward_breakdown", [])).any(
		func(row: Dictionary) -> bool: return str(row.get("cause", "")) == "nothing_overcome_yet")
	var settle_text := "" if nothing_completed else CarriedHomePresentation.settle_line(str(data.get("settle_outcome", "")))
	_outcome_line.text = settle_text
	_outcome_line.visible = not settle_text.is_empty()

	# Actor preview: name and emotional state on every row; no arc on a scout return.
	for actor in _actor_rows(data):
		_add_actor_line(actor)

	_above_bar = true
	if all_benched:
		_change_line.text = CarriedHomePresentation.ALL_BENCHED_LINE
		_change_line.visible = true
		_marked_line.text = CarriedHomePresentation.THREAD_MARKED_LINE
		_marked_row.visible = data.get("thread_marked", false) == true
		_story_lines.visible = true

	if actions.has("cta.continue"):
		var act_v: Variant = actions["cta.continue"]
		if act_v is Dictionary:
			_sanctum_action = act_v
			_sanctum_button.text    = str(act_v.get("label", "Return to Sanctum"))
			_sanctum_button.visible = true


func _actor_rows(data: Dictionary) -> Array:
	var rows_v: Variant = data.get("actors", [])
	var rows: Array = []
	if rows_v is Array:
		for row_v in (rows_v as Array):
			if row_v is Dictionary:
				rows.append(row_v)
	return rows


func _add_actor_line(actor: Dictionary, show_token: bool = false) -> void:
	var line := ActorStatusLineScene.instantiate() as ActorStatusLine
	_emotion_list.add_child(line)
	line.set_actor(str(actor.get("name", "")), str(actor.get("emotional_status", "")), actor.get("out", false) == true)
	if show_token:
		line.show_token(_token_color_for_direction("", ""))
	_apply_out_sizes()


## A fight gives a benched Echo no seat, so core appends her row (D-110, D-112): read `out`, never `faction`.
func _add_out_rows(data: Dictionary) -> void:
	for actor in _actor_rows(data):
		if actor.get("out", false) == true:
			_add_actor_line(actor, true)


## The fight card's changed pairs (D-115). No key, no section and no title.
func _build_bond_changes(data: Dictionary) -> void:
	var rows_v: Variant = data.get("bond_changes", null)
	if not (rows_v is Array) or (rows_v as Array).is_empty():
		return
	_bond_title.text = StageWhyText.text("ui", "resolve_bonds_title")
	for change_v in (rows_v as Array):
		if change_v is Dictionary:
			var row := BondChangeRowScene.instantiate() as BondChangeRow
			_bond_list.add_child(row)
			row.set_change(change_v, _same_result)
	var more := int(data.get("bond_changes_more", 0))
	_bond_more.visible = more > 0
	_bond_more.text = StageWhyText.text("ui", "bond_choice_close_more").replace("{n}", str(more))
	_bond_section.visible = _bond_list.get_child_count() > 0
	_apply_bond_sizes()


## Bond row height, reason text and row gap as shares of the logical height; the reason wraps at the card body width (D-111 Q8).
func _apply_bond_sizes() -> void:
	var height := _logical_height()
	var row_px := ShareSize.px({}, "bond_row", height, 0.0667, 48.0, 64.0)
	var reason_px := int(ShareSize.px({}, "bond_reason_text", height, 0.0194, 14.0, 16.0))
	var wrap_px := maxf(0.0, _card_width - BODY_SIDE_MARGINS - SCROLLBAR_ROOM)
	_bond_list.add_theme_constant_override("separation", int(ShareSize.px({}, "bond_row_gap", height, 0.0111, 6.0, 12.0)))
	for child in _bond_list.get_children():
		if child is BondChangeRow:
			(child as BondChangeRow).set_sizes(row_px, reason_px, wrap_px)


func _logical_height() -> float:
	var size_v: Variant = _layout.get("logical_size", Vector2(1280, 720))
	return (size_v as Vector2).y if size_v is Vector2 else 720.0


## Out pill text, row gap and the marked-Thread icon as shares of the logical height (D-111 Q8: literals, no config).
func _apply_out_sizes() -> void:
	var height := _logical_height()
	var has_out := false
	for child in _emotion_list.get_children():
		if child is ActorStatusLine:
			(child as ActorStatusLine).set_pill_text_px(int(ShareSize.px({}, "out_pill_text", height, 0.0194, 14.0, 14.0)))
			(child as ActorStatusLine).set_token_px(ShareSize.px({}, "out_token", height, 0.0306, 22.0, 22.0))
			has_out = has_out or (child as ActorStatusLine).is_out()
	if has_out:
		_emotion_list.add_theme_constant_override("separation", int(ShareSize.px({}, "out_row_gap", height, 0.0111, 6.0, 12.0)))
	var icon := ShareSize.px({}, "marked_icon", height, 0.0389, 24.0, 32.0)
	_marked_icon.custom_minimum_size = Vector2(icon, icon)


# ─────────────────────────────────────────────────────────────
# Retreat card (D-106, D-107): words only, one button
# ─────────────────────────────────────────────────────────────

func _render_retreat_return(data: Dictionary, actions: Dictionary) -> void:
	_banner.text = CarriedHomePresentation.RETREAT_TITLE
	_banner.add_theme_color_override("font_color", Color("#315E6D"))
	_reason.text = CarriedHomePresentation.RETREAT_BODY
	_outcome_line.text = CarriedHomePresentation.retreat_line(bool(data.get("can_reenter", false)))
	_outcome_line.visible = true
	_body_viewport.visible = false
	_header_separator.visible = false
	_compact_card = true
	_compact_size = Vector2(600, 320)
	var act_v: Variant = actions.get("cta.continue", {})
	if act_v is Dictionary and not (act_v as Dictionary).is_empty():
		_sanctum_action = act_v
		_sanctum_button.text = str(act_v.get("label", ""))
		_sanctum_button.visible = true


# ─────────────────────────────────────────────────────────────
# Standoff card (D-116): words only. Back to the path, and from the second standoff to the Sanctum.
# ─────────────────────────────────────────────────────────────

func _render_standoff(data: Dictionary, actions: Dictionary) -> void:
	_banner.text = StandoffPresentation.TITLE
	_banner.add_theme_color_override("font_color", Color("#315E6D"))
	_reason.text = StandoffPresentation.body(str(data.get("cause", "")), _names_of(data.get("froze_names", [])))
	_packs_line.text = StandoffPresentation.PACKS_LINE
	_open_fight_line.text = StandoffPresentation.OPEN_FIGHT_LINE
	_open_fight_line.visible = bool(data.get("fight_returns", true))
	_calm_line.text = StandoffPresentation.calm_line(_names_of(data.get("calmed_names", [])))
	_calm_line.visible = not _calm_line.text.is_empty()
	_repeat_line.text = StandoffPresentation.repeat_hint(int(data.get("standoff_count", 0)))
	_repeat_line.visible = not _repeat_line.text.is_empty()
	_standoff_lines.visible = true
	_body_viewport.visible = false
	_header_separator.visible = false
	_compact_card = true
	_compact_size = Vector2(600, 380)
	var path_v: Variant = actions.get("cta.continue", {})
	if path_v is Dictionary and not (path_v as Dictionary).is_empty():
		_next_stage_action = path_v
		_next_stage_button.text = StandoffPresentation.BTN_PATH
		_next_stage_button.visible = true
	var sanctum_v: Variant = actions.get("cta.sanctum", {})
	if bool(data.get("can_go_sanctum", false)) and sanctum_v is Dictionary and not (sanctum_v as Dictionary).is_empty():
		_sanctum_action = sanctum_v
		_sanctum_button.text = StandoffPresentation.BTN_SANCTUM
		_sanctum_button.visible = true
	if is_inside_tree():
		_next_stage_button.grab_focus.call_deferred()


## Display names from a snapshot list: strings only, empty ones dropped.
func _names_of(list_v: Variant) -> Array:
	var out: Array = []
	if list_v is Array:
		for n in (list_v as Array):
			if not str(n).is_empty():
				out.append(str(n))
	return out


# ─────────────────────────────────────────────────────────────
# Button handlers
# ─────────────────────────────────────────────────────────────

func _on_sanctum_pressed() -> void:
	if _item_row.absorb_continue():
		return
	if not _sanctum_action.is_empty():
		dismiss_requested.emit()
		action_requested.emit(_sanctum_action)


func _on_next_stage_pressed() -> void:
	if _item_row.absorb_continue():
		return
	if not _next_stage_action.is_empty():
		dismiss_requested.emit()
		action_requested.emit(_next_stage_action)


## Maps internal reason strings to player-facing labels.
func _format_reason(reason: String) -> String:
	match reason:
		"all_enemies_defeated": return "All enemies defeated"
		"all_echoes_dead":      return "All echoes fell"
		"shrine_destroyed":     return "Shrine Destroyed"
		"rite_complete":        return "They purified the shrine."  # APPROVED (Jeff 2026-12-27)
		"totem_taken":          return "The totem was taken."
	return reason


func _rank_color(rank: String) -> Color:
	match rank:
		"S": return rank_color_s
		"A": return rank_color_a
		"B": return rank_color_b
		"C": return rank_color_c
		"D": return rank_color_d
		_:   return rank_color_f


# ─────────────────────────────────────────────────────────────
# V2-VOW-002: Vow outcome section (break / compliant / benefit)
# ─────────────────────────────────────────────────────────────

func _build_vow_section(data: Dictionary) -> void:
	var vow_v: Variant = data.get("vow_outcome", {})
	var vow: Dictionary = vow_v if vow_v is Dictionary else {}
	if vow.is_empty():
		return

	var event := str(vow.get("event", ""))
	match event:
		"break":
			_vow_outcome_header.text = "The promise fractured."
			_vow_outcome_header.add_theme_color_override("font_color", Color("#E8412A"))  # Ohene Red
		"benefit":
			_vow_outcome_header.text = "The promise held."
			_vow_outcome_header.add_theme_color_override("font_color", Color("#76562E"))  # Warm Brass
		"compliant":
			_vow_outcome_header.text = "The promise holds."
			_vow_outcome_header.add_theme_color_override("font_color", Color("#76562E"))  # Warm Brass
		_:
			return

	# Sub-line for compliance count or penalty hint — added to the pre-authored list container.
	if event == "compliant":
		var count := int(vow.get("compliance_count", 0))
		if count > 0:
			var count_lbl := Label.new()
			count_lbl.text = "%d path%s finished" % [count, "s" if count != 1 else ""]
			count_lbl.add_theme_color_override("font_color", Color("#A8865A"))  # Warm Brass
			_vow_list.add_child(count_lbl)
	elif event == "break":
		var morale := int(vow.get("morale_delta", 0))
		var fear   := int(vow.get("fear_delta",   0))
		if morale != 0 or fear != 0:
			var pen_lbl := Label.new()
			pen_lbl.text = "Morale %+d  Fear %+d" % [morale, fear]
			pen_lbl.add_theme_color_override("font_color", Color("#9B342E"))  # Deep terracotta
			_vow_list.add_child(pen_lbl)

	_vow_section.visible = true


# V2-VOW-002: Vow discovery section — shows vows unlocked this stage.
func _build_vow_discovered_section(data: Dictionary) -> void:
	var vows_v: Variant = data.get("newly_unlocked_vows", [])
	var vows: Array = vows_v if vows_v is Array else []
	if vows.is_empty():
		return

	for vow_v in vows:
		var vow: Dictionary = vow_v if vow_v is Dictionary else {}
		var name_lbl := Label.new()
		name_lbl.text = str(vow.get("vow_name", ""))
		name_lbl.add_theme_color_override("font_color", Color("#3D2817"))
		_vow_discovered_list.add_child(name_lbl)

		var twi_lbl := Label.new()
		twi_lbl.text = str(vow.get("proverb_twi", ""))
		twi_lbl.add_theme_color_override("font_color", Color("#76562E"))
		twi_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		_vow_discovered_list.add_child(twi_lbl)

		var en_lbl := Label.new()
		en_lbl.text = '"%s"' % str(vow.get("proverb_en", ""))
		en_lbl.add_theme_color_override("font_color", Color("#6F5A43"))
		en_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		_vow_discovered_list.add_child(en_lbl)

	_vow_discovered_section.visible = true


func _ready() -> void:
	_item_row.resized.connect(_on_item_row_resized)
	_summary_button.pressed.connect(_on_summary_pressed)
	_sanctum_button.pressed.connect(_on_sanctum_pressed)
	_next_stage_button.pressed.connect(_on_next_stage_pressed)

## The scroll bar or a new card width changes the tile flow width: size the card again when the line count changed.
func _on_item_row_resized() -> void:
	if _item_row.visible and not _compact_card and _item_line_count() != _item_lines:
		_apply_profile_size.call_deferred()


func _item_line_count() -> int:
	var width: float = _item_row.tiles_width()
	return _item_row.line_count(width if width > 0.0 else ITEM_WIDTH_FALLBACK)


func _apply_profile_size() -> void:
	if _result_card == null or _body_viewport == null:
		return
	_apply_out_sizes()
	_apply_bond_sizes()
	var profile: StringName = _layout.get("profile", &"compact")
	if _compact_card:
		_set_result_card_size(_compact_size)
		return
	var items_grow := 0.0
	if _item_row.visible:
		var frame := size.y - _safe_frame.get_theme_constant("margin_top") - _safe_frame.get_theme_constant("margin_bottom")
		var room := frame - CARD_BASE_HEIGHT if size.y > 0.0 else INF
		_item_lines = _item_line_count()
		items_grow = grow_for(_item_lines, _item_row.line_step(), room)
	match profile:
		&"wide":
			_set_result_card_size(Vector2(840, 700))
			_body_viewport.custom_minimum_size = Vector2(0, 430)
		&"standard":
			_set_result_card_size(Vector2(760, 600))
			_body_viewport.custom_minimum_size = Vector2(0, 320)
		_:
			_set_result_card_size(Vector2(680, CARD_BASE_HEIGHT + items_grow))
			_body_viewport.custom_minimum_size = Vector2(0, 210.0 + items_grow)
	if _above_bar:
		_fit_above_bar()

## Moves the card up, and takes height from the body only if it must, so it ends above the party bar (`bottom_bar_height`, from
## the shell). The gap under the card is the safe margin.
func _fit_above_bar() -> void:
	var bar := float(_layout.get("bottom_bar_height", 0.0))
	if bar <= 0.0:
		return
	var screen_h: float = (_layout.get("logical_size", size) as Vector2).y
	var top := float(_safe_frame.get_theme_constant("margin_top"))
	var bottom := float(_safe_frame.get_theme_constant("margin_bottom"))
	var height := _result_card.offset_bottom - _result_card.offset_top
	var room := screen_h - bar - bottom - top
	var fitted := minf(height, room)
	var from_centre := floorf((room - fitted) * 0.5) - (screen_h - top - bottom) * 0.5
	_result_card.offset_top = from_centre
	_result_card.offset_bottom = from_centre + fitted
	_body_viewport.custom_minimum_size.y -= height - fitted

## Card growth for `lines` lines of item tiles: `line_units` each, at most `room` (the safe frame less the base
## card), never below 0. The card body scrolls for the rest. Pure.
static func grow_for(lines: int, line_units: float, room: float) -> float:
	if lines <= 0:
		return 0.0
	return maxf(0.0, minf(line_units * float(lines), room))


func _set_result_card_size(card_size: Vector2) -> void:
	_card_width = card_size.x
	_result_card.offset_left = -card_size.x * 0.5
	_result_card.offset_top = -card_size.y * 0.5
	_result_card.offset_right = card_size.x * 0.5
	_result_card.offset_bottom = card_size.y * 0.5
