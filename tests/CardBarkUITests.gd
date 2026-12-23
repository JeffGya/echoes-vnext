extends RefCounted
class_name CardBarkUITests

## V2-BOND-004 D0c-UI: the card bark bubble (D-59, D-87, D-89). A bubble is an overlay: it moves nothing. Each test mounts
## the real RealmShell with the real stage screen. The lines below are test strings only. They are not shipped copy.

const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const LayerScene := preload("res://ui/screens/combat/BarkPopupLayer.tscn")
const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]
const LINE_A := "Test line A."
const LINE_B := "Test line B, a little longer than the first."


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("card_bark_ui/bubble_above_the_right_card_no_name_three_sizes", Callable(CardBarkUITests, "_t_above_card"))
	runner.register_test("card_bark_ui/size_values_are_shares_with_floor_and_cap", Callable(CardBarkUITests, "_t_size_values"))
	runner.register_test("card_bark_ui/stays_after_five_seconds", Callable(CardBarkUITests, "_t_persists"))
	runner.register_test("card_bark_ui/tap_dismisses_and_focus_returns_to_advance", Callable(CardBarkUITests, "_t_tap"))
	runner.register_test("card_bark_ui/enter_dismisses", Callable(CardBarkUITests, "_t_enter"))
	runner.register_test("card_bark_ui/cross_is_large_full_ink_and_clear_of_the_line_three_sizes", Callable(CardBarkUITests, "_t_cross"))
	runner.register_test("card_bark_ui/pointer_close_shows_no_focus_and_a_key_close_shows_it", Callable(CardBarkUITests, "_t_focus_by_input"))
	runner.register_test("card_bark_ui/advance_clears_and_a_refresh_does_not_bring_it_back", Callable(CardBarkUITests, "_t_advance"))
	runner.register_test("card_bark_ui/two_barks_at_once_each_above_its_own_card", Callable(CardBarkUITests, "_t_two"))
	runner.register_test("card_bark_ui/nothing_moves_with_zero_one_or_two_bubbles", Callable(CardBarkUITests, "_t_nothing_moves"))
	runner.register_test("card_bark_ui/long_line_grows_the_bubble_not_the_layout", Callable(CardBarkUITests, "_t_long_line"))
	runner.register_test("card_bark_ui/bubble_draws_over_the_hud_and_only_it_takes_the_mouse", Callable(CardBarkUITests, "_t_overlay_input"))
	runner.register_test("card_bark_ui/tap_beside_the_bubble_reaches_advance", Callable(CardBarkUITests, "_t_tap_through"))
	runner.register_test("card_bark_ui/card_near_the_top_keeps_the_bubble_on_screen", Callable(CardBarkUITests, "_t_top_clamp"))
	runner.register_test("card_bark_ui/reduced_motion_fades_without_scale", Callable(CardBarkUITests, "_t_reduced"))
	runner.register_test("card_bark_ui/bark_for_an_echo_not_in_the_row_is_ignored", Callable(CardBarkUITests, "_t_unknown"))
	runner.register_test("card_bark_ui/card_at_the_screen_edge_keeps_the_bubble_inside", Callable(CardBarkUITests, "_t_edge"))
	runner.register_test("card_bark_ui/leaving_the_stage_snapshot_removes_the_bubbles", Callable(CardBarkUITests, "_t_leave_stage"))
	runner.register_test("combat_ui/party_bark_path_unchanged_by_card_barks", Callable(CardBarkUITests, "_t_party_path"))
	runner.register_test("card_bark_ui/bubble_is_spoken_as_name_then_line", Callable(CardBarkUITests, "_t_spoken_name"))


static func _snap(count: int, barks: Array) -> Dictionary:
	var snap := StageStopUITests._explore_snap(1, "", "", 0)
	var rows: Array = []
	for i in range(count):
		rows.append({ "id": "e%d" % i, "name": "Echo %d" % i, "hp": 10, "max_hp": 12, "rank": 1, "calling_origin": "x", "emotional_status": "grounded" })
	snap["data"]["party_preview"] = rows
	if not barks.is_empty():
		snap["data"]["card_barks"] = barks
	return snap


## A shell at one logical size with the stage screen mounted by a first-entry snapshot. Returns [viewport, shell].
static func _shell(size: Vector2, snap: Dictionary, finish := true) -> Array:
	var m := StageStopUITests._mount(RealmShellScene, Vector2i(size))
	var shell := m[1] as RealmShell
	shell.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })
	shell.set_snapshot(snap)
	StageStopUITests._settle_layout(shell)
	shell.call("_sync_card_barks")
	if finish:
		_finish(_layer(shell))
	return m


## Plays every fade in to its end, so a rect read sees the settled bubble and not the pop.
static func _finish(layer: BarkPopupLayer) -> void:
	for entry: Dictionary in layer.get("_card_popups").values():
		(entry["tween"] as Tween).custom_step(1.0)


static func _layer(shell: Node) -> BarkPopupLayer:
	return shell.get_node("%CardBarkLayer") as BarkPopupLayer


static func _card(shell: Node, echo_id: String) -> EchoCardItem:
	return shell.call("_card_for_id", echo_id) as EchoCardItem


static func _labels_text(node: Node) -> Array:
	var out: Array = []
	if node is Label:
		out.append((node as Label).text)
	if node is Button:
		out.append((node as Button).text)
	for child in node.get_children():
		out.append_array(_labels_text(child))
	return out


static func _t_above_card() -> Dictionary:
	for size in SIZES:
		var m := _shell(size, _snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
		var shell := m[1] as RealmShell
		var layer := _layer(shell)
		var sizes := BarkPopupLayer.card_sizes({}, size)
		var where := "at %s" % str(size)
		if not layer.has_card_bark("e1"):
			return StageStopUITests._fail(m, "%s: no bubble for e1" % where)
		var card := _card(shell, "e1").get_global_rect()
		var rect := layer.card_bark_rect("e1")
		if rect.end.y > card.position.y - float(sizes["gap"]) + 0.5 or rect.end.y < card.position.y - float(sizes["gap"]) - 0.5:
			return StageStopUITests._fail(m, "%s: bubble bottom %f must sit gap %f above the card top %f" % [where, rect.end.y, sizes["gap"], card.position.y])
		var tail := layer.card_bark_node("e1").get_node("BarkTailRow/BarkTail") as Control
		if absf(tail.get_global_rect().get_center().x - card.get_center().x) > 1.0:
			return StageStopUITests._fail(m, "%s: the tail must point at the card centre" % where)
		var button := layer.card_bark_button("e1")
		if button.size.y < 48.0 or button.focus_mode != Control.FOCUS_ALL:
			return StageStopUITests._fail(m, "%s: the bubble must be 48 tall and focusable, got %s" % [where, str(button.size)])
		var texts := _labels_text(layer.card_bark_node("e1"))
		for t in texts:
			if str(t) != LINE_A and str(t) != "×":
				return StageStopUITests._fail(m, "%s: unexpected text '%s' in the bubble (no speaker name)" % [where, str(t)])
		if _labels_text(layer.card_bark_node("e1")).any(func(t: Variant) -> bool: return str(t).contains("Echo 1") or str(t).contains("e1")):
			return StageStopUITests._fail(m, "%s: the bubble names the speaker" % where)
		for other in ["e0", "e2"]:
			if layer.has_card_bark(other):
				return StageStopUITests._fail(m, "%s: a bubble was drawn for %s" % [where, other])
		m[0].free()
	return { "ok": true }


static func _t_size_values() -> Dictionary:
	var want := {
		Vector2(960, 540): { "bubble_h": 48.0, "tail_h": 9.0, "gap": 4.0, "max_w": 220.0 },
		Vector2(1280, 720): { "bubble_h": 48.0, "tail_h": 9.0, "gap": 4.0, "max_w": 269.0 },
		Vector2(1920, 1080): { "bubble_h": 64.0, "tail_h": 14.0, "gap": 6.0, "max_w": 340.0 },
	}
	for size in want:
		var got := BarkPopupLayer.card_sizes({}, size)
		for k in want[size]:
			if absf(float(got[k]) - float(want[size][k])) > 0.5:
				return { "ok": false, "error": "%s at %s must be %f, got %f" % [k, str(size), want[size][k], got[k]] }
	var over := BarkPopupLayer.card_sizes({ "card_bark_bubble_floor_px": 60.0, "card_bark_bubble_cap_px": 60.0 }, Vector2(1280, 720))
	if float(over["bubble_h"]) != 60.0:
		return { "ok": false, "error": "presentation keys must override the literals, got %f" % float(over["bubble_h"]) }
	var small := BarkPopupLayer.card_sizes({ "card_bark_bubble_share": 0.01, "card_bark_bubble_floor_px": 10.0 }, Vector2(1280, 720))
	if float(small["bubble_h"]) < 48.0:
		return { "ok": false, "error": "the bubble must never be under 48" }
	return { "ok": true }


static func _t_persists() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
	var layer := _layer(m[1])
	var tween := layer.get("_card_popups")["e1"]["tween"] as Tween
	tween.custom_step(0.2)
	var node := layer.card_bark_node("e1")
	if not _near(node.modulate.a, 1.0):
		return StageStopUITests._fail(m, "the bubble must be fully shown after the fade in")
	for i in range(60):
		if tween.is_valid():
			tween.custom_step(0.1)
	if not layer.has_card_bark("e1") or not _near(node.modulate.a, 1.0) or not node.visible:
		return StageStopUITests._fail(m, "the bubble must stay after more than five seconds")
	m[0].free()
	return { "ok": true }


static func _t_tap() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
	var shell := m[1] as RealmShell
	var layer := _layer(shell)
	var keys: Array = []
	layer.dismissed.connect(func(k: String) -> void: keys.append(k))
	layer.card_bark_button("e1").pressed.emit()
	if layer.has_card_bark("e1") or keys != ["e1"]:
		return StageStopUITests._fail(m, "a tap must remove the bubble and signal once, got %s" % str(keys))
	var advance := (shell.get("_active_overlay") as Control).get_node("%AdvanceButton") as Button
	if m[0].gui_get_focus_owner() != advance:
		return StageStopUITests._fail(m, "focus must return to Advance after a dismiss")
	shell.set_snapshot(_snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
	if layer.has_card_bark("e1"):
		return StageStopUITests._fail(m, "a refresh of the same list must not bring a dismissed bubble back")
	m[0].free()
	return { "ok": true }


static func _t_enter() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
	var layer := _layer(m[1])
	var button := layer.card_bark_button("e1")
	button.grab_focus()
	if m[0].gui_get_focus_owner() != button:
		return StageStopUITests._fail(m, "the bubble must take focus")
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.physical_keycode = KEY_ENTER
	ev.pressed = true
	m[0].push_input(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	m[0].push_input(up)
	if layer.has_card_bark("e1"):
		return StageStopUITests._fail(m, "Enter on the focused bubble must dismiss it")
	m[0].free()
	return { "ok": true }


## Measures what is drawn: the box of the two strokes, round caps included.
static func _t_cross() -> Dictionary:
	for size: Vector2 in SIZES:
		var m := _shell(size, _snap(3, [{ "echo_id": "e1", "line": LINE_B }]))
		var button := _layer(m[1]).card_bark_button("e1")
		var cross := button.get_node("BarkCardClose") as Control
		var want: float = { 540: 15.0, 720: 18.0, 1080: 26.0 }[int(size.y)]
		var drawn := Rect2()
		var slopes: Array = []
		for stroke: Line2D in cross.find_children("*", "Line2D", false, false):
			if not stroke.visible or stroke.default_color.a < 1.0 or stroke.width < 1.8 or stroke.points.size() != 2:
				return StageStopUITests._fail(m, "%s: a stroke must be a full-ink line at least 1.8 px wide, got %f" % [str(size), stroke.width])
			var box := Rect2(stroke.points[0], Vector2.ZERO).expand(stroke.points[1]).grow(stroke.width * 0.5)
			drawn = box if slopes.is_empty() else drawn.merge(box)
			slopes.append(signf((stroke.points[1].x - stroke.points[0].x) * (stroke.points[1].y - stroke.points[0].y)))
		if slopes.size() != 2 or slopes[0] * slopes[1] >= 0.0:
			return StageStopUITests._fail(m, "%s: two crossing strokes expected, got %s" % [str(size), str(slopes)])
		if absf(drawn.size.x - want) > 0.5 or absf(drawn.size.y - want) > 0.5:
			return StageStopUITests._fail(m, "%s: the drawn mark must be %d px, got %s" % [str(size), int(want), str(drawn.size)])
		var mark := Rect2(cross.position + drawn.position, drawn.size)
		var style := button.get_theme_stylebox("normal")
		if mark.position.x < button.size.x - style.get_content_margin(SIDE_RIGHT) \
				or not Rect2(Vector2.ZERO, button.size).encloses(mark) or cross.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return StageStopUITests._fail(m, "%s: the mark %s must sit right of the text, inside the bubble %s, and take no press" % [str(size), str(mark), str(button.size)])
		m[0].free()
	return { "ok": true }


static func _click(vp: Viewport, at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	vp.push_input(motion)
	EchoPopoverUITests._press_at(vp, at)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = at
	up.global_position = at
	vp.push_input(up)


## has_focus() is true for any focus owner; has_focus(true) is false when the focus shows no style.
static func _focus(control: Control) -> Array:
	return [control.has_focus(), control.has_focus(true)]


static func _t_focus_by_input() -> Dictionary:
	var empty := Vector2(20, 120)
	var snap := _snap(3, [{ "echo_id": "e1", "line": LINE_A }])
	# A mouse close keeps the focus without a style; the next key shows it.
	var m := _shell(Vector2(1280, 720), snap)
	var vp := m[0] as Viewport
	var button := _layer(m[1]).card_bark_button("e1")
	var advance := ((m[1] as Node).get("_active_overlay") as Control).get_node("%AdvanceButton") as Button
	_click(vp, button.get_global_rect().get_center())
	if _layer(m[1]).has_card_bark("e1") or _focus(advance) != [true, false]:
		return StageStopUITests._fail(m, "mouse close: Advance must hold a hidden focus, got %s" % str(_focus(advance)))
	EchoPopoverUITests._send(vp, KEY_SHIFT)
	if _focus(advance) != [true, true]:
		return StageStopUITests._fail(m, "the first key after a mouse close must show the focus")
	m[0].free()
	# A key close after an earlier click.
	m = _shell(Vector2(1280, 720), snap)
	vp = m[0] as Viewport
	button = _layer(m[1]).card_bark_button("e1")
	advance = ((m[1] as Node).get("_active_overlay") as Control).get_node("%AdvanceButton") as Button
	_click(vp, empty)
	button.grab_focus()
	EchoPopoverUITests._send(vp, KEY_ENTER)
	if _layer(m[1]).has_card_bark("e1") or _focus(advance) != [true, true]:
		return StageStopUITests._fail(m, "key close: Advance must show the focus, got %s" % str(_focus(advance)))
	m[0].free()
	# A popover closed by its own cross. The button fires on the release, so no later press can hide the focus for us.
	m = _shell(Vector2(1280, 720), snap)
	vp = m[0] as Viewport
	var card := _card(m[1], "e0")
	var pop := (m[1] as Node).get_node("%EchoPopover") as EchoPopover
	card.card_pressed.emit("e0")
	StageStopUITests._settle_layout(m[1])
	_click(vp, pop.close_button().get_global_rect().get_center())
	if pop.is_open() or _focus(card) != [true, false]:
		return StageStopUITests._fail(m, "mouse popover close: the card must hold a hidden focus, got %s" % str(_focus(card)))
	card.card_pressed.emit("e0")
	_click(vp, empty)
	if pop.is_open() or _focus(card) != [true, false]:
		return StageStopUITests._fail(m, "press outside: the card must hold a hidden focus, got %s" % str(_focus(card)))
	# A hidden shell forgets the last click and records no new one.
	var shell := m[1] as RealmShell
	shell.visible = false
	_click(vp, empty)
	shell.visible = true
	FocusReturn.give(card)
	if not card.has_focus(true):
		return StageStopUITests._fail(m, "a click before or during a hide must not hide later focus")
	m[0].free()
	return { "ok": true }


static func _t_advance() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(3, [{ "echo_id": "e1", "line": LINE_A }, { "echo_id": "e2", "line": LINE_B }]))
	var shell := m[1] as RealmShell
	var layer := _layer(shell)
	var overlay := shell.get("_active_overlay") as Control
	if not (layer.has_card_bark("e1") and layer.has_card_bark("e2")):
		return StageStopUITests._fail(m, "two bubbles expected")
	overlay.emit_signal("advance_started")
	if layer.has_card_bark("e1") or layer.has_card_bark("e2"):
		return StageStopUITests._fail(m, "Advance must clear every bubble")
	shell.set_snapshot(_snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
	if layer.has_card_bark("e1"):
		return StageStopUITests._fail(m, "a refused Advance keeps the list, and the bubble must stay dismissed")
	shell.set_snapshot(_snap(3, []))
	shell.set_snapshot(_snap(3, [{ "echo_id": "e1", "line": LINE_B }]))
	if not layer.has_card_bark("e1"):
		return StageStopUITests._fail(m, "a new list after an empty one must show")
	m[0].free()
	return { "ok": true }


static func _t_two() -> Dictionary:
	for size in SIZES:
		var m := _shell(size, _snap(3, [{ "echo_id": "e0", "line": LINE_B }, { "echo_id": "e2", "line": LINE_B }]))
		var shell := m[1] as RealmShell
		var layer := _layer(shell)
		var a := layer.card_bark_rect("e0")
		var b := layer.card_bark_rect("e2")
		if not (layer.has_card_bark("e0") and layer.has_card_bark("e2")):
			return StageStopUITests._fail(m, "at %s: both bubbles must show" % str(size))
		if a.intersects(b):
			return StageStopUITests._fail(m, "at %s: the two bubbles overlap: %s %s" % [str(size), str(a), str(b)])
		for id in ["e0", "e2"]:
			if layer.card_bark_rect(id).end.y > _card(shell, id).get_global_rect().position.y:
				return StageStopUITests._fail(m, "at %s: the bubble for %s covers its card" % [str(size), id])
		m[0].free()
	return { "ok": true }


## Every rect the stage screen lays out, and the camera, as one comparable value.
static func _layout_state(shell: RealmShell, size: Vector2) -> Dictionary:
	var screen := shell.get("_active_overlay") as Control
	var cam := screen.get("camera") as BoardCameraController
	var out := {
		"spatial": screen.call("_explore_spatial_rect", { "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO }),
		"cam_pos": cam.position, "cam_zoom": cam.zoom, "cam_target": cam.get("_follow_target_local"),
		"echo_bar": shell.get_node("%EchoBarFrame").get_global_rect(),
	}
	for node_name in ["BottomHudRegion", "StepBudgetRow", "ActionBar", "AdvanceButton"]:
		out[node_name] = (screen.get_node("%" + node_name) as Control).get_global_rect() if screen.has_node("%" + node_name) else (screen.find_child(node_name, true, false) as Control).get_global_rect()
	return out


static func _t_nothing_moves() -> Dictionary:
	var long_line := "Test line that is long enough to wrap onto a second and a third line in the bubble at any size."
	var cases := {
		"one": [{ "echo_id": "e1", "line": LINE_A }],
		"two": [{ "echo_id": "e0", "line": LINE_B }, { "echo_id": "e2", "line": LINE_B }],
		"long": [{ "echo_id": "e1", "line": long_line }],
	}
	for size in SIZES:
		var m := _shell(size, _snap(3, []))
		var shell := m[1] as RealmShell
		var none := _layout_state(shell, size)
		for case_name in cases:
			shell.set_snapshot(_snap(3, cases[case_name]))
			StageStopUITests._settle_layout(shell)
			shell.call("_sync_card_barks")
			_finish(_layer(shell))
			for entry: Dictionary in cases[case_name]:
				if not _layer(shell).has_card_bark(str(entry["echo_id"])):
					return StageStopUITests._fail(m, "at %s (%s): the bubble for %s did not show" % [str(size), case_name, entry["echo_id"]])
			var during := _layout_state(shell, size)
			for k in none:
				if during[k] != none[k]:
					return StageStopUITests._fail(m, "at %s (%s): %s moved with a bubble: %s -> %s" % [str(size), case_name, k, str(none[k]), str(during[k])])
			shell.set_snapshot(_snap(3, []))
			StageStopUITests._settle_layout(shell)
			var after := _layout_state(shell, size)
			for k in none:
				if after[k] != none[k]:
					return StageStopUITests._fail(m, "at %s (%s): %s did not return after the bubble left: %s -> %s" % [str(size), case_name, k, str(none[k]), str(after[k])])
		m[0].free()
	return { "ok": true }


static func _t_long_line() -> Dictionary:
	var long_line := "Test line that is long enough to wrap onto a second and a third line in the bubble at any size."
	for size in SIZES:
		var m := _shell(size, _snap(3, [{ "echo_id": "e1", "line": long_line }]))
		var shell := m[1] as RealmShell
		var sizes := BarkPopupLayer.card_sizes({}, size)
		var rect := _layer(shell).card_bark_rect("e1")
		var card := _card(shell, "e1").get_global_rect()
		var safe: Rect2 = shell.get("_safe_rect")
		if rect.size.y <= float(sizes["bubble_h"]) + float(sizes["tail_h"]) + 0.5:
			return StageStopUITests._fail(m, "at %s: a wrapped bubble (%s) must be taller than one line" % [str(size), str(rect)])
		if rect.intersects(card):
			return StageStopUITests._fail(m, "at %s: the bubble %s covers its own card %s" % [str(size), str(rect), str(card)])
		if not safe.grow(0.5).encloses(rect):
			return StageStopUITests._fail(m, "at %s: the bubble %s left the screen area %s" % [str(size), str(rect), str(safe)])
		m[0].free()
	return { "ok": true }


## The bubble sits on a layer above the stage screen, and only its button takes the mouse.
static func _t_overlay_input() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
	var shell := m[1] as RealmShell
	var layer := _layer(shell)
	var layer_node := layer.get_parent().get_parent() as CanvasLayer
	if layer_node == null or layer_node.layer <= 0:
		return StageStopUITests._fail(m, "the bubble layer must be a CanvasLayer above the stage screen's layer 0")
	if layer.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return StageStopUITests._fail(m, "the bubble layer must ignore the mouse")
	var node := layer.card_bark_node("e1")
	if node.mouse_filter != Control.MOUSE_FILTER_IGNORE or (node.get_node("BarkTailRow") as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE or (node.get_node("BarkTailRow/BarkTail") as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return StageStopUITests._fail(m, "the bubble frame, tail row and tail must ignore the mouse")
	if layer.card_bark_button("e1").mouse_filter != Control.MOUSE_FILTER_STOP:
		return StageStopUITests._fail(m, "the bubble button must stop the mouse")
	m[0].free()
	return { "ok": true }


## Screen rects of every visible Control under `node` that takes the mouse (stop or pass).
static func _mouse_takers(node: Node, out: Array[Rect2]) -> void:
	if node is Control:
		var c := node as Control
		if not c.visible:
			return
		if c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			out.append(c.get_global_rect())
	for child in node.get_children():
		_mouse_takers(child, out)


## A tap on Advance, at a point the bubble does not draw on, is not taken by the bubble layer, so it reaches the button
## below: Advance starts and the bubble clears. Godot's own hit test could not be driven headless here (the stage screen was
## hit even with no bubble), so the test checks the mouse takers of the layer and then presses Advance.
static func _t_tap_through() -> Dictionary:
	for size in SIZES:
		var m := _shell(size, _snap(3, [{ "echo_id": "e1", "line": LINE_B }]))
		var shell := m[1] as RealmShell
		var screen := shell.get("_active_overlay") as Control
		var layer := _layer(shell)
		var advance := screen.get_node("%AdvanceButton") as Button
		if advance.disabled or not advance.is_visible_in_tree():
			return StageStopUITests._fail(m, "at %s: Advance must be enabled for the tap test" % str(size))
		var takers: Array[Rect2] = []
		_mouse_takers(layer, takers)
		var button_rect := layer.card_bark_button("e1").get_global_rect()
		if takers.size() != 1 or not takers[0].is_equal_approx(button_rect):
			return StageStopUITests._fail(m, "at %s: only the bubble button may take the mouse, got %s" % [str(size), str(takers)])
		var rect := advance.get_global_rect()
		var point := Vector2(-1.0, -1.0)
		for fx in [0.5, 0.1, 0.9, 0.3, 0.7]:
			for fy in [0.5, 0.2, 0.8]:
				var candidate := rect.position + rect.size * Vector2(fx, fy)
				if point.x < 0.0 and not button_rect.has_point(candidate):
					point = candidate
		if point.x < 0.0:
			return StageStopUITests._fail(m, "at %s: the bubble %s covers all of Advance %s" % [str(size), str(button_rect), str(rect)])
		var started: Array = []
		screen.connect("advance_started", func() -> void: started.append(true))
		advance.pressed.emit()
		if started.is_empty() or layer.has_card_bark("e1"):
			return StageStopUITests._fail(m, "at %s: Advance must start and clear the bubble" % str(size))
		m[0].free()
	return { "ok": true }


## A card too near the top of the bounds: the bubble stays inside them (it may then touch the card).
static func _t_top_clamp() -> Dictionary:
	var m := StageStopUITests._mount(LayerScene, Vector2i(1280, 720))
	var layer := m[1] as BarkPopupLayer
	var anchor := ColorRect.new()
	anchor.position = Vector2(500, 20)
	anchor.size = Vector2(100, 80)
	layer.add_child(anchor)
	var bounds := Rect2(16, 16, 1248, 688)
	layer.sync_card_barks([{ "key": "top", "line": LINE_B, "anchor": anchor, "clip": null }], BarkPopupLayer.card_sizes({}, Vector2(1280, 720)), bounds)
	_finish(layer)
	var rect := layer.card_bark_rect("top")
	if rect.position.y < bounds.position.y - 0.5:
		return StageStopUITests._fail(m, "the bubble left the top of the bounds: %s" % str(rect))
	m[0].free()
	return { "ok": true }


static func _t_reduced() -> Dictionary:
	var was := StopMarkMotion.reduced
	for reduced in [true, false]:
		StopMarkMotion.reduced = reduced
		var m := _shell(Vector2(1280, 720), _snap(3, [{ "echo_id": "e1", "line": LINE_A }]), false)
		var layer := _layer(m[1])
		var node := layer.card_bark_node("e1")
		var tween := layer.get("_card_popups")["e1"]["tween"] as Tween
		var start := node.scale
		tween.custom_step(0.07)
		var mid_scale := node.scale
		tween.custom_step(0.2)
		StopMarkMotion.reduced = was
		var ok_alpha := _near(node.modulate.a, 1.0)
		if reduced and (start != Vector2.ONE or mid_scale != Vector2.ONE or not ok_alpha):
			return StageStopUITests._fail(m, "reduced motion must fade only: scale %s %s" % [str(start), str(mid_scale)])
		if not reduced and (start.x >= 1.0 or mid_scale.x <= start.x or node.scale != Vector2.ONE):
			return StageStopUITests._fail(m, "normal motion must pop from under 1 to 1: %s %s %s" % [str(start), str(mid_scale), str(node.scale)])
		m[0].free()
	StopMarkMotion.reduced = was
	return { "ok": true }


static func _t_unknown() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(3, [{ "echo_id": "nobody", "line": LINE_A }]))
	var shell := m[1] as RealmShell
	if _layer(shell).has_card_bark("nobody"):
		return StageStopUITests._fail(m, "a bark for an Echo with no card must be ignored")
	m[0].free()
	return { "ok": true }


static func _t_edge() -> Dictionary:
	var m := StageStopUITests._mount(LayerScene, Vector2i(1280, 720))
	var layer := m[1] as BarkPopupLayer
	var anchor := ColorRect.new()
	anchor.position = Vector2(20, 600)
	anchor.size = Vector2(100, 80)
	layer.add_child(anchor)
	var bounds := Rect2(16, 16, 1248, 688)
	layer.sync_card_barks([{ "key": "left", "line": LINE_B, "anchor": anchor, "clip": null }], BarkPopupLayer.card_sizes({}, Vector2(1280, 720)), bounds)
	_finish(layer)
	var rect := layer.card_bark_rect("left")
	var tail := layer.card_bark_node("left").get_node("BarkTailRow/BarkTail") as Control
	if rect.position.x < bounds.position.x - 0.5:
		return StageStopUITests._fail(m, "the bubble left the screen: %s" % str(rect))
	if absf(tail.get_global_rect().get_center().x - 70.0) > 1.0:
		return StageStopUITests._fail(m, "the tail must still point at the card centre (70), got %f" % tail.get_global_rect().get_center().x)
	anchor.position = Vector2(1180, 600)
	layer.sync_card_barks([{ "key": "left", "line": LINE_B, "anchor": anchor, "clip": null }], BarkPopupLayer.card_sizes({}, Vector2(1280, 720)), bounds)
	rect = layer.card_bark_rect("left")
	if rect.end.x > bounds.end.x + 0.5:
		return StageStopUITests._fail(m, "the bubble left the screen on the right: %s" % str(rect))
	m[0].free()
	return { "ok": true }


static func _t_leave_stage() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
	var shell := m[1] as RealmShell
	var layer := _layer(shell)
	var map_snap := _snap(3, [{ "echo_id": "e1", "line": LINE_A }])
	map_snap["type"] = "flow.stage_map"
	shell.call("_update_card_barks", map_snap)
	if layer.has_card_bark("e1"):
		return StageStopUITests._fail(m, "a non-explore snapshot must remove the bubbles")
	m[0].free()
	return { "ok": true }


## The party bark on the token keeps its timing: fade in 0.15 s, hold 2.5 s, fade out 0.5 s, and the same actor replaces it.
static func _t_party_path() -> Dictionary:
	var m := StageStopUITests._mount(LayerScene, Vector2i(1280, 720))
	var layer := m[1] as BarkPopupLayer
	layer.show_barks([{ "actor_id": "party", "bark_line": LINE_A, "screen_pos": Vector2(300, 300), "is_response": false }])
	var entry: Dictionary = layer.get("_active_popups")["party"]
	var node := entry["node"] as Control
	var tween := entry["tween"] as Tween
	if not _near(node.modulate.a, 0.0) or not _near(node.scale.x, 0.9):
		return StageStopUITests._fail(m, "the party bark must start at alpha 0 and scale 0.9")
	tween.custom_step(0.15)
	if not _near(node.modulate.a, 1.0) or not _near(node.scale.x, 1.0):
		return StageStopUITests._fail(m, "the party bark must be fully shown after 0.15 s")
	tween.custom_step(2.49)
	if not _near(node.modulate.a, 1.0):
		return StageStopUITests._fail(m, "the party bark must hold for 2.5 s")
	tween.custom_step(0.26)
	if node.modulate.a > 0.55 or node.modulate.a < 0.45:
		return StageStopUITests._fail(m, "the party bark must be half faded 0.25 s into the 0.5 s fade out, got %f" % node.modulate.a)
	var again := (layer.get("_active_popups") as Dictionary).size()
	layer.show_barks([{ "actor_id": "party", "bark_line": LINE_B, "screen_pos": Vector2(300, 300), "is_response": false }])
	var replaced: Dictionary = layer.get("_active_popups")["party"]
	if again != 1 or (layer.get("_active_popups") as Dictionary).size() != 1 or replaced["node"] == node:
		return StageStopUITests._fail(m, "the same actor must replace its bubble")
	if layer.has_card_bark("party") or layer.get("_card_popups").size() != 0:
		return StageStopUITests._fail(m, "a party bark must not create a card bubble")
	m[0].free()
	return { "ok": true }


static func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.002


static func _t_spoken_name() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(2, [{ "echo_id": "e1", "line": LINE_A }]))
	var said := _layer(m[1]).card_bark_button("e1").accessibility_name
	if said != "Echo 1: " + LINE_A:
		return StageStopUITests._fail(m, "the bubble is spoken as name and line, got '%s'" % said)
	m[0].free()
	return { "ok": true }
