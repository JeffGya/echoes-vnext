extends Control

# Plays each Thread moment (D-55) on a real ThreadString with synthetic before and after data and measures it, one CSV row per frame.
# Run in a real window (the dummy renderer cannot draw):
#   godot --path <checkout> --windowed --resolution 1280x720 res://scripts/thread_moment_probe.tscn -- <moment|all> [out_dir] [shots]
# moment: promotion, cap_growth, arrival, unravel, forgiven. out_dir defaults to user://moments. "shots" also saves 12 frames per
# moment and one contact sheet. Rules are printed as PASS or FAIL; the process exit code is 1 when a rule fails.

const MOMENTS := ["promotion", "cap_growth", "arrival", "unravel", "forgiven"]
const COLUMNS := "frame,delta_ms,moment,t,max_bead_step_px,rope_max_offset_px,sim_steps,crossfade_alpha"
const SHOT_COUNT := 16
const SHEET_COLS := 4
const TAIL_SECONDS := 4.0
const FRAME_BUDGET_MS := 20.0
const STEP_SHARE := 0.12
const ALPHA_STEP_MAX := 0.05
const REFERENCE_MS := 1000.0 / 60.0
const SKIP_FRAMES := 20  # the first draws compile shaders; they are warm-up and not measured

@onready var _ts: ThreadString = %ThreadString
@onready var _ref: ThreadString = %RefString
@onready var _hud: Label = %Hud

var _out_dir := "user://moments"
var _failed := false
var _busy_seconds := {}  # moment -> how long the timeline ran


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var which := str(args[0]) if args.size() > 0 else "all"
	if args.size() > 1:
		_out_dir = str(args[1])
	var shots := args.size() > 2 and str(args[2]) == "shots"
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_run(which, shots)


func _run(which: String, shots: bool) -> void:
	_setup_strings()
	for i in 45:
		await RenderingServer.frame_post_draw
	for name in (MOMENTS if which == "all" else [which]):
		if not MOMENTS.has(name):
			print("Unknown moment: ", name, ". Moments: ", ", ".join(PackedStringArray(MOMENTS)))
			get_tree().quit(2)
			return
		await _measure(name)
		if shots:
			await _shots(name)
	print("PROBE ", "FAIL" if _failed else "PASS")
	get_tree().quit(1 if _failed else 0)


func _setup_strings() -> void:
	var logical := Vector2i(get_viewport().get_visible_rect().size)
	for ts in [_ts, _ref]:
		ts.set_window(logical)
		ts.set_available_height(float(logical.y) - 96.0 - 24.0)
		ts.set_snapshot(_before("promotion"))
		ts.pin_to(96.0)


# ---- data ----

static func _entry(seq: int, step := "") -> Dictionary:
	var e := { "virtue": ["courage", "wisdom", "humility", "truth"][seq % 4], "quality_tier": ["clean", "compromised", "broken"][seq % 3], "arrived_seq": seq }
	if step != "":
		e["step"] = step
	return e


static func _snap(held: Array, loose: Array, cap: int, events := []) -> Dictionary:
	var h: Array = []
	for k in held:
		h.append(_entry(int(k)))
	var l: Array = []
	for k in loose:
		var s := str(k)
		l.append(_entry(int(s.trim_suffix("!")), "last_step" if s.ends_with("!") else "loose"))
	return { "type": "flow.sanctum", "data": { "thread_held": h, "thread_loose": l, "thread_reserve_cap": cap, "thread_unseen_events": events }, "actions": {} }


static func _ev(seq: int, forgiven: bool) -> Dictionary:
	return { "thread_id": "x", "arrived_seq": seq, "virtue": "wisdom", "quality_tier": "clean", "forgiven": forgiven, "t": 7 }


static func _before(moment: String) -> Dictionary:
	if moment == "cap_growth":
		return _snap([1, 2], [], 4)
	return _snap([1, 2, 3, 4], [5, "6!"], 4)


static func _after(moment: String) -> Dictionary:
	match moment:
		"promotion":
			return _snap([2, 3, 4, 5], ["6!"], 4)
		"cap_growth":
			return _snap([1, 2], [], 5)
		"arrival":
			return _snap([1, 2, 3, 4], [5, "6!", 7], 4)
		"unravel":
			return _snap([1, 2, 3, 4], [5], 4, [_ev(6, false)])
		_:
			return _snap([1, 2, 3, 4], [5, 6], 4, [_ev(6, true)])


# ---- one moment ----

func _settle(ts: ThreadString) -> void:
	for i in 480:
		if ts.is_rope_asleep() and not ts.is_moment_busy():
			return
		await RenderingServer.frame_post_draw


func _start(moment: String) -> void:
	_ts.set_notice("", "")
	_ts.finish_moments()
	_ts.set_snapshot(_before(moment))
	_ts.pin_to(96.0)
	await _settle(_ts)
	var mem := ThreadMomentMemory.new()
	mem.observe(_before(moment))
	var plan := ThreadMomentPlan.plan(mem, _after(moment))
	_ts.set_snapshot(_after(moment))
	_ts.pin_to(96.0)
	if not _ts.play_moments(plan):
		push_error("the plan did not play: " + moment)


func _centres(ts: ThreadString) -> PackedVector2Array:
	var out := PackedVector2Array()
	var xf := ts.get_global_transform()
	for row in ts.rows():
		out.append(xf * (row.position + row.size * 0.5))
	return out


func _offset(ts: ThreadString) -> float:
	var rest := ts.layout_positions()
	var now := ts.rope_points()
	var worst := 0.0
	for i in mini(rest.size(), now.size()):
		worst = maxf(worst, (now[i] - rest[i]).length())
	return worst


func _cross_alpha(ts: ThreadString) -> float:
	for row in ts.rows():
		if row.crossfade_active():
			return row.crossfade_from_alpha()
	return -1.0


func _measure(moment: String) -> void:
	await _start(moment)
	var rows: Array = []
	var prev := _centres(_ts)
	var t := 0.0
	var frame := 0
	var after_end := 0.0
	var slept_at := -1.0
	while after_end < TAIL_SECONDS:
		await RenderingServer.frame_post_draw
		var delta_ms := get_process_delta_time() * 1000.0  # the delta the string itself was stepped with
		t += delta_ms / 1000.0
		var cur := _centres(_ts)
		var step := 0.0
		if cur.size() == prev.size():
			for i in cur.size():
				step = maxf(step, cur[i].distance_to(prev[i]))
		prev = cur
		var busy := _ts.is_moment_busy()
		if busy:
			_busy_seconds[moment] = t
		if not busy:
			after_end += delta_ms / 1000.0
			if slept_at < 0.0 and _ts.is_rope_asleep():
				slept_at = after_end
		rows.append({ "frame": frame, "delta_ms": delta_ms, "moment": moment, "t": t, "step": step, "offset": _offset(_ts),
			"sim": _ts._sim.last_step_count(), "alpha": _cross_alpha(_ts), "busy": busy })
		frame += 1
		if slept_at >= 0.0:
			break
	_report(moment, rows, slept_at)


func _report(moment: String, rows: Array, slept_at: float) -> void:
	var file := FileAccess.open("%s/%s.csv" % [_out_dir, moment], FileAccess.WRITE)
	file.store_line(COLUMNS)
	for r in rows:
		file.store_line("%d,%.3f,%s,%.4f,%.4f,%.4f,%d,%s" % [r["frame"], r["delta_ms"], r["moment"], r["t"], r["step"], r["offset"], r["sim"],
			"" if r["alpha"] < 0.0 else "%.4f" % r["alpha"]])
	file.close()
	var measured: Array = rows.slice(SKIP_FRAMES) if rows.size() > SKIP_FRAMES else rows
	var slow := 0
	var max_step := 0.0
	var max_sim := 0
	var alpha_ok := true
	var alpha_max_step := 0.0
	var last_alpha := -1.0
	for r in measured:
		if float(r["delta_ms"]) > FRAME_BUDGET_MS:
			slow += 1
		max_step = maxf(max_step, float(r["step"]))
		max_sim = maxi(max_sim, int(r["sim"]))
		var a: float = r["alpha"]
		if a >= 0.0 and last_alpha >= 0.0:
			if a > last_alpha + 0.0001:
				alpha_ok = false
			var norm := (last_alpha - a) * REFERENCE_MS / maxf(float(r["delta_ms"]), 0.001)
			alpha_max_step = maxf(alpha_max_step, norm)
		last_alpha = a
	var bead := float(_ts.bead_size())
	var fast_share := 1.0 - float(slow) / maxf(float(measured.size()), 1.0)
	_ref.set_snapshot(_after(moment))
	var same := _ts.rows().size() == _ref.rows().size()
	if same:
		for i in _ts.rows().size():
			if _ts.rows()[i].position.distance_to(_ref.rows()[i].position) > 0.05:
				same = false
	var pts := _ts.rope_points()
	var rest := _ts.layout_positions()
	for i in mini(pts.size(), rest.size()):
		if pts[i].distance_to(rest[i]) > 0.05:
			same = false
	var results := [
		["99 percent of frames at or under %d ms" % int(FRAME_BUDGET_MS), fast_share >= 0.99, "%.1f percent, %d of %d frames slow" % [fast_share * 100.0, slow, measured.size()]],
		["bead step at or under %.2f x bead size" % STEP_SHARE, max_step <= STEP_SHARE * bead, "max %.2f px, limit %.2f px (bead %d)" % [max_step, STEP_SHARE * bead, int(bead)]],
		["crossfade alpha monotone, step at or under %.2f at 60 fps" % ALPHA_STEP_MAX, alpha_ok and alpha_max_step <= ALPHA_STEP_MAX, "monotone %s, max step %.4f" % [str(alpha_ok), alpha_max_step]],
		["sim steps within the RopeSim clamp", max_sim <= RopeSim.MAX_STEPS_PER_CALL, "max %d, clamp %d" % [max_sim, RopeSim.MAX_STEPS_PER_CALL]],
		["final rows equal the static layout", same, "rows and rope points"],
		["rope sleeps within %d s after the moment" % int(TAIL_SECONDS), slept_at >= 0.0 and slept_at <= TAIL_SECONDS, "slept after %.2f s" % slept_at],
	]
	print("--- ", moment, " (", rows.size(), " frames, window ", get_viewport().get_visible_rect().size, ")")
	for res in results:
		if not res[1]:
			_failed = true
		print("  ", "PASS" if res[1] else "FAIL", "  ", res[0], "  [", res[2], "]")


# ---- screenshots ----

func _shots(moment: String) -> void:
	var duration: float = float(_busy_seconds.get(moment, 3.0)) + 0.3
	await _start(moment)
	var crops: Array[Image] = []
	var begin := Time.get_ticks_usec()
	var next := 0
	var logical := get_viewport().get_visible_rect().size
	while next < SHOT_COUNT:
		await RenderingServer.frame_post_draw
		var t := float(Time.get_ticks_usec() - begin) / 1000000.0
		if t >= float(next) * duration / float(SHOT_COUNT - 1):
			var img := get_viewport().get_texture().get_image()
			var k := float(img.get_width()) / logical.x
			var crop := img.get_region(Rect2i(int((logical.x - 520.0) * k), int(40.0 * k), int(520.0 * k), int(560.0 * k)))
			crop.save_png("%s/%s_%02d.png" % [_out_dir, moment, next])
			crops.append(crop)
			next += 1
	if crops.is_empty():
		return
	var cw := crops[0].get_width()
	var ch := crops[0].get_height()
	var rows_n := ceili(float(crops.size()) / float(SHEET_COLS))
	var sheet := Image.create(cw * SHEET_COLS, ch * rows_n, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 1))
	for i in crops.size():
		var c := crops[i]
		c.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(c, Rect2i(0, 0, cw, ch), Vector2i((i % SHEET_COLS) * cw, (i / SHEET_COLS) * ch))
	sheet.save_png("%s/%s_sheet.png" % [_out_dir, moment])
	print("shots: ", moment, " duration ", snappedf(duration, 0.01), " s, sheet ", _out_dir, "/", moment, "_sheet.png")
