extends RefCounted
class_name ResolveBondUITests

## V2-BOND-004 D3b-2 (D-110, D-111, D-112): the Out pill on Resolve Echo rows and the forced-leave card.
## Cards come from the real core producers where a runtime is cheap (the forced leave, the fight card with one
## benched Echo, friend and rival pairs), and from small hand-built cards for the "no out key" cases.
## Wording under test comes from CarriedHomePresentation and StageWhyText, never typed here.

const ResolveScene := preload("res://ui/screens/venture/ResolveScreen.tscn")
const CarriedHomePresentation := preload("res://ui/components/CarriedHomePresentation.gd")
const EmotionPresentation := preload("res://ui/components/EmotionPresentation.gd")
const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("resolve_bond_ui/forced_leave_shows_both_out_pills_both_lines_no_defeat", Callable(ResolveBondUITests, "_t_forced_leave"))
	runner.register_test("resolve_bond_ui/forced_leave_without_thread_mark_shows_only_the_first_line", Callable(ResolveBondUITests, "_t_unmarked"))
	runner.register_test("resolve_bond_ui/fight_card_shows_the_benched_echo_as_an_out_row_not_a_survivor", Callable(ResolveBondUITests, "_t_fight_card"))
	runner.register_test("resolve_bond_ui/no_out_key_means_no_pill_and_the_scout_card_is_unchanged", Callable(ResolveBondUITests, "_t_no_out"))
	runner.register_test("resolve_bond_ui/pill_text_and_row_gap_follow_the_logical_height", Callable(ResolveBondUITests, "_t_sizes"))
	runner.register_test("resolve_bond_ui/fight_card_out_row_has_a_token_aligned_with_the_fighter_rows", Callable(ResolveBondUITests, "_t_token"))
	runner.register_test("resolve_bond_ui/the_out_line_names_out_for_the_screen_reader", Callable(ResolveBondUITests, "_t_accessible"))
	runner.register_test("resolve_bond_ui/bond_rows_follow_the_snapshot_words_and_pair_line", Callable(ResolveBondUITests, "_t_bond_rows"))
	runner.register_test("resolve_bond_ui/bond_rows_colour_by_bond_type_friend_rival_and_neutral", Callable(ResolveBondUITests, "_t_bond_colours"))
	runner.register_test("resolve_bond_ui/the_more_line_shows_only_when_more_and_no_key_means_no_section", Callable(ResolveBondUITests, "_t_bond_more_and_absent"))
	runner.register_test("resolve_bond_ui/bond_row_height_reason_text_and_gap_follow_the_logical_height", Callable(ResolveBondUITests, "_t_bond_sizes"))
	runner.register_test("resolve_bond_ui/the_crossing_pulse_plays_once_for_a_crossed_row_only", Callable(ResolveBondUITests, "_t_bond_pulse"))
	runner.register_test("resolve_bond_ui/reduced_motion_shows_an_ink_ring_and_no_tween", Callable(ResolveBondUITests, "_t_bond_reduced"))
	runner.register_test("resolve_bond_ui/bond_row_accessible_name_reads_pair_from_to_and_reason", Callable(ResolveBondUITests, "_t_bond_a11y"))
	runner.register_test("resolve_bond_ui/status_and_bond_colours_hold_wcag_contrast", Callable(ResolveBondUITests, "_t_text_contrast"))
	runner.register_test("resolve_bond_ui/echo_row_has_no_status_colour", Callable(ResolveBondUITests, "_t_row_ink"))
	runner.register_test("resolve_bond_ui/card_body_takes_focus_and_scrolls_by_keyboard_only_when_there_is_more", Callable(ResolveBondUITests, "_t_keyboard_scroll"))
	runner.register_test("resolve_bond_ui/scout_return_cards_end_above_the_party_bar", Callable(ResolveBondUITests, "_t_above_bar"))
	runner.register_test("resolve_bond_ui/arrows_on_a_focused_child_do_not_scroll_the_body", Callable(ResolveBondUITests, "_t_keys_from_child"))
	runner.register_test("resolve_bond_ui/a_finger_drag_on_card_content_reaches_the_scroll_area", Callable(ResolveBondUITests, "_t_drag_through"))


static func _mount(size: Vector2 = Vector2(1280, 720)) -> Array:
	var m := ResolvePayoutUITests._mount()
	(m[0] as SubViewport).size = Vector2i(size)
	(m[1] as ResolveScreen).set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })
	return m


static func _card(data: Dictionary) -> Dictionary:
	return { "type": "flow.resolve", "meta": { "t": 7 }, "data": data, "actions": { "cta.continue": { "type": "flow.go_state", "slot": "cta.continue", "label": "To Sanctum" } } }


static func _lines(screen: Node) -> Array:
	return screen.get_node("%EmotionList").get_children().filter(func(n: Node) -> bool: return n is ActorStatusLine and not n.is_queued_for_deletion())


static func _out_lines(screen: Node) -> Array:
	return _lines(screen).filter(func(l: ActorStatusLine) -> bool: return l.is_out())


static func _all_text(node: Node, into: Array) -> void:
	if node is Label and (node as CanvasItem).is_visible_in_tree():
		into.append((node as Label).text)
	for child in node.get_children():
		_all_text(child, into)


## The real forced-leave card of a two-Echo party with a friend pair, both benched.
static func _forced_leave_data() -> Dictionary:
	var rt := StageBondInterruptTests._rt_second_stop(2, 1)
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	return (rt.flow_ctx.last_snapshot["data"] as Dictionary).duplicate(true)


static func _fail(m: Array, error: String) -> Dictionary:
	return ResolvePayoutUITests._fail(m, error)


static func _t_forced_leave() -> Dictionary:
	var data := _forced_leave_data()
	if str(data.get("run_type", "")) != "all_benched" or data.get("thread_marked", false) != true:
		return { "ok": false, "error": "fixture: not a marked forced-leave card" }
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(data))
	var errs: Array = []
	StageBondInterruptTests._eq(errs, "banner", (screen.get_node("%BannerLabel") as Label).text, CarriedHomePresentation.RETREAT_TITLE)
	StageBondInterruptTests._eq(errs, "two Echo lines", _lines(screen).size(), 2)
	StageBondInterruptTests._eq(errs, "both out", _out_lines(screen).size(), 2)
	for line: ActorStatusLine in _out_lines(screen):
		StageBondInterruptTests._eq(errs, "pill word", (line.get_node("%OutPillLabel") as Label).text, StageWhyText.text("ui", "pill_out"))
	StageBondInterruptTests._eq(errs, "first line", [(screen.get_node("%ChangeLine") as Label).visible, (screen.get_node("%ChangeLine") as Label).text],
		[true, CarriedHomePresentation.ALL_BENCHED_LINE])
	StageBondInterruptTests._eq(errs, "thread line", [(screen.get_node("%MarkedRow") as Control).visible, (screen.get_node("%MarkedLine") as Label).text],
		[true, CarriedHomePresentation.THREAD_MARKED_LINE])
	var texts: Array = []
	_all_text(screen, texts)
	for t: String in texts:
		if t.to_upper().contains("DEFEAT") or t.to_lower().contains("home") or t.to_lower().contains("stage"):
			errs.append("forbidden word in visible text: %s" % t)
	var m_free := m[0] as Node
	m_free.free()
	return StageBondInterruptTests._res(errs)


static func _t_unmarked() -> Dictionary:
	var data := _forced_leave_data()
	data["thread_marked"] = false
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(data))
	var errs: Array = []
	StageBondInterruptTests._eq(errs, "first line shows", (screen.get_node("%ChangeLine") as Label).text, CarriedHomePresentation.ALL_BENCHED_LINE)
	StageBondInterruptTests._eq(errs, "thread line hidden", (screen.get_node("%MarkedRow") as Control).visible, false)
	StageBondInterruptTests._eq(errs, "both out", _out_lines(screen).size(), 2)
	data.erase("thread_marked")
	screen.set_snapshot(_card(data))
	StageBondInterruptTests._eq(errs, "key absent: thread line hidden", (screen.get_node("%MarkedRow") as Control).visible, false)
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


## Three Echoes, one benched; friend and rival pairs sit in the party. The Out row is the appended row (no faction, no hp).
static func _t_fight_card() -> Dictionary:
	var rt := StageBondInterruptTests._rt_out_mixed()
	var ectx := StageBondInterruptTests._setup_fight(rt)
	ectx.combat_result = { "victory": true }
	var data: Dictionary = FlowEncounterState.build_final_snapshot(rt.flow_ctx, 6)["data"]
	var benched_id := StageBondInterruptTests._id(rt, 0)
	var benched_name := ""
	for a: Dictionary in data["actors"]:
		if str(a["id"]) == benched_id:
			benched_name = str(a["name"])
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(data))
	var errs: Array = []
	var outs := _out_lines(screen)
	StageBondInterruptTests._eq(errs, "one Out row", outs.size(), 1)
	if outs.size() == 1:
		StageBondInterruptTests._eq(errs, "her name", ((outs[0] as ActorStatusLine).get_node("%NameLabel") as Label).text.begins_with(benched_name), true)
	StageBondInterruptTests._eq(errs, "survivor value is core's number, not edited", (screen.get_node("%EchoesAliveValue") as Label).text, str(int(data["echoes_survived"])))
	var token_rows := screen.get_node("%EmotionList").get_children().filter(func(n: Node) -> bool: return n.has_node("TokenCircle") and not n.is_queued_for_deletion())
	StageBondInterruptTests._eq(errs, "emotion rows only for fighters", token_rows.size(), (data["emotion_summary"] as Array).size())
	StageBondInterruptTests._eq(errs, "banner is the fight banner", (screen.get_node("%BannerLabel") as Label).text, "VICTORY")
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_no_out() -> Dictionary:
	var actors := [
		{ "id": "a", "name": "Ama", "calling_origin": "x", "emotional_status": "grounded" },
		{ "id": "b", "name": "Kofi", "calling_origin": "x", "emotional_status": "uncertain" },
	]
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card({ "run_type": "scout_return", "intel_count": 1, "ase_awarded": 0, "ledger_seen": true, "reward_breakdown": [], "actors": actors }))
	var errs: Array = []
	StageBondInterruptTests._eq(errs, "banner", (screen.get_node("%BannerLabel") as Label).text, "Scout Return")
	StageBondInterruptTests._eq(errs, "reason", (screen.get_node("%ReasonLabel") as Label).text, "1 situation revealed")
	StageBondInterruptTests._eq(errs, "two lines, no pill", [_lines(screen).size(), _out_lines(screen).size()], [2, 0])
	var names: Array = _lines(screen).map(func(l: ActorStatusLine) -> String: return (l.get_node("%NameLabel") as Label).text)
	StageBondInterruptTests._eq(errs, "line text as before", names, ["Ama — [%s]" % EmotionPresentation.display_name("grounded"), "Kofi — [%s]" % EmotionPresentation.display_name("uncertain")])
	StageBondInterruptTests._eq(errs, "no story lines", [(screen.get_node("%StoryLines") as Control).visible, (screen.get_node("%MarkedRow") as Control).visible], [false, false])
	StageBondInterruptTests._eq(errs, "row gap untouched", (screen.get_node("%EmotionList") as Control).has_theme_constant_override("separation"), false)
	screen.set_snapshot(_card({ "run_type": "scout_return", "intel_count": 1, "ase_awarded": 0, "ledger_seen": true, "reward_breakdown": [], "actors": [] }))
	StageBondInterruptTests._eq(errs, "empty actors, no lines", _lines(screen).size(), 0)
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_sizes() -> Dictionary:
	var want_gap := [6, 8, 10]
	var errs: Array = []
	var data := { "run_type": "all_benched", "intel_count": 0, "ase_awarded": 0, "ledger_seen": true, "reward_breakdown": [], "thread_marked": true,
		"actors": [{ "id": "a", "name": "Ama", "calling_origin": "x", "emotional_status": "grounded", "out": true }] }
	for i in SIZES.size():
		var sz := SIZES[i]
		var logical := Vector2(sz.x, 864.0) if sz.y == 1080.0 else sz
		var m := _mount(logical)
		var screen: ResolveScreen = m[1]
		screen.set_snapshot(_card(data))
		var pill := (_out_lines(screen)[0] as ActorStatusLine).get_node("%OutPillLabel") as Label
		StageBondInterruptTests._eq(errs, "pill text px at %s" % str(logical), pill.get_theme_font_size("font_size"), 14)
		StageBondInterruptTests._eq(errs, "row gap at %s" % str(logical), (screen.get_node("%EmotionList") as VBoxContainer).get_theme_constant("separation"), want_gap[i])
		screen.set_layout({ "profile": &"standard", "logical_size": Vector2(960, 540), "safe_insets": Vector4.ZERO })
		StageBondInterruptTests._eq(errs, "resize re-applies the gap", (screen.get_node("%EmotionList") as VBoxContainer).get_theme_constant("separation"), 6)
		(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_accessible() -> Dictionary:
	var data := { "run_type": "all_benched", "intel_count": 0, "ase_awarded": 0, "ledger_seen": true, "reward_breakdown": [], "thread_marked": false,
		"actors": [
			{ "id": "a", "name": "Ama", "calling_origin": "x", "emotional_status": "grounded", "out": true },
			{ "id": "b", "name": "Kofi", "calling_origin": "x", "emotional_status": "uncertain" }] }
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(data))
	var errs: Array = []
	var lines := _lines(screen)
	StageBondInterruptTests._eq(errs, "benched line says Out", (lines[0] as ActorStatusLine).accessibility_name.contains(StageWhyText.text("ui", "pill_out")), true)
	StageBondInterruptTests._eq(errs, "other line does not", (lines[1] as ActorStatusLine).accessibility_name.contains(StageWhyText.text("ui", "pill_out")), false)
	StageBondInterruptTests._eq(errs, "pill holds a word, not colour alone", ((lines[0] as ActorStatusLine).get_node("%OutPillLabel") as Label).text.is_empty(), false)
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


## Rows are sorted by hand: the viewport does not update, so layout would not run in a synchronous test.
static func _sort(node: Node) -> void:
	for child in node.get_children():
		_sort(child)
	if node is Container:
		(node as Container).notification(Container.NOTIFICATION_SORT_CHILDREN)


static func _t_token() -> Dictionary:
	var fighters: Array = []
	for n in ["Ama", "Kofi"]:
		fighters.append({ "id": n, "name": n, "faction": "echo", "hp": 5, "max_hp": 10, "calling_origin": "x", "emotional_status": "grounded" })
	var data := { "victory": true, "reason": "x", "rank": "B", "ase_awarded": 0, "reward_breakdown": [], "ledger_seen": true, "round_ended": 3,
		"emotion_summary": [
			{ "echo_id": "Ama", "name": "Ama", "pre_emotional_status": "grounded", "post_emotional_status": "grounded", "direction": "steady" },
			{ "echo_id": "Kofi", "name": "Kofi", "pre_emotional_status": "grounded", "post_emotional_status": "grounded", "direction": "steady" }],
		"actors": fighters + [{ "id": "k", "name": "Kweku", "calling_origin": "x", "emotional_status": "uncertain", "out": true }] }
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(data))
	_sort(screen.get_node("%EmotionList"))
	var errs: Array = []
	var outs := _out_lines(screen)
	StageBondInterruptTests._eq(errs, "one Out row", outs.size(), 1)
	if outs.size() == 1:
		var line := outs[0] as ActorStatusLine
		var token := line.get_node("%Token") as EchoToken
		StageBondInterruptTests._eq(errs, "token shown with the first letter", [line.has_token(), (token.get_node("TokenLabel") as Label).text], [true, "K"])
		StageBondInterruptTests._eq(errs, "token side 22", token.custom_minimum_size, Vector2(22, 22))
		var fighter_row := screen.get_node("%EmotionList").get_child(0) as Control
		var fighter_token := fighter_row.get_node("TokenCircle") as Control
		StageBondInterruptTests._eq(errs, "left edges match", [token.global_position.x, token.size.x], [fighter_token.global_position.x, fighter_token.size.x])
		StageBondInterruptTests._eq(errs, "text starts at the same x as the fighter name",
			(line.get_node("%NameLabel") as Control).global_position.x, (fighter_row.get_node("%EchoNameLabel") as Control).global_position.x)
		StageBondInterruptTests._eq(errs, "pill word still there", ((line.get_node("%OutPillLabel")) as Label).text, StageWhyText.text("ui", "pill_out"))
		StageBondInterruptTests._eq(errs, "accessible name still has Out", line.accessibility_name.contains(StageWhyText.text("ui", "pill_out")), true)
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


# ---- D3b-4: the Bonds section of the fight card (D-111, D-115) ----

## Four changed pairs, every word from BondService: a friend rising, a rival falling, a floor row, a cap row.
static func sample_changes() -> Array:
	var rows: Array = []
	var specs := [
		["Sena", "Efua", 1, 2, "friend", true, ""],
		["Kweku", "Yaw", -2, -3, "rival", true, ""],
		["Efua", "Yaw", -4, -4, "rival", false, "floor"],
		["Sena", "Kweku", 3, 3, "friend", false, "cap_up"],
	]
	for spec in specs:
		var row := { "a_id": "id_%s" % spec[0], "b_id": "id_%s" % spec[1], "a_name": spec[0], "b_name": spec[1],
			"tier_from": spec[2], "tier_to": spec[3], "tier_from_name": BondService.get_tier_name(spec[2]),
			"tier_to_name": BondService.get_tier_name(spec[3]), "bond_type": spec[4], "crossed": spec[5] }
		if spec[6] != "":
			row["reason"] = "floor" if spec[6] == "floor" else "cap"
			row["reason_text"] = BondService.REASON_WORDS[spec[6]]
		rows.append(row)
	return rows


static func _fight(changes: Variant, more: int = 0) -> Dictionary:
	var data := { "victory": true, "reason": "x", "rank": "B", "ase_awarded": 0, "reward_breakdown": [], "ledger_seen": true, "round_ended": 3,
		"emotion_summary": [{ "echo_id": "Ama", "name": "Ama", "pre_emotional_status": "grounded", "post_emotional_status": "grounded", "direction": "steady" }],
		"actors": [{ "id": "Ama", "name": "Ama", "faction": "echo", "hp": 5, "max_hp": 10, "calling_origin": "x", "emotional_status": "grounded" }] }
	if changes != null:
		data["bond_changes"] = changes
	if more > 0:
		data["bond_changes_more"] = more
	return data


static func _change_rows(screen: Node) -> Array:
	return screen.get_node("%BondChangesList").get_children().filter(func(n: Node) -> bool: return n is BondChangeRow and not n.is_queued_for_deletion())


static func _bar(row: BondChangeRow) -> Control:
	return row.bond_row().tier_bar()


static func _t_bond_rows() -> Dictionary:
	var changes := sample_changes()
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(_fight(changes, 1)))
	var errs: Array = []
	var rows := _change_rows(screen)
	StageBondInterruptTests._eq(errs, "four rows", rows.size(), 4)
	StageBondInterruptTests._eq(errs, "section and title", [(screen.get_node("%BondChangesSection") as Control).visible, (screen.get_node("%BondChangesTitle") as Label).text],
		[true, StageWhyText.text("ui", "resolve_bonds_title")])
	for i in mini(rows.size(), changes.size()):
		var row: BondChangeRow = rows[i]
		var src: Dictionary = changes[i]
		var br := row.bond_row()
		StageBondInterruptTests._eq(errs, "pair line %d" % i, br.name_text(), "%s and %s" % [src["a_name"], src["b_name"]])
		StageBondInterruptTests._eq(errs, "target word %d" % i, br.change_to_text(), src["tier_to_name"])
		var want_from: String = "%s \u2192" % src["tier_from_name"] if src["tier_from"] != src["tier_to"] else ""
		StageBondInterruptTests._eq(errs, "from word %d" % i, br.change_from_text(), want_from)
		StageBondInterruptTests._eq(errs, "bar shows no second word %d" % i, (_bar(row).get("tier_name_label") as Label).visible, false)
		StageBondInterruptTests._eq(errs, "reason %d" % i, row.reason_text(), str(src.get("reason_text", "")))
		StageBondInterruptTests._eq(errs, "bar holds the target tier %d" % i, (_bar(row).get("_pending_tier")), src["tier_to"])
	var texts: Array = []
	_all_text(screen.get_node("%BondChangesSection"), texts)
	for t: String in texts:
		if t.to_lower().contains("home") or t.to_lower().contains("stage"):
			errs.append("forbidden word in visible text: %s" % t)
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_bond_colours() -> Dictionary:
	var rows_in := sample_changes()
	var neutral: Dictionary = (rows_in[0] as Dictionary).duplicate()
	neutral["bond_type"] = "neutral"
	neutral["crossed"] = false
	rows_in.append(neutral)
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(_fight(rows_in)))
	var errs: Array = []
	var seen := {}
	var rows := _change_rows(screen)
	for i in mini(rows.size(), rows_in.size()):
		var type := str((rows_in[i] as Dictionary)["bond_type"])
		var br := (rows[i] as BondChangeRow).bond_row()
		var tag := (br.get_node("%BondNameTag") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
		StageBondInterruptTests._eq(errs, "tag colour %d (%s)" % [i, type], tag.bg_color, BondRow.tag_colour(type))
		StageBondInterruptTests._eq(errs, "word colour %d (%s)" % [i, type], (br.get_node("%ChangeToLabel") as Label).get_theme_color("font_color"), BondRow.word_colour(type))
		seen[type] = true
	StageBondInterruptTests._eq(errs, "three states covered", seen.keys().size(), 3)
	StageBondInterruptTests._eq(errs, "friend and rival differ", BondRow.tag_colour("friend") != BondRow.tag_colour("rival"), true)
	StageBondInterruptTests._eq(errs, "neutral differs from both", [BondRow.tag_colour("neutral") != BondRow.tag_colour("friend"), BondRow.tag_colour("neutral") != BondRow.tag_colour("rival")], [true, true])
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_bond_more_and_absent() -> Dictionary:
	var m := _mount()
	var screen: ResolveScreen = m[1]
	var more := screen.get_node("%BondChangesMoreLabel") as Label
	var section := screen.get_node("%BondChangesSection") as Control
	var errs: Array = []
	screen.set_snapshot(_card(_fight(sample_changes(), 1)))
	StageBondInterruptTests._eq(errs, "more line", [more.visible, more.text], [true, StageWhyText.text("ui", "bond_choice_close_more").replace("{n}", "1")])
	screen.set_snapshot(_card(_fight(sample_changes())))
	StageBondInterruptTests._eq(errs, "no key, no more line", [section.visible, more.visible], [true, false])
	screen.set_snapshot(_card(_fight(null)))
	StageBondInterruptTests._eq(errs, "key absent: no section, no rows", [section.visible, _change_rows(screen).size()], [false, 0])
	screen.set_snapshot(_card(_fight([])))
	StageBondInterruptTests._eq(errs, "empty list: no section", section.visible, false)
	screen.set_snapshot(_card(_fight(sample_changes(), 3)))
	StageBondInterruptTests._eq(errs, "more says three", more.text, StageWhyText.text("ui", "bond_choice_close_more").replace("{n}", "3"))
	screen.set_snapshot(_card(_fight(null)))
	StageBondInterruptTests._eq(errs, "stale section cleared on the next card", [section.visible, more.visible], [false, false])
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_bond_sizes() -> Dictionary:
	var want := { 540.0: [48.0, 14, 6], 720.0: [48.0, 14, 8], 864.0: [58.0, 16, 10] }
	var errs: Array = []
	for h in want.keys():
		var logical := Vector2(960, h) if h == 540.0 else Vector2(1280, h) if h == 720.0 else Vector2(1920, h)
		var m := _mount(logical)
		var screen: ResolveScreen = m[1]
		screen.set_snapshot(_card(_fight(sample_changes())))
		var rows := _change_rows(screen)
		StageBondInterruptTests._eq(errs, "rows at %s" % str(logical), rows.size(), 4)
		if rows.size() == 4:
			var br := (rows[2] as BondChangeRow).bond_row()
			StageBondInterruptTests._eq(errs, "row height at %s" % str(logical), br.custom_minimum_size.y, want[h][0])
			var reason := (rows[2] as BondChangeRow).get_node("%ReasonLabel") as Label
			StageBondInterruptTests._eq(errs, "reason px at %s" % str(logical), reason.get_theme_font_size("font_size"), want[h][1])
			StageBondInterruptTests._eq(errs, "row gap at %s" % str(logical), (screen.get_node("%BondChangesList") as VBoxContainer).get_theme_constant("separation"), want[h][2])
			StageBondInterruptTests._eq(errs, "reason wrap is authored, not zero", reason.custom_minimum_size.x > 0.0, true)
		(m[0] as Node).free()
	var m2 := _mount(Vector2(1920, 864))
	var s2: ResolveScreen = m2[1]
	s2.set_snapshot(_card(_fight(sample_changes())))
	s2.set_layout({ "profile": &"standard", "logical_size": Vector2(960, 540), "safe_insets": Vector4.ZERO })
	StageBondInterruptTests._eq(errs, "resize re-applies the gap", (s2.get_node("%BondChangesList") as VBoxContainer).get_theme_constant("separation"), 6)
	StageBondInterruptTests._eq(errs, "resize re-applies the row height", ((_change_rows(s2)[0] as BondChangeRow).bond_row()).custom_minimum_size.y, 48.0)
	(m2[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_bond_pulse() -> Dictionary:
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(_fight(sample_changes())))
	var errs: Array = []
	var rows := _change_rows(screen)
	var want_crossed := [true, true, false, false]
	for i in mini(rows.size(), 4):
		var bar := _bar(rows[i])
		StageBondInterruptTests._eq(errs, "pulses played, row %d" % i, bar.get("pulses_played"), 1 if want_crossed[i] else 0)
		StageBondInterruptTests._eq(errs, "pulsing now, row %d" % i, bar.call("is_pulsing"), want_crossed[i])
		StageBondInterruptTests._eq(errs, "no ring when motion is on, row %d" % i, bar.call("ring_shown"), false)
	var bar0 := _bar(rows[0])
	bar0.call("clear_crossing")
	StageBondInterruptTests._eq(errs, "tween gone after the pulse ends", bar0.call("is_pulsing"), false)
	var active := bar0.find_child("Cell_P2", true, false) as Control
	StageBondInterruptTests._eq(errs, "active step back to its resting scale", active.scale, Vector2(1.1, 1.1))
	StageBondInterruptTests._eq(errs, "glow outline gone", active.has_theme_constant_override("outline_size"), false)
	var seconds: Variant = (load("res://ui/components/BondTierBar.gd") as GDScript).get_script_constant_map().get("PULSE_SECONDS")
	StageBondInterruptTests._eq(errs, "pulse lasts 0.6 s", seconds, 0.6)
	# The same card drawn again (a re-render) shows the ring and does not pulse a second time (QA F6).
	screen.set_snapshot(_card(_fight(sample_changes())))
	var again := _change_rows(screen)
	for i in mini(again.size(), 4):
		var bar2 := _bar(again[i])
		StageBondInterruptTests._eq(errs, "re-render: no pulse, row %d" % i, [bar2.get("pulses_played"), bar2.call("is_pulsing")], [0, false])
		StageBondInterruptTests._eq(errs, "re-render: ring on the crossed rows only, row %d" % i, bar2.call("ring_shown"), want_crossed[i])
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)


static func _contrast(a: Color, b: Color) -> float:
	var hi := maxf(_lum(a), _lum(b))
	var lo := minf(_lum(a), _lum(b))
	return (hi + 0.05) / (lo + 0.05)


## D-158. The backgrounds are the worst cases measured on rendered cards.
static func _t_text_contrast() -> Dictionary:
	var theme: Theme = EmotionPresentation.LIVING_TREE_THEME
	var parchments := [Color("#DBD0BE"), Color("#DDCFBE"), Color("#D7CCBA")]
	var row := (load("res://ui/components/BondRow.tscn") as PackedScene).instantiate()
	var tag_ink: Color = (row.find_child("BondEchoNameLabel", true, false) as Label).get_theme_color("font_color")
	row.free()
	var errs: Array = []
	StageBondInterruptTests._eq(errs, "tag name is white", tag_ink, Color.WHITE)
	for bg: Color in parchments:
		for status: String in EmotionPresentation.STATUSES:
			var ink := theme.get_color(&"font_color", EmotionPresentation.text_theme(status))
			StageBondInterruptTests._eq(errs, "%s ink on #%s" % [status, bg.to_html(false)], _contrast(ink, bg) >= 4.5, true)
		for type in ["friend", "rival", "neutral"]:
			StageBondInterruptTests._eq(errs, "%s word on #%s" % [type, bg.to_html(false)], _contrast(BondRow.word_colour(type), bg) >= 4.5, true)
	for type in ["friend", "rival", "neutral"]:
		StageBondInterruptTests._eq(errs, "%s tag" % type, _contrast(tag_ink, BondRow.tag_colour(type)) >= 4.5, true)
	var cream := theme.get_color(&"font_color", &"RealmModalBody")
	for bg: Color in [Color("#142423"), Color("#1E2113")]:
		StageBondInterruptTests._eq(errs, "cream on #%s" % bg.to_html(false), _contrast(cream, bg) >= 4.5, true)
	return StageBondInterruptTests._res(errs)


static func _t_row_ink() -> Dictionary:
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(_fight(null)))
	screen.call("_add_actor_line", { "name": "Ama", "emotional_status": "radiant" })
	var lines := _lines(screen)
	var errs: Array = []
	StageBondInterruptTests._eq(errs, "one Echo row", lines.size(), 1)
	if lines.size() == 1:
		var label := (lines[0] as ActorStatusLine).get_node("%NameLabel") as Label
		StageBondInterruptTests._eq(errs, "word shown", label.text.contains(EmotionPresentation.display_name("radiant")), true)
		StageBondInterruptTests._eq(errs, "no status variation", label.theme_type_variation, &"")
		StageBondInterruptTests._eq(errs, "normal ink", label.get_theme_color("font_color"), EmotionPresentation.LIVING_TREE_THEME.get_color(&"font_color", &"Label"))
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_bond_reduced() -> Dictionary:
	var before := StopMarkMotion.reduced
	StopMarkMotion.reduced = true
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(_fight(sample_changes())))
	var errs: Array = []
	var rows := _change_rows(screen)
	var want_crossed := [true, true, false, false]
	for i in mini(rows.size(), 4):
		var bar := _bar(rows[i])
		StageBondInterruptTests._eq(errs, "ring, row %d" % i, bar.call("ring_shown"), want_crossed[i])
		StageBondInterruptTests._eq(errs, "no tween, row %d" % i, [bar.call("is_pulsing"), bar.get("pulses_played")], [false, 0])
	if rows.size() == 4:
		var bar := _bar(rows[0])
		var ring := (bar.find_child("Cell_P2", true, false) as Control).get_node("Ring") as Panel
		var style := ring.get_theme_stylebox("panel") as StyleBoxFlat
		var card := (screen.get_node("%ResultCard") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
		var parchment := card.bg_color if card != null else Color(0.95, 0.9, 0.82)
		StageBondInterruptTests._eq(errs, "ring is a visible border, not a fill", [style.draw_center, style.border_width_left >= 2], [false, true])
		StageBondInterruptTests._eq(errs, "ring ink holds 3:1 on parchment", _contrast(style.border_color, parchment) >= 3.0, true)
		StageBondInterruptTests._eq(errs, "ring is not the gold glow", style.border_color != Color(0.831, 0.686, 0.216, 1.0), true)
		StageBondInterruptTests._eq(errs, "the changed word is still shown", (rows[0] as BondChangeRow).bond_row().change_to_text(), BondService.get_tier_name(2))
	StopMarkMotion.reduced = before
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


static func _t_bond_a11y() -> Dictionary:
	var changes := sample_changes()
	var m := _mount()
	var screen: ResolveScreen = m[1]
	screen.set_snapshot(_card(_fight(changes)))
	var errs: Array = []
	var rows := _change_rows(screen)
	if rows.size() == 4:
		StageBondInterruptTests._eq(errs, "friend row", (rows[0] as BondChangeRow).accessibility_name, "Sena and Efua: %s to %s." % [BondService.get_tier_name(1), BondService.get_tier_name(2)])
		StageBondInterruptTests._eq(errs, "rival row", (rows[1] as BondChangeRow).accessibility_name, "Kweku and Yaw: %s to %s." % [BondService.get_tier_name(-2), BondService.get_tier_name(-3)])
		StageBondInterruptTests._eq(errs, "floor row ends with the reason", (rows[2] as BondChangeRow).accessibility_name,
			"Efua and Yaw: still %s. %s" % [BondService.get_tier_name(-4), BondService.REASON_WORDS["floor"]])
		StageBondInterruptTests._eq(errs, "cap row ends with the reason", (rows[3] as BondChangeRow).accessibility_name.ends_with(BondService.REASON_WORDS["cap_up"]), true)
	else:
		errs.append("fixture: expected four rows")
	(m[0] as Node).free()
	return StageBondInterruptTests._res(errs)


## D-162: the card body is reachable by keyboard when it has more below, and not otherwise.
static func _t_keyboard_scroll() -> Dictionary:
	var data := _forced_leave_data()
	var short_m := _mount()
	(short_m[1] as ResolveScreen).set_snapshot(_card(data))
	_settle(short_m[1])
	var short_scroll := (short_m[1] as Node).get_node("%ScrollContainer") as KeyboardScroll
	if short_scroll.can_scroll() or short_scroll.focus_mode != Control.FOCUS_NONE:
		return _fail(short_m, "a short card body takes no focus: max %s page %s" % [str(short_scroll.get_v_scroll_bar().max_value), str(short_scroll.get_v_scroll_bar().page)])
	short_m[0].free()
	var long := data.duplicate(true)
	var actors: Array = long["actors"]
	for i in range(30):
		var row: Dictionary = (actors[0] as Dictionary).duplicate()
		row["id"] = "extra%d" % i
		actors.append(row)
	var m := _mount()
	var screen := m[1] as ResolveScreen
	screen.set_snapshot(_card(long))
	screen.skip_motion()
	_settle(screen)
	var vp := m[0] as Viewport
	var scroll := screen.get_node("%ScrollContainer") as KeyboardScroll
	if not scroll.can_scroll() or scroll.focus_mode != Control.FOCUS_ALL:
		return _fail(m, "a long card body takes focus: max %s page %s" % [str(scroll.get_v_scroll_bar().max_value), str(scroll.get_v_scroll_bar().page)])
	(screen.get_node("%EarningsSummary") as Button).grab_focus()
	if scroll.draw_focus_border:
		return _fail(m, "focus on a child of the body draws no ring round the body")
	scroll.grab_focus()
	if not scroll.draw_focus_border or not (scroll.get_theme_stylebox("focus") is StyleBoxFlat):
		return _fail(m, "the focused body needs a visible ring")
	var moved: Array = []
	for code: Key in [KEY_DOWN, KEY_PAGEDOWN, KEY_UP, KEY_PAGEUP]:
		vp.push_input(EchoPopoverUITests._key(code, true))
		vp.push_input(EchoPopoverUITests._key(code, false))
		moved.append(scroll.scroll_vertical)
	if moved[0] <= 0 or moved[1] <= moved[0] or moved[2] >= moved[1] or moved[3] >= moved[2]:
		return _fail(m, "arrows and pages must scroll: %s" % str(moved))
	var next := scroll.find_next_valid_focus()
	if next == null or next == scroll:
		return _fail(m, "Tab must leave the body")
	m[0].free()
	return { "ok": true }


## Every scout return card (forced leave, normal, one Echo Out) ends above the party bar's cards, so they show. Real shell, real
## modal host. A Victory card keeps its rectangle (D-117). Mutations: keep `_above_bar` for the forced leave only (normal and
## partial overlap); set it for every card (the Victory rectangle moves) -> red.
static func _t_above_bar() -> Dictionary:
	var forced := _forced_leave_data()
	var third: Dictionary = (forced["actors"][0] as Dictionary).duplicate()
	third["id"] = "third"
	(forced["actors"] as Array).append(third)
	forced["thread_marked"] = true
	var normal: Dictionary = forced.duplicate(true)
	normal["run_type"] = "scout_return"
	for row: Dictionary in normal["actors"]:
		row.erase("out")
		row["faction"] = "echo"
	var partial: Dictionary = normal.duplicate(true)
	(partial["actors"][0] as Dictionary).erase("faction")
	partial["actors"][0]["out"] = true
	for case: Array in [["forced", forced], ["normal", normal], ["partial", partial]]:
		for size: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
			var where := "%s %s" % [case[0], str(size)]
			var m := StageStopUITests._mount(EchoPopoverUITests.RealmShellScene, size)
			var shell := m[1] as RealmShell
			var host := preload("res://ui/components/ModalHost.tscn").instantiate() as ModalHost
			(m[0] as Node).add_child(host)
			shell.modal_requested.connect(func(id: StringName, payload: Dictionary) -> void:
				host.present_modal_for_id(id, shell.modal_scene_for(id), payload))
			shell.set_layout(ResponsiveLayoutController.calculate_layout(Vector2(size)))
			shell.set_snapshot(_card(case[1]))
			_settle(m[0])
			var screen := host.get("_active_modal") as ResolveScreen
			if screen == null:
				return _fail(m, "%s: no Resolve card" % where)
			var card := (screen.get_node("%ResultCard") as Control).get_global_rect()
			var bar_cards := StageStopUITests._cards(shell)
			if bar_cards.size() != 3:
				return _fail(m, "%s: the bar must show 3 Echo cards, got %d" % [where, bar_cards.size()])
			for echo: Control in bar_cards:
				if card.end.y > echo.get_global_rect().position.y + 0.5:
					return _fail(m, "%s: card %s covers the Echo card %s" % [where, str(card), str(echo.get_global_rect())])
			var button := (screen.get_node("%SanctumButton") as Control).get_global_rect()
			if card.position.y < 0.0 or not card.grow(0.5).encloses(button):
				return _fail(m, "%s: card %s, button %s" % [where, str(card), str(button)])
			var scroll := screen.get_node("%ScrollContainer") as KeyboardScroll
			# The earnings list opens by itself only the first time a player ever sees one; every later card has it closed.
			if (screen.get_node("%ChevronLabel") as Label).text == "▴":
				(screen.get_node("%EarningsSummary") as Button).pressed.emit()
				_settle(m[0])
			if case[0] == "forced" and size.y == 720 and scroll.can_scroll():
				return _fail(m, "1280x720 shows three Echoes without a scroll: max %s page %s" % [str(scroll.get_v_scroll_bar().max_value), str(scroll.get_v_scroll_bar().page)])
			# A Victory card has the same rectangle with and without the bar's height.
			screen.set_snapshot(ResolvePayoutUITests._snap([]))
			_settle(m[0])
			card = (screen.get_node("%ResultCard") as Control).get_global_rect()
			screen.set_layout(shell.get("_layout"))
			_settle(m[0])
			var no_bar := (screen.get_node("%ResultCard") as Control).get_global_rect()
			if not card.is_equal_approx(no_bar) or absf(card.get_center().y - float(size.y) * 0.5) > 1.0:
				return _fail(m, "%s: the Victory card moved: %s, without the bar %s" % [where, str(card), str(no_bar)])
			m[0].free()
	return { "ok": true }


## A long forced-leave card, laid out so it scrolls.
static func _long_card() -> Array:
	var data := _forced_leave_data()
	for i in range(30):
		var row: Dictionary = (data["actors"][0] as Dictionary).duplicate()
		row["id"] = "extra%d" % i
		(data["actors"] as Array).append(row)
	var m := _mount()
	(m[1] as ResolveScreen).set_snapshot(_card(data))
	(m[1] as ResolveScreen).skip_motion()
	_settle(m[1])
	return m


static func _t_keys_from_child() -> Dictionary:
	var m := _long_card()
	var screen := m[1] as ResolveScreen
	var scroll := screen.get_node("%ScrollContainer") as KeyboardScroll
	(screen.get_node("%EarningsSummary") as Button).grab_focus()
	var before := scroll.scroll_vertical
	# The key as it bubbles up from the child. Sent straight to the area, so the engine's follow-focus cannot move it.
	scroll._gui_input(EchoPopoverUITests._key(KEY_DOWN, true))
	if not scroll.can_scroll() or scroll.scroll_vertical != before:
		return _fail(m, "a key from a focused child scrolled the card: %d to %d" % [before, scroll.scroll_vertical])
	m[0].free()
	return { "ok": true }


static func _t_drag_through() -> Dictionary:
	var m := _long_card()
	var blocked := EchoPopoverUITests._drag_blockers((m[1] as Node).get_node("%ScrollContainer"))
	if not blocked.is_empty():
		return _fail(m, "these stop a finger drag: %s" % str(blocked))
	m[0].free()
	return { "ok": true }


## No frame runs here, so a wrapped line keeps the height it had at width 1: measure it again at its real width.
static func _settle(root: Node) -> void:
	ThreadStringUITests._force_layout(root)
	for label: Label in root.find_children("*", "Label", true, false):
		label.update_minimum_size()
	# An anchored control outside a Container keeps the size it grew to until an offset changes.
	for control: Control in root.find_children("*", "Control", true, false):
		if not control.get_parent() is Container and not control.top_level:
			control.offset_bottom += 1.0
			control.offset_bottom -= 1.0
	ThreadStringUITests._force_layout(root)
