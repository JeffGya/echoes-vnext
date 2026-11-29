class_name PickupSwapBar
extends Control

## The one line of the swap, top centre of the frame like the played mockup's `#line` (V2-ITEM-001b U8, D-87 f): the prompt while a swap is
## picked, or a short line (the twin refusal) that returns to the prompt after its hold time. The line text and hold come from the caller.
## The line takes no mouse and sends no action. The confirm bar (`ConfirmBar`, step 6) shows in `swap_preview` only, right of the Travel pack strip
## on the strip's bottom edge like the played mockup's `#swapbar`; its two buttons send the snapshot's own `cta.confirm` and `back`.
## The leave prompt (`LeaveBar`, U9 step 4) is a second instance of the same bar in the same place, over a full-rect shield. A tap on the shield (press and release, no drag) means Stay.

## Taps on the buttons: the snapshot's action, never built here.
signal choice_requested(action: Dictionary)

## The answer to the leave prompt: `stay` is true for Stay and for a tap anywhere else, false for Leave. The host decides what follows.
signal leave_answered(stay: bool)

## The `ui/AGENTS.md` 16 unit safe zone, the same top margin the round label uses.
const TOP_MARGIN := 16.0
## Gap between the strip and the confirm bar (mockup: strip right edge 810, bar left 826).
const STRIP_GAP := 16.0

@onready var _pill: PanelContainer = %LinePill
@onready var _text: Label = %LineText
@onready var _confirm_bar: PickupChoiceBar = %ConfirmBar
@onready var _leave_bar: PickupChoiceBar = %LeaveBar
@onready var _shield: Control = %LeaveShield

var _prompt := ""
var _line := ""
var _left := 0.0
var _confirm_action: Dictionary = {}
var _keep_action: Dictionary = {}
var _strip_rect := Rect2()
## The one pointer that owns the shield gesture ("mouse" or "touchN"), where it went down, and whether it moved past the tap slop or a second finger came.
var _shield_owner := ""
var _shield_from := Vector2.ZERO
var _shield_moved := false
## After a tap answered Stay the shield stays up to the end of the frame: the emulated twin of the release (project.godot emulates touch from mouse and mouse from touch) must not reach the board.
var _shield_held := false


func _ready() -> void:
	set_process(false)
	_confirm_bar.setup({ "primary_text": PickupUiText.line("btn.swap_confirm"), "secondary_text": PickupUiText.line("btn.keep") })
	_confirm_bar.primary_pressed.connect(func() -> void: _send(_confirm_action))
	_confirm_bar.secondary_pressed.connect(func() -> void: _send(_keep_action))
	_leave_bar.setup({ "line_text": PickupUiText.line("leave.prompt"), "primary_text": PickupUiText.line("btn.stay"),
		"secondary_text": PickupUiText.line("btn.leave"), "primary_last": true })
	_leave_bar.primary_pressed.connect(func() -> void: leave_answered.emit(true))
	_leave_bar.secondary_pressed.connect(func() -> void: leave_answered.emit(false))
	_shield.gui_input.connect(_on_shield_input)
	_refresh()
	_place()


## The standing prompt. An empty prompt that ends a prompt (the swap pick is over) takes its line with it; a line shown with no prompt (the done line after
## a swap) outlives the snapshots that arrive while it holds.
func set_prompt(text: String) -> void:
	var ended := text.is_empty() and not _prompt.is_empty()
	_prompt = text
	if ended:
		hide_line()
		return
	_refresh()


## Removes the line now (the prompt stays).
func hide_line() -> void:
	_line = ""
	set_process(false)
	_refresh()


## Shows `text` over the prompt for `hold` seconds. A `hold` of 0 or less keeps it until the prompt is set empty.
func show_line(text: String, hold: float) -> void:
	_line = text
	_left = hold
	set_process(hold > 0.0 and not text.is_empty())
	_refresh()


## Distance from the top edge of the frame: the safe zone plus the top inset of the layout.
func set_top_inset(inset: float) -> void:
	_pill.offset_top = TOP_MARGIN + inset
	_pill.offset_bottom = _pill.offset_top


## Shows the confirm bar for `swap_preview` (`shown`), with the snapshot's `cta.confirm` and `back` actions, or hides it. `give` is the name of the item
## that is dropped, `take` the name of the find that comes in: both go in the screen reader name of the confirm button.
func set_confirm(shown: bool, actions: Dictionary, give: String, take: String) -> void:
	var confirm_v: Variant = actions.get("cta.confirm", {})
	var keep_v: Variant = actions.get("back", {})
	_confirm_action = confirm_v if shown and confirm_v is Dictionary else {}
	_keep_action = keep_v if shown and keep_v is Dictionary else {}
	_confirm_bar.secondary_button().visible = not _keep_action.is_empty()
	_confirm_bar.visible = not _confirm_action.is_empty()
	_confirm_bar.set_primary_name(PickupUiText.swap_confirm_label(give, take) if _confirm_bar.visible else "")
	_place()


## `strip_rect`: the Travel pack strip in global coordinates. The bar stands on the strip's bottom edge, `STRIP_GAP` to its right.
func place_confirm(strip_rect: Rect2) -> void:
	_strip_rect = strip_rect
	_place()


## Shows the leave prompt with its shield, or hides both.
func set_leave(shown: bool) -> void:
	_leave_bar.visible = shown
	_shield.visible = shown or _shield_held
	if shown:
		_shield_owner = ""
	_place()


func is_leave_shown() -> bool:
	return _leave_bar.visible


func leave_bar() -> PickupChoiceBar:
	return _leave_bar


func shield() -> Control:
	return _shield


func confirm_bar() -> PickupChoiceBar:
	return _confirm_bar


func confirm_button() -> ItemActionButton:
	return _confirm_bar.primary_button()


func keep_button() -> ItemActionButton:
	return _confirm_bar.secondary_button()


func shown_text() -> String:
	return _text.text if _pill.visible else ""


func pill() -> PanelContainer:
	return _pill


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_line = ""
		set_process(false)
		_refresh()


func _refresh() -> void:
	_text.text = _line if not _line.is_empty() else _prompt
	_pill.visible = not _text.text.is_empty()


func _send(action: Dictionary) -> void:
	if not action.is_empty():
		choice_requested.emit(action)


## Every pointer event stops here. The first press owns the gesture and its emulated twin is ignored (as in `BoardPointerTracker`); the release of the owner answers Stay, unless the pointer moved past
## `BoardPointerTracker.DRAG_THRESHOLD` or a second finger came (a drag or a pinch).
func _on_shield_input(event: InputEvent) -> void:
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	accept_event()
	var source := _pointer_source(event)
	if source.is_empty():
		return
	var at: Vector2 = event.get("position")
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if source == _shield_owner and _shield_from.distance_to(at) >= BoardPointerTracker.DRAG_THRESHOLD:
			_shield_moved = true
	elif bool(event.get("pressed")):
		if _shield_owner.is_empty():
			_shield_owner = source
			_shield_from = at
			_shield_moved = false
		elif event is InputEventScreenTouch and source != _shield_owner and not (source == BoardPointerTracker.touch_pointer(0) and _shield_owner == BoardPointerTracker.MOUSE_POINTER):
			_shield_moved = true
	elif source == _shield_owner:
		_shield_owner = ""
		_shield_held = true
		if not get_tree().process_frame.is_connected(_release_shield):
			get_tree().process_frame.connect(_release_shield, CONNECT_ONE_SHOT)
		if not _shield_moved:
			leave_answered.emit(true)


## "" for a pointer event that is no part of a left-button or touch gesture.
static func _pointer_source(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return BoardPointerTracker.MOUSE_POINTER if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT else ""
	if event is InputEventMouseMotion:
		return BoardPointerTracker.MOUSE_POINTER if ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 else ""
	if event is InputEventScreenTouch:
		return BoardPointerTracker.touch_pointer((event as InputEventScreenTouch).index)
	if event is InputEventScreenDrag:
		return BoardPointerTracker.touch_pointer((event as InputEventScreenDrag).index)
	return ""


func _release_shield() -> void:
	_shield_held = false
	_shield.visible = _leave_bar.visible


## One rule for both bars: they stand on the strip's bottom edge, `STRIP_GAP` to its right. Never both at once.
func _place() -> void:
	if not is_node_ready():
		return
	for bar: PickupChoiceBar in [_confirm_bar, _leave_bar]:
		bar.reset_size()
		bar.global_position = Vector2(_strip_rect.end.x + STRIP_GAP, _strip_rect.end.y - bar.size.y)
