# res://tests/ThreadZoomTests.gd
# The Sanctum <-> Weave zoom (ui/components/thread/ThreadZoom.gd) inside a real SanctumShell in a SubViewport.
# No frames pass: the zoom is stepped by hand with fixed deltas through advance(), and layout is forced by notification.
# Nothing here looks at pixels. Whether the zoom looks right needs the frame sheets and a hand check in the game.

class_name ThreadZoomTests
extends RefCounted

const _SHELL := preload("res://ui/shells/SanctumShell.tscn")
const _TUNING_PATH := "res://assets/ui/thread/thread_rope_tuning.tres"
const _FRAME := 1.0 / 60.0
const _SCREEN_W := "WeavingRiteScreen.tscn"
const _SCREEN_S := "SanctumScreen.tscn"


static func register(runner: CoreTestRunner) -> void:
	var script: GDScript = load("res://tests/ThreadZoomTests.gd")
	for n in ["delay_then_route_once", "maths_single_rope", "restore_after_finish", "second_tap_and_rail_ignored_while_busy",
			"board_pan_blocked_while_busy", "reduced_motion", "back_reverse_with_scroll_ease", "modal_at_delay_end",
			"layout_change_and_hide_finish_cleanly", "held_snapshot_latest_wins", "swap_timeout", "unexpected_snapshot_type",
			"rail_weaving_button_stays_instant", "zero_thread_tap_routes", "zoom_rope_x_unchanged_during_zoom", "zoom_single_rope_no_node_pop",
			"press_during_zoom_ignored", "press_on_first_frame_after_finish", "handoff_keeps_selection", "back_clears_selection_at_start",
			"target_string_visible_on_first_step", "back_zooms_only_in_select", "zoom_no_card_ghosting_in", "zoom_no_card_ghosting_back",
			"zoom_ase_card_slides_in_and_back", "zoom_ase_card_restored_on_finish_now", "zoom_reduced_motion_no_slide", "zoom_reveal_fades_extras",
			"zoom_fade_shares_do_not_overlap", "zoom_open_panels_fade_with_cards", "zoom_rope_size_restored_after_cycle"]:
		runner.register_test("thread_zoom/" + n, Callable(script, "_t_" + n))


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _tuning() -> ThreadRopeTuning:
	return load(_TUNING_PATH)


static func _host() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.current_scene.get_node_or_null("UISnapshotRenderer") if tree != null and tree.current_scene != null else null


static func _entry(seq: int, virtue := "courage", step := "") -> Dictionary:
	var e := { "id": "thread.t.%d" % seq, "virtue": virtue, "quality_tier": "clean", "arrived_seq": seq }
	if step != "":
		e["step"] = step
	return e


static func _held() -> Array:
	return [_entry(1), _entry(2, "truth"), _entry(3, "wisdom")]


static func _loose() -> Array:
	var out: Array = []
	for i in 6:
		out.append(_entry(4 + i, "courage", "loose"))
	return out


static func _sanctum_snap(held := _held(), disabled := false) -> Dictionary:
	return {
		"type": "flow.sanctum", "meta": { "t": 1 },
		"data": { "thread_held": held, "thread_loose": _loose(), "thread_reserve_cap": 6, "echo_detail_roster": [] },
		"actions": { "nav.weaving_rite": { "type": "weave.enter_rite", "label": "Weaving", "slot": "nav.weaving_rite", "disabled": disabled } },
	}


static func _weave_snap(selected_id := "", phase := "select") -> Dictionary:
	var picked := phase == "invitation"
	return {
		"type": "flow.weaving_rite",
		"data": { "phase": phase, "thread_reserve": _held(), "thread_loose": _loose(), "thread_reserve_cap": 6,
				"selected_thread_id": selected_id, "selected_echo": { "id": "e.1", "name": "Akua", "standing": 1 } if picked else {},
				"echo_candidates": [{ "id": "e.1", "name": "Akua", "standing": 1, "calling": "okofor", "calling_origin": "uncalled" }] },
		"actions": {
			"nav.back": { "type": "flow.go_state", "to": "flow.sanctum", "label": "Back", "slot": "nav.back", "disabled": false },
			"cta.begin_rite": { "type": "weave.begin_rite", "label": "Begin Rite", "disabled": not picked },
		},
	}


## env: { vp, shell, zoom, sent, size }. auto: the action handler plays the part of AppRoot (a route comes back as the next snapshot).
static func _make(auto := true, size := Vector2i(1280, 720), snap := {}) -> Dictionary:
	var host := _host()
	if host == null:
		return {}
	StopMarkMotion.reduced = false
	var vp := SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var shell := _SHELL.instantiate() as SanctumShell
	vp.add_child(shell)
	var env := { "vp": vp, "shell": shell, "zoom": shell.get_node("%ThreadZoom"), "sent": [], "size": size }
	shell.action_requested.connect(_on_action.bind(env, auto))
	shell.set_layout(_layout(size))
	shell.set_snapshot(snap if not snap.is_empty() else _sanctum_snap())
	_force(vp)
	return env


static func _on_action(a: Dictionary, env: Dictionary, auto: bool) -> void:
	(env["sent"] as Array).append(a)
	if not auto:
		return
	var shell: SanctumShell = env["shell"]
	match str(a.get("type", "")):
		"weave.enter_rite":
			shell.set_snapshot(_weave_snap())
		"flow.go_state":
			shell.set_snapshot(_sanctum_snap())
		"weave.select_thread":
			shell.set_snapshot(_weave_snap(str(a.get("thread_id", ""))))


static func _layout(size: Vector2i) -> Dictionary:
	return ResponsiveLayoutController.calculate_layout(Vector2(size))


static func _force(node: Node) -> void:
	for pass_index in range(4):
		node.propagate_notification(Control.NOTIFICATION_RESIZED)
		node.propagate_notification(Container.NOTIFICATION_SORT_CHILDREN)


static func _free(env: Dictionary) -> void:
	StopMarkMotion.reduced = false
	if env.has("vp") and is_instance_valid(env["vp"]):
		(env["vp"] as Node).free()


static func _overlay(env: Dictionary) -> Control:
	return (env["shell"] as SanctumShell).get("_active_overlay") as Control


static func _is_screen(overlay: Control, file: String) -> bool:
	return overlay != null and overlay.scene_file_path.ends_with(file)


static func _sanctum_string(env: Dictionary) -> ThreadString:
	return _overlay(env).call("thread_string") as ThreadString


static func _press(ts: ThreadString, pos: Vector2, release := true) -> void:
	for pressed in ([true, false] if release else [true]):
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ts._gui_input(ev)


static func _tap(env: Dictionary) -> void:
	var ts := _sanctum_string(env)
	_press(ts, Vector2(ts.size.x * 0.5, 2.0))


static func _step(env: Dictionary, seconds: float) -> void:
	for i in maxi(1, roundi(seconds / _FRAME)):
		(env["zoom"] as ThreadZoom).advance(_FRAME)


## Taps, runs the delay and the route. The state is WAIT_LAYOUT after it: the caller forces layout, then runs the capture step.
static func _to_layout_step(env: Dictionary) -> void:
	_tap(env)
	var zoom: ThreadZoom = env["zoom"]
	var guard := 0
	while not zoom.is_zooming() and zoom.is_busy() and guard < 200:
		zoom.advance(_FRAME)
		guard += 1
	_force(env["vp"])


static func _into_zoom(env: Dictionary) -> void:
	_to_layout_step(env)
	(env["zoom"] as ThreadZoom).advance(_FRAME)


static func _finish_zoom(env: Dictionary) -> void:
	_step(env, 2.0)


static func _sent_types(env: Dictionary) -> Array:
	var out: Array = []
	for a in env["sent"]:
		out.append(str(a.get("type", "")))
	return out


static func _t_delay_then_route_once() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var shield := (env["shell"] as Node).get_node("%ZoomShield") as Control
	_tap(env)
	if not zoom.is_busy() or not shield.visible:
		m.append("a tap must start the zoom and raise the shield")
	if not (env["sent"] as Array).is_empty():
		m.append("the route must wait for the delay, it was sent at the tap")
	_step(env, 0.39)
	if not (env["sent"] as Array).is_empty():
		m.append("the route was sent before 0.4 s")
	_step(env, 0.03)
	if _sent_types(env) != ["weave.enter_rite"]:
		m.append("exactly one weave.enter_rite after the delay, got %s" % str(_sent_types(env)))
	_force(env["vp"])
	_finish_zoom(env)
	if _sent_types(env) != ["weave.enter_rite"] or zoom.is_busy():
		m.append("the route must be sent once and the zoom must end")
	_free(env)
	return _done(m)


static func _t_maths_single_rope() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var tuning := _tuning()
	_to_layout_step(env)
	var s: ThreadString = zoom.get("_s")
	var w: ThreadString = zoom.get("_w")
	var sanctum: Control = zoom.get("_sanctum")
	var weave: Control = zoom.get("_weave")
	var pin_s := s.pin_global()
	var pin_w := w.pin_global()
	var bead_s := float(s.bead_size())
	var bead_w := float(w.bead_size())
	var base_w := Vector2(w.offset_left, w.offset_top)
	zoom.advance(_FRAME)
	var elapsed := 0.0
	for dt in [0.12, 0.12, 0.12, 0.12, 0.06]:
		zoom.advance(dt)
		elapsed += dt
		var e: float = tuning.zoom_ease(elapsed / tuning.zoom_seconds)
		var tag := "t=%.2f" % elapsed
		var want_pin := pin_s.lerp(pin_w, e)
		var want_bead := lerpf(bead_s, bead_w, e)
		if absf(weave.modulate.a - tuning.zoom_weave_alpha(e)) > 0.001:
			m.append("%s: Weave alpha %.3f, want %.3f" % [tag, weave.modulate.a, tuning.zoom_weave_alpha(e)])
		if s.pin_global().distance_to(want_pin) > 0.05:
			m.append("%s: Sanctum pin %s, want %s" % [tag, str(s.pin_global()), str(want_pin)])
		if absf(bead_s * s.scale.x - want_bead) > 0.01:
			m.append("%s: Sanctum shown bead %.2f, want %.2f" % [tag, bead_s * s.scale.x, want_bead])
		if not is_equal_approx(sanctum.modulate.a, 1.0):
			m.append("%s: the Sanctum overlay must stay opaque, alpha %.3f" % [tag, sanctum.modulate.a])
		if w.scale != Vector2.ONE or Vector2(w.offset_left, w.offset_top) != base_w or w.modulate.a != 0.0:
			m.append("%s: the Weave string must stay put and transparent" % tag)
		if s.z_index <= 0:
			m.append("%s: the zoomed Sanctum string must be raised" % tag)
	_free(env)
	return _done(m)


## D-53: the rope never moves sideways. The pin x is the same at every step of the zoom, in and back.
static func _t_zoom_rope_x_unchanged_during_zoom() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	_to_layout_step(env)
	var s: ThreadString = zoom.get("_s")
	var w: ThreadString = zoom.get("_w")
	var x0 := s.pin_global().x
	if absf(w.pin_global().x - x0) > 0.01:
		m.append("the Weave pin x %.2f differs from the Sanctum pin x %.2f" % [w.pin_global().x, x0])
	zoom.advance(_FRAME)
	for i in 12:
		zoom.advance(0.05)
		if absf(s.pin_global().x - x0) > 0.01:
			m.append("zoom in: the pin x moved to %.2f from %.2f (step %d)" % [s.pin_global().x, x0, i])
			break
	_finish_zoom(env)
	_force(env["vp"])
	if absf(_sanctum_string(env).pin_global().x - x0) > 0.01:
		m.append("the Weave pin x ended at %.2f, want %.2f" % [_sanctum_string(env).pin_global().x, x0])
	(_overlay(env)).call("_on_back_pressed")
	_force(env["vp"])
	zoom.advance(_FRAME)
	var s2: ThreadString = zoom.get("_s")
	for i in 12:
		zoom.advance(0.05)
		if absf(s2.pin_global().x - x0) > 0.01:
			m.append("zoom back: the pin x moved to %.2f from %.2f (step %d)" % [s2.pin_global().x, x0, i])
			break
	_free(env)
	return _done(m)


## D-53: the zoomed Sanctum string has the node count of the Weave string, and at the end every node sits where the Weave node is.
static func _t_zoom_single_rope_no_node_pop() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var before := _sanctum_string(env).rows().size()
	_to_layout_step(env)
	var s: ThreadString = zoom.get("_s")
	var w: ThreadString = zoom.get("_w")
	if before >= w.rows().size():
		m.append("the fixture must hide loose balls on the Sanctum, else this proves nothing (shown %d, Weave %d)" % [before, w.rows().size()])
	zoom.advance(_FRAME)
	if s.rows().size() != w.rows().size() or s.hidden_loose_count() != 0:
		m.append("node count: Sanctum %d (hidden %d), Weave %d" % [s.rows().size(), s.hidden_loose_count(), w.rows().size()])
	zoom.advance(0.598)
	if not zoom.is_zooming():
		m.append("the zoom ended before the last step, the check would read a freed string")
	# The rest layouts: the zoomed Sanctum rest points equal the Weave rest points.
	var rest_s := s.layout_positions()
	var rest_w := w.layout_positions()
	var scale := s.scale.x
	for i in rest_s.size():
		var shown_pt := s.pin_global() + (rest_s[i] - rest_s[0]) * scale
		var want_pt := w.pin_global() + (rest_w[i] - rest_w[0])
		if shown_pt.distance_to(want_pt) > 0.75:
			m.append("rest node %d is at %s after the zoom, the Weave node is at %s" % [i, str(shown_pt), str(want_pt)])
			break
	# The pose the end of the zoom hands over puts the Weave rope where the zoomed one is.
	w.adopt_pose(s.take_pose())
	var shown := s.bead_global_positions()
	var want := w.bead_global_positions()
	if shown.size() != want.size():
		m.append("rope nodes at the end: %d against %d" % [shown.size(), want.size()])
	else:
		for i in shown.size():
			if shown[i].distance_to(want[i]) > 1.5:
				m.append("node %d ends at %s, the Weave node is at %s after the hand-over" % [i, str(shown[i]), str(want[i])])
				break
	_free(env)
	return _done(m)


static func _t_restore_after_finish() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var finished := [0]
	zoom.finished.connect(func() -> void: finished[0] += 1)
	_to_layout_step(env)
	var old: Control = zoom.get("_out")
	var s: ThreadString = zoom.get("_s")
	var w: ThreadString = zoom.get("_w")
	var weave: Control = zoom.get("_weave")
	var base_w := [w.offset_left, w.offset_right, w.offset_top, w.offset_bottom, w.pivot_offset]
	zoom.advance(_FRAME)
	_step(env, 0.3)
	_finish_zoom(env)
	var shield := (env["shell"] as Node).get_node("%ZoomShield") as Control
	if zoom.is_busy() or shield.visible or finished[0] != 1:
		m.append("the zoom must end once and drop the shield")
	if w.scale != Vector2.ONE or [w.offset_left, w.offset_right, w.offset_top, w.offset_bottom, w.pivot_offset] != base_w:
		m.append("the Weave string was not restored")
	if w.modulate.a != 1.0 or weave.modulate.a != 1.0 or w.z_index != 0 or not w.interactive:
		m.append("Weave alpha, z or interactivity not restored")
	if is_instance_valid(old) and old.is_inside_tree():
		m.append("the old overlay is still in the tree")
	if s.scale != Vector2.ONE and is_instance_valid(s) and s.is_inside_tree():
		m.append("the old string was left scaled in the tree")
	if not _is_screen(_overlay(env), _SCREEN_W):
		m.append("the Weave screen must be the active overlay")
	_free(env)
	return _done(m)


static func _t_second_tap_and_rail_ignored_while_busy() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var shell: SanctumShell = env["shell"]
	var ts := _sanctum_string(env)
	var got: Array = []
	_tap(env)
	ts.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	_tap(env)
	if not got.is_empty() or zoom.request({ "type": "weave.enter_rite" }, ThreadZoom.Dir.IN, _overlay(env)):
		m.append("a second tap during the delay must do nothing")
	(shell.get_node("%WeavingButton") as Button).pressed.emit()
	shell.call("_on_overlay_action_requested", { "type": "weave.pick_echo", "echo_id": "x" })
	if not (env["sent"] as Array).is_empty():
		m.append("the rail and the action choke point must drop actions while busy, got %s" % str(_sent_types(env)))
	_step(env, 0.5)
	_force(env["vp"])
	zoom.advance(_FRAME)
	var weave := _overlay(env)
	weave.call("_on_begin_rite_pressed")
	shell.call("_on_overlay_action_requested", { "type": "weave.pick_echo", "echo_id": "x" })
	if _sent_types(env) != ["weave.enter_rite"]:
		m.append("only the route may pass while the zoom runs, got %s" % str(_sent_types(env)))
	weave.call("_on_back_pressed")
	if _sent_types(env) != ["weave.enter_rite"]:
		m.append("Back during the zoom must be ignored, got %s" % str(_sent_types(env)))
	_free(env)
	return _done(m)


static func _t_board_pan_blocked_while_busy() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	if not bool(shell.call("_can_accept_spatial_pointer_input")):
		m.append("the board must take input when no zoom runs")
	_tap(env)
	if bool(shell.call("_can_accept_spatial_pointer_input")):
		m.append("the board must not take input in the delay")
	_into_zoom(env)
	if bool(shell.call("_can_accept_spatial_pointer_input")):
		m.append("the board must not take input during the zoom")
	_finish_zoom(env)
	_free(env)
	return _done(m)


static func _t_reduced_motion() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	StopMarkMotion.reduced = true
	var zoom: ThreadZoom = env["zoom"]
	_tap(env)
	_step(env, 0.1)
	if not (env["sent"] as Array).is_empty():
		m.append("reduced motion: the route must wait for the 120 ms nudge")
	_step(env, 0.04)
	if _sent_types(env) != ["weave.enter_rite"] or zoom.is_busy() or zoom.is_zooming():
		m.append("reduced motion: one route, then no zoom state, got %s busy=%s" % [str(_sent_types(env)), str(zoom.is_busy())])
	if not _is_screen(_overlay(env), _SCREEN_W):
		m.append("reduced motion: the switch must be instant")
	_overlay(env).call("_on_back_pressed")
	if zoom.is_busy() or not _is_screen(_overlay(env), _SCREEN_S):
		m.append("reduced motion: Back must switch at once with no zoom")
	_free(env)
	return _done(m)


static func _t_back_reverse_with_scroll_ease() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var tuning := _tuning()
	_into_zoom(env)
	_finish_zoom(env)
	_force(env["vp"])
	var weave := _overlay(env)
	var sc := weave.call("thread_scroll") as ScrollContainer
	var room := int(sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page)
	if room < 60:
		m.append("fixture has no room to scroll (%d)" % [room])
		_free(env)
		return _done(m)
	var start := mini(room, 300)
	sc.scroll_vertical = start
	_force(env["vp"])
	weave.call("_on_back_pressed")
	if _sent_types(env) != ["weave.enter_rite", "flow.go_state"] or zoom.direction() != ThreadZoom.Dir.BACK or not zoom.is_awaiting_swap() and not zoom.is_zooming():
		m.append("Back must send flow.go_state at once (delay 0) and start the reverse zoom, got %s" % [str(_sent_types(env))])
	_force(env["vp"])
	zoom.advance(_FRAME)
	var sanctum: Control = zoom.get("_sanctum")
	if sc.scroll_vertical != start or not is_equal_approx(zoom.weave_share(), 1.0):
		m.append("the reverse zoom must start at the Weave end with the page where it was")
	zoom.advance(0.3)
	var e: float = tuning.zoom_ease(0.3 / tuning.zoom_seconds)
	if absi(sc.scroll_vertical - roundi(float(start) * (1.0 - e))) > 1:
		m.append("scroll %d at half time, want %d (eased to the top)" % [sc.scroll_vertical, roundi(float(start) * (1.0 - e))])
	if absf(zoom.weave_share() - (1.0 - e)) > 0.001 or absf((zoom.get("_weave") as Control).modulate.a - tuning.zoom_weave_alpha(1.0 - e)) > 0.001:
		m.append("the Weave overlay must fade out with the share")
	_step(env, 1.0)
	if zoom.is_busy() or not _is_screen(_overlay(env), _SCREEN_S) or _sanctum_string(env).scale != Vector2.ONE:
		m.append("Back must end on a restored Sanctum screen")
	_free(env)
	return _done(m)


static func _t_modal_at_delay_end() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	_tap(env)
	_step(env, 0.2)
	var modal := Control.new()
	modal.add_to_group(ModalHost.BLOCKING_GROUP)
	(env["vp"] as Node).add_child(modal)
	_step(env, 0.25)
	if _sent_types(env) != ["weave.enter_rite"]:
		m.append("a modal at the delay end must still route once, got %s" % str(_sent_types(env)))
	if zoom.is_busy() or zoom.is_zooming() or not _is_screen(_overlay(env), _SCREEN_W):
		m.append("a modal at the delay end: no zoom, the screen switches at once")
	_free(env)
	return _done(m)


static func _t_layout_change_and_hide_finish_cleanly() -> Dictionary:
	var m: Array = []
	# in the delay: the route is sent, no zoom
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var shell: SanctumShell = env["shell"]
	var zoom: ThreadZoom = env["zoom"]
	_tap(env)
	_step(env, 0.1)
	shell.set_layout(_layout(env["size"]))
	if _sent_types(env) != ["weave.enter_rite"] or zoom.is_busy():
		m.append("a layout change in the delay must send the route once and end the zoom")
	_free(env)
	# in the zoom: jump to the end state
	env = _make()
	shell = env["shell"]
	zoom = env["zoom"]
	_into_zoom(env)
	var w: ThreadString = zoom.get("_w")
	_step(env, 0.2)
	shell.set_layout(_layout(Vector2i(1920, 1080)))
	if zoom.is_busy() or w.scale != Vector2.ONE or w.modulate.a != 1.0 or not w.interactive or not _is_screen(_overlay(env), _SCREEN_W):
		m.append("a layout change mid-zoom must end it with every value restored")
	if absf((_overlay(env) as Control).modulate.a - 1.0) > 0.0001:
		m.append("the Weave overlay alpha must be 1 after a layout change")
	_free(env)
	# hide mid-zoom
	env = _make()
	shell = env["shell"]
	zoom = env["zoom"]
	_into_zoom(env)
	_step(env, 0.2)
	shell.hide()
	if zoom.is_busy():
		m.append("hiding the shell mid-zoom must end the zoom")
	_free(env)
	return _done(m)


static func _t_held_snapshot_latest_wins() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var shell: SanctumShell = env["shell"]
	_into_zoom(env)
	_step(env, 0.1)
	shell.set_snapshot(_weave_snap("thread.t.1"))
	shell.set_snapshot(_weave_snap("thread.t.2"))
	var w := zoom.get("_w") as ThreadString
	if w.row_for(1).marker() != ThreadSlotItem.MARK_NONE or w.row_for(2).marker() != ThreadSlotItem.MARK_NONE:
		m.append("a snapshot during the zoom must wait for its end")
	_finish_zoom(env)
	if w.row_for(2).marker() != ThreadSlotItem.MARK_SELECTED or w.row_for(1).marker() != ThreadSlotItem.MARK_NONE:
		m.append("the latest held snapshot must win at the end")
	_free(env)
	return _done(m)


static func _t_swap_timeout() -> Dictionary:
	var m: Array = []
	var env := _make(false)
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	_tap(env)
	_step(env, 0.5)
	if _sent_types(env) != ["weave.enter_rite"] or not zoom.is_awaiting_swap():
		m.append("the route must be sent and the zoom must wait for the swap")
	_step(env, 0.9)
	if not zoom.is_awaiting_swap():
		m.append("the zoom must still wait at 0.9 s")
	_step(env, 0.2)
	var shield := (env["shell"] as Node).get_node("%ZoomShield") as Control
	if zoom.is_busy() or shield.visible or not _is_screen(_overlay(env), _SCREEN_S) or not _sanctum_string(env).interactive:
		m.append("after the swap timeout the zoom must end and leave the Sanctum usable")
	if _sent_types(env) != ["weave.enter_rite"]:
		m.append("the timeout must not send a second action")
	_free(env)
	return _done(m)


static func _t_unexpected_snapshot_type() -> Dictionary:
	var m: Array = []
	var env := _make(false)
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	_tap(env)
	_step(env, 0.5)
	(env["shell"] as SanctumShell).set_snapshot(_sanctum_snap())
	if zoom.is_busy() or not _is_screen(_overlay(env), _SCREEN_S) or not _sanctum_string(env).interactive:
		m.append("a snapshot of another type must end the zoom and refresh the old screen in place")
	_free(env)
	return _done(m)


static func _t_rail_weaving_button_stays_instant() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	(( env["shell"] as Node).get_node("%WeavingButton") as Button).pressed.emit()
	if _sent_types(env) != ["weave.enter_rite"] or zoom.is_busy() or zoom.is_zooming():
		m.append("the rail button must send the action at once with no zoom, got %s" % str(_sent_types(env)))
	if not _is_screen(_overlay(env), _SCREEN_W):
		m.append("the rail button must switch the screen at once")
	_free(env)
	return _done(m)


static func _t_zero_thread_tap_routes() -> Dictionary:
	var m: Array = []
	var env := _make(true, Vector2i(1280, 720), _sanctum_snap([], true))
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var ts := _sanctum_string(env)
	if not ts.tap_enabled():
		m.append("D-51: tap_enabled must be true with no held Threads")
	_tap(env)
	_step(env, 0.5)
	if _sent_types(env) != ["weave.enter_rite"] or (env["sent"][0] as Dictionary).has("disabled"):
		m.append("D-51: a tap with no Threads must route, without the disabled flag, got %s" % str(env["sent"]))
	_free(env)
	return _done(m)


static func _t_press_during_zoom_ignored() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	_into_zoom(env)
	_step(env, 0.2)
	var w := zoom.get("_w") as ThreadString
	var s := zoom.get("_s") as ThreadString
	var shield := (env["shell"] as Node).get_node("%ZoomShield") as Control
	var presses: Array = []
	w.bead_pressed.connect(func(key: int, _state: StringName) -> void: presses.append(key))
	var taps: Array = []
	s.action_requested.connect(func(a: Dictionary) -> void: taps.append(a))
	_press(w, w.hit_rect(2).get_center())
	_press(s, Vector2(s.size.x * 0.5, 2.0))
	_press(w, w.hit_rect(2).get_center(), false)
	if not presses.is_empty() or not taps.is_empty() or w.interactive or s.interactive:
		m.append("a press during the zoom must do nothing (beads %d, taps %d)" % [presses.size(), taps.size()])
	if not shield.visible or shield.mouse_filter != Control.MOUSE_FILTER_STOP:
		m.append("the shield must be visible and stop the mouse during the zoom")
	_free(env)
	return _done(m)


static func _t_press_on_first_frame_after_finish() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	_into_zoom(env)
	var w := zoom.get("_w") as ThreadString
	var old: Control = zoom.get("_out")
	var s := zoom.get("_s") as ThreadString
	zoom.advance(1.0)
	_force(env["vp"])
	if zoom.is_busy():
		m.append("the zoom must be over")
	var presses: Array = []
	w.bead_pressed.connect(func(key: int, _state: StringName) -> void: presses.append(key))
	var centre := w.hit_rect(2).get_center()
	# the press must land on the real Weave string at its rest layout
	if w.get_global_transform().get_scale() != Vector2.ONE:
		m.append("the Weave string must be unscaled at the hand-off")
	_press(w, centre)
	if presses != [2] or _sent_types(env).back() != "weave.select_thread":
		m.append("the first press after the zoom must select the bead, got %s / %s" % [str(presses), str(_sent_types(env))])
	if is_instance_valid(old) and old.is_inside_tree() or (is_instance_valid(s) and s.is_inside_tree() and not _is_screen(s.owner, _SCREEN_W)):
		m.append("the zoomed copy must be out of the tree at the hand-off (no double hit)")
	_free(env)
	return _done(m)


static func _t_handoff_keeps_selection() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	_into_zoom(env)
	(env["shell"] as SanctumShell).set_snapshot(_weave_snap("thread.t.3"))
	_finish_zoom(env)
	var weave := _overlay(env)
	var w := weave.call("thread_string") as ThreadString
	var begin := weave.find_child("BeginRiteButton", true, false) as Button
	if w.row_for(3).marker() != ThreadSlotItem.MARK_SELECTED or not begin.disabled:
		m.append("a selection that arrived during the zoom must show after the hand-off, and Begin still needs an Echo (D-52)")
	var tag := w.find_child("NameTag", true, false) as Label
	if not tag.visible:
		m.append("the name tag must show after the hand-off")
	if w.is_rope_asleep():
		m.append("the swing must go on after the hand-off")
	w.advance(_FRAME)
	_free(env)
	return _done(m)


static func _t_back_clears_selection_at_start() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	_into_zoom(env)
	_finish_zoom(env)
	(env["shell"] as SanctumShell).set_snapshot(_weave_snap("thread.t.2"))
	var weave := _overlay(env)
	var w := weave.call("thread_string") as ThreadString
	if w.row_for(2).marker() != ThreadSlotItem.MARK_SELECTED:
		m.append("fixture: the bead must be selected before Back")
	weave.call("_on_back_pressed")
	if w.row_for(2).marker() != ThreadSlotItem.MARK_NONE or (w.find_child("NameTag", true, false) as Label).visible:
		m.append("Back must clear the selection mark and the name tag at its start")
	_free(env)
	return _done(m)


## D-52: the string is in the Weave screen from the first frame (no pick needed), so the zoom finds its target at once.
static func _t_target_string_visible_on_first_step() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	_into_zoom(env)
	var zoom: ThreadZoom = env["zoom"]
	var w: ThreadString = zoom.get("_w")
	if not zoom.is_zooming() or w == null:
		m.append("no zoom target on the first step")
	else:
		var view := Rect2(Vector2.ZERO, Vector2(env["size"]))
		if not w.is_visible_in_tree() or w.rows().size() != 12:
			m.append("the Weave string is hidden or empty on the first step (%d rows)" % [w.rows().size()])
		elif not view.encloses(Rect2(w.pin_global(), Vector2.ONE)):
			m.append("the Weave pin %s is outside the view" % [str(w.pin_global())])
	_free(env)
	return _done(m)


## Back zooms out only in `select` with the string visible. In `invitation` it is an instant switch.
static func _t_back_zooms_only_in_select() -> Dictionary:
	var m: Array = []
	for phase in ["select", "invitation"]:
		var env := _make()
		if env.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		_into_zoom(env)
		_finish_zoom(env)
		_force(env["vp"])
		if phase == "invitation":
			(env["shell"] as SanctumShell).set_snapshot(_weave_snap("thread.t.1", "invitation"))
			_force(env["vp"])
		var zoom: ThreadZoom = env["zoom"]
		_overlay(env).call("_on_back_pressed")
		var zoomed: bool = zoom.is_busy() and zoom.direction() == ThreadZoom.Dir.BACK
		if (phase == "select") != zoomed:
			m.append("%s: Back zoom is %s" % [phase, str(zoomed)])
		if _sent_types(env).back() != "flow.go_state":
			m.append("%s: Back must send flow.go_state, got %s" % [phase, str(_sent_types(env))])
		if phase == "invitation" and (zoom.is_busy() or not _is_screen(_overlay(env), _SCREEN_S)):
			m.append("invitation: Back must switch to the Sanctum at once")
		_free(env)
	return _done(m)


## One reading of the cards during the zoom. sanctum_a is the highest alpha of the faded Sanctum cards.
static func _reading(zoom: ThreadZoom) -> Dictionary:
	var sanctum_a := 0.0
	for card in (zoom.get("_fade_cards") as Array):
		sanctum_a = maxf(sanctum_a, (card as Control).modulate.a)
	var slide := zoom.get("_slide_card") as Control
	return { "w": zoom.weave_share(), "sanctum_a": sanctum_a, "weave_a": (zoom.get("_weave") as Control).modulate.a,
			"ase_y": slide.position.y, "ase_end": slide.get_global_rect().end.y, "scale": (zoom.get("_s") as ThreadString).scale.x }


## Reads `count` frames from the zoom start, spread over the whole zoom (the last one just before the end).
static func _sample(env: Dictionary, count: int) -> Array:
	var zoom: ThreadZoom = env["zoom"]
	var step := (_tuning().zoom_seconds - 0.02) / float(count - 1)
	var out: Array = []
	for i in count:
		out.append(_reading(zoom))
		if i < count - 1:
			zoom.advance(step)
	return out


static func _into_back(env: Dictionary) -> void:
	_into_zoom(env)
	_finish_zoom(env)
	_force(env["vp"])
	_overlay(env).call("_on_back_pressed")
	_force(env["vp"])
	(env["zoom"] as ThreadZoom).advance(_FRAME)


static func _ghosting(frames: Array) -> String:
	var seen_sanctum := false
	var seen_weave := false
	var ghost := _tuning().zoom_ghost_alpha
	for i in frames.size():
		var f: Dictionary = frames[i]
		seen_sanctum = seen_sanctum or float(f["sanctum_a"]) > 0.95
		seen_weave = seen_weave or float(f["weave_a"]) > 0.95
		if float(f["sanctum_a"]) > ghost and float(f["weave_a"]) > ghost:
			return "frame %d shows both (Sanctum %.2f, Weave %.2f)" % [i, float(f["sanctum_a"]), float(f["weave_a"])]
	if not seen_sanctum or not seen_weave:
		return "the sample never saw both cards at full alpha, the check proves nothing"
	return ""


static func _t_zoom_no_card_ghosting_in() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	_into_zoom(env)
	var frames := _sample(env, 20)
	var why := _ghosting(frames)
	if why != "":
		m.append("in: " + why)
	if float(frames[0]["sanctum_a"]) < 0.999 or float(frames[0]["weave_a"]) > 0.001:
		m.append("in: the first frame must show the Sanctum cards only")
	_free(env)
	return _done(m)


static func _t_zoom_no_card_ghosting_back() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	_into_back(env)
	var frames := _sample(env, 20)
	var why := _ghosting(frames)
	if why != "":
		m.append("back: " + why)
	if float(frames[0]["weave_a"]) < 0.999 or float(frames[0]["sanctum_a"]) > 0.001:
		m.append("back: the first frame must show the Weave card only")
	_free(env)
	return _done(m)


static func _t_zoom_fade_shares_do_not_overlap() -> Dictionary:
	var t := _tuning()
	var m: Array = []
	if t.zoom_sanctum_fade_share + t.zoom_weave_fade_share > 1.0:
		m.append("the two fade shares add up to %.2f, above 1" % [t.zoom_sanctum_fade_share + t.zoom_weave_fade_share])
	for i in 101:
		var w := float(i) / 100.0
		if t.zoom_sanctum_alpha(w) > t.zoom_ghost_alpha and t.zoom_weave_alpha(w) > t.zoom_ghost_alpha:
			m.append("both cards above 0.05 at w = %.2f" % w)
			break
	return _done(m)


static func _t_zoom_ase_card_slides_in_and_back() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var frames := []
	_into_zoom(env)
	frames = _sample(env, 20)
	if float(frames[0]["ase_end"]) <= 0.0:
		m.append("in: the Ase card must start on screen (bottom edge %.1f)" % float(frames[0]["ase_end"]))
	if float(frames[19]["ase_end"]) > 1.0:
		m.append("in: the Ase card must end off the top of the screen (bottom edge %.1f)" % float(frames[19]["ase_end"]))
	for i in range(1, frames.size()):
		if float(frames[i]["ase_y"]) > float(frames[i - 1]["ase_y"]) + 0.001:
			m.append("in: the Ase card moved down at frame %d" % i)
			break
	_free(env)
	env = _make()
	_into_back(env)
	frames = _sample(env, 20)
	if float(frames[0]["ase_end"]) > 1.0:
		m.append("back: the Ase card must start off the top (bottom edge %.1f)" % float(frames[0]["ase_end"]))
	if float(frames[19]["ase_end"]) <= 0.0:
		m.append("back: the Ase card must end on screen")
	for i in range(1, frames.size()):
		if float(frames[i]["ase_y"]) < float(frames[i - 1]["ase_y"]) - 0.001:
			m.append("back: the Ase card moved up at frame %d" % i)
			break
	var base: float = (env["zoom"] as ThreadZoom).get("_slide_base")
	var card := (env["zoom"] as ThreadZoom).get("_slide_card") as Control
	_finish_zoom(env)
	if absf(card.position.y - base) > 0.01 or absf(card.modulate.a - 1.0) > 0.001:
		m.append("back: the Ase card must end at its own place (y %.2f, base %.2f)" % [card.position.y, base])
	_free(env)
	return _done(m)


static func _t_zoom_ase_card_restored_on_finish_now() -> Dictionary:
	var m: Array = []
	for dir_back in [false, true]:
		var env := _make()
		if env.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var zoom: ThreadZoom = env["zoom"]
		if dir_back:
			_into_back(env)
		else:
			_into_zoom(env)
		_step(env, 0.25)
		var card := zoom.get("_slide_card") as Control
		var fade := zoom.get("_fade_cards") as Array
		var base: float = zoom.get("_slide_base")
		if absf(card.position.y - base) < 5.0:
			m.append("dir_back=%s: the Ase card was not moved before the interruption, the check proves nothing" % dir_back)
		zoom.finish_now()
		if absf(card.position.y - base) > 0.01:
			m.append("dir_back=%s: finish_now left the Ase card at y %.2f, base %.2f" % [dir_back, card.position.y, base])
		for c in fade:
			if absf((c as Control).modulate.a - 1.0) > 0.001:
				m.append("dir_back=%s: finish_now left a Sanctum card at alpha %.2f" % [dir_back, (c as Control).modulate.a])
				break
		if absf((_overlay(env) as Control).modulate.a - 1.0) > 0.001:
			m.append("dir_back=%s: the shown overlay is not at alpha 1" % dir_back)
		_free(env)
	return _done(m)


static func _t_zoom_reduced_motion_no_slide() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var card := _overlay(env).call("zoom_slide_card") as Control
	var base := card.position.y
	StopMarkMotion.reduced = true
	_tap(env)
	for i in 30:
		zoom.advance(_FRAME)
		if absf(card.position.y - base) > 0.001 or zoom.get("_slide_card") != null:
			m.append("reduced motion: the Ase card moved or the zoom took it (frame %d)" % i)
			break
	if zoom.is_zooming() or not _is_screen(_overlay(env), _SCREEN_W):
		m.append("reduced motion: the switch must be instant after the nudge")
	_free(env)
	return _done(m)


static func _t_zoom_reveal_fades_extras() -> Dictionary:
	var m: Array = []
	var env := _make()
	if env.is_empty():
		return { "ok": false, "error": "fixture host missing" }
	var zoom: ThreadZoom = env["zoom"]
	var share: float = _tuning().zoom_reveal_share
	_to_layout_step(env)
	zoom.advance(_FRAME)
	var s: ThreadString = zoom.get("_s")
	var order: Array = s.get("_order")
	var from: int = s.get("_extra_from")
	var tassel := s.get("_tassel") as Sprite2D
	if from < 0 or from >= order.size():
		m.append("the fixture has no extra loose balls (from %d of %d)" % [from, order.size()])
	else:
		zoom.call("_apply", 0.1)
		if (order[from] as Control).modulate.a >= 0.99 or tassel.modulate.a >= 0.99:
			m.append("at w 0.1 the extra ball (%.2f) and the tassel (%.2f) must be below 1" % [(order[from] as Control).modulate.a, tassel.modulate.a])
		if (order[0] as Control).modulate.a < 0.99:
			m.append("a bead that is always shown must stay at alpha 1")
		zoom.call("_apply", share)
		if (order[from] as Control).modulate.a < 0.999 or tassel.modulate.a < 0.999:
			m.append("at the reveal end the extra ball and the tassel must be at alpha 1")
	_free(env)
	return _done(m)


## Panels the Sanctum can have open at the tap. The Institutions overlay opens through its own method; the others are set visible.
const _OPEN_PANELS := ["InstitutionsOverlay", "InstitutionDetailPanel", "EchoAssignPicker", "EffectDetailPanel", "CompanionInvite"]


## QA F1 (D-54 addendum): a panel open at the zoom start fades with the cards, and every exit puts it back as it was.
static func _t_zoom_open_panels_fade_with_cards() -> Dictionary:
	var m: Array = []
	var ghost := _tuning().zoom_ghost_alpha
	for exit in ["finished", "finish_now"]:
		var env := _make()
		if env.is_empty():
			return { "ok": false, "error": "fixture host missing" }
		var screen := _overlay(env)
		screen.call("show_institutions_panel")
		var panels: Array[Control] = []
		for n in _OPEN_PANELS:
			var p := screen.find_child(n, true, false) as Control
			p.visible = true
			panels.append(p)
		panels[-1].modulate.a = 0.8
		var start: Array[float] = []
		for p in panels:
			start.append(p.modulate.a)
		_into_zoom(env)
		var zoom: ThreadZoom = env["zoom"]
		var weave := zoom.get("_weave") as Control
		var seen_open := false
		var steps := 20
		var step_seconds := (_tuning().zoom_seconds - 0.02) / float(steps - 1)
		for i in steps:
			var top := 0.0
			for p in panels:
				top = maxf(top, p.modulate.a)
			seen_open = seen_open or top > 0.5
			if exit == "finished" and top > ghost and weave.modulate.a > ghost:
				m.append("frame %d: a Sanctum panel is at alpha %.2f while the Weave card is at %.2f" % [i, top, weave.modulate.a])
				break
			if exit == "finish_now" and i == 6:
				break
			zoom.advance(step_seconds)
		if not seen_open:
			m.append("%s: no panel was above 0.5 at the start, the check proves nothing" % exit)
		if exit == "finish_now":
			zoom.finish_now()
		else:
			_finish_zoom(env)
		for i in panels.size():
			var p := panels[i]
			if absf(p.modulate.a - start[i]) > 0.001 or not p.visible:
				m.append("%s: %s ended at alpha %.2f (visible %s), it started at %.2f" % [exit, p.name, p.modulate.a, str(p.visible), start[i]])
		_free(env)
	return _done(m)


## The Sanctum string size before a zoom and after it, for three ways to end: a full cycle, finish_now in the zoom in, finish_now in Back.
## No layout pass runs after the end, as in the game: the end state itself must be right.
static func _t_zoom_rope_size_restored_after_cycle() -> Dictionary:
	var m: Array = []
	for size in [Vector2i(1280, 720), Vector2i(960, 540)]:
		for variant in ["full", "finish_now_in", "finish_now_back"]:
			var env := _make(true, size)
			if env.is_empty():
				return { "ok": false, "error": "fixture host missing" }
			var zoom: ThreadZoom = env["zoom"]
			var before := _sanctum_string(env).get_global_rect().size
			_into_zoom(env)
			if variant == "finish_now_in":
				_step(env, 0.25)
				zoom.finish_now()
			else:
				_finish_zoom(env)
			_force(env["vp"])
			_overlay(env).call("_on_back_pressed")
			_force(env["vp"])
			zoom.advance(_FRAME)
			if variant == "finish_now_back":
				_step(env, 0.25)
				zoom.finish_now()
			else:
				_finish_zoom(env)
			var after := _sanctum_string(env).get_global_rect().size
			if not _is_screen(_overlay(env), _SCREEN_S):
				m.append("%s %s: the Sanctum is not shown at the end" % [str(size), variant])
			elif before.distance_to(after) > 0.5:
				m.append("%s %s: the rope was %s before and is %s after" % [str(size), variant, str(before), str(after)])
			_free(env)
	return _done(m)
