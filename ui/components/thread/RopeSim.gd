# res://ui/components/thread/RopeSim.gd
# Presentation-only rope (D-21, D-43). Verlet chain, pinned top, fixed step, no RNG, no clock.
# Output depends only on the configure/build values and the call sequence. Never read by core/.
# Physics source: docs/visual-plans/sanctum-thread-rope-physics-prototype.html. Pure GDScript, so GL Compatibility is fine.

class_name RopeSim
extends RefCounted

## Fixed simulation step in seconds. Structural: the tuning values were chosen against 1/120.
const STEP := 1.0 / 120.0
## Spiral-of-death guard: at most this many steps run in one step() call; the rest of delta is dropped.
const MAX_STEPS_PER_CALL := 8
## Guards against division by zero.
const MIN_SETTLE := 0.3
const MIN_MASS := 0.001
const MIN_LENGTH := 0.000001

## Feel values come from ThreadRopeTuning.rope_params(); an unconfigured sim is a neutral rope.
var _gravity := 0.0
var _damping := 0.0
var _iters := 1
var _bend := 0.0
var _mass := 1.0
var _spring := 0.0
var _tap := 0.0
var _settle := 1.0
var _stepout := 0.0
var _ref_pitch := 1.0  # scale = segment_length / ref_pitch
var _sway_base := 0.0
var _sway_peak := 0.0
var _sway_width := 1.0
var _drag_reach := 1.0
var _drag_ratio := 0.0
var _tug_stiffness := 0.0
var _tug_ratio := 0.0
var _settle_start := 0.0
var _settle_damping := 0.0
var _settle_pull := 0.0
var _sleep_speed := 0.0
var _sleep_steps := 1
var _sleep_awake := 0.0
var _reduced := false

var _top := Vector2.ZERO
var _seg := 1.0
var _pos := PackedVector2Array()
var _prev := PackedVector2Array()
var _acc := 0.0
var _awake_time := 0.0
var _still := 0
var _asleep := true
var _grab := -1
var _grab_target := Vector2.ZERO
var _tug_index := -1
var _tug_dx := 0.0
var _last_steps := 0
var _tm := PackedFloat32Array()  # per-node mass factor; all 1.0 unless build() got an array


## Keys: the ThreadRopeTuning.rope_params() keys, and reducedMotion. Missing keys keep their value.
func configure(params: Dictionary) -> void:
	_gravity = float(params.get("gravity", _gravity))
	_damping = float(params.get("damping", _damping))
	_iters = maxi(1, int(params.get("iters", _iters)))
	_bend = float(params.get("bend", _bend))
	_mass = maxf(float(params.get("mass", _mass)), MIN_MASS)
	_spring = float(params.get("spring", _spring))
	_tap = float(params.get("tap", _tap))
	_settle = float(params.get("settle", _settle))
	_stepout = float(params.get("stepout", _stepout))
	_ref_pitch = maxf(float(params.get("ref_pitch", _ref_pitch)), MIN_LENGTH)
	_sway_base = float(params.get("sway_base", _sway_base))
	_sway_peak = float(params.get("sway_peak", _sway_peak))
	_sway_width = maxf(float(params.get("sway_width", _sway_width)), MIN_LENGTH)
	_drag_reach = float(params.get("drag_max_reach_segments", _drag_reach))
	_drag_ratio = float(params.get("drag_damping_ratio", _drag_ratio))
	_tug_stiffness = float(params.get("tug_stiffness", _tug_stiffness))
	_tug_ratio = float(params.get("tug_damping_ratio", _tug_ratio))
	_settle_start = float(params.get("settle_start_fraction", _settle_start))
	_settle_damping = float(params.get("settle_extra_damping", _settle_damping))
	_settle_pull = float(params.get("settle_rest_pull", _settle_pull))
	_sleep_speed = float(params.get("sleep_speed", _sleep_speed))
	_sleep_steps = maxi(1, int(params.get("sleep_still_steps", _sleep_steps)))
	_sleep_awake = float(params.get("sleep_min_awake", _sleep_awake))
	if params.has("reducedMotion"):
		set_reduced_motion(bool(params["reducedMotion"]))


## Hangs `count` particles straight down from `top`. Particle 0 is the pinned top.
## node_mass: one factor per particle (ThreadRopeTuning.node_masses()). Empty, or a wrong size, means all 1.0.
func build(top: Vector2, segment_length: float, count: int, node_mass := PackedFloat32Array()) -> void:
	_top = top
	_seg = maxf(segment_length, MIN_LENGTH)
	var n := maxi(count, 1)
	_pos.resize(n)
	_prev.resize(n)
	_tm.resize(n)
	_tm.fill(1.0)
	if node_mass.size() == n:
		for i in n:
			_tm[i] = maxf(node_mass[i], MIN_MASS)
	elif not node_mass.is_empty():
		push_error("RopeSim.build: %d masses for %d particles; all set to 1.0" % [node_mass.size(), n])
	reset()


## Rescales every rest length live. Pose and speed scale with it, so a swing goes on at the new size. Never wakes the rope.
func set_segment_length(length: float) -> void:
	var f := maxf(length, MIN_LENGTH) / _seg
	_seg *= f
	for i in range(1, _pos.size()):
		_pos[i] = _top + (_pos[i] - _top) * f
		_prev[i] = _top + (_prev[i] - _top) * f
	_grab_target = _top + (_grab_target - _top) * f


## The pose as shares of the rope length, so a rope of any size or node count can adopt it (the swing angle stays).
func export_pose() -> Dictionary:
	var n := _pos.size()
	var length := maxf(float(n - 1) * _seg, MIN_LENGTH)
	var offsets := PackedVector2Array()
	var speeds := PackedVector2Array()
	for i in n:
		offsets.append((_pos[i] - _rest(i)) / length)
		speeds.append((_pos[i] - _prev[i]) / length)
	return { "offsets": offsets, "speeds": speeds, "asleep": _asleep, "awake": _awake_time }


## Takes a pose from export_pose(). Nodes map by their share along the rope, so the tassel meets the tassel. Wakes unless the source slept.
func import_pose(pose: Dictionary) -> void:
	var offsets_v: Variant = pose.get("offsets", PackedVector2Array())
	var speeds_v: Variant = pose.get("speeds", PackedVector2Array())
	if not (offsets_v is PackedVector2Array and speeds_v is PackedVector2Array):
		push_error("RopeSim.import_pose: not a pose")
		return
	var offsets: PackedVector2Array = offsets_v
	var speeds: PackedVector2Array = speeds_v
	var m := offsets.size()
	var n := _pos.size()
	if m < 2 or speeds.size() != m or n < 2 or _reduced:
		return
	var length := float(n - 1) * _seg
	for i in range(1, n):
		var u := float(i) / float(n - 1) * float(m - 1)
		var a := mini(floori(u), m - 2)
		var f := u - float(a)
		_pos[i] = _rest(i) + offsets[a].lerp(offsets[a + 1], f) * length
		_prev[i] = _pos[i] - speeds[a].lerp(speeds[a + 1], f) * length
	_acc = 0.0
	_grab = -1
	_tug_index = -1
	_tug_dx = 0.0
	if bool(pose.get("asleep", false)):
		reset()
	else:
		wake()
		_awake_time = float(pose.get("awake", 0.0))  # the settle ramp must not restart


## Back to the rest pose, asleep, no drag, no tug.
func reset() -> void:
	for i in _pos.size():
		_pos[i] = _rest(i)
		_prev[i] = _pos[i]
	_acc = 0.0
	_awake_time = 0.0
	_still = 0
	_asleep = true
	_grab = -1
	_tug_index = -1
	_tug_dx = 0.0
	_last_steps = 0


func set_reduced_motion(on: bool) -> void:
	_reduced = on
	if on:
		reset()


func wake() -> void:
	_asleep = false
	_awake_time = 0.0
	_still = 0


func is_asleep() -> bool:
	return _asleep


func count() -> int:
	return _pos.size()


## A copy: the caller may keep it.
func positions() -> PackedVector2Array:
	return _pos.duplicate()


func particle_position(i: int) -> Vector2:
	if i < 0 or i >= _pos.size():
		push_error("RopeSim.particle_position: index %d of %d" % [i, _pos.size()])
		return Vector2.ZERO
	return _pos[i]


## Steps run by the last step() call. Lets a test see the clamp.
func last_step_count() -> int:
	return _last_steps


## Sway impulse on the whole rope. The sign of strength_scale is the direction (+ is right). 1.0 is the tap value.
func tap(strength_scale := 1.0) -> void:
	nudge(_tap * strength_scale)


## Same sway shape as tap, with the impulse speed in px/s given directly. Sign is the direction.
func nudge(amount: float) -> void:
	if _reduced or _pos.size() < 2:
		return
	var centre := (_pos.size() + 1) >> 1  # round(n / 2), halves up: an odd n puts the peak one node lower than floor
	var scale := _seg / _ref_pitch
	for j in range(1, _pos.size()):
		var d := float(j - centre) / _sway_width
		var share := _sway_base + _sway_peak * exp(-d * d)
		_prev[j] -= Vector2(amount * share * scale * STEP / (_mass * _tm[j]), 0.0)
	wake()


## Hold particle `index` (1 and up) so it follows drag_to(). Ignored in reduced motion.
func grab(index: int) -> void:
	if _reduced or _pos.size() < 2:
		return
	_grab = clampi(index, 1, _pos.size() - 1)
	_grab_target = _pos[_grab]
	wake()


func drag_to(pos: Vector2) -> void:
	if _grab >= 0:
		_grab_target = pos
		_asleep = false


## Lets the dragged particle swing back. The settle timer restarts.
func release() -> void:
	if _grab >= 0:
		_grab = -1
		wake()


## Holds particle `index` at `dx` px left of the pin line (Weave step-out). dx of 0, or index under 1, clears it.
func tug(index: int, dx: float) -> void:
	if _reduced or _pos.size() < 2:
		return
	if index < 1 or dx == 0.0:
		_tug_index = -1
		_tug_dx = 0.0
	else:
		_tug_index = mini(index, _pos.size() - 1)
		_tug_dx = dx
	wake()


## The `stepout` key as pixels for a bead of this size.
func stepout_px(bead_size: float) -> float:
	return _stepout / 100.0 * bead_size


func step(delta: float) -> void:
	_last_steps = 0
	if _asleep or _pos.size() < 2:
		return
	_acc += maxf(delta, 0.0)
	while _acc >= STEP and _last_steps < MAX_STEPS_PER_CALL:
		_acc -= STEP
		_last_steps += 1
		_step_once()
		if _asleep:
			_acc = 0.0
			return
	if _last_steps >= MAX_STEPS_PER_CALL:
		_acc = 0.0


func _rest(i: int) -> Vector2:
	return _top + Vector2(0.0, float(i) * _seg)


func _step_once() -> void:
	var n := _pos.size()
	var scale := _seg / _ref_pitch
	var settle := maxf(_settle, MIN_SETTLE)
	var ramp := 0.0
	if _grab < 0:
		ramp = clampf((_awake_time - _settle_start * settle) / maxf((1.0 - _settle_start) * settle, MIN_LENGTH), 0.0, 1.0)
	var base_damp := exp(-(_damping + ramp * _settle_damping) * STEP)
	var g := _gravity * scale * STEP * STEP
	for i in range(1, n):
		var m := _mass * _tm[i]
		var damp := base_damp
		var accel := Vector2.ZERO
		if i == _grab:
			var e := _grab_target - _pos[i]
			var reach := _drag_reach * _seg
			if e.length() > reach:
				e = e.normalized() * reach
			var k := _spring / m
			accel = e * k
			damp *= exp(-2.0 * _drag_ratio * sqrt(k) * STEP)
		elif i == _tug_index:
			var k2 := _tug_stiffness * scale / m
			accel.x = k2 * ((_top.x - _tug_dx) - _pos[i].x)
			damp *= exp(-2.0 * _tug_ratio * sqrt(k2) * STEP)
		var v := (_pos[i] - _prev[i]) * damp
		_prev[i] = _pos[i]
		_pos[i] += v + accel * STEP * STEP + Vector2(0.0, g)
	for k in _iters:
		for j in range(n - 1):
			var a := (n - 2 - j) if (k & 1) == 1 else j
			var b := a + 1
			var dv := _pos[b] - _pos[a]
			var dd := maxf(dv.length(), MIN_LENGTH)
			var df := (dd - _seg) / dd
			var wa := 0.0 if a == 0 else 1.0 / _tm[a]
			var wb := 1.0 / _tm[b]
			var ws := wa + wb
			_pos[a] += dv * (df * wa / ws)
			_pos[b] -= dv * (df * wb / ws)
	if _bend > 0.0:
		for a in range(n - 2):
			var c := a + 2
			var dv2 := _pos[c] - _pos[a]
			var dd2 := maxf(dv2.length(), MIN_LENGTH)
			var df2 := (dd2 - 2.0 * _seg) / dd2 * _bend * 0.5
			var wa2 := 0.0 if a == 0 else 1.0
			var ws2 := wa2 + 1.0
			_pos[a] += dv2 * (df2 * wa2 / ws2)
			_pos[c] -= dv2 * (df2 / ws2)
	if ramp > 0.0 and _tug_index < 0:
		var q := ramp * ramp * _settle_pull
		for i in range(1, n):
			_pos[i] += (_rest(i) - _pos[i]) * q
	_pos[0] = _top
	_prev[0] = _top
	var limit := _sleep_speed * scale
	var fastest := 0.0
	for i in range(1, n):
		fastest = maxf(fastest, (_pos[i] - _prev[i]).length())
	_awake_time += STEP
	if _grab < 0 and fastest < limit and _awake_time > _sleep_awake:
		_still += 1
		if _still >= _sleep_steps:
			_asleep = true
			for i in range(n):
				_prev[i] = _pos[i]
	else:
		_still = 0
