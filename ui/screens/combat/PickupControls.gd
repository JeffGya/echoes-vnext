class_name PickupControls
extends MarginContainer

## Skip and Continue of the pickup event: two text buttons in ONE slot, bottom right, on the Travel pack strip's bottom line (V2-ITEM-001b U9, D-93).
## The controls never build an action: a press sends the snapshot's own `overlay.skip` (intro) or `cta.continue` (idle).
## Opacity comes from the planner frame (`set_opacity`); Continue ignores presses for `cont_arm_len` seconds after the flip to idle (`advance`).

signal control_requested(action: Dictionary)

## Distance from the right edge of the frame, before the safe inset.
const MARGIN_RIGHT := 24.0

@onready var _skip: Button = %SkipButton
@onready var _continue: Button = %ContinueButton

var _phase := ""
var _skip_action: Dictionary = {}
var _continue_action: Dictionary = {}
var _skip_o := 0.0
var _cont_o := 0.0
var _arm_left := 0.0
var _held := false
var _bar_top := NAN
var _right_inset := 0.0


func _ready() -> void:
	set_process(false)
	_skip.text = PickupUiText.line("btn.skip")
	_continue.text = PickupUiText.line("btn.continue")
	_skip.pressed.connect(_on_skip_pressed)
	_continue.pressed.connect(_on_continue_pressed)
	_refresh()


## `look`: the planner's `buttons_look`, or {} when no intro can be drawn: Skip then shows at once, so the event cannot dead-end, and Continue has no guard.
## In a timed intro the opacity stays 0 until `set_opacity`.
func apply_snapshot(snapshot: Dictionary, look: Dictionary) -> void:
	var data := _dict(snapshot.get("data"))
	var actions := _dict(snapshot.get("actions"))
	var before := _phase
	_phase = str(data.get("phase", ""))
	_skip_action = _dict(actions.get("overlay.skip"))
	_continue_action = _dict(actions.get("cta.continue"))
	# The guard starts at the flip from the intro (or at the first snapshot of a reload), not when a swap ends.
	if _phase == "idle" and not _continue_action.is_empty() and (before.is_empty() or before == "intro"):
		_arm_left = float(look.get("cont_arm_len", 0.0))
		set_process(_arm_left > 0.0)
	var timed_intro := _phase == "intro" and not look.is_empty()
	_skip_o = 1.0 if _phase == "intro" and not timed_intro else 0.0
	_cont_o = 1.0 if _phase == "idle" else 0.0
	_refresh()


## The opacity of the planner frame (`skip_o`, `cont_o`). Read only in the intro.
func set_opacity(skip_o: float, cont_o: float) -> void:
	if _phase != "intro":
		return
	_skip_o = skip_o
	_cont_o = cont_o
	_refresh()


## Moves the Continue guard on. Public so tests drive time without frames.
func advance(delta: float) -> void:
	_arm_left = maxf(_arm_left - delta, 0.0)
	set_process(_arm_left > 0.0)


func _process(delta: float) -> void:
	advance(delta)


func clear() -> void:
	_phase = ""
	_skip_action = {}
	_continue_action = {}
	_skip_o = 0.0
	_cont_o = 0.0
	_arm_left = 0.0
	set_process(false)
	_refresh()


## `bar_top_global`: the top edge of the EchoBar. The bottom edge of the controls is the strip's (`PickupPackStrip.bottom_edge`).
func place(bar_top_global: float) -> void:
	_bar_top = bar_top_global
	_place()


## The right safe inset of the layout, in logical units.
func set_right_inset(inset: float) -> void:
	_right_inset = inset
	_place()


## True hides Continue while the leave prompt asks; the controls keep following the snapshot underneath.
func hold_continue(held: bool) -> void:
	_held = held
	_refresh()


func is_shown() -> bool:
	return _skip.visible or _continue.visible


func skip_button() -> Button:
	return _skip


func continue_button() -> Button:
	return _continue


## True when the Continue button took the focus.
func focus_continue() -> bool:
	if not _continue.visible:
		return false
	_continue.grab_focus()
	return true


static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


func _on_skip_pressed() -> void:
	if _skip.visible and not _skip_action.is_empty():
		control_requested.emit(_skip_action)


func _on_continue_pressed() -> void:
	if _phase == "idle" and not _continue_action.is_empty() and _arm_left <= 0.0:
		control_requested.emit(_continue_action)


func _refresh() -> void:
	if not is_node_ready():
		return
	_skip.visible = _phase == "intro" and not _skip_action.is_empty() and _skip_o > 0.0
	_continue.visible = not _held and ((_phase == "idle" and not _continue_action.is_empty()) or (_phase == "intro" and _cont_o > 0.0))
	_skip.modulate.a = _skip_o
	_continue.modulate.a = _cont_o
	# Before the flip to idle Continue only fades in: it takes no press and must not swallow a tap on the board.
	_continue.mouse_filter = Control.MOUSE_FILTER_STOP if not _continue_action.is_empty() else Control.MOUSE_FILTER_IGNORE
	_place()


func _place() -> void:
	var host := get_parent() as Control
	if not is_node_ready() or host == null:
		return
	var host_bottom := host.get_global_rect().end.y
	var bar_top := _bar_top if not is_nan(_bar_top) else host_bottom - PickupPackStrip.FALLBACK_BAR_HEIGHT
	var size_v := get_combined_minimum_size()
	offset_right = -(MARGIN_RIGHT + _right_inset)
	offset_left = offset_right - size_v.x
	offset_bottom = PickupPackStrip.bottom_edge(bar_top) - host_bottom
	offset_top = offset_bottom - size_v.y
