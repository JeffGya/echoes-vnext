extends RefCounted
class_name EchoPartyRadarTests


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("echo_party/radar_fixed_axis_maxima", Callable(EchoPartyRadarTests, "_test_fixed_axis_maxima"))
	runner.register_test("echo_party/radar_party_average_includes_selected", Callable(EchoPartyRadarTests, "_test_party_average"))
	runner.register_test("echo_party/radar_redundant_overlay_hidden_for_solo_party", Callable(EchoPartyRadarTests, "_test_redundant_overlay"))
	runner.register_test("echo_party/radar_normalization_safe_with_zero_maxima", Callable(EchoPartyRadarTests, "_test_normalization_safety"))
	runner.register_test("echo_party/left_behind_lines_in_order_cleared_and_hidden", Callable(EchoPartyRadarTests, "_test_left_behind_lines"))
	runner.register_test("echo_party/left_behind_line_size_three_heights", Callable(EchoPartyRadarTests, "_test_left_behind_size"))


static func _test_fixed_axis_maxima() -> Dictionary:
	var screen_script: GDScript = load("res://ui/screens/sanctum/EchoPartyScreen.gd")
	var maxima: Dictionary = screen_script._fixed_axis_maxima()
	if int(maxima.get("atk", 0)) != 100:
		return { "ok": false, "error": "Expected atk max 100, got %s" % str(maxima.get("atk")) }
	if int(maxima.get("def", 0)) != 100:
		return { "ok": false, "error": "Expected def max 100, got %s" % str(maxima.get("def")) }
	if int(maxima.get("int", 0)) != 100:
		return { "ok": false, "error": "Expected int max 100, got %s" % str(maxima.get("int")) }
	if int(maxima.get("agi", 0)) != 100:
		return { "ok": false, "error": "Expected agi max 100, got %s" % str(maxima.get("agi")) }
	if int(maxima.get("cha", 0)) != 100:
		return { "ok": false, "error": "Expected cha max 100, got %s" % str(maxima.get("cha")) }
	if int(maxima.get("speed", 0)) != 100:
		return { "ok": false, "error": "Expected speed max 100, got %s" % str(maxima.get("speed")) }
	return { "ok": true }


static func _test_party_average() -> Dictionary:
	var screen_script: GDScript = load("res://ui/screens/sanctum/EchoPartyScreen.gd")
	var echoes: Array = [
		_make_echo({ "atk": 4, "def": 6, "int": 8, "agi": 10, "cha": 12, "speed": 14 }, true),
		_make_echo({ "atk": 8, "def": 10, "int": 12, "agi": 14, "cha": 16, "speed": 18 }, true),
		_make_echo({ "atk": 50, "def": 50, "int": 50, "agi": 50, "cha": 50, "speed": 50 }, false),
	]

	var averages: Dictionary = screen_script._compute_party_average_stats(echoes)
	if int(averages.get("atk", -1)) != 6:
		return { "ok": false, "error": "Expected atk average 6, got %s" % str(averages.get("atk")) }
	if int(averages.get("def", -1)) != 8:
		return { "ok": false, "error": "Expected def average 8, got %s" % str(averages.get("def")) }
	if int(averages.get("int", -1)) != 10:
		return { "ok": false, "error": "Expected int average 10, got %s" % str(averages.get("int")) }
	if int(averages.get("agi", -1)) != 12:
		return { "ok": false, "error": "Expected agi average 12, got %s" % str(averages.get("agi")) }
	if int(averages.get("cha", -1)) != 14:
		return { "ok": false, "error": "Expected cha average 14, got %s" % str(averages.get("cha")) }
	if int(averages.get("speed", -1)) != 16:
		return { "ok": false, "error": "Expected speed average 16, got %s" % str(averages.get("speed")) }
	return { "ok": true }


static func _test_redundant_overlay() -> Dictionary:
	var screen_script: GDScript = load("res://ui/screens/sanctum/EchoPartyScreen.gd")
	var selected: Dictionary = _make_echo({ "atk": 5, "def": 5, "int": 5, "agi": 5, "cha": 5, "speed": 5 }, true)
	var echoes: Array = [selected]

	if not bool(screen_script._is_redundant_party_average(selected, echoes)):
		return { "ok": false, "error": "Expected solo-party comparison to be redundant" }
	return { "ok": true }


static func _test_normalization_safety() -> Dictionary:
	var chart_script: GDScript = load("res://ui/components/RadarStatChart.gd")
	var normalized: Dictionary = chart_script.normalize_stats(
		{ "atk": 0, "def": 0, "int": 0, "agi": 0, "cha": 0, "speed": 0 },
		{ "atk": 0, "def": 0, "int": 0, "agi": 0, "cha": 0, "speed": 0 }
	)

	for key in ["atk", "def", "int", "agi", "cha", "speed"]:
		if abs(float(normalized.get(key, -1.0))) > 0.001:
			return { "ok": false, "error": "Expected %s normalized to 0, got %s" % [key, str(normalized.get(key))] }
	return { "ok": true }


static func _make_echo(stats: Dictionary, in_party: bool) -> Dictionary:
	return {
		"id": "echo_%d" % stats.hash(),
		"in_party": in_party,
		"stats": stats,
	}


static func _left_behind_screen(size: Vector2i) -> Array:
	var m := StageStopUITests._mount(load("res://ui/screens/sanctum/EchoPartyScreen.tscn") as PackedScene, size)
	var screen := m[1] as Control
	screen.call("set_layout", ResponsiveLayoutController.calculate_layout(Vector2(size)))
	var lines := [{ "dir": "left", "text": "First test line." }, { "dir": "was", "text": "Second test line." }]
	screen.call("set_snapshot", { "type": "flow.echo_party", "data": { "echoes": [
		{ "id": "a", "name": "Ama", "stats": {}, "left_behind_lines": lines }, { "id": "b", "name": "Kofi", "stats": {} }] }, "actions": {} })
	return m


static func _test_left_behind_lines() -> Dictionary:
	var m := _left_behind_screen(Vector2i(1280, 720))
	var screen := m[1] as Control
	var block := screen.get_node("%DetailLeftBehind") as LeftBehindLines
	var both := ["First test line.", "Second test line."]
	if not block.visible or block.shown_lines() != both:
		return StageStopUITests._fail(m, "both lines, left then was: %s" % str(block.shown_lines()))
	var xp_row := (screen.get_node("%DetailXPBar") as Control).get_parent()
	var ascend := screen.get_node("%AscendButton") as Control
	if block.get_index() <= ascend.get_index() or block.get_index() >= xp_row.get_index():
		return StageStopUITests._fail(m, "the lines sit after the calling, standing and step rows and before the XP row")
	for handler in ["_on_tab_bonds_pressed", "_on_tab_skills_pressed", "_on_tab_base_pressed"]:
		(screen.get_node("%TabSkills") as Button).disabled = false
		screen.call(handler)
		if not block.is_visible_in_tree():
			return StageStopUITests._fail(m, "the lines stay visible on every tab (D-139): hidden after %s" % handler)
	screen.call("_on_echo_selected", "b")
	if block.visible or not block.shown_lines().is_empty():
		return StageStopUITests._fail(m, "an Echo with no lines must clear and hide the block")
	screen.call("_on_echo_selected", "a")
	if not block.visible or block.shown_lines() != both:
		return StageStopUITests._fail(m, "the lines must come back")
	m[0].free()
	return { "ok": true }


static func _test_left_behind_size() -> Dictionary:
	for pair in [[Vector2i(960, 540), 14], [Vector2i(1280, 720), 16], [Vector2i(1536, 864), 18]]:
		var m := _left_behind_screen(pair[0])
		var label := (m[1] as Control).get_node("%DetailLeftBehind").get_child(0) as Label
		var px := label.get_theme_font_size("font_size")
		if px != pair[1]:
			return StageStopUITests._fail(m, "at %s: line size %d, want %d" % [str(pair[0]), px, pair[1]])
		# A window resize while the screen is open: 720 high gives 16.
		(m[0] as SubViewport).size = Vector2i(1280, 720)
		if label.get_theme_font_size("font_size") != 16:
			return StageStopUITests._fail(m, "a live resize from %s keeps size %d, want 16" % [str(pair[0]), label.get_theme_font_size("font_size")])
		m[0].free()
	return { "ok": true }
