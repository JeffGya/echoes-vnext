class_name ThreadZoom
extends Node

# The Sanctum <-> Weave zoom (D-28, D-51). Presentation only. SanctumShell owns it and feeds it the overlays.
# Flow: request() -> DELAY (the tap sway) -> route_requested (the shell sends the action) -> WAIT_SWAP
# (the shell calls arm() with the new overlay) -> WAIT_LAYOUT (one step, so the new screen has its layout) -> ZOOM -> done.
# The route always happens; the zoom is decoration and every failure ends it at once.
# One rope (D-53). The Sanctum overlay is below and the Weave overlay above; the Weave alpha is w (0 Sanctum, 1 Weave). Only the
# Sanctum string is seen: it grows about its pin, and the pin moves to the Weave pin. The rope x never changes (both screens keep
# the rope centre at the Weave lane centre). The Sanctum string shows every loose ball during the zoom, so its nodes equal the Weave
# string and nothing pops at the end. The Weave string stays transparent until the end, then shows in the same frame.
# Cards (D-54): the Sanctum cards fade out over the first share of the eased progress, the Weave card fades in over the last share
# (the shares do not overlap, so the two never show together), and the Ase card slides out of the top over the whole zoom.
# Bead art has z_index 1 to 6, so the Sanctum string is raised to z 100 to stay above the Weave beads.

signal route_requested(action: Dictionary)
signal finished

enum Dir { IN = 1, BACK = -1 }
enum State { IDLE, DELAY, WAIT_SWAP, WAIT_LAYOUT, ZOOM }

const _TUNING := preload("res://assets/ui/thread/thread_rope_tuning.tres")
const _RAISED_Z := 100

## The analyzer folds `CONST.property` reads at compile time, so a value changed at run time (the debug command, a test) is read through this variable.
var _tuning: ThreadRopeTuning = _TUNING

@export var shield: Control

var _state := State.IDLE
var _dir := Dir.IN
var _action := {}
var _left := 0.0
var _t := 0.0
var _zoom_on := true
var _out: Control
var _in: Control
var _sanctum: Control
var _weave: Control
var _s: ThreadString
var _w: ThreadString
var _s_base := {}
var _w_base := {}
var _bead_s := 1
var _bead_w := 1
var _pin_s := Vector2.ZERO
var _scroll: ScrollContainer
var _scroll_start := 0
var _captured := false
var _w_now := 0.0
var _held := {}
var _fade_cards: Array[Control] = []
var _fade_base: Array[float] = []
var _slide_card: Control
var _slide_base := 0.0
var _slide_dist := 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	advance(delta)


func is_busy() -> bool:
	return _state != State.IDLE


func is_awaiting_swap() -> bool:
	return _state == State.WAIT_SWAP


## True from arm() until the zoom ends. A snapshot that arrives now is held (hold_snapshot).
func is_zooming() -> bool:
	return _state == State.WAIT_LAYOUT or _state == State.ZOOM


func direction() -> int:
	return _dir


## 0 is the Sanctum end, 1 the Weave end.
func weave_share() -> float:
	return _w_now


## Starts the zoom for a tap (IN, from the Sanctum overlay) or a Back (BACK, from the Weave overlay).
## Refused (false) while busy. The shell sends `action` through route_requested.
func request(action: Dictionary, dir: int, outgoing: Control) -> bool:
	if _state != State.IDLE or outgoing == null:
		return false
	_dir = dir as Dir
	_action = action.duplicate(true)
	_out = outgoing
	_in = null
	_held = {}
	_captured = false
	_zoom_on = not StopMarkMotion.reduced
	var out_string := _string_of(outgoing)
	if out_string != null:
		out_string.interactive = false
	if dir == Dir.BACK:
		_scroll = _scroll_of(outgoing)
		_scroll_start = _scroll.scroll_vertical if _scroll != null else 0
		if out_string != null:
			out_string.set_selected(null, ThreadSlotItem.MARK_NONE, "")
	if shield != null:
		shield.visible = true
	_w_now = 0.0 if dir == Dir.IN else 1.0
	if dir == Dir.IN:
		_state = State.DELAY
		_left = _tuning.reduced_nudge_seconds if StopMarkMotion.reduced else _tuning.zoom_delay_seconds
		set_process(true)
	else:
		_route()
	return true


## One presentation step. _process feeds it; tests feed fixed deltas.
func advance(delta: float) -> void:
	match _state:
		State.DELAY:
			_left -= delta
			if _left <= 0.0:
				_route()
		State.WAIT_SWAP:
			_left -= delta
			if _left <= 0.0:
				_cancel()
		State.WAIT_LAYOUT:
			_capture()
			_state = State.ZOOM
			_t = 0.0
			_apply(_weave_at(0.0))
		State.ZOOM:
			_t += delta
			var duration := maxf(_tuning.zoom_seconds, 0.001)
			if _t >= duration:
				_end()
			else:
				_apply(_weave_at(_tuning.zoom_ease(_t / duration)))


## The shell gives the overlay for the new snapshot. False: the zoom is over (the old overlay is gone) and the shell goes on as for a plain swap.
func arm(incoming: Control) -> bool:
	if _state != State.WAIT_SWAP:
		return false
	_in = incoming
	_sanctum = _out if _dir == Dir.IN else incoming
	_weave = incoming if _dir == Dir.IN else _out
	_s = _string_of(_sanctum)
	_w = _string_of(_weave)
	if _s == null or _w == null:
		push_error("ThreadZoom: an overlay has no Thread string; no zoom")
		_drop(_out)
		_finish()
		return false
	if _dir == Dir.IN:
		_weave.modulate.a = 0.0
	else:
		(_in.get_parent() as Node).move_child(_in, 0)
	_state = State.WAIT_LAYOUT
	return true


## The screen the shell shows for a snapshot that came during the zoom; the latest wins.
func hold_snapshot(snap_type: String, snap: Dictionary) -> void:
	_held = { "type": snap_type, "snap": snap }


func take_held() -> Dictionary:
	var held := _held
	_held = {}
	return held


## Layout change, hide or any other interruption: jump to the end state and restore every value. A pending route is sent now.
func finish_now() -> void:
	match _state:
		State.DELAY:
			_zoom_on = false
			_route()
		State.WAIT_SWAP:
			_cancel()
		State.WAIT_LAYOUT, State.ZOOM:
			_end()


func _route() -> void:
	if _zoom_on and get_tree() != null and get_tree().get_first_node_in_group(ModalHost.BLOCKING_GROUP) != null:
		_zoom_on = false
	if not _zoom_on:
		var action := _action
		_restore_out_string()
		_finish()
		route_requested.emit(action)
		return
	_state = State.WAIT_SWAP
	_left = _tuning.zoom_swap_timeout_seconds
	set_process(true)
	route_requested.emit(_action)


func _cancel() -> void:
	_restore_out_string()
	_finish()


func _finish() -> void:
	_state = State.IDLE
	_out = null
	_in = null
	set_process(false)
	if shield != null:
		shield.visible = false
	finished.emit()


func _restore_out_string() -> void:
	var s := _string_of(_out)
	if s != null:
		s.interactive = true


func _capture() -> void:
	_s_base = _base_of(_s)  # before show_all_loose: it enlarges the string, and the Sanctum must get its own size back
	var pose := _s.take_pose()
	_s.show_all_loose(true)
	_s.adopt_pose(pose)
	_bead_s = _s.bead_size()
	_bead_w = _w.bead_size()
	_w_base = _base_of(_w)
	_pin_s = _s.pin_global()
	_s.interactive = false
	_w.interactive = false
	_s.z_index = _RAISED_Z
	if _dir == Dir.BACK:
		_s.adopt_pose(_w.take_pose())
	_w.modulate.a = 0.0
	_fade_cards = []
	_slide_card = null
	if _sanctum.has_method("zoom_fade_cards"):
		_fade_cards = _sanctum.call("zoom_fade_cards")
	_fade_base = []
	for card in _fade_cards:
		_fade_base.append(card.modulate.a)
	if _sanctum.has_method("zoom_slide_card"):
		_slide_card = _sanctum.call("zoom_slide_card") as Control
	if _slide_card != null:
		_slide_base = _slide_card.position.y
		_slide_dist = _slide_card.get_global_rect().end.y
	_captured = true


## e is the eased progress 0..1 of the zoom; w is the Weave share it means in this direction.
func _weave_at(e: float) -> float:
	return e if _dir == Dir.IN else 1.0 - e


## w: 0 Sanctum, 1 Weave. The Weave overlay alpha follows w; the page scroll too on Back.
func _apply(w: float) -> void:
	_w_now = w
	if _scroll != null and _dir == Dir.BACK:
		_scroll.scroll_vertical = roundi(float(_scroll_start) * w)
		_scroll.propagate_notification(Container.NOTIFICATION_SORT_CHILDREN)
	_weave.modulate.a = _tuning.zoom_weave_alpha(w)
	var sanctum_alpha := _tuning.zoom_sanctum_alpha(w)
	for i in _fade_cards.size():
		if is_instance_valid(_fade_cards[i]):
			_fade_cards[i].modulate.a = _fade_base[i] * sanctum_alpha
	if _slide_card != null and is_instance_valid(_slide_card):
		_slide_card.position.y = _slide_base - w * _slide_dist
	var bead := lerpf(float(_bead_s), float(_bead_w), w)
	var target := _pin_s.lerp(_natural_pin(_w, _w_base), w)
	_place(_s, bead / float(_bead_s), target)
	_s.set_reveal(clampf(w / maxf(_tuning.zoom_reveal_share, 0.001), 0.0, 1.0))


func _end() -> void:
	if _captured:
		var end_w := 1.0 if _dir == Dir.IN else 0.0
		_apply(end_w)
		if _dir == Dir.IN:
			_w.adopt_pose(_s.take_pose())
		if _dir == Dir.BACK:  # on IN the Sanctum overlay is dropped below
			var pose := _s.take_pose()
			_s.show_all_loose(false)
			_s.adopt_pose(pose)
		_unplace(_s, _s_base)
		_unplace(_w, _w_base)
		_s.z_index = 0
		_s.interactive = true
		_w.interactive = true
		_w.modulate.a = 1.0
		_restore_cards()
	if _weave != null:
		_weave.modulate.a = 1.0
	_w_now = 1.0 if _dir == Dir.IN else 0.0
	_drop(_out)
	_captured = false
	_finish()


func _restore_cards() -> void:
	for i in _fade_cards.size():
		if is_instance_valid(_fade_cards[i]):
			_fade_cards[i].modulate.a = _fade_base[i]
	if _slide_card != null and is_instance_valid(_slide_card):
		_slide_card.position.y = _slide_base
		var box := _slide_card.get_parent() as Container
		if box != null:
			box.queue_sort()
	_fade_cards = []
	_fade_base = []
	_slide_card = null


func _drop(node: Control) -> void:
	if node == null or not is_instance_valid(node):
		return
	var parent := node.get_parent()
	if parent != null:
		parent.remove_child(node)
	node.queue_free()


## Position (as offsets) and scale about the pin, so the pin lands on `target` in canvas space.
func _place(ts: ThreadString, factor: float, target: Vector2) -> void:
	ts.pivot_offset = ts.pin_local()
	ts.scale = Vector2.ONE * factor
	var d := target - ts.pin_global()
	ts.offset_left += d.x
	ts.offset_right += d.x
	ts.offset_top += d.y
	ts.offset_bottom += d.y


func _unplace(ts: ThreadString, base: Dictionary) -> void:
	ts.scale = Vector2.ONE
	ts.pivot_offset = base["pivot"]
	ts.offset_left = base["left"]
	ts.offset_right = base["right"]
	ts.offset_top = base["top"]
	ts.offset_bottom = base["bottom"]


func _natural_pin(ts: ThreadString, base: Dictionary) -> Vector2:
	return ts.pin_global() - Vector2(ts.offset_left - float(base["left"]), ts.offset_top - float(base["top"]))


func _base_of(ts: ThreadString) -> Dictionary:
	return { "left": ts.offset_left, "right": ts.offset_right, "top": ts.offset_top, "bottom": ts.offset_bottom, "pivot": ts.pivot_offset }


func _string_of(overlay: Control) -> ThreadString:
	if overlay == null or not is_instance_valid(overlay) or not overlay.has_method("thread_string"):
		return null
	return overlay.call("thread_string") as ThreadString


func _scroll_of(overlay: Control) -> ScrollContainer:
	if overlay == null or not overlay.has_method("thread_scroll"):
		return null
	return overlay.call("thread_scroll") as ScrollContainer
