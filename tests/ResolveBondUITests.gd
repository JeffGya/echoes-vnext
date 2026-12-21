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
	StageBondInterruptTests._eq(errs, "banner", (screen.get_node("%BannerLabel") as Label).text, "Scout Return")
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
