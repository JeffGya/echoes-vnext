# res://tests/ThreadAssetTests.gd
# Thread palette, rope tuning, art files and shader. Data checks only; no rendering.
# Rendering is not covered: check it with a visual probe.

class_name ThreadAssetTests
extends RefCounted

const _DIR := "res://assets/ui/thread/"
const _BALANCE := "res://data/balance.json"
## Round 2 palette study (docs/visual-plans/thread-virtue-palette-study.html), table in section 4: [virtue, tier, shadow, mid, high].
const _ROUND2 := [
	["courage", "clean", "8F6735", "CA9C67", "F6D2AA"],
	["wisdom", "compromised", "4C8967", "80C29C", "C1F3D4"],
	["truth", "broken", "032756", "143A6E", "4B6891"],
	["empathy", "clean", "035762", "0A90A1", "74BECB"],
	["forgiveness", "broken", "2F2960", "5E5A99", "8D8CBE"],
	["generosity", "compromised", "B35683", "F28BBB", "FFD8E8"],
]
const _SCAN_ROOTS := ["res://ui/", "res://assets/", "res://core/"]
const _TIERS := ["clean", "compromised", "broken"]
const _ART := ["ball_ready_clean", "ball_ready_compromised", "ball_ready_broken", "ball_loose_clean", "ball_loose_compromised",
	"ball_loose_broken", "ball_undone_clean", "ball_undone_compromised", "ball_undone_broken", "bubble", "interior", "glass",
	"tie", "tassel", "rope"]
const _FILES := ["ThreadPalette.gd", "ThreadMaterial.gd", "ThreadRopeTuning.gd", "gradient_map.gdshader", "gradient_ramp.gdshaderinc"]


static func register(runner: CoreTestRunner) -> void:
	for n in ["palette_complete", "ramp_order", "unknown_key_neutral", "palette_shared_values", "bead_size_sanctum", "bead_size_weave",
			"rope_values", "pitch_rules", "art_files_load", "shader_instance_uniforms", "no_random_or_clock", "palette_round2_hex",
			"virtues_match_wheel", "bead_size_limits", "layout_and_mass_values", "no_docs_or_prototype_refs", "zoom_values", "zoom_ease"]:
		runner.register_test("thread_assets/" + n, Callable(ThreadAssetTests, "_t_" + n))


static func _pal() -> ThreadPalette:
	return load(_DIR + "thread_palette.tres")


static func _tune() -> ThreadRopeTuning:
	return load(_DIR + "thread_rope_tuning.tres")


## The ten virtues from data/balance.json data.contact.virtue_wheel.
static func _virtues() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_BALANCE))
	var inner: Variant = data.get("data", {}) if data is Dictionary else {}
	var contact: Variant = inner.get("contact", {}) if inner is Dictionary else {}
	var wheel: Variant = contact.get("virtue_wheel", []) if contact is Dictionary else []
	return wheel if wheel is Array else []


static func _lum(c: Color) -> float:
	return 0.2126 * c.srgb_to_linear().r + 0.7152 * c.srgb_to_linear().g + 0.0722 * c.srgb_to_linear().b


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _t_palette_complete() -> Dictionary:
	var m: Array = []
	var p := _pal()
	if p == null:
		return { "ok": false, "error": "thread_palette.tres did not load as ThreadPalette" }
	if _virtues().size() != 10:
		m.append("virtue_wheel has %d entries" % _virtues().size())
	if p.ramps.size() != _virtues().size() * _TIERS.size():
		m.append("ramp count %d" % p.ramps.size())
	for v in _virtues():
		for t in _TIERS:
			if not p.ramps.has("%s/%s" % [v, t]):
				m.append("missing %s/%s" % [v, t])
	return _done(m)


static func _t_ramp_order() -> Dictionary:
	var m: Array = []
	var p := _pal()
	for v in _virtues():
		for t in _TIERS:
			var r: Dictionary = p.ramp_for(v, t)
			for k in ["shadow", "mid", "high"]:
				var c: Color = r[k]
				if c.a != 1.0 or c.r < 0.0 or c.r > 1.0 or c.g < 0.0 or c.g > 1.0 or c.b < 0.0 or c.b > 1.0:
					m.append("%s/%s %s invalid" % [v, t, k])
			if not (_lum(r["shadow"]) < _lum(r["mid"]) and _lum(r["mid"]) < _lum(r["high"])):
				m.append("%s/%s luminance not shadow < mid < high" % [v, t])
	return _done(m)


static func _t_unknown_key_neutral() -> Dictionary:
	var m: Array = []
	var p := _pal()
	for pair in [["nope", "clean"], ["courage", "nope"]]:
		var r: Dictionary = p.ramp_for(pair[0], pair[1])
		for k in ["shadow", "mid", "high"]:
			var c: Color = r[k]
			if not (is_equal_approx(c.r, c.g) and is_equal_approx(c.g, c.b)):
				m.append("%s/%s %s not grey" % [pair[0], pair[1], k])
	return _done(m)


static func _t_palette_shared_values() -> Dictionary:
	var m: Array = []
	var p := _pal()
	if p.outline_color.a != 1.0 or _lum(p.outline_color) > 0.05:
		m.append("outline_color is not a dark opaque colour")
	if p.glass_tint_opacity <= 0.0 or p.glass_tint_opacity >= 0.5:
		m.append("glass_tint_opacity %s" % p.glass_tint_opacity)
	if p.hole_ratio <= 0.0 or p.hole_ratio >= 0.5:
		m.append("hole_ratio %s" % p.hole_ratio)
	if not (p.stops.x < p.stops.y and p.stops.y < p.stops.z):
		m.append("stops not ascending")
	return _done(m)


static func _sizes(mode: String, heights: Array) -> Array:
	var out: Array = []
	for h in heights:
		out.append(_tune().bead_size(mode, h))
	return out


static func _t_bead_size_sanctum() -> Dictionary:
	var m: Array = []
	var t := _tune()
	var heights := [540, 720, 864, 1080]
	var want: Array = []
	for h in heights:
		want.append(clampi(roundi(h * t.sanctum_share), t.sanctum_floor, t.sanctum_cap))
	var got := _sizes("sanctum", heights)
	if got != want:
		m.append("sanctum sizes %s, want %s" % [str(got), str(want)])
	if _sizes("sanctum", [720, 864, 1080]) != [58, 69, 86]:
		m.append("sanctum sizes at 720, 864, 1080 are not the decided 58, 69, 86")
	if got[0] >= got[1] or got[1] >= got[2] or got[2] >= got[3]:
		m.append("sanctum sizes do not grow with height: %s" % str(got))
	return _done(m)


static func _t_bead_size_weave() -> Dictionary:
	var m: Array = []
	var t := _tune()
	var got := [t.bead_size("weave", 540), t.bead_size("weave", 720), t.bead_size("weave", 864), t.bead_size("weave", 1080)]
	if got != [86, 115, 138, 160]:
		m.append("weave sizes %s, want 86, 115, 138, 160 (16 percent, floor 56, cap 160)" % str(got))
	return _done(m)


static func _t_bead_size_limits() -> Dictionary:
	var m: Array = []
	var t := _tune()
	# Half the height where share * h equals the floor is below the floor; twice the height where it equals the cap is above it.
	if t.sanctum_floor != 24 or t.sanctum_cap != 96:
		m.append("sanctum floor and cap are %d and %d, the decided values are 24 and 96" % [t.sanctum_floor, t.sanctum_cap])
	var low_h := int(t.sanctum_floor / t.sanctum_share * 0.5)
	var high_h := int(t.sanctum_cap / t.sanctum_share * 2.0)
	if roundi(low_h * t.sanctum_share) >= t.sanctum_floor or roundi(high_h * t.sanctum_share) <= t.sanctum_cap:
		m.append("test heights %d and %d do not exercise the floor and the cap" % [low_h, high_h])
	if t.bead_size("sanctum", low_h) != t.sanctum_floor:
		m.append("sanctum floor: %d high gave %d, want %d" % [low_h, t.bead_size("sanctum", low_h), t.sanctum_floor])
	if t.bead_size("sanctum", high_h) != t.sanctum_cap:
		m.append("sanctum cap: %d high gave %d, want %d" % [high_h, t.bead_size("sanctum", high_h), t.sanctum_cap])
	if t.bead_size("weave", 200) != 56 or t.bead_size("weave", 2000) != 160:
		m.append("weave floor or cap")
	return _done(m)


static func _t_rope_values() -> Dictionary:
	var m: Array = []
	var t := _tune()
	if not (is_equal_approx(t.gravity, 5300.0) and is_equal_approx(t.damping, 1.7) and t.iters == 8 and is_equal_approx(t.bend, 0.3)
			and is_equal_approx(t.mass, 2.7) and is_equal_approx(t.spring, 960.0) and is_equal_approx(t.tap, 330.0)
			and is_equal_approx(t.settle, 3.0) and is_equal_approx(t.stepout, 28.0)):
		m.append("D-26 rope values changed")
	if not is_equal_approx(t.tassel_scale, 1.1) or t.hit_strip_min != 48:
		m.append("tassel_scale or hit_strip_min")
	var feel := { "ref_pitch": 36.0, "sway_base": 0.3, "sway_peak": 0.7, "sway_width": 3.0, "drag_max_reach_segments": 6.0,
		"drag_damping_ratio": 0.75, "tug_stiffness": 2400.0, "tug_damping_ratio": 0.6, "settle_start_fraction": 0.3,
		"settle_extra_damping": 6.0, "settle_rest_pull": 0.06, "sleep_speed": 0.008, "sleep_still_steps": 20, "sleep_min_awake": 0.25 }
	var params := t.rope_params()
	for k in feel:
		if not is_equal_approx(float(params.get(k, -1.0)), float(feel[k])):
			m.append("rope feel %s is %s, expected %s" % [k, str(params.get(k)), str(feel[k])])
	return _done(m)


static func _t_layout_and_mass_values() -> Dictionary:
	var m: Array = []
	var t := _tune()
	var layout := { "layout_pad_share": 0.06, "layout_pad_min": 3, "layout_top": 0.3, "layout_first_slot": 0.53, "layout_half_bubble": 0.43,
		"layout_loose_gap": 0.05, "layout_loose_half": 0.32, "layout_chip_gap": 0.06, "layout_chip_height": 0.55, "layout_chip_height_min": 18,
		"layout_chip_width": 0.9, "layout_chip_width_min": 30, "layout_knot_gap": 0.05, "layout_tassel_width": 0.7 }
	for k in layout:
		if not is_equal_approx(float(t.get(k)), float(layout[k])):
			m.append("%s is %s, expected %s" % [k, str(t.get(k)), str(layout[k])])
	if t.node_masses(["ready", "empty", "loose", "undone", "tassel"]) != PackedFloat32Array([1.0, 0.5, 0.9, 0.9, 1.4]):
		m.append("node masses")
	return _done(m)


static func _t_pitch_rules() -> Dictionary:
	var m: Array = []
	var t := _tune()
	if not (is_equal_approx(t.pitch("held", 40), 36.0) and is_equal_approx(t.pitch("sanctum_loose", 50), 32.0)):
		m.append("held or sanctum_loose pitch")
	# max(share * bead, 56): the floor is a 48 unit target plus the 8 unit gap.
	if not (is_equal_approx(t.pitch("weave_loose", 48), 56.0) and is_equal_approx(t.pitch("weave_loose", 128), 81.92)):
		m.append("weave_loose pitch")
	if not (is_equal_approx(t.pitch("weave_held", 48), 56.0) and is_equal_approx(t.pitch("weave_held", 96), 86.4)
			and is_equal_approx(t.pitch("weave_held", 128), 115.2) and is_equal_approx(t.pitch("weave_held", 8), 56.0)):
		m.append("weave_held pitch")
	# D-53: above the floor the Weave pitch is the Sanctum pitch times the bead ratio, so the zoom ends with no jump.
	for kind in ["held", "loose"]:
		var sanctum_pitch: float = t.pitch("held" if kind == "held" else "sanctum_loose", 58)
		var weave_pitch: float = t.pitch("weave_" + kind, 115)
		if not is_equal_approx(weave_pitch, sanctum_pitch * 115.0 / 58.0):
			m.append("%s pitch is not linear in the bead size: %.3f against %.3f" % [kind, weave_pitch, sanctum_pitch * 115.0 / 58.0])
	return _done(m)


static func _t_art_files_load() -> Dictionary:
	var m: Array = []
	for n in _ART:
		var tex := load(_DIR + n + ".png") as Texture2D
		if tex == null or tex.get_width() < 1:
			m.append("%s.png did not load" % n)
	if not FileAccess.file_exists(_DIR + "thread_layout.json"):
		m.append("thread_layout.json missing")
	return _done(m)


## get_shader_uniform_list() lists only the plain uniforms, so the instance uniforms are read from the shader source.
static func _t_shader_instance_uniforms() -> Dictionary:
	var sh := load(_DIR + "gradient_map.gdshader") as Shader
	if sh == null:
		return { "ok": false, "error": "shader did not load" }
	var bad: Array = []
	var plain: Array = []
	for u in sh.get_shader_uniform_list():
		plain.append(String(u["name"]))
	for n in ["stops", "cut", "outline_col"]:
		if not plain.has(n):
			bad.append("uniform %s missing from the shader" % n)
	var mat := ThreadMaterial.shared()
	if mat.shader.resource_path != sh.resource_path:
		bad.append("shared material uses another shader")
	if mat.get_shader_parameter("outline_col") != _pal().outline_color:
		bad.append("outline_col not from palette")
	var inst := RegEx.create_from_string("instance\\s+uniform\\s+\\w+\\s+(\\w+)")
	var names: Array = []
	for r in inst.search_all(sh.code):
		names.append(r.get_string(1))
	names.sort()
	if names != ["high_col", "mid_col", "shadow_col"]:
		bad.append("instance uniforms are %s" % str(names))
	var node := Sprite2D.new()
	ThreadMaterial.apply(node, "courage", "clean")
	var ramp: Dictionary = _pal().ramp_for("courage", "clean")
	for pair in [["shadow_col", "shadow"], ["mid_col", "mid"], ["high_col", "high"]]:
		if node.get_instance_shader_parameter(pair[0]) != ramp[pair[1]]:
			bad.append("ThreadMaterial.apply did not set %s" % pair[0])
	node.free()
	return _done(bad)


static func _t_no_random_or_clock() -> Dictionary:
	var m: Array = []
	var needles := ["rand" + "f", "rand" + "i(", "Time" + ".", "Random" + "Number"]
	for f in _FILES:
		var s := FileAccess.get_file_as_string(_DIR + f)
		for n in needles:
			if s.contains(n):
				m.append("%s contains %s" % [f, n])
	return _done(m)


static func _t_palette_round2_hex() -> Dictionary:
	var m: Array = []
	var p := _pal()
	for row in _ROUND2:
		var r: Dictionary = p.ramp_for(row[0], row[1])
		for i in 3:
			var key: String = ["shadow", "mid", "high"][i]
			var got: String = (r[key] as Color).to_html(false).to_upper()
			if got != row[2 + i]:
				m.append("%s/%s %s is %s, study says %s" % [row[0], row[1], key, got, row[2 + i]])
	return _done(m)


static func _t_virtues_match_wheel() -> Dictionary:
	var m: Array = []
	var a: Array = Array(_pal().virtues)
	var b: Array = _virtues()
	a.sort()
	b.sort()
	if a != b:
		m.append("palette virtues %s differ from virtue_wheel %s" % [str(a), str(b)])
	return _done(m)


## D-44: shipped code and assets never point into docs/ or prototypes/.
static func _t_no_docs_or_prototype_refs() -> Dictionary:
	var m: Array = []
	var needles := ["res://" + "docs/", "res://" + "prototypes/"]
	var scanned := 0
	for root in _SCAN_ROOTS:
		var stack: Array = [root]
		while not stack.is_empty():
			var dir: String = stack.pop_back()
			for d in DirAccess.get_directories_at(dir):
				stack.append(dir.path_join(d))
			for f in DirAccess.get_files_at(dir):
				if not (f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".tres")):
					continue
				var path := dir.path_join(f)
				if path == "res://tests/ThreadAssetTests.gd":
					continue
				scanned += 1
				var text := FileAccess.get_file_as_string(path)
				for n in needles:
					if text.contains(n):
						m.append("%s contains %s" % [path, n])
	if scanned < 100:
		m.append("scanned only %d files" % scanned)
	return _done(m)


static func _t_zoom_values() -> Dictionary:
	var m: Array = []
	var t := _tune()
	if not (is_equal_approx(t.zoom_delay_seconds, 0.4) and is_equal_approx(t.zoom_seconds, 0.6) and is_equal_approx(t.zoom_swap_timeout_seconds, 1.0)):
		m.append("D-28 and D-51 zoom timings: delay 0.4, zoom 0.6, swap timeout 1.0")
	if not is_equal_approx(t.reduced_nudge_seconds, 0.12):
		m.append("reduced nudge must be 0.12 s")
	if FileAccess.get_file_as_string(_DIR + "thread_rope_tuning.tres").find("zoom_method") >= 0:
		m.append("D-53: there is one zoom, so the tuning has no zoom_method")
	return _done(m)


static func _t_zoom_ease() -> Dictionary:
	var m: Array = []
	var t := _tune()
	if not (is_equal_approx(t.zoom_ease(0.0), 0.0) and is_equal_approx(t.zoom_ease(1.0), 1.0) and is_equal_approx(t.zoom_ease(0.5), 0.5)):
		m.append("ease ends and middle")
	if not is_equal_approx(t.zoom_ease(0.25), 4.0 * 0.25 * 0.25 * 0.25) or not is_equal_approx(t.zoom_ease(0.75), 1.0 - 4.0 * 0.25 * 0.25 * 0.25):
		m.append("cubic ease in and out")
	var last := -1.0
	for i in 21:
		var e: float = t.zoom_ease(float(i) / 20.0)
		if e < last:
			m.append("ease must not go back")
			break
		last = e
	if t.zoom_ease(-3.0) != 0.0 or t.zoom_ease(9.0) != 1.0:
		m.append("ease must clamp")
	return _done(m)
