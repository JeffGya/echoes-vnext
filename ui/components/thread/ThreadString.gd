class_name ThreadString
extends Control

# The vertical Thread string, in Sanctum mode or Weave mode (the `mode` property).
# D-53: the rope centre is the same x on both screens, at the right edge: the centre of the Weave lane.
# Sanctum reads thread_held, thread_loose, thread_reserve_cap. Weave reads thread_reserve (held), thread_loose,
# thread_reserve_cap and shows every loose ball. Shows no ids. Rows are keyed by arrived_seq.
#
# Every node position comes from ONE array of rope points, written by apply_positions().
# Index 0 is the pin, then one point per bead (held, empty, loose; the order of the rows), then the
# tassel attach point. layout_positions() is the rest pose. A RopeSim (presentation only) moves the points
# around it: shown point = rest point + (sim point - sim rest point). The sim sleeps when still and then
# this node stops processing. Hit areas read the rest pose, never the swinging rope.

signal action_requested(action: Dictionary)
## Weave mode: a held or loose bead was pressed. key is the arrived_seq.
signal bead_pressed(key: int, state: StringName)
## D-55: the moment timeline reached its end, or finish_moments() jumped to it. A deferred snapshot may wait (take_deferred_snapshot).
signal moments_finished
## D-55: the notice tag was tapped, or the strip was tapped while it showed. kind is "unravel" or "forgiven". The shell sends the seen action.
signal notice_dismissed(kind: String)

const MODE_SANCTUM := "sanctum"
const MODE_WEAVE := "weave"
const TAP_ACTION_SLOT := "nav.weaving_rite"

const _TUNING := preload("res://assets/ui/thread/thread_rope_tuning.tres")
const _ROPE_ART := preload("res://assets/ui/thread/rope.png")

## Line2D tiles its texture along the x axis. The rope art runs along y, so one copy is turned once.
static var _rope_tile: Texture2D

@export var item_scene: PackedScene

@onready var _rope: Line2D = %Rope
@onready var _beads: Control = %Beads
@onready var _tassel: Sprite2D = %Tassel
@onready var _chip: Label = %MoreChip
@onready var _pin: Panel = %Pin
@onready var _tag: Label = %NameTag
@onready var _ghost: ThreadSlotItem = %GhostItem

@export var mode: String = MODE_SANCTUM:
	set(value):
		mode = value
		set_logical_height(_logical_height)

var _window_width := 1280
var _logical_height := 720
var _keys: Array = []
var _marked_key: Variant = null
var _marker: StringName = ThreadSlotItem.MARK_NONE
var _tag_text := ""
var _bead := 0
var _rows: Dictionary = {}
var _order: Array[ThreadSlotItem] = []
var _hidden_loose := 0
var _all_loose := false
var _extra_from := -1  # rows from this index, and the tassel, fade with set_reveal; -1 = none
var _reveal := 1.0
var _snap: Dictionary = {}
var _space := INF  # Sanctum: height from the string top to the bottom inset
var _tap_action: Dictionary = {}
var _lane := 0
var _knot_y := 0.0
var _chip_dy := 0.0
var _tassel_h := 0.0
var _chip_box: StyleBoxFlat
var _sim := RopeSim.new()
var _rest := PackedVector2Array()
var _sim_seg := 0.0
var _sim_masses := PackedFloat32Array()
var _reduced := false
var _nudge_left := 0.0
var _tug_index := 0
var _tug_dx := 0.0
## The analyzer folds `_TUNING.property` reads at compile time; a value changed at run time (a test) is read through this variable.
var _tuning: ThreadRopeTuning = _TUNING
var _pressing := false  # a press began on the tassel and has not ended
var _moved := false
var _grab_off := Vector2.ZERO
var _press_pos := Vector2.ZERO
var _mo_busy := false
var _mo_phases: Array = []
var _mo_i := 0
var _mo_t := 0.0
var _mo_plan := {}
var _mo_final_sig := ""
var _mo_deferred := {}
var _mo_to := {}  # key -> rest point of the final layout; "pin" and "tassel" too
var _mo_k0 := {}  # layout keyframe before the plan
var _mo_k1 := {}  # layout keyframe before the plan, without the ball that comes undone
var _mo_cur := {}  # keyframe the rows rest at between glides
var _mo_cross: Array = []  # rows that turn from a loose picture to a ready picture
var _mo_slots: Array = []  # new empty bubbles
var _mo_arrivals: Array = []  # new balls, oldest first
var _mo_ghost_key: Variant = null
## Cards the notice tag keeps clear of (tag_min_gap). Set by the host; read when the tag is placed.
var tag_avoid: Array[Control] = []
var _notice_key := ""
var _notice_text := ""
var _notice_wait := false  # a plan plays and its tag phase has not started: the tag stays hidden
var _stash_pose := {}  # the swing before the last rope rebuild, for play_moments to carry on
## False while a zoom owns the string: it takes no press and starts no drag.
var interactive := true
## Sanctum: how far the viewport right edge lies beyond this node's parent right edge. The rope centre is placed from the viewport edge.
var right_overhang := 0.0


func _init() -> void:
	_sim.configure(_TUNING.rope_params())
	set_logical_height(_logical_height)


func _ready() -> void:
	_chip_box = (_chip.get_theme_stylebox("normal") as StyleBoxFlat).duplicate()
	_chip.add_theme_stylebox_override("normal", _chip_box)
	ThreadMaterial.apply_cotton(_rope)
	ThreadMaterial.apply_cotton(_tassel)
	_rope.texture = _rope_texture()
	set_process(false)
	_relayout()


## snap: a flow.sanctum snapshot. Rebuilds the rows, reusing a bead node when its arrived_seq is still there.
func set_snapshot(snap: Dictionary) -> void:
	if _mo_busy:
		if ThreadMomentPlan.signature(snap) == _mo_final_sig:
			_snap = snap
			_read_actions(snap)
		else:
			_mo_deferred = snap
		return
	_snap = snap
	_release_drag()
	var data_v: Variant = snap.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var held := _array_of(data.get("thread_reserve" if mode == MODE_WEAVE else "thread_held", []))
	var loose := _array_of(data.get("thread_loose", []))
	var cap := maxi(int(data.get("thread_reserve_cap", 0)), held.size())
	var wanted: Array = []
	for i in held.size():
		var entry := _dict_of(held[i])
		wanted.append({ "key": _seq_of(entry, i), "entry": entry, "state": ThreadSlotItem.STATE_HELD })
	for i in range(held.size(), cap):
		wanted.append({ "key": "empty_%d" % i, "entry": {}, "state": ThreadSlotItem.STATE_EMPTY })
	var shown := loose.size() if mode == MODE_WEAVE or _all_loose else _loose_to_show(cap, loose.size())
	for j in shown:
		var entry := _dict_of(loose[j])
		var state := ThreadSlotItem.STATE_LAST_STEP if str(entry.get("step", "loose")) == "last_step" else ThreadSlotItem.STATE_LOOSE
		wanted.append({ "key": _seq_of(entry, held.size() + j), "entry": entry, "state": state })
	_hidden_loose = loose.size() - shown
	_sync_rows(wanted)
	_read_actions(snap)
	_relayout()


func _read_actions(snap: Dictionary) -> void:
	var actions_v: Variant = snap.get("actions", {})
	var actions: Dictionary = actions_v if actions_v is Dictionary else {}
	var tap_v: Variant = actions.get(TAP_ACTION_SLOT, {})
	_tap_action = tap_v if tap_v is Dictionary else {}
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if tap_enabled() else Control.CURSOR_ARROW


func set_window(window: Vector2i) -> void:
	_window_width = window.x
	set_logical_height(window.y)


func get_window_width() -> int:
	return _window_width


## The zoom shows every loose ball on the Sanctum string, so its nodes equal the Weave string and nothing pops at the end (D-53).
## The rope is rebuilt: the caller carries the pose across (take_pose, adopt_pose).
func show_all_loose(on: bool) -> void:
	if on == _all_loose:
		return
	finish_moments()
	_all_loose = on
	_extra_from = _order.size() if on else -1
	if not _snap.is_empty():
		set_snapshot(_snap)


## The name tag text of a Thread, the same on the Weave screen and the Keeper intro (LESSONS #47). The words are in ThreadUiText.
static func name_text(entry: Dictionary) -> String:
	return ThreadUiText.tag(str(entry.get("virtue", "")), str(entry.get("quality_tier", "")))


## Marks one row (selected or inspected) and attaches the name tag to it. key null clears both.
func set_selected(key: Variant, marker: StringName, tag_text: String) -> void:
	_marked_key = key
	_marker = marker if key != null else ThreadSlotItem.MARK_NONE
	_tag_text = tag_text if key != null else ""
	_apply_marker()
	if is_node_ready():
		_relayout()


## The screen's logical height. Bead size follows it through ThreadRopeTuning.
## Works before the node is ready, so a screen can set its layout first.
func set_logical_height(height: int) -> void:
	_logical_height = height
	_bead = _TUNING.bead_size(_size_mode(), height)
	_lane = _TUNING.lane_width(_bead)
	_refit()


## Sanctum (D-48): the height from the string top to the bottom inset. Fewer loose balls are drawn when they do not fit.
func set_available_height(space: float) -> void:
	if is_equal_approx(space, _space):
		return
	_space = space
	_refit()


## The zoom fades in the balls and the tassel that the Sanctum string did not show (0 hidden, 1 shown).
func set_reveal(alpha: float) -> void:
	_reveal = alpha
	_apply_reveal()


func _apply_reveal() -> void:
	for i in _order.size():
		_order[i].modulate.a = _reveal if _extra_from >= 0 and i >= _extra_from else 1.0
	_tassel.modulate.a = _reveal if _extra_from >= 0 else 1.0


func _refit() -> void:
	if not is_node_ready():
		return
	finish_moments()
	if mode == MODE_SANCTUM and not _snap.is_empty():
		set_snapshot(_snap)
	else:
		_relayout()


## Hangs the string from top_y (in the parent's space). The rope centre lands at the Weave lane centre, counted from the viewport right edge.
func pin_to(top_y: float) -> void:
	offset_right = right_overhang - _edge_shift()
	offset_left = offset_right - float(_lane)
	offset_top = top_y
	offset_bottom = top_y + custom_minimum_size.y


## The lane both screens keep free at the right edge.
func edge_lane_width() -> int:
	return _TUNING.edge_lane_width(_logical_height)


## Sanctum: the lane is narrower than the Weave lane, so the node sits this far in from the viewport edge to keep the rope centre.
func _edge_shift() -> float:
	return float(edge_lane_width() - _lane) * 0.5


## Weave: the lane plus the room left of it for the name tag and the step-out.
func content_size() -> Vector2:
	var left := _tag_gutter() if mode == MODE_WEAVE else 0.0
	return Vector2(float(_lane) + left, custom_minimum_size.y)


## Weave: the hit rectangle of a row, in this node's space, at the REST pose. At least hit_strip_min tall and wide.
func hit_rect(key: int) -> Rect2:
	var i := _keys.find(key)
	if i < 0:
		return Rect2()
	if _rest.size() != _order.size() + 2:
		return Rect2()
	var item := _order[i]
	var kind := "weave_held" if item.state() == ThreadSlotItem.STATE_HELD or item.state() == ThreadSlotItem.STATE_EMPTY else "weave_loose"
	var h := maxf(float(_TUNING.hit_strip_min), _TUNING.pitch(kind, _bead))
	var w := maxf(float(_TUNING.hit_strip_min), float(_lane))
	var c := _rest[i + 1]
	return Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h)


func bead_size() -> int:
	return _bead


## Gap between the lane and the panel beside it: a share of the bead size, with a floor.
func gap_to_panel() -> int:
	return maxi(_TUNING.string_gap_min, roundi(_TUNING.string_gap_share * float(_bead)))


## Sanctum: how far below the card bottom the string top sits. The pin top is a radius above it, so the pin sinks pin_overlap_share of its diameter into the card.
func pin_clearance() -> int:
	return roundi(pin_radius() * (1.0 - 2.0 * _TUNING.pin_overlap_share))


func pin_radius() -> float:
	return maxf(float(_TUNING.pin_radius_min), _TUNING.pin_radius * float(_bead))


func lane_width() -> int:
	return _lane


func hidden_loose_count() -> int:
	return _hidden_loose


func row_for(arrived_seq: int) -> ThreadSlotItem:
	return _rows.get(arrived_seq) as ThreadSlotItem


## Rows in drawing order: held, empty, loose.
func rows() -> Array[ThreadSlotItem]:
	return _order


## D-51: a tap routes even when the snapshot marks the action disabled (no held Threads: the Weave screen shows empty slots).
func tap_enabled() -> bool:
	return str(_tap_action.get("type", "")) != ""


## The rope pin in canvas space. Scaling the node about the pin (pivot_offset = pin_local) does not move it.
func pin_local() -> Vector2:
	return _rest[0] if not _rest.is_empty() else Vector2.ZERO


func pin_global() -> Vector2:
	return get_global_transform() * pin_local()


## Centre of every row, in canvas space, at the shown (swinging) rope.
func bead_global_positions() -> PackedVector2Array:
	var out := PackedVector2Array()
	var pts := _rope.points
	var xf := get_global_transform()
	for i in range(1, pts.size() - 1):
		out.append(xf * pts[i])
	return out


## The swing, for another string to adopt (RopeSim.export_pose).
func take_pose() -> Dictionary:
	return _sim.export_pose()


func adopt_pose(pose: Dictionary) -> void:
	if _reduced:
		return
	_release_drag()
	_sim.import_pose(pose)
	_show_rope()
	_sync_processing()


## Resting rope points: a straight vertical hang. Same count and order as apply_positions() expects.
func layout_positions() -> PackedVector2Array:
	var states: Array = []
	for item in _order:
		states.append(item.state())
	return _layout_of(states, _hidden_loose)


## The rest pose for a list of row states (held, empty, loose) and a count of loose balls behind the +N chip.
func _layout_of(states: Array, hidden: int) -> PackedVector2Array:
	var s := float(_bead)
	var cx := float(_lane) * 0.5
	var pts := PackedVector2Array()
	pts.append(Vector2(cx, 0.0))
	var weave := mode == MODE_WEAVE
	var held_pitch: float = _TUNING.pitch("weave_held" if weave else "held", _bead)
	var loose_pitch: float = _TUNING.pitch("weave_loose" if weave else "sanctum_loose", _bead)
	var y := _TUNING.layout_top * s
	var slots := _slot_count_of(states)
	for i in slots:
		y = (_TUNING.layout_top + _TUNING.layout_first_slot) * s + i * held_pitch
		pts.append(Vector2(cx, y))
	var end_y := _TUNING.layout_top * s if slots == 0 else y + _TUNING.layout_half_bubble * s
	var loose_count := states.size() - slots
	for j in loose_count:
		y = end_y + (_TUNING.layout_loose_gap + _TUNING.layout_loose_half) * s + j * loose_pitch
		pts.append(Vector2(cx, y))
	if loose_count > 0:
		end_y = y + _TUNING.layout_loose_half * s
	var knot := end_y + _TUNING.layout_knot_gap * s
	if hidden > 0:
		knot = end_y + _TUNING.layout_chip_gap * s + _chip_height() + _TUNING.layout_knot_gap * s
	pts.append(Vector2(cx, knot + _TUNING.tassel_attach * _TUNING.tassel_scale * s))
	return pts


## Every node reads its position from pts (see the header). Wrong size: the call is refused.
func apply_positions(pts: PackedVector2Array) -> void:
	if pts.size() != _order.size() + 2:
		push_error("ThreadString.apply_positions: expected %d points, got %d" % [_order.size() + 2, pts.size()])
		return
	_rope.points = pts
	_fit_pin(pts[0].x)
	_pin.position = pts[0] - _pin.size * 0.5
	for i in _order.size():
		_order[i].position = pts[i + 1] - _order[i].size * 0.5
	_tassel.position = pts[pts.size() - 1]
	if _chip.visible and _order.size() > 0:
		_chip.position = pts[_order.size()] + Vector2(0.0, _chip_dy) - _chip.size * 0.5
	_place_ghost(pts)
	_place_tag()


## The engine rounds a Panel's drawn position to whole units, the rope line is not rounded. The pin diameter takes the parity that
## puts its left edge on a whole unit when the rope x is a whole or half unit, so the circle stays centred on the rope.
func _fit_pin(rope_x: float) -> void:
	var parity := 1.0 if absf(fposmod(rope_x, 1.0) - 0.5) < 0.01 else 0.0
	var diameter := 2.0 * floorf((2.0 * maxf(float(_TUNING.pin_radius_min), _TUNING.pin_radius * float(_bead)) - parity) * 0.5 + 0.5) + parity
	_pin.size = Vector2.ONE * maxf(diameter, 2.0 + parity)


func _gui_input(event: InputEvent) -> void:
	if not interactive or _modal_open():
		_release_drag()
		return
	var touch := event as InputEventScreenTouch
	if touch != null and touch.canceled:
		_release_drag()
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_on_motion(motion.position)
		return
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if not button.pressed:
		_on_release()
		return
	if button.position.y > _knot_y:
		if mode == MODE_SANCTUM:
			accept_event()
			_pressing = true
			_moved = false
			_press_pos = button.position
		return
	accept_event()
	if mode == MODE_WEAVE:
		for key in _keys:
			var item := _order[_keys.find(key)]
			if item.state() != ThreadSlotItem.STATE_EMPTY and hit_rect(int(key)).has_point(button.position):
				bead_pressed.emit(int(key), item.state())
				return
		return
	if tap_enabled():
		sway(_TUNING.tap_sway_scale)
		var action := _tap_action.duplicate(true)
		action.erase("disabled")
		_dismiss_notice()
		action_requested.emit(action)


func _modal_open() -> bool:
	return is_inside_tree() and get_tree().get_first_node_in_group(ModalHost.BLOCKING_GROUP) != null


func _on_motion(pos: Vector2) -> void:
	if not _pressing:
		return
	if not _moved:
		if pos.distance_to(_press_pos) <= _TUNING.tap_slop_px:
			return
		_moved = true
		_sync_reduced()
		_grab_off = _press_pos - _tassel_point()
		_sim.grab(_sim.count() - 1)
	_sim.drag_to(_sim_point(pos - _grab_off))
	_sync_processing()


func _on_release() -> void:
	var was_tap := _pressing and not _moved
	_release_drag()
	if was_tap:
		sway(_TUNING.tap_sway_scale)


## Lets the tassel swing back and ends any press. Safe to call at any time.
func _release_drag() -> void:
	_pressing = false
	_moved = false
	_sim.release()
	_sync_processing()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_MOUSE_EXIT:
			# While the button is held the control keeps the pointer and the release still arrives.
			if _pressing and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_release_drag()
		NOTIFICATION_FOCUS_EXIT, NOTIFICATION_EXIT_TREE, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_release_drag()
			if what == NOTIFICATION_EXIT_TREE:
				finish_moments()
		NOTIFICATION_VISIBILITY_CHANGED:
			if not is_visible_in_tree():
				_release_drag()
				finish_moments()
			_sync_processing()


func _process(delta: float) -> void:
	advance(delta)


## One presentation step. _process feeds it; tests feed fixed deltas.
func advance(delta: float) -> void:
	if _pressing and _modal_open():
		_release_drag()
	_sync_reduced()
	_nudge_left = maxf(_nudge_left - delta, 0.0)
	_stash_pose = {}
	if _mo_busy:
		_mo_advance(delta)
	_sim.step(delta)
	if _sim.is_asleep() and _tug_index == 0:
		_sim.reset()  # gravity leaves the sleeping rope a pixel low; it comes to rest exactly
	_show_rope()
	_sync_processing()


## Sway impulse on the whole rope: the tap value times strength; negative is toward the left (into the screen).
## Reduced motion gives the short nudge instead.
func sway(strength: float) -> void:
	_sync_reduced()
	if _reduced:
		_nudge_left = _TUNING.reduced_nudge_seconds
		_show_rope()
	else:
		_sim.tap(strength)
	_sync_processing()


## The forgiveness shiver: a small sway.
func shiver() -> void:
	sway(_TUNING.shiver_scale * _TUNING.tap_sway_scale)


func is_rope_asleep() -> bool:
	return _sim.is_asleep() and _nudge_left <= 0.0


## Shown rope points, for tests and for a caller that follows the rope.
func rope_points() -> PackedVector2Array:
	return _rope.points


func _sync_reduced() -> void:
	if StopMarkMotion.reduced == _reduced:
		return
	_reduced = StopMarkMotion.reduced
	_sim.set_reduced_motion(_reduced)
	_tug_index = 0
	_tug_dx = 0.0
	_apply_tug()


func _sync_processing() -> void:
	if is_node_ready():
		set_process(is_visible_in_tree() and (not is_rope_asleep() or _mo_busy))


func _tassel_point() -> Vector2:
	return _rope.points[_rope.points.size() - 1]


## Sim space is the rope hanging from the origin; a shown point maps back by its rest offset.
func _sim_point(shown: Vector2) -> Vector2:
	var last := _rest.size() - 1
	return shown - _rest[last] + Vector2(0.0, float(last) * _sim_seg)


func _show_rope() -> void:
	var n := _rest.size()
	if n < 2 or _sim.count() != n:
		return
	var live := _sim.positions()
	var kick := Vector2(_TUNING.reduced_nudge_share * float(_bead), 0.0) if _nudge_left > 0.0 else Vector2.ZERO
	var pts := PackedVector2Array()
	pts.resize(n)
	pts[0] = _rest[0]
	for i in range(1, n):
		pts[i] = _rest[i] + (live[i] - Vector2(0.0, float(i) * _sim_seg)) + kick
	apply_positions(pts)
	_tilt_beads(pts)
	_tilt_tassel(pts)


## Each bead turns with the rope tangent at its node, relative to the rest tangent. Reduced motion keeps them upright.
func _tilt_beads(pts: PackedVector2Array) -> void:
	var limit := deg_to_rad(_TUNING.tilt_max_deg)
	for i in _order.size():
		var angle := 0.0
		if not _reduced:
			var turn := (pts[i + 2] - pts[i]).angle() - (_rest[i + 2] - _rest[i]).angle()
			angle = clampf(wrapf(turn, -PI, PI) * _TUNING.tilt_share, -limit, limit)
		_order[i].rotation = angle


## Same rule as the beads, from the last rope segment, with its own weaker tuning. The sprite pivots at the knot (see _relayout).
func _tilt_tassel(pts: PackedVector2Array) -> void:
	var angle := 0.0
	var last := pts.size() - 1
	if not _reduced and last >= 1:
		var turn := (pts[last] - pts[last - 1]).angle() - (_rest[last] - _rest[last - 1]).angle()
		var limit := deg_to_rad(_TUNING.tassel_tilt_max_deg)
		angle = clampf(wrapf(turn, -PI, PI) * _TUNING.tassel_tilt_share, -limit, limit)
	_tassel.rotation = angle


func _node_kinds() -> Array:
	var kinds: Array = ["pin"]
	for item in _order:
		match item.state():
			ThreadSlotItem.STATE_HELD:
				kinds.append("ready")
			ThreadSlotItem.STATE_EMPTY:
				kinds.append("empty")
			ThreadSlotItem.STATE_LAST_STEP:
				kinds.append("undone")
			_:
				kinds.append("loose")
	kinds.append("tassel")
	return kinds


## Builds the sim when the node count or kinds change; rescales it when only the size changes.
func _sync_sim() -> void:
	var n := _rest.size()
	var seg := maxf((_rest[n - 1].y - _rest[0].y) / float(n - 1), 1.0)
	var masses := _TUNING.node_masses(_node_kinds())
	var resized := not is_equal_approx(seg, _sim_seg)
	if _sim.count() != n or masses != _sim_masses or (resized and _sim.is_asleep()):
		_release_drag()
		if not _sim.is_asleep():
			_stash_pose = _sim.export_pose()
		_sim.build(Vector2.ZERO, seg, n, masses)
		_sim_masses = masses
		_tug_index = 0
		_tug_dx = 0.0
	elif resized:
		_sim.set_segment_length(seg)
	_sim_seg = seg


func _apply_tug() -> void:
	var i := (_keys.find(_marked_key) + 1) if _marked_key != null and mode == MODE_WEAVE else 0
	var dx := _sim.stepout_px(float(_bead)) if i > 0 else 0.0
	if i == _tug_index and is_equal_approx(dx, _tug_dx):
		return
	_tug_index = i
	_tug_dx = dx
	_sim.tug(i, dx)
	_sync_processing()


func _size_mode() -> String:
	return MODE_WEAVE if mode == MODE_WEAVE else MODE_SANCTUM


func _tag_gutter() -> float:
	return _TUNING.weave_tag_width(_logical_height) + _TUNING.tag_stepout_room * float(_bead) + _TUNING.tag_gap


func _apply_marker() -> void:
	for i in _order.size():
		var marked: bool = _marked_key != null and typeof(_keys[i]) == TYPE_INT and int(_keys[i]) == int(_marked_key)
		_order[i].set_marker(_marker if marked else ThreadSlotItem.MARK_NONE)


func _place_tag() -> void:
	if mode == MODE_SANCTUM:
		_place_notice()
		return
	var i := _keys.find(_marked_key) if _marked_key != null else -1
	_tag.visible = i >= 0 and mode == MODE_WEAVE and _tag_text != ""
	if not _tag.visible:
		return
	_tag.text = _tag_text
	_tag.custom_minimum_size = Vector2(_TUNING.weave_tag_width(_logical_height), 0.0)
	_tag.reset_size()
	var item := _order[i]
	var at := _rest[i + 1] if _rest.size() == _order.size() + 2 else item.position + item.size * 0.5
	var right := at.x - item.size.x * 0.5 - _TUNING.tag_stepout_room * float(_bead) - _TUNING.tag_gap
	var cy := at.y
	_tag.position = Vector2(right - _tag.size.x, maxf(0.0, cy - _tag.size.y * 0.5))


## Sanctum: the most loose balls (up to sanctum_loose_max) that fit with the chip for the rest. Held beads always show.
func _loose_to_show(slots: int, total: int) -> int:
	for n in range(mini(total, _TUNING.sanctum_loose_max), 0, -1):
		if string_height(slots, n, n < total) <= _space - _TUNING.sanctum_bottom_margin:
			return n
	return 0


## Height of a Sanctum string. Must match custom_minimum_size.y from _relayout (a test checks it).
func string_height(slots: int, loose_shown: int, chip: bool) -> float:
	var s := float(_bead)
	var end_y := _TUNING.layout_top * s
	if slots > 0:
		end_y = (_TUNING.layout_top + _TUNING.layout_first_slot) * s + (slots - 1) * _TUNING.pitch("held", _bead) + _TUNING.layout_half_bubble * s
	if loose_shown > 0:
		end_y += (_TUNING.layout_loose_gap + _TUNING.layout_loose_half) * s + (loose_shown - 1) * _TUNING.pitch("sanctum_loose", _bead) + _TUNING.layout_loose_half * s
	var knot := end_y + _TUNING.layout_knot_gap * s
	if chip:
		knot = end_y + _TUNING.layout_chip_gap * s + _chip_height() + _TUNING.layout_knot_gap * s
	return roundf(knot + _TUNING.tassel_scale * s)


func _slot_count_of(states: Array) -> int:
	var count := 0
	for st in states:
		if st == ThreadSlotItem.STATE_HELD or st == ThreadSlotItem.STATE_EMPTY:
			count += 1
	return count


## The chip sits under the last row: a held or empty row reserves layout_half_bubble, a loose row layout_loose_half (as layout_positions does).
func _last_row_half() -> float:
	var last := _order[_order.size() - 1].state() if not _order.is_empty() else ThreadSlotItem.STATE_LOOSE
	return _TUNING.layout_half_bubble if last == ThreadSlotItem.STATE_HELD or last == ThreadSlotItem.STATE_EMPTY else _TUNING.layout_loose_half


## A Label never gets shorter than one text line plus its box, so the tuned height is the floor, not the answer.
func _chip_height() -> float:
	var tuned := maxf(float(_TUNING.layout_chip_height_min), roundf(_TUNING.layout_chip_height * float(_bead)))
	var font_size := maxi(_TUNING.chip_font_min, roundi(_TUNING.chip_font * float(_bead)))
	var line := _chip.get_theme_font("font").get_height(font_size)
	return maxf(tuned, ceilf(line + _chip_box.get_minimum_size().y))


func _sync_rows(wanted: Array) -> void:
	var keep := {}
	_order.clear()
	_keys.clear()
	for i in wanted.size():
		var want: Dictionary = wanted[i]
		var key: Variant = want["key"]
		var item: ThreadSlotItem = _rows.get(key) as ThreadSlotItem
		if item == null:
			item = item_scene.instantiate() as ThreadSlotItem
			_beads.add_child(item)
			_rows[key] = item
		item.bind(want["entry"], want["state"])
		_beads.move_child(item, i)
		keep[key] = true
		_order.append(item)
		_keys.append(key)
	_apply_marker()
	for key in _rows.keys():
		if not keep.has(key):
			var gone: Node = _rows[key]
			_rows.erase(key)
			_beads.remove_child(gone)
			gone.queue_free()


func _relayout() -> void:
	if not is_node_ready():
		return
	var s := float(_bead)
	for item in _order:
		item.set_bead_size(_bead)
	_tassel_h = _TUNING.tassel_scale * s
	_tassel.scale = Vector2.ONE * (_tassel_h / float(_tassel.texture.get_height()))
	_tassel.offset = Vector2(0.0, (0.5 - _TUNING.tassel_attach) * float(_tassel.texture.get_height()))
	_rope.width = _TUNING.rope_art_width * _TUNING.bubble_width_share * s / ThreadSlotItem.ART_WIDTH
	var pin_r := maxf(float(_TUNING.pin_radius_min), _TUNING.pin_radius * s)
	_pin.size = Vector2.ONE * 2.0 * pin_r
	_chip.visible = _hidden_loose > 0
	if _chip.visible:
		_chip.text = "+%d" % _hidden_loose
		_chip.size = Vector2(maxf(float(_TUNING.layout_chip_width_min), roundf(_TUNING.layout_chip_width * s)), _chip_height())
		var margin := maxi(_TUNING.chip_margin_min, roundi(_TUNING.chip_margin * s))
		_chip_box.content_margin_left = margin
		_chip_box.content_margin_right = margin
		_chip_box.set_corner_radius_all(roundi(_TUNING.chip_corner * _chip.size.y))
		_chip.add_theme_font_size_override("font_size", maxi(_TUNING.chip_font_min, roundi(_TUNING.chip_font * s)))
		_chip_dy = (_last_row_half() + _TUNING.layout_chip_gap) * s + _chip.size.y * 0.5
	_sync_reduced()
	var pts := layout_positions()
	_rest = pts
	_knot_y = pts[pts.size() - 1].y - _TUNING.tassel_attach * _tassel_h
	custom_minimum_size = Vector2(float(_lane), roundf(_knot_y + _tassel_h))
	pin_to(offset_top)
	_sync_sim()
	_apply_tug()
	_show_rope()
	_sync_processing()
	_apply_reveal()


# ---------------------------------------------------------------------------------------------------------------------------
# Thread moments (D-55). Presentation only. The shell has already shown the final snapshot (set_snapshot); play_moments() then puts
# the rows back at the layout before the change and eases them to the final layout. Rest points move by key; the rope sim swings on top.
# Timeline: start delay, then steps (events, one reserve glide with its new bubbles, arrivals, the notice tag) with a gap between them.
# ---------------------------------------------------------------------------------------------------------------------------

## True when a moment may start: the string takes input (no zoom), shows no zoom-only balls and is the Sanctum string.
func can_play_moments() -> bool:
	return interactive and not _all_loose and mode == MODE_SANCTUM and is_node_ready()


func is_moment_busy() -> bool:
	return _mo_busy


## The newest snapshot that came during a moment and differs from its final state. Taking it clears it.
func take_deferred_snapshot() -> Dictionary:
	var snap := _mo_deferred
	_mo_deferred = {}
	return snap


func moment_final_signature() -> String:
	return _mo_final_sig


## plan: from ThreadMomentPlan.plan(). Call after set_snapshot(final). False: nothing played (busy, not allowed, or an empty plan).
func play_moments(plan: Dictionary) -> bool:
	if _mo_busy or not can_play_moments() or ThreadMomentPlan.is_empty(plan) or _rest.size() != _order.size() + 2:
		return false
	_sync_reduced()
	_mo_plan = plan
	_mo_final_sig = str(plan.get("final_sig", ""))
	var notice_v: Variant = plan.get("notice", {})
	var notice: Dictionary = notice_v if notice_v is Dictionary else {}
	if _reduced:
		if not notice.is_empty():
			set_notice(str(notice["key"]), str(notice["text"]))
		sway(_mo_strength(plan) * _tuning.tap_sway_scale)
		moments_finished.emit()
		return true
	_mo_to = {}
	for i in _keys.size():
		_mo_to[_keys[i]] = _rest[i + 1]
	_mo_to["pin"] = _rest[0]
	_mo_to["tassel"] = _rest[_rest.size() - 1]
	var from_v: Variant = plan.get("from", {})
	var from: Dictionary = from_v if from_v is Dictionary else {}
	_mo_k0 = _keyframe(from, [])
	var drop: Array = []
	_mo_ghost_key = null
	_mo_cross = []
	_mo_slots = []
	_mo_arrivals = []
	var steps: Array = []
	for ev in plan["events"]:
		if bool(ev["animated"]):
			steps.append(_mo_event_step(ev, drop))
	_mo_k1 = _keyframe(from, drop)
	var glide := _mo_prepare_glide(plan, from, _mo_k1)
	if glide > 0:
		var g: Array = [{ "k": "glide", "d": _tuning.moment_glide_seconds, "shiver": _mo_glide_shiver(plan) }]
		if not _mo_slots.is_empty():
			g.append({ "k": "slots", "d": _tuning.moment_slot_open_seconds })
		steps.append(g)
	var arrive := _mo_prepare_arrivals(plan)
	if arrive:
		steps.append([{ "k": "arrive", "d": _mo_arrival_total(), "hidden": _mo_arrivals.size() < (plan["arrived"] as Array).size() }])
	if not notice.is_empty():
		_notice_wait = true
		steps.append([{ "k": "tag", "d": _tuning.moment_tag_fade_seconds, "notice": notice }])
	_mo_phases = [{ "k": "delay", "d": _tuning.moment_start_delay_seconds }]
	for i in steps.size():
		if i > 0:
			_mo_phases.append({ "k": "gap", "d": _tuning.moment_gap_seconds })
		_mo_phases.append_array(steps[i])
	_mo_cur = _mo_k0 if not _mo_k0.is_empty() else _mo_to
	_mo_i = 0
	_mo_t = 0.0
	_mo_busy = true
	_mo_layout(_mo_cur, _mo_cur, 0.0)
	if not _stash_pose.is_empty():
		adopt_pose(_stash_pose)
		_stash_pose = {}
	_sync_processing()
	return true


## Jump to the final state: every alpha, scale, crossfade and offset is restored. Safe to call at any time.
func finish_moments() -> void:
	if not _mo_busy:
		return
	_mo_restore()
	moments_finished.emit()


## Moves the Sanctum notice (the tag) to a new text. key is "kind:arrived_seq:t"; the part before the first colon is the kind.
## Empty key clears it. Shows at once.
func set_notice(key: String, text: String) -> void:
	if mode != MODE_SANCTUM:
		return
	_notice_key = key
	_notice_text = text if key != "" else ""
	_tag.modulate.a = 1.0
	if is_node_ready():
		_place_tag()


func notice_key() -> String:
	return _notice_key


func notice_shown() -> bool:
	return is_node_ready() and _tag.visible and mode == MODE_SANCTUM


func _dismiss_notice() -> void:
	if _notice_key == "":
		return
	var kind := _notice_key.get_slice(":", 0)
	set_notice("", "")
	# A moment that is still playing must not bring the acknowledged notice back when it ends.
	if _mo_plan.has("notice"):
		_mo_plan = _mo_plan.duplicate()
		_mo_plan["notice"] = {}
	notice_dismissed.emit(kind)


func _on_tag_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed and mode == MODE_SANCTUM:
		_tag.accept_event()
		_dismiss_notice()


func _place_notice() -> void:
	var show := _notice_key != "" and not _notice_wait and not _notice_text.is_empty()
	_tag.visible = show
	_tag.mouse_filter = Control.MOUSE_FILTER_STOP if show else Control.MOUSE_FILTER_IGNORE
	if not show:
		return
	_tag.text = _notice_text
	_tag.custom_minimum_size = Vector2(_tuning.weave_tag_width(_logical_height), float(_tuning.hit_strip_min))
	_tag.reset_size()
	var i := -1
	var parts := _notice_key.split(":")
	if parts.size() > 1:
		i = _keys.find(int(parts[1]))
	if i < 0:
		i = clampi(_slot_count_of(_states()), 0, maxi(_order.size() - 1, 0))
	if _order.is_empty() or _rest.size() != _order.size() + 2:
		_tag.position = Vector2(-_tag.size.x - _tuning.tag_gap, 0.0)
		return
	var at := _rest[i + 1]
	var right := at.x - _order[i].size.x * 0.5 - _tuning.tag_gap
	var pos := Vector2(right - _tag.size.x, maxf(0.0, at.y - _tag.size.y * 0.5))
	_tag.position = Vector2(pos.x, _clear_of_cards(pos))


## The y that keeps the tag at least tag_min_gap below every card in tag_avoid that it overlaps sideways. The tag moves down only,
## so it stays at its ball's level when there is room.
func _clear_of_cards(pos: Vector2) -> float:
	if tag_avoid.is_empty() or not is_inside_tree():
		return pos.y
	var gap := _tuning.tag_min_gap(_logical_height)
	var origin := global_position
	var tag_left := origin.x + pos.x
	var cards: Array[Rect2] = []
	for card in tag_avoid:
		if is_instance_valid(card) and card.is_visible_in_tree():
			var r := card.get_global_rect()
			if r.end.x > tag_left and r.position.x < tag_left + _tag.size.x:
				cards.append(r)
	cards.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.end.y < b.end.y)
	var y := pos.y
	for r in cards:
		var top := origin.y + y
		if r.position.y < top + _tag.size.y and r.end.y + gap > top:
			y = r.end.y + gap - origin.y
	return y


## The host calls this when a card in tag_avoid moved or changed size.
func refresh_notice() -> void:
	if mode == MODE_SANCTUM and is_node_ready():
		_place_notice()


func _states() -> Array:
	var out: Array = []
	for item in _order:
		out.append(item.state())
	return out


## Rows, states and the +N count of the Sanctum string for a list of Threads (the same rule as set_snapshot). drop: keys left out.
func _model_rows(held: Array, loose: Array, steps: Dictionary, cap: int, drop: Array) -> Dictionary:
	var keys: Array = []
	var states: Array = []
	for k in held:
		keys.append(k)
		states.append(ThreadSlotItem.STATE_HELD)
	var total := maxi(cap, held.size())
	for i in range(held.size(), total):
		keys.append("empty_%d" % i)
		states.append(ThreadSlotItem.STATE_EMPTY)
	var live: Array = []
	for k in loose:
		if not drop.has(k):
			live.append(k)
	var shown := live.size() if _all_loose else _loose_to_show(total, live.size())
	for j in shown:
		keys.append(live[j])
		states.append(ThreadSlotItem.STATE_LAST_STEP if str(steps.get(live[j], "loose")) == "last_step" else ThreadSlotItem.STATE_LOOSE)
	return { "keys": keys, "states": states, "hidden": live.size() - shown }


## Rest points by key for a list of Threads. Empty when there is none (no baseline).
func _keyframe(model: Dictionary, drop: Array) -> Dictionary:
	if model.is_empty():
		return {}
	var rows := _model_rows(model["held"], model["loose"], model["steps"], int(model["cap"]), drop)
	var pts := _layout_of(rows["states"], int(rows["hidden"]))
	var out := { "pin": pts[0], "tassel": pts[pts.size() - 1] }
	var keys: Array = rows["keys"]
	for i in keys.size():
		out[keys[i]] = pts[i + 1]
	return out


## One step for an animated event. Fills drop with the key of the ball that comes undone.
func _mo_event_step(ev: Dictionary, drop: Array) -> Array:
	var key: int = ev["key"]
	if ev["kind"] == ThreadMomentPlan.KIND_UNRAVEL:
		if _mo_ghost_key == null and bool(ev["ghost"]) and _mo_k0.has(key):
			_mo_ghost_key = key
			drop.append(key)
			_ghost.bind({ "virtue": ev["virtue"], "quality_tier": ev["tier"] }, ThreadSlotItem.STATE_LAST_STEP)
			_ghost.set_bead_size(_bead)
			_ghost.set_appear(1.0, 1.0)
			_ghost.visible = true
			return [{ "k": "fade", "d": _tuning.moment_unravel_fade_seconds, "shiver": _tuning.moment_shiver_unravel },
				{ "k": "close", "d": _tuning.moment_glide_seconds }]
		return [{ "k": "gesture", "d": 0.0, "shiver": _tuning.moment_shiver_unravel }]
	var row := _rows.get(key) as ThreadSlotItem
	if bool(ev["tighten"]) and row != null and row.state() != ThreadSlotItem.STATE_HELD:
		row.begin_crossfade(ThreadSlotItem.STATE_LAST_STEP)
		return [{ "k": "tighten", "d": _tuning.moment_forgive_tighten_seconds, "row": row, "shivered": false }]
	return [{ "k": "gesture", "d": 0.0, "shiver": _tuning.shiver_scale }]


## Finds the rows that glide, cross-fade or open. Returns how many things move or change (0: no glide step).
func _mo_prepare_glide(plan: Dictionary, from: Dictionary, k1: Dictionary) -> int:
	if from.is_empty():
		return 0
	var count := 0
	var steps_v: Variant = from.get("steps", {})
	var steps: Dictionary = steps_v if steps_v is Dictionary else {}
	for key in plan["promoted"]:
		var row := _rows.get(key) as ThreadSlotItem
		if row != null and _mo_k0.has(key):
			var was := ThreadSlotItem.STATE_LAST_STEP if str(steps.get(key, "loose")) == "last_step" else ThreadSlotItem.STATE_LOOSE
			row.begin_crossfade(was)
			_mo_cross.append(row)
			count += 1
	for i in _keys.size():
		var key: Variant = _keys[i]
		if k1.has(key):
			if (k1[key] as Vector2).distance_to(_rest[i + 1]) > 0.5:
				count += 1
		elif typeof(key) == TYPE_STRING and (key as String).begins_with("empty_"):
			_order[i].set_appear(0.0, _tuning.moment_slot_open_from_scale)
			_mo_slots.append(_order[i])
	if (k1["tassel"] as Vector2).distance_to(_rest[_rest.size() - 1]) > 0.5:
		count += 1
	return count + _mo_slots.size()


## Rows of arrived Threads that are drawn start hidden. A Thread behind the +N chip has no row: its step is the rope gesture only.
func _mo_prepare_arrivals(plan: Dictionary) -> bool:
	var arrived: Array = plan["arrived"]
	for key in arrived:
		var row := _rows.get(key) as ThreadSlotItem
		if row != null:
			row.set_appear(0.0, _tuning.moment_slot_open_from_scale)
			_mo_arrivals.append(row)
	return not arrived.is_empty()


func _mo_arrival_total() -> float:
	return _tuning.arrival_total(_mo_arrivals.size())


func _mo_glide_shiver(plan: Dictionary) -> float:
	if not (plan["promoted"] as Array).is_empty():
		return _tuning.moment_shiver_promote
	return _tuning.moment_shiver_cap if bool(plan["cap_grew"]) else 0.0


## The strength of the one gesture in reduced motion (it is a nudge there).
func _mo_strength(plan: Dictionary) -> float:
	if not (plan["arrived"] as Array).is_empty():
		return _tuning.moment_shiver_arrival
	if not (plan["promoted"] as Array).is_empty():
		return _tuning.moment_shiver_promote
	if bool(plan["cap_grew"]):
		return _tuning.moment_shiver_cap
	return _tuning.moment_shiver_unravel


func _mo_advance(delta: float) -> void:
	var dt := maxf(delta, 0.0)
	while _mo_busy:
		var ph: Dictionary = _mo_phases[_mo_i]
		if not ph.has("begun"):
			ph["begun"] = true
			_mo_begin(ph)
		var d: float = ph["d"]
		if dt < d - _mo_t:
			_mo_t += dt
			_mo_update(ph, _mo_t)
			return
		dt -= d - _mo_t
		_mo_update(ph, d)
		_mo_end(ph)
		_mo_i += 1
		_mo_t = 0.0
		if _mo_i >= _mo_phases.size():
			_mo_restore()
			moments_finished.emit()
			return


func _mo_begin(ph: Dictionary) -> void:
	match ph["k"]:
		"fade", "gesture":
			sway(float(ph["shiver"]) * _tuning.tap_sway_scale)
		"glide":
			if float(ph["shiver"]) > 0.0:
				sway(float(ph["shiver"]) * _tuning.tap_sway_scale)
		"arrive":
			sway(_tuning.moment_shiver_arrival * _tuning.tap_sway_scale)
		"tag":
			var notice: Dictionary = ph["notice"]
			_notice_wait = false
			set_notice(str(notice["key"]), str(notice["text"]))
			_tag.modulate.a = 0.0


func _mo_update(ph: Dictionary, t: float) -> void:
	var d: float = ph["d"]
	var p := 1.0 if d <= 0.0 else clampf(t / d, 0.0, 1.0)
	match ph["k"]:
		"fade":
			_ghost.set_appear(1.0 - p, 1.0)
		"close":
			_mo_layout(_mo_k0, _mo_k1, _tuning.zoom_ease(p))
		"tighten":
			(ph["row"] as ThreadSlotItem).set_crossfade(p)
			if not bool(ph["shivered"]) and t >= _tuning.moment_forgive_shiver_delay_seconds:
				ph["shivered"] = true
				shiver()
		"glide":
			var cd: float = _tuning.moment_promote_crossfade_seconds
			var cp := 1.0 if cd <= 0.0 else clampf(t / cd, 0.0, 1.0)
			for row in _mo_cross:
				(row as ThreadSlotItem).set_crossfade(cp)
			_mo_layout(_mo_cur, _mo_to, _tuning.zoom_ease(p))
		"slots":
			for row in _mo_slots:
				(row as ThreadSlotItem).set_appear(p, _tuning.moment_slot_open_from_scale)
		"arrive":
			for j in _mo_arrivals.size():
				(_mo_arrivals[j] as ThreadSlotItem).set_appear(_tuning.arrival_progress(j, t), _tuning.moment_slot_open_from_scale)
		"tag":
			_tag.modulate.a = p


func _mo_end(ph: Dictionary) -> void:
	match ph["k"]:
		"fade":
			_ghost.visible = false
			_ghost.set_appear(1.0, 1.0)
		"close":
			_mo_cur = _mo_k1
			_mo_layout(_mo_cur, _mo_cur, 0.0)
		"tighten":
			(ph["row"] as ThreadSlotItem).end_crossfade()
		"glide":
			for row in _mo_cross:
				(row as ThreadSlotItem).end_crossfade()
			_mo_cur = _mo_to
			_mo_layout(_mo_cur, _mo_cur, 0.0)
		"slots":
			for row in _mo_slots:
				(row as ThreadSlotItem).set_appear(1.0, 1.0)
		"arrive":
			for row in _mo_arrivals:
				(row as ThreadSlotItem).set_appear(1.0, 1.0)


## Rest points: each row lies between keyframe a and keyframe b by share e. A key a keyframe lacks rests at its final point.
func _mo_layout(a: Dictionary, b: Dictionary, e: float) -> void:
	var n := _order.size()
	var pts := PackedVector2Array()
	pts.resize(n + 2)
	pts[0] = (a.get("pin", _mo_to["pin"]) as Vector2).lerp(b.get("pin", _mo_to["pin"]), e)
	for i in n:
		var fin: Vector2 = _mo_to[_keys[i]]
		pts[i + 1] = (a.get(_keys[i], fin) as Vector2).lerp(b.get(_keys[i], fin), e)
	pts[n + 1] = (a.get("tassel", _mo_to["tassel"]) as Vector2).lerp(b.get("tassel", _mo_to["tassel"]), e)
	_rest = pts
	_show_rope()


func _mo_restore() -> void:
	_mo_busy = false
	_notice_wait = false
	for item in _order:
		if item.crossfade_active():
			item.end_crossfade()
		item.set_appear(1.0, 1.0)
	_ghost.visible = false
	_ghost.set_appear(1.0, 1.0)
	_tag.modulate.a = 1.0
	_mo_cross = []
	_mo_slots = []
	_mo_arrivals = []
	_mo_phases = []
	var notice_v: Variant = _mo_plan.get("notice", {})
	if notice_v is Dictionary and not (notice_v as Dictionary).is_empty():
		set_notice(str(notice_v["key"]), str(notice_v["text"]))
	if not _mo_to.is_empty() and _rest.size() == _order.size() + 2:
		_mo_layout(_mo_to, _mo_to, 0.0)
	_apply_reveal()
	_sync_processing()


## The coming-undone ball that fades out: it rests at its old point and follows the nearest rope node.
func _place_ghost(pts: PackedVector2Array) -> void:
	if not _ghost.visible or _mo_ghost_key == null or not _mo_k0.has(_mo_ghost_key) or _rest.size() != pts.size():
		return
	var base: Vector2 = _mo_k0[_mo_ghost_key]
	var best := 0
	var best_d := INF
	for i in _rest.size():
		var dy := absf(_rest[i].y - base.y)
		if dy < best_d:
			best_d = dy
			best = i
	_ghost.position = base + (pts[best] - _rest[best]) - _ghost.size * 0.5
	_ghost.rotation = 0.0


static func _rope_texture() -> Texture2D:
	if _rope_tile == null:
		var img := _ROPE_ART.get_image()
		if img != null and not img.is_empty():
			img.rotate_90(COUNTERCLOCKWISE)
			img.generate_mipmaps()
			_rope_tile = ImageTexture.create_from_image(img)
	return _rope_tile


static func _array_of(v: Variant) -> Array:
	return v if v is Array else []


static func _dict_of(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func _seq_of(entry: Dictionary, fallback_index: int) -> int:
	return int(entry.get("arrived_seq", -1 - fallback_index))
