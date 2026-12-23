extends RefCounted
## V2-BOND-004 D4-3: the moment after a bond stop answer (D-141 to D-148; mockup v4 s1-stop). Registered by BondChoiceBarUITests
## under "bond_choice_ui/answer_*". The snapshots come from the real handler; the timeline is driven with custom_step.

const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]
const SIZE := Vector2(1280, 720)


static func register(runner: CoreTestRunner) -> void:
	var t := load("res://tests/BondAnswerUITests.gd") as GDScript
	for name: String in ["rescue_order_and_times", "slip_keeps_the_cell_and_the_steps", "turn_back_line_then_rescue", "no_fear_tag_without_fear",
			"abandon_order_and_times", "coin_text_leaves_out_zero_parts", "bond_line_both_directions_and_none", "bond_notice_is_not_the_anansi_line_and_looks_by_direction", "bond_notice_is_clear_of_the_path_hud_three_sizes", "plays_once_and_a_refresh_ends_it",
			"early_press_ends_it_and_sends_nothing", "skip_by_enter_after_a_click_shows_the_focus", "a_hidden_moment_opens_no_popup", "reduced_motion_is_still", "resize_hide_and_free_end_it", "no_overlap_at_three_sizes"]:
		runner.register_test("bond_choice_ui/answer_" + name, Callable(t, "_t_" + name))


# ─── Fixtures ─────────────────────────────────────────────────────────────────

## A waiting stop with a Go back cell beside the party, so the real handler moves it.
static func _rt_walk(n: int) -> FlowRuntime:
	var rt := BondChoiceBarUITests._rt_met(n)
	var m := StageBondInterruptTests._map(rt)
	var at := ActiveStageService.stage_integer_cell(m["party_pos"])
	var col := int(at["col"])
	(m["pending_bond_interrupt"] as Dictionary)["back"] = { "col": col - 1 if col > 0 else col + 1, "row": int(at["row"]) }
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	return rt


## Echo 1 overrides Keep going (C7), so the answer holds `turned_back`.
static func _rt_turn() -> FlowRuntime:
	var rt := StageBondInterruptTests._rt_c7([StageBondInterruptTests._MEDIUM])
	for edge_v in rt.flow_ctx.save_data["sanctum"]["bonds"]:
		(edge_v as Dictionary)["met"] = { "source": BondService.MET_SOURCE_LEGACY }
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	return rt


## [host, shell, screen, answer snapshot, before snapshot]. The stop is on screen with 3 steps walked; `_answer` has not been shown.
static func _setup(rt: FlowRuntime, choice: String, size: Vector2 = SIZE) -> Array:
	var before: Dictionary = (rt.flow_ctx.last_snapshot as Dictionary).duplicate(true)
	# No Anansi line: the travel label then holds only what the answer puts there.
	(before["data"] as Dictionary)["travel_snippet"] = ""
	var m := BondChoiceBarUITests._shell(size, before)
	(m[2] as StageExploreScreen).get_node("%StepProgressBar").call("set_spent", 3)
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": choice })
	var after: Dictionary = (rt.flow_ctx.last_snapshot as Dictionary).duplicate(true)
	(after["data"] as Dictionary)["travel_snippet"] = ""
	return [m[0], m[1], m[2], after, before]


static func _show(m: Array, snap: Dictionary = {}) -> void:
	(m[1] as RealmShell).set_snapshot(m[3] if snap.is_empty() else snap)
	StageStopUITests._settle_layout(m[1])


static func _running(m: Array) -> bool:
	return (m[2] as StageExploreScreen).get("_moment").running()


## Steps the moment's clock to `t` seconds after the answer. `at` holds the time already stepped.
static func _to(m: Array, at: Array, t: float) -> void:
	var tween := (m[2] as StageExploreScreen).get("_moment").get("_tween") as Tween
	if tween != null and tween.is_valid():
		tween.custom_step(t - float(at[0]))
	at[0] = t


static func _answer(m: Array) -> Dictionary:
	return m[3]["data"]["bond_answer"]


static func _card(m: Array, id: String) -> EchoCardItem:
	return (m[1] as RealmShell).call("_card_for_id", id)


static func _barks(m: Array) -> BarkPopupLayer:
	return (m[1] as RealmShell).get_node("%CardBarkLayer")


static func _line(m: Array, id: String) -> String:
	var button := _barks(m).card_bark_button(id)
	return button.text if button != null else ""


static func _bubbles(m: Array) -> int:
	return (_barks(m).get("_card_popups") as Dictionary).size()


static func _chip(m: Array, name: String) -> RisingChip:
	return (m[1] as RealmShell).get_node("%" + name)


static func _chip_text(chip: RisingChip) -> String:
	return (chip.get_node("ChipRow/ChipLabel") as Label).text


static func _advance(m: Array) -> Button:
	return (m[2] as StageExploreScreen).get_node("%AdvanceButton")


static func _spent(m: Array) -> int:
	return int((m[2] as StageExploreScreen).get_node("%StepProgressBar").call("spent"))


static func _token(m: Array) -> Node2D:
	return (m[2] as StageExploreScreen).get_node("%PartyTokenLayer")


static func _cell_pos(m: Array, cell: Dictionary) -> Vector2:
	return ((m[2] as StageExploreScreen).get_node("%Board") as TileMapLayer).map_to_local(Vector2i(int(cell["col"]), int(cell["row"])))


static func _snippet(m: Array) -> Label:
	return (m[2] as StageExploreScreen).get_node("%TravelSnippetLabel")


static func _notice(m: Array) -> PathNotice:
	return (m[2] as StageExploreScreen).get_node("%BondNotice")


static func _notice_text(m: Array) -> String:
	return (_notice(m).get_node("%NoticeLabel") as Label).text


static func _shown_hp(card: EchoCardItem) -> String:
	return card.hp_label.text


static func _hp_text(m: Array, id: String, snap: int = 3) -> String:
	for row_v in m[snap]["data"]["party_preview"]:
		if str(row_v.get("id", "")) == id:
			return "HP %d/%d" % [int(row_v["hp"]), int(row_v["max_hp"])]
	return ""


## D-152: a rescue costs no health. No card is hit, no number flies, and every card shows the health from before the answer.
static func _unhurt(m: Array, errs: Array, when: String) -> void:
	for child: Node in (m[1] as RealmShell).get_node("%EchoBar").get_children():
		var card := child as EchoCardItem
		if card == null:
			continue
		var hit := card.get("_hit_tween") as Tween
		var drop := card.get("_hp_tween") as Tween
		_eq(errs, "%s: %s not hit" % [when, card.actor_id()], [_shown_hp(card), hit != null and hit.is_valid(), drop != null and drop.is_valid()],
			[_hp_text(m, card.actor_id(), 4), false, false])
	for number: Node in (m[1] as RealmShell).get_node("%FeedbackLayer").get_children():
		_eq(errs, when + ": no damage number", (number as Control).visible, false)


static func _still_camera(m: Array) -> bool:
	return (m[2] as StageExploreScreen).camera.offset == Vector2.ZERO


static func _result(m: Array, errs: Array) -> Dictionary:
	m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs)) }


static func _eq(errs: Array, what: String, got: Variant, want: Variant) -> void:
	if typeof(got) != typeof(want) or got != want:
		errs.append("%s: got %s, want %s" % [what, str(got), str(want)])


# ─── Tests ────────────────────────────────────────────────────────────────────

static func _t_rescue_order_and_times() -> Dictionary:
	var errs: Array = []
	var m := _setup(_rt_walk(3), "rescue")
	var answer := _answer(m)
	var id := str(answer["echo_id"])
	_eq(errs, "fixture: the party steps back", (answer["step"] as Dictionary).is_empty(), false)
	# The removed cost fields, put back: the screen must not act on them (D-152).
	(answer["cost"] as Dictionary).merge({ "damage": 5, "damage_echo_id": id }, true)
	_show(m)
	var at := [0.0]
	var token := _token(m)
	var bar := BondChoiceBarUITests._bar(m[2])
	_eq(errs, "0.0: runs, bar fading, not shown", [_running(m), bar.is_shown(), bar.visible], [true, false, true])
	_eq(errs, "0.0: old cell", token.call("display_position"), _cell_pos(m, answer["step"]["from"]))
	_unhurt(m, errs, "0.0")
	_eq(errs, "0.0: no bubble, no chip, 3 steps", [_bubbles(m), _chip(m, "CoinChip").visible, _spent(m)], [0, false, 3])
	_eq(errs, "0.0: plain Advance, enabled, no icon", [_advance(m).text, _advance(m).disabled, _advance(m).icon == null],
		[str((m[2] as Node).get("_advance_text")), false, true])
	_to(m, at, 0.19)
	_eq(errs, "0.19: not walking yet", _spent(m), 3)
	_to(m, at, 0.21)
	_eq(errs, "0.21: one step fewer", _spent(m), 2)
	var from := _cell_pos(m, answer["step"]["from"])
	var to := _cell_pos(m, answer["step"]["to"])
	(token.get("_pstate") as RefCounted).call("advance", 0.175)
	_eq(errs, "half of the walk is half of the way (straight, constant)", (token.call("display_position") as Vector2).is_equal_approx(from.lerp(to, 0.5)), true)
	(token.get("_pstate") as RefCounted).call("advance", 0.2)
	_eq(errs, "0.35 s of walk: on the cell behind", (token.call("display_position") as Vector2).is_equal_approx(to), true)
	_to(m, at, 0.59)
	_eq(errs, "0.59: no cost yet", [_bubbles(m), _chip(m, "CoinChip").visible], [0, false])
	_to(m, at, 0.61)
	_eq(errs, "0.61: settled bubbles", _bubbles(m), (m[3]["data"]["card_barks"] as Array).size())
	_eq(errs, "0.61: coin chip", [_chip(m, "CoinChip").visible, _chip_text(_chip(m, "CoinChip"))],
		[true, RealmShell.coin_text(int(answer["cost"]["ase"]), int(answer["cost"]["ekwan"]))])
	_unhurt(m, errs, "0.61")
	_to(m, at, 1.19)
	_eq(errs, "1.19: not ready", [_running(m), _advance(m).icon == null], [true, true])
	_to(m, at, 1.21)
	_eq(errs, "1.21: Rest here with focus", [_running(m), _advance(m).text, _advance(m).icon != null, _advance(m).has_focus()],
		[false, StageWhyText.text("ui", "advance_rest_here"), true, true])
	_eq(errs, "no camera shake", _still_camera(m), true)
	return _result(m, errs)


static func _t_slip_keeps_the_cell_and_the_steps() -> Dictionary:
	var errs: Array = []
	var rt := _rt_walk(3)
	var em := StageBondInterruptTests._map(rt)
	var back: Dictionary = em["pending_bond_interrupt"]["back"]
	# As after a slip: the cell behind the party is the known unstable cell.
	em["known_hazards"] = [{ "id": "haz.0", "type": "unstable", "col": back["col"], "row": back["row"], "triggered": true }]
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	var m := _setup(rt, "rescue")
	_eq(errs, "fixture: the party stays", _answer(m)["step"], {})
	var where: Vector2 = _token(m).call("display_position")
	_show(m)
	var at := [0.0]
	_to(m, at, 0.3)
	(_token(m).get("_pstate") as RefCounted).call("advance", 1.0)
	_eq(errs, "no walk, steps kept", [_token(m).call("display_position"), _spent(m)], [where, 3])
	_to(m, at, 0.61)
	_eq(errs, "the costs keep their time", _chip(m, "CoinChip").visible, true)
	_to(m, at, 1.21)
	_eq(errs, "ready at 1.2", _running(m), false)
	return _result(m, errs)


static func _t_turn_back_line_then_rescue() -> Dictionary:
	var errs: Array = []
	var m := _setup(_rt_turn(), "abandon")
	var answer := _answer(m)
	var turned: Dictionary = answer.get("turned_back", {})
	var id := str(turned.get("echo_id", ""))
	_eq(errs, "fixture: override with fear", [str(answer["applied"]), int(turned.get("fear_delta", 0)) > 0], ["rescue", true])
	_show(m)
	var at := [0.0]
	var fear := _chip(m, "FearChip")
	_to(m, at, 0.19)
	_eq(errs, "bar fades first", [_bubbles(m), fear.visible], [0, false])
	_to(m, at, 0.21)
	_eq(errs, "0.21: only the turn-back line", [_bubbles(m), _line(m, id)], [1, str(turned["line"])])
	_to(m, at, 0.31)
	_eq(errs, "0.31: Fear tag, no number", [fear.visible, _chip_text(fear)], [true, StageWhyText.text("ui", "answer_fear")])
	_eq(errs, "tag above the bubble", fear.get_global_rect().intersects(_barks(m).card_bark_rect(id)), false)
	_to(m, at, 0.89)
	_eq(errs, "0.89: the walk waits", _spent(m), 3)
	_to(m, at, 0.91)
	_eq(errs, "0.91: the walk", _spent(m), 2 if not (answer["step"] as Dictionary).is_empty() else 3)
	_to(m, at, 1.29)
	_eq(errs, "1.29: no cost", _chip(m, "CoinChip").visible, false)
	_to(m, at, 1.31)
	_eq(errs, "1.31: cost", _chip(m, "CoinChip").visible, true)
	var want := str(turned["line"])
	for row_v in m[3]["data"].get("card_barks", []):
		if str(row_v["echo_id"]) == id:
			want = str(row_v["line"])
	_eq(errs, "the settled line of that Echo replaces the first", _line(m, id), want)
	_to(m, at, 1.89)
	_eq(errs, "1.89: not ready", _running(m), true)
	_to(m, at, 1.91)
	_eq(errs, "1.91: ready", _running(m), false)
	return _result(m, errs)


static func _t_no_fear_tag_without_fear() -> Dictionary:
	var errs: Array = []
	for delta: int in [0, -2]:
		var m := _setup(_rt_turn(), "abandon")
		(_answer(m)["turned_back"] as Dictionary)["fear_delta"] = delta
		_show(m)
		var at := [0.0]
		_to(m, at, 0.6)
		_eq(errs, "fear %d: no tag" % delta, _chip(m, "FearChip").visible, false)
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs)) }


static func _t_abandon_order_and_times() -> Dictionary:
	var errs: Array = []
	var m := _setup(BondChoiceBarUITests._rt_met(3), "abandon")
	var id := str(_answer(m)["echo_id"])
	_eq(errs, "fixture", str(_answer(m)["applied"]), "abandon")
	var where: Vector2 = _token(m).call("display_position")
	_show(m)
	var at := [0.0]
	var card := _card(m, id)
	_eq(errs, "0.0: not Out yet", card.pill_kind, "")
	_to(m, at, 0.19)
	_eq(errs, "0.19: not Out yet", card.pill_kind, "")
	_to(m, at, 0.21)
	_eq(errs, "0.21: Out, the drop starts", [card.pill_kind, float(card.get("_drop_share")) < 1.0], ["out", true])
	(card.get("_drop_tween") as Tween).custom_step(0.31)
	_eq(errs, "dropped after 0.3 s", [float(card.get("_drop_share")), card.position.y], [1.0, card.out_drop_px])
	_to(m, at, 0.69)
	_eq(errs, "0.69: no bubbles", [_bubbles(m), _running(m)], [0, true])
	_to(m, at, 0.71)
	_eq(errs, "0.71: bubbles and Advance with focus", [_bubbles(m), _running(m), _advance(m).has_focus()],
		[(m[3]["data"]["card_barks"] as Array).size(), false, true])
	_eq(errs, "the party does not move", [_token(m).call("display_position"), _spent(m)], [where, 3])
	_eq(errs, "no coin chip, no camera shake", [_chip(m, "CoinChip").visible, _still_camera(m)], [false, true])
	return _result(m, errs)


static func _t_coin_text_leaves_out_zero_parts() -> Dictionary:
	var errs: Array = []
	var ek := StageWhyText.text("ui", "answer_cost_ekwan")
	_eq(errs, "both", RealmShell.coin_text(25, 3), "−25  −3 %s" % ek)
	_eq(errs, "no Ekwan", RealmShell.coin_text(25, 0), "−25")
	_eq(errs, "no Ase", RealmShell.coin_text(0, 3), "−3 %s" % ek)
	_eq(errs, "none", RealmShell.coin_text(0, 0), StageWhyText.text("ui", "answer_cost_none"))
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs)) }


static func _t_bond_line_both_directions_and_none() -> Dictionary:
	var errs: Array = []
	for direction: String in ["closer", "apart", ""]:
		var m := _setup(BondChoiceBarUITests._rt_met(3), "abandon")
		var answer := _answer(m)
		if direction.is_empty():
			answer.erase("bond_change")
		else:
			answer["bond_change"] = { "a_id": "x", "b_id": "y", "a_name": "Ama", "b_name": "Kofi", "direction": direction }
		_show(m)
		var at := [0.0]
		_to(m, at, 0.69)
		_eq(errs, direction + ": not before the bubbles", _notice(m).visible, false)
		_to(m, at, 0.71)
		var want := "" if direction.is_empty() else StageWhyText.text("ui", "answer_bond_" + direction).replace("{a}", "Ama").replace("{b}", "Kofi")
		_eq(errs, direction + ": line", _notice_text(m) if _notice(m).visible else "", want)
		if not direction.is_empty() and (want.is_empty() or not want.contains("Ama")):
			errs.append(direction + ": the label map has no line")
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs)) }


## D-169: a notification, never Anansi's travel line; closer and apart have their own notice look; it takes no input.
static func _t_bond_notice_is_not_the_anansi_line_and_looks_by_direction() -> Dictionary:
	var errs: Array = []
	for case in [["closer", &"SanctumNoticePositive"], ["apart", &"SanctumNoticeNegative"], ["neither", &"SanctumNoticeNeutral"]]:
		var direction: String = case[0]
		var m := _setup(BondChoiceBarUITests._rt_met(3), "abandon")
		var notice := _notice(m)
		if direction == "neither":
			# No words exist for it, so the neutral look is checked on the component.
			notice.show_line("Ama", direction, true, {})
		else:
			_answer(m)["bond_change"] = { "a_id": "x", "b_id": "y", "a_name": "Ama", "b_name": "Kofi", "direction": direction }
			_show(m)
			var at := [0.0]
			_to(m, at, 0.71)
			var want := StageWhyText.text("ui", "answer_bond_" + direction).replace("{a}", "Ama").replace("{b}", "Kofi")
			_eq(errs, direction + ": the notice holds the line", _notice_text(m), want)
			_eq(errs, direction + ": Anansi never holds it", [_snippet(m).text == want, _snippet(m).visible], [false, false])
		_eq(errs, direction + ": look", notice.theme_type_variation, case[1])
		for node: Node in [notice] + notice.find_children("*", "Control", true, false):
			_eq(errs, str(node.name) + " takes no input or focus", [(node as Control).mouse_filter, (node as Control).focus_mode], [Control.MOUSE_FILTER_IGNORE, Control.FOCUS_NONE])
		var label := notice.get_node("%NoticeLabel") as Label
		var back := Color((notice.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, 1.0)
		var ink := label.get_theme_color("font_color")
		if label.accessibility_live != 1 or ResolveBondUITests._contrast(back.lerp(Color(ink, 1.0), ink.a), back) < 4.5:
			errs.append(direction + ": the notice is spoken politely and readable")
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs)) }


static func _t_bond_notice_is_clear_of_the_path_hud_three_sizes() -> Dictionary:
	var errs: Array = []
	for size: Vector2 in SIZES:
		var m := _setup(_rt_walk(4), "rescue", size)
		_answer(m)["bond_change"] = { "a_id": "x", "b_id": "y", "a_name": "Adutwumwaa Acheampong", "b_name": "Kwabena Ofori-Atta", "direction": "closer" }
		_show(m)
		var at := [0.0]
		_to(m, at, 0.71)
		# No frame runs here, so the wrapped label and the panel are measured again by hand.
		ResolveBondUITests._settle(m[0])
		# A running game does this on the deferred minimum_size_changed.
		_notice(m).size.y = 0.0
		var screen := m[2] as StageExploreScreen
		var rect := _notice(m).get_global_rect()
		# The HUD sizes itself late: the notice follows it, with no new snapshot or layout.
		var hud := screen.get_node("HudStrip") as Control
		hud.offset_bottom += 20.0
		if not is_equal_approx(_notice(m).get_global_rect().position.y, rect.position.y + 20.0):
			errs.append("%s: the notice did not follow the HUD, %s" % [str(size), str(_notice(m).get_global_rect())])
		hud.offset_bottom -= 20.0
		var label := _notice(m).get_node("%NoticeLabel") as Label
		var tag := "%s: notice %s" % [str(size), str(rect)]
		if not Rect2(Vector2.ZERO, size).encloses(rect) or absf(rect.get_center().x - size.x * 0.5) > 1.0 \
				or label.get_theme_font_size("font_size") < 14 or label.get_visible_line_count() < label.get_line_count():
			errs.append(tag + " is off centre, outside, small or cut")
		for path: String in ["HudStrip", "%PackHudButton", "%DirectiveBadge", "%TravelSnippetLabel", "BottomHudRegion"]:
			var other := (screen.get_node(path) as Control).get_global_rect()
			if rect.intersects(other):
				errs.append("%s on %s %s" % [tag, path, str(other)])
		# The party and its stop mark are framed at the middle of the screen.
		if rect.end.y > size.y * 0.3:
			errs.append(tag + " reaches the party")
		for key: String in (_barks(m).get("_card_popups") as Dictionary).keys():
			if rect.intersects(_barks(m).card_bark_rect(key)):
				errs.append(tag + " on a card bark")
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs.slice(0, 6))) }


static func _t_plays_once_and_a_refresh_ends_it() -> Dictionary:
	var errs: Array = []
	var m := _setup(_rt_walk(3), "rescue")
	var answer := _answer(m)
	var id := str(answer["echo_id"])
	_show(m)
	var at := [0.0]
	_to(m, at, 0.4)
	_show(m)
	_eq(errs, "refresh mid-moment: end state", [_running(m), _shown_hp(_card(m, id)), _bubbles(m), _chip(m, "CoinChip").visible],
		[false, _hp_text(m, id), (m[3]["data"]["card_barks"] as Array).size(), false])
	_eq(errs, "refresh: on the cell, steps kept, Rest here", [(_token(m).call("display_position") as Vector2).is_equal_approx(_cell_pos(m, answer["step"]["to"])),
		_spent(m), _advance(m).text, BondChoiceBarUITests._bar(m[2]).visible], [true, 2, StageWhyText.text("ui", "advance_rest_here"), false])
	_show(m)
	_eq(errs, "a third time: still not replayed", [_running(m), _spent(m)], [false, 2])
	var plain: Dictionary = (m[3] as Dictionary).duplicate(true)
	(plain["data"] as Dictionary).erase("bond_answer")
	_show(m, plain)
	_show(m)
	_eq(errs, "a snapshot without the answer clears the played state", _running(m), true)
	return _result(m, errs)


static func _t_early_press_ends_it_and_sends_nothing() -> Dictionary:
	var errs: Array = []
	for by_key: bool in [false, true]:
		var m := _setup(_rt_walk(3), "rescue")
		var screen := m[2] as StageExploreScreen
		var started: Array = []
		screen.advance_started.connect(func() -> void: started.append(1))
		var id := str(_answer(m)["echo_id"])
		_show(m)
		if by_key:
			var key := InputEventAction.new()
			key.action = "ui_accept"
			key.pressed = true
			screen._input(key)
		else:
			_advance(m).button_down.emit()
			_advance(m).pressed.emit()
		var how := "key" if by_key else "press"
		_eq(errs, how + ": ended, nothing sent", [_running(m), bool(screen.get("_advance_pending")), started.size()], [false, false, 0])
		_eq(errs, how + ": end state", [_shown_hp(_card(m, id)), _bubbles(m), _chip(m, "CoinChip").visible, _advance(m).has_focus()],
			[_hp_text(m, id), (m[3]["data"]["card_barks"] as Array).size(), false, true])
		_advance(m).button_down.emit()
		_advance(m).pressed.emit()
		_eq(errs, how + ": the next press sends one", [bool(screen.get("_advance_pending")), started.size()], [true, 1])
		_advance(m).pressed.emit()
		_eq(errs, how + ": never two", started.size(), 1)
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs)) }


## The screen consumes that Enter, so the shell never sees it: the screen must report it.
static func _t_skip_by_enter_after_a_click_shows_the_focus() -> Dictionary:
	var errs: Array = []
	var m := _setup(_rt_walk(3), "rescue")
	var vp := m[0] as Viewport
	CardBarkUITests._click(vp, Vector2(20, 120))
	_show(m)
	_eq(errs, "fixture: the moment runs", _running(m), true)
	EchoPopoverUITests._send(vp, KEY_ENTER)
	_eq(errs, "skipped by Enter: Advance shows its focus", [_running(m), _advance(m).has_focus(true)], [false, true])
	return _result(m, errs)


## A hide ends the moment and drops the popup that waits for the ready beat. The show alone opens nothing (AppRoot shows the
## shell before it sends the snapshot): only a later snapshot that still holds the popup opens it.
static func _t_a_hidden_moment_opens_no_popup() -> Dictionary:
	var errs: Array = []
	for how: String in ["shell", "screen"]:
		for still_pending: bool in [true, false]:
			var m := _setup(_rt_walk(3), "rescue")
			var screen := m[2] as StageExploreScreen
			var plain: Dictionary = (m[3] as Dictionary).duplicate(true)
			(m[3]["data"] as Dictionary)["situation_pending"] = { "situation_id": "held", "revealed": false, "type": "hidden" }
			(m[3]["actions"] as Dictionary)["cta.engage_situation"] = { "type": "stage.engage_situation" }
			var opened: Array = []
			screen.modal_requested.connect(func(id: StringName, _payload: Dictionary) -> void: opened.append(id))
			_show(m)
			_to(m, [0.0], 0.4)
			var hidden: CanvasItem = screen if how == "screen" else m[1] as CanvasItem
			var tag := "%s hide, popup still pending %s: " % [how, str(still_pending)]
			hidden.visible = false
			_eq(errs, tag + "the moment ends and nothing opens", [_running(m), opened.size()], [false, 0])
			hidden.visible = true
			_eq(errs, tag + "the show alone opens nothing", opened.size(), 0)
			_show(m, {} if still_pending else plain)
			_eq(errs, tag + "the moment does not play again", _running(m), false)
			_eq(errs, tag + "the next snapshot decides", opened, [&"realm.engagement"] if still_pending else [])
			hidden.visible = false
			hidden.visible = true
			_eq(errs, tag + "never a second time", opened.size(), 1 if still_pending else 0)
			m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs)) }


static func _t_reduced_motion_is_still() -> Dictionary:
	var errs: Array = []
	StopMarkMotion.reduced = true
	var m := _setup(_rt_walk(3), "rescue")
	var answer := _answer(m)
	var id := str(answer["echo_id"])
	_show(m)
	var coin := _chip(m, "CoinChip")
	var at_pos := coin.position
	_eq(errs, "no wait: ready at once", [_running(m), _advance(m).text], [false, StageWhyText.text("ui", "advance_rest_here")])
	_eq(errs, "on the cell, end health, bubbles", [(_token(m).call("display_position") as Vector2).is_equal_approx(_cell_pos(m, answer["step"]["to"])),
		_shown_hp(_card(m, id)), _bubbles(m)], [true, _hp_text(m, id), (m[3]["data"]["card_barks"] as Array).size()])
	_eq(errs, "still chip, no number", [coin.visible, coin.modulate.a, coin.get("_tween") == null,
		((m[1] as RealmShell).get_node("%FeedbackLayer").get_child(0) as Control).visible], [true, 1.0, true, false])
	_eq(errs, "still line", [_notice(m).visible, _notice(m).modulate.a], [true, 1.0])
	_show(m)
	_eq(errs, "a refresh keeps the chip and the line", [coin.visible, coin.position, _notice(m).visible], [true, at_pos, true])
	_advance(m).pressed.emit()
	_eq(errs, "the next Advance clears them", [coin.visible, _notice(m).visible], [false, false])
	m[0].free()
	m = _setup(_rt_turn(), "abandon")
	var turned: Dictionary = _answer(m)["turned_back"]
	_show(m)
	var at := [0.0]
	_eq(errs, "turn-back line first, tag still", [_bubbles(m), _line(m, str(turned["echo_id"])), _chip(m, "FearChip").visible, _running(m),
		_chip(m, "CoinChip").visible], [1, str(turned["line"]), true, true, false])
	_to(m, at, 0.69)
	_eq(errs, "0.69: still the line", _running(m), true)
	_to(m, at, 0.71)
	_eq(errs, "0.71: settled and ready", [_running(m), _chip(m, "CoinChip").visible, _chip(m, "FearChip").visible], [false, true, true])
	StopMarkMotion.reduced = false
	return _result(m, errs)


static func _t_resize_hide_and_free_end_it() -> Dictionary:
	var errs: Array = []
	for how: String in ["resize", "hide", "free"]:
		var m := _setup(_rt_walk(3), "rescue")
		var shell := m[1] as RealmShell
		var id := str(_answer(m)["echo_id"])
		_show(m)
		var at := [0.0]
		_to(m, at, 0.7)
		var coin := _chip(m, "CoinChip")
		var moment: RefCounted = (m[2] as StageExploreScreen).get("_moment")
		var tween := moment.get("_tween") as Tween
		if how == "resize":
			shell.set_layout({ "profile": &"standard", "logical_size": Vector2(1920, 1080), "safe_insets": Vector4.ZERO })
		elif how == "hide":
			shell.visible = false
		else:
			var screen := m[2] as Node
			screen.get_parent().remove_child(screen)
			screen.free()
		_eq(errs, how + ": no running moment", [moment.call("running"), tween.is_valid() and tween.is_running()], [false, false])
		_eq(errs, how + ": no stuck chip", [coin.visible, coin.get("_tween") == null or not (coin.get("_tween") as Tween).is_valid()], [false, true])
		_eq(errs, how + ": end health", [_shown_hp(_card(m, id)), _bubbles(m)], [_hp_text(m, id), (m[3]["data"]["card_barks"] as Array).size()])
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs)) }


static func _t_no_overlap_at_three_sizes() -> Dictionary:
	var errs: Array = []
	for size: Vector2 in SIZES:
		var m := _setup(_rt_walk(4), "rescue", size)
		var id := str(_answer(m)["echo_id"])
		_show(m)
		var at := [0.0]
		_to(m, at, 0.61)
		_eq(errs, "fixture: the rescued Echo has the first card", _card(m, id).get_index(), 0)
		var coin := _chip(m, "CoinChip")
		ResolveBondUITests._settle(_notice(m).get_parent())
		# A running game does this on the deferred minimum_size_changed.
		_notice(m).size.y = 0.0
		var line := _notice(m).get_global_rect()
		var view := Rect2(Vector2.ZERO, size)
		var bubbles: Array = []
		for key: String in (_barks(m).get("_card_popups") as Dictionary).keys():
			bubbles.append(_barks(m).card_bark_rect(key))
		for i in 8:
			if (coin.get("_tween") as Tween).is_valid():
				(coin.get("_tween") as Tween).custom_step(0.1)
			var c := coin.get_global_rect()
			if not view.encloses(c):
				errs.append("%s: coin %s outside the screen" % [str(size), str(c)])
			for b: Rect2 in bubbles:
				if c.intersects(b):
					errs.append("%s: coin %s on a bubble %s" % [str(size), str(c), str(b)])
				if line.intersects(b):
					errs.append("%s: the bond line on a bubble" % str(size))
			if line.intersects(c):
				errs.append("%s: the bond line on the coin" % str(size))
		m[0].free()
		m = _setup(_rt_turn(), "abandon", size)
		var turned := str(_answer(m)["turned_back"]["echo_id"])
		_show(m)
		at = [0.0]
		_to(m, at, 0.31)
		var fear := _chip(m, "FearChip")
		if fear.get_global_rect().intersects(_barks(m).card_bark_rect(turned)) or not Rect2(Vector2.ZERO, size).encloses(fear.get_global_rect()):
			errs.append("%s: Fear tag %s on its bubble or outside" % [str(size), str(fear.get_global_rect())])
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(PackedStringArray(errs.slice(0, 6))) }
