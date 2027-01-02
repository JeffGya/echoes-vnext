# res://ui/components/RealmCardItem.gd
# UI-003: Reusable realm card for the 3-column grid on RealmSelectScreen.
# Data bind only — no colors. All styling via Godot theme.

class_name RealmCardItem
extends PanelContainer

signal card_pressed(realm_id: String)

@export var alpha_locked: float = 0.4

@onready var realm_name_label: Label  = %RealmName
@onready var virtue_label: Label      = %VirtueLabel
@onready var status_label: Label      = %StatusLabel

var _realm_id: String = ""
var _locked := false
var _finished := false

func _ready() -> void:
	gui_input.connect(_on_gui_input)
	# The outline of the keyboard focus, in the card panel's focus style. A child, so the picture area
	# does not cover it.
	var outline := Panel.new()
	outline.name = "FocusOutline"
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.visible = false
	add_child(outline)
	outline.add_theme_stylebox_override("panel", outline.get_theme_stylebox("focus", "RealmModalSecondaryButton"))
	focus_entered.connect(outline.show)
	focus_exited.connect(outline.hide)

func setup(r: Dictionary) -> void:
	_realm_id             = str(r.get("id", ""))
	realm_name_label.text = str(r.get("name", _realm_id))
	virtue_label.text     = str(r.get("virtue", "")).capitalize()
	var locked: bool      = bool(r.get("locked", false))
	_locked               = locked
	var status: String    = str(r.get("status", "not_started"))
	status_label.text     = _status_text(locked, status)
	status_label.theme_type_variation = _status_theme_key(locked, status)
	modulate.a            = alpha_locked if locked else 1.0
	# A finished Realm can also be chosen with the keyboard.
	_finished             = status == RealmModel.STATUS_COMPLETED and not locked
	focus_mode            = Control.FOCUS_ALL if _finished else Control.FOCUS_NONE

func _on_gui_input(event: InputEvent) -> void:
	if not _locked and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		card_pressed.emit(_realm_id)
	elif _finished and event.is_action_pressed("ui_accept"):
		accept_event()
		card_pressed.emit(_realm_id)

func _status_text(locked: bool, status: String) -> String:
	if locked:
		return "Locked"
	match status:
		RealmModel.STATUS_ACTIVE:    return "In progress"
		RealmModel.STATUS_COMPLETED: return "Completed"
		_:                           return "Not started"

func _status_theme_key(locked: bool, status: String) -> StringName:
	if locked:
		return &"StatusBadge.Locked"
	match status:
		RealmModel.STATUS_ACTIVE:    return &"StatusBadge.InProgress"
		RealmModel.STATUS_COMPLETED: return &"StatusBadge.Completed"
		_:                           return &"StatusBadge.NotStarted"
