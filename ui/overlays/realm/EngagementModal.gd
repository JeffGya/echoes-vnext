class_name EngagementModal
extends Control

signal action_requested(action: Dictionary)
signal dismiss_requested

@onready var _title: Label = %TitleLabel
@onready var _subtitle: Label = %SubtitleLabel
@onready var _body: Label = %BodyLabel
@onready var _detail: Label = %DetailLabel
@onready var _buttons: TwoChoiceButtons = %ButtonRow
@onready var _choice_column: VBoxContainer = %ChoiceColumn
@onready var _choice_0: Button = %ChoiceButton0
@onready var _choice_1: Button = %ChoiceButton1
@onready var _safe_frame: MarginContainer = %SafeFrame

var _enter_action: Dictionary = {}
var _pass_action: Dictionary = {}
var _choice_actions: Array = []
## True while the card asks how to replay a finished Realm. Only then does a press outside or Escape close it.
var _replay := false

# Balance core B, approved words (approved-texts.md, "Replay panel").
const REPLAY_AS_IT_WAS_TITLE := "As it was"
const REPLAY_AS_IT_WAS_SUBTITLE := "1 Thread · Fewer rewards"
const REPLAY_HARDER_TITLE := "Harder"
const REPLAY_HARDER_SUBTITLE := "Up to 3 Threads"
# Two lines need more room than Enter and Pass: shares of the logical screen height.
const REPLAY_BUTTON_SIZES := {
	"height_share": 0.1139, "height_floor_px": 72.0, "height_cap_px": 96.0,
	"primary_width_share": 0.2917, "primary_width_floor_px": 190.0, "primary_width_cap_px": 230.0,
	"secondary_width_share": 0.2917, "secondary_width_floor_px": 190.0, "secondary_width_cap_px": 230.0,
}

func _ready() -> void:
	_buttons.setup("Enter", "Pass", ["enter", "pass"])
	_buttons.chosen.connect(_on_button_chosen)
	_choice_0.pressed.connect(_on_choice_pressed.bind(0))
	_choice_1.pressed.connect(_on_choice_pressed.bind(1))

func present(payload: Dictionary) -> void:
	if payload.has("replay_realm_id"):
		_present_replay(payload)
		return
	_apply_layout(payload)
	var pending: Dictionary = payload.get("pending", {})
	var engage_action: Dictionary = payload.get("engage_action", {})
	var ignore_action: Dictionary = payload.get("ignore_action", {})
	_enter_action = engage_action.duplicate(true)
	_pass_action = ignore_action.duplicate(true)
	_choice_actions.clear()

	var revealed := bool(pending.get("revealed", false))
	var is_objective := bool(pending.get("is_objective", false)) and revealed
	_title.text = "Objective" if is_objective else "Encounter"
	_title.remove_theme_color_override("font_color")
	if is_objective:
		_title.add_theme_color_override("font_color", Color("#C8A96E"))
	_subtitle.text = str(pending.get("type", "")).capitalize() if revealed else "Unknown"
	_body.text = "The party stands before the situation. Commit to engage?" if revealed else "The party senses something ahead. Enter to discover what awaits."
	_detail.text = _detail_text(pending)
	_detail.visible = not _detail.text.is_empty()
	_populate_choices(pending)
	_buttons.set_primary_visible(_choice_actions.is_empty())
	_buttons.set_secondary_visible(not _pass_action.is_empty())

## The same card for a finished Realm: its name and two equal choices, neither chosen at the start.
func _present_replay(payload: Dictionary) -> void:
	_replay = true
	var realm_id := str(payload.get("replay_realm_id", ""))
	_enter_action = { "type": "flow.select_realm", "realm_id": realm_id, "replay_mode": "harder" }
	_pass_action = { "type": "flow.select_realm", "realm_id": realm_id, "replay_mode": "as_it_was" }
	_choice_actions.clear()
	_title.text = str(payload.get("realm_name", ""))
	_title.remove_theme_color_override("font_color")
	for hidden in [_subtitle, _body, _detail, _choice_column]:
		hidden.visible = false
	_buttons.setup(REPLAY_HARDER_TITLE, REPLAY_AS_IT_WAS_TITLE, ["enter", "pass"])
	_buttons.set_subtitles(REPLAY_HARDER_SUBTITLE, REPLAY_AS_IT_WAS_SUBTITLE)
	_buttons.primary_button().theme_type_variation = &"RealmModalSecondaryButton"
	_buttons.presentation = REPLAY_BUTTON_SIZES
	_apply_layout(payload)
	# The card itself holds the focus at the start, so no choice looks chosen. Tab goes to the choices.
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _input(event: InputEvent) -> void:
	if _replay and is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		dismiss_requested.emit()

func _gui_input(event: InputEvent) -> void:
	# The card stops its own presses, so a press that arrives here was outside it.
	if _replay and event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		dismiss_requested.emit()

func handle_go_back() -> void:
	if _replay:
		dismiss_requested.emit()

func _populate_choices(pending: Dictionary) -> void:
	var choices_v: Variant = pending.get("choices", [])
	var choices: Array = choices_v if choices_v is Array else []
	var buttons: Array = [_choice_0, _choice_1]
	var situation_id := str(pending.get("situation_id", ""))
	for i in range(buttons.size()):
		var button := buttons[i] as Button
		if i >= choices.size():
			button.visible = false
			continue
		var choice: Dictionary = choices[i] if choices[i] is Dictionary else {}
		var choice_id := str(choice.get("id", ""))
		if choice_id.is_empty():
			button.visible = false
			continue
		button.text = str(choice.get("label", choice_id.capitalize()))
		button.visible = true
		_choice_actions.append({
			"type": "stage.resolve_situation_choice",
			"situation_id": situation_id,
			"choice_id": choice_id,
		})
	_choice_column.visible = not _choice_actions.is_empty()

func _detail_text(pending: Dictionary) -> String:
	var lines: Array[String] = []
	var clues_v: Variant = pending.get("intel_clues", [])
	if clues_v is Array and not (clues_v as Array).is_empty():
		lines.append(str((clues_v as Array)[0]))
	var enemy_est := str(pending.get("enemy_estimate", ""))
	if not enemy_est.is_empty():
		lines.append(enemy_est)
	return "\n".join(lines)

func _on_button_chosen(id: String) -> void:
	_emit_exiting_action(_enter_action if id == "enter" else _pass_action)

func _on_choice_pressed(index: int) -> void:
	if index < 0 or index >= _choice_actions.size():
		return
	_emit_exiting_action(_choice_actions[index])

func _emit_exiting_action(action: Dictionary) -> void:
	if action.is_empty():
		return
	dismiss_requested.emit()
	action_requested.emit(action)

func _apply_layout(payload: Dictionary) -> void:
	var layout_v: Variant = payload.get("layout", {})
	var layout: Dictionary = layout_v if layout_v is Dictionary else {}
	_buttons.apply_layout(layout)
	if _safe_frame != null and _safe_frame.has_method("set_layout"):
		_safe_frame.call("set_layout", layout)
