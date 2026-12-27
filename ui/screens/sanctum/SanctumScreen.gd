extends Control

class_name SanctumScreen

signal action_requested(action: Dictionary)
## A tap on the Thread string. The shell plays the zoom, then sends the action (D-28).
signal thread_zoom_requested(action: Dictionary)
signal echo_detail_closed
signal modal_requested(modal_id: StringName, payload: Dictionary)

const EmotionChipScene: PackedScene = preload("res://ui/components/EmotionChip.tscn")
const EmotionPresentation := preload("res://ui/components/EmotionPresentation.gd")

@onready var title_label: Label = %TitleLabel
@onready var _continuity_flame: ContinuityFlameControl = %ContinuityFlame  # V2-CONTINUITY-001
@onready var vow_mantra_label: Label = %VowMantraLabel
@onready var _vow_compliance_label: Label = %VowComplianceLabel
@onready var guidance_label: Label = %GuidanceLabel
@onready var ase_kicker_label: Label = %AseKickerLabel
@onready var ase_label: Label = %AseLabel
@onready var ase_flame_tip: Label = %AseFlameTip
@onready var ase_delta_label: Label = %AseDeltaLabel
@onready var top_band: HBoxContainer = %TopBand
@onready var _header_copy: HBoxContainer = %HeaderCopy
@onready var ekwan_label: Label = %EkwanLabel

# V2-STAGE-004 Phase 4: CompanionInvite modal — one-slot Sanctum-entry ally
# recruit offer (ported from ResolveScreen's %AllyRecruitOffer). Shown when
# data.companion_invite is non-empty; hidden ({}) once accepted/declined.
@onready var _companion_invite:        Control         = %CompanionInvite
@onready var _companion_scroll:        ScrollContainer  = %CompanionInviteScroll
@onready var _companion_content:       VBoxContainer    = %CompanionInviteVBox
@onready var _companion_name_label:    Label            = %CompanionNameLabel
@onready var _companion_chance_label:  Label            = %CompanionChanceLabel
@onready var _companion_chance_bar:    ProgressBar      = %CompanionChanceBar
@onready var _companion_talk_bar:      ProgressBar      = %CompanionTalkBar
@onready var _companion_talk_value:    Label            = %CompanionTalkValue
@onready var _companion_fight_bar:     ProgressBar      = %CompanionFightBar
@onready var _companion_fight_value:   Label            = %CompanionFightValue
@onready var _companion_fit_bar:       ProgressBar      = %CompanionFitBar
@onready var _companion_fit_value:     Label            = %CompanionFitValue
@onready var _companion_accept_button: Button           = %CompanionAcceptButton
@onready var _companion_decline_button: Button          = %CompanionDeclineButton

@onready var party_summary_label: Label = %PartySummaryLabel
@onready var party_empty_label: Label = %PartyEmptyLabel
@onready var party_scroll: ScrollContainer = %PartyScroll
@onready var party_list: VBoxContainer = %PartyList
@onready var party_list_margin: MarginContainer = %PartyListMargin
@onready var party_entry_template: VBoxContainer = %PartyEntryTemplate
@onready var _thread_string: ThreadString = %ThreadString
@onready var _ase_card: PanelContainer = %AseCard
@onready var _layout_root: Control = %LayoutRoot
var _right_width := 320.0
var _thread_window := Vector2i.ZERO
@onready var left_stack: VBoxContainer = %LeftStack
@onready var right_stack: VBoxContainer = %RightStack

@onready var echo_detail_panel: PanelContainer = %EchoDetailPanel
@onready var detail_back_button: Button = %DetailBackButton
@onready var detail_prev_button: Button = %DetailPrevButton
@onready var detail_next_button: Button = %DetailNextButton
@onready var tab_overview: Button = %TabOverview
@onready var tab_bonds: Button = %TabBonds
@onready var tab_skills: Button = %TabSkills
@onready var overview_page: Control = %OverviewPage
# V2-PROG-010: earned rank benefits container
@onready var _rank_benefits_container: HFlowContainer = %RankBenefitsContainer
@onready var bonds_page: Control = %BondsPage
@onready var detail_left_behind: LeftBehindLines = %DetailLeftBehind
@onready var skills_page: Control = %SkillsPage
@onready var bonds_empty_label: Label = %BondsEmptyLabel
@onready var bonds_list: VBoxContainer = %BondsList
@onready var bond_entry_template: PanelContainer = %BondEntryTemplate
@onready var skills_empty_label: Label = %SkillsEmptyLabel
# V2-PROG-009: Constellation Web refs
@onready var _constellation_panel: PanelContainer = %ConstellationPanel
@onready var _constellation_map: Control = %ConstellationMap
@onready var _constellation_lines: Node2D = %ConstellationLines
@onready var _calling_node: PanelContainer = %CallingNode
@onready var _calling_node_label: Label = %CallingNodeLabel
@onready var _skill_node_template: Button = %SkillNodeTemplate
@onready var _expand_btn: Button = %ExpandButton
@onready var _detail_strip: PanelContainer = %DetailStrip
@onready var _detail_empty_lbl: Label = %DetailEmptyLabel
@onready var _detail_content: VBoxContainer = %DetailContentStack
@onready var _detail_skill_name: Label = %DetailSkillName
@onready var _detail_family_badge: Label = %DetailFamilyBadge
@onready var _detail_tier_badge: Label = %DetailTierBadge
@onready var _detail_type_badge: Label = %DetailTypeBadge
@onready var _detail_description: Label = %DetailDescription
@onready var _detail_unlock_btn: Button = %SkillUnlockButton
@onready var _detail_learned_lbl: Label = %SkillLearnedLabel
@onready var _detail_future_lbl: Label = %SkillFutureLabel
@onready var detail_pages_scroll: ScrollContainer = %DetailPagesScroll
@onready var detail_name_label: Label = %DetailNameLabel
# V2-STAGE-004 P4 S15 UI-A2: Companion tag for recruited-ally roster echoes.
@onready var detail_companion_tag: Label = %DetailCompanionTag
@onready var detail_archetype_label: Label = %DetailArchetypeLabel
@onready var detail_calling_label: Label = %DetailCallingLabel
@onready var detail_vector_label: Label = %DetailVectorLabel
@onready var detail_emotion_chip: EmotionChip = %DetailEmotionChip
@onready var detail_bark_label: Label = %DetailBarkLabel
@onready var detail_standing_label: Label = %DetailStandingLabel
@onready var detail_step_label: Label = %DetailStepLabel
@onready var detail_storyweight_label: Label = %DetailStoryweightLabel
@onready var detail_storyweight_bar: ProgressBar = %DetailStoryweightBar
@onready var detail_stat_attack_value: Label = %DetailStatAttackValue
@onready var detail_stat_defense_value: Label = %DetailStatDefenseValue
@onready var detail_stat_intelligence_value: Label = %DetailStatIntelligenceValue
@onready var detail_stat_agility_value: Label = %DetailStatAgilityValue
@onready var detail_stat_charisma_value: Label = %DetailStatCharismaValue
@onready var detail_stat_speed_value: Label = %DetailStatSpeedValue
@onready var detail_stat_max_health_value: Label = %DetailStatMaxHealthValue
@onready var detail_action_divider: PanelContainer = %ActionDivider
@onready var detail_party_action: PanelContainer = %DetailPartyAction
@onready var detail_party_action_title: Label = %DetailPartyActionTitle
@onready var detail_party_action_subtitle: Label = %DetailPartyActionSubtitle
@onready var detail_party_action_button: Button = %DetailPartyActionButton

# V2-VOW-002: ActiveEffectsPanel + EffectDetailPanel
@onready var _effects_panel:    PanelContainer = %ActiveEffectsPanel
@onready var _effects_list:     HBoxContainer  = %ActiveEffectsList
@onready var _effect_detail:    PanelContainer = %EffectDetailPanel
@onready var _detail_headline:  Label          = %EffectDetailHeadline
@onready var _detail_body:      Label          = %EffectDetailBody
@onready var _detail_duration:  Label          = %EffectDetailDuration

# V2-SANCTUM-002: institution panels
@onready var _inst_detail_panel:     PanelContainer     = %InstitutionDetailPanel
@onready var _inst_detail_name:      Label              = %InstDetailName
@onready var _inst_detail_condition: Label              = %InstDetailCondition
@onready var _inst_occupant_list:    VBoxContainer      = %InstDetailOccupantList
@onready var _occupant_row_template: HBoxContainer      = %OccupantRowTemplate
@onready var _inst_assign_btn:       Button             = %InstDetailAssignButton
@onready var _inst_establish_btn:    Button             = %InstDetailEstablishButton
@onready var _inst_back_btn:         Button             = %InstDetailBackButton
@onready var _assign_picker:         PanelContainer     = %EchoAssignPicker
@onready var _picker_list:           VBoxContainer      = %PickerList
@onready var _picker_row_template:   Button             = %PickerRowTemplate
@onready var _picker_cancel_btn:     Button             = %PickerCancelButton

# V2-SANCTUM-002: institutions overlay + placement bar
@onready var _header_card:           PanelContainer     = %HeaderCard
@onready var _sanctum_mgmt_btn:      Button             = %SanctumMgmtBtn
@onready var _institutions_overlay:  PanelContainer     = %InstitutionsOverlay
@onready var _inst_list:             VBoxContainer      = %InstitutionList
@onready var _inst_overlay_back_btn: Button             = %InstOverlayBackBtn
@onready var _placement_bar:         HBoxContainer      = %PlacementConfirmBar
@onready var _placement_label:       Label              = %PlacementLabel
@onready var _placement_confirm_btn: Button             = %PlacementConfirmBtn
@onready var _placement_cancel_btn:  Button             = %PlacementCancelBtn
@onready var _placement_toast:       Label              = %PlacementToast
@onready var _inst_compact_strip:    Button             = %InstitutionsCompactStrip


var _snapshot: Dictionary = {}
var _current_institution_id := ""
var _placement_cell: Variant = null   # Vector2i or null — the cell selected in placement mode
var _toast_timer: SceneTreeTimer = null
var _strip_confirm_pending: bool = false
var _strip_confirm_timer: SceneTreeTimer = null
var _last_ase_balance: int = -1
var _ase_tween: Tween
var _echo_detail_open := false
var _detail_tab := "overview"
var _selected_echo_id := ""
var _bottom_content_exclusion := 108

# V2-PROG-009: Constellation Web state
var _constellation_expanded: bool = false
var _unlock_callable: Callable = Callable()

# Family abbreviations shown inside skill nodes
const FAMILY_ABBREV: Dictionary = {
	"ward":  "W",
	"break": "B",
	"veil":  "V",
	"path":  "P",
	"rite":  "Ri",
	"root":  "Ro",
}

func _ready() -> void:
	(%LeftStack.get_parent() as Control).resized.connect(_sync_party_scroll_height, CONNECT_DEFERRED)
	detail_back_button.pressed.connect(_on_detail_close_pressed)
	detail_prev_button.pressed.connect(_on_detail_prev_pressed)
	detail_next_button.pressed.connect(_on_detail_next_pressed)
	tab_overview.pressed.connect(_on_tab_selected.bind("overview"))
	tab_bonds.pressed.connect(_on_tab_selected.bind("bonds"))
	tab_skills.pressed.connect(_on_tab_selected.bind("skills"))
	detail_party_action_button.pressed.connect(_on_detail_party_pressed)
	# V2-STAGE-004 Phase 4: CompanionInvite modal wiring.
	_companion_accept_button.pressed.connect(_on_companion_accept_pressed)
	_companion_decline_button.pressed.connect(_on_companion_decline_pressed)
	_disable_legacy_modal(_companion_invite)
	# V2-SANCTUM-002: institution wiring
	_inst_back_btn.pressed.connect(_on_inst_detail_back_pressed)
	_inst_assign_btn.pressed.connect(_on_inst_assign_pressed)
	_inst_establish_btn.pressed.connect(_on_inst_establish_pressed)
	_picker_cancel_btn.pressed.connect(_on_picker_cancel_pressed)
	# Institutions overlay + placement bar
	if _sanctum_mgmt_btn != null:
		_sanctum_mgmt_btn.pressed.connect(show_institutions_panel)
	if _inst_overlay_back_btn != null:
		# Route through shell so _institutions_open stays in sync.
		_inst_overlay_back_btn.pressed.connect(func() -> void:
			action_requested.emit({ "type": "ui.close_institutions_panel" })
		)
	if _placement_confirm_btn != null:
		_placement_confirm_btn.pressed.connect(_on_placement_confirmed)
	if _placement_cancel_btn != null:
		_placement_cancel_btn.pressed.connect(_on_placement_cancelled)
	if _institutions_overlay != null:
		_institutions_overlay.visible = false
	if _placement_bar != null:
		_placement_bar.visible = false
	if _placement_toast != null:
		_placement_toast.visible = false
	if _inst_compact_strip != null:
		_inst_compact_strip.visible = false
		_inst_compact_strip.pressed.connect(_on_inst_compact_strip_pressed)
	# V2-PROG-009: constellation wiring
	_expand_btn.pressed.connect(_on_constellation_expand_pressed)
	_thread_string.action_requested.connect(thread_zoom_requested.emit)
	_ase_card.resized.connect(_place_thread_string)
	resized.connect(_place_thread_string)
	var tag_cards: Array[Control] = [_ase_card]
	for card in right_stack.get_children():
		if card is Control:
			tag_cards.append(card)
	for card in tag_cards:
		card.item_rect_changed.connect(_thread_string.refresh_notice)
		card.visibility_changed.connect(_thread_string.refresh_notice)
	_thread_string.tag_avoid = tag_cards


func thread_string() -> ThreadString:
	return _thread_string


## What the Sanctum to Weave zoom fades (D-54): the three cards, plus every panel or overlay that is open now. Built at call time from
## the direct children of the screen and of LayoutRoot, so a panel added to the scene is faded without a list edit.
## The rope, the Ase card and their containers are left out.
func zoom_fade_cards() -> Array[Control]:
	var skip: Array[Node] = [_layout_root.get_parent(), _layout_root, _layout_root.get_node("OverviewFlow"), _thread_string]
	var out: Array[Control] = []
	for card: Control in [_header_card, left_stack, right_stack]:
		out.append(card)
	for host: Node in [self, _layout_root]:
		for child in host.get_children():
			var panel := child as Control
			if panel != null and panel.visible and not skip.has(panel) and not out.has(panel):
				out.append(panel)
	return out


## The Ase card slides out of the top during the zoom (D-54).
func zoom_slide_card() -> Control:
	return _ase_card


func set_snapshot(snap: Dictionary) -> void:
	_snapshot = snap
	_render()

func set_layout(layout: Dictionary) -> void:
	var safe: Vector4 = layout.get("safe_insets", Vector4.ZERO)
	var profile: StringName = layout.get("profile", &"standard")
	offset_left = float(int(ceilf(safe.x)))
	offset_top = float(int(ceilf(safe.y)))
	offset_right = -float(int(ceilf(safe.z)))
	offset_bottom = -float(_bottom_content_exclusion)
	var compact := profile == &"compact"
	var standard := profile == &"standard"
	var left_width := 300.0 if compact else (340.0 if standard else 360.0)
	var right_width := 280.0 if compact else (320.0 if standard else 340.0)
	var left_panel := left_stack if left_stack != null else find_child("LeftStack", true, false) as Control
	if left_panel != null:
		left_panel.offset_right = left_width
	var logical_v: Variant = layout.get("logical_size", Vector2(1280, 720))
	var logical_size: Vector2 = logical_v if logical_v is Vector2 else Vector2(1280, 720)
	var thread_string: ThreadString = _thread_string if _thread_string != null else find_child("ThreadString", true, false) as ThreadString
	# The shell sends the layout with every snapshot. The same size must not refit the string: a refit ends a running Thread moment.
	if Vector2i(logical_size) != _thread_window:
		_thread_window = Vector2i(logical_size)
		thread_string.set_window(_thread_window)
	_right_width = right_width
	var right_panel := right_stack if right_stack != null else find_child("RightStack", true, false) as Control
	if right_panel != null:
		right_panel.grow_vertical = Control.GROW_DIRECTION_END if compact else Control.GROW_DIRECTION_BOTH
	var header_panel := _header_card if _header_card != null else find_child("HeaderCard", true, false) as Control
	var header_width := 600.0 if compact else (620.0 if standard else 680.0)
	if header_panel != null:
		header_panel.custom_minimum_size.x = header_width
	if title_label != null:
		title_label.custom_minimum_size.x = 420.0 if compact else (440.0 if standard else 500.0)
		title_label.add_theme_font_size_override("font_size", 24 if compact else 32)
	var header_copy_width := header_width - (20.0 if compact else 32.0)
	var header_copy_content := _header_copy if _header_copy != null else find_child("HeaderCopy", true, false) as Control
	if header_copy_content != null:
		header_copy_content.custom_minimum_size.x = header_copy_width
		header_copy_content.add_theme_constant_override("separation", 8 if compact else 12)
	var vow_copy_width := 400.0 if compact or standard else 420.0
	var vow_copy := find_child("VowCopyStack", true, false) as VBoxContainer
	if vow_copy != null:
		vow_copy.custom_minimum_size.x = vow_copy_width
		vow_copy.add_theme_constant_override("separation", 1 if compact else 2)
	for vow_label in [vow_mantra_label, _vow_compliance_label]:
		if vow_label != null:
			vow_label.custom_minimum_size.x = vow_copy_width
			vow_label.add_theme_font_size_override("font_size", 14 if compact else 16)
	if guidance_label != null:
		guidance_label.custom_minimum_size.x = header_copy_width - vow_copy_width - (8.0 if compact else 12.0)
		guidance_label.add_theme_font_size_override("font_size", 14 if compact else 16)
	var party_copy_width := maxf(240.0, left_width - 32.0)
	for party_copy_label in [party_summary_label, party_empty_label]:
		if party_copy_label != null:
			party_copy_label.custom_minimum_size.x = party_copy_width
			party_copy_label.add_theme_font_size_override("font_size", 14 if compact else 16)
	var ase_card := find_child("AseCard", true, false) as Control
	if ase_card != null:
		ase_card.custom_minimum_size.x = 220.0 if compact else (240.0 if standard else 260.0)
	var ase_value := ase_label if ase_label != null else find_child("AseLabel", true, false) as Label
	var ase_tip := ase_flame_tip if ase_flame_tip != null else find_child("AseFlameTip", true, false) as Label
	var ekwan_value := ekwan_label if ekwan_label != null else find_child("EkwanLabel", true, false) as Label
	if ase_value != null:
		ase_value.add_theme_font_size_override("font_size", 28 if compact else 32)
	if ase_tip != null:
		ase_tip.add_theme_font_size_override("font_size", 12 if compact else 13)
	if ekwan_value != null:
		ekwan_value.add_theme_font_size_override("font_size", 14 if compact else 16)
	var overview_flow := find_child("OverviewFlow", true, false) as VBoxContainer
	if overview_flow != null:
		overview_flow.offset_left = 0.0
		overview_flow.offset_top = 0.0
		overview_flow.offset_right = 0.0
		overview_flow.offset_bottom = 0.0
		overview_flow.add_theme_constant_override("separation", 8 if compact else 10)
	var band := top_band if top_band != null else find_child("TopBand", true, false) as HBoxContainer
	if band != null:
		band.add_theme_constant_override("separation", 8 if compact else 10)
	_apply_overview_spacing_profile(compact)
	call_deferred("_refresh_overview_wrap_metrics")

func _apply_overview_spacing_profile(compact: bool) -> void:
	var header_margin := find_child("HeaderMargin", true, false) as MarginContainer
	var ase_margin := find_child("AseMargin", true, false) as MarginContainer
	var party_margin := find_child("PartyMargin", true, false) as MarginContainer
	for margin in [header_margin, ase_margin, party_margin]:
		if margin == null:
			continue
		margin.add_theme_constant_override("margin_left", 10 if compact else 16)
		margin.add_theme_constant_override("margin_right", 10 if compact else 16)
		margin.add_theme_constant_override("margin_top", 8 if compact else (10 if margin == ase_margin else 12))
		margin.add_theme_constant_override("margin_bottom", 8 if compact else 10)
	for stack_name in [&"HeaderStack", &"PartyStack"]:
		var stack := find_child(stack_name, true, false) as VBoxContainer
		if stack != null:
			stack.add_theme_constant_override("separation", 2 if compact else (2 if stack_name == &"HeaderStack" else 5))
	for header_name in [&"PartyHeader"]:
		var header := find_child(header_name, true, false) as Label
		if header != null:
			header.add_theme_font_size_override("font_size", 16 if compact else 20)

func set_bottom_content_exclusion(value: int) -> void:
	_bottom_content_exclusion = maxi(0, value)


func _render() -> void:
	var data_v: Variant = _snapshot.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	HealthBar.motion_pres = data.get("health_presentation", HealthBar.motion_pres)
	# The runtime sends one recovery once. The same snapshot can be drawn again, so a new one is a new dictionary.
	if data.has("health_recovery") and not is_same(data["health_recovery"], _health_recovery):
		_health_recovery = data["health_recovery"]
		_recovery_started_at = -1
		_recovery_held = bool(data.get("show_awakening_overlay", false))
	var sanctum_name := str(data.get("sanctum_name", ""))
	var suggested := str(data.get("sanctum_name_suggested", "Sanctum"))
	var ase_balance := int(data.get("ase_balance", 0))
	var per_hour := float(data.get("ase_rate_per_hour", 0.0))
	var party_slots_v: Variant = data.get("party_slots", [])
	var party_slots: Array = party_slots_v if party_slots_v is Array else []
	var active_vow_v: Variant = data.get("active_vow", {})
	var active_vow: Dictionary = active_vow_v if active_vow_v is Dictionary else {}
	var has_active_realm := not str(data.get("realm_id", "")).is_empty()
	var detail_roster_v: Variant = data.get("echo_detail_roster", [])
	var detail_roster: Array = detail_roster_v if detail_roster_v is Array else []

	title_label.text = sanctum_name if not sanctum_name.is_empty() else suggested
	guidance_label.text = "Resume the active trial from the courtyard." if has_active_realm else "Choose where the house reaches outward next."
	ase_kicker_label.text = "Ase"

	# V2-CONTINUITY-001: Household Fire indicator in TitleRow.
	var cont_pts  := int(data.get("continuity_points", 0))
	var cont_band := str(data.get("continuity_band", "awakening"))
	_continuity_flame.visible = cont_pts > 0
	if cont_pts > 0:
		_continuity_flame.set_band(cont_band)
		_continuity_flame.set_settled(float(data.get("continuity_band_fill", 0.0)))

	if not active_vow.is_empty():
		var proverb_twi := str(active_vow.get("proverb_twi", ""))
		var proverb_en := str(active_vow.get("proverb_en", ""))
		vow_mantra_label.text = "%s - \"%s\"" % [proverb_twi, proverb_en]
		vow_mantra_label.visible = not proverb_twi.is_empty() or not proverb_en.is_empty()
		# V2-VOW-002: compliance count under mantra — "N paths finished" when count > 0.
		var cc := int(active_vow.get("compliance_count", 0))
		if cc > 0:
			_vow_compliance_label.text = "%d path%s finished" % [cc, "s" if cc != 1 else ""]
			_vow_compliance_label.visible = true
		else:
			_vow_compliance_label.visible = false
	else:
		vow_mantra_label.visible = false
		_vow_compliance_label.visible = false

	ase_label.text = str(ase_balance)

	# V2-ECONOMY-001: AseFlameTip — combined flame state + rate (replaces AseRateLabel)
	var ase_flame_awakened := bool(data.get("ase_flame_awakened", false))
	if ase_flame_awakened:
		ase_flame_tip.text = "Ase Flame recovering (~%.1f p/h)" % per_hour
		ase_flame_tip.add_theme_color_override("font_color", Color("#E8A030"))
	else:
		ase_flame_tip.text = "House dormant — Flame unlit"
		ase_flame_tip.add_theme_color_override("font_color", Color("#7A7A8A"))

	# V2-ECONOMY-001: Ekwan balance — show once any Ekwan has been earned
	var ekwan_balance := int(data.get("ekwan_balance", 0))
	ekwan_label.text    = "%d Ekwan" % ekwan_balance
	ekwan_label.visible = ekwan_balance > 0

	party_summary_label.text = "Chosen echoes for the next departure." if not party_slots.is_empty() else "No departure party is set."
	_rebuild_party_list(party_slots)
	_thread_string.set_snapshot(_snapshot)
	_render_echo_detail(detail_roster, str(data.get("featured_echo_id", "")))
	# V2-VOW-002: rebuild active effects chips
	_render_active_effects(data)
	# V2-SANCTUM-002: render institutions overlay + refresh detail if open
	_render_institutions(data)
	if not _current_institution_id.is_empty():
		_request_institution_modal(data)

	if _last_ase_balance != -1 and ase_balance != _last_ase_balance:
		var delta := ase_balance - _last_ase_balance
		_show_ase_delta(delta)
		_pulse_ase_label()
	_last_ase_balance = ase_balance

	# V2-ECONOMY-001: Awakening overlay — one-shot on first Sanctum entry after awakening
	if bool(data.get("show_awakening_overlay", false)):
		modal_requested.emit(&"awakening", {
			"awakening_grant": int(data.get("awakening_grant", 40)),
		})

	# V2-STAGE-004 Phase 4: CompanionInvite modal — persists until accept/decline.
	_render_companion_invite(data)
	call_deferred("_refresh_overview_wrap_metrics")


func _refresh_overview_wrap_metrics() -> void:
	for control in [
		title_label,
		vow_mantra_label,
		_vow_compliance_label,
		guidance_label,
		party_summary_label,
		party_empty_label,
		_header_copy,
		top_band,
	]:
		if control != null:
			control.update_minimum_size()
	var overview_flow := find_child("OverviewFlow", true, false) as VBoxContainer
	if overview_flow != null:
		overview_flow.get_combined_minimum_size()
		overview_flow.set_offsets_preset(Control.PRESET_FULL_RECT)
	_place_thread_string()


func open_echo_detail(start_echo_id: String) -> void:
	var detail_roster := _detail_roster()
	if detail_roster.is_empty():
		return
	_echo_detail_open = true
	_detail_tab = "overview"
	_selected_echo_id = start_echo_id if _find_echo_detail_index(start_echo_id, detail_roster) != -1 else str(detail_roster[0].get("id", ""))
	detail_pages_scroll.scroll_vertical = 0
	_render()


func close_echo_detail() -> void:
	_echo_detail_open = false
	_detail_tab = "overview"
	detail_pages_scroll.scroll_vertical = 0
	_render()


func _rebuild_party_list(party_slots: Array) -> void:
	for child in party_list.get_children():
		if child == party_entry_template:
			continue
		child.queue_free()

	party_empty_label.visible = party_slots.is_empty()
	party_scroll.visible = not party_slots.is_empty()
	party_scroll.custom_minimum_size.y = 0.0
	if party_slots.is_empty():
		return

	for slot_v in party_slots:
		if not (slot_v is Dictionary):
			continue
		var slot: Dictionary = slot_v
		var row := party_entry_template.duplicate() as VBoxContainer
		var top_row := row.find_child("EntryTopRow", true, false) as HBoxContainer
		row.visible = true
		var existing_chip := row.find_child("EntryMoodChip", true, false)
		if existing_chip != null:
			existing_chip.queue_free()
		(row.find_child("EntryNameLabel", true, false) as Label).text = str(slot.get("name", "Echo"))
		var chip := EmotionChipScene.instantiate()
		chip.name = "EntryMoodChip"
		chip.call("setup", str(slot.get("emotional_status", "")))
		top_row.add_child(chip)
		top_row.move_child(chip, 1)
		(row.find_child("EntryStepLabel", true, false) as Label).text = "Standing %d  Step %d" % [
			int(slot.get("standing", 1)),
			int(slot.get("step", 1))
		]
		# V2-STAGE-004 P4 S15 UI-A3: recruited allies stay in the roster as durable Companions.
		var companion_tag := row.find_child("CompanionTag", true, false) as Label
		if companion_tag != null:
			companion_tag.visible = str(slot.get("origin", "")) == "recruited_ally"
		party_list.add_child(row)
		var bar := row.find_child("EntryHealthBar", true, false) as HealthBar
		var max_hp := maxi(1, int(slot.get("max_hp", 1)))
		bar.visible = slot.has("max_hp")
		_play_health(bar, str(slot.get("id", "")), clampi(int(slot.get("hp", max_hp)), 0, max_hp), max_hp)

	call_deferred("_sync_party_scroll_height")


## Echo id -> the health its row showed last, and the recovery that already played (V2-PROG-017 D-10).
var _last_health: Dictionary = {}
var _health_recovery: Dictionary = {}
## True while the "Ase Flame Stirs" window covers the Sanctum: the row holds the health from after the trial.
var _recovery_held := false
var _recovery_started_at := -1
var _recovery_bar: HealthBar


## The window has closed (SanctumShell.on_modal_dismissed): the recovery starts now.
func release_recovery() -> void:
	if not _recovery_held:
		return
	_recovery_held = false
	if _recovery_bar != null and is_instance_valid(_recovery_bar) and _recovery_started_at < 0:
		_start_recovery(_recovery_bar, int(_health_recovery.get("to", 0)), int(_health_recovery.get("max", 1)))


func _start_recovery(bar: HealthBar, hp: int, max_hp: int) -> void:
	_recovery_started_at = Time.get_ticks_msec()
	bar.play_rise(int(_health_recovery.get("from", hp)), hp, max_hp,
		HealthBar.seconds("recovery_delay_seconds", 0.5), HealthBar.seconds("recovery_fill_seconds", 1.4), true)


## The first Sanctum visit after the trial plays the first Echo's recovery. Later, a higher value rises from the old one.
func _play_health(bar: HealthBar, id: String, hp: int, max_hp: int) -> void:
	var before := int(_last_health.get(id, hp))
	_last_health[id] = hp
	if id != "" and str(_health_recovery.get("echo_id", "")) == id:
		_recovery_bar = bar
		if _recovery_started_at < 0:
			if _recovery_held and not StopMarkMotion.reduced:
				bar.show_health(int(_health_recovery.get("from", hp)), max_hp)
			elif not _recovery_held:
				_start_recovery(bar, hp, max_hp)
			else:
				bar.show_health(hp, max_hp)
			return
		# A rebuilt row during the recovery goes on where it was; it plays once.
		var left := HealthBar.seconds("recovery_delay_seconds", 0.5) + HealthBar.seconds("recovery_fill_seconds", 1.4) \
			- (Time.get_ticks_msec() - _recovery_started_at) / 1000.0
		if left > 0.0:
			var fill := HealthBar.seconds("recovery_fill_seconds", 1.4)
			var from := int(_health_recovery.get("from", hp))
			var done := clampf(1.0 - left / fill, 0.0, 1.0)
			var at := int(lerpf(from, hp, 1.0 - pow(1.0 - done, HealthBar.seconds("rise_ease_power", 3.0))))
			bar.play_rise(at, hp, max_hp, maxf(0.0, left - fill), minf(left, fill), true)
			return
	bar.play_rise(before, hp, max_hp, 0.0, HealthBar.seconds("heal_rise_seconds", 0.8), false)


func _sync_party_scroll_height() -> void:
	if party_scroll == null or party_list == null:
		return
	var content_height := party_list.get_combined_minimum_size().y
	# V2-PROG-017 (mockup v1): the list takes a share of the screen, so the taller rows do not hide the party.
	var max_visible_height := ShareSize.px({}, "departure_party_list", get_viewport_rect().size.y, 0.38, 150.0, 320.0)
	# A short screen has less room than the share: the panel must not grow up over the header card.
	var body := left_stack.get_parent() as Control
	var room := body.size.y - (left_stack.get_combined_minimum_size().y - party_scroll.custom_minimum_size.y)
	if body.size.y > 0.0:
		max_visible_height = minf(max_visible_height, maxf(0.0, room))
	party_scroll.custom_minimum_size.y = minf(content_height, max_visible_height)
	# A list that scrolls keeps a gap, so the scroll bar does not touch the row text.
	party_list_margin.add_theme_constant_override("margin_right", 6 if content_height > max_visible_height else 0)


## The string hangs from the bottom edge of the Ase card.
func _place_thread_string() -> void:
	var overhang := float(_thread_string.get_window_width()) - _layout_root.get_global_rect().end.x
	_thread_string.right_overhang = overhang
	var shift := float(_thread_string.edge_lane_width() + _thread_string.gap_to_panel()) - overhang
	if right_stack != null:
		right_stack.offset_left = -_right_width - shift
		right_stack.offset_right = -shift
	var top := _ase_card.get_global_rect().end.y + float(_thread_string.pin_clearance())
	_thread_string.pin_to(top - _layout_root.get_global_rect().position.y)
	_thread_string.set_available_height(get_global_rect().end.y - top)
	_thread_string.refresh_notice()


func _render_echo_detail(detail_roster: Array, featured_echo_id: String) -> void:
	top_band.visible = not _echo_detail_open
	left_stack.visible = not _echo_detail_open
	right_stack.visible = not _echo_detail_open
	_thread_string.visible = not _echo_detail_open
	echo_detail_panel.visible = _echo_detail_open

	if not _echo_detail_open:
		return
	if detail_roster.is_empty():
		_echo_detail_open = false
		echo_detail_panel.visible = false
		left_stack.visible = true
		right_stack.visible = true
		return
	if _find_echo_detail_index(_selected_echo_id, detail_roster) == -1:
		_selected_echo_id = featured_echo_id if _find_echo_detail_index(featured_echo_id, detail_roster) != -1 else str(detail_roster[0].get("id", ""))

	var selected := _selected_echo(_selected_echo_id, detail_roster)
	detail_prev_button.disabled = detail_roster.size() <= 1
	detail_next_button.disabled = detail_roster.size() <= 1
	_apply_tab_state()

	detail_name_label.text = str(selected.get("name", "Echo"))
	# V2-STAGE-004 P4 S15 UI-A2: recruited allies stay in the roster as durable Companions.
	detail_companion_tag.visible = str(selected.get("origin", "")) == "recruited_ally"
	var archetype_birth := _title_case(str(selected.get("archetype_birth", "")))
	detail_archetype_label.text = archetype_birth
	detail_calling_label.text = _title_case(str(selected.get("calling_origin", "Uncalled")))
	detail_vector_label.text = _vector_phrase(str(selected.get("dominant_vector", "")))
	detail_emotion_chip.setup(str(selected.get("emotional_status", "")))
	var bark := str(selected.get("sanctum_bark", ""))
	detail_bark_label.visible = not bark.is_empty()
	detail_bark_label.text = "\"%s\"" % bark
	detail_standing_label.text = str(int(selected.get("standing", 1)))
	detail_step_label.text = "%d / %d" % [
		int(selected.get("step", 1)),
		int(selected.get("step_max", 5))
	]
	var storyweight_in_step := int(selected.get("storyweight_in_step", 0))
	var storyweight_per_step := maxi(1, int(selected.get("storyweight_per_step", 1)))
	detail_storyweight_label.text = "%d / %d" % [storyweight_in_step, storyweight_per_step]
	detail_storyweight_bar.max_value = storyweight_per_step
	detail_storyweight_bar.value = mini(storyweight_in_step, storyweight_per_step)
	var stats_v: Variant = selected.get("stats", {})
	var stats: Dictionary = stats_v if stats_v is Dictionary else {}
	detail_stat_attack_value.text = str(int(stats.get("atk", 0)))
	detail_stat_defense_value.text = str(int(stats.get("def", 0)))
	detail_stat_intelligence_value.text = str(int(stats.get("int", 0)))
	detail_stat_agility_value.text = str(int(stats.get("agi", 0)))
	detail_stat_charisma_value.text = str(int(stats.get("cha", 0)))
	detail_stat_speed_value.text = str(int(stats.get("speed", 0)))
	detail_stat_max_health_value.text = str(int(stats.get("max_hp", 0)))
	# V2-PROG-010: populate earned rank benefit glyphs (persistent, not part of emotional state)
	_rebuild_rank_benefits(selected)
	var lines_v: Variant = selected.get("left_behind_lines", [])
	detail_left_behind.set_lines(lines_v if lines_v is Array else [])
	_rebuild_bonds_page(selected)
	_rebuild_skills_page(selected)
	if bool(selected.get("in_party", false)):
		detail_party_action_title.text = "Remove from Party"
		detail_party_action_subtitle.text = "Return this Echo from the departure."
	else:
		detail_party_action_title.text = "Assign to Party"
		detail_party_action_subtitle.text = "Add to your departure."


func _apply_tab_state() -> void:
	tab_overview.theme_type_variation = &"SanctumDrawerTabButtonActive" if _detail_tab == "overview" else &"SanctumDrawerTabButton"
	tab_bonds.theme_type_variation = &"SanctumDrawerTabButtonActive" if _detail_tab == "bonds" else &"SanctumDrawerTabButton"
	tab_skills.theme_type_variation = &"SanctumDrawerTabButtonActive" if _detail_tab == "skills" else &"SanctumDrawerTabButton"
	overview_page.visible = _detail_tab == "overview"
	bonds_page.visible = _detail_tab == "bonds"
	skills_page.visible = _detail_tab == "skills"
	detail_action_divider.visible = _detail_tab == "overview"
	detail_party_action.visible = _detail_tab == "overview"
	detail_pages_scroll.scroll_vertical = 0


# V2-PROG-010: Shows earned rank benefit glyphs on the Echo detail card.
# Uses pre-built EchoRankBenefitGlyph nodes in RankBenefitsContainer.
# Scripts only set values — never add_child() or create visual nodes.
func _rebuild_rank_benefits(selected: Dictionary) -> void:
	if _rank_benefits_container == null:
		return
	var benefits_v: Variant = selected.get("rank_benefits", [])
	var benefits: Array = benefits_v if benefits_v is Array else []
	var glyph_nodes: Array = _rank_benefits_container.get_children()

	# Hide all glyphs first
	for g in glyph_nodes:
		g.visible = false

	# Show and populate earned ones, up to the number of pre-built slots
	var count := mini(benefits.size(), glyph_nodes.size())
	for i in range(count):
		var glyph: Node = glyph_nodes[i]
		var b: Dictionary = benefits[i] if benefits[i] is Dictionary else {}
		if glyph.has_method("set_benefit"):
			glyph.call("set_benefit", str(b.get("label", "")), str(b.get("description", "")))
		glyph.visible = true

	_rank_benefits_container.visible = count > 0


func _rebuild_bonds_page(selected: Dictionary) -> void:
	for child in bonds_list.get_children():
		if child == bond_entry_template:
			continue
		child.queue_free()

	var entries_v: Variant = selected.get("bond_entries", [])
	var entries: Array = entries_v if entries_v is Array else []
	bonds_empty_label.visible = entries.is_empty()
	bonds_list.visible = not entries.is_empty()

	for entry_v in entries:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v
		var row := bond_entry_template.duplicate() as PanelContainer
		row.visible = true

		var name_label := row.find_child("BondEchoNameLabel", true, false) as Label
		if name_label != null:
			var partner_name := str(entry.get("name", "")).strip_edges()
			name_label.text = partner_name if not partner_name.is_empty() else "Unknown Echo"

		var tier_label := row.find_child("BondTierLabel", true, false) as Label
		if tier_label != null:
			tier_label.text = str(entry.get("tier_name", ""))
			tier_label.add_theme_color_override("font_color", BondRow.word_colour(str(entry.get("bond_type", ""))))

		var bar := row.find_child("BondTierBar", true, false)
		if bar != null and bar.has_method("set_tier"):
			bar.call("set_tier", int(entry.get("tier", 0)), str(entry.get("tier_name", "")))
			var tier_name := bar.find_child("TierNameLabel", true, false) as Label
			if tier_name != null:
				tier_name.visible = false

		var chip := row.find_child("LeftBehindChip", true, false) as LeftBehindChip
		var word := str(entry.get("left_behind_word", ""))
		chip.set_word(word)
		var spoken: Array[String] = [name_label.text, tier_label.text]
		if not word.is_empty():
			spoken.append(word)
		row.accessibility_name = ", ".join(spoken)

		bonds_list.add_child(row)


# V2-PROG-009: Constellation Web rebuild
func _rebuild_skills_page(selected: Dictionary) -> void:
	var skill_entries_v: Variant = selected.get("skill_entries", [])
	var skill_entries: Array = skill_entries_v if skill_entries_v is Array else []
	var calling_confirmed := bool(selected.get("calling_confirmed", false))

	skills_empty_label.visible = not calling_confirmed
	_constellation_panel.visible = calling_confirmed

	if not calling_confirmed:
		return

	# Clear previously spawned skill nodes (keep ConstellationLines, CallingNode,
	# SkillNodeTemplate, and ExpandButton — all others are spawned clones)
	for child in _constellation_map.get_children():
		if child == _constellation_lines or child == _calling_node \
				or child == _skill_node_template or child == _expand_btn:
			continue
		child.queue_free()

	# Centre of the 360×320 map
	var cx := 180.0
	var cy := 160.0

	# Position calling node at centre (CallingNode is 52×52)
	_calling_node.offset_left   = cx - 26.0
	_calling_node.offset_top    = cy - 26.0
	_calling_node.offset_right  = cx + 26.0
	_calling_node.offset_bottom = cy + 26.0
	_calling_node_label.text = str(selected.get("calling", "·")).replace("_", " ").capitalize()

	# Reset detail strip to empty state
	_detail_empty_lbl.visible = true
	_detail_content.visible   = false

	# Spawn one node per skill entry
	var line_data: Array = []
	for entry_v in skill_entries:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v
		var angle_deg := float(entry.get("constellation_angle", 270.0))
		var radius    := float(entry.get("constellation_radius", 70.0))
		var is_strong := str(entry.get("alignment", "")) == "strong"
		var node_size := 44.0 if is_strong else 34.0
		var half      := node_size / 2.0

		var nx := cx + radius * cos(deg_to_rad(angle_deg))
		var ny := cy + radius * sin(deg_to_rad(angle_deg))

		var node := _skill_node_template.duplicate() as Button
		node.visible = true
		node.custom_minimum_size = Vector2(node_size, node_size)
		node.anchor_left   = 0.0
		node.anchor_top    = 0.0
		node.anchor_right  = 0.0
		node.anchor_bottom = 0.0
		node.offset_left   = nx - half
		node.offset_top    = ny - half
		node.offset_right  = nx + half
		node.offset_bottom = ny + half

		var tier        := int(entry.get("tier", 3))
		var is_unlocked := bool(entry.get("is_unlocked", false))
		var can_afford  := bool(entry.get("can_afford", false))
		var family_id   := str(entry.get("family_id", ""))

		# Set family abbreviation on the child label (readable at all node sizes)
		var node_lbl := node.find_child("SkillNodeLabel", false, false) as Label
		if node_lbl != null:
			node_lbl.text = FAMILY_ABBREV.get(family_id, "·")

		if is_unlocked:
			node.theme_type_variation = &"SkillNodeUnlocked"
		elif tier > 3:
			# Ghost — visual only, mouse passthrough
			node.theme_type_variation = &"SkillNodeFuture"
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_constellation_map.add_child(node)
			line_data.append({
				"pos":       Vector2(nx, ny),
				"tier":      tier,
				"family":    family_id,
				"alignment": str(entry.get("alignment", "strong")),
			})
			continue
		elif can_afford:
			node.theme_type_variation = &"SkillNodeAffordable"
		else:
			node.theme_type_variation = &"SkillNodeLocked"

		var sid := str(entry.get("skill_id", ""))
		# No CONNECT_ONE_SHOT — cloned nodes are freed on each rebuild, so connections are
		# cleaned up automatically. ONE_SHOT made the node dead after the first tap.
		node.pressed.connect(func(): _on_skill_node_tapped(sid, skill_entries))
		_constellation_map.add_child(node)
		line_data.append({
			"pos":       Vector2(nx, ny),
			"tier":      tier,
			"family":    str(entry.get("family_id", "")),
			"alignment": str(entry.get("alignment", "strong")),
		})

	# Feed line geometry to ConstellationLines for _draw()
	_constellation_lines.set_data(line_data, Vector2(cx, cy))
	_constellation_lines.queue_redraw()


func _on_skill_node_tapped(skill_id: String, all_entries: Array) -> void:
	var entry := {}
	for e_v in all_entries:
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		if str(e.get("skill_id", "")) == skill_id:
			entry = e
			break
	if entry.is_empty():
		return

	_detail_empty_lbl.visible = false
	_detail_content.visible   = true

	_detail_skill_name.text   = str(entry.get("name", skill_id))
	_detail_family_badge.text = str(entry.get("family_name", "")).to_upper()

	var tier := int(entry.get("tier", 3))
	var tier_labels: Array = ["Foundation", "Growth", "Culmination"]
	var tier_idx := clampi(tier / 3 - 1, 0, 2)
	_detail_tier_badge.text = "S%d %s" % [tier, tier_labels[tier_idx]]
	_detail_type_badge.text = str(entry.get("type_label", ""))
	_detail_description.text = str(entry.get("description", ""))

	var is_unlocked := bool(entry.get("is_unlocked", false))
	var can_afford  := bool(entry.get("can_afford", false))
	var future      := tier > 3

	_detail_unlock_btn.visible  = not is_unlocked and not future
	_detail_learned_lbl.visible = is_unlocked
	_detail_future_lbl.visible  = future

	# Disconnect any lingering unlock callable before wiring new one
	if not _unlock_callable.is_null():
		if _detail_unlock_btn.pressed.is_connected(_unlock_callable):
			_detail_unlock_btn.pressed.disconnect(_unlock_callable)
		_unlock_callable = Callable()

	if _detail_unlock_btn.visible:
		_detail_unlock_btn.text     = "%d Ase" % int(entry.get("ase_cost", 40))
		_detail_unlock_btn.disabled = not can_afford
		var eid := _selected_echo_id
		var sid := skill_id
		_unlock_callable = func():
			action_requested.emit({
				"type":    "sanctum.unlock_skill",
				"payload": { "echo_id": eid, "skill_id": sid },
			})
		_detail_unlock_btn.pressed.connect(_unlock_callable)

	if future:
		var standing_needed := 6 if tier == 6 else 9
		_detail_future_lbl.text = "Unlocks at Standing %d" % standing_needed


func _on_constellation_expand_pressed() -> void:
	_constellation_expanded = not _constellation_expanded
	_apply_constellation_expand_state()


func _apply_constellation_expand_state() -> void:
	if _constellation_expanded:
		_detail_strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_detail_strip.custom_minimum_size = Vector2(0, 0)
		_expand_btn.text = "x"
	else:
		_detail_strip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_detail_strip.custom_minimum_size = Vector2(0, 130)
		_expand_btn.text = "+"


func _detail_roster() -> Array:
	var data_v: Variant = _snapshot.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var roster_v: Variant = data.get("echo_detail_roster", [])
	return roster_v if roster_v is Array else []


func _selected_echo(echo_id: String, detail_roster: Array) -> Dictionary:
	var idx := _find_echo_detail_index(echo_id, detail_roster)
	if idx == -1:
		return {}
	var echo_v: Variant = detail_roster[idx]
	return echo_v if echo_v is Dictionary else {}


func _find_echo_detail_index(echo_id: String, detail_roster: Array) -> int:
	for i in range(detail_roster.size()):
		var echo_v: Variant = detail_roster[i]
		if echo_v is Dictionary and str((echo_v as Dictionary).get("id", "")) == echo_id:
			return i
	return -1


func _cycle_echo_detail(delta: int) -> void:
	var detail_roster := _detail_roster()
	if detail_roster.size() <= 1:
		return
	var current_idx := _find_echo_detail_index(_selected_echo_id, detail_roster)
	if current_idx == -1:
		current_idx = 0
	var next_idx := int(posmod(current_idx + delta, detail_roster.size()))
	_selected_echo_id = str((detail_roster[next_idx] as Dictionary).get("id", ""))
	_render()


func _title_case(value: String) -> String:
	if value.is_empty():
		return "Uncalled"
	return value.replace("_", " ").capitalize()


func _vector_phrase(vector_id: String) -> String:
	match vector_id:
		"pillar":
			return "Pillar's steadiness"
		"protector":
			return "Protector's care"
		"vanguard":
			return "Vanguard's charge"
		"seeker":
			return "Seeker's curiosity"
		"strategist":
			return "Strategist's foresight"
		"opportunist":
			return "Opportunist's timing"
		"skeptic":
			return "Skeptic's caution"
		"mediator":
			return "Mediator's accord"
		"devoted":
			return "Devoted's fidelity"
		"nurturer":
			return "Nurturer's care"
		_:
			return _title_case(vector_id)


func _on_detail_prev_pressed() -> void:
	_cycle_echo_detail(-1)


func _on_detail_next_pressed() -> void:
	_cycle_echo_detail(1)


func _on_tab_selected(tab_id: String) -> void:
	_detail_tab = tab_id
	_render()


func _on_detail_close_pressed() -> void:
	close_echo_detail()
	echo_detail_closed.emit()


func _on_detail_party_pressed() -> void:
	var detail_roster := _detail_roster()
	var selected := _selected_echo(_selected_echo_id, detail_roster)
	if selected.is_empty():
		return
	action_requested.emit({
		"type": "sanctum.party.toggle",
		"payload": { "echo_id": str(selected.get("id", "")) },
	})


func _pulse_ase_label() -> void:
	if _ase_tween != null and _ase_tween.is_running():
		_ase_tween.kill()

	ase_label.scale = Vector2.ONE
	_ase_tween = create_tween()
	_ase_tween.tween_property(ase_label, "scale", Vector2(1.04, 1.04), 0.08)
	_ase_tween.tween_property(ase_label, "scale", Vector2.ONE, 0.12)


func _show_ase_delta(delta: int) -> void:
	ase_delta_label.visible = true
	ase_delta_label.text = "%+d" % delta
	ase_delta_label.modulate.a = 1.0
	var start_y := ase_delta_label.position.y

	var tween := create_tween()
	tween.tween_property(ase_delta_label, "position:y", start_y - 6.0, 0.25)
	tween.tween_property(ase_delta_label, "modulate:a", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		ase_delta_label.visible = false
		ase_delta_label.position.y = start_y
	)


# ─────────────────────────────────────────────────────────────
# V2-VOW-002: Active effects panel
# ─────────────────────────────────────────────────────────────

func _render_active_effects(data: Dictionary) -> void:
	for _ch in _effects_list.get_children():
		_ch.queue_free()
	_effect_detail.visible = false

	var effects_v: Variant = data.get("active_effects", [])
	var effects: Array = effects_v if effects_v is Array else []
	if effects.is_empty():
		_effects_panel.visible = false
		return

	for eff_v in effects:
		var eff: Dictionary = eff_v if eff_v is Dictionary else {}
		if eff.is_empty():
			continue
		_effects_list.add_child(_build_effect_chip(eff))
	_effects_panel.visible = true


func _build_effect_chip(effect: Dictionary) -> Button:
	var direction := str(effect.get("direction", "neutral"))
	var chip := Button.new()
	chip.custom_minimum_size = Vector2(72, 72)
	chip.focus_mode = Control.FOCUS_NONE
	match direction:
		"buff":
			chip.text = "▲"
			chip.add_theme_color_override("font_color", Color("#C8A96E"))  # Akan Gold
		"debuff":
			chip.text = "▼"
			chip.add_theme_color_override("font_color", Color("#E8412A"))  # Ohene Red
		_:
			chip.text = "●"
			chip.add_theme_color_override("font_color", Color("#7AB5C8"))  # Mist Blue
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	match direction:
		"buff":    style.border_color = Color("#C8A96E")
		"debuff":  style.border_color = Color("#E8412A")
		_:         style.border_color = Color("#7AB5C8")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	chip.add_theme_stylebox_override("normal", style)
	chip.add_theme_stylebox_override("hover", style)
	chip.add_theme_stylebox_override("pressed", style)
	chip.pressed.connect(_toggle_effect_detail.bind(effect, chip))
	return chip


func _toggle_effect_detail(effect: Dictionary, chip: Button) -> void:
	var effect_id := str(effect.get("effect_id", ""))
	if _effect_detail.visible and str(_effect_detail.get_meta("active_effect_id", "")) == effect_id:
		_effect_detail.visible = false
		return

	var detail_style := StyleBoxFlat.new()
	detail_style.bg_color = Color("#3E3E58")
	detail_style.border_color = Color("#A8865A")
	detail_style.set_border_width_all(1)
	detail_style.set_corner_radius_all(8)
	detail_style.shadow_color = Color(0, 0, 0, 0.4)
	detail_style.shadow_size = 4
	_effect_detail.add_theme_stylebox_override("panel", detail_style)

	_detail_headline.text = str(effect.get("headline", ""))
	_detail_headline.add_theme_color_override("font_color", Color("#C8A96E"))
	_detail_body.text = str(effect.get("body", ""))
	_detail_body.add_theme_color_override("font_color", Color("#E8D0A0"))
	_detail_duration.text = str(effect.get("duration_hint", ""))
	_detail_duration.add_theme_color_override("font_color", Color("#A8865A"))

	_effect_detail.set_meta("active_effect_id", effect_id)
	await get_tree().process_frame
	var chip_gpos := chip.global_position
	_effect_detail.global_position = Vector2(chip_gpos.x - _effect_detail.size.x - 8.0, chip_gpos.y)
	var vp_size := get_viewport_rect().size
	_effect_detail.global_position.x = clampf(_effect_detail.global_position.x, 0.0, vp_size.x - _effect_detail.size.x)
	_effect_detail.global_position.y = clampf(_effect_detail.global_position.y, 0.0, vp_size.y - _effect_detail.size.y)

	_effect_detail.modulate.a = 0.0
	_effect_detail.visible = true
	var tw := create_tween()
	tw.tween_property(_effect_detail, "modulate:a", 1.0, 0.25)


func _unhandled_input(event: InputEvent) -> void:
	if not _effect_detail.visible:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_effect_detail.visible = false


# ─────────────────────────────────────────────────────────────
# V2-ECONOMY-001 awakening overlay: DELETED in V2-INFRA-003 Phase 8C.
#
# %AwakeningOverlay was a second, inline copy of the awakening modal, carrying its own copy of
# the same body string. It was permanently disabled at _ready() and could never be shown again,
# so its only remaining effect was to let the two copies of the text drift apart. The live modal
# is ui/overlays/sanctum/AwakeningModal.tscn, requested by id below and mounted by SanctumShell.
# ─────────────────────────────────────────────────────────────


# ─────────────────────────────────────────────────────────────
# V2-STAGE-004 Phase 4: CompanionInvite modal
# Binds data.companion_invite (ported design from ResolveScreen's old
# %AllyRecruitOffer). Persists across Sanctum renders until the player
# accepts/declines — the backend then rebuilds the snapshot with
# companion_invite = {}, which hides the modal here on the next render
# (we never hide it manually on button press).
#
# Layering (authored in .tscn): SanctumShell mounts SanctumScreen inside
# %OverlayRoot, whose rect is deliberately 108px short at the bottom (it
# reserves that band for the persistent %BottomRail nav, a LATER sibling of
# OverlayRoot under the same UILayer CanvasLayer — see SanctumShell.tscn).
# Because Controls don't clip overflowing children, %CompanionInvite (a
# direct child of SanctumScreen) is given its own offset_bottom = 108.0 so
# its rect — and its full-bleed dim backdrop — extends past that shortfall
# to the true screen bottom, physically covering the nav band instead of
# stopping above it. z_index = 20 (higher than every other SanctumScreen
# overlay: InstitutionDetailPanel=5, EchoAssignPicker=6, EffectDetailPanel=10)
# then wins the same-CanvasLayer paint/input order against %BottomRail
# (default z_index 0), so the modal draws — and receives clicks — above
# the nav regardless of the two branches' tree position.
# ─────────────────────────────────────────────────────────────

func _render_companion_invite(data: Dictionary) -> void:
	var invite_v: Variant = data.get("companion_invite", {})
	var invite: Dictionary = invite_v if invite_v is Dictionary else {}
	if invite.is_empty():
		_companion_invite.visible = false
		return
	_companion_invite.visible = false
	modal_requested.emit(&"companion_invite", { "invite": invite })


func _on_companion_accept_pressed() -> void:
	_disable_legacy_modal(_companion_invite)


func _on_companion_decline_pressed() -> void:
	_disable_legacy_modal(_companion_invite)


func _disable_legacy_modal(modal: Control) -> void:
	if modal == null:
		return
	modal.visible = false
	modal.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ─────────────────────────────────────────────────────────────
# V2-SANCTUM-002: Institution handlers
# ─────────────────────────────────────────────────────────────

# ---- Institutions overlay ----

func show_institutions_panel() -> void:
	if _institutions_overlay == null:
		return
	_institutions_overlay.visible = true
	_render_institutions(_snapshot.get("data", {}) if _snapshot.get("data", {}) is Dictionary else {})


func hide_institutions_panel() -> void:
	if _institutions_overlay == null:
		return
	_institutions_overlay.visible = false


func show_placement_bar(inst_id: String) -> void:
	if _placement_bar == null:
		return
	var display := inst_id.replace("_", " ").capitalize()
	if _placement_label != null:
		_placement_label.text = "Tap a location to place " + display
	if _placement_confirm_btn != null:
		_placement_confirm_btn.disabled = true
	_placement_bar.visible = true
	_placement_cell = null
	# Clear panels — only the economy (Ase/Ekwan) card stays visible in placement mode.
	if _header_card != null:
		_header_card.visible = false
	if left_stack != null:
		left_stack.visible = false
	if right_stack != null:
		right_stack.visible = false
	_thread_string.visible = false
	# Minimise institutions panel to compact strip — keeps context visible.
	_minimise_institutions_panel()


func _minimise_institutions_panel() -> void:
	if _institutions_overlay != null:
		_institutions_overlay.visible = false
	if _inst_compact_strip != null:
		_inst_compact_strip.visible = true
	_strip_confirm_pending = false
	_strip_confirm_timer = null


func hide_placement_bar() -> void:
	if _placement_bar != null:
		_placement_bar.visible = false
	if _placement_toast != null:
		_placement_toast.visible = false
	_toast_timer = null
	_placement_cell = null
	# Restore panels that were hidden on placement entry.
	if _header_card != null:
		_header_card.visible = true
	if left_stack != null:
		left_stack.visible = true
	if right_stack != null:
		right_stack.visible = true
	_thread_string.visible = not _echo_detail_open
	# Re-expand institutions panel so player lands back where they were.
	_expand_institutions_panel()


func _expand_institutions_panel() -> void:
	if _inst_compact_strip != null:
		_inst_compact_strip.visible = false
	_strip_confirm_pending = false
	_strip_confirm_timer = null
	if _institutions_overlay != null:
		_institutions_overlay.visible = true


func _on_inst_compact_strip_pressed() -> void:
	if _placement_cell == null:
		# No valid cell selected — exit placement immediately.
		action_requested.emit({ "type": "ui.exit_placement_mode" })
		return

	if _strip_confirm_pending:
		# Second tap within the 2s window — exit placement.
		_strip_confirm_pending = false
		_strip_confirm_timer = null
		action_requested.emit({ "type": "ui.exit_placement_mode" })
		return

	# First tap with a valid cell selected — show inline "tap again to cancel".
	_strip_confirm_pending = true
	var prev_label_text := ""
	if _placement_label != null:
		prev_label_text = _placement_label.text
		_placement_label.text = "Tap again to cancel placement"
	_strip_confirm_timer = get_tree().create_timer(2.0)
	var captured := _strip_confirm_timer
	_strip_confirm_timer.timeout.connect(func() -> void:
		if _strip_confirm_timer == captured:
			_strip_confirm_pending = false
			_strip_confirm_timer = null
			if _placement_label != null:
				_placement_label.text = "Tap Confirm to place"
	, CONNECT_ONE_SHOT)


func on_placement_cell_selected(cell: Vector2i, is_valid: bool = true, reason: String = "") -> void:
	_placement_cell = cell if is_valid else null
	if _placement_confirm_btn != null:
		_placement_confirm_btn.disabled = not is_valid
	if _placement_label != null:
		if is_valid:
			_placement_label.text = "Tap Confirm to place"
		else:
			_placement_label.text = reason if not reason.is_empty() else "Cannot place here"
	if not is_valid and not reason.is_empty():
		_show_reason_toast(reason)


func _show_reason_toast(reason: String) -> void:
	if _placement_toast == null:
		return
	_placement_toast.text = reason
	_placement_toast.visible = true
	# Cancel previous timer by dropping the reference — its timeout is ignored via null check.
	_toast_timer = null
	_toast_timer = get_tree().create_timer(2.0)
	var captured_timer := _toast_timer
	_toast_timer.timeout.connect(func() -> void:
		# Only hide if this timer is still the active one (prevents stale callbacks).
		if _toast_timer == captured_timer:
			if _placement_toast != null:
				_placement_toast.visible = false
			_toast_timer = null
	, CONNECT_ONE_SHOT)


func open_institution_detail(institution_id: String) -> void:
	if institution_id == "ase_flame":
		show_institutions_panel()
		return
	_current_institution_id = institution_id
	var data_v: Variant = _snapshot.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	_inst_detail_panel.visible = false
	_assign_picker.visible = false
	_request_institution_modal(data)


func _render_institutions(data: Dictionary) -> void:
	if _inst_list == null or not _institutions_overlay.visible:
		return
	var actions_v: Variant = _snapshot.get("actions", {})
	var actions: Dictionary = actions_v if actions_v is Dictionary else {}
	var institutions_v: Variant = data.get("institutions", [])
	var institutions: Array = institutions_v if institutions_v is Array else []
	var ekwan_balance := int(data.get("ekwan_balance", 0))

	# Clear existing dynamic rows and reset alternating index.
	for child in _inst_list.get_children():
		child.queue_free()
	_inst_row_index = 0

	# Ase Flame row (always first, no action button)
	_inst_list.add_child(_build_inst_row_label("Ase Flame", "Spiritual anchor", "Always active", false))

	for inst_v in institutions:
		if not (inst_v is Dictionary):
			continue
		var inst: Dictionary = inst_v
		var inst_id      := str(inst.get("id", ""))
		var is_unlocked  := bool(inst.get("is_unlocked", false))
		var is_candidate := bool(inst.get("is_candidate", false))
		var condition    := str(inst.get("condition", "neglected"))
		var display      := inst_id.replace("_", " ").capitalize()
		var identity     := str(_INSTITUTION_IDENTITY.get(inst_id, ""))

		if is_unlocked:
			var panel := _build_inst_row_label(display, identity, condition.capitalize(), true)
			var inner_row: HBoxContainer = panel.get_meta("inner_row")
			var btn := Button.new()
			btn.text = "Manage"
			btn.theme_type_variation = &"SanctumTertiaryButton"
			btn.pressed.connect(open_institution_detail.bind(inst_id))
			inner_row.add_child(btn)
			_inst_list.add_child(panel)
		elif is_candidate:
			var slot_key := "cta.establish." + inst_id
			var action_v: Variant = actions.get(slot_key, {})
			var action: Dictionary = action_v if action_v is Dictionary else {}
			var cost := int(action.get("payload", {}).get("establish_ekwan_cost", 0)) if not action.is_empty() else 0
			var can_afford := ekwan_balance >= cost if cost > 0 else true
			var cost_str := ("%d Ekwan" % cost) if cost > 0 else ""
			var panel := _build_inst_row_label(display, identity, cost_str, true)
			var inner_row: HBoxContainer = panel.get_meta("inner_row")
			var btn := Button.new()
			btn.text = "Establish"
			btn.theme_type_variation = &"SanctumTertiaryButton"
			btn.disabled = not can_afford
			if not btn.disabled:
				btn.pressed.connect(_on_inst_overlay_establish_pressed.bind(inst_id))
			inner_row.add_child(btn)
			_inst_list.add_child(panel)
		else:
			# Threshold not met — disabled row with lock icon + blocker reason.
			var _blocker := str(inst.get("blocker_reason", ""))
			var panel := _build_inst_row_label(display, identity, "", false)
			var inner_row: HBoxContainer = panel.get_meta("inner_row")
			var lock_lbl := Label.new()
			lock_lbl.text = "🔒"
			lock_lbl.theme_type_variation = &"SanctumMuted"
			inner_row.add_child(lock_lbl)
			if not _blocker.is_empty():
				var blocker_lbl := Label.new()
				blocker_lbl.text = _blocker
				blocker_lbl.theme_type_variation = &"SanctumMuted"
				inner_row.add_child(blocker_lbl)
			_inst_list.add_child(panel)


var _inst_row_index := 0

func _build_inst_row_label(title: String, subtitle: String, detail: String, enabled: bool) -> PanelContainer:
	# Alternate between SanctumDrawerRow and SanctumDrawerRowAlt for two-tone readability.
	var variation: StringName = &"SanctumDrawerRow" if (_inst_row_index % 2 == 0) else &"SanctumDrawerRowAlt"
	_inst_row_index += 1

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.theme_type_variation = variation

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 2)
	row.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.theme_type_variation = &"ContentBasePanel"
	vbox.add_child(title_lbl)

	if not subtitle.is_empty():
		var sub_lbl := Label.new()
		sub_lbl.text = subtitle
		sub_lbl.theme_type_variation = &"SanctumDrawerMeta"
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(sub_lbl)

	if not detail.is_empty():
		var det_lbl := Label.new()
		det_lbl.text = detail
		det_lbl.theme_type_variation = &"SanctumMuted"
		vbox.add_child(det_lbl)

	if not enabled:
		panel.modulate = Color(1.0, 1.0, 1.0, 0.5)

	# Return the panel as the root; callers add buttons via row.add_child().
	# We expose the inner row via metadata so callers can append action buttons.
	panel.set_meta("inner_row", row)
	return panel


func _on_inst_overlay_establish_pressed(inst_id: String) -> void:
	_current_institution_id = inst_id
	# Forward placement context arrays from snapshot data to SanctumShell via action.
	# V2-INFRA-003 Phase 3 Slice B2: valid_placement_cells / placement_floor_cells /
	# placement_occupied_cells now arrive as JSON-safe {"x": int, "y": int} dicts (not Vector2i —
	# see SanctumSnapshotBuilder.gd). SanctumShell still works in Vector2i (GridService/
	# SanctumLayoutService placement math), so convert back to Vector2i here, at the boundary
	# where these values leave the snapshot and re-enter live UI code — same cells, same order.
	var data_v: Variant = _snapshot.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var cells_v: Variant = _cells_from_snapshot(data.get("valid_placement_cells", []))
	var floor_v: Variant = _cells_from_snapshot(data.get("placement_floor_cells", []))
	var occ_v: Variant   = _cells_from_snapshot(data.get("placement_occupied_cells", []))
	action_requested.emit({
		"type":    "ui.enter_placement_mode",
		"payload": {
			"institution_id": inst_id,
			"valid_cells":    cells_v,
			"floor_cells":    floor_v,
			"occupied_cells": occ_v,
		},
	})


## V2-INFRA-003 Phase 3 Slice B2: converts an Array of JSON-safe {"x": int, "y": int} cell dicts
## (the snapshot's placement-cell representation) into an Array[Vector2i] (what SanctumShell and
## SanctumLayoutService's placement helpers operate on). Same cells, same order, same count —
## representation-only conversion. Tolerates a stray Vector2i already in the array (defensive;
## never emitted by the builder) so this is safe to call on any of the three placement fields.
func _cells_from_snapshot(cells_v: Variant) -> Array:
	var cells: Array = cells_v if cells_v is Array else []
	var out: Array = []
	for c_v in cells:
		if c_v is Vector2i:
			out.append(c_v)
		elif c_v is Dictionary:
			var c: Dictionary = c_v
			out.append(Vector2i(int(c.get("x", 0)), int(c.get("y", 0))))
	return out


func _on_placement_confirmed() -> void:
	if _current_institution_id.is_empty() or _placement_cell == null:
		return
	var cell: Vector2i = _placement_cell
	action_requested.emit({
		"type":    "sanctum.institution.establish",
		"payload": {
			"institution_id": _current_institution_id,
			"position":       { "x": cell.x, "y": cell.y },
		},
	})
	action_requested.emit({ "type": "ui.exit_placement_mode" })


func _on_placement_cancelled() -> void:
	action_requested.emit({ "type": "ui.exit_placement_mode" })


const _INSTITUTION_IDENTITY: Dictionary = {
	"hearth":           "Care & Belonging",
	"training_grounds": "Readiness & Discipline",
}


func _on_ground_institution_selected(institution_id: String) -> void:
	open_institution_detail(institution_id)


func _on_ground_echo_selected(echo_id: String) -> void:
	open_echo_detail(echo_id)


func _on_inst_detail_back_pressed() -> void:
	_inst_detail_panel.visible = false
	_assign_picker.visible = false
	_current_institution_id = ""
	modal_requested.emit(&"", {})
	show_institutions_panel()


func _on_inst_assign_pressed() -> void:
	if _current_institution_id.is_empty():
		return
	var data_v: Variant = _snapshot.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	_request_institution_modal(data, true)


func _on_inst_establish_pressed() -> void:
	if _current_institution_id.is_empty():
		return
	var actions_v: Variant = _snapshot.get("actions", {})
	var actions: Dictionary = actions_v if actions_v is Dictionary else {}
	var slot_key := "cta.establish." + _current_institution_id
	var action_v: Variant = actions.get(slot_key, {})
	if not (action_v is Dictionary) or (action_v as Dictionary).is_empty():
		return
	action_requested.emit(action_v as Dictionary)


func _on_picker_cancel_pressed() -> void:
	_assign_picker.visible = false


func _on_inst_establish_btn_from_picker(echo_id: String) -> void:
	if _current_institution_id.is_empty():
		return
	action_requested.emit({
		"type":    "sanctum.institution.assign_echo",
		"payload": { "institution_id": _current_institution_id, "echo_id": echo_id },
	})
	_assign_picker.visible = false


const _INSTITUTION_CONDITION_COLORS: Dictionary = {
	"healthy":  Color("#D4AF37"),  # Akan Gold
	"strained": Color("#C87941"),  # Amber
	"neglected": Color("#5A5A6A"), # Grey
}
const _INSTITUTION_CONDITION_PHRASES: Dictionary = {
	"healthy":  "Thriving",
	"strained": "Under strain",
	"neglected": "Neglected",
}
const _INSTITUTION_PASSIVE_EFFECT: Dictionary = {
	"hearth":           "All echoes in the Sanctum recover +2 morale per hour",
	"training_grounds": "All echoes in the Sanctum gain +1 storyweight per hour",
}


func _refresh_institution_detail(data: Dictionary) -> void:
	var institutions_v: Variant = data.get("institutions", [])
	var institutions: Array = institutions_v if institutions_v is Array else []
	var inst_data: Dictionary = {}
	for entry_v in institutions:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v
		if str(entry.get("id", "")) == _current_institution_id:
			inst_data = entry
			break
	if inst_data.is_empty():
		return

	var display_name := _current_institution_id.replace("_", " ").capitalize()
	_inst_detail_name.text = display_name

	# Social identity label (V2 language)
	var identity := str(_INSTITUTION_IDENTITY.get(_current_institution_id, ""))

	var condition := str(inst_data.get("condition", "neglected"))
	var cond_phrase := str(_INSTITUTION_CONDITION_PHRASES.get(condition, condition.capitalize()))
	var cond_color: Color = _INSTITUTION_CONDITION_COLORS.get(condition, Color.WHITE)
	_inst_detail_condition.text = ("%s — %s" % [identity, cond_phrase]) if not identity.is_empty() else cond_phrase
	_inst_detail_condition.modulate = cond_color

	# Passive effect description (V2 language)
	var passive_effect := str(_INSTITUTION_PASSIVE_EFFECT.get(_current_institution_id, ""))

	# Occupant rows show the same emotional-status color used throughout the UI.
	for child in _inst_occupant_list.get_children():
		if child == _occupant_row_template:
			continue
		child.queue_free()
	var detail_roster_v: Variant = data.get("echo_detail_roster", [])
	var detail_roster: Array = detail_roster_v if detail_roster_v is Array else []
	for oid_v in (inst_data.get("occupant_ids", []) as Array):
		var oid := str(oid_v)
		var echo_name := oid
		var emotional_status := EmotionPresentation.DEFAULT_STATUS
		for er_v in detail_roster:
			if not (er_v is Dictionary):
				continue
			var er: Dictionary = er_v
			if str(er.get("id", "")) == oid:
				echo_name = str(er.get("name", oid))
				emotional_status = EmotionPresentation.normalize(str(er.get("emotional_status", "")))
				break
		var row := _occupant_row_template.duplicate() as HBoxContainer
		row.visible = true
		var name_label := row.find_child("OccupantName", true, false)
		if name_label is Label:
			(name_label as Label).text = echo_name
		# Emotional-status indicator dot.
		var dot_color := SanctumOccupantLayer.fill_for_emotional_status(emotional_status)
		var dot_lbl := Label.new()
		dot_lbl.text = "●"
		dot_lbl.modulate = dot_color
		row.add_child(dot_lbl)
		row.move_child(dot_lbl, 0)
		var remove_btn := row.find_child("OccupantRemoveButton", true, false)
		if remove_btn is Button:
			(remove_btn as Button).pressed.connect(_on_occupant_remove_pressed.bind(oid))
		_inst_occupant_list.add_child(row)

	# Show/hide buttons
	var is_unlocked := bool(inst_data.get("unlocked", false))
	var is_candidate := bool(inst_data.get("is_candidate", false))
	var occupant_count := (inst_data.get("occupant_ids", []) as Array).size()
	var capacity := 4  # default; actual is in config
	_inst_assign_btn.visible   = is_unlocked and occupant_count < capacity
	_inst_establish_btn.visible = is_candidate and not is_unlocked
	# Disable establish if insufficient Ekwan (the action slot carries disabled flag)
	var actions_v: Variant = _snapshot.get("actions", {})
	var actions: Dictionary = actions_v if actions_v is Dictionary else {}
	var slot_key := "cta.establish." + _current_institution_id
	var action_dict_v: Variant = actions.get(slot_key, {})
	if action_dict_v is Dictionary and not (action_dict_v as Dictionary).is_empty():
		_inst_establish_btn.disabled = bool((action_dict_v as Dictionary).get("disabled", false))
		_inst_establish_btn.text = "Establish (%d Ekwan)" % int(
			((action_dict_v as Dictionary).get("payload", {}) as Dictionary).get("establish_ekwan_cost", 10))


func _populate_assign_picker(data: Dictionary) -> void:
	for child in _picker_list.get_children():
		if child == _picker_row_template:
			continue
		child.queue_free()

	var detail_roster_v: Variant = data.get("echo_detail_roster", [])
	var detail_roster: Array = detail_roster_v if detail_roster_v is Array else []
	var compat_hints_v: Variant = data.get("institution_compat_hints", {})
	var compat_hints: Dictionary = compat_hints_v if compat_hints_v is Dictionary else {}
	var inst_hints: Dictionary = compat_hints.get(_current_institution_id, {}) as Dictionary

	# Exclude echoes already assigned to any institution
	var institutions_v: Variant = data.get("institutions", [])
	var institutions: Array = institutions_v if institutions_v is Array else []
	var assigned_ids: Array = []
	for entry_v in institutions:
		if not (entry_v is Dictionary):
			continue
		for oid in ((entry_v as Dictionary).get("occupant_ids", []) as Array):
			assigned_ids.append(str(oid))

	for echo_v in detail_roster:
		if not (echo_v is Dictionary):
			continue
		var echo: Dictionary = echo_v
		var eid := str(echo.get("id", ""))
		if eid.is_empty() or assigned_ids.has(eid):
			continue
		var ename := str(echo.get("name", "Echo"))
		var hint := str(inst_hints.get(eid, ""))
		var row := _picker_row_template.duplicate() as Button
		row.visible = true
		row.text = ename + ("\n" + hint if not hint.is_empty() else "")
		row.pressed.connect(_on_inst_establish_btn_from_picker.bind(eid))
		_picker_list.add_child(row)


func _on_occupant_remove_pressed(echo_id: String) -> void:
	action_requested.emit({
		"type":    "sanctum.institution.remove_echo",
		"payload": { "institution_id": _current_institution_id, "echo_id": echo_id },
	})

func _request_institution_modal(data: Dictionary, show_assign_picker: bool = false) -> void:
	var inst_data := _institution_by_id(data, _current_institution_id)
	if inst_data.is_empty():
		return
	var actions_v: Variant = _snapshot.get("actions", {})
	var detail_roster_v: Variant = data.get("echo_detail_roster", [])
	var compat_hints_v: Variant = data.get("institution_compat_hints", {})
	modal_requested.emit(&"institution_detail", {
		"institution_id": _current_institution_id,
		"institution": inst_data,
		"institutions": data.get("institutions", []) if data.get("institutions", []) is Array else [],
		"detail_roster": detail_roster_v if detail_roster_v is Array else [],
		"compat_hints": compat_hints_v if compat_hints_v is Dictionary else {},
		"actions": actions_v if actions_v is Dictionary else {},
		"show_assign_picker": show_assign_picker,
	})

func _institution_by_id(data: Dictionary, institution_id: String) -> Dictionary:
	var institutions_v: Variant = data.get("institutions", [])
	var institutions: Array = institutions_v if institutions_v is Array else []
	for entry_v in institutions:
		if entry_v is Dictionary and str((entry_v as Dictionary).get("id", "")) == institution_id:
			return entry_v as Dictionary
	return {}
