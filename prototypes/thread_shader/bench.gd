extends Node2D
# Spike driver. Args after `--`: scene=string|matrix|column|crossfade size=32 mode=b1 layered=0
# tilt=0 filter=mip|linear|nearest frames=240 shot=<path> label=<text> single=0 count=30

var _a := {}
var _times: Array[float] = []
var _calls: Array[float] = []
var _frame := 0
var _warm := 40
var _frames := 240
var _last_us := 0
var _node: Node


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		_a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_frames = int(_a.get("frames", 240))
	Engine.max_fps = 0
	var scene: String = _a.get("scene", "string")
	var ps: PackedScene = load("res://prototypes/thread_shader/%s.tscn" % scene) if ResourceLoader.exists("res://prototypes/thread_shader/%s.tscn" % scene) else null
	if ps != null:
		_node = ps.instantiate()
	else:
		_node = Node2D.new()
		_node.set_script(load("res://prototypes/thread_shader/%s.gd" % scene))
	for k in ["size", "mode", "layered", "tilt_degrees", "count", "single", "phase", "holes_sprites"]:
		var key: String = "tilt" if k == "tilt_degrees" else k
		if _a.has(key) and k in _node:
			var cur: Variant = _node.get(k)
			if typeof(cur) == TYPE_BOOL:
				_node.set(k, _a[key] in ["1", "true"])
			else:
				_node.set(k, type_convert(_a[key], typeof(cur)))
	var f: String = _a.get("filter", "mip")
	_node.texture_filter = {"mip": 4, "linear": 2, "nearest": 1}[f]
	$Content.add_child(_node)
	for path in String(_a.get("hide", "")).split(",", false):
		for bead in _node.get_children():
			var n: Node = bead.get_node_or_null(path)
			if n != null:
				n.visible = false
	$Content.position = Vector2(float(_a.get("x", 640)), float(_a.get("y", 40)))
	$Bg.color = Color(_a.get("bg", "#3A2E24"))
	_last_us = Time.get_ticks_usec()


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	_frame += 1
	if _frame > _warm:
		_times.append((now - _last_us) / 1000.0)
		_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_last_us = now
	if _frame >= _warm + _frames:
		set_process(false)
		_finish()


func _finish() -> void:
	await RenderingServer.frame_post_draw
	var sorted := _times.duplicate()
	sorted.sort()
	var calls_sorted := _calls.duplicate()
	calls_sorted.sort()
	var info := {
		"label": _a.get("label", ""), "scene": _a.get("scene", "string"), "size": _a.get("size", ""),
		"mode": _a.get("mode", ""), "layered": _a.get("layered", "0"), "filter": _a.get("filter", "mip"),
		"frames": _times.size(),
		"ms_mean": snappedf(_mean(_times), 0.001), "ms_p50": snappedf(sorted[sorted.size() / 2], 0.001),
		"ms_p95": snappedf(sorted[int(sorted.size() * 0.95)], 0.001),
		"draw_calls_p50": calls_sorted[calls_sorted.size() / 2], "draw_calls_max": calls_sorted[-1],
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"prims": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"tex_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.01),
		"video_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.01),
		"adapter": RenderingServer.get_video_adapter_name(), "method": RenderingServer.get_current_rendering_method(),
		"layered_prop": str(_node.get("layered")), "win": str(get_window().size), "vp": str(get_viewport().get_visible_rect().size),
	}
	print("LOOKAHEAD ", ProjectSettings.get_setting("rendering/gl_compatibility/item_reordering_lookahead", "unset"))
	if _a.has("dbg") and _node.get_child_count() > 0:
		var b0: Node = _node.get_child(0)
		print("DBG ball z=", b0.get_node("Ball").z_index, " tint z=", b0.get_node("Shell/Tint").z_index, " layered=", b0.layered)
	print("BENCH ", JSON.stringify(info))
	if _a.has("shot"):
		get_viewport().get_texture().get_image().save_png(_a["shot"])
	get_tree().quit()


func _mean(v: Array) -> float:
	var s := 0.0
	for x in v:
		s += x
	return s / maxf(1.0, v.size())
