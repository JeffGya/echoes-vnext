extends RefCounted
class_name EchoOutCardUITests

## V2-BOND-004 D0e-UI: the Out card (D-36, D-41, D-54, D-63, D-65, D-80) on the path bar and the fight bar. One shared
## component, EchoCardItem. Names are test strings only. The pill word comes from data/ui/stage_why_text.json.

const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const EmotionPresentation := preload("res://ui/components/EmotionPresentation.gd")
const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]
const DROPS := [4.0, 5.0, 7.0]


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("out_card_ui/bar_low_line_is_the_data_low_share", Callable(EchoOutCardUITests, "_t_low_line"))
	runner.register_test("out_card_ui/a_fallen_card_says_fell_and_a_low_card_says_so", Callable(EchoOutCardUITests, "_t_fell_and_low"))
	runner.register_test("out_card_ui/the_warning_line_names_every_low_echo", Callable(EchoOutCardUITests, "_t_warning_line"))
	runner.register_test("out_card_ui/a_fall_and_a_rise_end_on_the_real_value", Callable(EchoOutCardUITests, "_t_health_motion"))
	runner.register_test("out_card_ui/path_out_card_look_and_size_three_sizes", Callable(EchoOutCardUITests, "_t_path_look"))
	runner.register_test("out_card_ui/path_out_card_tags_hidden_pill_word_no_hue_only_cue", Callable(EchoOutCardUITests, "_t_tags_and_cue"))
	runner.register_test("out_card_ui/path_out_card_tap_and_enter_open_the_popover", Callable(EchoOutCardUITests, "_t_popover"))
	runner.register_test("out_card_ui/pill_word_comes_from_the_label_map", Callable(EchoOutCardUITests, "_t_word"))
	runner.register_test("out_card_ui/card_back_to_normal_when_no_longer_benched", Callable(EchoOutCardUITests, "_t_back"))
	runner.register_test("out_card_ui/fight_bar_out_card_sits_in_its_own_seat", Callable(EchoOutCardUITests, "_t_fight_seats"))
	runner.register_test("out_card_ui/resolve_card_out_rows_draw_out_cards_in_the_bar", Callable(EchoOutCardUITests, "_t_resolve_out_rows"))
	runner.register_test("out_card_ui/fight_bar_unchanged_without_a_benched_list", Callable(EchoOutCardUITests, "_t_fight_unchanged"))
	runner.register_test("out_card_ui/fight_out_card_has_no_token_no_turn_row", Callable(EchoOutCardUITests, "_t_no_token"))
	runner.register_test("out_card_ui/fight_out_card_focus_and_tap_like_other_cards", Callable(EchoOutCardUITests, "_t_fight_focus"))
	runner.register_test("out_card_ui/after_a_real_abandon_the_dispatched_snapshot_draws_the_out_card", Callable(EchoOutCardUITests, "_t_abandon_refresh"))
	runner.register_test("out_card_ui/sizes_are_shares_with_floor_and_cap", Callable(EchoOutCardUITests, "_t_shares"))
	runner.register_test("out_card_ui/status_word_is_cream_on_ally_and_spirit_cards_and_ink_on_a_party_card", Callable(EchoOutCardUITests, "_t_status_ink"))
	runner.register_test("out_card_ui/name_and_health_text_are_readable_on_ally_spirit_and_party_cards", Callable(EchoOutCardUITests, "_t_dark_name_hp"))
	runner.register_test("out_card_ui/status_change_on_an_ally_card_stays_cream", Callable(EchoOutCardUITests, "_t_dark_change"))
	runner.register_test("out_card_ui/party_screen_status_word_uses_the_ink", Callable(EchoOutCardUITests, "_t_party_screen_ink"))
	runner.register_test("out_card_ui/out_card_health_text_is_readable_and_the_bar_stays_dim", Callable(EchoOutCardUITests, "_t_out_hp_contrast"))
	runner.register_test("out_card_ui/fight_and_forced_leave_out_cards_show_status_word_and_health_three_sizes", Callable(EchoOutCardUITests, "_t_out_word_and_hp"))
	runner.register_test("out_card_ui/every_health_bar_has_its_own_fill_material", Callable(EchoOutCardUITests, "_t_own_material"))
	runner.register_test("out_card_ui/exactly_35_percent_health_is_not_red", Callable(EchoOutCardUITests, "_t_exactly_35"))
	runner.register_test("out_card_ui/an_interrupted_health_motion_ends_on_the_real_health", Callable(EchoOutCardUITests, "_t_interrupted"))
	runner.register_test("out_card_ui/the_fight_bar_says_fell_for_a_fall_and_out_for_a_leave", Callable(EchoOutCardUITests, "_t_fight_fell_or_out"))
	runner.register_test("out_card_ui/the_token_bar_turns_red_below_the_low_line", Callable(EchoOutCardUITests, "_t_token_red"))
	runner.register_test("out_card_ui/an_empty_health_bar_draws_no_fill", Callable(EchoOutCardUITests, "_t_empty_fill"))
	runner.register_test("out_card_ui/a_hit_that_crosses_the_low_line_shows_no_mark_until_the_fill_arrives", Callable(EchoOutCardUITests, "_t_no_mark_flash"))
	runner.register_test("out_card_ui/a_redrawn_sanctum_row_goes_on_with_the_recovery", Callable(EchoOutCardUITests, "_t_recovery_redraw"))
	runner.register_test("out_card_ui/a_redrawn_screen_before_a_path_keeps_enter_in_place", Callable(EchoOutCardUITests, "_t_enter_in_place"))
	runner.register_test("out_card_ui/a_party_list_row_keeps_the_name_beside_calling_undecided", Callable(EchoOutCardUITests, "_t_row_name"))
	runner.register_test("out_card_ui/a_companion_row_is_no_wider_than_the_party_list", Callable(EchoOutCardUITests, "_t_companion_row"))
	runner.register_test("out_card_ui/the_first_layout_sizes_the_low_line_before_a_path", Callable(EchoOutCardUITests, "_t_first_line_size"))
	runner.register_test("out_card_ui/the_low_line_and_departure_list_sizes_come_from_balance", Callable(EchoOutCardUITests, "_t_sizes_from_balance"))
	runner.register_test("out_card_ui/a_long_party_list_name_always_ends_in_dots", Callable(EchoOutCardUITests, "_t_name_dots"))


static func _path_snap(benched_index: int) -> Dictionary:
	var snap := StageStopUITests._explore_snap(1, "", "", 0)
	var rows: Array = []
	for i in range(3):
		var row := { "id": "e%d" % i, "name": "Echo %d" % i, "hp": 10, "max_hp": 12, "rank": 1, "calling_origin": "x", "emotional_status": "grounded",
			"bond_tags": { "friend": 2, "rival": 1 }, "bonds": [{ "echo_id": "p1", "name": "Kofi", "tier": 3, "tier_name": "Trusted", "strength": 55, "bond_type": "friend" }] }
		if i == benched_index:
			row["benched"] = true
		rows.append(row)
	snap["data"]["party_preview"] = rows
	return snap


static func _fight_snap(benched: Array) -> Dictionary:
	var actors: Array = []
	for i in range(3):
		actors.append({ "id": "a%d" % i, "name": "Ally %d" % i, "faction": "echo", "hp": 10, "max_hp": 10, "emotional_status": "grounded" })
	actors.append({ "id": "foe", "name": "Foe", "faction": "enemy", "hp": 5, "max_hp": 5 })
	var data := { "actors": actors }
	if not benched.is_empty():
		data["benched"] = benched
	return { "type": "flow.encounter", "data": data }


static func _out_row(seat: int) -> Dictionary:
	return { "id": "out1", "name": "Efua", "hp": 20, "max_hp": 30, "calling_origin": "x", "seat": seat }


static func _shell(size: Vector2, snap: Dictionary, fight := false) -> Array:
	var m := StageStopUITests._mount(RealmShellScene, Vector2i(size))
	var shell := m[1] as RealmShell
	shell.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })
	if fight:
		shell.call("_update_echo_bar", snap)
		shell.call("_apply_glyph_sizes")
	else:
		shell.set_snapshot(snap)
	StageStopUITests._settle_layout(shell)
	return m


static func _cards(shell: Node) -> Array:
	return shell.get_node("%EchoBar").get_children().filter(func(c: Node) -> bool: return c is EchoCardItem and not c.is_queued_for_deletion())


static func _card(shell: Node, id: String) -> EchoCardItem:
	return shell.call("_card_for_id", id) as EchoCardItem


static func _t_path_look() -> Dictionary:
	for i in SIZES.size():
		var size := SIZES[i]
		var m := _shell(size, _path_snap(1))
		var base := _shell(size, _path_snap(-1))
		var out := _card(m[1], "e1")
		var plain := _card(m[1], "e0")
		var base_card := _card(base[1], "e1")
		if out.pill_kind != "out" or not (out.get_node("%OutPill") as Control).visible:
			return StageStopUITests._fail(m, "at %s: a benched row must draw the Out pill" % str(size))
		if absf(out.size.x - base_card.size.x) > 0.5 or absf(out.size.y - base_card.size.y) > 0.5:
			return StageStopUITests._fail(m, "at %s: the Out card must keep the card size %s, got %s" % [str(size), str(base_card.size), str(out.size)])
		if out.theme_type_variation != &"EchoCardOut" or plain.theme_type_variation == &"EchoCardOut":
			return StageStopUITests._fail(m, "at %s: only the Out card takes the ink edge" % str(size))
		var edge := (out.get_theme_stylebox("panel") as StyleBoxFlat).border_color
		var gold := (plain.get_theme_stylebox("panel") as StyleBoxFlat).border_color
		if edge.is_equal_approx(gold) or edge.get_luminance() > 0.3:
			return StageStopUITests._fail(m, "at %s: the Out edge must be ink, not the card gold: %s %s" % [str(size), str(edge), str(gold)])
		if not is_equal_approx(_art_alpha(out), 0.7) or not is_equal_approx(_art_alpha(plain), 1.0) or out.hp_bar.modulate.a < 1.0:
			return StageStopUITests._fail(m, "at %s: Out health must be dim (0.7), others full" % str(size))
		var portrait := out.get_node("%PortraitPanel") as ColorRect
		var plain_portrait := plain.get_node("%PortraitPanel") as ColorRect
		if portrait.color.s > 0.12 or portrait.color.s > plain_portrait.color.s * 0.6 or portrait.color.is_equal_approx(plain_portrait.color):
			return StageStopUITests._fail(m, "at %s: the Out portrait must be grey: %s" % [str(size), str(portrait.color)])
		if absf(out.position.y - DROPS[i]) > 0.01 or absf(plain.position.y) > 0.01:
			return StageStopUITests._fail(m, "at %s: the Out card sits %s px lower, got y %s (others %s)" % [str(size), str(DROPS[i]), str(out.position.y), str(plain.position.y)])
		var bar := m[1].get_node("%EchoBarScroll") as Control
		if out.position.y + out.size.y > bar.size.y + 0.5:
			return StageStopUITests._fail(m, "at %s: the lowered card is cut by the bar (%s + %s > %s)" % [str(size), str(out.position.y), str(out.size.y), str(bar.size.y)])
		if (out.get_node("%NameLabel") as Label).text != "Echo 1" or (out.get_node("%StatusLabel") as Label).text != "Grounded":
			return StageStopUITests._fail(m, "at %s: the Out card keeps the name and the status" % str(size))
		m[0].free()
		base[0].free()
	return { "ok": true }


static func _t_tags_and_cue() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _path_snap(1))
	var out := _card(m[1], "e1")
	var plain := _card(m[1], "e0")
	if (out.get_node("%BondTags") as Control).visible or not (plain.get_node("%BondTags") as Control).visible:
		return StageStopUITests._fail(m, "the Out card hides the bond tags, the others keep them")
	var label := out.get_node("%OutPillLabel") as Label
	var icon := out.get_node("%OutPillIcon") as TextureRect
	var pill := out.get_node("%OutPill") as PanelContainer
	var fill := (pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
	if label.text.strip_edges().is_empty() or icon.texture == null or not label.is_visible_in_tree():
		return StageStopUITests._fail(m, "the pill carries a word and a shape, not a colour alone")
	if label.get_theme_color("font_color").get_luminance() - fill.get_luminance() < 0.6:
		return StageStopUITests._fail(m, "pill text must contrast with its fill")
	var rect := out.get_global_rect()
	if not rect.encloses(pill.get_global_rect()) or pill.get_global_rect().intersects(out.hp_bar.get_global_rect()):
		return StageStopUITests._fail(m, "the pill must sit inside the card and off the health bar: %s %s" % [str(rect), str(pill.get_global_rect())])
	if label.get_theme_font_size("font_size") < 12:
		return StageStopUITests._fail(m, "pill text must be at least 12 (the mockup shows 13; Jeff chose a smaller font so the pill fits)")
	m[0].free()
	return { "ok": true }


static func _key(code: Key, pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	return ev


static func _t_popover() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _path_snap(1))
	var shell := m[1] as RealmShell
	var pop := shell.get_node("%EchoPopover") as EchoPopover
	var out := _card(shell, "e1")
	if out.focus_mode != Control.FOCUS_ALL or out.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return StageStopUITests._fail(m, "the Out card must take focus and taps like the others")
	out.card_pressed.emit("e1")
	if not pop.is_open() or pop.header_name() != "Echo 1" or pop.section_titles() != ["Why", "Bonds"]:
		return StageStopUITests._fail(m, "a tap on the Out card must open the popover with why it is Out and its bonds, got %s" % str(pop.section_titles()))
	var why := pop.section_content(0) as WhySection
	if why == null or (why.get_node("%TitleLabel") as Label).text != StageWhyText.text("ui", "bond_cost_sits_out") \
			or (why.get_node("%HeaderGlyph") as Control).visible or (why.get_node("%Rows") as Control).visible:
		return StageStopUITests._fail(m, "the Out line must be the authored Why section with its title only")
	var word := StageWhyText.text("ui", "pill_out")
	if not pop.get_node("%StatusLabel").text.contains(word):
		return StageStopUITests._fail(m, "the popover header must say the pill word")
	pop.hide_now()
	out.grab_focus()
	m[0].push_input(_key(KEY_ENTER, true))
	m[0].push_input(_key(KEY_ENTER, false))
	if not pop.is_open():
		return StageStopUITests._fail(m, "Enter on the focused Out card must open the popover")
	m[0].free()
	return { "ok": true }


static func _t_word() -> Dictionary:
	StageWhyText.text("ui", "pill_out")
	var ui: Dictionary = StageWhyText._data["ui"]
	var old := str(ui["pill_out"])
	if old.is_empty():
		return { "ok": false, "error": "ui.pill_out must exist in the label map" }
	ui["pill_out"] = "Sat down"
	var m := _shell(Vector2(1280, 720), _path_snap(1))
	var text := (_card(m[1], "e1").get_node("%OutPillLabel") as Label).text
	ui["pill_out"] = old
	m[0].free()
	var src := FileAccess.get_file_as_string("res://ui/components/EchoCardItem.gd")
	if text != "Sat down" or src.contains("\"Out\""):
		return { "ok": false, "error": "the pill word must come from ui.pill_out only, got %s" % text }
	return { "ok": true }


static func _t_back() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _path_snap(1))
	var shell := m[1] as RealmShell
	shell.set_snapshot(_path_snap(-1))
	StageStopUITests._settle_layout(shell)
	var card := _card(shell, "e1")
	var ok: bool = card.pill_kind == "" and not (card.get_node("%OutPill") as Control).visible and card.theme_type_variation == &"" \
		and absf(card.position.y) < 0.01 and is_equal_approx(_art_alpha(card), 1.0) \
		and (card.get_node("%PortraitPanel") as ColorRect).color.is_equal_approx(_card(shell, "e0").get_node("%PortraitPanel").color) \
		and (card.get_node("%BondTags") as Control).visible
	m[0].free()
	return { "ok": ok, "error": "a card that is no longer benched must return to the normal look, drop and tags" }


static func _t_fight_seats() -> Dictionary:
	for seat in [0, 1, 2]:
		for size in SIZES:
			var m := _shell(size, _fight_snap([_out_row(seat)]), true)
			var cards := _cards(m[1])
			var ids: Array = []
			for c in cards:
				ids.append((c as EchoCardItem).actor_id())
			var want: Array = ["a0", "a1", "a2"]
			want.insert(seat, "out1")
			if ids != want:
				return StageStopUITests._fail(m, "at %s seat %d: card order %s, wanted %s" % [str(size), seat, str(ids), str(want)])
			var out := cards[seat] as EchoCardItem
			if out.pill_kind != "out" or out.display_name() != "Efua" or out.hp_bar.text() != "20/30":
				return StageStopUITests._fail(m, "at %s seat %d: the Out card keeps name and health" % [str(size), seat])
			var plain := cards[(seat + 1) % 3] as EchoCardItem
			if absf(out.size.x - plain.size.x) > 0.5 or absf(out.size.y - plain.size.y) > 0.5:
				return StageStopUITests._fail(m, "at %s seat %d: card size %s vs %s" % [str(size), seat, str(out.size), str(plain.size)])
			if (out.get_node("%StatusLabel") as Control).visible:
				return StageStopUITests._fail(m, "the fight row has no status word; the card must show none")
			m[0].free()
	var m2 := _shell(Vector2(1280, 720), _fight_snap([_out_row(9)]), true)
	var last_id := (_cards(m2[1]).back() as EchoCardItem).actor_id()
	m2[0].free()
	return { "ok": last_id == "out1", "error": "a seat past the party goes last" }


static func _layout_of(shell: Node) -> Array:
	var out: Array = []
	for c in _cards(shell):
		out.append([(c as EchoCardItem).actor_id(), (c as Control).get_global_rect(), (c as EchoCardItem).theme_type_variation, (c as EchoCardItem).pill_kind])
	return out


## A Resolve card's rows with `out` (D-110) have no faction. The bar draws each as an Out card; the forced-leave card (every row Out) fills the bar.
static func _t_status_ink() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _path_snap(-1))
	var card := _card(m[1], "e0")
	var label := card.get_node("%StatusLabel") as Label
	var actor := { "id": "e0", "name": "Echo 0", "emotional_status": "grounded" }
	var cream: Color = EmotionPresentation.LIVING_TREE_THEME.get_color(&"font_color", &"RealmModalBody")
	var ink: Color = EmotionPresentation.LIVING_TREE_THEME.get_color(&"font_color", &"EmotionStatusInkGrounded")
	for promote: String in ["setup_ally", "setup_spirit"]:
		if promote == "setup_ally":
			card.setup_ally(actor)
		else:
			card.setup_spirit(actor, "")
		if label.get_theme_color("font_color") != cream:
			return StageStopUITests._fail(m, "%s: the status word must be cream" % promote)
		card.setup(actor)
		if label.get_theme_color("font_color") != ink:
			return StageStopUITests._fail(m, "after %s, the party card must show the ink" % promote)
	m[0].free()
	return { "ok": true, "error": "" }


static func _t_dark_name_hp() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _path_snap(-1))
	var card := _card(m[1], "e0")
	var name_label := card.get_node("%NameLabel") as Label
	var hp_label := card.hp_label
	var theme: Theme = EmotionPresentation.LIVING_TREE_THEME
	var cream: Color = theme.get_color(&"font_color", &"RealmModalBody")
	var ink: Color = theme.get_color(&"font_color", &"Label")
	var actor := { "id": "e0", "name": "Echo 0", "emotional_status": "grounded", "hp": 4, "max_hp": 20 }
	var backs := { "setup_ally": Color("#142423"), "setup_spirit": Color("#1E2113") }
	for promote: String in backs:
		if promote == "setup_ally":
			card.setup_ally(actor)
		else:
			card.setup_spirit(actor, "")
		if name_label.get_theme_color("font_color") != cream or ResolveBondUITests._contrast(cream, backs[promote]) < 4.5:
			return StageStopUITests._fail(m, "%s: the name must be cream and readable" % promote)
		# The number is cream with an ink outline on the painted bar of every card.
		if not _reads(hp_label):
			return StageStopUITests._fail(m, "%s: the health text must be readable on the bar" % promote)
		card.setup(actor)
		if name_label.get_theme_color("font_color") != ink or not _reads(hp_label):
			return StageStopUITests._fail(m, "after %s, the party card must look as before" % promote)
	m[0].free()
	return { "ok": true, "error": "" }


static func _t_dark_change() -> Dictionary:
	var reduced := StopMarkMotion.reduced
	StopMarkMotion.reduced = false
	var m := _shell(Vector2(1280, 720), _path_snap(-1))
	var card := _card(m[1], "e0")
	var label := card.get_node("%StatusLabel") as Label
	var cream: Color = EmotionPresentation.LIVING_TREE_THEME.get_color(&"font_color", &"RealmModalBody")
	var error := ""
	card.setup_ally({ "id": "e0", "name": "Echo 0", "emotional_status": "grounded" })
	card.setup_ally({ "id": "e0", "name": "Echo 0", "emotional_status": "strained" })
	card.hold_before()
	if label.text != EmotionPresentation.display_name("grounded") or label.get_theme_color("font_color") != cream:
		error = "the held word on an ally card must be cream"
	card.play_feedback()
	card.settle_feedback()
	if error == "" and (label.text != EmotionPresentation.display_name("strained") or label.get_theme_color("font_color") != cream):
		error = "the new word on an ally card must be cream"
	StopMarkMotion.reduced = reduced
	if error != "":
		return StageStopUITests._fail(m, error)
	m[0].free()
	return { "ok": true, "error": "" }


static func _t_party_screen_ink() -> Dictionary:
	var m := StageStopUITests._mount(load("res://ui/screens/sanctum/EchoPartyScreen.tscn") as PackedScene, Vector2i(1280, 720))
	var screen := m[1] as Control
	screen.call("set_layout", ResponsiveLayoutController.calculate_layout(Vector2(1280, 720)))
	screen.call("set_snapshot", { "type": "flow.echo_party", "data": { "echoes": [
		{ "id": "a", "name": "Ama", "stats": {}, "emotional_status": "radiant" }] }, "actions": {} })
	var label := screen.get_node("%DetailEmotionStatus") as Label
	if label.text != EmotionPresentation.display_name("radiant") \
			or label.get_theme_color("font_color") != EmotionPresentation.LIVING_TREE_THEME.get_color(&"font_color", &"EmotionStatusInkRadiant"):
		return StageStopUITests._fail(m, "the detail status word must use the ink")
	m[0].free()
	return { "ok": true, "error": "" }


static func _t_resolve_out_rows() -> Dictionary:
	for size in SIZES:
		var forced := { "type": "flow.resolve", "data": { "run_type": "all_benched", "actors": [
			{ "id": "o1", "name": "Ama", "calling_origin": "x", "emotional_status": "grounded", "out": true },
			{ "id": "o2", "name": "Kofi", "calling_origin": "x", "emotional_status": "uncertain", "out": true },
			{ "id": "o3", "name": "Esi", "calling_origin": "x", "emotional_status": "whole", "out": true }] } }
		var m := _shell(size, forced, true)
		var cards := _cards(m[1])
		var ids: Array = cards.map(func(c: Node) -> String: return (c as EchoCardItem).actor_id())
		if ids != ["o1", "o2", "o3"] or cards.any(func(c: Node) -> bool: return (c as EchoCardItem).pill_kind != "out"):
			return StageStopUITests._fail(m, "at %s: forced-leave bar %s" % [str(size), str(ids)])
		m[0].free()
		var fight := { "type": "flow.resolve", "data": { "actors": [
			{ "id": "a0", "name": "Ally 0", "faction": "echo", "hp": 10, "max_hp": 10, "emotional_status": "grounded" },
			{ "id": "a1", "name": "Ally 1", "faction": "echo", "hp": 10, "max_hp": 10, "emotional_status": "grounded" },
			{ "id": "foe", "name": "Foe", "faction": "enemy", "hp": 5, "max_hp": 5 },
			{ "id": "o1", "name": "Efua", "calling_origin": "x", "emotional_status": "grounded", "out": true }] } }
		var m2 := _shell(size, fight, true)
		var cards2 := _cards(m2[1])
		var ids2: Array = cards2.map(func(c: Node) -> String: return (c as EchoCardItem).actor_id())
		if ids2 != ["a0", "a1", "o1"] or (cards2[2] as EchoCardItem).pill_kind != "out" or (cards2[0] as EchoCardItem).pill_kind == "out":
			return StageStopUITests._fail(m2, "at %s: fight card bar %s" % [str(size), str(ids2)])
		if bool(((fight["data"] as Dictionary)["actors"] as Array)[3].get("benched", false)):
			return StageStopUITests._fail(m2, "the shell wrote into the snapshot row")
		m2[0].free()
	return { "ok": true, "error": "" }


static func _t_fight_unchanged() -> Dictionary:
	for size in SIZES:
		var absent := _shell(size, _fight_snap([]), true)
		var empty_snap := _fight_snap([])
		empty_snap["data"]["benched"] = []
		var empty := _shell(size, empty_snap, true)
		var a := _layout_of(absent[1])
		var b := _layout_of(empty[1])
		var ok: bool = a == b and a.size() == 3
		var pills := _cards(absent[1]).filter(func(c: Node) -> bool: return (c as EchoCardItem).pill_kind != "" or (c as Control).position.y != 0.0)
		absent[0].free()
		empty[0].free()
		if not ok or not pills.is_empty():
			return { "ok": false, "error": "at %s: no benched list must leave the bar as it was: %s vs %s" % [str(size), str(a), str(b)] }
	var party := [{ "id": "a0" }]
	if RealmShell._with_benched(party, null) != party or RealmShell._with_benched(party, []) != party or RealmShell._with_benched(party, "x") != party:
		return { "ok": false, "error": "_with_benched must return the party untouched without a list" }
	return { "ok": true }


static func _t_no_token() -> Dictionary:
	var fx := CombatCameraSelectTests._make_fixture(EncounterResolutionModes.GUIDE_SPIRIT, "")
	if fx.is_empty():
		return { "ok": false, "error": "Fixture failed" }
	var realm := fx["realm"] as RealmShell
	var combat := fx["combat"] as CombatBoardScreen
	var before_rows := _live_children(combat.get("_initiative_list") as Control)
	var snap: Dictionary = (fx["snap"] as Dictionary).duplicate(true)
	snap["data"]["benched"] = [_out_row(1)]
	realm.set_snapshot(snap)
	SanctumLayoutTests._force_control_layout(realm)
	var tokens: Array = (combat.get("_token_layer") as Node).get("_tokens")
	var token_ids: Array = tokens.map(func(t: Dictionary) -> String: return str(t.get("actor_id", "")))
	var actor_ids: Array = (combat.get("_last_actors") as Array).map(func(a: Dictionary) -> String: return str(a.get("id", "")))
	var rows_after := _live_children(combat.get("_initiative_list") as Control)
	var card := _card(realm, "out1")
	var echoes: int = actor_ids.size()
	var ok: bool = not token_ids.has("out1") and not actor_ids.has("out1") and rows_after == before_rows and card != null and card.pill_kind == "out" \
		and _cards(realm).find(card) == 1
	var error := "the benched Echo must be a card only: tokens %s actors %s rows %d -> %d" % [str(token_ids), str(actor_ids), before_rows, rows_after]
	(fx["viewport"] as Node).free()
	return { "ok": ok and echoes > 0, "error": error }


static func _live_children(node: Node) -> int:
	return node.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()


static func _t_fight_focus() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _fight_snap([_out_row(1)]), true)
	var cards := _cards(m[1])
	var out := cards[1] as EchoCardItem
	var other := cards[0] as EchoCardItem
	var ok: bool = out.focus_mode == other.focus_mode and out.mouse_filter == other.mouse_filter and out.opens_details == other.opens_details
	var emitted: Array = []
	out.card_pressed.connect(func(id: String) -> void: emitted.append(id))
	out.card_pressed.emit(out.actor_id())
	m[0].free()
	return { "ok": ok and emitted == ["out1"], "error": "the fight Out card must take focus and taps like an actor card" }


static func _t_shares() -> Dictionary:
	for i in SIZES.size():
		var size := SIZES[i]
		var m := _shell(size, _path_snap(1))
		var out := _card(m[1], "e1")
		var h := size.y
		var drop := clampf(roundf(0.0069 * h), 4.0, 8.0)
		var icon := (out.get_node("%OutPillIcon") as Control).custom_minimum_size.x
		var text := (out.get_node("%OutPillLabel") as Label).get_theme_font_size("font_size")
		var want_icon: float = [15.0, 18.0, 18.0][i]
		var want_text := 12
		var tag_icon := (out.get_node("%FriendTagIcon") as Control).custom_minimum_size.x
		var rival_icon := (out.get_node("%RivalTagIcon") as Control).custom_minimum_size.x
		var tag_text := (out.get_node("%FriendTagLabel") as Label).get_theme_font_size("font_size")
		if absf(out.out_drop_px - drop) > 0.01 or icon != want_icon or text != want_text or tag_icon != want_icon \
				or rival_icon != want_icon or tag_text != 14:
			return StageStopUITests._fail(m, "at %s: drop %s (want %s), pill icon %s text %s, tag icons %s %s text %s" % [str(size), str(out.out_drop_px), str(drop), str(icon), str(text), str(tag_icon), str(rival_icon), str(tag_text)])
		m[0].free()
	var src := FileAccess.get_file_as_string("res://ui/shells/RealmShell.gd")
	if not src.contains("\"out_card_drop\"") or not src.contains("\"out_pill_icon\""):
		return { "ok": false, "error": "sizes must go through ShareSize with presentation keys" }
	return { "ok": true }


## A real dispatch of the abandon: FlowRuntime stores the replacement snapshot the handler built after the bench was written,
## and the shell draws it. The snapshot is the one the runtime holds, not a hand-made row.
static func _t_abandon_refresh() -> Dictionary:
	var rt := StageBondInterruptTests._rt_c8(3)
	var benched_id := StageBondInterruptTests._id(rt, 0)
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	var snap: Dictionary = rt.flow_ctx.last_snapshot
	var rows: Array = snap.get("data", {}).get("party_preview", [])
	if str(snap.get("type", "")) != FlowStateIds.STAGE_EXPLORE or rows.size() != 3 or not bool(rows[0].get("benched", false)) or str(rows[0].get("id", "")) != benched_id:
		return { "ok": false, "error": "the runtime's last_snapshot must hold the bench key right after the abandon: %s" % str(rows.map(func(r: Dictionary) -> bool: return r.has("benched"))) }
	var m := _shell(Vector2(1280, 720), snap)
	# The Out look arrives in the moment after the answer (D4-3): end it before reading the card.
	((m[1] as RealmShell).get("_active_overlay") as StageExploreScreen).finish_bond_answer()
	var out := _card(m[1], benched_id)
	var ok: bool = out != null and out.pill_kind == "out" and (out.get_node("%OutPill") as Control).visible
	m[0].free()
	return { "ok": ok, "error": "the shell must draw the Out card from the dispatched snapshot" }


## The bar turns red and shows the mark below the same share as core (data.sanctum.health.low_share, D-08, D-26).
## D-28 T13, T15: a fall reads "Fell", keep going reads "Out", and a low card is heard as low.
static func _t_fell_and_low() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _path_snap(1))
	var card := _card(m[1] as RealmShell, "e1")
	var got: Array = []
	for why: String in ["fell", "stayed"]:
		card.setup({ "id": "e1", "name": "Efua", "hp": 3, "max_hp": 30, "emotional_status": "grounded", "benched": true, "out_reason": why })
		got.append((card.get_node("%OutPillLabel") as Label).text)
	card.setup({ "id": "e1", "name": "Efua", "hp": 3, "max_hp": 30, "emotional_status": "grounded" })
	got.append(card.accessibility_name)
	got.append(card.hp_bar.text())
	m[0].free()
	var want: Array = ["Fell", "Out", "Efua, low Health", "3/30"]
	return { "ok": got == want, "error": "got %s, want %s" % [str(got), str(want)] }


## [viewport, bar], in the running tree so the bar is ready. Free the viewport.
static func _bar() -> Array:
	var m := StageStopUITests._mount(load("res://ui/components/HealthBar.tscn"))
	(m[1] as Control).size = Vector2(200, 14)
	return m


static func _t_own_material() -> Dictionary:
	var ma := _bar()
	var a := ma[1] as HealthBar
	# A list that duplicates a row duplicates the bar, and the copy starts with the same material.
	var b := a.duplicate() as HealthBar
	a.get_parent().add_child(b)
	a.show_health(10, 100)
	b.show_health(90, 100)
	var ok: bool = a.fill.material != b.fill.material \
		and is_equal_approx(float((a.fill.material as ShaderMaterial).get_shader_parameter(&"fraction")), 0.1)
	ma[0].free()
	return { "ok": ok, "error": "two bars must not share one fill material" }


static func _t_exactly_35() -> Dictionary:
	var mb := _bar()
	var bar := mb[1] as HealthBar
	bar.show_health(35, 100)
	var at := [bar.is_low(), bar.tint() == bar.get_theme_color(&"low", &"HealthBar")]
	bar.show_health(34, 100)
	var below := [bar.is_low(), bar.tint() == bar.get_theme_color(&"low", &"HealthBar")]
	mb[0].free()
	return { "ok": at == [false, false] and below == [true, true], "error": "35: %s, 34: %s" % [str(at), str(below)] }


## A rise or a hit that is cut off leaves the real number, fill and colour.
static func _t_interrupted() -> Dictionary:
	var was := StopMarkMotion.reduced
	StopMarkMotion.reduced = false
	var mb := _bar()
	var bar := mb[1] as HealthBar
	bar.play_rise(10, 90, 100, 0.0, 1.0, true)
	var rise: Tween = bar.get("_motion")
	bar.show_health(50, 100)
	if rise.is_valid():
		rise.custom_step(0.5)
	var got: Array = [bar.value, bar.text(), bar.is_low(), bar.flash]
	mb[0].free()
	var m := _shell(Vector2(1280, 720), _path_snap(-1))
	var card := _card(m[1] as RealmShell, "e0")
	card.setup({ "id": "e0", "name": "Echo 0", "hp": 2, "max_hp": 12, "emotional_status": "grounded" })
	card.play_hp_drop(10)
	var drop: Tween = card.get("_hp_tween")
	card.settle_feedback()
	if drop.is_valid():
		drop.custom_step(0.2)
	got.append_array([card.hp_bar.value, card.hp_bar.text(), card.hp_bar.is_low()])
	m[0].free()
	StopMarkMotion.reduced = was
	var want: Array = [50.0, "50/100", false, 0.0, 2.0, "2/12", true]
	return { "ok": got == want, "error": "got %s, want %s" % [str(got), str(want)] }


static func _t_fight_fell_or_out() -> Dictionary:
	var snap := _fight_snap([_out_row(1)])
	var fallen: Dictionary = (snap["data"]["actors"] as Array)[0]
	fallen["status"] = "dead"
	fallen["hp"] = 0
	var m := _shell(Vector2(1280, 720), snap, true)
	var got: Array = []
	for id: String in ["a0", "out1"]:
		got.append((_card(m[1] as RealmShell, id).get_node("%OutPillLabel") as Label).text)
	m[0].free()
	return { "ok": got == ["Fell", "Out"], "error": "got %s" % str(got) }


static func _t_token_red() -> Dictionary:
	var layer: Object = load("res://ui/screens/combat/CombatTokenLayer.gd").new()
	var red := EmotionPresentation.LIVING_TREE_THEME.get_color(&"low", &"HealthBar")
	var got := [layer.call("_hp_color", 0.34) == red, layer.call("_hp_color", 0.35) == red, layer.call("_hp_color", 0.9) == red]
	layer.free()
	return { "ok": got == [true, false, false], "error": "red at 0.34, 0.35, 0.9: %s" % str(got) }


static func _t_empty_fill() -> Dictionary:
	var mb := _bar()
	var bar := mb[1] as HealthBar
	bar.show_health(0, 100)
	var empty := bar.fill.visible
	bar.show_health(1, 100)
	var one := bar.fill.visible
	mb[0].free()
	return { "ok": not empty and one, "error": "fill drawn at 0: %s, at 1: %s" % [str(empty), str(one)] }


## The card is set up with the new, low health and the hit then starts from the old one, as the shell does it. The test
## steps the motion frame by frame: the mark may show only when the fill has arrived on the real health.
static func _t_no_mark_flash() -> Dictionary:
	var was := StopMarkMotion.reduced
	StopMarkMotion.reduced = false
	var errs: Array = []
	for hazard: bool in [false, true]:
		var m := _shell(Vector2(1280, 720), _path_snap(-1))
		var card := _card(m[1] as RealmShell, "e0")
		card.setup({ "id": "e0", "name": "Echo 0", "hp": 2, "max_hp": 12, "emotional_status": "grounded" })
		if hazard:
			card.hold_before(10)
		else:
			card.play_hp_drop(10)
		if card.hp_bar.low_mark.visible:
			errs.append("hazard %s: the mark shows before the first step" % hazard)
		var first := -1
		for frame in 90:
			if hazard and frame == 6:
				card.play_hp_drop(10)
			for tween: Tween in (Engine.get_main_loop() as SceneTree).get_processed_tweens():
				if tween.is_valid():
					tween.custom_step(1.0 / 60.0)
			if card.hp_bar.low_mark.visible:
				if first < 0:
					first = frame
				if not is_equal_approx(card.hp_bar.value, 2.0):
					errs.append("hazard %s, frame %d: the mark shows while the fill is at %.2f" % [hazard, frame, card.hp_bar.value])
					break
			elif first >= 0:
				errs.append("hazard %s, frame %d: the mark went away again" % [hazard, frame])
				break
		if first < 0:
			errs.append("hazard %s: the mark never showed" % hazard)
		m[0].free()
	StopMarkMotion.reduced = was
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


static func _t_recovery_redraw() -> Dictionary:
	var was := StopMarkMotion.reduced
	StopMarkMotion.reduced = false
	var screen := (load("res://ui/screens/sanctum/SanctumScreen.tscn") as PackedScene).instantiate()
	screen.set("_health_recovery", { "echo_id": "e1", "from": 10, "to": 100, "max": 100 })
	var first := _bar()
	var second := _bar()
	screen.call("_play_health", first[1], "e1", 100, 100)
	(first[1] as HealthBar).skip_motion(1.0)
	var before := (first[1] as HealthBar).value
	screen.call("_play_health", second[1], "e1", 100, 100)
	var after := (second[1] as HealthBar).value
	screen.free()
	first[0].free()
	second[0].free()
	StopMarkMotion.reduced = was
	return { "ok": before > 10.0 and before < 100.0 and absf(after - before) < 0.5,
		"error": "the fill was at %f, the redrawn row starts at %f" % [before, after] }


## The same screen drawn three times. No deferred call runs between a draw and the check, as in the frame that lays out.
static func _t_enter_in_place() -> Dictionary:
	var errs: Array = []
	for size: Vector2 in [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]:
		for count: int in [1, 5]:
			var m := StageStopUITests._mount(load("res://ui/screens/venture/StageMapScreen.tscn"), Vector2i(size))
			var screen := m[1] as Control
			screen.call("set_layout", { "profile": "standard", "logical_size": size, "safe_insets": Vector4.ZERO })
			var rows: Array = []
			for name: String in ["Kwabena Okofor", "Adwoa Mensah", "Yaa Asantewaa", "Kofi Boateng", "Ama Serwaa"].slice(0, count):
				rows.append({ "name": name, "health_low": true })
			var snap := { "type": "flow.stage_map", "data": { "stages": [], "party_preview": rows },
				"actions": { "cta.enter_stage": { "type": "stage.enter", "label": "Enter next stage" } } }
			var enter := screen.find_child("EnterButton", true, false) as Control
			var first := Rect2()
			for draw in 3:
				screen.call("set_snapshot", snap)
				StageStopUITests._settle_layout(screen)
				var at := enter.get_global_rect()
				if draw == 0:
					first = at
				if not Rect2(Vector2.ZERO, size).encloses(at) or not at.is_equal_approx(first):
					errs.append("%s, %d low, draw %d: Enter %s, first %s" % [size, count, draw + 1, at, first])
			m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(errs.slice(0, 4)) }


## "Calling Undecided", a long name and the party star: the row fits the list, and the name keeps 8 characters.
static func _t_row_name() -> Dictionary:
	var errs: Array = []
	for size: Vector2 in [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]:
		var m := StageStopUITests._mount(load("res://ui/screens/sanctum/EchoPartyScreen.tscn"), Vector2i(size))
		var screen := m[1] as Control
		screen.call("set_layout", { "profile": "standard", "logical_size": size, "safe_insets": Vector4.ZERO })
		screen.call("set_snapshot", { "type": "flow.echo_party", "data": { "echoes": [{ "id": "e1", "name": "Kwabena Okofor",
			"standing": 3, "step": 1, "calling_eligible": true, "in_party": true, "max_hp": 120, "hp": 90 }] }, "actions": {} })
		StageStopUITests._settle_layout(screen)
		if screen.has_method("_fit_echo_rows"):
			screen.call("_fit_echo_rows")
		StageStopUITests._settle_layout(screen)
		var list := screen.find_child("EchoListScroll", true, false) as Control
		var rows := screen.find_child("EchoRows", true, false)
		var row := rows.get_child(rows.get_child_count() - 1) as Control
		var name_lbl := row.find_child("NameLabel", true, false) as Label
		var font := name_lbl.get_theme_font("font")
		var needed := font.get_string_size("Kwabena …", HORIZONTAL_ALIGNMENT_LEFT, -1, name_lbl.get_theme_font_size("font_size")).x
		if name_lbl.size.x < needed or (size.x >= 1280.0 and row.get_combined_minimum_size().x > list.size.x):
			errs.append("%s: name %.0f of %.0f, row %.0f, list %.0f" % [size, name_lbl.size.x, needed, row.get_combined_minimum_size().x, list.size.x])
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


## The same Echo with and without the Companion tag: the tag takes no width from the row and no room from the calling word.
static func _t_companion_row() -> Dictionary:
	var m := StageStopUITests._mount(load("res://ui/screens/sanctum/EchoPartyScreen.tscn"), Vector2i(1280, 720))
	var screen := m[1] as Control
	screen.call("set_layout", { "profile": "standard", "logical_size": Vector2(1280, 720), "safe_insets": Vector4.ZERO })
	var echo := { "id": "e1", "name": "Kwabena Okofor", "standing": 3, "step": 1, "calling_eligible": true,
		"in_party": true, "max_hp": 120, "hp": 90 }
	var ally := echo.merged({ "id": "a1", "origin": "recruited_ally" }, true)
	screen.call("set_snapshot", { "type": "flow.echo_party", "data": { "echoes": [echo, ally] }, "actions": {} })
	StageStopUITests._settle_layout(screen)
	screen.call("_fit_echo_rows")
	StageStopUITests._settle_layout(screen)
	var rows := screen.find_child("EchoRows", true, false)
	var plain := rows.get_child(rows.get_child_count() - 2) as Control
	var row := rows.get_child(rows.get_child_count() - 1) as Control
	var list := screen.find_child("EchoListScroll", true, false) as ScrollContainer
	var tag := row.find_child("CompanionTag", true, false) as Label
	var calling := func(r: Node) -> float: return (r.find_child("CallingLabel", true, false) as Control).custom_minimum_size.x
	var got := [row.get_combined_minimum_size().x, plain.get_combined_minimum_size().x, list.size.x,
		calling.call(row), calling.call(plain)]
	var ok: bool = tag.is_visible_in_tree() and got[0] <= got[1] and got[0] <= got[2] and is_equal_approx(got[3], got[4]) \
			and not list.get_h_scroll_bar().visible
	m[0].free()
	return { "ok": ok, "error": "Companion row %.0f, Echo row %.0f, list %.0f, calling %.0f and %.0f" % got }


## The shell sends the first snapshot before the first layout.
static func _t_first_line_size() -> Dictionary:
	var errs: Array = []
	for size: Vector2 in SIZES:
		var m := StageStopUITests._mount(load("res://ui/screens/venture/StageMapScreen.tscn"), Vector2i(size))
		var screen := m[1] as Control
		screen.call("set_snapshot", { "type": "flow.stage_map",
			"data": { "stages": [], "party_preview": [{ "name": "Kwabena Okofor", "health_low": true }] }, "actions": {} })
		screen.call("set_layout", { "profile": "standard", "logical_size": size, "safe_insets": Vector4.ZERO })
		var label := screen.find_child("LowWarningLabel", true, false) as Label
		var want := int(ShareSize.px({}, "health_low_warning", size.y, 0.0222, 14.0, 19.0))
		var got := label.get_theme_font_size("font_size")
		if got != want:
			errs.append("%s: size %d, want %d" % [size, got, want])
		m[0].free()
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


## The balance block holds the numbers the screens had, and both screens read it.
static func _t_sizes_from_balance() -> Dictionary:
	var errs: Array = []
	var root: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var block: Dictionary = (root["data"]["ui"] as Dictionary).get("share_sizes", {})
	for token: Array in [["health_low_warning", 0.0222, 14.0, 19.0], ["departure_party_list", 0.38, 150.0, 320.0]]:
		var got := [block.get(token[0] + "_share"), block.get(token[0] + "_floor_px"), block.get(token[0] + "_cap_px")]
		if got != [token[1], token[2], token[3]]:
			errs.append("%s: %s" % [token[0], got])
	var was := ShareSize.ui_pres
	ShareSize.ui_pres = { "health_low_warning_floor_px": 30.0, "health_low_warning_cap_px": 30.0,
		"departure_party_list_floor_px": 40.0, "departure_party_list_cap_px": 40.0 }
	var m := StageStopUITests._mount(load("res://ui/screens/venture/StageMapScreen.tscn"), Vector2i(1280, 720))
	var map := m[1] as Control
	map.call("set_snapshot", { "type": "flow.stage_map",
		"data": { "stages": [], "party_preview": [{ "name": "Efua", "health_low": true }] }, "actions": {} })
	var font_px := (map.find_child("LowWarningLabel", true, false) as Label).get_theme_font_size("font_size")
	m[0].free()
	m = StageStopUITests._mount(load("res://ui/screens/sanctum/SanctumScreen.tscn"), Vector2i(1280, 720))
	var sanctum := m[1] as SanctumScreen
	var tall := Control.new()
	tall.custom_minimum_size.y = 500.0
	sanctum.party_list.add_child(tall)
	sanctum._sync_party_scroll_height()
	var list_h := sanctum.party_scroll.custom_minimum_size.y
	m[0].free()
	ShareSize.ui_pres = was
	if font_px != 30 or not is_equal_approx(list_h, 40.0):
		errs.append("override not read: font %d, list %.0f" % [font_px, list_h])
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


static func _t_name_dots() -> Dictionary:
	var screen := (load("res://ui/screens/sanctum/EchoPartyScreen.tscn") as PackedScene).instantiate()
	var label := screen.find_child("NameLabel", true, false) as Label
	var got := label.text_overrun_behavior
	screen.free()
	return { "ok": got == TextServer.OVERRUN_TRIM_ELLIPSIS_FORCE, "error": "overrun behaviour %d" % got }


## D-27: motion starts from the old value, ends on the real one when it is cut off, and reduced motion shows the end at once.
static func _t_health_motion() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _path_snap(1))
	var card := _card(m[1] as RealmShell, "e1")
	var was := StopMarkMotion.reduced
	var got: Array = []
	for reduced: bool in [false, true]:
		StopMarkMotion.reduced = reduced
		card.setup({ "id": "e1", "name": "Efua", "hp": 0, "max_hp": 30, "benched": true, "out_reason": "fell" })
		card.play_fall(0.5)
		got.append(card.pill_kind)
		card.settle_feedback()
		got.append(card.pill_kind)
		card.hp_bar.play_rise(3, 30, 30, 0.0, 1.0, true)
		got.append(card.hp_bar.text())
		card.hp_bar.show_health(30, 30)
		got.append(card.hp_bar.text())
	StopMarkMotion.reduced = was
	m[0].free()
	var want: Array = ["", "out", "3/30", "30/30", "out", "out", "30/30", "30/30"]
	return { "ok": got == want, "error": "got %s, want %s" % [str(got), str(want)] }


## D-28 T6 to T8.
static func _t_warning_line() -> Dictionary:
	var got: Array = []
	for names: Array in [[], ["Efua"], ["Efua", "Kofi"], ["Efua", "Kofi", "Yaw"]]:
		got.append(load("res://ui/screens/venture/StageMapScreen.gd").low_line(PackedStringArray(names)))
	var want: Array = ["", "Efua is low on Health.", "Efua and Kofi are low on Health.", "Efua, Kofi and Yaw are low on Health."]
	return { "ok": got == want, "error": "got %s" % str(got) }


static func _t_low_line() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return { "ok": false, "error": "could not load balance.json" }
	var want := roundi(HealthService.low_share(ConfigService.get_health_cfg(cs)) * 100.0)
	var got := EmotionPresentation.LIVING_TREE_THEME.get_constant(&"low_percent", &"HealthBar")
	return { "ok": got == want, "error": "theme HealthBar/low_percent %d, data %d" % [got, want] }


## D-162: the Out card dims the painted bar only; the number and its outline stay at full strength.
static func _t_out_hp_contrast() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _path_snap(1))
	var out := _card(m[1], "e1")
	var text_alpha := out.hp_bar.modulate.a * out.hp_label.modulate.a * out.hp_label.self_modulate.a
	if _art_alpha(out) > 0.71:
		return StageStopUITests._fail(m, "the Out bar must stay dimmed, alpha %s" % str(_art_alpha(out)))
	if text_alpha < 1.0 or not _reads(out.hp_label):
		return StageStopUITests._fail(m, "the health text of the Out card must stay at full strength")
	m[0].free()
	return { "ok": true }


static func _art_alpha(card: EchoCardItem) -> float:
	return (card.hp_bar.get_node("%Art") as Control).modulate.a


## The health number reads on any part of the bar: it carries its own outline.
static func _reads(label: Label) -> bool:
	return label.get_theme_constant("outline_size") >= 4 \
		and ResolveBondUITests._contrast(label.get_theme_color("font_color"), label.get_theme_color("font_outline_color")) >= 4.5


## D-162: the fight's benched row carries the status word, the forced-leave rows carry health.
static func _t_out_word_and_hp() -> Dictionary:
	for size in SIZES:
		var row := _out_row(1)
		row["name"] = "Ewurabena Boadu"
		row["emotional_status"] = "uncertain"
		var fight := _shell(size, _fight_snap([row]), true)
		var rows: Array = []
		for i in range(3):
			rows.append({ "id": "o%d" % i, "name": "Echo %d" % i, "calling_origin": "x", "emotional_status": "uncertain", "out": true,
				"hp": 9, "current_hp": 9, "max_hp": 30 })
		var forced := _shell(size, { "type": "flow.resolve", "data": { "run_type": "all_benched", "actors": rows } }, true)
		for pair: Array in [[fight, "out1", "20/30"], [forced, "o1", "9/30"]]:
			var out := _card(pair[0][1], pair[1])
			var word := out.get_node("%StatusLabel") as Label
			var pill := out.get_node("%OutPill") as Control
			if not word.is_visible_in_tree() or word.text != "Uncertain" or not pill.is_visible_in_tree() \
					or not out.hp_bar.is_visible_in_tree() or out.hp_bar.text() != pair[2]:
				return StageStopUITests._fail(pair[0], "at %s: word '%s', bar %s '%s'" % [str(size), word.text, str(out.hp_bar.visible), out.hp_bar.text()])
			var rect := out.get_global_rect()
			if word.size.x + 0.5 < word.get_minimum_size().x or not rect.grow(0.5).encloses(word.get_global_rect()) \
					or not rect.grow(0.5).encloses(pill.get_global_rect()) or word.get_global_rect().intersects(pill.get_global_rect()):
				return StageStopUITests._fail(pair[0], "at %s: word and pill must fit: card %s word %s pill %s" % [str(size), str(rect), str(word.get_global_rect()), str(pill.get_global_rect())])
		fight[0].free()
		forced[0].free()
	return { "ok": true }
