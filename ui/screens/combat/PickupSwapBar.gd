class_name PickupSwapBar
extends Control

## The one line of the swap, top centre of the frame like the played mockup's `#line` (V2-ITEM-001b U8, D-87 f): the prompt while a swap is
## picked, or a short line (the twin refusal) that returns to the prompt after its hold time. The line text and hold come from the caller.
## It takes no mouse and sends no action. The confirm bar of U8 step 6 is a sibling node of `LinePill` in this scene.

## The `ui/AGENTS.md` 16 unit safe zone, the same top margin the round label uses.
const TOP_MARGIN := 16.0

@onready var _pill: PanelContainer = %LinePill
@onready var _text: Label = %LineText

var _prompt := ""
var _line := ""
var _left := 0.0


func _ready() -> void:
	set_process(false)
	_refresh()


## The standing prompt. An empty prompt ends the swap pick: the line goes too.
func set_prompt(text: String) -> void:
	_prompt = text
	if text.is_empty():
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
