extends RefCounted
class_name CardBarkUITests

## V2-BOND-004 D0c-UI: the card bark bubble (D-59, D-87). Each test mounts the real RealmShell, and the real stage screen
## where the lane matters. The lines below are test strings only. They are not shipped copy.

const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const LayerScene := preload("res://ui/screens/combat/BarkPopupLayer.tscn")
const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]
const LINE_A := "Test line A."
const LINE_B := "Test line B, a little longer than the first."


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("card_bark_ui/bubble_above_the_right_card_no_name_three_sizes", Callable(CardBarkUITests, "_t_above_card"))
	runner.register_test("card_bark_ui/lane_values_are_shares_with_floor_and_cap", Callable(CardBarkUITests, "_t_lane_values"))
	runner.register_test("card_bark_ui/stays_after_five_seconds", Callable(CardBarkUITests, "_t_persists"))
	runner.register_test("card_bark_ui/tap_dismisses_and_focus_returns_to_advance", Callable(CardBarkUITests, "_t_tap"))
	runner.register_test("card_bark_ui/enter_dismisses", Callable(CardBarkUITests, "_t_enter"))
	runner.register_test("card_bark_ui/advance_clears_and_a_refresh_does_not_bring_it_back", Callable(CardBarkUITests, "_t_advance"))
	runner.register_test("card_bark_ui/two_barks_at_once_each_above_its_own_card", Callable(CardBarkUITests, "_t_two"))
	runner.register_test("card_bark_ui/lane_and_camera_rect_only_while_a_bark_shows", Callable(CardBarkUITests, "_t_lane"))
	runner.register_test("card_bark_ui/long_line_grows_the_lane_and_stays_off_advance", Callable(CardBarkUITests, "_t_long_line"))
	runner.register_test("card_bark_ui/free_camera_moves_up_by_the_lane_and_back", Callable(CardBarkUITests, "_t_free_camera"))
	runner.register_test("card_bark_ui/reduced_motion_fades_without_scale", Callable(CardBarkUITests, "_t_reduced"))
	runner.register_test("card_bark_ui/bark_for_an_echo_not_in_the_row_is_ignored", Callable(CardBarkUITests, "_t_unknown"))
	runner.register_test("card_bark_ui/card_at_the_screen_edge_keeps_the_bubble_inside", Callable(CardBarkUITests, "_t_edge"))
	runner.register_test("card_bark_ui/leaving_the_stage_snapshot_removes_the_bubbles", Callable(CardBarkUITests, "_t_leave_stage"))
	runner.register_test("combat_ui/party_bark_path_unchanged_by_card_barks", Callable(CardBarkUITests, "_t_party_path"))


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


static func _t_lane_values() -> Dictionary:
	var want := { Vector2(960, 540): 61.0, Vector2(1280, 720): 61.0, Vector2(1920, 1080): 84.0 }
	for size in want:
		var lane := BarkPopupLayer.card_lane_px({}, size)
		if lane != float(want[size]):
			return { "ok": false, "error": "lane at %s must be %f, got %f" % [str(size), want[size], lane] }
	var over := BarkPopupLayer.card_lane_px({ "card_bark_bubble_floor_px": 60.0, "card_bark_bubble_cap_px": 60.0 }, Vector2(1280, 720))
	if over != 60.0 + 9.0 + 4.0:
		return { "ok": false, "error": "presentation keys must override the literals, got %f" % over }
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
	if float(overlay.get("_card_bark_lane")) != 0.0:
		return StageStopUITests._fail(m, "the lane must return when the bubbles clear")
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


static func _t_lane() -> Dictionary:
	for size in SIZES:
		var layout := { "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO }
		var m := _shell(size, _snap(3, []))
		var shell := m[1] as RealmShell
		var screen := shell.get("_active_overlay") as Control
		var region := screen.get_node("%BottomHudRegion") as Control
		var before: Rect2 = screen.call("_explore_spatial_rect", layout)
		var region_before := region.get_global_rect()
		var lane := BarkPopupLayer.card_lane_px({}, size)
		var cam := screen.get("camera") as BoardCameraController
		screen.call("select_board_target", "party")
		screen.call("_push_camera_follow_target")
		var lock_before := cam.get("_follow_target_local") as Vector2
		shell.set_snapshot(_snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
		StageStopUITests._settle_layout(shell)
		var during: Rect2 = screen.call("_explore_spatial_rect", layout)
		var where := "at %s" % str(size)
		if not is_equal_approx(before.end.y - during.end.y, lane) or before.position != during.position or before.size.x != during.size.x:
			return StageStopUITests._fail(m, "%s: the camera rect must shrink by the lane %f at the bottom only: %s -> %s" % [where, lane, str(before), str(during)])
		if not is_equal_approx(region_before.end.y - region.get_global_rect().end.y, lane):
			return StageStopUITests._fail(m, "%s: the bottom HUD must move up by the lane" % where)
		var bubble := _layer(shell).card_bark_rect("e1")
		if bubble.position.y < region.get_global_rect().end.y:
			return StageStopUITests._fail(m, "%s: the bubble %s overlaps the bottom HUD %s" % [where, str(bubble), str(region.get_global_rect())])
		screen.call("_push_camera_follow_target")
		var shifted := (cam.get("_follow_target_local") as Vector2) - lock_before
		var token_y: float = (screen.call("_party_bark_anchor") as Vector2).y
		if shifted.x != 0.0 or not is_equal_approx(shifted.y, lane / cam.zoom.y):
			return StageStopUITests._fail(m, "%s: the camera must lock the lane lower in the world (so the token draws higher), got %s" % [where, str(shifted)])
		if token_y - lane > during.end.y:
			return StageStopUITests._fail(m, "%s: the party token (y %f, shifted by the lane) must stay inside the camera rect (end %f)" % [where, token_y, during.end.y])
		_layer(shell).card_bark_button("e1").pressed.emit()
		StageStopUITests._settle_layout(shell)
		var after: Rect2 = screen.call("_explore_spatial_rect", layout)
		screen.call("_push_camera_follow_target")
		if (cam.get("_follow_target_local") as Vector2) != lock_before:
			return StageStopUITests._fail(m, "%s: the camera lock must return after the dismiss" % where)
		if after != before or region.get_global_rect() != region_before:
			return StageStopUITests._fail(m, "%s: the rect and the HUD must return after the dismiss: %s vs %s" % [where, str(after), str(before)])
		m[0].free()
	return { "ok": true }


static func _t_long_line() -> Dictionary:
	var long_line := "Test line that is long enough to wrap onto a second and a third line in the bubble at any size."
	for size in SIZES:
		var m := _shell(size, _snap(3, [{ "echo_id": "e1", "line": long_line }]))
		var shell := m[1] as RealmShell
		var screen := shell.get("_active_overlay") as Control
		var base := BarkPopupLayer.card_lane_px({}, size)
		var lane := float(screen.get("_card_bark_lane"))
		var rect := _layer(shell).card_bark_rect("e1")
		var advance := screen.get_node("%AdvanceButton") as Control
		if lane <= base or absf(lane - (rect.size.y + float(BarkPopupLayer.card_sizes({}, size)["gap"]))) > 0.5:
			return StageStopUITests._fail(m, "at %s: a wrapped bubble (%s) must grow the lane above %f, got %f" % [str(size), str(rect), base, lane])
		if rect.intersects(advance.get_global_rect()):
			return StageStopUITests._fail(m, "at %s: the bubble %s covers Advance %s" % [str(size), str(rect), str(advance.get_global_rect())])
		m[0].free()
	return { "ok": true }


static func _t_free_camera() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(3, []))
	var shell := m[1] as RealmShell
	var screen := shell.get("_active_overlay") as Control
	var cam := screen.get("camera") as BoardCameraController
	var y0 := cam.position.y
	var lane := BarkPopupLayer.card_lane_px({}, Vector2(1280, 720))
	shell.set_snapshot(_snap(3, [{ "echo_id": "e1", "line": LINE_A }]))
	if cam.mode != BoardCameraController.Mode.FREE and cam.mode != BoardCameraController.Mode.FOLLOW_PARTY:
		return StageStopUITests._fail(m, "the test expects a camera that is not locked on a situation")
	var moved := cam.position.y - y0
	if not is_equal_approx(moved, lane / cam.zoom.y):
		return StageStopUITests._fail(m, "the view must move up by the lane when a bubble shows, moved %f" % moved)
	_layer(shell).card_bark_button("e1").pressed.emit()
	if not is_equal_approx(cam.position.y, y0):
		return StageStopUITests._fail(m, "the view must return after the dismiss, at %f instead of %f" % [cam.position.y, y0])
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
	if _layer(shell).has_card_bark("nobody") or float((shell.get("_active_overlay") as Control).get("_card_bark_lane")) != 0.0:
		return StageStopUITests._fail(m, "a bark for an Echo with no card must be ignored and reserve no lane")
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
