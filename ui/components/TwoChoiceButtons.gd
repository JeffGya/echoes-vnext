# res://ui/components/TwoChoiceButtons.gd
# Two buttons in a fixed row: the secondary on the left, the primary on the right. Free of any game logic.
class_name TwoChoiceButtons
extends HBoxContainer

signal chosen(id: String)

## Seconds after arm() in which presses are ignored. 0.0 = no guard.
@export var guard_seconds: float = 0.0
## Which button takes focus in focus_default(): "primary" or "secondary".
@export var default_focus: StringName = &"primary"
## Size overrides in the ShareSize key style: <token>_share, <token>_floor_px, <token>_cap_px.
## Tokens: height, primary_width, secondary_width. Defaults keep the modal's 56 / 140 / 120 at every size.
var presentation: Dictionary = {}
## Tests set this to a callable that returns milliseconds; empty = real time.
var clock: Callable = Callable()

var _primary_id := "primary"
var _secondary_id := "secondary"
var _armed_msec := -1

@onready var _primary: Button = %PrimaryButton
@onready var _secondary: Button = %SecondaryButton


func _ready() -> void:
	_primary.pressed.connect(_on_pressed.bind(true))
	_secondary.pressed.connect(_on_pressed.bind(false))


## `ids` is [primary_id, secondary_id]; `chosen` carries the id of the pressed button.
func setup(primary_text: String, secondary_text: String, ids: Array = ["primary", "secondary"]) -> void:
	_primary.text = primary_text
	_secondary.text = secondary_text
	if ids.size() >= 2:
		_primary_id = str(ids[0])
		_secondary_id = str(ids[1])


func set_enabled(enabled: bool) -> void:
	_primary.disabled = not enabled
	_secondary.disabled = not enabled


func set_primary_visible(value: bool) -> void:
	_primary.visible = value


func set_secondary_visible(value: bool) -> void:
	_secondary.visible = value


## Starts the input guard. Call it when the buttons appear.
func arm() -> void:
	_armed_msec = _now()


func guard_active() -> bool:
	return guard_seconds > 0.0 and _armed_msec >= 0 and float(_now() - _armed_msec) < guard_seconds * 1000.0


## Takes focus on the default button when it is visible and enabled.
func focus_default() -> void:
	var target := _secondary if default_focus == &"secondary" else _primary
	if target.is_visible_in_tree() and not target.disabled:
		target.grab_focus()


func primary_button() -> Button:
	return _primary


func secondary_button() -> Button:
	return _secondary


## `layout` is the shell layout dictionary; only logical_size is read.
func apply_layout(layout: Dictionary) -> void:
	var size_v: Variant = layout.get("logical_size", Vector2.ZERO)
	var height: float = (size_v as Vector2).y if size_v is Vector2 else 0.0
	if height <= 0.0:
		return
	var button_height := maxf(48.0, ShareSize.px(presentation, "height", height, 0.0778, 56.0, 56.0))
	var primary_width := maxf(48.0, ShareSize.px(presentation, "primary_width", height, 0.1944, 140.0, 140.0))
	var secondary_width := maxf(48.0, ShareSize.px(presentation, "secondary_width", height, 0.1667, 120.0, 120.0))
	_primary.custom_minimum_size = Vector2(primary_width, button_height)
	_secondary.custom_minimum_size = Vector2(secondary_width, button_height)


func _now() -> int:
	return int(clock.call()) if clock.is_valid() else Time.get_ticks_msec()


func _on_pressed(is_primary: bool) -> void:
	if guard_active():
		return
	chosen.emit(_primary_id if is_primary else _secondary_id)
