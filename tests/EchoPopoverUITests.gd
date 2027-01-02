class_name EchoPopoverUITests extends TestSuite

## V2-BOND-004 D0d-UI: the bond tags on the Echo card (B1) and the general Echo popover (A1). The popover is an overlay: it moves nothing.
## Names and lines below are test strings only.

const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const BondRowScene := preload("res://ui/components/BondRow.tscn")
const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]
const BASE_SIZE := Vector2(1280, 720)
const CHIP_PATH := "res://ui/components/LeftBehindChip.tscn"
const TIER_CELLS: Array[String] = ["Cell_N5", "Cell_N4", "Cell_N3", "Cell_N2", "Cell_N1", "Cell_0", "Cell_P1", "Cell_P2", "Cell_P3", "Cell_P4", "Cell_P5"]


static func register(runner: CoreTestRunner) -> void:
	TestSuite.add(runner, "echo_popover_ui", EchoPopoverUITests)


# ---- Static helpers that other suites call ----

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


static func _send(vp: Viewport, code: Key) -> void:
	vp.push_input(_key(code, true))
	vp.push_input(_key(code, false))


# ---- Snapshot fixtures ----

static func _bond(id: String, partner: String, tier: int, tier_name: String, strength: int, type: String) -> Dictionary:
	return { "echo_id": id, "name": partner, "tier": tier, "tier_name": tier_name, "strength": strength, "bond_type": type }


static func _bonds() -> Array:
	var ama := _bond("p2", "Ama", 3, "Trusted", 55, "friend")
	ama.merge({ "left_behind": true, "left_behind_word": BondService.left_behind_words()["chip"] })
	return [_bond("p1", "Kofi", -2, "Tense", -40, "rival"), ama]


## bond_levels as core builds it for Trusted friends and Tense rivals, or with other level names.
static func _levels(tags: Dictionary, friend_name: String = BondService.TIER_NAMES[8], rival_name: String = BondService.TIER_NAMES[3]) -> Array:
	var out: Array = []
	for side: Array in [["friend", friend_name], ["rival", rival_name]]:
		if tags.has(side[0]):
			out.append({ "tier_name": side[1], "count": tags[side[0]] })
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
			row["bond_levels"] = _levels(row["bond_tags"], "pal", "foe")


static func _lb_entry(partner: String, bond_type: String, word: String) -> Dictionary:
	var entry := { "echo_id": partner, "name": partner, "tier": 1, "tier_name": "Familiar", "bond_type": bond_type }
	if not word.is_empty():
		entry["left_behind"] = true
		entry["left_behind_word"] = word
	return entry


# ---- Screen helpers ----

func _shell(size: Vector2, snap: Dictionary) -> RealmShell:
	var shell := mount(RealmShellScene, Vector2i(size)) as RealmShell
	_layout(shell, size)
	shell.set_snapshot(snap)
	_settle(shell)
	return shell


## Frees a mounted screen before the end of the test, for tests that mount in a loop.
func _drop(screen: Node) -> void:
	var viewport := screen.get_viewport()
	_owned.erase(viewport)
	viewport.free()


func _lb_rows(entries: Array) -> Array[BondRow]:
	var section := mount(load("res://ui/components/BondsSection.tscn")) as BondsSection
	section.set_entries(entries)
	_settle(section)
	return section.rows()


static func _settle(screen: Control) -> void:
	StageStopUITests._settle_layout(screen)


static func _layout(shell: RealmShell, size: Vector2) -> void:
	shell.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })


static func _card(shell: Node, id: String) -> EchoCardItem:
	return shell.call("_card_for_id", id) as EchoCardItem


static func _pop(shell: Node) -> EchoPopover:
	return shell.get_node("%EchoPopover") as EchoPopover


static func _tap(shell: Node, id: String) -> void:
	_card(shell, id).card_pressed.emit(id)


static func _rows(shell: Node) -> Array[BondRow]:
	return (_pop(shell).section_content(0) as BondsSection).rows()


static func _ctl(root: Node, unique_name: String) -> Control:
	return root.get_node("%" + unique_name) as Control


static func _label(root: Node, unique_name: String) -> String:
	return (root.get_node("%" + unique_name) as Label).text


static func _word_fits(card: EchoCardItem) -> bool:
	var font := card.status_label.get_theme_font("font")
	var px := card.status_label.get_theme_font_size("font_size")
	return font.get_string_size(card.status_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= card.status_label.size.x + 0.5


static func _fills_from_left(bar: ProgressBar) -> bool:
	return bar.fill_mode == ProgressBar.FILL_BEGIN_TO_END and not bar.is_layout_rtl() and is_equal_approx(bar.value / bar.max_value, 0.7)


# ---- Card tags and pills ----

## A card of 240 or more holds a short word and both tags; a narrower card drops both together (see the yield test for 176).
func t_tags_follow_bond_tags_and_keep_the_card_size_three_sizes() -> Dictionary:
	for size in SIZES:
		var at := "at %s: " % str(size)
		var snap := _snap({ 0: { "friend": 2, "rival": 1 }, 1: { "friend": 1 } })
		snap["data"]["party_preview"][0]["emotional_status"] = "whole"
		var shell := _shell(size, snap)
		var a := _card(shell, "e0")
		var b := _card(shell, "e1")
		var near_none := _snap({})
		near_none["data"]["party_preview"][0]["emotional_status"] = "whole"
		var base := _shell(size, near_none)
		var base_card := _card(base, "e0")
		var wide := a.size.x >= 240.0
		eq(at + "friend tag, card %s" % a.size.x, _ctl(a, "FriendTag").visible, wide)
		eq(at + "rival tag, card %s" % a.size.x, _ctl(a, "RivalTag").visible, wide)
		eq(at + "friend count", _label(a, "FriendTagLabel"), "2")
		eq(at + "rival count", _label(a, "RivalTagLabel"), "1")
		eq(at + "the tooltip keeps the counts when the tags drop", a.tooltip_text, _said(2, 1))
		yes(at + "the accessible name keeps the counts: '%s'" % a.accessibility_name, a.accessibility_name.contains(_said(2, 1)))
		yes(at + "a key only for a count above 0", not _ctl(b, "RivalTag").visible and _ctl(b, "FriendTag").visible and b.tooltip_text == _said(1, 0))
		yes(at + "a card with no bond_tags shows none", not _ctl(_card(shell, "e2"), "BondTags").visible)
		yes(at + "tags changed the card size %s -> %s (the card is 76 high)" % [str(base_card.size), str(a.size)],
			absf(a.size.x - base_card.size.x) <= 0.5 and absf(a.size.y - base_card.size.y) <= 0.5 and absf(a.size.y - 76.0) <= 0.5)
		var rect := a.get_global_rect()
		var tags := _ctl(a, "BondTags").get_global_rect()
		var hp := (a.hp_bar as Control).get_global_rect()
		yes(at + "tags must stay inside the card, off the health bar and off the word: %s %s %s" % [str(rect), str(tags), str(hp)],
			rect.encloses(tags) and not tags.intersects(hp) and not tags.intersects(a.status_label.get_global_rect()))
		yes(at + "health bar hidden", hp.size.x > 0.0 and a.hp_bar.visible)
		eq(at + "tag text size", (a.get_node("%FriendTagLabel") as Label).get_theme_font_size("font_size"), 14)
		_drop(shell)
		_drop(base)
	return done()


func t_tags_hidden_by_the_pill_rule() -> Dictionary:
	var card := _card(_shell(BASE_SIZE, _snap()), "e0")
	var tags := _ctl(card, "BondTags")
	yes("tags must show with no pill", tags.visible)
	for kind in ["out", "needs_help"]:
		card.set_pill(kind)
		yes("pill %s must hide the tags" % kind, not tags.visible and EchoCardItem.tags_hidden_by_pill(kind))
	card.set_pill("")
	yes("no pill must show the tags again", tags.visible and not EchoCardItem.tags_hidden_by_pill(""))
	return done()


## Every status word, at every size, with both tags, the Needs help pill and the Out pill: the word is whole and the card is 76 high.
func t_status_word_is_never_cut_and_tags_and_pills_yield_three_sizes() -> Dictionary:
	for size in SIZES:
		for status: String in EmotionPresentation.STATUSES:
			var snap := _snap({ 0: { "friend": 3, "rival": 2 } })
			var first: Dictionary = snap["data"]["party_preview"][0]
			first["emotional_status"] = status
			first["name"] = "Emmanuel Agyapong"
			var shell := _shell(size, snap)
			var card := _card(shell, "e0")
			for width: float in [176.0, 240.0, 280.0]:
				for kind: String in ["", "needs_help", "out"]:
					card.custom_minimum_size.x = width
					card.set_pill(kind)
					_settle(shell)
					_check_yield(card, kind, "at %s, %s, width %s, pill '%s' (card %s): " % [str(size), status, str(width), kind, str(card.size)])
			_drop(shell)
	return done()


func _check_yield(card: EchoCardItem, kind: String, tag: String) -> void:
	yes(tag + "the status word must show whole beside the pills and tags, width %s" % card.status_label.size.x,
		_word_fits(card) and card.status_label.visible)
	yes(tag + "the card keeps its width and its 76 height",
		absf(card.size.y - 76.0) <= 0.5 and absf(card.size.x - card.custom_minimum_size.x) <= 0.5)
	var friend := _ctl(card, "FriendTag")
	var rival := _ctl(card, "RivalTag")
	eq(tag + "friend and rival are equal: both show or both drop", rival.visible, friend.visible)
	eq(tag + "the tooltip keeps the counts", card.tooltip_text, _said(3, 2))
	yes(tag + "the accessible name keeps the counts: '%s'" % card.accessibility_name, card.accessibility_name.contains(_said(3, 2)))
	if EchoCardItem.tags_hidden_by_pill(kind):
		yes(tag + "a pill hides the tags", not friend.visible and not rival.visible)
	var row := _ctl(card, "StatusRow")
	for item: Control in [friend, rival, _ctl(card, "HelpPill"), _ctl(card, "OutPill")]:
		if item.visible:
			yes(tag + "%s must sit whole inside the row, off the word: %s in %s" % [item.name, str(item.get_global_rect()), str(row.get_global_rect())],
				row.get_global_rect().grow(0.5).encloses(item.get_global_rect())
				and not item.get_global_rect().intersects(card.status_label.get_global_rect().grow(-0.5)))
	var name_pill := _ctl(card, "HelpPillName")
	if name_pill.visible:
		var name_row := _ctl(card, "NameRow")
		yes(tag + "the name-row pill must be alone, on its row, off the name: %s in %s" % [str(name_pill.get_global_rect()), str(name_row.get_global_rect())],
			not _ctl(card, "HelpPill").visible and kind == "needs_help"
			and name_row.get_global_rect().grow(0.5).encloses(name_pill.get_global_rect())
			and not name_pill.get_global_rect().intersects(card.name_label.get_global_rect().grow(-0.5)))
	if kind == "out":
		yes(tag + "the Out pill keeps its place with its word",
			_ctl(card, "OutPill").visible and _ctl(card, "OutPillLabel").is_visible_in_tree())
	if kind == "needs_help" and card.size.x >= 280.0:
		yes(tag + "a wide card shows the Needs help pill", _ctl(card, "HelpPill").visible)


## Order of yields at a tight card: beside the word, on the name row (the name keeps its first whole word), dropped.
## Moving the pill moves nothing else: the health bar, the portrait and the next card keep their rects.
func t_needs_help_pill_goes_beside_the_word_then_to_the_name_row_then_drops() -> Dictionary:
	var names := ["Efua", "Ekow Boateng", "Emmanuel Agyapong", "Adwoaa Kwarteng"]
	var want_176 := ["name", "name", "drop", "drop"]
	for status: String in EmotionPresentation.STATUSES:
		var snap := _snap({})
		var first: Dictionary = snap["data"]["party_preview"][0]
		first["emotional_status"] = status
		var shell := _shell(BASE_SIZE, snap)
		var card := _card(shell, "e0")
		var next := _card(shell, "e1")
		for width: float in [176.0, 280.0]:
			card.custom_minimum_size.x = width
			for i in names.size():
				var tag := "%s, %s, width %s: " % [status, names[i], str(width)]
				card.setup(first.merged({ "name": names[i] }, true))
				card.set_pill("")
				_settle(shell)
				var hp_before := card.hp_bar.get_global_rect()
				var portrait_before := _ctl(card, "PortraitPanel").get_global_rect()
				var next_before := next.get_global_rect()
				card.set_pill("needs_help")
				_settle(shell)
				var on_name := _ctl(card, "HelpPillName").visible
				var got := "word" if _ctl(card, "HelpPill").visible else ("name" if on_name else "drop")
				var want: String = "word" if width >= 280.0 else want_176[i]
				eq(tag + "pill place", got, want)
				yes(tag + "the word stays whole, label width %s" % card.status_label.size.x, _word_fits(card))
				yes(tag + "the card stays 76 high, got %s (name row %s, pill %s, status row %s)" % [str(card.size.y), str(_ctl(card, "NameRow").size.y), str(_ctl(card, "HelpPillName").get_combined_minimum_size().y), str(_ctl(card, "StatusRow").size.y)],
					absf(card.size.y - 76.0) <= 0.5)
				if on_name:
					yes(tag + "the name keeps its first whole word and the full name: '%s'" % card.name_label.text,
						card.name_label.text.split(" ")[0] == names[i].split(" ")[0] and card.display_name() == names[i])
				yes(tag + "moving the pill must move nothing else",
					card.hp_bar.get_global_rect() == hp_before and _ctl(card, "PortraitPanel").get_global_rect() == portrait_before
					and next.get_global_rect() == next_before)
		_drop(shell)
	return done()


func t_long_names_shorten_by_whole_word_and_keep_the_full_name() -> Dictionary:
	var names := ["Emmanuel Agyapong", "Ewurabena Boadu Nyarko", "Kofi"]
	for size in SIZES:
		var at := "at %s: " % str(size)
		var snap := _snap({})
		for i in names.size():
			snap["data"]["party_preview"][i]["name"] = names[i]
		var shell := _shell(size, snap)
		for i in names.size():
			var card := _card(shell, "e%d" % i)
			var shown := card.name_label.text
			var full: PackedStringArray = names[i].split(" ")
			var got := shown.split(" ")
			yes(at + "the name keeps its words and its first word whole: '%s' / '%s'" % [shown, card.display_name()],
				card.display_name() == names[i] and got.size() == full.size() and got[0] == full[0])
			for k in mini(got.size(), full.size()):
				yes(at + "a word is whole or an initial, never cut: '%s'" % shown,
					got[k] == full[k] or (got[k] == full[k].substr(0, 1) + "." and k > 0))
			var px := card.name_label.get_theme_font_size("font_size")
			var width := card.name_label.get_theme_font("font").get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			if width > card.name_label.size.x + 0.5 and got.size() > 1:
				eq(at + "a name that does not fit must shorten to initials first: '%s'" % shown, got[1], full[1].substr(0, 1) + ".")
			eq(at + "a shortened name carries the full name as its tooltip: '%s'" % shown, card.name_label.tooltip_text == names[i], shown != names[i])
		_drop(shell)
	return done()


func t_mid_only_bonds_show_no_tag_and_a_rival_alone_shows_its_word() -> Dictionary:
	var snap := _snap({ 0: { "friend": 1 }, 1: { "rival": 2 } })
	snap["data"]["party_preview"][2]["bonds"] = [
		_bond("e0", "Yaa", 1, "Familiar", 12, "neutral"),
		_bond("e1", "Kofi", -1, "Wary", -9, "neutral")]
	var shell := _shell(BASE_SIZE, snap)
	var mid := _card(shell, "e2")
	for part in ["BondTags", "FriendTag", "RivalTag"]:
		yes("Familiar and Wary are neither side: no %s" % part, not _ctl(mid, part).visible)
	var rival := _card(shell, "e1")
	yes("a rival alone has no friend tag", not _ctl(rival, "FriendTag").visible)
	yes("a rival alone shows its tag", _ctl(rival, "RivalTag").visible)
	eq("rival count", _label(rival, "RivalTagLabel"), "2")
	eq("rival words", rival.tooltip_text, _said(0, 2))
	return done()


## At the 176 floor a card with a friend count alone and one with a rival count alone both show their tag beside "Whole" or "Grounded";
## the card that holds both shows both beside the short "Whole" (icon chips, D-107) and neither beside "Grounded": they are equal, so they drop together.
func t_one_side_alone_shows_when_both_would_not_fit_at_the_floor() -> Dictionary:
	var snap := _snap({ 0: { "friend": 1 }, 1: { "rival": 1 }, 2: { "friend": 1, "rival": 1 } })
	for row: Dictionary in snap["data"]["party_preview"]:
		row["emotional_status"] = "grounded"
	var shell := _shell(BASE_SIZE, snap)
	var want := { "e0": [true, false], "e1": [false, true], "e2": [false, false] }
	for id: String in want:
		_card(shell, id).custom_minimum_size.x = 176.0
	_settle(shell)
	for id: String in want:
		var card := _card(shell, id)
		eq("%s at 176: friend/rival visible" % id, [_ctl(card, "FriendTag").visible, _ctl(card, "RivalTag").visible], want[id])
	return done()


## D-107: a chip is an icon and a count. The shapes differ (heart, crossed swords), so colour is not the only cue; the words
## (from the snapshot) stay in the tooltip and the accessible name.
func t_icon_chips_heart_and_swords_with_counts_words_in_the_tooltip() -> Dictionary:
	var snap := _snap({ 0: { "friend": 2, "rival": 1 }, 1: { "friend": 1 }, 2: { "rival": 3 } })
	snap["data"]["party_preview"].append({ "id": "e3", "name": "Echo 3", "hp": 10, "max_hp": 12, "rank": 1, "calling_origin": "x", "emotional_status": "whole",
		"bonds": [_bond("e0", "Yaa", 1, "Familiar", 12, "neutral")] })
	_odd_levels(snap)
	var shell := _shell(BASE_SIZE, snap)
	var a := _card(shell, "e0")
	var friend_tex := (a.get_node("%FriendTagIcon") as TextureRect).texture
	var rival_tex := (a.get_node("%RivalTagIcon") as TextureRect).texture
	if friend_tex == null or rival_tex == null:
		yes("the chips carry the heart and the swords icons", false)
		return done()
	eq("friend icon", friend_tex.resource_path.get_file(), "icon_bond_friend.svg")
	eq("rival icon", rival_tex.resource_path.get_file(), "icon_bond_rival.svg")
	# id, friend shown, rival shown, friend count, rival count, words
	var cases := [
		["e0", true, true, "2", "1", "2 pal, 1 foe"],
		["e1", true, false, "1", "", "1 pal"],
		["e2", false, true, "", "3", "3 foe"],
		["e3", false, false, "", "", ""],
	]
	for case: Array in cases:
		var card := _card(shell, case[0])
		var at := card.display_name() + ": "
		var friend := _ctl(card, "FriendTag")
		eq(at + "friend tag", friend.visible, case[1])
		eq(at + "rival tag", _ctl(card, "RivalTag").visible, case[2])
		eq(at + "tooltip", card.tooltip_text, case[5])
		if case[1]:
			eq(at + "friend count", _label(card, "FriendTagLabel"), case[3])
			yes(at + "the friend chip is an icon and a count, under 40 wide: %s" % friend.size.x,
				_ctl(card, "FriendTagIcon").is_visible_in_tree() and friend.size.x <= 40.0)
		if case[2]:
			eq(at + "rival count", _label(card, "RivalTagLabel"), case[4])
		if not case[5].is_empty():
			yes(at + "the accessible name carries the words: '%s'" % card.accessibility_name, card.accessibility_name.contains(case[5]))
	return done()


func t_tag_words_come_from_the_snapshot() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://ui/components/EchoCardItem.gd")
	src += FileAccess.get_file_as_string("res://ui/components/BondChoiceBar.gd")
	for word: String in BondService.TIER_NAMES:
		yes("level names must not be typed in ui/: %s" % word, not src.contains("\"%s\"" % word))
	var snap := _snap({ 0: { "friend": 2, "rival": 1 }, 1: { "friend": 1, "rival": 2 } })
	_odd_levels(snap)
	var shell := _shell(BASE_SIZE, snap)
	eq("the tag words must come from data.party_preview[].bond_levels",
		_card(shell, "e0").tooltip_text + "|" + _card(shell, "e1").tooltip_text, "2 pal, 1 foe|1 pal, 2 foe")
	return done()


# ---- Popover ----

func t_opens_on_tap_and_on_enter_with_the_snapshot_rows() -> Dictionary:
	var shell := _shell(BASE_SIZE, _snap())
	var vp := shell.get_viewport()
	var pop := _pop(shell)
	var card := _card(shell, "e0")
	_tap(shell, "e0")
	yes("tap must open the popover with name and health", pop.is_open() and pop.header_name() == "Echo 0" and pop.hp_text() == "10/12")
	eq("Bonds must be the first section", pop.section_titles(), ["Bonds"])
	var rows := _rows(shell)
	var want := _bonds()
	eq("row count", rows.size(), want.size())
	for i in mini(rows.size(), want.size()):
		eq("row %d name" % i, rows[i].name_text(), str(want[i]["name"]))
		eq("row %d tier" % i, rows[i].tier_name(), str(want[i]["tier_name"]))
		eq("row %d left-behind chip" % i, rows[i].left_behind_shown(), want[i].has("left_behind_word"))
	eq("focus must move into the popover", vp.gui_get_focus_owner(), pop.close_button())
	pop.hide_now()
	card.grab_focus()
	_send(vp, KEY_ENTER)
	yes("Enter on the focused card must open it", pop.is_open())
	return done()


func t_sections_api_is_generic() -> Dictionary:
	var src := FileAccess.get_file_as_string("res://ui/components/EchoPopover.gd").to_lower()
	yes("EchoPopover.gd must hold no bond logic", not src.contains("bond"))
	var dummy := own(Label.new()) as Label
	dummy.text = "Dummy content"
	var shell := _shell(BASE_SIZE, _snap())
	var pop := _pop(shell)
	_tap(shell, "e0")
	pop.add_section("Dummy", dummy)
	eq("a second section must be added after the first", pop.section_titles(), ["Bonds", "Dummy"])
	eq("the second section holds the added content", pop.section_content(1), dummy)
	return done()


func t_closes_on_outside_tap_escape_card_tap_and_close_button_focus_returns() -> Dictionary:
	var shell := _shell(BASE_SIZE, _snap())
	var vp := shell.get_viewport()
	var pop := _pop(shell)
	var card := _card(shell, "e0")
	_tap(shell, "e0")
	_press_at(vp, Vector2(20, 120))
	yes("a press outside must close it", not pop.is_open())
	eq("focus must return to the card", vp.gui_get_focus_owner(), card)
	_tap(shell, "e0")
	_send(vp, KEY_ESCAPE)
	yes("Escape must close it and return focus", not pop.is_open() and vp.gui_get_focus_owner() == card)
	_tap(shell, "e0")
	_tap(shell, "e0")
	yes("a second tap on the card must close it", not pop.is_open())
	_tap(shell, "e0")
	_press_at(vp, card.get_global_rect().get_center())
	yes("a press on its own card is left to the card tap", pop.is_open())
	pop.close_button().pressed.emit()
	yes("the close button must close it and return focus", not pop.is_open() and vp.gui_get_focus_owner() == card)
	yes("card missing", _card(shell, "e2") != null)
	return done()


func t_one_at_a_time() -> Dictionary:
	var shell := _shell(BASE_SIZE, _snap({ 0: { "friend": 1 }, 1: { "rival": 1 } }))
	var pop := _pop(shell)
	_tap(shell, "e0")
	_tap(shell, "e1")
	var count := shell.find_children("*", "EchoPopover", true, false).size()
	yes("one popover, now for Echo 1: count %d name %s" % [count, pop.header_name()], count == 1 and pop.is_open() and pop.header_name() == "Echo 1")
	return done()


## Five Echoes at 960x540 scroll. A real scroll closes an Echo's popover and gives its card focus. A partly visible card, a
## snapshot refresh, a layout that pulls the position back, and the party card keep it open.
## Mutations: drop the value_changed connect (stays open); close on every value change (the layout closes it); close on
## _fill_popover or on open (the partly visible card closes); drop the party card condition -> red.
func t_closes_when_the_party_bar_scrolls_and_only_then() -> Dictionary:
	var size := Vector2(960, 540)
	var snap := StageStopUITests._party_snap("capacity_spent", "", 5)
	var shell := _shell(size, snap)
	var scroll := shell.get_node("%EchoBarScroll") as ScrollContainer
	var bar := scroll.get_h_scroll_bar()
	var end := int(bar.max_value - bar.page)
	if end < 2:
		yes("five Echoes must scroll at 960x540: max %s page %s" % [str(bar.max_value), str(bar.page)], false)
		return done()
	var cards := StageStopUITests._cards(shell)
	var pop := _pop(shell)
	var partly := cards.back() as EchoCardItem
	shell.call("_toggle_popover", partly)
	_settle(shell)
	yes("a popover on a partly visible card stays open", pop.is_open() and partly.get_global_rect().end.x > scroll.get_global_rect().end.x)
	scroll.scroll_horizontal = end
	yes("a scroll closes the popover and focus returns to its card", not pop.is_open() and shell.get_viewport().gui_get_focus_owner() == partly)
	shell.call("_toggle_popover", cards[2])
	shell.set_snapshot(snap)
	_settle(shell)
	yes("a snapshot refresh keeps the popover open", pop.is_open())
	# The wider window has no room to scroll, so the position goes back to 0.
	_layout(shell, BASE_SIZE)
	_settle(shell)
	yes("a layout refresh keeps the popover open, scroll %d" % scroll.scroll_horizontal, scroll.scroll_horizontal == 0 and pop.is_open())
	pop.hide_now()
	_layout(shell, size)
	_settle(shell)
	shell.call("_toggle_popover", shell.get_node("%PartyCard"))
	scroll.scroll_horizontal = 1
	yes("the party card does not scroll, so its popover stays open", scroll.scroll_horizontal == 1 and pop.is_open())
	return done()


func t_nothing_moves_and_it_sits_above_its_card_three_sizes() -> Dictionary:
	for size in SIZES:
		var at := "at %s: " % str(size)
		var shell := _shell(size, _snap())
		var none := CardBarkUITests._layout_state(shell, size)
		var card := _card(shell, "e0")
		shell.call("_toggle_popover", card)
		_settle(shell)
		var pop := _pop(shell)
		var during := CardBarkUITests._layout_state(shell, size)
		for k in none:
			eq(at + "%s moved with the popover" % k, during[k], none[k])
		var rect := pop.shown_rect()
		var safe: Rect2 = shell.get("_safe_rect")
		yes(at + "popover %s leaves the safe area %s" % [str(rect), str(safe)], safe.grow(0.5).encloses(rect))
		yes(at + "popover must sit above its own card",
			rect.end.y <= card.get_global_rect().position.y + 0.5 and not rect.intersects(card.get_global_rect()))
		pop.close_button().pressed.emit()
		pop.hide_now()
		var after := CardBarkUITests._layout_state(shell, size)
		for k in none:
			eq(at + "%s did not return" % k, after[k], none[k])
		_drop(shell)
	return done()


func t_sizes_are_shares_with_floor_and_cap() -> Dictionary:
	var widths := { 540.0: 360.0, 720.0: 360.0, 1080.0: 440.0 }
	for size in SIZES:
		var shell := _shell(size, _snap())
		var pop := _pop(shell)
		_tap(shell, "e0")
		var width := pop.frame_rect().size.x
		yes("at %s: width %f, want %f" % [str(size), width, widths[size.y]], absf(width - float(widths[size.y])) <= 0.5)
		var close := pop.close_button().get_global_rect().size
		yes("at %s: close target below 48" % str(size), close.x >= 48.0 and close.y >= 48.0)
		_drop(shell)
	return done()


func t_echo_without_bonds_shows_the_empty_line() -> Dictionary:
	var shell := _shell(BASE_SIZE, _snap())
	var pop := _pop(shell)
	_tap(shell, "e2")
	var section := pop.section_content(0) as BondsSection
	yes("an Echo with no bonds shows header, health and the empty line",
		pop.header_name() == "Echo 2" and pop.hp_text() == "10/12" and section.empty_shown() and section.rows().is_empty())
	return done()


func t_layers_popover_above_hud_below_modal_host() -> Dictionary:
	var shell := _shell(BASE_SIZE, _snap())
	var text := FileAccess.get_file_as_string("res://ui/Approot.tscn")
	# D-96: the popover covers the path HUD (layer 30, where the choice bar sits) as in mockup v4, and stays below the modal host (40).
	var pop_layer := shell.get_node("PopoverLayer") as CanvasLayer
	var hud_text := FileAccess.get_file_as_string("res://ui/screens/venture/StageExploreScreen.tscn")
	eq("chrome layer", (shell.get_node("ChromeLayer") as CanvasLayer).layer, 20)
	eq("popover layer (above the chrome and the path HUD, below the modal host)", pop_layer.layer, 35)
	yes("popover must live on its own layer", pop_layer.is_ancestor_of(_pop(shell)))
	yes("path HUD layer 30", hud_text.contains("layer = 30"))
	yes("modal host layer 40", text.contains("layer = 40"))
	yes("Approot.tscn loads", load("res://ui/Approot.tscn") != null)
	return done()


## Jeff 2026-12-18 (D-96): one popover per card. The card that holds the stop glyph opens it with the Why section first, then Bonds;
## EchoPopover itself holds no stop logic (the shell builds the WhySection).
func t_card_with_the_stop_mark_opens_why_then_bonds() -> Dictionary:
	var snap := _snap()
	snap["data"]["stop"] = { "kind": "capacity_spent", "col": 1, "row": 1, "echo_id": "e0" }
	snap["data"]["travel_why"]["stop_kind"] = "capacity_spent"
	snap["data"]["travel_why"]["named_echo_name"] = "Echo 0"
	var shell := _shell(BASE_SIZE, snap)
	var card := _card(shell, "e0")
	_tap(shell, "e0")
	var pop := _pop(shell)
	yes("the card holds the stop glyph", card.has_stop_glyph())
	yes("the glyph holder opens its popover", pop.is_open())
	eq("section titles", pop.section_titles(), [StageWhyText.text("ui", "popover_why_title"), StageWhyText.text("ui", "popover_bonds_title")])
	yes("Why comes first, then Bonds", pop.section_content(0) is WhySection and pop.section_content(1) is BondsSection)
	eq("close button name", pop.close_button().accessibility_name, StageWhyText.text("ui", "close_why"))
	var src := FileAccess.get_file_as_string("res://ui/components/EchoPopover.gd")
	yes("EchoPopover.gd names no stop logic", not src.contains("stop") and not src.contains("Why"))
	return done()


func t_party_screen_renders_rows_through_the_shared_component() -> Dictionary:
	var screen := own((load("res://ui/screens/sanctum/EchoPartyScreen.tscn") as PackedScene).instantiate())
	(Engine.get_main_loop() as SceneTree).current_scene.add_child(screen)
	var section := screen.get_node("%BondsSection") as BondsSection
	section.set_entries(_bonds())
	var rows := section.rows()
	yes("the party screen must show its bond rows through BondsSection",
		rows.size() == 2 and rows[0].name_text() == "Kofi" and rows[1].tier_name() == "Trusted" and not section.empty_shown() and rows[0].vertical)
	section.set_entries([])
	yes("the party screen shows the empty line with no bonds", section.empty_shown())
	return done()


# ---- Bond rows ----

## The popover's stacked name tag widens for a long name, so the name is never cut at both ends (real names, D-96 screenshots).
func t_stacked_name_tag_holds_a_long_name() -> Dictionary:
	var snap := _snap()
	snap["data"]["party_preview"][0]["bonds"] = [_bond("p1", "Emmanuel Agyapong", 3, "Trusted", 55, "friend")]
	var shell := _shell(BASE_SIZE, snap)
	_tap(shell, "e0")
	_settle(_pop(shell))
	var row := _rows(shell)[0]
	var tag := _ctl(row, "BondNameTag")
	var label := _ctl(row, "BondEchoNameLabel")
	yes("tag %s must hold the name %s inside the popover" % [str(tag.size), str(label.get_minimum_size())],
		tag.size.x >= label.get_minimum_size().x and _pop(shell).frame_rect().encloses(tag.get_global_rect()))
	return done()


## D-101/D-102: tag and word colour follow the row's side (friend, rival, neither), never the tier number.
func t_bond_colours_follow_the_side_not_the_tier() -> Dictionary:
	# strength, tier, side
	var cases := [[-70, -4, "rival"], [-15, -1, "neutral"], [0, 0, "neutral"], [12, 1, "neutral"], [55, 3, "friend"]]
	var rows: Array = []
	for i in range(cases.size()):
		var strength: int = cases[i][0]
		var tier: int = cases[i][1]
		var type := BondService.get_bond_type(strength, {})
		eq("fixture %d: side of strength %d" % [i, strength], type, cases[i][2])
		rows.append(_bond("p%d" % i, "P%d" % i, tier, BondService.get_tier_name(tier), strength, type))
	var friend_tag: Color = BondRow.tag_colour("friend")
	var rival_tag: Color = BondRow.tag_colour("rival")
	var neither_tag: Color = BondRow.tag_colour("neutral")
	yes("three states need three tag colours", friend_tag != rival_tag and friend_tag != neither_tag and rival_tag != neither_tag)
	yes("three states need three word colours", BondRow.word_colour("friend") != BondRow.word_colour("rival")
		and BondRow.word_colour("neutral") != BondRow.word_colour("rival") and BondRow.word_colour("neutral") != BondRow.word_colour("friend"))
	for i in range(rows.size()):
		var row := mount(BondRowScene) as BondRow
		row.set_compact(true)
		row.set_entry(rows[i])
		var side: String = cases[i][2]
		var at := "row %d (tier %d, %s): " % [i, cases[i][1], side]
		var tag := (row.get_node("%BondNameTag") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
		eq(at + "tag colour", tag.bg_color, BondRow.tag_colour(side))
		eq(at + "word colour", (row.get_node("%CompactTierLabel") as Label).get_theme_color("font_color"), BondRow.word_colour(side))
		_drop(row)
	return done()


## D-98 / D-99: the popover bond row is compact (word beside the name, a divider per row, a small bar) and shows negative bonds:
## the tier word says it, the marker sits left of centre. The party screen row stays as it was.
func t_compact_rows_put_the_tier_word_beside_the_name_with_dividers_and_show_negative_bonds() -> Dictionary:
	var snap := _snap()
	snap["data"]["party_preview"][0]["bonds"] = [
		_bond("p1", "Kofi", -4, "Rival", -70, "rival"),
		_bond("p2", "Yaa", -1, "Wary", -15, "neutral"),
		_bond("p3", "Ama", 3, "Trusted", 55, "friend"),
	]
	var shell := _shell(BASE_SIZE, snap)
	_tap(shell, "e0")
	_settle(_pop(shell))
	var rows := _rows(shell)
	var words := ["Rival", "Wary", "Trusted"]
	for i in range(rows.size()):
		var row := rows[i]
		var at := "row %d: " % i
		var head := row.get_node("Head") as Control
		var word := row.get_node("%CompactTierLabel") as Label
		var bar := row.get_node("%BondTierBar") as Control
		yes(at + "compact rows stack and show a divider", row.vertical and _ctl(row, "Divider").visible)
		yes(at + "tier word %s, want %s" % [word.text, words[i]], word.text == words[i] and word.visible and row.tier_name() == words[i])
		yes(at + "the tier word must sit on the name's line",
			word.get_global_rect().position.y >= head.get_global_rect().position.y - 0.5
			and word.get_global_rect().end.y <= head.get_global_rect().end.y + 0.5)
		yes(at + "compact bar is 20 high with no second word, got %s" % str(bar.size), bar.size.y <= 24.0 and not (bar.get("tier_name_label") as Label).visible)
		if i > 0 and row.get_global_rect().position.y > 0.0:
			yes(at + "overlaps the row above", row.get_global_rect().position.y >= rows[i - 1].get_global_rect().end.y)
	# The marker is the one full-alpha cell: left of centre for the negative bonds, right for the friend.
	for i in range(3):
		var bar := rows[i].get_node("%BondTierBar")
		var lit := -1
		for n in TIER_CELLS.size():
			var cell := bar.find_child(TIER_CELLS[n], true, false) as Control
			if cell.modulate.a > 0.9:
				lit = n
		yes("row %d: the marker is on the wrong side (cell %d)" % [i, lit], lit < 5 if i < 2 else lit > 5)
	var frame := _pop(shell).frame_rect()
	yes("three compact rows must fit half the screen without a scroll bar: %s" % str(frame.size),
		frame.size.y <= 720.0 * 0.5 and not (_pop(shell).get_node("%Scroll") as ScrollContainer).get_v_scroll_bar().visible)
	return done()


func t_left_behind_chip_word_comes_from_the_row_not_the_scene() -> Dictionary:
	var chip := own((load(CHIP_PATH) as PackedScene).instantiate()) as LeftBehindChip
	yes("the chip scene must hold no word and start hidden", chip.word() == "" and not chip.visible)
	var bare := { "echo_id": "b", "name": "Ama", "tier": 1, "tier_name": "Familiar", "bond_type": "friend", "left_behind": true }
	var got: Array = []
	for row in _lb_rows([_lb_entry("Kofi", "friend", "Test word"), bare, _lb_entry("Yaa", "friend", "")]):
		var shown := row.get_node("%LeftBehindChip") as LeftBehindChip
		got.append([shown.visible, shown.word()])
	eq("the chip shows the row's word and nothing without the key", got, [[true, "Test word"], [false, ""], [false, ""]])
	return done()


func t_left_behind_chip_on_friend_rival_and_neutral_rows_with_accessible_names() -> Dictionary:
	var got: Array = []
	for row in _lb_rows([_lb_entry("Kofi", "friend", "Test word"), _lb_entry("Ama", "rival", "Test word"), _lb_entry("Yaa", "neutral", "Test word"), _lb_entry("Efua", "rival", "")]):
		got.append([row.left_behind_shown(), row.accessibility_name])
	eq("chip on every side, and the accessible name", got,
		[[true, "Kofi, Familiar, Test word"], [true, "Ama, Familiar, Test word"], [true, "Yaa, Familiar, Test word"], [false, "Efua, Familiar"]])
	return done()


## The party detail panel is about 360 wide: no row, with or without the chip, may need more than the 326 tier bar, and the coloured tag must hold the whole name.
func t_every_party_row_stacks_with_its_whole_name_tag_and_fits() -> Dictionary:
	var entries: Array = []
	for word in ["Test word", ""]:
		for side in ["friend", "rival", "neutral"]:
			entries.append(_lb_entry("Emmanuel Agyapong", side, word))
			entries.append(_lb_entry("Yaa", side, word))
	for row in _lb_rows(entries):
		var tag := _ctl(row, "BondNameTag")
		var label := _ctl(row, "BondEchoNameLabel")
		var need := row.get_combined_minimum_size().x
		yes("%s: vertical %s, min width %.0f (limit 340), tag %s for name %s" % [row.accessibility_name, str(row.vertical), need, str(tag.size), str(label.get_minimum_size())],
			row.vertical and need <= 340.0 and tag.size.x >= label.get_minimum_size().x and tag.size.y >= 28.0)
	return done()


func t_left_behind_chip_is_one_scene_for_bond_row_and_drawer_row() -> Dictionary:
	var row := own(BondRowScene.instantiate())
	var sanctum := own((load("res://ui/screens/sanctum/SanctumScreen.tscn") as PackedScene).instantiate())
	var chips := {
		"BondRow": row.find_child("LeftBehindChip", true, false),
		"drawer row": sanctum.find_child("BondEntryTemplate", true, false).find_child("LeftBehindChip", true, false),
	}
	for owner_name: String in chips:
		var chip: Node = chips[owner_name]
		yes("%s must instance LeftBehindChip.tscn" % owner_name, chip != null and chip.scene_file_path == CHIP_PATH)
	return done()


# ---- Health bar, keyboard, drawer ----

## D-162: the popover bar is the card's bar: the same component, the same number.
func t_health_bar_is_the_card_grey_bar_and_its_text_is_readable() -> Dictionary:
	var shell := _shell(BASE_SIZE, _snap())
	var card := _card(shell, "e0")
	_tap(shell, "e0")
	var bar := _pop(shell).get_node("%HpBar") as HealthBar
	if bar == null:
		yes("the popover bar must be the card's bar", false)
		return done()
	yes("the popover bar must be the card's bar", bar.scene_file_path == card.hp_bar.scene_file_path
		and bar.fill_mode == card.hp_bar.fill_mode and bar.label.theme_type_variation == card.hp_label.theme_type_variation)
	yes("the popover health text must be readable", EchoOutCardUITests._reads(bar.label))
	return done()


## Mockup v4: the fill starts at the left, so the missing health is on the right. Card (party, ally, spirit) and popover.
func t_health_bars_keep_the_missing_part_on_the_right() -> Dictionary:
	var shell := _shell(BASE_SIZE, _snap())
	var card := _card(shell, "e0")
	var actor := { "id": "e0", "name": "Echo 0", "emotional_status": "grounded", "hp": 7, "max_hp": 10 }
	for setup: String in ["setup", "setup_ally", "setup_spirit"]:
		if setup == "setup_spirit":
			card.setup_spirit(actor, "")
		else:
			card.call(setup, actor)
		yes("card %s: fill_mode %d, %s of %s" % [setup, card.hp_bar.fill_mode, str(card.hp_bar.value), str(card.hp_bar.max_value)],
			_fills_from_left(card.hp_bar))
	card.setup(actor)
	var pop := _pop(shell)
	pop.begin({ "name": "Echo 0", "hp": 7, "max_hp": 10, "status": "grounded" })
	var bar := pop.get_node("%HpBar") as ProgressBar
	yes("popover: fill_mode %d, %s of %s" % [bar.fill_mode, str(bar.value), str(bar.max_value)], _fills_from_left(bar))
	return done()


func t_list_takes_focus_and_scrolls_by_keyboard_only_when_there_is_more() -> Dictionary:
	var snap := _snap()
	var many: Array = []
	for i in range(30):
		many.append(_bond("p%d" % i, "Partner %d" % i, 3, "Trusted", 55, "friend"))
	snap["data"]["party_preview"][0]["bonds"] = many
	var shell := _shell(BASE_SIZE, snap)
	var vp := shell.get_viewport()
	var pop := _pop(shell)
	var close := pop.close_button()
	_tap(shell, "e0")
	_settle(shell)
	pop.callv("_place", pop.get("_last_place"))
	_settle(shell)
	var scroll := pop.get_node("%Scroll") as KeyboardScroll
	yes("a list with more below must take focus: max %s page %s" % [str(scroll.get_v_scroll_bar().max_value), str(scroll.get_v_scroll_bar().page)],
		scroll.can_scroll() and scroll.focus_mode == Control.FOCUS_ALL)
	var ring := scroll.get_theme_stylebox("focus") as StyleBoxFlat
	yes("the ring is visible, takes no room, and is off until the list has focus",
		not scroll.draw_focus_border and ring != null and ring.border_width_left >= 2 and ring.border_color.a >= 1.0 and ring.get_minimum_size() == Vector2.ZERO)
	yes("focus starts on close, and Tab goes to the list", vp.gui_get_focus_owner() == close and close.get_node(close.focus_next) == scroll)
	_send(vp, KEY_TAB)
	eq("Tab must reach the list", vp.gui_get_focus_owner(), scroll)
	yes("the focused list needs a visible ring", scroll.draw_focus_border)
	_send(vp, KEY_DOWN)
	var line := scroll.scroll_vertical
	_send(vp, KEY_PAGEDOWN)
	var paged := scroll.scroll_vertical
	_send(vp, KEY_UP)
	var up := scroll.scroll_vertical
	_send(vp, KEY_PAGEUP)
	yes("arrows and pages must scroll: %d %d %d %d" % [line, paged, up, scroll.scroll_vertical],
		line > 0 and paged - line > line and up < paged and scroll.scroll_vertical < up and vp.gui_get_focus_owner() == scroll)
	_send(vp, KEY_TAB)
	yes("Tab returns to close: no trap, and no ring left behind", vp.gui_get_focus_owner() == close and not scroll.draw_focus_border)
	var blocked := _drag_blockers(scroll)
	yes("these stop a finger drag: %s" % str(blocked), blocked.is_empty())
	_send(vp, KEY_TAB)
	_send(vp, KEY_ESCAPE)
	yes("Escape closes from the list", not pop.is_open())
	_drop(shell)
	var short := _shell(BASE_SIZE, _snap({}))
	_tap(short, "e0")
	_settle(short)
	var small := _pop(short).get_node("%Scroll") as KeyboardScroll
	yes("with nothing to scroll the list takes no focus: max %s page %s" % [str(small.get_v_scroll_bar().max_value), str(small.get_v_scroll_bar().page)],
		small.focus_mode == Control.FOCUS_NONE and _pop(short).close_button().focus_next == NodePath("."))
	return done()


## D-162: nothing on the Sanctum drawer's Bonds tab is wider than the page, with the scroll bar shown.
func t_drawer_bonds_tab_fits_the_page_three_sizes() -> Dictionary:
	var rows: Array = []
	for r: Array in [["Kwabena Ofori-Atta", -2, "rival", true], ["Yaa", 1, "neutral", false], ["Philomena Acheampong", 3, "friend", true]]:
		var row := _bond(r[0], r[0], r[1], BondService.get_tier_name(r[1]), 0, r[2])
		if r[3]:
			row["left_behind_word"] = BondService.left_behind_words()["chip"]
		rows.append(row)
	var echo := { "id": "e0", "name": "Sena", "emotional_status": "grounded", "stats": {}, "bond_entries": rows }
	var snap := { "type": "flow.sanctum", "meta": { "t": 1 }, "data": { "echo_detail_roster": [echo] }, "actions": {} }
	for size in SIZES:
		var at := "at %s: " % str(size)
		var screen := mount(load("res://ui/screens/sanctum/SanctumScreen.tscn"), Vector2i(size)) as SanctumScreen
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })
		screen.set_snapshot(snap)
		screen.open_echo_detail("e0")
		screen.call("_on_tab_selected", "bonds")
		_settle(screen)
		var scroll := screen.get_node("%DetailPagesScroll") as ScrollContainer
		var page := _ctl(screen, "BondsPage")
		var room := scroll.size.x - scroll.get_v_scroll_bar().get_combined_minimum_size().x
		yes(at + "the Bonds page needs %s, the page has %s" % [str(page.get_combined_minimum_size().x), str(room)],
			page.is_visible_in_tree() and page.get_combined_minimum_size().x <= room + 0.5)
		var view := scroll.get_global_rect()
		for control: Control in page.find_children("*", "Control", true, false):
			if control.is_visible_in_tree():
				var rect := control.get_global_rect()
				yes(at + "%s is cut: %s in %s" % [control.name, str(rect), str(view)],
					rect.position.x >= view.position.x - 0.5 and rect.end.x <= view.position.x + room + 0.5)
		_drop(screen)
	return done()
