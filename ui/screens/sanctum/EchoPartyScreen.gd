extends Control

signal action_requested(action: Dictionary)
signal modal_requested(modal_id: StringName, payload: Dictionary)

const EmotionPresentation := preload("res://ui/components/EmotionPresentation.gd")

const _STAT_KEYS := ["atk", "def", "int", "agi", "cha", "speed"]
const _RADAR_AXIS_MAX: float = 100.0

@onready var echo_count_label: Label = %EchoCountLabel
@onready var party_count_label: Label = %PartyCountLabel
@onready var back_button: Button = %BackButton
@onready var root_vbox: VBoxContainer = %RootVBox
@onready var three_panel_row: GridContainer = %ThreePanelRow
@onready var echo_list_panel: PanelContainer = %EchoListPanel
@onready var detail_container: PanelContainer = %DetailContainer
@onready var party_panel: PanelContainer = %PartyPanel

@onready var echo_rows: VBoxContainer = %EchoRows
@onready var echo_row_template: HBoxContainer = %EchoRowTemplate

# Detail panel
@onready var detail_panel: Control = %DetailPanel
@onready var detail_name_label: Label = %DetailName
# V2-STAGE-004 P4 S15 UI-A2: Companion tag for recruited-ally roster echoes.
@onready var detail_companion_tag: Label = %DetailCompanionTag
@onready var detail_shout_label: Label = %DetailShout
@onready var detail_hp_bar: HealthBar = %DetailHPBar
@onready var detail_calling_label: Label = %DetailCalling
@onready var detail_rank_label: Label = %DetailRank
@onready var detail_grade_label: Label = %DetailGrade
@onready var detail_level_label: Label = %DetailLevel
@onready var detail_left_behind: LeftBehindLines = %DetailLeftBehind
@onready var detail_xp_bar: ProgressBar = %DetailXPBar
@onready var detail_xp_label: Label = %DetailXPLabel
@onready var detail_archetype_label: Label = %DetailArchetype
@onready var stat_attack_value: Label = %StatAttackValue
@onready var stat_defense_value: Label = %StatDefenseValue
@onready var stat_intelligence_value: Label = %StatIntelligenceValue
@onready var stat_agility_value: Label = %StatAgilityValue
@onready var stat_charisma_value: Label = %StatCharismaValue
@onready var stat_speed_value: Label = %StatSpeedValue
@onready var stat_profile_chart: Control = %StatProfileChart
@onready var compare_party_toggle: CheckButton = %ComparePartyToggle
@onready var detail_emotion_status: Label = %DetailEmotionStatus
@onready var detail_assign_party_btn: Button = %AssignPartyBtn
@onready var detail_assign_job_btn: Button = %AssignJobBtn
@onready var dominant_vector_label: Label = %DominantVectorLabel
@onready var calling_eligible_badge: Button = %CallingEligibleBadge
@onready var ascend_button: Button = %AscendButton
@onready var skills_tab_content: VBoxContainer = %SkillsTabContent
@onready var skill_slot_row2: HBoxContainer = %SkillSlotRow2
@onready var skill_slot_value1: Label = %SkillSlotValue1
@onready var skill_slot_value2: Label = %SkillSlotValue2
@onready var tab_base: Button = %TabBase
@onready var tab_skills: Button = %TabSkills
@onready var tab_bonds: Button = %TabBonds
@onready var bonds_tab_content: VBoxContainer = %BondsTabContent
@onready var bonds_section: BondsSection = %BondsSection
@onready var calling_info_btn: Button = %CallingInfoBtn
@onready var calling_info_overlay: Control = %CallingInfoOverlay
@onready var calling_info_title: Label = %CallingInfoTitle
@onready var calling_info_desc: Label = %CallingInfoDesc
@onready var calling_info_close_btn: Button = %CallingInfoCloseBtn

@onready var _pack_button: Control = %PartyPackButton
@onready var party_cards: VBoxContainer = %PartyCards
@onready var party_card_template: PanelContainer = %PartyCardTemplate

var _snap: Dictionary = {}
var _action_back: Dictionary = {}
var _echoes: Array = []
var _selected_echo_id: String = ""
var _max_party_size: int = 5
var _thread_count: int = 0
var _show_party_average: bool = false
var _bottom_content_exclusion := 108
var _layout: Dictionary = {}
var _inset_right := 0


func _ready() -> void:
	detail_panel.visible = false
	# The panel's other rows can be wider than the panel (an older overflow). The bar takes the visible width only,
	# so its number stays on screen (V2-PROG-017).
	_detail_scroll = detail_panel.get_parent() as ScrollContainer
	detail_hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_detail_scroll.resized.connect(_fit_detail_bar)
	(echo_rows.get_parent() as Control).resized.connect(_fit_echo_rows)
	_detail_scroll.get_v_scroll_bar().visibility_changed.connect(_fit_detail_bar)
	_fit_detail_bar()
	calling_info_overlay.visible = false
	calling_info_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compare_party_toggle.button_pressed = false

	if not back_button.pressed.is_connected(_on_back_pressed):
		back_button.pressed.connect(_on_back_pressed)
	_pack_button.toggle_requested.connect(func() -> void: action_requested.emit({ "type": "ui.toggle_pack_panel" }))
	if not detail_assign_party_btn.pressed.is_connected(_on_assign_party_pressed):
		detail_assign_party_btn.pressed.connect(_on_assign_party_pressed)
	if not detail_assign_job_btn.pressed.is_connected(_on_begin_rite_pressed):
		detail_assign_job_btn.pressed.connect(_on_begin_rite_pressed)

	if not ascend_button.pressed.is_connected(_on_ascend_pressed):
		ascend_button.pressed.connect(_on_ascend_pressed)
	if not calling_eligible_badge.pressed.is_connected(_on_path_awaits_pressed):
		calling_eligible_badge.pressed.connect(_on_path_awaits_pressed)
	if not tab_base.pressed.is_connected(_on_tab_base_pressed):
		tab_base.pressed.connect(_on_tab_base_pressed)
	if not tab_skills.pressed.is_connected(_on_tab_skills_pressed):
		tab_skills.pressed.connect(_on_tab_skills_pressed)
	if not tab_bonds.pressed.is_connected(_on_tab_bonds_pressed):
		tab_bonds.pressed.connect(_on_tab_bonds_pressed)
	if not calling_info_btn.pressed.is_connected(_on_calling_info_pressed):
		calling_info_btn.pressed.connect(_on_calling_info_pressed)
	if not calling_info_close_btn.pressed.is_connected(_on_calling_info_close_pressed):
		calling_info_close_btn.pressed.connect(_on_calling_info_close_pressed)
	if not compare_party_toggle.toggled.is_connected(_on_compare_party_toggled):
		compare_party_toggle.toggled.connect(_on_compare_party_toggled)

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible and is_node_ready():
		_reset_chart_ui_state()


func set_snapshot(snap: Dictionary) -> void:
	_snap = snap
	var data_v: Variant = snap.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var actions_v: Variant = snap.get("actions", {})
	var actions: Dictionary = actions_v if actions_v is Dictionary else {}

	_echoes = data.get("echoes", []) if data.get("echoes") is Array else []
	_max_party_size = int(data.get("max_party_size", 5))
	_thread_count = int(data.get("thread_count", 0))

	var back_v: Variant = actions.get("nav.back", {})
	_action_back = back_v if back_v is Dictionary else {}

	var party_count := 0
	for e_v in _echoes:
		if e_v is Dictionary and bool((e_v as Dictionary).get("in_party", false)):
			party_count += 1
	echo_count_label.text = "Echoes: %d" % _echoes.size()
	party_count_label.text = "Party: %d/%d" % [party_count, _max_party_size]

	if _echo_by_id(_selected_echo_id).is_empty() and not _echoes.is_empty():
		var first_v: Variant = _echoes[0]
		if first_v is Dictionary:
			_selected_echo_id = str((first_v as Dictionary).get("id", ""))

	var inventory_v: Variant = data.get("inventory", {})
	if inventory_v is Dictionary:
		_pack_button.set_inventory(inventory_v as Dictionary)

	_rebuild_echo_list()
	_rebuild_party_cards()

	var selected := _echo_by_id(_selected_echo_id)
	if selected.is_empty():
		detail_panel.visible = false
		stat_profile_chart.clear_chart()
	else:
		detail_panel.visible = true
		_render_detail(selected)

	var rank_up_event_v: Variant = data.get("rank_up_event", null)
	if rank_up_event_v is Dictionary and not (rank_up_event_v as Dictionary).is_empty():
		_request_rank_modal({
			"mode": "reveal",
			"rank_up_event": rank_up_event_v as Dictionary,
		})

## The shell asks for room on the right while the pack column is docked there (the pack opens to the right of party
## details). The three panels share what is left.
func set_content_inset_right(px: int) -> void:
	if px == _inset_right:
		return
	_inset_right = px
	if not _layout.is_empty():
		set_layout(_layout)


func set_pack_open(open: bool) -> void:
	_pack_button.set_open(open)


func set_layout(layout: Dictionary) -> void:
	_layout = layout
	var safe: Vector4 = layout.get("safe_insets", Vector4.ZERO)
	var profile: StringName = layout.get("profile", &"standard")
	var logical_size_v: Variant = layout.get("logical_size", Vector2(1280, 720))
	var logical_size: Vector2 = logical_size_v if logical_size_v is Vector2 else Vector2(1280, 720)
	var viewport_w := float(logical_size.x)
	var cap := 1320.0 if profile == &"wide" else 1180.0
	var available_w := maxf(320.0, viewport_w - float(32 + int(ceilf(safe.x)) + int(ceilf(safe.z))))
	var content_w := minf(available_w, cap)
	var left := float(16 + int(ceilf(safe.x))) + maxf(0.0, (available_w - content_w) * 0.5)
	offset_left = left
	offset_top = float(16 + int(ceilf(safe.y)))
	offset_right = -(viewport_w - left - content_w) - float(_inset_right)
	offset_bottom = -float(_bottom_content_exclusion)
	var panel_grid := three_panel_row if three_panel_row != null else find_child("ThreePanelRow", true, false) as GridContainer
	if panel_grid != null:
		panel_grid.columns = 1 if profile == &"compact" else 3
	for panel in [
		echo_list_panel if echo_list_panel != null else find_child("EchoListPanel", true, false) as PanelContainer,
		detail_container if detail_container != null else find_child("DetailContainer", true, false) as PanelContainer,
		party_panel if party_panel != null else find_child("PartyPanel", true, false) as PanelContainer,
	]:
		if panel != null:
			panel.custom_minimum_size.x = 0.0 if profile == &"compact" else (200.0 if _inset_right > 0 else 300.0)

func set_bottom_content_exclusion(value: int) -> void:
	_bottom_content_exclusion = maxi(0, value)


func _rebuild_echo_list() -> void:
	for c in echo_rows.get_children():
		c.queue_free()

	for e_v in _echoes:
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var row := echo_row_template.duplicate() as HBoxContainer
		row.visible = true

		var echo_id: String = str(e.get("id", ""))
		var name_lbl := _row_node(row, "NameLabel") as Label
		name_lbl.text = str(e.get("name", "Unknown"))
		name_lbl.tooltip_text = name_lbl.text

		# V2-STAGE-004 P4 S15 UI-A2: recruited allies stay in the roster as durable Companions.
		var companion_tag := _row_node(row, "CompanionTag") as Label
		companion_tag.visible = str(e.get("origin", "")) == "recruited_ally"

		var calling_lbl := _row_node(row, "CallingLabel") as Label
		calling_lbl.text = _calling_label(e)

		var rank_lbl := _row_node(row, "RankLabel") as Label
		rank_lbl.text = "S%d" % int(e.get("standing", 1))

		var level_lbl := _row_node(row, "LevelLabel") as Label
		level_lbl.text = "Step %d" % int(e.get("step", 1))

		var party_badge := _row_node(row, "PartyBadge") as Label
		party_badge.visible = bool(e.get("in_party", false))

		var select_btn := _row_node(row, "SelectButton") as Button
		select_btn.pressed.connect(_on_echo_selected.bind(echo_id))

		# The selection tint stays off the bar: its colour says how hurt the Echo is.
		var tint := Color(1.0, 0.9, 0.65) if echo_id == _selected_echo_id else Color(1, 1, 1)
		(_row_node(row, "MetaRow") as Control).modulate = tint
		companion_tag.modulate = tint
		select_btn.modulate = tint
		echo_rows.add_child(row)
		_fill_health(_row_node(row, "RowHealthBar") as HealthBar, e)
		_fit_row_names(row)


## A name keeps room for this many characters before it gets the "…".
const _NAME_CHARS := 8

var _detail_scroll: ScrollContainer


func _fit_echo_rows() -> void:
	for row: Node in echo_rows.get_children():
		if not row.is_queued_for_deletion():
			_fit_row_names(row as HBoxContainer)


## The row stays inside the list: the calling word gets the "…" first, and the name keeps at least _NAME_CHARS.
func _fit_row_names(row: HBoxContainer) -> void:
	var list := echo_rows.get_parent() as ScrollContainer
	var scroll_bar := list.get_v_scroll_bar()
	var room := list.size.x - (scroll_bar.get_combined_minimum_size().x if scroll_bar.visible else 0.0) \
		- (_row_node(row, "SelectButton") as Control).get_combined_minimum_size().x - row.get_theme_constant("separation")
	if room <= 0.0:
		return
	var meta := _row_node(row, "MetaRow") as HBoxContainer
	var name_lbl := _row_node(row, "NameLabel") as Label
	var calling_lbl := _row_node(row, "CallingLabel") as Label
	for child: Control in meta.get_children():
		if child.visible and child != name_lbl:
			room -= meta.get_theme_constant("separation")
			if child != calling_lbl:
				room -= child.get_combined_minimum_size().x
	var full := name_lbl.text
	var kept := full if full.length() <= _NAME_CHARS else full.left(_NAME_CHARS) + "…"
	name_lbl.custom_minimum_size.x = _text_width(name_lbl, kept)
	calling_lbl.custom_minimum_size.x = clampf(room - name_lbl.custom_minimum_size.x, 0.0, _text_width(calling_lbl, calling_lbl.text))


func _text_width(label: Label, text: String) -> float:
	return ceilf(label.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		label.get_theme_font_size("font_size")).x) + 1.0


func _fit_detail_bar() -> void:
	var bar_w := _detail_scroll.get_v_scroll_bar()
	detail_hp_bar.custom_minimum_size.x = maxf(0.0, _detail_scroll.size.x - (bar_w.size.x if bar_w.visible else 0.0))


## The Echo's real health (V2-PROG-017 D-08), from the shared health fields of the snapshot.
func _fill_health(bar: HealthBar, e: Dictionary) -> void:
	var max_hp := maxi(1, int(e.get("max_hp", e.get("hp_max", 1))))
	var hp := clampi(int(e.get("hp", max_hp)), 0, max_hp)
	bar.max_value = max_hp
	bar.value = hp
	bar.set_numbers(hp, max_hp)


func _rebuild_party_cards() -> void:
	for c in party_cards.get_children():
		c.queue_free()

	for e_v in _echoes:
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		if not bool(e.get("in_party", false)):
			continue

		var card := party_card_template.duplicate() as PanelContainer
		card.visible = true
		var echo_id: String = str(e.get("id", ""))

		var name_lbl := _card_node(card, "CardNameLabel") as Label
		name_lbl.text = str(e.get("name", "Unknown"))

		# V2-STAGE-004 P4 S15 UI-A2: recruited allies stay in the roster as durable Companions.
		var companion_tag := _card_node(card, "CompanionTag") as Label
		companion_tag.visible = str(e.get("origin", "")) == "recruited_ally"

		var calling_lbl := _card_node(card, "CardCallingLabel") as Label
		calling_lbl.text = _calling_label(e)

		var archetype_lbl := _card_node(card, "CardArchetypeLabel") as Label
		archetype_lbl.text = str(e.get("archetype", "")).capitalize()

		var vector_lbl := _card_node(card, "CardVectorLabel") as Label
		vector_lbl.text = _vector_label(str(e.get("dominant_vector", "")))

		var select_btn := _card_node(card, "CardSelectButton") as Button
		select_btn.pressed.connect(_on_echo_selected.bind(echo_id))

		card.modulate = Color(1.0, 0.9, 0.65) if echo_id == _selected_echo_id else Color(1, 1, 1)
		party_cards.add_child(card)


func _on_echo_selected(echo_id: String) -> void:
	_selected_echo_id = echo_id
	var selected := _echo_by_id(echo_id)
	if selected.is_empty():
		detail_panel.visible = false
		stat_profile_chart.clear_chart()
		return
	detail_panel.visible = true
	_render_detail(selected)
	_rebuild_echo_list()
	_rebuild_party_cards()


func _render_detail(e: Dictionary) -> void:
	var name_str := str(e.get("name", ""))
	var standing := int(e.get("standing", 1))
	var rarity := str(e.get("rarity", "uncalled"))
	var step := int(e.get("step", 1))
	var storyweight_to_next := int(e.get("storyweight_to_next", 0))
	var archetype := str(e.get("archetype", ""))
	var hp_max := int(e.get("hp_max", 0))
	# V2-EMOTION-002: unified emotional status (morale + fear bars removed).
	var status := EmotionPresentation.normalize(str(e.get("emotional_status", "")))
	var in_party := bool(e.get("in_party", false))
	var shout := str(e.get("current_shout", ""))
	var stats_v: Variant = e.get("stats", {})
	var stats: Dictionary = stats_v if stats_v is Dictionary else {}

	detail_name_label.text = name_str
	# V2-STAGE-004 P4 S15 UI-A2: recruited allies stay in the roster as durable Companions.
	detail_companion_tag.visible = str(e.get("origin", "")) == "recruited_ally"
	detail_shout_label.text = shout
	detail_shout_label.visible = not shout.is_empty()

	_fill_health(detail_hp_bar, e)

	detail_rank_label.text = "Standing %d" % standing
	detail_grade_label.text = rarity.capitalize()
	detail_level_label.text = "Step %d" % step

	var dominant_vector: String = str(e.get("dominant_vector", ""))
	var calling_eligible: bool = bool(e.get("calling_eligible", false))
	var standing_up_eligible: bool = bool(e.get("standing_up_eligible", false))

	dominant_vector_label.visible = not dominant_vector.is_empty()
	if not dominant_vector.is_empty():
		dominant_vector_label.text = _vector_label(dominant_vector)

	var confirmed_calling: String = str(e.get("calling", ""))
	var calling_description: String = str(e.get("calling_description", ""))
	if not confirmed_calling.is_empty():
		detail_calling_label.visible = true
		detail_calling_label.text = confirmed_calling.capitalize()
		calling_info_btn.visible = not calling_description.is_empty()
		calling_eligible_badge.visible = false
	elif calling_eligible:
		detail_calling_label.visible = true
		detail_calling_label.text = "Calling Undecided"
		calling_info_btn.visible = false
		calling_eligible_badge.visible = true
		calling_eligible_badge.text = "⚡ Path Awaits"
	else:
		detail_calling_label.visible = false
		calling_info_btn.visible = false
		calling_eligible_badge.visible = false

	ascend_button.visible = standing_up_eligible
	if standing_up_eligible:
		ascend_button.text = "▲ Rise to Standing %d" % (standing + 1)

	var lines_v: Variant = e.get("left_behind_lines", [])
	detail_left_behind.set_lines(lines_v if lines_v is Array else [])

	var storyweight_in_step: int = int(e.get("storyweight_in_step", 0))
	var storyweight_per_step: int = int(e.get("storyweight_per_step", 100))
	if storyweight_to_next > 0:
		detail_xp_bar.max_value = maxi(1, storyweight_per_step)
		detail_xp_bar.value = storyweight_in_step
		detail_xp_label.text = "Story %d/%d" % [storyweight_in_step, storyweight_per_step]
	else:
		detail_xp_bar.max_value = 1
		detail_xp_bar.value = 1
		detail_xp_label.text = "Story MAX"

	detail_archetype_label.text = archetype.capitalize()

	stat_attack_value.text = str(int(stats.get("atk", 0)))
	stat_defense_value.text = str(int(stats.get("def", 0)))
	stat_intelligence_value.text = str(int(stats.get("int", 0)))
	stat_agility_value.text = str(int(stats.get("agi", 0)))
	stat_charisma_value.text = str(int(stats.get("cha", 0)))
	stat_speed_value.text = str(int(stats.get("speed", 0)))
	_refresh_stat_profile(e)

	detail_emotion_status.text = EmotionPresentation.display_name(status)
	detail_emotion_status.theme_type_variation = EmotionPresentation.text_theme(status)

	detail_assign_party_btn.text = "Remove from party" if in_party else "Assign to party"
	detail_assign_job_btn.text = "Begin Weaving Rite"
	detail_assign_job_btn.disabled = _thread_count <= 0

	var calling_confirmed: bool = not str(e.get("calling", "")).is_empty()
	tab_skills.disabled = not calling_confirmed
	skills_tab_content.visible = false
	bonds_tab_content.visible = false
	tab_base.theme_type_variation = "ButtonPrimary"
	tab_skills.theme_type_variation = "ButtonSecondary"
	tab_bonds.theme_type_variation = "ButtonSecondary"

	var skill_slots_v: Variant = e.get("skill_slots", [])
	var skill_slots: Array = skill_slots_v if skill_slots_v is Array else []
	skill_slot_value1.text = skill_slots[0] if skill_slots.size() >= 1 and not str(skill_slots[0]).is_empty() else "\u2014"
	var has_slot2: bool = skill_slots.size() >= 2
	skill_slot_row2.visible = has_slot2
	if has_slot2:
		skill_slot_value2.text = "\u2014" if str(skill_slots[1]).is_empty() else str(skill_slots[1])

	# BOND-001: populate bonds tab from bond_entries
	_rebuild_bonds_tab(e)


func _rebuild_bonds_tab(e: Dictionary) -> void:
	var entries_v: Variant = e.get("bond_entries", [])
	bonds_section.set_entries(entries_v if entries_v is Array else [])


func _on_back_pressed() -> void:
	if not _action_back.is_empty():
		action_requested.emit(_action_back)


func _on_assign_party_pressed() -> void:
	var selected := _echo_by_id(_selected_echo_id)
	if selected.is_empty():
		return
	action_requested.emit({
		"type": "sanctum.party.toggle",
		"payload": { "echo_id": str(selected.get("id", "")) },
	})


func _on_begin_rite_pressed() -> void:
	var selected := _echo_by_id(_selected_echo_id)
	if selected.is_empty():
		return
	if _thread_count <= 0:
		return
	action_requested.emit({
		"type": "weave.start_for_echo",
		"echo_id": str(selected.get("id", "")),
	})


func _on_ascend_pressed() -> void:
	var selected := _echo_by_id(_selected_echo_id)
	if selected.is_empty():
		return
	_request_rank_modal({
		"mode": "confirm",
		"echo_data": selected,
	})


func _on_rank_up_confirm_requested(echo_id: String) -> void:
	action_requested.emit({
		"type": "sanctum.rank_up",
		"payload": { "echo_id": echo_id },
	})


func _on_rank_up_dismissed() -> void:
	return


func _on_path_awaits_pressed() -> void:
	var selected := _echo_by_id(_selected_echo_id)
	if selected.is_empty():
		return
	var options_v: Variant = selected.get("calling_options", [])
	var options: Array = options_v if options_v is Array else []
	if options.is_empty():
		return
	_request_rank_modal({
		"mode": "calling",
		"echo_id": str(selected.get("id", "")),
		"calling_options": options,
	})


func _on_calling_confirm_requested(echo_id: String, chosen_calling_id: String) -> void:
	action_requested.emit({
		"type": "sanctum.calling.confirm",
		"payload": { "echo_id": echo_id, "chosen_calling_id": chosen_calling_id },
	})

func _request_rank_modal(payload: Dictionary) -> void:
	modal_requested.emit(&"rank_up", payload)


func _on_tab_base_pressed() -> void:
	skills_tab_content.visible = false
	bonds_tab_content.visible = false
	tab_base.theme_type_variation = "ButtonPrimary"
	tab_skills.theme_type_variation = "ButtonSecondary"
	tab_bonds.theme_type_variation = "ButtonSecondary"


func _on_tab_skills_pressed() -> void:
	if tab_skills.disabled:
		return
	skills_tab_content.visible = true
	bonds_tab_content.visible = false
	tab_base.theme_type_variation = "ButtonSecondary"
	tab_skills.theme_type_variation = "ButtonPrimary"
	tab_bonds.theme_type_variation = "ButtonSecondary"


func _on_tab_bonds_pressed() -> void:
	bonds_tab_content.visible = true
	skills_tab_content.visible = false
	tab_base.theme_type_variation = "ButtonSecondary"
	tab_skills.theme_type_variation = "ButtonSecondary"
	tab_bonds.theme_type_variation = "ButtonPrimary"


func _on_calling_info_pressed() -> void:
	var selected := _echo_by_id(_selected_echo_id)
	if selected.is_empty():
		return
	calling_info_overlay.visible = false
	modal_requested.emit(&"calling_info", {
		"title": str(selected.get("calling", "")).capitalize(),
		"description": str(selected.get("calling_description", "")),
	})


func _on_calling_info_close_pressed() -> void:
	calling_info_overlay.visible = false


func _on_compare_party_toggled(button_pressed: bool) -> void:
	_show_party_average = button_pressed
	var selected := _echo_by_id(_selected_echo_id)
	if selected.is_empty():
		stat_profile_chart.clear_chart()
		return
	_refresh_stat_profile(selected)


func _echo_by_id(echo_id: String) -> Dictionary:
	if echo_id.is_empty():
		return {}
	for e_v in _echoes:
		if e_v is Dictionary and str((e_v as Dictionary).get("id", "")) == echo_id:
			return e_v as Dictionary
	return {}


func _row_node(row: Node, node_name: String) -> Node:
	var found := row.find_child(node_name, true, false)
	assert(found != null, "EchoPartyScreen: row template missing node '%s'" % node_name)
	return found


func _card_node(card: Node, node_name: String) -> Node:
	var found := card.find_child(node_name, true, false)
	assert(found != null, "EchoPartyScreen: card template missing node '%s'" % node_name)
	return found


func _calling_label(e: Dictionary) -> String:
	var confirmed_calling: String = str(e.get("calling", ""))
	if not confirmed_calling.is_empty():
		return confirmed_calling.capitalize()
	if bool(e.get("calling_eligible", false)):
		return "Calling Undecided"
	return "Uncalled"


static func _vector_label(vector: String) -> String:
	match vector:
		"vanguard":  return "Vanguard spirit"
		"seeker":    return "Seeker's curiosity"
		"pillar":    return "Pillar's steadiness"
		"protector": return "Protector's shelter"
		_:           return ""


func _reset_chart_ui_state() -> void:
	_show_party_average = false
	compare_party_toggle.button_pressed = false
	var selected := _echo_by_id(_selected_echo_id)
	if selected.is_empty():
		stat_profile_chart.clear_chart()
		return
	_refresh_stat_profile(selected)


func _refresh_stat_profile(selected_echo: Dictionary) -> void:
	var primary_stats: Dictionary = _extract_stats(selected_echo)
	var axis_maxima: Dictionary = _fixed_axis_maxima()
	var party_average_stats: Dictionary = _compute_party_average_stats(_echoes)
	var show_comparison: bool = (
		_show_party_average
		and not party_average_stats.is_empty()
		and not _is_redundant_party_average(selected_echo, _echoes)
	)
	stat_profile_chart.set_chart_data(primary_stats, party_average_stats, axis_maxima, show_comparison)


static func _extract_stats(echo: Dictionary) -> Dictionary:
	var stats_v: Variant = echo.get("stats", {})
	var stats: Dictionary = stats_v if stats_v is Dictionary else {}
	var result: Dictionary = {}
	for key_v in _STAT_KEYS:
		var key: String = str(key_v)
		result[key] = float(stats.get(key, 0))
	return result


static func _fixed_axis_maxima() -> Dictionary:
	var maxima: Dictionary = {}
	for key_v in _STAT_KEYS:
		var key: String = str(key_v)
		maxima[key] = _RADAR_AXIS_MAX
	return maxima


static func _compute_party_average_stats(echoes: Array) -> Dictionary:
	var sums: Dictionary = {}
	for key_v in _STAT_KEYS:
		var key: String = str(key_v)
		sums[key] = 0.0

	var party_count: int = 0
	for echo_v in echoes:
		if not (echo_v is Dictionary):
			continue
		var echo: Dictionary = echo_v as Dictionary
		if not bool(echo.get("in_party", false)):
			continue
		var stats: Dictionary = _extract_stats(echo)
		party_count += 1
		for key_v in _STAT_KEYS:
			var key: String = str(key_v)
			sums[key] = float(sums.get(key, 0.0)) + float(stats.get(key, 0.0))

	if party_count == 0:
		return {}

	var averages: Dictionary = {}
	for key_v in _STAT_KEYS:
		var key: String = str(key_v)
		averages[key] = float(sums.get(key, 0.0)) / float(party_count)
	return averages


static func _is_redundant_party_average(selected_echo: Dictionary, echoes: Array) -> bool:
	if selected_echo.is_empty() or not bool(selected_echo.get("in_party", false)):
		return false

	var party_count: int = 0
	for echo_v in echoes:
		if echo_v is Dictionary and bool((echo_v as Dictionary).get("in_party", false)):
			party_count += 1
	return party_count <= 1
