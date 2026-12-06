# res://tests/ThreadStringMotionTests.gd
# Rope motion on ThreadString: tap sway, tassel drag, pointer-loss release, step-out, reduced motion, determinism.
# No frames pass in these tests: the sim is stepped by hand with fixed deltas through advance().
# Nothing here looks at pixels. How the swing feels needs a hand check in the game.

extends RefCounted

const _STRING_SCENE := preload("res://ui/components/thread/ThreadString.tscn")
const _TUNING := preload("res://assets/ui/thread/thread_rope_tuning.tres")
const _MODAL_HOST := preload("res://ui/components/ModalHost.tscn")
const _MODAL_SCENE := preload("res://ui/overlays/realm/ReturnHomeModal.tscn")
const _FRAME := 1.0 / 60.0
const _SETTLE_FRAMES := 900
## Recorded once from _scripted_run: tap, 30 frames, drag the tassel 40 px left, 45 frames, release, 25 frames. It moves when the sim values or the step change.
const _GOLDEN_FIRST_BEAD_X := 27.433561
## Recorded once from _scripted_run(true): the rotation (radians) of bead 1. It moves when the sim values, the step or the tilt rule change.
const _GOLDEN_FIRST_BEAD_TILT := -0.0300114


static func register(runner: CoreTestRunner) -> void:
	var script: GDScript = load("res://tests/ThreadStringMotionTests.gd")
	for n in ["tap_sways_then_sleeps", "tap_still_emits_action", "tassel_drag_and_release", "tassel_tap_sways_without_route",
			"release_outside_rect", "release_focus_exit", "release_mouse_exit", "release_exit_tree", "release_hidden",
			"release_snapshot_rebuild", "release_touch_cancel", "release_window_focus_out", "drag_without_release_never_sleeps",
			"reduced_motion_nudge", "hit_rect_stable_while_swinging", "count_change_rebuilds", "resize_keeps_motion",
			"shiver_and_sway", "weave_stepout_tug", "weave_tag_stays_put", "determinism_and_golden", "scene_input_path",
			"no_process_when_asleep", "tilt_rest_zero", "tilt_mirror", "tilt_max_clamp", "tilt_zero_asleep", "tilt_reduced_zero", "tilt_hit_rect_stable", "tilt_determinism_and_golden", "tilt_direction", "tassel_tilt_rest_zero", "tassel_tilt_weaker_than_bead", "tassel_tilt_clamp", "tassel_tilt_reduced_zero", "tassel_pivot_at_knot", "modal_blocks_press", "modal_opening_releases_drag", "modal_routing_blocks_press", "adopt_pose_wakes_then_sleeps", "pin_global_and_scale_about_pin"]:
		runner.register_test("thread_motion/" + n, Callable(script, "_t_" + n))


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _host() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.current_scene.get_node_or_null("UISnapshotRenderer") if tree != null and tree.current_scene != null else null


static func _entry(seq: int, virtue := "courage", step := "") -> Dictionary:
	var e := { "virtue": virtue, "quality_tier": "clean", "arrived_seq": seq }
	if step != "":
		e["step"] = step
	return e


static func _snap(held: Array, loose: Array, cap: int) -> Dictionary:
	return {
		"type": "flow.sanctum",
		"data": { "thread_held": held, "thread_loose": loose, "thread_reserve_cap": cap, "thread_reserve": held },
		"actions": { "nav.weaving_rite": { "type": "weave.enter_rite", "label": "Weaving", "slot": "nav.weaving_rite", "disabled": false } },
	}


## Returns [viewport, string]. mode "weave" makes a Weave string. The caller frees the viewport.
static func _make(mode := "sanctum", size := Vector2i(1280, 720)) -> Array:
	var host := _host()
	if host == null:
		return []
	var vp := SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var ts: ThreadString = _STRING_SCENE.instantiate()
	ts.mode = mode
	vp.add_child(ts)
	ts.set_window(size)
	ts.set_snapshot(_snap([_entry(1), _entry(2)], [_entry(7, "wisdom", "loose")], 4))
	return [vp, ts]


static func _mouse(ts: ThreadString, pressed: bool, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ts._gui_input(ev)


static func _move(ts: ThreadString, pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ts._gui_input(ev)


static func _run(ts: ThreadString, frames: int) -> void:
	for i in frames:
		ts.advance(_FRAME)


## Frames until the rope sleeps, or -1.
static func _until_asleep(ts: ThreadString, limit := _SETTLE_FRAMES) -> int:
	for i in limit:
		if ts.is_rope_asleep():
			return i
		ts.advance(_FRAME)
	return -1


static func _tassel_press(ts: ThreadString) -> Vector2:
	return Vector2(float(ts.lane_width()) * 0.5, ts.custom_minimum_size.y - 2.0)


static func _strip_press(ts: ThreadString) -> Vector2:
	return Vector2(float(ts.lane_width()) * 0.5, 20.0)


## Moves the rope off rest and returns the largest x offset from the rest pose.
static func _max_offset(ts: ThreadString) -> float:
	var rest := ts.layout_positions()
	var now := ts.rope_points()
	var worst := 0.0
	for i in rest.size():
		worst = maxf(worst, (now[i] - rest[i]).length())
	return worst


static func _start_drag(ts: ThreadString) -> void:
	var p := _tassel_press(ts)
	_mouse(ts, true, p)
	_move(ts, p + Vector2(-60.0, 0.0))
	_run(ts, 20)


static func _t_tap_sways_then_sleeps() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	if not ts.is_rope_asleep() or ts.is_processing():
		m.append("a fresh string must be asleep and not processing")
	_mouse(ts, true, _strip_press(ts))
	if ts.is_rope_asleep() or not ts.is_processing():
		m.append("a tap must wake the rope and the processing")
	_run(ts, 15)
	var swing := _max_offset(ts)
	if swing < 1.0:
		m.append("the rope barely moved after a tap: %f" % swing)
	var frames := _until_asleep(ts)
	if frames < 0:
		m.append("the rope never went back to sleep")
	if _max_offset(ts) != 0.0:
		m.append("the rope did not settle to the rest pose: %f" % _max_offset(ts))
	if ts.is_processing():
		m.append("processing must stop when the rope sleeps")
	made[0].free()
	return _done(m)


static func _t_tap_still_emits_action() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var got: Array = []
	ts.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	_mouse(ts, true, _strip_press(ts))
	if got.size() != 1 or str(got[0].get("type", "")) != "weave.enter_rite":
		m.append("a strip tap must still emit weave.enter_rite once: %s" % str(got))
	made[0].free()
	return _done(m)


static func _t_tassel_drag_and_release() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var got: Array = []
	ts.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	var rest := ts.layout_positions()
	var last := rest.size() - 1
	_start_drag(ts)
	var pulled := ts.rope_points()[last].x - rest[last].x
	if pulled > -10.0:
		m.append("the tassel should follow the pointer to the left, moved %f" % pulled)
	_mouse(ts, false, _tassel_press(ts) + Vector2(-60.0, 0.0))
	_run(ts, 8)
	if ts.rope_points()[last].x - rest[last].x < pulled - 0.001 and ts.rope_points()[last].x - rest[last].x > -1.0:
		m.append("the tassel was already home; it should swing back over time")
	if _until_asleep(ts) < 0 or _max_offset(ts) > 0.5:
		m.append("the rope must settle at rest after release")
	if not got.is_empty():
		m.append("a drag must never route: %s" % str(got))
	made[0].free()
	return _done(m)


static func _t_tassel_tap_sways_without_route() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var got: Array = []
	ts.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	var p := _tassel_press(ts)
	_mouse(ts, true, p)
	_move(ts, p + Vector2(3.0, 2.0))
	_mouse(ts, false, p + Vector2(3.0, 2.0))
	_run(ts, 15)
	if _max_offset(ts) < 1.0:
		m.append("a tassel tap under the slop should sway the rope")
	if not got.is_empty():
		m.append("the tassel stays inert for routing")
	made[0].free()
	return _done(m)


## Drag, then lose the pointer by `how`; the rope must sleep, which it never does while held.
static func _lost_pointer(how: Callable) -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	_start_drag(ts)
	if ts.is_rope_asleep():
		m.append("the drag did not hold the rope awake")
	how.call(ts, made[0])
	if ts.get("_pressing"):
		m.append("the press must end")
	if _until_asleep(ts) < 0:
		m.append("the tassel was not released")
	made[0].free()
	return _done(m)


static func _t_release_outside_rect() -> Dictionary:
	return _lost_pointer(func(ts: ThreadString, _vp: Node) -> void: _mouse(ts, false, Vector2(-500.0, 900.0)))


static func _t_release_focus_exit() -> Dictionary:
	return _lost_pointer(func(ts: ThreadString, _vp: Node) -> void: ts.notification(Control.NOTIFICATION_FOCUS_EXIT))


static func _t_release_mouse_exit() -> Dictionary:
	return _lost_pointer(func(ts: ThreadString, _vp: Node) -> void: ts.notification(Control.NOTIFICATION_MOUSE_EXIT))


static func _t_release_exit_tree() -> Dictionary:
	return _lost_pointer(func(ts: ThreadString, vp: Node) -> void: vp.remove_child(ts); vp.add_child(ts))


static func _t_release_hidden() -> Dictionary:
	return _lost_pointer(func(ts: ThreadString, _vp: Node) -> void: ts.visible = false)


static func _t_release_snapshot_rebuild() -> Dictionary:
	return _lost_pointer(func(ts: ThreadString, _vp: Node) -> void: ts.set_snapshot(_snap([_entry(1)], [], 6)))


static func _t_release_touch_cancel() -> Dictionary:
	return _lost_pointer(func(ts: ThreadString, _vp: Node) -> void:
		var ev := InputEventScreenTouch.new()
		ev.canceled = true
		ts._gui_input(ev))


static func _t_release_window_focus_out() -> Dictionary:
	return _lost_pointer(func(ts: ThreadString, _vp: Node) -> void: ts.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT))


static func _t_drag_without_release_never_sleeps() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	_start_drag(ts)
	if _until_asleep(ts, 600) >= 0:
		m.append("a held tassel must keep the rope awake")
	made[0].free()
	return _done(m)


static func _t_reduced_motion_nudge() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	StopMarkMotion.reduced = true
	var rest := ts.layout_positions()
	_mouse(ts, true, _strip_press(ts))
	ts.advance(_FRAME)
	var kick := ts.rope_points()[1].x - rest[1].x
	var want := _TUNING.reduced_nudge_share * float(ts.bead_size())
	if absf(kick - want) > 0.01 or ts.rope_points()[0] != rest[0]:
		m.append("the nudge should move bead 1 by %f and keep the pin, got %f" % [want, kick])
	ts.advance(_TUNING.reduced_nudge_seconds + 0.05)
	if _max_offset(ts) != 0.0:
		m.append("after the nudge the rope must be exactly at rest, no swing")
	if not ts.is_rope_asleep():
		m.append("reduced motion must not leave the rope awake")
	_start_drag(ts)
	if _max_offset(ts) != 0.0:
		m.append("reduced motion must not drag the tassel")
	StopMarkMotion.reduced = false
	made[0].free()
	return _done(m)


static func _t_hit_rect_stable_while_swinging() -> Dictionary:
	var m: Array = []
	var made := _make("weave", Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var before := ts.hit_rect(2)
	ts.sway(1.0)
	_run(ts, 12)
	if _max_offset(ts) < 1.0:
		m.append("the rope did not swing")
	if ts.hit_rect(2) != before:
		m.append("the hit rect followed the swinging rope: %s then %s" % [str(before), str(ts.hit_rect(2))])
	if before.size.x < float(_TUNING.hit_strip_min):
		m.append("the hit rect must stay at least hit_strip_min wide")
	made[0].free()
	return _done(m)


static func _t_count_change_rebuilds() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.sway(1.0)
	_run(ts, 10)
	ts.set_snapshot(_snap([_entry(1), _entry(2)], [], 6))
	var want := ts.rows().size() + 2
	if ts.rope_points().size() != want or ts.get("_sim").count() != want:
		m.append("the sim should have %d nodes" % want)
	if _max_offset(ts) != 0.0 or not ts.is_rope_asleep():
		m.append("a rebuild starts at rest and asleep")
	made[0].free()
	return _done(m)


static func _t_resize_keeps_motion() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.sway(1.0)
	_run(ts, 10)
	var count := ts.rope_points().size()
	var small := ts.bead_size()
	ts.set_logical_height(1080)
	if ts.bead_size() <= small:
		m.append("the test needs a bigger bead after the resize")
	if ts.is_rope_asleep() or ts.rope_points().size() != count:
		m.append("a resize must keep a swinging rope swinging, without a rebuild")
	if _max_offset(ts) < 1.0:
		m.append("the swing was lost on resize")
	if _until_asleep(ts) < 0 or _max_offset(ts) > 0.5:
		m.append("the rope must settle at the new rest pose")
	made[0].free()
	return _done(m)


static func _t_shiver_and_sway() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var peaks: Array = []
	for call in [0, 1, 2]:
		ts.get("_sim").reset()
		ts.advance(_FRAME)
		if call == 0:
			ts.sway(1.0)
		elif call == 1:
			ts.sway(-1.0)
		else:
			ts.shiver()
		var rest := ts.layout_positions()
		var peak := 0.0
		for f in 40:
			ts.advance(_FRAME)
			peak = maxf(peak, absf(ts.rope_points()[rest.size() / 2].x - rest[rest.size() / 2].x))
		peaks.append(peak)
	if peaks[0] < 1.0 or peaks[2] < 0.1:
		m.append("sway and shiver must move the rope: %s" % str(peaks))
	if not peaks[2] < peaks[0]:
		m.append("the shiver must be smaller than a full sway: %s" % str(peaks))
	if absf(peaks[0] - peaks[1]) > 0.01:
		m.append("sway(-1) should mirror sway(1): %s" % str(peaks))
	StopMarkMotion.reduced = true
	ts.shiver()
	ts.advance(_FRAME)
	if _max_offset(ts) <= 0.0 or ts.rope_points()[0] != ts.layout_positions()[0]:
		m.append("reduced motion: shiver should give the nudge")
	StopMarkMotion.reduced = false
	made[0].free()
	return _done(m)


static func _t_weave_stepout_tug() -> Dictionary:
	var m: Array = []
	var made := _make("weave")
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var rest := ts.layout_positions()
	ts.set_selected(2, ThreadSlotItem.MARK_SELECTED, "Akua")
	if ts.is_rope_asleep():
		m.append("a selection should wake the rope")
	_until_asleep(ts)
	var want := float(_TUNING.stepout) / 100.0 * float(ts.bead_size())
	var got := rest[2].x - ts.rope_points()[2].x
	if got < want * 0.6 or got > want + 1.0:
		m.append("the selected bead should step out toward %f px, got %f" % [want, got])
	ts.set_selected(null, ThreadSlotItem.MARK_NONE, "")
	if _until_asleep(ts) < 0 or _max_offset(ts) > 0.5:
		m.append("clearing the selection must let the rope return")
	made[0].free()
	return _done(m)


static func _t_weave_tag_stays_put() -> Dictionary:
	var m: Array = []
	var made := _make("weave")
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.set_selected(2, ThreadSlotItem.MARK_SELECTED, "Akua")
	var tag := ts.find_child("NameTag", true, false) as Label
	var home := tag.position
	_run(ts, 30)
	ts.sway(1.0)
	_run(ts, 10)
	if tag.position != home:
		m.append("the name tag must stay at the rest pose while the rope moves: %s then %s" % [str(home), str(tag.position)])
	made[0].free()
	return _done(m)


static func _scripted_run(tilts := false) -> PackedVector2Array:
	var made := _make()
	var ts: ThreadString = made[1]
	_mouse(ts, true, _strip_press(ts))
	_run(ts, 30)
	var p := _tassel_press(ts)
	_mouse(ts, true, p)
	_move(ts, p + Vector2(-40.0, 10.0))
	_run(ts, 45)
	_mouse(ts, false, p)
	_run(ts, 25)
	var out := ts.rope_points()
	if tilts:
		out = PackedVector2Array()
		for item in ts.rows():
			out.append(Vector2(item.rotation, 0.0))
	made[0].free()
	return out


static func _t_determinism_and_golden() -> Dictionary:
	var m: Array = []
	if _host() == null:
		return { "ok": false, "error": "fixture host missing" }
	var a := _scripted_run()
	var b := _scripted_run()
	if a != b:
		m.append("two identical scripted runs gave different rope points")
	if a.size() < 4 or absf(a[1].x - _GOLDEN_FIRST_BEAD_X) > 0.001:
		m.append("golden: first bead x is %.6f, recorded %.6f (a change of the sim values or the step moves this)" % [a[1].x if a.size() > 1 else NAN, _GOLDEN_FIRST_BEAD_X])
	return _done(m)


static func _tilts(ts: ThreadString) -> Array:
	var out: Array = []
	for item in ts.rows():
		out.append(item.rotation)
	return out


static func _worst_tilt(ts: ThreadString) -> float:
	var worst := 0.0
	for r in _tilts(ts):
		worst = maxf(worst, absf(r))
	return worst


static func _t_tilt_rest_zero() -> Dictionary:
	var m: Array = []
	for mode in ["sanctum", "weave"]:
		var made := _make(mode)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var ts: ThreadString = made[1]
		if _worst_tilt(ts) != 0.0:
			m.append("%s: a bead is tilted at rest: %s" % [mode, str(_tilts(ts))])
		made[0].free()
	return _done(m)


static func _t_tilt_mirror() -> Dictionary:
	var m: Array = []
	var seen: Array = []
	for dir in [1.0, -1.0]:
		var made := _make()
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var ts: ThreadString = made[1]
		ts.sway(dir)
		_run(ts, 8)
		var t := _tilts(ts)
		var pick := 0
		for i in t.size():
			if absf(t[i]) > absf(t[pick]):
				pick = i
		seen.append(t[pick])
		made[0].free()
	if seen[0] == 0.0 or seen[1] == 0.0:
		m.append("the beads did not tilt after a sway: %s" % str(seen))
	elif signf(seen[0]) == signf(seen[1]):
		m.append("sway(1) and sway(-1) must tilt opposite ways: %s" % str(seen))
	return _done(m)


## A rope bent by hand: every node from the second one on is pushed sideways, so the tangent is far from vertical.
static func _bent(ts: ThreadString) -> PackedVector2Array:
	var pts := ts.layout_positions()
	for i in range(2, pts.size()):
		pts[i].x += 400.0
	return pts


static func _t_tilt_max_clamp() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.call("_tilt_beads", _bent(ts))
	var limit := deg_to_rad(_TUNING.tilt_max_deg)
	var worst := _worst_tilt(ts)
	if absf(worst - limit) > 0.0001:
		m.append("a bent rope should tilt a bead exactly to the limit %f, got %f rad" % [limit, worst])
	made[0].free()
	return _done(m)


static func _t_tilt_zero_asleep() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.sway(1.0)
	_run(ts, 8)
	if _worst_tilt(ts) == 0.0:
		m.append("the beads did not tilt while swinging")
	if _until_asleep(ts) < 0:
		m.append("the rope never slept")
	if _worst_tilt(ts) != 0.0:
		m.append("beads must end exactly upright: %s" % str(_tilts(ts)))
	made[0].free()
	return _done(m)


static func _t_tilt_reduced_zero() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	StopMarkMotion.reduced = true
	ts.sway(1.0)
	_run(ts, 5)
	ts.call("_tilt_beads", _bent(ts))
	if _worst_tilt(ts) != 0.0:
		m.append("reduced motion must keep every bead upright: %s" % str(_tilts(ts)))
	StopMarkMotion.reduced = false
	made[0].free()
	return _done(m)


static func _t_tilt_hit_rect_stable() -> Dictionary:
	var m: Array = []
	var made := _make("weave", Vector2i(1280, 720))
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var before := ts.hit_rect(2)
	ts.sway(1.0)
	_run(ts, 8)
	if _worst_tilt(ts) == 0.0:
		m.append("the beads did not tilt")
	if ts.hit_rect(2) != before:
		m.append("the hit rect changed while the beads tilted")
	made[0].free()
	return _done(m)


static func _t_tilt_determinism_and_golden() -> Dictionary:
	var m: Array = []
	if _host() == null:
		return { "ok": false, "error": "fixture host missing" }
	var a := _scripted_run(true)
	var b := _scripted_run(true)
	if a != b:
		m.append("two identical scripted runs gave different rotations")
	if a.size() < 2 or absf(a[0].x - _GOLDEN_FIRST_BEAD_TILT) > 0.00001:
		m.append("golden: bead 1 tilt is %.7f, recorded %.7f" % [a[0].x if a.size() > 0 else NAN, _GOLDEN_FIRST_BEAD_TILT])
	return _done(m)


## First principles, no golden: a bead's down axis is local +y. A rotation r (Godot: positive is clockwise on screen, y down) turns +y
## to (-sin r, cos r). A rope running down and to the right drags the bead's bottom to the right, so down.x must be > 0, so r < 0.
## The rope is sheared right by 0.2 of its depth. Every bead and the tassel must turn that way, and the mirror must turn the other way.
static func _t_tilt_direction() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	for shear in [0.2, -0.2]:
		var pts := ts.layout_positions()
		for i in pts.size():
			pts[i].x += shear * (pts[i].y - pts[0].y)
		ts.call("_tilt_beads", pts)
		ts.call("_tilt_tassel", pts)
		var bottoms: Array = []
		for item in ts.rows():
			bottoms.append(Vector2.DOWN.rotated(item.rotation).x)
		bottoms.append(Vector2.DOWN.rotated(_tassel(ts).rotation).x)
		for i in bottoms.size():
			if signf(bottoms[i]) != signf(shear):
				m.append("shear %.1f: node %d (last is the tassel) has its down axis x %.4f, wrong side" % [shear, i, bottoms[i]])
	made[0].free()
	return _done(m)


static func _tassel(ts: ThreadString) -> Sprite2D:
	return ts.get_node("%Tassel") as Sprite2D


## Only the last node is pushed sideways, so the last rope segment is far from vertical.
static func _tassel_bent(ts: ThreadString, dx: float) -> PackedVector2Array:
	var pts := ts.layout_positions()
	pts[pts.size() - 1].x += dx
	return pts


static func _t_tassel_tilt_rest_zero() -> Dictionary:
	var m: Array = []
	for mode in ["sanctum", "weave"]:
		var made := _make(mode)
		if made.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var ts: ThreadString = made[1]
		if _tassel(ts).rotation != 0.0:
			m.append("%s: the tassel is tilted at rest: %f" % [mode, _tassel(ts).rotation])
		made[0].free()
	return _done(m)


static func _t_tassel_tilt_weaker_than_bead() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var last_bead: ThreadSlotItem = ts.rows()[ts.rows().size() - 1]
	var pts := ts.layout_positions()
	for i in pts.size():
		pts[i].x += 0.2 * (pts[i].y - pts[0].y)
	ts.call("_tilt_beads", pts)
	ts.call("_tilt_tassel", pts)
	var bead := absf(last_bead.rotation)
	var tassel := absf(_tassel(ts).rotation)
	if tassel == 0.0:
		m.append("the tassel did not tilt")
	if tassel >= bead:
		m.append("the tassel turned %f rad, the last bead %f: the tassel must turn less" % [tassel, bead])
	if signf(_tassel(ts).rotation) != signf(last_bead.rotation) and tassel > 0.0:
		m.append("the tassel and the last bead turn opposite ways")
	made[0].free()
	return _done(m)


static func _t_tassel_tilt_clamp() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var limit := deg_to_rad(_TUNING.tassel_tilt_max_deg)
	for dx in [400.0, -400.0]:
		ts.call("_tilt_tassel", _tassel_bent(ts, dx))
		if absf(absf(_tassel(ts).rotation) - limit) > 0.0001:
			m.append("a bent rope should tilt the tassel exactly to %f, got %f rad" % [limit, _tassel(ts).rotation])
	ts.sway(1.0)
	_run(ts, 8)
	if absf(_tassel(ts).rotation) == 0.0:
		m.append("the tassel did not tilt while the rope swung")
	if _until_asleep(ts) < 0 or _tassel(ts).rotation != 0.0:
		m.append("the tassel must end exactly upright, got %f" % _tassel(ts).rotation)
	made[0].free()
	return _done(m)


static func _t_tassel_tilt_reduced_zero() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	StopMarkMotion.reduced = true
	ts.sway(1.0)
	_run(ts, 5)
	ts.call("_tilt_tassel", _tassel_bent(ts, 400.0))
	if _tassel(ts).rotation != 0.0:
		m.append("reduced motion must keep the tassel upright: %f" % _tassel(ts).rotation)
	StopMarkMotion.reduced = false
	made[0].free()
	return _done(m)


## The knot stays on the rope point and the drag point is unchanged while the tassel turns.
static func _t_tassel_pivot_at_knot() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var tassel := _tassel(ts)
	var pts := _tassel_bent(ts, 12.0)
	ts.apply_positions(pts)
	ts.call("_tilt_tassel", pts)
	if tassel.rotation == 0.0:
		m.append("the tassel did not tilt")
	var tex_h := float(tassel.texture.get_height())
	var knot_local := Vector2(0.0, (_TUNING.tassel_attach - 0.5) * tex_h) + tassel.offset
	var knot_world := tassel.position + (knot_local * tassel.scale).rotated(tassel.rotation)
	if knot_world.distance_to(pts[pts.size() - 1]) > 0.01:
		m.append("the knot moved off the rope point: %s vs %s" % [str(knot_world), str(pts[pts.size() - 1])])
	if ts.call("_tassel_point") != pts[pts.size() - 1]:
		m.append("the drag point is not the last rope point")
	made[0].free()
	return _done(m)


static func _t_scene_input_path() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var vp: SubViewport = made[0]
	var ts: ThreadString = made[1]
	var got: Array = []
	ts.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = ts.global_position + _strip_press(ts)
	ev.global_position = ev.position
	vp.push_input(ev, false)
	if got.size() != 1:
		m.append("a pointer event pushed through the viewport did not reach the string: %s" % str(got))
	made[0].free()
	return _done(m)


static func _t_no_process_when_asleep() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.set_snapshot(_snap([_entry(1)], [], 4))
	ts.set_selected(null, ThreadSlotItem.MARK_NONE, "")
	if ts.is_processing():
		m.append("an unchanged string at rest must not process")
	made[0].free()
	return _done(m)


## Adds a ModalHost above the string in the same viewport and opens a modal on it.
static func _open_modal(vp: SubViewport) -> ModalHost:
	var host: ModalHost = _MODAL_HOST.instantiate()
	vp.add_child(host)
	host.present_modal_for_id(&"realm.return_home", _MODAL_SCENE, {
		"layout": { "profile": &"standard", "safe_insets": Vector4.ZERO, "logical_size": Vector2(1280, 720) },
		"result": { "success": true, "message": "x" },
	})
	return host


static func _t_modal_blocks_press() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var got: Array = []
	ts.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	var host := _open_modal(made[0])
	_mouse(ts, true, _strip_press(ts))
	if not got.is_empty():
		m.append("a strip tap under a modal must not emit an action")
	_mouse(ts, false, _strip_press(ts))
	_mouse(ts, true, Vector2(ts.lane_width() * 0.5, ts.size.y - 5.0))
	_move(ts, Vector2(0.0, ts.size.y - 5.0))
	if ts.rope_points() != ts.layout_positions():
		m.append("a tassel press under a modal must not move the rope")
	got.clear()
	host.dismiss_modal()
	_mouse(ts, false, _strip_press(ts))
	_mouse(ts, true, _strip_press(ts))
	if got.size() != 1:
		m.append("the string must work again once the modal closes")
	made[0].free()
	return _done(m)


static func _t_modal_opening_releases_drag() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	var start := Vector2(ts.lane_width() * 0.5, ts.size.y - 5.0)
	_mouse(ts, true, start)
	_move(ts, start + Vector2(-40.0, 0.0))
	if not ts._pressing:
		m.append("premise: the tassel drag did not start")
	_open_modal(made[0])
	_move(ts, start + Vector2(-60.0, 0.0))
	if ts._pressing:
		m.append("a modal opening mid-drag must release the tassel")
	ts.advance(_FRAME)
	made[0].free()
	return _done(m)


static func _t_modal_routing_blocks_press() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var vp: SubViewport = made[0]
	var ts: ThreadString = made[1]
	var got: Array = []
	ts.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	_open_modal(vp)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = ts.global_position + _strip_press(ts)
	ev.global_position = ev.position
	vp.push_input(ev, false)
	if not got.is_empty() or ts._pressing:
		m.append("a pointer event pushed through the viewport reached the string under a modal")
	vp.free()
	return _done(m)


static func _t_adopt_pose_wakes_then_sleeps() -> Dictionary:
	var m: Array = []
	var a := _make()
	var b := _make("weave", Vector2i(1920, 1080))
	if a.is_empty() or b.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var src: ThreadString = a[1]
	var dst: ThreadString = b[1]
	if not dst.is_rope_asleep():
		m.append("fixture: the target must sleep first")
	src.sway(-1.0)
	_run(src, 20)
	dst.adopt_pose(src.take_pose())
	if dst.is_rope_asleep():
		m.append("adopting a moving pose must wake the rope")
	_run(dst, _SETTLE_FRAMES)
	if not dst.is_rope_asleep():
		m.append("the adopted swing must settle and sleep again")
	dst.adopt_pose(_make()[1].take_pose())
	if not dst.is_rope_asleep():
		m.append("adopting the pose of a sleeping rope must keep it asleep")
	a[0].free()
	b[0].free()
	return _done(m)


static func _t_pin_global_and_scale_about_pin() -> Dictionary:
	var m: Array = []
	var made := _make()
	if made.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts: ThreadString = made[1]
	ts.position = Vector2(300.0, 120.0)
	var want := ts.get_global_transform() * ts.layout_positions()[0]
	if ts.pin_global().distance_to(want) > 0.001 or ts.pin_local() != ts.layout_positions()[0]:
		m.append("pin_global must be the rest pin through the global transform")
	var before := ts.pin_global()
	ts.pivot_offset = ts.pin_local()
	ts.scale = Vector2(1.7, 1.7)
	if ts.pin_global().distance_to(before) > 0.001:
		m.append("scaling about the pin must not move the pin: %s to %s" % [str(before), str(ts.pin_global())])
	var beads := ts.bead_global_positions()
	if beads.size() != ts.rows().size() or (beads[0] - before).length() <= 0.0:
		m.append("bead_global_positions must give one point per row below the pin")
	made[0].free()
	return _done(m)
