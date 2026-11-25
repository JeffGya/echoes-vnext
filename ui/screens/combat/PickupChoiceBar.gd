class_name PickupChoiceBar
extends PanelContainer

## One bar of two choices in the `PickupBar` look: an optional text line over a gold primary button and an outline secondary button.
## The swap confirm bar and the leave prompt use it. The host owns the actions: the bar only says which button was pressed.

signal primary_pressed
signal secondary_pressed

@onready var _line: Label = %LineText
@onready var _buttons: HBoxContainer = %Buttons
@onready var _primary: ItemActionButton = %PrimaryButton
@onready var _secondary: ItemActionButton = %SecondaryButton


func _ready() -> void:
	_primary.pressed.connect(primary_pressed.emit)
	_secondary.pressed.connect(secondary_pressed.emit)


## Keys, all optional: `primary_text`, `secondary_text`, `line_text` (empty hides the line), `primary_height`, `primary_name` (screen reader name),
## `primary_last` (true puts the primary button after the secondary one: the leave prompt ends on its safe answer).
func setup(cfg: Dictionary) -> void:
	if cfg.has("primary_text"):
		_primary.setup({ "label": cfg["primary_text"] })
	if cfg.has("secondary_text"):
		_secondary.setup({ "label": cfg["secondary_text"], "variation": &"ItemButtonOutline" })
	if cfg.has("primary_height"):
		_primary.custom_minimum_size.y = float(cfg["primary_height"])
	if cfg.has("primary_last"):
		_buttons.move_child(_primary, -1 if bool(cfg["primary_last"]) else 0)
	if cfg.has("primary_name"):
		set_primary_name(str(cfg["primary_name"]))
	if cfg.has("line_text"):
		_line.text = str(cfg["line_text"])
		_line.visible = not _line.text.is_empty()


func set_primary_name(text: String) -> void:
	if "accessibility_name" in _primary:
		_primary.set("accessibility_name", text)


func primary_button() -> ItemActionButton:
	return _primary


func secondary_button() -> ItemActionButton:
	return _secondary


func line_label() -> Label:
	return _line
