class_name PickupSwapBar
extends Control

## The one line of the swap, top centre of the frame like the played mockup's `#line` (V2-ITEM-001b U8, D-87 f): the prompt while a swap is
## picked, or a short line (the twin refusal) that returns to the prompt after its hold time. The line text and hold come from the caller.
## The line takes no mouse and sends no action. The confirm bar (`ConfirmBar`, step 6) shows in `swap_preview` only, right of the Travel pack strip
## on the strip's bottom edge like the played mockup's `#swapbar`; its two buttons send the snapshot's own `cta.confirm` and `back`.

## Taps on the buttons: the snapshot's action, never built here.
signal choice_requested(action: Dictionary)

## The `ui/AGENTS.md` 16 unit safe zone, the same top margin the round label uses.
const TOP_MARGIN := 16.0
## Gap between the strip and the confirm bar (mockup: strip right edge 810, bar left 826).
const STRIP_GAP := 16.0

@onready var _pill: PanelContainer = %LinePill
@onready var _text: Label = %LineText
@onready var _confirm_bar: PanelContainer = %ConfirmBar
@onready var _confirm: ItemActionButton = %ConfirmButton
@onready var _keep: ItemActionButton = %KeepButton

var _prompt := ""
var _line := ""
var _left := 0.0
var _confirm_action: Dictionary = {}
var _keep_action: Dictionary = {}
var _strip_rect := Rect2()


func _ready() -> void:
	set_process(false)
	_confirm.setup({ "label": PickupUiText.line("btn.swap_confirm") })
	_keep.setup({ "label": PickupUiText.line("btn.keep"), "variation": &"ItemButtonOutline" })
	_confirm.pressed.connect(func() -> void: _send(_confirm_action))
	_keep.pressed.connect(func() -> void: _send(_keep_action))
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
	_keep.visible = not _keep_action.is_empty()
	_confirm_bar.visible = not _confirm_action.is_empty()
	if "accessibility_name" in _confirm:
		_confirm.set("accessibility_name", PickupUiText.swap_confirm_label(give, take) if _confirm_bar.visible else "")
	_place()


## `strip_rect`: the Travel pack strip in global coordinates. The bar stands on the strip's bottom edge, `STRIP_GAP` to its right.
func place_confirm(strip_rect: Rect2) -> void:
	_strip_rect = strip_rect
	_place()


func confirm_bar() -> PanelContainer:
	return _confirm_bar


func confirm_button() -> ItemActionButton:
	return _confirm


func keep_button() -> ItemActionButton:
	return _keep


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


func _place() -> void:
	if not is_node_ready():
		return
	_confirm_bar.reset_size()
	_confirm_bar.global_position = Vector2(_strip_rect.end.x + STRIP_GAP, _strip_rect.end.y - _confirm_bar.size.y)
