class_name BoardCameraShakeTests
extends RefCounted

# V2-STAGE-010 U7 (D-119): the generic shake of BoardCameraController and the pure maths of ImpactShake. Suite: board_camera.shake.
# A bare camera in a SubViewport of the logical size. Values are NOT the defaults, so a mistyped key fails.

const M := { "seconds": 0.3, "cycles": 2.5, "decay": 5.0, "delay": 0.06 }
const DT := 0.01


static func register(runner: CoreTestRunner) -> void:
	var t := BoardCameraShakeTests
	runner.register_test("board_camera.shake/pose_zero_before_delay_and_after_end", Callable(t, "_t_pose_edges"))
	runner.register_test("board_camera.shake/first_swing_against_direction_then_recoil", Callable(t, "_t_sign"))
	runner.register_test("board_camera.shake/amplitude_floor_and_cap_at_540_and_1080", Callable(t, "_t_clamp"))
	runner.register_test("board_camera.shake/deterministic_jitter_within_bounds", Callable(t, "_t_determinism"))
	runner.register_test("board_camera.shake/offset_zero_after_end_and_cancel", Callable(t, "_t_reset"))
	runner.register_test("board_camera.shake/position_never_written_follow_unchanged", Callable(t, "_t_position"))
	runner.register_test("board_camera.shake/zoom_divides_offset_and_view_moves_in_screen_px", Callable(t, "_t_zoom"))
	runner.register_test("board_camera.shake/reduced_motion_no_shake", Callable(t, "_t_reduced"))
	runner.register_test("board_camera.shake/overlap_larger_remaining_wins_never_sums", Callable(t, "_t_overlap"))
	runner.register_test("board_camera.shake/drag_during_shake_moves_position_only", Callable(t, "_t_drag"))
	runner.register_test("board_camera.shake/fallback_defaults_match_balance_ui_camera_shake", Callable(t, "_t_defaults"))


static func _mount(h: int = 720) -> Array:
	var host := (Engine.get_main_loop() as SceneTree).current_scene.get_node("UISnapshotRenderer")
	var vp := SubViewport.new()
	vp.size = Vector2i(roundi(h * 16.0 / 9.0), h)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(vp)
	var cam := BoardCameraController.new()
	vp.add_child(cam)
	cam.make_current()
	return [vp, cam]


static func _track(cam: BoardCameraController, steps: int) -> Array:
	var out: Array = []
	for i in steps:
		cam._process(DT)
		out.append(cam.offset)
	return out


static func _done(m: Array, ok: bool, error: String) -> Dictionary:
	m[0].free()
	return { "ok": ok, "error": error }


static func _t_pose_edges() -> Dictionary:
	var e: Array[String] = []
	if ImpactShake.pose(0.0, 0.3, 0.06, 5.0, 2.5) != 0.0 or ImpactShake.pose(0.06, 0.3, 0.06, 5.0, 2.5) != 0.0:
		e.append("pose must be 0 up to the delay")
	if ImpactShake.pose(0.36, 0.3, 0.06, 5.0, 2.5) != 0.0 or ImpactShake.pose(0.5, 0.3, 0.06, 5.0, 2.5) != 0.0:
		e.append("pose must be exactly 0 at tau >= 1")
	var mid := ImpactShake.pose(0.06 + 0.03, 0.3, 0.06, 5.0, 2.5)
	if not (absf(mid - exp(-0.5) * sin(TAU * 0.25)) < 0.0001):
		e.append("pose at tau 0.1 = exp(-0.5) sin(PI/2), got %f" % mid)
	return { "ok": e.is_empty(), "error": ", ".join(e) }


## The view moves against the hit first (offset = -dir * A * s, s > 0 first), then recoils at least once.
static func _t_sign() -> Dictionary:
	var m := _mount()
	var cam := m[1] as BoardCameraController
	cam.shake(M, "sign", 1.0, Vector2.RIGHT)
	var tr := _track(cam, 40)
	var first := Vector2.ZERO
	var changes := 0
	var last_sign := 0.0
	for o: Vector2 in tr:
		if o.x != 0.0:
			if first == Vector2.ZERO:
				first = o
			var sg := signf(o.x)
			if last_sign != 0.0 and sg != last_sign:
				changes += 1
			last_sign = sg
	return _done(m, first.x < 0.0 and changes >= 1, "first swing %s (want x < 0), sign changes %d (want >= 1)" % [first, changes])


static func _t_clamp() -> Dictionary:
	var e: Array[String] = []
	if not (is_equal_approx(ImpactShake.amplitude_px(540, 0.016, 6, 18), 8.64) and is_equal_approx(ImpactShake.amplitude_px(1080, 0.016, 6, 18), 17.28)):
		e.append("share x height at 540 and 1080")
	var cfg := { "amplitude_share": 0.02, "amplitude_floor_px": 13.0, "amplitude_cap_px": 15.0, "jitter_amplitude_share": 0.05, "jitter_angle_degrees": 4.0 }
	for c in [[540, 13.0], [1080, 15.0]]:
		var m := _mount(c[0])
		var cam := m[1] as BoardCameraController
		cam.shake_cfg = cfg
		cam.shake(M, "clamp", 1.0, Vector2.RIGHT)
		var j := ImpactShake.jitter("clamp", cfg)
		var want := minf(float(c[1]) * j.x, 15.0)
		var got := (cam.get("_shake_vec") as Vector2).length()
		m[0].free()
		if absf(got - want) > 0.001:
			e.append("height %d: amplitude %.3f (want %.3f: %s, never above cap 15)" % [c[0], got, want, "floor 13" if c[0] == 540 else "cap 15"])
	return { "ok": e.is_empty(), "error": ", ".join(e) }


static func _t_determinism() -> Dictionary:
	var tracks := []
	for key in ["burning|2|1|4|3", "burning|2|1|4|3", "binding|2|1|4|3"]:
		var m := _mount()
		var cam := m[1] as BoardCameraController
		cam.shake(M, key, 1.0, Vector2.RIGHT)
		tracks.append(_track(cam, 36))
		m[0].free()
	var cfg := { "jitter_amplitude_share": 0.07, "jitter_angle_degrees": 6.0 }
	var bounded := true
	for i in 200:
		var j := ImpactShake.jitter("k%d" % i, cfg)
		bounded = bounded and absf(j.x - 1.0) <= 0.07 + 1e-6 and absf(rad_to_deg(j.y)) <= 6.0 + 1e-6
	var ok: bool = tracks[0] == tracks[1] and tracks[0] != tracks[2] and bounded
	return { "ok": ok, "error": "same key same track %s, other key differs %s, jitter in bounds %s" % [tracks[0] == tracks[1], tracks[0] != tracks[2], bounded] }


static func _t_reset() -> Dictionary:
	var m := _mount()
	var cam := m[1] as BoardCameraController
	cam.shake(M, "end", 1.0, Vector2.RIGHT)
	_track(cam, 36)
	var ended := cam.offset == Vector2.ZERO and not cam.is_shaking()
	cam.shake(M, "cancel", 1.0, Vector2.RIGHT)
	_track(cam, 10)
	var had := cam.offset != Vector2.ZERO
	cam.cancel_shake()
	var cancelled := cam.offset == Vector2.ZERO and not cam.is_shaking()
	return _done(m, ended and had and cancelled, "after end zero %s; mid offset %s; after cancel zero %s" % [ended, had, cancelled])


## Twin cameras follow the same target; one shakes. Their positions stay identical every frame.
static func _t_position() -> Dictionary:
	var a := _mount()
	var b := _mount()
	var ca := a[1] as BoardCameraController
	var cb := b[1] as BoardCameraController
	for c: BoardCameraController in [ca, cb]:
		c.configure_bounds(Vector2(4000, 4000))
		c.follow_party()
		c.set_follow_target_local(Vector2(300, 120))
	ca.shake(M, "pos", 1.0, Vector2.RIGHT)
	var same := true
	var shook := false
	for i in 36:
		ca._process(DT)
		cb._process(DT)
		same = same and ca.position == cb.position
		shook = shook or ca.offset != Vector2.ZERO
	var free_cam := _mount()
	var cf := free_cam[1] as BoardCameraController
	cf.position = Vector2(17, -9)
	cf.shake(M, "pos", 1.0, Vector2.RIGHT)
	_track(cf, 36)
	var unmoved := cf.position == Vector2(17, -9)
	a[0].free()
	b[0].free()
	free_cam[0].free()
	return { "ok": same and shook and unmoved, "error": "follow identical %s, shook %s, FREE position unmoved %s" % [same, shook, unmoved] }


## offset is world units: zoom 2 halves it, so the picture moves the same screen px. The canvas transform proves it.
static func _t_zoom() -> Dictionary:
	var offs := []
	var shifts := []
	for z in [1.0, 2.0]:
		var m := _mount()
		var cam := m[1] as BoardCameraController
		cam.zoom = Vector2(z, z)
		cam.force_update_scroll()
		var before := (m[0] as SubViewport).canvas_transform.origin
		cam.shake(M, "zoom", 1.0, Vector2.RIGHT)
		_track(cam, 9)
		cam.force_update_scroll()
		offs.append(cam.offset)
		shifts.append((m[0] as SubViewport).canvas_transform.origin - before)
		m[0].free()
	var halved: bool = (offs[0] as Vector2).is_equal_approx(offs[1] * 2.0) and offs[0] != Vector2.ZERO
	var same_px: bool = (shifts[0] as Vector2).is_equal_approx(shifts[1]) and (shifts[0] as Vector2).is_equal_approx(-(offs[0] as Vector2))
	return { "ok": halved and same_px, "error": "offsets %s (zoom 1, 2), canvas shifts %s (want equal, = -offset at zoom 1)" % [offs, shifts] }


static func _t_reduced() -> Dictionary:
	var m := _mount()
	var cam := m[1] as BoardCameraController
	StopMarkMotion.reduced = true
	cam.shake(M, "reduced", 1.0, Vector2.RIGHT)
	var tr := _track(cam, 20)
	StopMarkMotion.reduced = false
	var still := tr.all(func(o: Vector2) -> bool: return o == Vector2.ZERO) and not cam.is_shaking()
	return _done(m, still, "reduced motion must give no offset")


## Larger remaining amplitude wins; a weaker shake during a strong one is ignored; nothing sums above the cap.
static func _t_overlap() -> Dictionary:
	var m := _mount(1080)
	var cam := m[1] as BoardCameraController
	cam.shake(M, "big", 1.0, Vector2.RIGHT)
	_track(cam, 8)
	var big_vec: Vector2 = cam.get("_shake_vec")
	cam.shake(M, "small", 0.3, Vector2.DOWN)
	var kept: bool = cam.get("_shake_vec") == big_vec
	_track(cam, 20)
	cam.shake(M, "late", 0.3, Vector2.DOWN)
	var replaced: bool = cam.get("_shake_vec") != big_vec
	var peak := 0.0
	var m0 := M.duplicate()
	m0["delay"] = 0.0
	for i in 30:
		cam.shake(m0, "spam%d" % i, 1.0, Vector2.RIGHT)
		for j in 5:
			cam._process(DT)
			peak = maxf(peak, cam.offset.length())
	var ok: bool = kept and replaced and peak <= 18.0 + 0.001
	return _done(m, ok, "weak shake ignored %s, late shake replaces %s, peak %.2f (cap 18)" % [kept, replaced, peak])


static func _t_drag() -> Dictionary:
	var m := _mount()
	var cam := m[1] as BoardCameraController
	cam.configure_bounds(Vector2(4000, 4000))
	cam.zoom = Vector2(2, 2)
	cam.shake(M, "drag", 1.0, Vector2.RIGHT)
	_track(cam, 10)
	var off := cam.offset
	cam.drag_pan(Vector2(40, 0))
	var ok := cam.position.is_equal_approx(Vector2(-20, 0)) and cam.offset == off and cam.is_shaking()
	return _done(m, ok, "drag at zoom 2 moves position by -20 (got %s) and leaves the offset %s (was %s)" % [cam.position, cam.offset, off])


## The balance block reaches the camera through the snapshot. DEFAULTS is only the fallback, so it must still equal the block.
static func _t_defaults() -> Dictionary:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var block: Dictionary = raw["data"]["ui"]["camera_shake"]
	var ok := block.size() == ImpactShake.DEFAULTS.size()
	for key in ImpactShake.DEFAULTS:
		ok = ok and block.has(key) and is_equal_approx(float(block[key]), float(ImpactShake.DEFAULTS[key]))
	return { "ok": ok, "error": "data.ui.camera_shake %s must equal ImpactShake.DEFAULTS %s" % [block, ImpactShake.DEFAULTS] }
