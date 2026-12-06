# res://tests/RopeSimTests.gd
# RopeSim (ui/components/thread/RopeSim.gd). Pure, no scene, no save.
# Most expectations are properties (pinned top, sleep, scale covariance, sway sign and centre); one golden vector is recorded.

class_name RopeSimTests
extends RefCounted

const _TUNING := preload("res://assets/ui/thread/thread_rope_tuning.tres")
const _TOP := Vector2(200.0, 40.0)
const _SEG := 36.0
const _COUNT := 12
const _FRAME := 1.0 / 60.0
const _SOURCE := "res://ui/components/thread/RopeSim.gd"


static func register(runner: CoreTestRunner) -> void:
	var names := ["identical_inputs", "top_never_moves", "sleeps_after_tap", "tap_moves_lower_more", "drag_follows_and_release_sleeps",
		"reduced_motion_no_swing", "step_clamp", "one_step_per_step_time", "tug_holds_offset", "reset_and_wake",
		"scripted_600_steps", "no_random_or_clock_calls", "bend_matters", "settle_pull_matters", "scale_covariance",
		"sway_sign", "sway_centre", "node_mass", "set_segment_length", "set_segment_length_asleep", "bad_index_and_copy", "golden_scripted_run",
		"pose_roundtrip", "pose_scaled_by_segment_ratio", "pose_unequal_counts_tassel_to_tassel"]
	for n in names:
		runner.register_test("rope_sim/" + n, Callable(RopeSimTests, "_t_" + n))


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _sim(count := _COUNT) -> RopeSim:
	var s := RopeSim.new()
	s.configure(_TUNING.rope_params())
	s.build(_TOP, _SEG, count)
	return s


static func _same(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i] != b[i]:
			return false
	return true


static func _run_until_asleep(s: RopeSim, max_frames: int) -> int:
	var f := 0
	while not s.is_asleep() and f < max_frames:
		s.step(_FRAME)
		f += 1
	return f


## Scripted inputs: [frame, op, a, b]. Used twice with the same list.
static func _script() -> Array:
	return [
		[0, "tap", 1.0, 0.0],
		[40, "nudge", -120.0, 0.0],
		[90, "grab", 11.0, 0.0],
		[91, "drag", 330.0, 260.0],
		[140, "drag", 120.0, 300.0],
		[200, "release", 0.0, 0.0],
		[260, "tug", 4.0, 10.0],
		[330, "tap", -0.5, 0.0],
		[400, "tug", 0.0, 0.0],
		[450, "nudge", 80.0, 0.0],
	]


## 300 frames of 1/60 s = 600 fixed steps. Returns the positions after each frame, flattened.
static func _play(s: RopeSim) -> PackedVector2Array:
	var script := _script()
	var out := PackedVector2Array()
	for f in 300:
		for ev in script:
			if int(ev[0]) != f:
				continue
			match String(ev[1]):
				"tap": s.tap(float(ev[2]))
				"nudge": s.nudge(float(ev[2]))
				"grab": s.grab(int(ev[2]))
				"drag": s.drag_to(Vector2(float(ev[2]), float(ev[3])))
				"release": s.release()
				"tug": s.tug(int(ev[2]), float(ev[3]))
		s.step(_FRAME)
		out.append_array(s.positions())
	return out


static func _t_identical_inputs() -> Dictionary:
	var m: Array = []
	var a := _sim()
	var b := _sim()
	for s in [a, b]:
		s.tap(1.0)
	for f in 200:
		a.step(_FRAME)
		b.step(_FRAME)
	if not _same(a.positions(), b.positions()):
		m.append("two runs with the same input differ")
	if a.positions() == _sim().positions():
		m.append("tap did not move the rope")
	return _done(m)


static func _t_top_never_moves() -> Dictionary:
	var m: Array = []
	var s := _sim()
	s.tap(1.0)
	s.grab(_COUNT - 1)
	s.drag_to(Vector2(500.0, 100.0))
	for f in 300:
		s.step(_FRAME)
		if s.particle_position(0) != _TOP:
			m.append("top moved at frame %d" % f)
			break
	return _done(m)


static func _t_sleeps_after_tap() -> Dictionary:
	var m: Array = []
	var s := _sim()
	if not s.is_asleep():
		m.append("a new rope should sleep")
	s.tap(1.0)
	if s.is_asleep():
		m.append("tap did not wake the rope")
	var frames := _run_until_asleep(s, 60 * 30)
	if not s.is_asleep():
		m.append("rope still awake after %d frames" % frames)
	var before := s.positions()
	for f in 60:
		s.step(_FRAME)
	if not _same(before, s.positions()):
		m.append("an asleep rope changed")
	if s.last_step_count() != 0:
		m.append("an asleep rope ran %d steps" % s.last_step_count())
	return _done(m)


static func _t_tap_moves_lower_more() -> Dictionary:
	var m: Array = []
	var s := _sim()
	s.tap(1.0)
	var top_reach := 0.0
	var low_reach := 0.0
	for f in 90:
		s.step(_FRAME)
		top_reach = maxf(top_reach, absf(s.particle_position(2).x - _TOP.x))
		low_reach = maxf(low_reach, absf(s.particle_position(_COUNT - 1).x - _TOP.x))
	if not (low_reach > top_reach):
		m.append("lowest particle reach %f is not above particle 2 reach %f" % [low_reach, top_reach])
	if top_reach <= 0.0:
		m.append("particle 2 never moved")
	return _done(m)


static func _t_drag_follows_and_release_sleeps() -> Dictionary:
	var m: Array = []
	var s := _sim()
	var last := _COUNT - 1
	var target := _TOP + Vector2(3.0 * _SEG, float(last) * _SEG * 0.8)
	var rest_dist := (_TOP + Vector2(0.0, float(last) * _SEG)).distance_to(target)
	s.grab(last)
	s.drag_to(target)
	for f in 180:
		s.step(_FRAME)
	var dist := s.particle_position(last).distance_to(target)
	if dist > 1.5 * _SEG:
		m.append("dragged particle is %f px from the target (limit %f)" % [dist, 1.5 * _SEG])
	if dist > rest_dist * 0.6:
		m.append("drag did not pull the particle toward the target (%f of %f)" % [dist, rest_dist])
	if s.is_asleep():
		m.append("rope slept while held")
	s.release()
	var frames := _run_until_asleep(s, 60 * 30)
	if not s.is_asleep():
		m.append("rope did not sleep after release (%d frames)" % frames)
	var back := s.particle_position(last).distance_to(_TOP + Vector2(0.0, float(last) * _SEG))
	if back > _SEG:
		m.append("rope rests %f px from the hanging pose" % back)
	return _done(m)


static func _t_reduced_motion_no_swing() -> Dictionary:
	var m: Array = []
	var s := _sim()
	var rest := s.positions()
	s.set_reduced_motion(true)
	s.tap(1.0)
	s.nudge(200.0)
	s.tug(4, 12.0)
	s.grab(_COUNT - 1)
	s.drag_to(Vector2(600.0, 300.0))
	for f in 120:
		s.step(_FRAME)
	if not _same(rest, s.positions()):
		m.append("reduced motion moved the rope")
	if not s.is_asleep():
		m.append("reduced motion rope is awake")
	s.set_reduced_motion(false)
	s.tap(1.0)
	s.step(_FRAME)
	if _same(rest, s.positions()):
		m.append("tap has no effect after reduced motion is turned off")
	return _done(m)


static func _t_step_clamp() -> Dictionary:
	var m: Array = []
	var s := _sim()
	s.tap(1.0)
	s.step(1.0e9)
	if s.last_step_count() > RopeSim.MAX_STEPS_PER_CALL:
		m.append("huge delta ran %d steps (clamp %d)" % [s.last_step_count(), RopeSim.MAX_STEPS_PER_CALL])
	if s.last_step_count() < 1:
		m.append("huge delta ran no step")
	s.step(100.0)
	if s.last_step_count() > RopeSim.MAX_STEPS_PER_CALL:
		m.append("delta 100 ran %d steps" % s.last_step_count())
	s.step(-5.0)
	if s.last_step_count() != 0:
		m.append("a negative delta ran a step")
	for p in s.positions():
		if is_nan(p.x) or is_nan(p.y):
			m.append("NaN position")
			break
	return _done(m)


static func _t_one_step_per_step_time() -> Dictionary:
	var m: Array = []
	var s := _sim()
	s.tap(1.0)
	s.step(RopeSim.STEP)
	if s.last_step_count() != 1:
		m.append("one STEP of delta ran %d steps" % s.last_step_count())
	s.step(RopeSim.STEP * 0.5)
	if s.last_step_count() != 0:
		m.append("half a STEP ran %d steps" % s.last_step_count())
	s.step(RopeSim.STEP * 0.5)
	if s.last_step_count() != 1:
		m.append("two half steps did not add up to one step")
	return _done(m)


static func _t_tug_holds_offset() -> Dictionary:
	var m: Array = []
	var s := _sim()
	s.tug(6, 10.0)
	_run_until_asleep(s, 60 * 30)
	var dx := _TOP.x - s.particle_position(6).x
	if dx < 2.0:
		m.append("tugged particle is only %f px left of the pin line" % dx)
	s.tug(6, 0.0)
	_run_until_asleep(s, 60 * 30)
	if absf(s.particle_position(6).x - _TOP.x) > 2.0:
		m.append("rope did not return after the tug was cleared")
	if not is_equal_approx(s.stepout_px(100.0), 28.0):
		m.append("stepout_px(100) is not the stepout key")
	return _done(m)


static func _t_reset_and_wake() -> Dictionary:
	var m: Array = []
	var s := _sim()
	var rest := s.positions()
	s.tap(1.0)
	for f in 20:
		s.step(_FRAME)
	s.reset()
	if not _same(rest, s.positions()) or not s.is_asleep():
		m.append("reset did not restore the rest pose and sleep")
	s.wake()
	if s.is_asleep():
		m.append("wake did not wake")
	if s.count() != _COUNT:
		m.append("count is %d" % s.count())
	return _done(m)


static func _t_scripted_600_steps() -> Dictionary:
	var m: Array = []
	var a := _play(_sim())
	var b := _play(_sim())
	if not _same(a, b):
		m.append("scripted runs differ")
	if a.size() != 300 * _COUNT:
		m.append("recorded %d positions" % a.size())
	var other := _sim()
	other.configure({ "gravity": 4000.0 })
	if _same(a, _play(other)):
		m.append("a different gravity gave the same run (params not used)")
	return _done(m)


static func _t_no_random_or_clock_calls() -> Dictionary:
	var m: Array = []
	var text := FileAccess.get_file_as_string(_SOURCE)
	if text.is_empty():
		return _done(["cannot read " + _SOURCE])
	var banned := ["rand" + "f(", "rand" + "i(", "rand" + "omize", "Time" + ".", "OS" + ".get_ticks", "OS" + ".get_unix", "RandomNumber" + "Generator"]
	for token in banned:
		if text.contains(token):
			m.append("RopeSim.gd contains '%s'" % token)
	return _done(m)


## Same rope after `frames` frames of 1/60 s with one tap, with the given params overriding the tuning.
static func _after_tap(over: Dictionary, frames: int, seg := _SEG) -> RopeSim:
	var s := RopeSim.new()
	s.configure(_TUNING.rope_params())
	s.configure(over)
	s.build(_TOP, seg, _COUNT)
	s.tap(1.0)
	for f in frames:
		s.step(_FRAME)
	return s


static func _t_bend_matters() -> Dictionary:
	var m: Array = []
	if _same(_after_tap({}, 40).positions(), _after_tap({ "bend": 0.0 }, 40).positions()):
		m.append("bend 0 gave the same rope as the tuned bend")
	return _done(m)


static func _t_settle_pull_matters() -> Dictionary:
	var m: Array = []
	if _same(_after_tap({}, 150).positions(), _after_tap({ "settle_rest_pull": 0.0 }, 150).positions()):
		m.append("settle_rest_pull 0 gave the same rope after 150 frames")
	return _done(m)


## Every force scales with segment length, so a rope of 2x segment length moves as 2x the rope of 1x.
static func _t_scale_covariance() -> Dictionary:
	var m: Array = []
	var a := _after_tap({}, 60, _SEG)
	var b := _after_tap({}, 60, _SEG * 2.0)
	for i in _COUNT:
		var da := a.particle_position(i) - _TOP
		var db := b.particle_position(i) - _TOP
		if (db - da * 2.0).length() > 0.05:
			m.append("particle %d: %s is not twice %s" % [i, str(db), str(da)])
			break
	return _done(m)


static func _t_sway_sign() -> Dictionary:
	var m: Array = []
	for sign_scale in [1.0, -1.0]:
		var s := _sim()
		s.tap(sign_scale)
		for f in 4:
			s.step(_FRAME)
		for i in range(4, _COUNT):
			var dx := s.particle_position(i).x - _TOP.x
			if dx * sign_scale <= 0.0:
				m.append("tap(%s): particle %d moved to x offset %f" % [str(sign_scale), i, dx])
				break
	return _done(m)


## One step with no gravity: the x offset of each particle is its sway share. The peak is at round(n / 2).
static func _peak_after_nudge(n: int, masses := PackedFloat32Array()) -> Array:
	var s := RopeSim.new()
	s.configure(_TUNING.rope_params())
	s.configure({ "gravity": 0.0, "bend": 0.0, "damping": 0.0, "settle": 100.0 })
	s.build(_TOP, _SEG, n, masses)
	s.nudge(100.0)
	s.step(RopeSim.STEP)
	var best := 1
	var offsets: Array = [0.0]
	for i in range(1, n):
		offsets.append(s.particle_position(i).x - _TOP.x)
		if offsets[i] > offsets[best]:
			best = i
	return [best, offsets]


static func _t_sway_centre() -> Dictionary:
	var m: Array = []
	for pair in [[12, 6], [11, 6], [20, 10]]:
		var got: int = _peak_after_nudge(pair[0])[0]
		if got != pair[1]:
			m.append("n=%d: sway peak at %d, expected %d" % [pair[0], got, pair[1]])
	return _done(m)


static func _t_node_mass() -> Dictionary:
	var m: Array = []
	var plain: Array = _peak_after_nudge(12)[1]
	var masses := PackedFloat32Array()
	masses.resize(12)
	masses.fill(1.0)
	masses[3] = 2.0
	var heavy: Array = _peak_after_nudge(12, masses)[1]
	if absf(heavy[3] - plain[3] * 0.5) > absf(plain[3]) * 0.1:
		m.append("mass 2 node moved %f, plain %f (expected half)" % [heavy[3], plain[3]])
	if absf(heavy[8] - plain[8]) > absf(plain[8]) * 0.1:
		m.append("an unrelated node changed: %f against %f" % [heavy[8], plain[8]])
	var tuned := _TUNING.node_masses(["pin", "ready", "empty", "loose", "undone", "tassel"])
	if tuned != PackedFloat32Array([1.0, 1.0, 0.5, 0.9, 0.9, 1.4]):
		m.append("node_masses gave %s" % str(tuned))
	return _done(m)


static func _t_set_segment_length() -> Dictionary:
	var m: Array = []
	var s := _after_tap({}, 20)
	var before := s.positions()
	var awake := not s.is_asleep()
	s.set_segment_length(_SEG * 2.0)
	if s.is_asleep() != not awake:
		m.append("set_segment_length changed the sleep state")
	for i in _COUNT:
		if ((s.particle_position(i) - _TOP) - (before[i] - _TOP) * 2.0).length() > 0.01:
			m.append("particle %d was not scaled about the pin" % i)
			break
	if not awake:
		m.append("rope slept before the test could scale it")
	for f in 30:
		s.step(_FRAME)
	if absf(s.particle_position(_COUNT - 1).x - _TOP.x) < 1.0:
		m.append("the swing did not go on after the rescale")
	return _done(m)


static func _t_set_segment_length_asleep() -> Dictionary:
	var m: Array = []
	var s := _sim()
	s.set_segment_length(50.0)
	if not s.is_asleep():
		m.append("rescaling woke a sleeping rope")
	if s.particle_position(_COUNT - 1) != _TOP + Vector2(0.0, float(_COUNT - 1) * 50.0):
		m.append("asleep rope is not at the new rest pose")
	s.tap(1.0)
	_run_until_asleep(s, 60 * 30)
	if absf(s.particle_position(_COUNT - 1).y - (_TOP.y + float(_COUNT - 1) * 50.0)) > 3.0:
		m.append("rope did not settle with the new segment length")
	return _done(m)


static func _t_bad_index_and_copy() -> Dictionary:
	var m: Array = []
	var s := _sim()
	if s.particle_position(-1) != Vector2.ZERO or s.particle_position(_COUNT) != Vector2.ZERO:
		m.append("a bad index did not return Vector2.ZERO")
	var p := s.positions()
	p[1] = Vector2(999.0, 999.0)
	if s.particle_position(1) == Vector2(999.0, 999.0):
		m.append("positions() hands out the internal array")
	return _done(m)


## RECORDED VALUE: final frame of the scripted run (300 frames, tuning params, mass 1.0), particles 3, 7 and 11,
## from the code as it was before the feel constants moved into ThreadRopeTuning. A change in a rope force, the
## sway shape, drag, tug, settle or sleep moves it. Re-record only with one named cause.
const _GOLDEN: Array[Vector2] = [Vector2(194.5717, 148.9889), Vector2(188.7589, 293.9897), Vector2(166.9105, 436.6703)]

static func _t_golden_scripted_run() -> Dictionary:
	var m: Array = []
	var all := _play(_sim())
	var last := all.slice(all.size() - _COUNT)
	var got: Array = [last[3], last[7], last[11]]
	if _GOLDEN.is_empty():
		return _done(["no golden recorded; got " + str(got)])
	for i in 3:
		if (got[i] - _GOLDEN[i]).length() > 0.01:
			m.append("golden[%d] %s, got %s" % [i, str(_GOLDEN[i]), str(got[i])])
	return _done(m)


static func _t_pose_roundtrip() -> Dictionary:
	var m: Array = []
	var a := _sim()
	a.tap(1.0)
	for f in 30:
		a.step(_FRAME)
	var b := _sim()
	b.import_pose(a.export_pose())
	for i in _COUNT:
		if a.particle_position(i).distance_to(b.particle_position(i)) > 0.001:
			m.append("node %d differs after the import: %s against %s" % [i, str(a.particle_position(i)), str(b.particle_position(i))])
			break
	if b.is_asleep():
		m.append("a moving pose must wake the rope")
	for f in 40:
		a.step(_FRAME)
		b.step(_FRAME)
	if not _same_within(a.positions(), b.positions(), 0.01):
		m.append("the imported rope must go on like the source (same speed too)")
	var sleeper := _sim()
	var c := _sim()
	c.tap(1.0)
	c.import_pose(sleeper.export_pose())
	if not c.is_asleep() or c.particle_position(_COUNT - 1) != _TOP + Vector2(0.0, float(_COUNT - 1) * _SEG):
		m.append("importing a pose of a sleeping rope must leave it asleep at rest")
	return _done(m)


static func _same_within(a: PackedVector2Array, b: PackedVector2Array, tol: float) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].distance_to(b[i]) > tol:
			return false
	return true


static func _t_pose_scaled_by_segment_ratio() -> Dictionary:
	var m: Array = []
	var a := _sim()
	a.tap(1.0)
	for f in 30:
		a.step(_FRAME)
	var big := RopeSim.new()
	big.configure(_TUNING.rope_params())
	big.build(Vector2(500.0, 10.0), _SEG * 2.0, _COUNT)
	big.import_pose(a.export_pose())
	for i in range(1, _COUNT):
		var offset_a := a.particle_position(i) - (_TOP + Vector2(0.0, float(i) * _SEG))
		var offset_b := big.particle_position(i) - (Vector2(500.0, 10.0) + Vector2(0.0, float(i) * _SEG * 2.0))
		if offset_b.distance_to(offset_a * 2.0) > 0.001:
			m.append("node %d: offset %s, want %s (twice the segment, twice the offset)" % [i, str(offset_b), str(offset_a * 2.0)])
			break
	# the period stays: after the same time the big rope is at the same share of its swing
	for f in 45:
		a.step(_FRAME)
		big.step(_FRAME)
	var share_a := (a.particle_position(_COUNT - 1).x - _TOP.x) / (float(_COUNT - 1) * _SEG)
	var share_b := (big.particle_position(_COUNT - 1).x - 500.0) / (float(_COUNT - 1) * _SEG * 2.0)
	if absf(share_a - share_b) > 0.01:
		m.append("the swing must keep its angle and period at twice the size: %.4f against %.4f" % [share_a, share_b])
	return _done(m)


static func _t_pose_unequal_counts_tassel_to_tassel() -> Dictionary:
	var m: Array = []
	var a := _sim(12)
	a.tap(1.0)
	for f in 30:
		a.step(_FRAME)
	var b := _sim(8)
	b.import_pose(a.export_pose())
	var angle_a := (a.particle_position(11).x - _TOP.x) / (11.0 * _SEG)
	var angle_b := (b.particle_position(7).x - _TOP.x) / (7.0 * _SEG)
	if absf(angle_a - angle_b) > 0.0005:
		m.append("the tassel must keep its swing angle across node counts: %.5f against %.5f" % [angle_a, angle_b])
	if b.particle_position(0) != _TOP or b.count() != 8:
		m.append("the pin must stay and the node count must not change")
	return _done(m)
