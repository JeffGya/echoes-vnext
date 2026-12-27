extends Control
class_name WeavingRiteScreen

signal action_requested(action: Dictionary)
## Back from the Thread step: the shell plays the zoom out, then sends the action (D-28).
signal thread_zoom_requested(action: Dictionary)

@onready var _phase_label: Label = %PhaseLabel
@onready var _root_panel: PanelContainer = %RootPanel
@onready var _thread_host: Control = %ThreadStringHost
@onready var _thread_string: ThreadString = %ThreadString
@onready var _thread_lane: ScrollContainer = %ThreadLane
@onready var _echo_panel: VBoxContainer = %EchoPanel
@onready var _echo_picker_section: VBoxContainer = %EchoPickerSection
@onready var _resolution_panel: VBoxContainer = %ResolutionPanel
@onready var _empty_thread_label: Label = %EmptyThreadLabel
@onready var _empty_candidate_label: Label = %EmptyCandidateLabel

@onready var _echo_panel_title: Label = %EchoPanelTitle
@onready var _outcome_label: Label = %OutcomeLabel
@onready var _rite_bark_label: Label = %RiteBarkLabel
@onready var _rite_health: VBoxContainer = %RiteHealth
@onready var _rite_health_name: Label = %RiteHealthName
@onready var _rite_health_bar: HealthBar = %RiteHealthBar

@onready var _fallout_scroll: KeyboardScroll = %FalloutScroll
@onready var _fallout_box: RiteFalloutBox = %FalloutBox

@onready var _back_button: Button = %BackButton
@onready var _begin_rite_button: Button = %BeginRiteButton
@onready var _confirm_button: Button = %ConfirmButton

var _last_snapshot: Dictionary = {}
var _thread_items: Array = []
var _loose_items: Array = []
var _inspect_seq: Variant = null  # UI only: the loose Thread being looked at. Never sent.
var _echo_picker_rows: Array = []
var _echo_picker_ids: Array = []
var _echo_picker_extra_rows: Array = []  # dynamically created for rosters > 6
var _invitation_labels: Array = []
var _aftermath_labels: Array = []
var _non_chosen_labels: Array = []
var _bottom_content_exclusion := 108
const _TUNING := preload("res://assets/ui/thread/thread_rope_tuning.tres")
const LOOSE_REASON := ThreadUiText.LOOSE_REASON
const CHOSEN_MARK := "◆"  # shape plus word, so the choice never rests on colour alone
const CHOSEN_BUTTON := ThreadUiText.CHOSEN_BUTTON
# The preview column: a share of the logical height, a floor, a cap, and never more than half the card body.
const _FALLOUT_HEIGHT_SHARE := 0.72
const _FALLOUT_FLOOR := 240.0
const _FALLOUT_CAP := 560.0
const _FALLOUT_BODY_SHARE := 0.5
const _ROOT_MARGINS := 32.0

var _window := Vector2i(1280, 720)
var _screen_left := 0.0
var _screen_top := 0.0
var _screen_right := 1280.0
var _picking := true
var _fallout_shown: Array = []  # what the box holds, so a repeat snapshot does not rebuild or re-announce it


func _ready() -> void:
	_thread_string.bead_pressed.connect(_on_thread_bead_pressed)
	_apply_window()

	_echo_picker_rows = [
		{ "row": %EchoPickerRow1, "label": %EchoPickerLabel1, "button": %EchoPickerButton1 },
		{ "row": %EchoPickerRow2, "label": %EchoPickerLabel2, "button": %EchoPickerButton2 },
		{ "row": %EchoPickerRow3, "label": %EchoPickerLabel3, "button": %EchoPickerButton3 },
		{ "row": %EchoPickerRow4, "label": %EchoPickerLabel4, "button": %EchoPickerButton4 },
		{ "row": %EchoPickerRow5, "label": %EchoPickerLabel5, "button": %EchoPickerButton5 },
		{ "row": %EchoPickerRow6, "label": %EchoPickerLabel6, "button": %EchoPickerButton6 },
	]
	for i in range(_echo_picker_rows.size()):
		var button: Button = _echo_picker_rows[i]["button"]
		button.pressed.connect(_on_echo_picker_row_pressed.bind(i))
		(_echo_picker_rows[i]["row"] as HBoxContainer).visible = false

	_invitation_labels = [%CandidateName1, %CandidateFit1, %CandidateReadiness1, %CandidateStrain1]
	_aftermath_labels = [%AftermathLine1, %AftermathLine2, %AftermathLine3, %AftermathLine4]
	_non_chosen_labels = [%NonChosenLine1, %NonChosenLine2, %NonChosenLine3, %NonChosenLine4]

	_back_button.pressed.connect(_on_back_pressed)
	_begin_rite_button.pressed.connect(_on_begin_rite_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)


func set_snapshot(snapshot: Dictionary) -> void:
	_last_snapshot = snapshot
	_render()

func set_layout(layout: Dictionary) -> void:
	var safe: Vector4 = layout.get("safe_insets", Vector4.ZERO)
	var profile: StringName = layout.get("profile", &"standard")
	var logical_size_v: Variant = layout.get("logical_size", Vector2(1280, 720))
	var logical_size: Vector2 = logical_size_v if logical_size_v is Vector2 else Vector2(1280, 720)
	var viewport_w := float(logical_size.x)
	var cap := 1440.0 if profile == &"wide" else 1200.0
	var left_inset := maxf(16.0, ceilf(safe.x))
	var right_inset := maxf(16.0, ceilf(safe.z))
	var available_w := maxf(320.0, viewport_w - left_inset - right_inset)
	var content_w := minf(available_w, cap)
	var left := left_inset + maxf(0.0, (available_w - content_w) * 0.5)
	offset_left = left
	offset_top = maxf(16.0, ceilf(safe.y))
	offset_right = -(viewport_w - left - content_w)
	offset_bottom = -float(_bottom_content_exclusion)
	_window = Vector2i(logical_size)
	_screen_left = left
	_screen_top = offset_top
	_screen_right = left + content_w
	_apply_window()

func set_bottom_content_exclusion(value: int) -> void:
	_bottom_content_exclusion = maxi(0, value)
	_sync_thread_host()

func _render() -> void:
	var data_v: Variant = _last_snapshot.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var actions_v: Variant = _last_snapshot.get("actions", {})
	var actions: Dictionary = actions_v if actions_v is Dictionary else {}

	var phase := str(data.get("phase", "select"))
	_phase_label.text = _phase_title(phase)
	_apply_phase_visibility(phase)

	_render_threads(data)
	_render_echo_picker(data, phase)
	_render_invitation(data, phase)
	_render_fallout(data, phase)
	_render_resolution(data)
	_apply_action_slots(actions)


func _render_threads(data: Dictionary) -> void:
	var reserve_v: Variant = data.get("thread_reserve", [])
	_thread_items = reserve_v if reserve_v is Array else []
	var loose_v: Variant = data.get("thread_loose", [])
	_loose_items = loose_v if loose_v is Array else []
	_thread_string.set_snapshot({ "data": data })
	_sync_thread_host()
	_empty_thread_label.visible = _thread_items.is_empty() and _loose_items.is_empty()
	_mark_thread_selection(str(data.get("selected_thread_id", "")))


func _apply_window() -> void:
	if not is_node_ready():
		return
	_thread_string.set_window(_window)
	_sync_thread_host()


## D-53: the lane is a scroll column on the background at the right edge of the screen, full height. The pin top starts
## ThreadRopeTuning.weave_pin_top below the screen top; the rope runs on past the bottom and scrolls out of the top. The card
## ends left of the lane and the name tag room.
func _sync_thread_host() -> void:
	var pin_top := ceilf(_thread_string.pin_radius()) + float(_TUNING.weave_pin_top(_window.y))  # the rope starts at the pin centre
	var size := _thread_string.content_size()
	_thread_host.custom_minimum_size = Vector2(size.x, pin_top + size.y + float(_bottom_content_exclusion))
	_thread_string.pin_to(pin_top)
	var lane_left := float(_window.x) - size.x
	_thread_lane.offset_left = lane_left - _screen_left
	_thread_lane.offset_right = float(_window.x) - _screen_left
	_thread_lane.offset_top = -_screen_top
	_thread_lane.offset_bottom = float(_window.y) - _screen_top
	_thread_lane.visible = _picking
	var limit := lane_left - float(_thread_string.gap_to_panel())
	_root_panel.offset_right = -maxf(0.0, _screen_right - limit) if _picking else 0.0
	_fallout_scroll.custom_minimum_size.x = fallout_width(_window.y, _screen_right - _screen_left + _root_panel.offset_right - _ROOT_MARGINS)
	_fallout_box.fit(_window.y, _fallout_scroll.custom_minimum_size.x)


static func fallout_width(logical_height: float, body_width: float) -> float:
	var want := minf(_FALLOUT_CAP, roundf(logical_height * _FALLOUT_HEIGHT_SHARE))
	return maxf(_FALLOUT_FLOOR, minf(want, floorf(body_width * _FALLOUT_BODY_SHARE)))


## Before the rite begins, the preview for the selected Echo. No data, or a loose Thread under inspection: no column.
func _render_fallout(data: Dictionary, phase: String) -> void:
	var echo_v: Variant = data.get("selected_echo", {})
	var echo: Dictionary = echo_v if echo_v is Dictionary else {}
	var all_v: Variant = data.get("fallout_preview", {})
	var preview_v: Variant = (all_v as Dictionary).get(str(echo.get("id", "")), {}) if all_v is Dictionary else {}
	var preview: Dictionary = preview_v if preview_v is Dictionary else {}
	var shown := phase == "invitation" and _inspect_seq == null and not preview.is_empty()
	if shown:
		var chosen := str(echo.get("name", ""))
		if not _fallout_scroll.visible or _fallout_shown != [chosen, preview]:
			_fallout_shown = [chosen, preview.duplicate(true)]
			_fallout_box.set_preview(preview, chosen)
			_fallout_scroll.scroll_vertical = 0
	_fallout_scroll.visible = shown


## Marks the inspected loose Thread, else the held Thread the server selected. The name tag follows the mark.
func _mark_thread_selection(selected_thread_id: String) -> void:
	if _inspect_seq != null:
		var loose := _entry_for_seq(_loose_items, int(_inspect_seq))
		if not loose.is_empty():
			_thread_string.set_selected(_inspect_seq, ThreadSlotItem.MARK_INSPECTED, "%s\n%s" % [_thread_name(loose), LOOSE_REASON])
			return
		_inspect_seq = null
	for entry_v in _thread_items:
		var entry: Dictionary = entry_v if entry_v is Dictionary else {}
		if not selected_thread_id.is_empty() and str(entry.get("id", "")) == selected_thread_id:
			_thread_string.set_selected(int(entry.get("arrived_seq", -1)), ThreadSlotItem.MARK_SELECTED, _thread_name(entry))
			return
	_thread_string.set_selected(null, ThreadSlotItem.MARK_NONE, "")


static func _entry_for_seq(list: Array, seq: int) -> Dictionary:
	for entry_v in list:
		if entry_v is Dictionary and int((entry_v as Dictionary).get("arrived_seq", -1)) == seq:
			return entry_v
	return {}


func _thread_name(entry: Dictionary) -> String:
	return ThreadString.name_text(entry)


func _render_invitation(data: Dictionary, phase: String) -> void:
	var selected_echo_v: Variant = data.get("selected_echo", {})
	var selected_echo: Dictionary = selected_echo_v if selected_echo_v is Dictionary else {}
	var echo_name := str(selected_echo.get("name", "No Echo Selected"))
	var standing := int(selected_echo.get("standing", 1))
	var origin := _title_case(str(selected_echo.get("calling_origin", "")))
	var origin_suffix := ""
	if not origin.is_empty():
		origin_suffix = " • %s" % origin
	if _echo_panel_title != null:
		_echo_panel_title.text = "%s • Standing %d%s" % [echo_name, standing, origin_suffix]

	var lines: Array = []
	var invitation_v: Variant = data.get("invitation_lines", [])
	if invitation_v is Array:
		lines = invitation_v

	if phase == "select":
		if selected_echo.is_empty() and _echo_panel_title != null:
			_echo_panel_title.text = "Choose an Echo"
		lines = []

	for i in range(_invitation_labels.size()):
		var label: Label = _invitation_labels[i]
		if i < lines.size():
			label.text = str(lines[i])
			label.visible = true
		else:
			label.text = ""
			label.visible = false

	# Candidate rows are repurposed as static invitation text rows.
	var row_1: Node = %CandidateRow1
	var row_2: Node = %CandidateRow2
	var row_3: Node = %CandidateRow3
	var select_1: Node = %CandidateSelectButton1
	var select_2: Node = %CandidateSelectButton2
	var select_3: Node = %CandidateSelectButton3
	if row_1 != null:
		row_1.visible = phase == "invitation"
	if row_2 != null:
		row_2.visible = false
	if row_3 != null:
		row_3.visible = false
	if select_1 != null:
		select_1.visible = false
	if select_2 != null:
		select_2.visible = false
	if select_3 != null:
		select_3.visible = false

	_empty_candidate_label.visible = phase == "select" and (data.get("echo_candidates", []) as Array).is_empty()


func _render_echo_picker(data: Dictionary, phase: String) -> void:
	# Free any extra rows created in a previous render for oversized rosters.
	for xr_v in _echo_picker_extra_rows:
		if xr_v is Node and is_instance_valid(xr_v):
			xr_v.queue_free()
	_echo_picker_extra_rows.clear()

	_echo_picker_ids.clear()
	if phase == "aftermath":
		_echo_picker_section.visible = false
		for rd in _echo_picker_rows:
			(rd["row"] as HBoxContainer).visible = false
		return

	var candidates_v: Variant = data.get("echo_candidates", [])
	var candidates: Array = candidates_v if candidates_v is Array else []
	var chosen_v: Variant = data.get("selected_echo", {})
	var chosen_id := str((chosen_v as Dictionary).get("id", "")) if chosen_v is Dictionary else ""
	_echo_picker_ids.resize(candidates.size())

	# Populate all candidates. Pre-built rows handle the first 6.
	# For candidates at index 6+, duplicate the first pre-built row to create extra rows.
	for i in range(candidates.size()):
		var c_v: Variant = candidates[i]
		if not (c_v is Dictionary):
			if i < _echo_picker_rows.size():
				(_echo_picker_rows[i]["row"] as HBoxContainer).visible = false
			continue
		var c: Dictionary = c_v
		var echo_id := str(c.get("id", ""))
		var echo_name := str(c.get("name", "Echo"))
		var calling := str(c.get("calling", ""))
		var label_text := echo_name
		if not calling.is_empty():
			label_text = "%s • %s" % [echo_name, _title_case(calling)]
		var is_chosen := not chosen_id.is_empty() and echo_id == chosen_id
		if is_chosen:
			label_text = "%s %s" % [CHOSEN_MARK, label_text]
		var button_text := CHOSEN_BUTTON if is_chosen else "Choose"
		_echo_picker_ids[i] = echo_id

		if i < _echo_picker_rows.size():
			# Pre-built row
			var rd: Dictionary = _echo_picker_rows[i]
			(rd["label"] as Label).text = label_text
			(rd["button"] as Button).text = button_text
			(rd["row"] as HBoxContainer).visible = true
		else:
			# Extra row — duplicate the first pre-built row as a template.
			# Connections are established fresh on each duplicate; no CONNECT_ONE_SHOT issues.
			var template_row: HBoxContainer = _echo_picker_rows[0]["row"] as HBoxContainer
			var extra_row: HBoxContainer = template_row.duplicate() as HBoxContainer
			extra_row.visible = true
			var extra_label: Label = extra_row.get_child(0) as Label
			var extra_btn: Button  = extra_row.get_child(1) as Button
			if extra_label != null:
				extra_label.text = label_text
			if extra_btn != null:
				extra_btn.text = button_text
				var idx_capture := i
				extra_btn.pressed.connect(_on_echo_picker_row_pressed.bind(idx_capture))
			_echo_picker_section.add_child(extra_row)
			_echo_picker_extra_rows.append(extra_row)

	# Hide pre-built rows that have no candidate.
	for i in range(_echo_picker_rows.size()):
		if i >= candidates.size():
			(_echo_picker_rows[i]["row"] as HBoxContainer).visible = false

	_echo_picker_section.visible = not candidates.is_empty()


func _render_resolution(data: Dictionary) -> void:
	var outcome := str(data.get("outcome", "")).strip_edges().to_lower()
	if outcome.is_empty():
		_outcome_label.text = "Outcome"
	else:
		_outcome_label.text = "Outcome: %s" % _title_case(outcome)

	var lines_v: Variant = data.get("aftermath_lines", [])
	var lines: Array = lines_v if lines_v is Array else []
	for i in range(_aftermath_labels.size()):
		var label: Label = _aftermath_labels[i]
		if i < lines.size():
			label.text = str(lines[i])
			label.visible = true
		else:
			label.text = ""
			label.visible = false

	# V2-PROG-017 D-11: only an accepted rite that healed something sends these two numbers.
	_rite_health.visible = data.has("health_max")
	if _rite_health.visible:
		var health_max := int(data["health_max"])
		var echo_v: Variant = data.get("selected_echo", {})
		_rite_health_name.text = str((echo_v as Dictionary).get("name", "")) if echo_v is Dictionary else ""
		_rite_health_bar.custom_minimum_size.x = minf(560.0, get_viewport_rect().size.x - 112.0)
		_rite_health_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_rite_health_bar.play_rise(int(data.get("health_before", health_max)), health_max, health_max,
			HealthBar.seconds("full_heal_delay_seconds", 0.4), HealthBar.seconds("full_heal_fill_seconds", 1.0), true)

	var non_chosen_v: Variant = data.get("non_chosen", [])
	var non_chosen: Array = non_chosen_v if non_chosen_v is Array else []
	for i in range(_non_chosen_labels.size()):
		var label: Label = _non_chosen_labels[i]
		if i < non_chosen.size() and non_chosen[i] is Dictionary:
			var item: Dictionary = non_chosen[i]
			label.text = str(item.get("ripple_line", ""))
			label.visible = not label.text.is_empty()
		else:
			label.text = ""
			label.visible = false

	# V2-VOICE-001: show rite bark below aftermath lines if present.
	var echo_bark_v: Variant = data.get("echo_bark", {})
	var bark_line := ""
	if echo_bark_v is Dictionary:
		bark_line = str((echo_bark_v as Dictionary).get("line", ""))
	_rite_bark_label.text = "\"%s\"" % bark_line if not bark_line.is_empty() else ""
	_rite_bark_label.visible = not bark_line.is_empty()


func _apply_phase_visibility(phase: String) -> void:
	_picking = phase == "select" or phase == "invitation"
	_echo_panel.visible = _picking
	_resolution_panel.visible = phase == "aftermath"
	_sync_thread_host()


func _apply_action_slots(actions: Dictionary) -> void:
	_apply_slot_to_button(actions, "nav.back", _back_button, "Back")
	_apply_slot_to_button(actions, "cta.begin_rite", _begin_rite_button, "Begin Rite")
	if _inspect_seq != null:
		_begin_rite_button.disabled = true
	_apply_slot_to_button(actions, "cta.confirm", _confirm_button, "Confirm")


func _apply_slot_to_button(actions: Dictionary, slot: String, button: Button, fallback_label: String) -> void:
	var action_v: Variant = actions.get(slot, {})
	if action_v is Dictionary:
		var action: Dictionary = action_v
		button.text = str(action.get("label", fallback_label))
		button.disabled = bool(action.get("disabled", false))
	else:
		button.text = fallback_label
		button.disabled = true


func thread_string() -> ThreadString:
	return _thread_string


func thread_scroll() -> ScrollContainer:
	return _thread_lane


func _on_back_pressed() -> void:
	var data_v: Variant = _last_snapshot.get("data", {})
	var actions_v: Variant = _last_snapshot.get("actions", {})
	var back_v: Variant = (actions_v as Dictionary).get("nav.back", {}) if actions_v is Dictionary else {}
	var phase := str((data_v as Dictionary).get("phase", "select")) if data_v is Dictionary else "select"
	if phase == "select" and _thread_string.is_visible_in_tree() and back_v is Dictionary \
			and not (back_v as Dictionary).is_empty() and not bool((back_v as Dictionary).get("disabled", false)):
		thread_zoom_requested.emit((back_v as Dictionary).duplicate())
		return
	_emit_slot_action("nav.back")


func _on_begin_rite_pressed() -> void:
	_emit_slot_action("cta.begin_rite")


func _on_confirm_pressed() -> void:
	_emit_slot_action("cta.confirm")


func _on_thread_bead_pressed(key: int, state: StringName) -> void:
	var data_v: Variant = _last_snapshot.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	if state == ThreadSlotItem.STATE_HELD:
		_inspect_seq = null
		var entry := _entry_for_seq(_thread_items, key)
		var thread_id := str(entry.get("id", ""))
		_refresh_thread_marks(data)
		if not thread_id.is_empty():
			action_requested.emit({ "type": "weave.select_thread", "thread_id": thread_id })
		return
	_inspect_seq = null if _inspect_seq != null and int(_inspect_seq) == key else key
	_refresh_thread_marks(data)


func _refresh_thread_marks(data: Dictionary) -> void:
	_mark_thread_selection(str(data.get("selected_thread_id", "")))
	_render_fallout(data, str(data.get("phase", "select")))
	var actions_v: Variant = _last_snapshot.get("actions", {})
	_apply_action_slots(actions_v if actions_v is Dictionary else {})


func _on_echo_picker_row_pressed(index: int) -> void:
	if index < 0 or index >= _echo_picker_ids.size():
		return
	var echo_id := str(_echo_picker_ids[index])
	if echo_id.is_empty():
		return
	_inspect_seq = null
	var data_v: Variant = _last_snapshot.get("data", {})
	_refresh_thread_marks(data_v if data_v is Dictionary else {})
	action_requested.emit({ "type": "weave.pick_echo", "echo_id": echo_id })


func _emit_slot_action(slot: String) -> void:
	var actions_v: Variant = _last_snapshot.get("actions", {})
	if not (actions_v is Dictionary):
		return
	var actions: Dictionary = actions_v
	var action_v: Variant = actions.get(slot, {})
	if action_v is Dictionary and not (action_v as Dictionary).is_empty():
		action_requested.emit((action_v as Dictionary).duplicate())


func _phase_title(phase: String) -> String:
	match phase:
		"select":
			return ThreadUiText.WEAVE_HEADER_SELECT
		"invitation":
			return "Invitation"
		"aftermath":
			return "Resolution"
		_:
			return "Weaving Rite"


func _title_case(value: String) -> String:
	if value.is_empty():
		return ""
	return value.substr(0, 1).to_upper() + value.substr(1)
