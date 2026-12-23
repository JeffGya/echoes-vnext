class_name EchoPopoverUITests

## V2-BOND-004 D0d-UI: the bond tags on the Echo card (B1) and the general Echo popover (A1). The popover is an overlay: it moves nothing.
## Names and lines below are test strings only.

const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("echo_popover_ui/tags_follow_bond_tags_and_keep_the_card_size_three_sizes", Callable(EchoPopoverUITests, "_t_tags"))
	runner.register_test("echo_popover_ui/tags_hidden_by_the_pill_rule", Callable(EchoPopoverUITests, "_t_pill"))
	runner.register_test("echo_popover_ui/status_word_is_never_cut_and_tags_and_pills_yield_three_sizes", Callable(EchoPopoverUITests, "_t_yield"))
	runner.register_test("echo_popover_ui/needs_help_pill_goes_beside_the_word_then_to_the_name_row_then_drops", Callable(EchoPopoverUITests, "_t_pill_places"))
	runner.register_test("echo_popover_ui/long_names_shorten_by_whole_word_and_keep_the_full_name", Callable(EchoPopoverUITests, "_t_long_name"))
	runner.register_test("echo_popover_ui/mid_only_bonds_show_no_tag_and_a_rival_alone_shows_its_word", Callable(EchoPopoverUITests, "_t_mid_only"))
	runner.register_test("echo_popover_ui/one_side_alone_shows_when_both_would_not_fit_at_the_floor", Callable(EchoPopoverUITests, "_t_equal_sides"))
	runner.register_test("echo_popover_ui/icon_chips_heart_and_swords_with_counts_words_in_the_tooltip", Callable(EchoPopoverUITests, "_t_icon_chips"))
	runner.register_test("echo_popover_ui/tag_words_come_from_the_snapshot", Callable(EchoPopoverUITests, "_t_words"))
	runner.register_test("echo_popover_ui/opens_on_tap_and_on_enter_with_the_snapshot_rows", Callable(EchoPopoverUITests, "_t_open"))
	runner.register_test("echo_popover_ui/sections_api_is_generic", Callable(EchoPopoverUITests, "_t_sections"))
	runner.register_test("echo_popover_ui/closes_on_outside_tap_escape_card_tap_and_close_button_focus_returns", Callable(EchoPopoverUITests, "_t_close"))
	runner.register_test("echo_popover_ui/one_at_a_time", Callable(EchoPopoverUITests, "_t_one"))
	runner.register_test("echo_popover_ui/closes_when_the_party_bar_scrolls_and_only_then", Callable(EchoPopoverUITests, "_t_scroll_closes"))
	runner.register_test("echo_popover_ui/nothing_moves_and_it_sits_above_its_card_three_sizes", Callable(EchoPopoverUITests, "_t_nothing_moves"))
	runner.register_test("echo_popover_ui/sizes_are_shares_with_floor_and_cap", Callable(EchoPopoverUITests, "_t_sizes"))
	runner.register_test("echo_popover_ui/echo_without_bonds_shows_the_empty_line", Callable(EchoPopoverUITests, "_t_no_bonds"))
	runner.register_test("echo_popover_ui/layers_popover_above_hud_below_modal_host", Callable(EchoPopoverUITests, "_t_layers"))
	runner.register_test("echo_popover_ui/card_with_the_stop_mark_opens_why_then_bonds", Callable(EchoPopoverUITests, "_t_why_kept"))
	runner.register_test("echo_popover_ui/party_screen_renders_rows_through_the_shared_component", Callable(EchoPopoverUITests, "_t_party"))
	runner.register_test("echo_popover_ui/stacked_name_tag_holds_a_long_name", Callable(EchoPopoverUITests, "_t_long_tag"))
	runner.register_test("echo_popover_ui/bond_colours_follow_the_side_not_the_tier", Callable(EchoPopoverUITests, "_t_side_colours"))
	runner.register_test("echo_popover_ui/compact_rows_put_the_tier_word_beside_the_name_with_dividers_and_show_negative_bonds", Callable(EchoPopoverUITests, "_t_compact_rows"))
	runner.register_test("echo_popover_ui/left_behind_chip_word_comes_from_the_row_not_the_scene", Callable(EchoPopoverUITests, "_t_chip_word"))
	runner.register_test("echo_popover_ui/left_behind_chip_on_friend_rival_and_neutral_rows_with_accessible_names", Callable(EchoPopoverUITests, "_t_chip_sides"))
	runner.register_test("echo_popover_ui/every_party_row_stacks_with_its_whole_name_tag_and_fits", Callable(EchoPopoverUITests, "_t_chip_fits"))
	runner.register_test("echo_popover_ui/left_behind_chip_is_one_scene_for_bond_row_and_drawer_row", Callable(EchoPopoverUITests, "_t_chip_shared"))
	runner.register_test("echo_popover_ui/health_bar_is_the_card_grey_bar_and_its_text_is_readable", Callable(EchoPopoverUITests, "_t_grey_bar"))
	runner.register_test("echo_popover_ui/health_bars_keep_the_missing_part_on_the_right", Callable(EchoPopoverUITests, "_t_bar_side"))
	runner.register_test("echo_popover_ui/list_takes_focus_and_scrolls_by_keyboard_only_when_there_is_more", Callable(EchoPopoverUITests, "_t_keyboard_scroll"))
	runner.register_test("echo_popover_ui/drawer_bonds_tab_fits_the_page_three_sizes", Callable(EchoPopoverUITests, "_t_drawer_fits"))


static func _bonds() -> Array:
	return [
		{ "echo_id": "p1", "name": "Kofi", "tier": -2, "tier_name": "Tense", "strength": -40, "bond_type": "rival" },
		{ "echo_id": "p2", "name": "Ama", "tier": 3, "tier_name": "Trusted", "strength": 55, "bond_type": "friend", "left_behind": true, "left_behind_word": BondService.left_behind_words()["chip"] },
	]


## bond_levels as core builds it for Trusted friends and Tense rivals.
static func _levels(tags: Dictionary) -> Array:
	var out: Array = []
	for side: Array in [["friend", 8], ["rival", 3]]:
		if tags.has(side[0]):
			out.append({ "tier_name": BondService.TIER_NAMES[side[1]], "count": tags[side[0]] })
	return out


static func _said(friends: int, rivals: int) -> String:
	var tags := {}
	if friends > 0:
		tags["friend"] = friends
	if rivals > 0:
		tags["rival"] = rivals
	return EchoCardItem.levels_line(_levels(tags))


static func _snap(tags_by_index: Dictionary = { 0: { "friend": 2, "rival": 1 } }) -> Dictionary:
	var snap := StageStopUITests._explore_snap(1, "", "", 0)
	var rows: Array = []
	for i in range(3):
		var row := { "id": "e%d" % i, "name": "Echo %d" % i, "hp": 10, "max_hp": 12, "rank": 1, "calling_origin": "x", "emotional_status": "grounded" }
		if tags_by_index.has(i):
			row["bond_tags"] = tags_by_index[i]
			row["bonds"] = _bonds()
			row["bond_levels"] = _levels(tags_by_index[i])
		rows.append(row)
	snap["data"]["party_preview"] = rows
	return snap


## Rewrites each row's level names to "pal" and "foe".
static func _odd_levels(snap: Dictionary) -> void:
	for row: Dictionary in snap["data"]["party_preview"]:
		if row.has("bond_tags"):
			var levels: Array = []
			for side: Array in [["friend", "pal"], ["rival", "foe"]]:
				if (row["bond_tags"] as Dictionary).has(side[0]):
					levels.append({ "tier_name": side[1], "count": row["bond_tags"][side[0]] })
			row["bond_levels"] = levels


static func _shell(size: Vector2, snap: Dictionary) -> Array:
	var m := StageStopUITests._mount(RealmShellScene, Vector2i(size))
	var shell := m[1] as RealmShell
	shell.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })
	shell.set_snapshot(snap)
	StageStopUITests._settle_layout(shell)
	return m


static func _card(shell: Node, id: String) -> EchoCardItem:
	return shell.call("_card_for_id", id) as EchoCardItem


static func _pop(shell: Node) -> EchoPopover:
	return shell.get_node("%EchoPopover") as EchoPopover


## Five Echoes at 960x540 scroll. A real scroll closes an Echo's popover and gives its card focus. A partly visible card, a
## snapshot refresh, a layout that pulls the position back, and the party card keep it open.
## Mutations: drop the value_changed connect (stays open); close on every value change (the layout closes it); close on
## _fill_popover or on open (the partly visible card closes); drop the party card condition -> red.
static func _t_scroll_closes() -> Dictionary:
	var size := Vector2(960, 540)
	var snap := StageStopUITests._party_snap("capacity_spent", "", 5)
	var m := _shell(size, snap)
	var shell := m[1] as RealmShell
	var scroll := shell.get_node("%EchoBarScroll") as ScrollContainer
	var bar := scroll.get_h_scroll_bar()
	var end := int(bar.max_value - bar.page)
	if end < 2:
		return StageStopUITests._fail(m, "five Echoes must scroll at 960x540: max %s page %s" % [str(bar.max_value), str(bar.page)])
	var cards := StageStopUITests._cards(shell)
	var pop := _pop(shell)
	var partly := cards.back() as EchoCardItem
	shell.call("_toggle_popover", partly)
	StageStopUITests._settle_layout(shell)
	if not pop.is_open() or partly.get_global_rect().end.x <= scroll.get_global_rect().end.x:
		return StageStopUITests._fail(m, "a popover on a partly visible card stays open")
	scroll.scroll_horizontal = end
	if pop.is_open() or shell.get_viewport().gui_get_focus_owner() != partly:
		return StageStopUITests._fail(m, "a scroll closes the popover and focus returns to its card")
	var card := cards[2] as EchoCardItem
	shell.call("_toggle_popover", card)
	shell.set_snapshot(snap)
	StageStopUITests._settle_layout(shell)
	if not pop.is_open():
		return StageStopUITests._fail(m, "a snapshot refresh keeps the popover open")
	# The wider window has no room to scroll, so the position goes back to 0.
	shell.set_layout({ "profile": &"standard", "logical_size": Vector2(1280, 720), "safe_insets": Vector4.ZERO })
	StageStopUITests._settle_layout(shell)
	if scroll.scroll_horizontal != 0 or not pop.is_open():
		return StageStopUITests._fail(m, "a layout refresh keeps the popover open, scroll %d" % scroll.scroll_horizontal)
	pop.hide_now()
	shell.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })
	StageStopUITests._settle_layout(shell)
	shell.call("_toggle_popover", shell.get_node("%PartyCard"))
	scroll.scroll_horizontal = 1
	if scroll.scroll_horizontal != 1 or not pop.is_open():
		return StageStopUITests._fail(m, "the party card does not scroll, so its popover stays open")
	m[0].free()
	return { "ok": true }


## Content of a scroll area that would keep a finger drag from it. Buttons keep their own press.
static func _drag_blockers(scroll: Node) -> Array:
	return scroll.find_children("*", "Control", true, false).filter(func(c: Control) -> bool:
			return c.mouse_filter == Control.MOUSE_FILTER_STOP and not (c is BaseButton or c is ScrollBar)) \
		.map(func(c: Node) -> String: return str(c.name))


static func _key(code: Key, pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	return ev


static func _press_at(vp: Viewport, point: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = point
	ev.global_position = point
	ev.pressed = true
	vp.push_input(ev)


static func _word_fits(card: EchoCardItem) -> bool:
	var font := card.status_label.get_theme_font("font")
	var px := card.status_label.get_theme_font_size("font_size")
	return font.get_string_size(card.status_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= card.status_label.size.x + 0.5


## A card of 240 or more holds a short word and both tags; a narrower card drops both together (see _t_yield for 176).
static func _t_tags() -> Dictionary:
	for size in SIZES:
		var snap := _snap({ 0: { "friend": 2, "rival": 1 }, 1: { "friend": 1 } })
		(snap["data"]["party_preview"] as Array)[0]["emotional_status"] = "whole"
		var m := _shell(size, snap)
		var shell := m[1] as RealmShell
		var a := _card(shell, "e0")
		var b := _card(shell, "e1")
		var c := _card(shell, "e2")
		var near_none := _snap({})
		(near_none["data"]["party_preview"] as Array)[0]["emotional_status"] = "whole"
		var base := _shell(size, near_none)
		var base_card := _card(base[1], "e0")
		var wide := a.size.x >= 240.0
		var friend_a := a.get_node("%FriendTag") as Control
		var rival_a := a.get_node("%RivalTag") as Control
		if friend_a.visible != wide or rival_a.visible != wide or (a.get_node("%FriendTagLabel") as Label).text != "2" \
				or (a.get_node("%RivalTagLabel") as Label).text != "1":
			return StageStopUITests._fail(m, "at %s (card %s): friend and rival are equal: both show on a wide card, both drop on a narrow one" % [str(size), str(a.size.x)])
		if a.tooltip_text != _said(2, 1) or not a.accessibility_name.contains(_said(2, 1)):
			return StageStopUITests._fail(m, "at %s: the counts stay in the tooltip and the accessible name even when the tags drop: '%s' / '%s'" % [str(size), a.tooltip_text, a.accessibility_name])
		if (b.get_node("%RivalTag") as Control).visible or not (b.get_node("%FriendTag") as Control).visible or b.tooltip_text != _said(1, 0):
			return StageStopUITests._fail(m, "at %s: a key only for a count above 0" % str(size))
		if (c.get_node("%BondTags") as Control).visible:
			return StageStopUITests._fail(m, "at %s: a card with no bond_tags shows none" % str(size))
		if absf(a.size.x - base_card.size.x) > 0.5 or absf(a.size.y - base_card.size.y) > 0.5 or absf(a.size.y - 76.0) > 0.5:
			return StageStopUITests._fail(m, "at %s: tags changed the card size %s -> %s (the card is 76 high)" % [str(size), str(base_card.size), str(a.size)])
		var rect := a.get_global_rect()
		var tags := (a.get_node("%BondTags") as Control).get_global_rect()
		var hp := (a.hp_bar as Control).get_global_rect()
		if not rect.encloses(tags) or tags.intersects(hp) or tags.intersects(a.status_label.get_global_rect()):
			return StageStopUITests._fail(m, "at %s: tags must stay inside the card, off the health bar and off the word: %s %s %s" % [str(size), str(rect), str(tags), str(hp)])
		if not hp.size.x > 0.0 or not a.hp_bar.visible:
			return StageStopUITests._fail(m, "at %s: health bar hidden" % str(size))
		if (a.get_node("%FriendTagLabel") as Label).get_theme_font_size("font_size") != 14:
			return StageStopUITests._fail(m, "at %s: tag text must be 14" % str(size))
		m[0].free()
		base[0].free()
	return { "ok": true }


## Every status word, at every size, with both tags, the Needs help pill and the Out pill: the word is whole and the card is 76 high.
static func _t_yield() -> Dictionary:
	for size in SIZES:
		for status: String in EmotionPresentation.STATUSES:
			var snap := _snap({ 0: { "friend": 3, "rival": 2 } })
			var rows: Array = snap["data"]["party_preview"]
			rows[0]["emotional_status"] = status
			rows[0]["name"] = "Emmanuel Agyapong"
			var m := _shell(size, snap)
			var card := _card(m[1], "e0")
			for combo: Array in _yield_combos():
				card.custom_minimum_size.x = combo[0]
				card.set_pill(combo[1])
				StageStopUITests._settle_layout(m[1])
				var fail := _yield_problem(card, str(combo[1]), "at %s, %s, width %s, pill '%s' (card %s): " % [str(size), status, str(combo[0]), combo[1], str(card.size)])
				if not fail.is_empty():
					return StageStopUITests._fail(m, fail)
			m[0].free()
	return { "ok": true }


static func _yield_combos() -> Array:
	var out: Array = []
	for w: float in [176.0, 240.0, 280.0]:
		for kind: String in ["", "needs_help", "out"]:
			out.append([w, kind])
	return out


static func _yield_problem(card: EchoCardItem, kind: String, tag: String) -> String:
	if not _word_fits(card) or not card.status_label.visible:
		return tag + "the status word must show whole beside the pills and tags, width %s" % str(card.status_label.size.x)
	if absf(card.size.y - 76.0) > 0.5 or absf(card.size.x - card.custom_minimum_size.x) > 0.5:
		return tag + "the card keeps its width and its 76 height"
	var friend := card.get_node("%FriendTag") as Control
	var rival := card.get_node("%RivalTag") as Control
	if rival.visible != friend.visible:
		return tag + "friend and rival are equal: both show or both drop"
	if card.tooltip_text != _said(3, 2) or not card.accessibility_name.contains(_said(3, 2)):
		return tag + "the counts stay in the tooltip and the accessible name: '%s' / '%s'" % [card.tooltip_text, card.accessibility_name]
	if EchoCardItem.tags_hidden_by_pill(kind) and (friend.visible or rival.visible):
		return tag + "a pill hides the tags"
	var row := card.get_node("%StatusRow") as Control
	for node: Control in [friend, rival, card.get_node("%HelpPill"), card.get_node("%OutPill")]:
		if node.visible and (not row.get_global_rect().grow(0.5).encloses(node.get_global_rect()) or node.get_global_rect().intersects(card.status_label.get_global_rect().grow(-0.5))):
			return tag + "%s must sit whole inside the row, off the word: %s in %s" % [node.name, str(node.get_global_rect()), str(row.get_global_rect())]
	var name_pill := card.get_node("%HelpPillName") as Control
	if name_pill.visible:
		var name_row := card.get_node("%NameRow") as Control
		if (card.get_node("%HelpPill") as Control).visible or kind != "needs_help" or not name_row.get_global_rect().grow(0.5).encloses(name_pill.get_global_rect()) \
				or name_pill.get_global_rect().intersects(card.name_label.get_global_rect().grow(-0.5)):
			return tag + "the name-row pill must be alone, on its row, off the name: %s in %s" % [str(name_pill.get_global_rect()), str(name_row.get_global_rect())]
	if kind == "out" and (not (card.get_node("%OutPill") as Control).visible or not (card.get_node("%OutPillLabel") as Label).is_visible_in_tree()):
		return tag + "the Out pill keeps its place with its word"
	if kind == "needs_help" and card.size.x >= 280.0 and not (card.get_node("%HelpPill") as Control).visible:
		return tag + "a wide card shows the Needs help pill"
	return ""


## Order of yields at a tight card: beside the word, on the name row (the name keeps its first whole word), dropped.
## Moving the pill moves nothing else: the health bar, the portrait and the next card keep their rects.
static func _t_pill_places() -> Dictionary:
	var names := ["Efua", "Ekow Boateng", "Emmanuel Agyapong", "Adwoaa Kwarteng"]
	var want_176 := ["name", "name", "drop", "drop"]
	for status: String in EmotionPresentation.STATUSES:
		var snap := _snap({})
		var rows: Array = snap["data"]["party_preview"]
		rows[0]["emotional_status"] = status
		var m := _shell(Vector2(1280, 720), snap)
		var card := _card(m[1], "e0")
		var next := _card(m[1], "e1")
		for width: float in [176.0, 280.0]:
			card.custom_minimum_size.x = width
			for i in names.size():
				card.setup(rows[0].merged({ "name": names[i] }, true))
				card.set_pill("")
				StageStopUITests._settle_layout(m[1])
				var hp_before := card.hp_bar.get_global_rect()
				var portrait_before := (card.get_node("%PortraitPanel") as Control).get_global_rect()
				var next_before := next.get_global_rect()
				card.set_pill("needs_help")
				StageStopUITests._settle_layout(m[1])
				var beside := (card.get_node("%HelpPill") as Control).visible
				var on_name := (card.get_node("%HelpPillName") as Control).visible
				var got := "word" if beside else ("name" if on_name else "drop")
				var want: String = "word" if width >= 280.0 else want_176[i]
				var tag := "%s, %s, width %s: " % [status, names[i], str(width)]
				if got != want:
					return StageStopUITests._fail(m, tag + "the pill is '%s', want '%s'" % [got, want])
				if not _word_fits(card):
					return StageStopUITests._fail(m, tag + "the word stays whole, label width %s" % str(card.status_label.size.x))
				if absf(card.size.y - 76.0) > 0.5:
					return StageStopUITests._fail(m, tag + "the card stays 76 high, got %s (name row %s, pill %s, status row %s)" % [str(card.size.y), str((card.get_node("%NameRow") as Control).size.y), str((card.get_node("%HelpPillName") as Control).get_combined_minimum_size().y), str((card.get_node("%StatusRow") as Control).size.y)])
				if on_name and (card.name_label.text.split(" ")[0] != names[i].split(" ")[0] or card.display_name() != names[i]):
					return StageStopUITests._fail(m, tag + "the name keeps its first whole word and the full name: '%s'" % card.name_label.text)
				if card.hp_bar.get_global_rect() != hp_before or (card.get_node("%PortraitPanel") as Control).get_global_rect() != portrait_before or next.get_global_rect() != next_before:
					return StageStopUITests._fail(m, tag + "moving the pill must move nothing else")
		m[0].free()
	return { "ok": true }


static func _t_long_name() -> Dictionary:
	for size in SIZES:
		var snap := _snap({})
		var names := ["Emmanuel Agyapong", "Ewurabena Boadu Nyarko", "Kofi"]
		var rows: Array = snap["data"]["party_preview"]
		for i in names.size():
			rows[i]["name"] = names[i]
		var m := _shell(size, snap)
		for i in names.size():
			var card := _card(m[1], "e%d" % i)
			var shown := card.name_label.text
			var full: PackedStringArray = names[i].split(" ")
			var got := shown.split(" ")
			if card.display_name() != names[i] or got.size() != full.size() or got[0] != full[0]:
				return StageStopUITests._fail(m, "at %s: the name keeps its words and its first word whole: '%s' / '%s'" % [str(size), shown, card.display_name()])
			for k in got.size():
				if got[k] != full[k] and not (got[k] == full[k].substr(0, 1) + "." and k > 0):
					return StageStopUITests._fail(m, "at %s: a word is whole or an initial, never cut: '%s'" % [str(size), shown])
			var px := card.name_label.get_theme_font_size("font_size")
			var width := card.name_label.get_theme_font("font").get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			if width > card.name_label.size.x + 0.5 and got.size() > 1 and got[1] != full[1].substr(0, 1) + ".":
				return StageStopUITests._fail(m, "at %s: a name that does not fit must shorten to initials first: '%s'" % [str(size), shown])
			if (shown != names[i]) != (card.name_label.tooltip_text == names[i]):
				return StageStopUITests._fail(m, "at %s: a shortened name carries the full name as its tooltip" % str(size))
		m[0].free()
	return { "ok": true }


## At the 176 floor a card with a friend count alone and one with a rival count alone both show their tag beside "Whole" or "Grounded";
## the card that holds both shows both beside the short "Whole" (icon chips, D-107) and neither beside "Grounded": they are equal, so they drop together.
static func _t_equal_sides() -> Dictionary:
	var snap := _snap({ 0: { "friend": 1 }, 1: { "rival": 1 }, 2: { "friend": 1, "rival": 1 } })
	for row: Dictionary in snap["data"]["party_preview"]:
		row["emotional_status"] = "grounded"
	var m := _shell(Vector2(1280, 720), snap)
	var want := { "e0": [true, false], "e1": [false, true], "e2": [false, false] }
	for id: String in want:
		var card := _card(m[1], id)
		card.custom_minimum_size.x = 176.0
	StageStopUITests._settle_layout(m[1])
	for id: String in want:
		var card := _card(m[1], id)
		var got := [(card.get_node("%FriendTag") as Control).visible, (card.get_node("%RivalTag") as Control).visible]
		if got != want[id]:
			return StageStopUITests._fail(m, "%s at 176: friend/rival visible %s, want %s" % [id, str(got), str(want[id])])
	m[0].free()
	return { "ok": true }


## D-107: a chip is an icon and a count. The shapes differ (heart, crossed swords), so colour is not the only cue; the words
## (from the snapshot) stay in the tooltip and the accessible name.
static func _t_icon_chips() -> Dictionary:
	var snap := _snap({ 0: { "friend": 2, "rival": 1 }, 1: { "friend": 1 }, 2: { "rival": 3 } })
	snap["data"]["party_preview"].append({ "id": "e3", "name": "Echo 3", "hp": 10, "max_hp": 12, "rank": 1, "calling_origin": "x", "emotional_status": "whole",
		"bonds": [{ "echo_id": "e0", "name": "Yaa", "tier": 1, "tier_name": "Familiar", "strength": 12, "bond_type": "neutral" }] })
	_odd_levels(snap)
	var m := _shell(Vector2(1280, 720), snap)
	var a := _card(m[1], "e0")
	var b := _card(m[1], "e1")
	var c := _card(m[1], "e2")
	var none := _card(m[1], "e3")
	var friend_tex := (a.get_node("%FriendTagIcon") as TextureRect).texture
	var rival_tex := (a.get_node("%RivalTagIcon") as TextureRect).texture
	if friend_tex == null or rival_tex == null or friend_tex.resource_path.get_file() != "icon_bond_friend.svg" or rival_tex.resource_path.get_file() != "icon_bond_rival.svg":
		return StageStopUITests._fail(m, "the chips carry the heart and the swords icons")
	var cases := [[a, true, true, "2", "1", "2 pal, 1 foe"], [b, true, false, "1", "", "1 pal"], [c, false, true, "", "3", "3 foe"], [none, false, false, "", "", ""]]
	for case: Array in cases:
		var card := case[0] as EchoCardItem
		var friend := card.get_node("%FriendTag") as Control
		var rival := card.get_node("%RivalTag") as Control
		if friend.visible != case[1] or rival.visible != case[2] or (case[1] and (card.get_node("%FriendTagLabel") as Label).text != case[3]) \
				or (case[2] and (card.get_node("%RivalTagLabel") as Label).text != case[4]) or card.tooltip_text != case[5]:
			return StageStopUITests._fail(m, "%s: friend %s rival %s tooltip '%s'" % [card.display_name(), str(friend.visible), str(rival.visible), card.tooltip_text])
		if case[1] and (not (card.get_node("%FriendTagIcon") as Control).is_visible_in_tree() or (card.get_node("%FriendTag") as Control).size.x > 40.0):
			return StageStopUITests._fail(m, "the friend chip is an icon and a count, under 40 wide: %s" % str((card.get_node("%FriendTag") as Control).size.x))
		if not case[5].is_empty() and not card.accessibility_name.contains(case[5]):
			return StageStopUITests._fail(m, "the accessible name carries the words: '%s'" % card.accessibility_name)
	m[0].free()
	return { "ok": true }


static func _t_mid_only() -> Dictionary:
	var snap := _snap({ 0: { "friend": 1 }, 1: { "rival": 2 } })
	var rows: Array = snap["data"]["party_preview"]
	rows[2]["bonds"] = [
		{ "echo_id": "e0", "name": "Yaa", "tier": 1, "tier_name": "Familiar", "strength": 12, "bond_type": "neutral" },
		{ "echo_id": "e1", "name": "Kofi", "tier": -1, "tier_name": "Wary", "strength": -9, "bond_type": "neutral" }]
	var m := _shell(Vector2(1280, 720), snap)
	var mid := _card(m[1], "e2")
	if (mid.get_node("%BondTags") as Control).visible or (mid.get_node("%FriendTag") as Control).visible or (mid.get_node("%RivalTag") as Control).visible:
		return StageStopUITests._fail(m, "Familiar and Wary are neither side: no tag")
	var rival := _card(m[1], "e1")
	if (rival.get_node("%FriendTag") as Control).visible or not (rival.get_node("%RivalTag") as Control).visible \
			or (rival.get_node("%RivalTagLabel") as Label).text != "2" or rival.tooltip_text != _said(0, 2):
		return StageStopUITests._fail(m, "a rival alone shows its own word and count, with no friend tag")
	m[0].free()
	return { "ok": true }


static func _t_pill() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap())
	var card := _card(m[1], "e0")
	var tags := card.get_node("%BondTags") as Control
	if not tags.visible:
		return StageStopUITests._fail(m, "tags must show with no pill")
	for kind in ["out", "needs_help"]:
		card.set_pill(kind)
		if tags.visible or not EchoCardItem.tags_hidden_by_pill(kind):
			return StageStopUITests._fail(m, "pill %s must hide the tags" % kind)
	card.set_pill("")
	if not tags.visible or EchoCardItem.tags_hidden_by_pill(""):
		return StageStopUITests._fail(m, "no pill must show the tags again")
	m[0].free()
	return { "ok": true }


static func _t_words() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://ui/components/EchoCardItem.gd")
	src += FileAccess.get_file_as_string("res://ui/components/BondChoiceBar.gd")
	for word: String in BondService.TIER_NAMES:
		if src.contains("\"%s\"" % word):
			return { "ok": false, "error": "level names must not be typed in ui/" }
	var snap := _snap({ 0: { "friend": 2, "rival": 1 }, 1: { "friend": 1, "rival": 2 } })
	_odd_levels(snap)
	var m := _shell(Vector2(1280, 720), snap)
	var card := _card(m[1], "e0")
	var other := _card(m[1], "e1")
	var text := card.tooltip_text + "|" + other.tooltip_text
	m[0].free()
	if text != "2 pal, 1 foe|1 pal, 2 foe":
		return { "ok": false, "error": "the tag words must come from data.party_preview[].bond_levels, got %s" % text }
	return { "ok": true }


static func _t_open() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap())
	var shell := m[1] as RealmShell
	var pop := _pop(shell)
	var card := _card(shell, "e0")
	card.card_pressed.emit("e0")
	if not pop.is_open() or pop.header_name() != "Echo 0" or pop.hp_text() != "HP 10/12":
		return StageStopUITests._fail(m, "tap must open the popover with name and health")
	if pop.section_titles() != ["Bonds"]:
		return StageStopUITests._fail(m, "Bonds must be the first section: %s" % str(pop.section_titles()))
	var section := pop.section_content(0) as BondsSection
	var rows := section.rows()
	var want := _bonds()
	if rows.size() != want.size():
		return StageStopUITests._fail(m, "row count %d" % rows.size())
	for i in rows.size():
		if rows[i].name_text() != str(want[i]["name"]) or rows[i].tier_name() != str(want[i]["tier_name"]) \
				or rows[i].left_behind_shown() != want[i].has("left_behind_word"):
			return StageStopUITests._fail(m, "row %d differs from the snapshot: %s %s %s" % [i, rows[i].name_text(), rows[i].tier_name(), str(rows[i].left_behind_shown())])
	if m[0].gui_get_focus_owner() != pop.close_button():
		return StageStopUITests._fail(m, "focus must move into the popover")
	pop.hide_now()
	card.grab_focus()
	m[0].push_input(_key(KEY_ENTER, true))
	m[0].push_input(_key(KEY_ENTER, false))
	if not pop.is_open():
		return StageStopUITests._fail(m, "Enter on the focused card must open it")
	m[0].free()
	return { "ok": true }


static func _t_sections() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://ui/components/EchoPopover.gd").to_lower()
	if src.contains("bond"):
		return { "ok": false, "error": "EchoPopover.gd must hold no bond logic" }
	var m := _shell(Vector2(1280, 720), _snap())
	var pop := _pop(m[1])
	_card(m[1], "e0").card_pressed.emit("e0")
	var dummy := Label.new()
	dummy.text = "Dummy content"
	pop.add_section("Dummy", dummy)
	if pop.section_titles() != ["Bonds", "Dummy"] or pop.section_content(1) != dummy:
		dummy.free()
		return StageStopUITests._fail(m, "a second section must be added after the first: %s" % str(pop.section_titles()))
	m[0].free()
	return { "ok": true }


static func _t_close() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap())
	var shell := m[1] as RealmShell
	var vp := m[0] as Viewport
	var pop := _pop(shell)
	var card := _card(shell, "e0")
	var other := _card(shell, "e2")
	card.card_pressed.emit("e0")
	_press_at(vp, Vector2(20, 120))
	if pop.is_open():
		return StageStopUITests._fail(m, "a press outside must close it")
	if vp.gui_get_focus_owner() != card:
		return StageStopUITests._fail(m, "focus must return to the card")
	card.card_pressed.emit("e0")
	vp.push_input(_key(KEY_ESCAPE, true))
	vp.push_input(_key(KEY_ESCAPE, false))
	if pop.is_open() or vp.gui_get_focus_owner() != card:
		return StageStopUITests._fail(m, "Escape must close it and return focus")
	card.card_pressed.emit("e0")
	card.card_pressed.emit("e0")
	if pop.is_open():
		return StageStopUITests._fail(m, "a second tap on the card must close it")
	card.card_pressed.emit("e0")
	_press_at(vp, card.get_global_rect().get_center())
	if not pop.is_open():
		return StageStopUITests._fail(m, "a press on its own card is left to the card tap")
	pop.close_button().pressed.emit()
	if pop.is_open() or vp.gui_get_focus_owner() != card:
		return StageStopUITests._fail(m, "the close button must close it and return focus")
	if other == null:
		return StageStopUITests._fail(m, "card missing")
	m[0].free()
	return { "ok": true }


static func _t_one() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap({ 0: { "friend": 1 }, 1: { "rival": 1 } }))
	var shell := m[1] as RealmShell
	var pop := _pop(shell)
	_card(shell, "e0").card_pressed.emit("e0")
	_card(shell, "e1").card_pressed.emit("e1")
	var count := 0
	for n in shell.find_children("*", "EchoPopover", true, false):
		count += 1
	if count != 1 or not pop.is_open() or pop.header_name() != "Echo 1":
		return StageStopUITests._fail(m, "one popover, now for Echo 1: count %d name %s" % [count, pop.header_name()])
	m[0].free()
	return { "ok": true }


static func _t_nothing_moves() -> Dictionary:
	for size in SIZES:
		var m := _shell(size, _snap())
		var shell := m[1] as RealmShell
		var none := CardBarkUITests._layout_state(shell, size)
		var card := _card(shell, "e0")
		shell.call("_toggle_popover", card)
		StageStopUITests._settle_layout(shell)
		var pop := _pop(shell)
		var during := CardBarkUITests._layout_state(shell, size)
		for k in none:
			if during[k] != none[k]:
				return StageStopUITests._fail(m, "at %s: %s moved with the popover" % [str(size), k])
		var rect := pop.shown_rect()
		var safe: Rect2 = shell.get("_safe_rect")
		if not safe.grow(0.5).encloses(rect):
			return StageStopUITests._fail(m, "at %s: popover %s leaves the safe area %s" % [str(size), str(rect), str(safe)])
		if rect.end.y > card.get_global_rect().position.y + 0.5 or rect.intersects(card.get_global_rect()):
			return StageStopUITests._fail(m, "at %s: popover must sit above its own card" % str(size))
		pop.close_button().pressed.emit()
		pop.hide_now()
		var after := CardBarkUITests._layout_state(shell, size)
		for k in none:
			if after[k] != none[k]:
				return StageStopUITests._fail(m, "at %s: %s did not return" % [str(size), k])
		m[0].free()
	return { "ok": true }


static func _t_sizes() -> Dictionary:
	var widths := { 540.0: 360.0, 720.0: 360.0, 1080.0: 440.0 }
	for size in SIZES:
		var m := _shell(size, _snap())
		var pop := _pop(m[1])
		_card(m[1], "e0").card_pressed.emit("e0")
		if absf(pop.frame_rect().size.x - float(widths[size.y])) > 0.5:
			return StageStopUITests._fail(m, "at %s: width %f, want %f" % [str(size), pop.frame_rect().size.x, widths[size.y]])
		var close := pop.close_button().get_global_rect().size
		if close.x < 48.0 or close.y < 48.0:
			return StageStopUITests._fail(m, "close target below 48")
		m[0].free()
	return { "ok": true }


static func _t_no_bonds() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap())
	var pop := _pop(m[1])
	_card(m[1], "e2").card_pressed.emit("e2")
	var section := pop.section_content(0) as BondsSection
	if pop.header_name() != "Echo 2" or pop.hp_text() != "HP 10/12" or not section.empty_shown() or not section.rows().is_empty():
		return StageStopUITests._fail(m, "an Echo with no bonds shows header, health and the empty line")
	m[0].free()
	return { "ok": true }


static func _t_layers() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap())
	var chrome := (m[1] as Node).get_node("ChromeLayer") as CanvasLayer
	var modal_scene := load("res://ui/AppRoot.tscn") as PackedScene
	var text := FileAccess.get_file_as_string("res://ui/AppRoot.tscn")
	# D-96: the popover covers the path HUD (layer 30, where the choice bar sits) as in mockup v4, and stays below the modal host (40).
	var pop_layer := (m[1] as Node).get_node("PopoverLayer") as CanvasLayer
	var hud_text := FileAccess.get_file_as_string("res://ui/screens/venture/StageExploreScreen.tscn")
	var ok := chrome.layer == 20 and pop_layer.layer == 35 and pop_layer.is_ancestor_of(_pop(m[1])) and hud_text.contains("layer = 30") \
		and text.contains("layer = 40") and modal_scene != null
	m[0].free()
	return { "ok": ok, "error": "popover must live on its own layer (35): above the chrome (20) and the path HUD (30), below the modal host (40)" }


## Jeff 2026-12-18 (D-96): one popover per card. The card that holds the stop glyph opens it with the Why section first, then Bonds;
## EchoPopover itself holds no stop logic (the shell builds the WhySection).
static func _t_why_kept() -> Dictionary:
	var snap := _snap()
	snap["data"]["stop"] = { "kind": "capacity_spent", "col": 1, "row": 1, "echo_id": "e0" }
	snap["data"]["travel_why"]["stop_kind"] = "capacity_spent"
	snap["data"]["travel_why"]["named_echo_name"] = "Echo 0"
	var m := _shell(Vector2(1280, 720), snap)
	var shell := m[1] as RealmShell
	var card := _card(shell, "e0")
	card.card_pressed.emit("e0")
	var pop := _pop(shell)
	var why := pop.section_content(0) as WhySection
	var ok := card.has_stop_glyph() and pop.is_open() and pop.section_titles() == [StageWhyText.text("ui", "popover_why_title"), StageWhyText.text("ui", "popover_bonds_title")] \
		and why != null and pop.section_content(1) is BondsSection and pop.close_button().accessibility_name == StageWhyText.text("ui", "close_why")
	var src := FileAccess.get_file_as_string("res://ui/components/EchoPopover.gd")
	ok = ok and not src.contains("stop") and not src.contains("Why")
	m[0].free()
	return { "ok": ok, "error": "the glyph holder opens its popover with Why then Bonds, and EchoPopover.gd names no stop logic" }


static func _t_party() -> Dictionary:
	var scene := load("res://ui/screens/sanctum/EchoPartyScreen.tscn") as PackedScene
	var screen := scene.instantiate() as Control
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(screen)
	var section := screen.get_node("%BondsSection") as BondsSection
	section.set_entries(_bonds())
	var rows := section.rows()
	var ok := rows.size() == 2 and rows[0].name_text() == "Kofi" and rows[1].tier_name() == "Trusted" and not section.empty_shown() and rows[0].vertical
	section.set_entries([])
	ok = ok and section.empty_shown()
	screen.queue_free()
	return { "ok": ok, "error": "the party screen must show its bond rows through BondsSection" }


## The popover's stacked name tag widens for a long name, so the name is never cut at both ends (real names, D-96 screenshots).
static func _t_long_tag() -> Dictionary:
	var snap := _snap()
	snap["data"]["party_preview"][0]["bonds"] = [{ "echo_id": "p1", "name": "Emmanuel Agyapong", "tier": 3, "tier_name": "Trusted", "strength": 55, "bond_type": "friend" }]
	var m := _shell(Vector2(1280, 720), snap)
	var shell := m[1] as RealmShell
	_card(shell, "e0").card_pressed.emit("e0")
	StageStopUITests._settle_layout(_pop(shell))
	var row := (_pop(shell).section_content(0) as BondsSection).rows()[0]
	var tag := row.get_node("%BondNameTag") as Control
	var label := row.get_node("%BondEchoNameLabel") as Label
	var ok := tag.size.x >= label.get_minimum_size().x and _pop(shell).frame_rect().encloses(tag.get_global_rect())
	var error := "tag %s must hold the name %s inside the popover" % [str(tag.size), str(label.get_minimum_size())]
	m[0].free()
	return { "ok": ok, "error": error }


## D-98 / D-99: the popover bond row is compact (word beside the name, a divider per row, a small bar) and shows negative bonds:
## the tier word says it, the marker sits left of centre. The party screen row stays as it was.
static func _t_compact_rows() -> Dictionary:
	var snap := _snap()
	snap["data"]["party_preview"][0]["bonds"] = [
		{ "echo_id": "p1", "name": "Kofi", "tier": -4, "tier_name": "Rival", "strength": -70, "bond_type": "rival" },
		{ "echo_id": "p2", "name": "Yaa", "tier": -1, "tier_name": "Wary", "strength": -15, "bond_type": "neutral" },
		{ "echo_id": "p3", "name": "Ama", "tier": 3, "tier_name": "Trusted", "strength": 55, "bond_type": "friend" },
	]
	var m := _shell(Vector2(1280, 720), snap)
	var shell := m[1] as RealmShell
	_card(shell, "e0").card_pressed.emit("e0")
	StageStopUITests._settle_layout(_pop(shell))
	var rows := (_pop(shell).section_content(0) as BondsSection).rows()
	var words := ["Rival", "Wary", "Trusted"]
	var error := ""
	for i in range(rows.size()):
		var row := rows[i]
		var head := row.get_node("Head") as Control
		var word := row.get_node("%CompactTierLabel") as Label
		var bar := row.get_node("%BondTierBar") as Control
		if not row.vertical or not (row.get_node("%Divider") as Control).visible:
			error = "row %d: compact rows stack and show a divider" % i
		elif word.text != words[i] or not word.visible or row.tier_name() != words[i]:
			error = "row %d: tier word %s, want %s" % [i, word.text, words[i]]
		elif word.get_global_rect().position.y < head.get_global_rect().position.y - 0.5 or word.get_global_rect().end.y > head.get_global_rect().end.y + 0.5:
			error = "row %d: the tier word must sit on the name's line" % i
		elif bar.size.y > 24.0 or (bar.get("tier_name_label") as Label).visible:
			error = "row %d: compact bar is 20 high with no second word, got %s" % [i, str(bar.size)]
		elif row.get_global_rect().position.y > 0.0 and i > 0 and row.get_global_rect().position.y < rows[i - 1].get_global_rect().end.y:
			error = "row %d overlaps the row above" % i
		if error != "":
			break
	# The marker is the one full-alpha cell: left of centre for the negative bonds, right for the friend.
	if error == "":
		for i in range(3):
			var bar2 := rows[i].get_node("%BondTierBar")
			var lit := -1
			for n in range(11):
				var cell := bar2.find_child(["Cell_N5", "Cell_N4", "Cell_N3", "Cell_N2", "Cell_N1", "Cell_0", "Cell_P1", "Cell_P2", "Cell_P3", "Cell_P4", "Cell_P5"][n], true, false) as Control
				if cell.modulate.a > 0.9:
					lit = n
			if (i < 2 and lit >= 5) or (i == 2 and lit <= 5):
				error = "row %d: the marker is on the wrong side (cell %d)" % [i, lit]
	var pr := _pop(shell).frame_rect()
	if error == "" and (pr.size.y > 720.0 * 0.5 or _pop(shell).get_node("%Scroll").get_v_scroll_bar().visible):
		error = "three compact rows must fit half the screen without a scroll bar: %s" % str(pr.size)
	m[0].free()
	return { "ok": error == "", "error": error }


## D-101/D-102: tag and word colour follow the row's side (friend, rival, neither), never the tier number.
static func _t_side_colours() -> Dictionary:
	var cases := [[-70, -4], [-15, -1], [0, 0], [12, 1], [55, 3]]
	var want_type := ["rival", "neutral", "neutral", "neutral", "friend"]
	var rows: Array = []
	for i in range(cases.size()):
		var strength: int = cases[i][0]
		var tier: int = cases[i][1]
		var t := BondService.get_bond_type(strength, {})
		if t != want_type[i]:
			return { "ok": false, "error": "fixture %d: strength %d is %s, want %s" % [i, strength, t, want_type[i]] }
		rows.append({ "echo_id": "p%d" % i, "name": "P%d" % i, "tier": tier, "tier_name": BondService.get_tier_name(tier), "strength": strength, "bond_type": t })
	var friend_tag: Color = BondRow.tag_colour("friend")
	var rival_tag: Color = BondRow.tag_colour("rival")
	var neither_tag: Color = BondRow.tag_colour("neutral")
	if friend_tag == rival_tag or friend_tag == neither_tag or rival_tag == neither_tag:
		return { "ok": false, "error": "three states need three tag colours" }
	if BondRow.word_colour("friend") == BondRow.word_colour("rival") or BondRow.word_colour("neutral") == BondRow.word_colour("rival") or BondRow.word_colour("neutral") == BondRow.word_colour("friend"):
		return { "ok": false, "error": "three states need three word colours" }
	var scene := load("res://ui/components/BondRow.tscn") as PackedScene
	for i in range(rows.size()):
		var m := StageStopUITests._mount(scene)
		var row := m[1] as BondRow
		row.set_compact(true)
		row.set_entry(rows[i])
		var side: String = want_type[i]
		var tag := (row.get_node("%BondNameTag") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
		var word := (row.get_node("%CompactTierLabel") as Label).get_theme_color("font_color")
		var ok_tag := tag.bg_color == BondRow.tag_colour(side)
		var ok_word := word == BondRow.word_colour(side)
		if not ok_tag or not ok_word:
			return StageStopUITests._fail(m, "row %d (tier %d, %s): tag ok %s, word ok %s" % [i, int(rows[i]["tier"]), side, str(ok_tag), str(ok_word)])
		m[0].free()
	return { "ok": true, "error": "" }


static func _lb_rows(entries: Array) -> Array:
	var m := StageStopUITests._mount(load("res://ui/components/BondsSection.tscn") as PackedScene, Vector2i(1280, 720))
	(m[1] as BondsSection).set_entries(entries)
	StageStopUITests._settle_layout(m[1])
	return m


static func _lb_entry(partner: String, bond_type: String, word: String) -> Dictionary:
	var entry := { "echo_id": partner, "name": partner, "tier": 1, "tier_name": "Familiar", "bond_type": bond_type }
	if not word.is_empty():
		entry["left_behind"] = true
		entry["left_behind_word"] = word
	return entry


static func _t_chip_word() -> Dictionary:
	var chip := (load("res://ui/components/LeftBehindChip.tscn") as PackedScene).instantiate() as LeftBehindChip
	var blank := chip.word() == "" and not chip.visible
	chip.free()
	if not blank:
		return { "ok": false, "error": "the chip scene must hold no word and start hidden" }
	var bare := { "echo_id": "b", "name": "Ama", "tier": 1, "tier_name": "Familiar", "bond_type": "friend", "left_behind": true }
	var m := _lb_rows([_lb_entry("Kofi", "friend", "Test word"), bare, _lb_entry("Yaa", "friend", "")])
	var rows := (m[1] as BondsSection).rows()
	var got: Array = []
	for row in rows:
		var c := row.get_node("%LeftBehindChip") as LeftBehindChip
		got.append([c.visible, c.word()])
	if got != [[true, "Test word"], [false, ""], [false, ""]]:
		return StageStopUITests._fail(m, "the chip shows the row's word and nothing without the key: %s" % str(got))
	m[0].free()
	return { "ok": true }


static func _t_chip_sides() -> Dictionary:
	var m := _lb_rows([_lb_entry("Kofi", "friend", "Test word"), _lb_entry("Ama", "rival", "Test word"), _lb_entry("Yaa", "neutral", "Test word"), _lb_entry("Efua", "rival", "")])
	var got: Array = []
	for row in (m[1] as BondsSection).rows():
		got.append([row.left_behind_shown(), row.accessibility_name])
	var want := [[true, "Kofi, Familiar, Test word"], [true, "Ama, Familiar, Test word"], [true, "Yaa, Familiar, Test word"], [false, "Efua, Familiar"]]
	if got != want:
		return StageStopUITests._fail(m, "chip on every side, and the accessible name: %s" % str(got))
	m[0].free()
	return { "ok": true }


## The party detail panel is about 360 wide: no row, with or without the chip, may need more than the 326 tier bar, and the coloured tag must hold the whole name.
static func _t_chip_fits() -> Dictionary:
	var entries: Array = []
	for word in ["Test word", ""]:
		for side in ["friend", "rival", "neutral"]:
			entries.append(_lb_entry("Emmanuel Agyapong", side, word))
			entries.append(_lb_entry("Yaa", side, word))
	var m := _lb_rows(entries)
	for row in (m[1] as BondsSection).rows():
		var tag := row.get_node("%BondNameTag") as Control
		var label := row.get_node("%BondEchoNameLabel") as Label
		var need := row.get_combined_minimum_size().x
		if not row.vertical or need > 340.0 or tag.size.x < label.get_minimum_size().x or tag.size.y < 28.0:
			return StageStopUITests._fail(m, "%s: vertical %s, min width %.0f (limit 340), tag %s for name %s" % [row.accessibility_name, str(row.vertical), need, str(tag.size), str(label.get_minimum_size())])
	m[0].free()
	return { "ok": true }


static func _t_chip_shared() -> Dictionary:
	var row := (load("res://ui/components/BondRow.tscn") as PackedScene).instantiate()
	var sanctum := (load("res://ui/screens/sanctum/SanctumScreen.tscn") as PackedScene).instantiate()
	var a := row.find_child("LeftBehindChip", true, false)
	var b := sanctum.find_child("BondEntryTemplate", true, false).find_child("LeftBehindChip", true, false)
	var want := "res://ui/components/LeftBehindChip.tscn"
	var ok: bool = a != null and b != null and a.scene_file_path == want and b.scene_file_path == want
	row.free()
	sanctum.free()
	return { "ok": ok, "error": "BondRow and the drawer row must instance LeftBehindChip.tscn" }


## D-162: the popover bar is the card's grey bar, and "HP n/m" reads on the filled and the empty part.
static func _t_grey_bar() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap())
	var shell := m[1] as RealmShell
	var card := _card(shell, "e0")
	card.card_pressed.emit("e0")
	var bar := _pop(shell).get_node("%HpBar") as ProgressBar
	var label := _pop(shell).get_node("%HpLabel") as Label
	var back := (bar.get_theme_stylebox("background") as StyleBoxFlat).bg_color
	var fill := (bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	var card_fill := (card.hp_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	var want_back := (load("res://ui/components/EchoCardDarkHpBack.tres") as StyleBoxFlat).bg_color
	if back != want_back or fill != card_fill or bar.fill_mode != card.hp_bar.fill_mode or label.get_theme_font("font") != card.hp_label.get_theme_font("font"):
		return StageStopUITests._fail(m, "the popover bar must look as the card bar: back %s fill %s" % [str(back), str(fill)])
	var ink := label.get_theme_color("font_color")
	var filled := back.lerp(Color(fill, 1.0), fill.a)
	if back.a < 1.0 or ResolveBondUITests._contrast(ink, back) < 4.5 or ResolveBondUITests._contrast(ink, filled) < 4.5:
		return StageStopUITests._fail(m, "health text contrast %.2f on empty, %.2f on filled" % [ResolveBondUITests._contrast(ink, back), ResolveBondUITests._contrast(ink, filled)])
	m[0].free()
	return { "ok": true }


static func _send(vp: Viewport, code: Key) -> void:
	vp.push_input(_key(code, true))
	vp.push_input(_key(code, false))


## Mockup v4: the fill starts at the left, so the missing health is on the right. Card (party, ally, spirit) and popover.
static func _t_bar_side() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap())
	var shell := m[1] as RealmShell
	var card := _card(shell, "e0")
	var actor := { "id": "e0", "name": "Echo 0", "emotional_status": "grounded", "hp": 7, "max_hp": 10 }
	var bad: Array = []
	for setup: String in ["setup", "setup_ally", "setup_spirit"]:
		if setup == "setup_spirit":
			card.setup_spirit(actor, "")
		else:
			card.call(setup, actor)
		if not _fills_from_left(card.hp_bar):
			bad.append("card %s: fill_mode %d, %s of %s" % [setup, card.hp_bar.fill_mode, str(card.hp_bar.value), str(card.hp_bar.max_value)])
	card.setup(actor)
	var pop := _pop(shell)
	pop.begin({ "name": "Echo 0", "hp": 7, "max_hp": 10, "status": "grounded" })
	var bar := pop.get_node("%HpBar") as ProgressBar
	if not _fills_from_left(bar):
		bad.append("popover: fill_mode %d, %s of %s" % [bar.fill_mode, str(bar.value), str(bar.max_value)])
	if not bad.is_empty():
		return StageStopUITests._fail(m, "; ".join(bad))
	m[0].free()
	return { "ok": true }


static func _fills_from_left(bar: ProgressBar) -> bool:
	return bar.fill_mode == ProgressBar.FILL_BEGIN_TO_END and not bar.is_layout_rtl() and is_equal_approx(bar.value / bar.max_value, 0.7)


static func _t_keyboard_scroll() -> Dictionary:
	var snap := _snap()
	var many: Array = []
	for i in range(30):
		many.append({ "echo_id": "p%d" % i, "name": "Partner %d" % i, "tier": 3, "tier_name": "Trusted", "strength": 55, "bond_type": "friend" })
	(snap["data"]["party_preview"] as Array)[0]["bonds"] = many
	var m := _shell(Vector2(1280, 720), snap)
	var shell := m[1] as RealmShell
	var vp := m[0] as Viewport
	var pop := _pop(shell)
	var close := pop.close_button()
	_card(shell, "e0").card_pressed.emit("e0")
	StageStopUITests._settle_layout(shell)
	pop.callv("_place", pop.get("_last_place"))
	StageStopUITests._settle_layout(shell)
	var scroll := pop.get_node("%Scroll") as KeyboardScroll
	if not scroll.can_scroll() or scroll.focus_mode != Control.FOCUS_ALL:
		return StageStopUITests._fail(m, "a list with more below must take focus: max %s page %s" % [str(scroll.get_v_scroll_bar().max_value), str(scroll.get_v_scroll_bar().page)])
	var ring := scroll.get_theme_stylebox("focus") as StyleBoxFlat
	if scroll.draw_focus_border or ring == null or ring.border_width_left < 2 or ring.border_color.a < 1.0 or ring.get_minimum_size() != Vector2.ZERO:
		return StageStopUITests._fail(m, "the ring is visible, takes no room, and is off until the list has focus")
	if vp.gui_get_focus_owner() != close or close.get_node(close.focus_next) != scroll:
		return StageStopUITests._fail(m, "focus starts on close, and Tab goes to the list")
	_send(vp, KEY_TAB)
	if vp.gui_get_focus_owner() != scroll:
		return StageStopUITests._fail(m, "Tab must reach the list")
	if not scroll.draw_focus_border:
		return StageStopUITests._fail(m, "the focused list needs a visible ring")
	_send(vp, KEY_DOWN)
	var line := scroll.scroll_vertical
	_send(vp, KEY_PAGEDOWN)
	var paged := scroll.scroll_vertical
	_send(vp, KEY_UP)
	var up := scroll.scroll_vertical
	_send(vp, KEY_PAGEUP)
	if line <= 0 or paged - line <= line or up >= paged or scroll.scroll_vertical >= up or vp.gui_get_focus_owner() != scroll:
		return StageStopUITests._fail(m, "arrows and pages must scroll: %d %d %d %d" % [line, paged, up, scroll.scroll_vertical])
	_send(vp, KEY_TAB)
	if vp.gui_get_focus_owner() != close or scroll.draw_focus_border:
		return StageStopUITests._fail(m, "Tab returns to close: no trap, and no ring left behind")
	var blocked := _drag_blockers(scroll)
	if not blocked.is_empty():
		return StageStopUITests._fail(m, "these stop a finger drag: %s" % str(blocked))
	_send(vp, KEY_TAB)
	_send(vp, KEY_ESCAPE)
	if pop.is_open():
		return StageStopUITests._fail(m, "Escape closes from the list")
	m[0].free()
	var short := _shell(Vector2(1280, 720), _snap({}))
	var short_shell := short[1] as RealmShell
	_card(short_shell, "e0").card_pressed.emit("e0")
	StageStopUITests._settle_layout(short_shell)
	var small := _pop(short_shell).get_node("%Scroll") as KeyboardScroll
	if small.focus_mode != Control.FOCUS_NONE or _pop(short_shell).close_button().focus_next != NodePath("."):
		return StageStopUITests._fail(short, "with nothing to scroll the list takes no focus: max %s page %s" % [str(small.get_v_scroll_bar().max_value), str(small.get_v_scroll_bar().page)])
	short[0].free()
	return { "ok": true }


## D-162: nothing on the Sanctum drawer's Bonds tab is wider than the page, with the scroll bar shown.
static func _t_drawer_fits() -> Dictionary:
	var rows: Array = []
	for r in [["Kwabena Ofori-Atta", -2, "rival", true], ["Yaa", 1, "neutral", false], ["Philomena Acheampong", 3, "friend", true]]:
		var row := { "echo_id": str(r[0]), "name": r[0], "tier": r[1], "tier_name": BondService.get_tier_name(r[1]), "strength": 0, "bond_type": r[2] }
		if r[3]:
			row["left_behind_word"] = BondService.left_behind_words()["chip"]
		rows.append(row)
	var echo := { "id": "e0", "name": "Sena", "emotional_status": "grounded", "stats": {}, "bond_entries": rows }
	var snap := { "type": "flow.sanctum", "meta": { "t": 1 }, "data": { "echo_detail_roster": [echo] }, "actions": {} }
	for size: Vector2 in [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]:
		var m := StageStopUITests._mount(load("res://ui/screens/sanctum/SanctumScreen.tscn"), Vector2i(size))
		var screen := m[1] as SanctumScreen
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })
		screen.set_snapshot(snap)
		screen.open_echo_detail("e0")
		screen.call("_on_tab_selected", "bonds")
		StageStopUITests._settle_layout(screen)
		var scroll := screen.get_node("%DetailPagesScroll") as ScrollContainer
		var page := screen.get_node("%BondsPage") as Control
		var room := scroll.size.x - scroll.get_v_scroll_bar().get_combined_minimum_size().x
		if not page.is_visible_in_tree() or page.get_combined_minimum_size().x > room + 0.5:
			return StageStopUITests._fail(m, "at %s: the Bonds page needs %s, the page has %s" % [str(size), str(page.get_combined_minimum_size().x), str(room)])
		var view := scroll.get_global_rect()
		for c: Node in page.find_children("*", "Control", true, false):
			var control := c as Control
			if not control.is_visible_in_tree():
				continue
			var rect := control.get_global_rect()
			if rect.position.x < view.position.x - 0.5 or rect.end.x > view.position.x + room + 0.5:
				return StageStopUITests._fail(m, "at %s: %s is cut: %s in %s" % [str(size), control.name, str(rect), str(view)])
		m[0].free()
	return { "ok": true }
