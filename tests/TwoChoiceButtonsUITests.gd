class_name TwoChoiceButtonsUITests

## V2-BOND-004 D1: the shared two-button component and the engagement modal that now builds its button row from it.
## Pinned values in _t_modal_unchanged were captured from the modal BEFORE the extraction.

const ComponentScene := preload("res://ui/components/TwoChoiceButtons.tscn")
const ModalScene := preload("res://ui/overlays/realm/EngagementModal.tscn")
const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("two_choice_buttons_ui/order_texts_and_chosen_ids", Callable(TwoChoiceButtonsUITests, "_t_order"))
	runner.register_test("two_choice_buttons_ui/disabled_state", Callable(TwoChoiceButtonsUITests, "_t_disabled"))
	runner.register_test("two_choice_buttons_ui/guard_ignores_early_presses_and_is_off_by_default", Callable(TwoChoiceButtonsUITests, "_t_guard"))
	runner.register_test("two_choice_buttons_ui/focus_and_tab_order", Callable(TwoChoiceButtonsUITests, "_t_focus"))
	runner.register_test("two_choice_buttons_ui/sizes_are_shares_with_floor_and_cap_three_sizes", Callable(TwoChoiceButtonsUITests, "_t_sizes"))
	runner.register_test("two_choice_buttons_ui/component_has_no_game_words", Callable(TwoChoiceButtonsUITests, "_t_generic"))
	runner.register_test("two_choice_buttons_ui/engagement_modal_rendering_is_unchanged", Callable(TwoChoiceButtonsUITests, "_t_modal_unchanged"))
	runner.register_test("two_choice_buttons_ui/engagement_modal_actions_go_through_the_component", Callable(TwoChoiceButtonsUITests, "_t_modal_actions"))


static func _make(ids: Array = ["go", "back"]) -> Array:
	var m := StageStopUITests._mount(ComponentScene, Vector2i(1280, 720))
	var c := m[1] as TwoChoiceButtons
	c.setup("Keep going", "Go back", ids)
	StageStopUITests._settle_layout(c)
	return m


static func _t_order() -> Dictionary:
	var m := _make()
	var c := m[1] as TwoChoiceButtons
	var got: Array = []
	c.chosen.connect(func(id: String) -> void: got.append(id))
	var p := c.primary_button()
	var s := c.secondary_button()
	if p.text != "Keep going" or s.text != "Go back":
		return StageStopUITests._fail(m, "texts not set")
	if not s.get_global_rect().end.x < p.get_global_rect().position.x:
		return StageStopUITests._fail(m, "the secondary must sit left of the primary")
	if absf(p.get_global_rect().position.x - s.get_global_rect().end.x - 12.0) > 0.5:
		return StageStopUITests._fail(m, "gap must be 12")
	p.pressed.emit()
	s.pressed.emit()
	if got != ["go", "back"]:
		return StageStopUITests._fail(m, "chosen ids wrong: %s" % str(got))
	m[0].free()
	return { "ok": true }


static func _t_disabled() -> Dictionary:
	var m := _make()
	var c := m[1] as TwoChoiceButtons
	c.set_enabled(false)
	if not c.primary_button().disabled or not c.secondary_button().disabled:
		return StageStopUITests._fail(m, "both buttons must be disabled")
	c.set_enabled(true)
	if c.primary_button().disabled or c.secondary_button().disabled:
		return StageStopUITests._fail(m, "both buttons must be enabled again")
	m[0].free()
	return { "ok": true }


static func _t_guard() -> Dictionary:
	var m := _make()
	var c := m[1] as TwoChoiceButtons
	var got: Array = []
	c.chosen.connect(func(id: String) -> void: got.append(id))
	var now := [1000]
	c.clock = func() -> int: return now[0]
	c.arm()
	c.primary_button().pressed.emit()
	if got.size() != 1:
		return StageStopUITests._fail(m, "guard is off by default; the press must pass")
	c.guard_seconds = 0.05
	c.arm()
	now[0] = 1010
	c.primary_button().pressed.emit()
	c.secondary_button().pressed.emit()
	if got.size() != 1 or not c.guard_active():
		return StageStopUITests._fail(m, "presses inside the guard must be ignored")
	now[0] = 1049
	c.primary_button().pressed.emit()
	if got.size() != 1:
		return StageStopUITests._fail(m, "a press 1 ms before the end is still ignored")
	now[0] = 1050
	c.secondary_button().pressed.emit()
	if got != ["go", "back"] or c.guard_active():
		return StageStopUITests._fail(m, "a press after the guard must pass: %s" % str(got))
	m[0].free()
	return { "ok": true }


static func _t_focus() -> Dictionary:
	var m := _make()
	var c := m[1] as TwoChoiceButtons
	var p := c.primary_button()
	var s := c.secondary_button()
	if p.focus_mode != Control.FOCUS_ALL or s.focus_mode != Control.FOCUS_ALL:
		return StageStopUITests._fail(m, "both buttons must take focus")
	if s.find_next_valid_focus() != p or p.find_prev_valid_focus() != s:
		return StageStopUITests._fail(m, "Tab order must run secondary then primary")
	c.focus_default()
	if not p.has_focus():
		return StageStopUITests._fail(m, "default focus is the primary")
	c.default_focus = &"secondary"
	c.focus_default()
	if not s.has_focus():
		return StageStopUITests._fail(m, "default focus must follow default_focus")
	c.set_enabled(false)
	s.release_focus()
	c.focus_default()
	if s.has_focus() or p.has_focus():
		return StageStopUITests._fail(m, "a disabled button must not take focus")
	m[0].free()
	return { "ok": true }


static func _t_sizes() -> Dictionary:
	var m := _make()
	var c := m[1] as TwoChoiceButtons
	for size in SIZES:
		c.apply_layout({ "logical_size": size })
		var p := c.primary_button().custom_minimum_size
		var s := c.secondary_button().custom_minimum_size
		if p != Vector2(140, 56) or s != Vector2(120, 56):
			return StageStopUITests._fail(m, "default sizes at %s: %s %s" % [str(size), str(p), str(s)])
	c.presentation = { "height_share": 0.1, "height_floor_px": 48.0, "height_cap_px": 80.0 }
	var want := { 540.0: 54.0, 720.0: 72.0, 1080.0: 80.0 }
	for size in SIZES:
		c.apply_layout({ "logical_size": size })
		if absf(c.primary_button().custom_minimum_size.y - float(want[size.y])) > 0.5:
			return StageStopUITests._fail(m, "share height at %s: %f" % [str(size), c.primary_button().custom_minimum_size.y])
	c.presentation = { "height_share": 0.01, "height_floor_px": 10.0, "height_cap_px": 20.0 }
	c.apply_layout({ "logical_size": Vector2(960, 540) })
	if c.primary_button().custom_minimum_size.y < 48.0:
		return StageStopUITests._fail(m, "target must never fall below 48")
	m[0].free()
	return { "ok": true }


static func _t_generic() -> Dictionary:
	for path in ["res://ui/components/TwoChoiceButtons.gd", "res://ui/components/TwoChoiceButtons.tscn"]:
		var text := FileAccess.get_file_as_string(path).to_lower()
		for word in ["bond", "engage", "encounter", "rescue", "abandon"]:
			if text.contains(word):
				return { "ok": false, "error": "%s contains the word %s" % [path, word] }
	return { "ok": true }


static func _modal(size: Vector2, payload: Dictionary) -> Array:
	var m := StageStopUITests._mount(ModalScene, Vector2i(size))
	var data := payload.duplicate(true)
	data["layout"] = { "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO }
	m[1].call("present", data)
	StageStopUITests._settle_layout(m[1])
	return m


static func _t_modal_unchanged() -> Dictionary:
	var base := "SafeFrame/Center/Card/Content/ButtonRow/"
	for size in SIZES:
		var m := _modal(size, { "pending": { "revealed": true, "type": "combat" }, "engage_action": { "type": "a" }, "ignore_action": { "type": "b" } })
		var modal := m[1] as Control
		var pass_b := modal.get_node(base + "SecondaryButton") as Button
		var enter_b := modal.get_node(base + "PrimaryButton") as Button
		# Pinned from the modal before the extraction (Pass left, Enter right, gap 12, each 56 high).
		if pass_b.text != "Pass" or enter_b.text != "Enter":
			return StageStopUITests._fail(m, "texts changed")
		if pass_b.theme_type_variation != &"RealmModalSecondaryButton" or enter_b.theme_type_variation != &"RealmModalPrimaryButton":
			return StageStopUITests._fail(m, "theme variations changed")
		if pass_b.get_rect().size != Vector2(120, 56) or enter_b.get_rect().size != Vector2(140, 56):
			return StageStopUITests._fail(m, "button sizes changed at %s" % str(size))
		var row := modal.get_node("SafeFrame/Center/Card/Content/ButtonRow") as Control
		if row.get_theme_constant("separation") != 12 or absf(enter_b.get_global_rect().position.x - pass_b.get_global_rect().end.x - 12.0) > 0.5:
			return StageStopUITests._fail(m, "button gap changed")
		var card := modal.get_node("SafeFrame/Center/Card") as Control
		if absf((pass_b.get_global_rect().position.x + enter_b.get_global_rect().end.x) / 2.0 - card.get_global_rect().get_center().x) > 0.5:
			return StageStopUITests._fail(m, "the row is no longer centred")
		m[0].free()
	var m := _modal(Vector2(1280, 720), { "pending": { "revealed": false }, "engage_action": { "type": "a" }, "ignore_action": {} })
	var modal := m[1] as Control
	if modal.get_node(base + "SecondaryButton").visible or not modal.get_node(base + "PrimaryButton").visible:
		return StageStopUITests._fail(m, "no pass action: only Enter shows")
	m[0].free()
	return { "ok": true }


static func _t_modal_actions() -> Dictionary:
	var base := "SafeFrame/Center/Card/Content/ButtonRow/"
	var m := _modal(Vector2(1280, 720), { "pending": { "revealed": true, "type": "combat" }, "engage_action": { "type": "a" }, "ignore_action": { "type": "b" } })
	var modal := m[1] as Control
	var actions: Array = []
	var dismissed := [0]
	modal.connect("action_requested", func(a: Dictionary) -> void: actions.append(a.get("type")))
	modal.connect("dismiss_requested", func() -> void: dismissed[0] += 1)
	(modal.get_node(base + "PrimaryButton") as Button).pressed.emit()
	(modal.get_node(base + "SecondaryButton") as Button).pressed.emit()
	if actions != ["a", "b"] or dismissed[0] != 2:
		return StageStopUITests._fail(m, "Enter then Pass must emit a then b, each with a dismiss: %s %d" % [str(actions), dismissed[0]])
	if not modal.get_node("SafeFrame/Center/Card/Content/ButtonRow") is TwoChoiceButtons:
		return StageStopUITests._fail(m, "the modal row must be the shared component")
	m[0].free()
	return { "ok": true }
