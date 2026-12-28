extends RefCounted
class_name BondChoiceBarUITests

## V2-BOND-004 D2: the choice bar for a bond stop (D-07, D-11, D-13, D-42, D-51, D-58 C, D-59, D-89, D-91). Names are test strings only.
## The lead-in and the tier words come from data/ui/stage_why_text.json and the snapshot; the button words come from the cta slots.

const BondAnswerTests := preload("res://tests/BondAnswerUITests.gd")
const StageBondInterrupt := preload("res://core/realms/StageBondInterrupt.gd")
const CarriedHomePresentation := preload("res://ui/components/CarriedHomePresentation.gd")
const PayoutCausePresentation := preload("res://ui/components/PayoutCausePresentation.gd")
const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const StageScene := preload("res://ui/screens/venture/StageExploreScreen.tscn")
const SIZES: Array[Vector2] = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]
## Expected values per size (D-94, D-180; share x height with floor and cap): button height and width (without a long cost
## line), bar height and width, and the clear space from the bar's bottom to the band top (72 - 12 = 60 at 720).
const BUTTON_H := [64.0, 64.0, 64.0]
const BUTTON_W := [154.0, 192.0, 264.0]
const BAR_H := [80.0, 80.0, 80.0]
const BAR_W := [560.0, 644.0, 860.0]
const GAP := [42.0, 60.0, 96.0]


static func register(runner: CoreTestRunner) -> void:
	var t := BondChoiceBarUITests
	BondAnswerTests.register(runner)
	runner.register_test("bond_choice_ui/structure_and_sizes_three_sizes", Callable(t, "_t_structure"))
	runner.register_test("bond_choice_ui/path_icons_carry_no_empty_margin", Callable(t, "_t_icons_fill"))
	runner.register_test("bond_choice_ui/absent_without_an_interrupt_and_leaves_when_it_clears", Callable(t, "_t_absent"))
	runner.register_test("bond_choice_ui/nothing_moves_when_the_bar_shows", Callable(t, "_t_nothing_moves"))
	runner.register_test("bond_choice_ui/guard_blocks_the_first_300_ms_then_accepts", Callable(t, "_t_guard"))
	runner.register_test("bond_choice_ui/one_action_per_answer_with_the_choice_ids", Callable(t, "_t_one_action"))
	runner.register_test("bond_choice_ui/bonds_line_holds_both_signs_in_the_given_order_hidden_when_none", Callable(t, "_t_close_line"))
	runner.register_test("bond_choice_ui/words_follow_the_label_map_and_the_cta_slots", Callable(t, "_t_words"))
	runner.register_test("bond_choice_ui/focus_keyboard_sanctum_and_advance_disabled", Callable(t, "_t_focus"))
	runner.register_test("bond_choice_ui/waiting_ring_on_the_holder_static_when_reduced", Callable(t, "_t_waiting"))
	runner.register_test("bond_choice_ui/hold_longer_than_the_cap_keeps_the_bar", Callable(t, "_t_hold_cap"))
	runner.register_test("bond_choice_ui/second_snapshot_during_the_walk_keeps_the_stop_for_the_arrival", Callable(t, "_t_refresh_during_walk"))
	runner.register_test("bond_choice_ui/reload_shows_the_bar_again_with_the_guard_armed", Callable(t, "_t_reload"))
	runner.register_test("bond_choice_ui/real_dispatch_rescue_and_abandon_through_the_shell", Callable(t, "_t_dispatch"))
	runner.register_test("bond_choice_ui/cause_and_costs_on_the_buttons_from_the_snapshot", Callable(t, "_t_costs"))
	runner.register_test("bond_choice_ui/live_bond_copy_equals_the_approved_fixture", Callable(t, "_t_approved_copy"))
	runner.register_test("bond_choice_ui/both_buttons_are_one_size_and_widen_together", Callable(t, "_t_ekwan_width"))
	runner.register_test("bond_choice_ui/advance_waits_and_the_band_holds_the_cards", Callable(t, "_t_band"))
	runner.register_test("bond_choice_ui/bonds_line_drops_whole_entries_to_fit_two_lines", Callable(t, "_t_close_trim"))
	runner.register_test("bond_choice_ui/longest_names_and_every_reason_fit_the_80_bar", Callable(t, "_t_short_names"))
	runner.register_test("bond_choice_ui/narrow_buttons_leave_the_text_column_at_least_the_mockup_width", Callable(t, "_t_text_column"))
	runner.register_test("bond_choice_ui/name_and_cause_line_shorten_by_whole_word_no_ellipsis_at_supported_sizes", Callable(t, "_t_cause_whole_words"))
	runner.register_test("bond_choice_ui/advance_reads_rest_here_only_while_tending", Callable(t, "_t_rest_here"))
	runner.register_test("bond_choice_ui/pause_icon_sits_beside_the_word_and_the_button_does_not_change", Callable(t, "_t_pause_pair"))
	runner.register_test("bond_choice_ui/bonds_line_is_14_in_an_80_bar_with_a_name_at_the_largest_row", Callable(t, "_t_line_14"))
	runner.register_test("bond_choice_ui/screen_reader_hears_who_why_the_cost_and_the_stop", Callable(t, "_t_spoken"))


## The stopped Echo's bond rows as core builds them: strongest first by absolute strength, both signs, no neutral tie.
static func _stop_bonds() -> Array:
	return _phrased([
		{ "echo_id": "e1", "name": "Sena", "tier": 3, "tier_name": "Trusted", "strength": 55, "bond_type": "friend" },
		{ "echo_id": "e3", "name": "Yaw", "tier": -2, "tier_name": "Tense", "strength": -40, "bond_type": "rival" },
		{ "echo_id": "e2", "name": "Kweku", "tier": 2, "tier_name": "Friendly", "strength": 30, "bond_type": "friend" },
	])


## Core sends each row's phrase; the fixtures take it from the same service.
static func _phrased(bonds: Array) -> Array:
	for b: Dictionary in bonds:
		b["phrase"] = BondService.get_tier_phrase(int(b["tier"]))
	return bonds


static func _party() -> Array:
	var bonds := _stop_bonds()
	var rows: Array = []
	for i in range(4):
		var row := { "id": "e%d" % i, "name": ["Efua", "Sena", "Kweku", "Yaw"][i], "hp": 10, "max_hp": 12, "rank": 1, "calling_origin": "x", "emotional_status": "grounded" }
		if i == 0:
			row["bonds"] = bonds
			row["bond_tags"] = { "friend": 2, "rival": 1 }
			row["bond_levels"] = _levels(2, 1)
		rows.append(row)
	return rows


## A stage explore snapshot parked on the stop. With `bond` it carries the waiting stop and the two answer slots.
static func _snap(bond: bool, labels: Array = ["Go back", "Keep going"]) -> Dictionary:
	var snap := StageStopUITests._explore_snap(1, "held_up", "Efua", 0)
	var d: Dictionary = snap["data"]
	d["party_preview"] = _party()
	d["stop"] = { "kind": "held_up", "col": 1, "row": 1, "echo_id": "e0" }
	snap["actions"] = { "cta.advance_turn": { "disabled": bond }, "cta.return_home": { "disabled": bond } }
	if bond:
		d["bond_interrupt"] = { "echo_id": "e0", "name": "Efua", "cause": "damage", "candidates": [], "bonds": _stop_bonds(),
			"object_word": "her", "possessive_word": "her" }
		for i in range(2):
			var choice: String = ["rescue", "abandon"][i]
			(snap["actions"] as Dictionary)["cta.bond_" + choice] = { "type": "stage.bond_interrupt.resolve", "choice": choice, "label": labels[i], "slot": "cta.bond_" + choice }
	return snap


## A label's text as one line, and the number of lines the bar broke it into (headless labels are not laid out).
static func _said(label: Node) -> String:
	return (label as Label).text.replace("\n", " ")


static func _lines(label: Label) -> int:
	return label.text.split("\n").size()


## data.party_preview[].bond_levels as core builds it for `friends` Trusted bonds and `rivals` Tense bonds.
static func _levels(friends: int, rivals: int) -> Array:
	var out: Array = []
	if friends > 0:
		out.append({ "tier_name": BondService.TIER_NAMES[8], "count": friends })
	if rivals > 0:
		out.append({ "tier_name": BondService.TIER_NAMES[3], "count": rivals })
	return out


static func _shell(size: Vector2, snap: Dictionary) -> Array:
	var m := StageStopUITests._mount(RealmShellScene, Vector2i(size))
	var shell := m[1] as RealmShell
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4.ZERO })
	shell.set_snapshot(snap)
	StageStopUITests._settle_layout(shell)
	var screen := shell.get("_active_overlay") as StageExploreScreen
	_bar(screen).finish_enter()
	screen.call("_place_choice_bar")
	return [m[0], shell, screen]


static func _bare(snap: Dictionary) -> Array:
	var m := StageStopUITests._mount(StageScene, Vector2i(1280, 720))
	(m[1] as StageExploreScreen).set_snapshot(snap)
	StageStopUITests._settle_layout(m[1])
	return m


static func _bar(screen: Node) -> BondChoiceBar:
	return screen.get("_choice_bar") as BondChoiceBar


static func _vp(c: Control) -> Rect2:
	return c.get_global_rect()


static func _long_names(snap: Dictionary) -> Dictionary:
	var rows: Array = snap["data"]["party_preview"]
	rows[0]["name"] = "Ekow Boateng"
	rows[0]["bonds"] = [
		{ "echo_id": "e1", "name": "Adwoaa Kwarteng", "tier": 3, "tier_name": "Trusted", "strength": 60, "bond_type": "friend" },
		{ "echo_id": "e2", "name": "Emmanuel Agyapong", "tier": -3, "tier_name": "Resentful", "strength": -55, "bond_type": "rival" },
		{ "echo_id": "e3", "name": "Ewurabena Boadu", "tier": 3, "tier_name": "Trusted", "strength": 50, "bond_type": "friend" }]
	_phrased(rows[0]["bonds"])
	rows[0]["bond_tags"] = { "friend": 2, "rival": 1 }
	rows[0]["bond_levels"] = _levels(2, 1)
	snap["data"]["bond_interrupt"]["bonds"] = rows[0]["bonds"]
	snap["data"]["bond_interrupt"]["name"] = "Ekow Boateng"
	return snap


static func _t_structure() -> Dictionary:
	for i in SIZES.size():
		for long_line: bool in [false, true]:
			var size := SIZES[i]
			var m := _shell(size, _long_names(_snap(true)) if long_line else _snap(true))
			var shell := m[1] as RealmShell
			var screen := m[2] as StageExploreScreen
			var bar := _bar(screen)
			var tag := "at %s (long line %s): " % [str(size), str(long_line)]
			if not bar.is_shown() or not bar.visible:
				return StageStopUITests._fail(m, tag + "the bar must show")
			var layer := bar.get_parent().get_parent() as CanvasLayer
			if layer == null or layer.layer != 30 or layer != screen.get("_transient_layer"):
				return StageStopUITests._fail(m, tag + "the bar must sit in the screen's layer 30 (below the modal host at 40)")
			var rect := _vp(bar)
			var row := _vp(screen.get_node("%ActionBar") as Control)
			var ret := _vp(screen.get_node("%ReturnButton") as Control)
			var adv := _vp(screen.get_node("%AdvanceButton") as Control)
			var slot := _vp(screen.get_node("%BarSlot") as Control)
			if absf(rect.position.x - slot.position.x) > 0.5 or absf(rect.size.x - BAR_W[i]) > 0.5 or absf(slot.size.x - BAR_W[i]) > 0.5:
				return StageStopUITests._fail(m, tag + "the bar fills the slot between Sanctum and Advance, %s wide: bar %s slot %s" % [str(BAR_W[i]), str(rect), str(slot)])
			if absf(rect.get_center().y - row.get_center().y) > 1.0 or absf(row.get_center().x - _vp(shell).get_center().x) > 1.0:
				return StageStopUITests._fail(m, tag + "the bar sits centred on the action row, and the row is centred on the screen: bar %s row %s" % [str(rect), str(row)])
			if ret.end.x > rect.position.x - 8.0 + 0.5 or adv.position.x < rect.end.x + 8.0 - 0.5 \
					or not (screen.get_node("%ReturnButton") as Control).is_visible_in_tree() or (screen.get_node("%ReturnButton") as Control).modulate.a < 1.0 \
					or not (screen.get_node("%AdvanceButton") as Control).is_visible_in_tree() or (screen.get_node("%AdvanceButton") as Control).modulate.a < 1.0:
				return StageStopUITests._fail(m, tag + "the Sanctum button and Advance stay in view beside the bar (D-94): bar %s ret %s adv %s" % [str(rect), str(ret), str(adv)])
			if bar.mouse_filter != Control.MOUSE_FILTER_STOP:
				return StageStopUITests._fail(m, tag + "the bar panel must stop presses")
			if absf(rect.size.y - BAR_H[i]) > 0.5:
				return StageStopUITests._fail(m, tag + "bar height %s, want %s (11.1 percent, floor 80, cap 80)" % [str(rect.size.y), str(BAR_H[i])])
			var frame := _vp(shell.get_node("%PathBand") as Control)
			var gap := frame.position.y - rect.end.y
			var steps := _vp(screen.get_node("%StepBudgetRow") as Control)
			if steps.end.y > rect.position.y + (rect.size.y - BAR_H[i]) * 0.5 + 0.5:
				return StageStopUITests._fail(m, tag + "the bar must not cover the Steps row: steps %s bar %s" % [str(steps), str(rect)])
			if gap < GAP[i] - (rect.size.y - BAR_H[i]) * 0.5 - 0.5:
				return StageStopUITests._fail(m, tag + "gap to the Echo bar %s, want at least %s; bar %s frame %s row %s region %s shell %s" % [str(gap), str(GAP[i]), str(rect), str(frame), str(row), str(_vp(screen.get_node("%BottomHudRegion") as Control)), str(_vp(shell))])
			if not _vp(shell).grow(1.0).encloses(rect):
				return StageStopUITests._fail(m, tag + "the bar must stay inside the screen: %s" % str(rect))
			var rescue := bar.choices().secondary_button()
			var abandon := bar.choices().primary_button()
			for b: Button in [rescue, abandon]:
				if absf(b.size.y - BUTTON_H[i]) > 0.5 or absf(b.size.x - BUTTON_W[i]) > 0.5 or b.size.x < 48.0 or b.size.y < 48.0:
					return StageStopUITests._fail(m, tag + "button size %s, want %s x %s" % [str(b.size), str(BUTTON_W[i]), str(BUTTON_H[i])])
				if b.icon != null or not b.text.is_empty():
					return StageStopUITests._fail(m, tag + "the button draws its own two lines, not the Button text and icon")
			# D-180: words only. No icon, no arrow, no portrait.
			if not bar.find_children("*", "TextureRect", true, false).is_empty() or bar.find_child("InitialBox", true, false) != null:
				return StageStopUITests._fail(m, tag + "the bar holds words only")
			if _vp(abandon).position.x - _vp(rescue).end.x < 8.0 or not rect.encloses(_vp(rescue)) or not rect.encloses(_vp(abandon)):
				return StageStopUITests._fail(m, tag + "the buttons need 8 units between them and must sit inside the bar")
			if rescue.position.x >= abandon.position.x:
				return StageStopUITests._fail(m, tag + "order is Go back (rescue) on the left, Keep going (abandon) on the right")
			var line := bar.get_node("%BondsLabel") as Label
			var used := _long_names(_snap(true)) if long_line else _snap(true)
			var full := BondChoiceBar.bonds_line(used["data"]["bond_interrupt"]["bonds"])
			var cause := bar.get_node("%CauseLabel") as Label
			var px := line.get_theme_font_size("font_size")
			# One size for the three kinds of 14 px line; the name is 3 larger and the titles 4.
			var sizes := [cause.get_theme_font_size("font_size"), (bar.get_node("%BackCost") as Label).get_theme_font_size("font_size"),
				(bar.get_node("%NameLabel") as Label).get_theme_font_size("font_size"), (bar.get_node("%BackTitle") as Label).get_theme_font_size("font_size"),
				(bar.get_node("%KeepTitle") as Label).get_theme_font_size("font_size")]
			if not ([14, 17] if i == 2 else [14]).has(px) or sizes != [px, px, px + 3, px + 4, px + 4]:
				return StageStopUITests._fail(m, tag + "text sizes follow the one line size %d: %s" % [px, str(sizes)])
			if not line.visible or _lines(line) > 2 or _lines(cause) > 1 or line.tooltip_text != full:
				return StageStopUITests._fail(m, tag + "one reason line, at most 2 bonds lines, full line as tooltip: '%s' / '%s' / '%s'" % [cause.text, line.text, line.tooltip_text])
			if bar.find_child("GuardBar", true, false) != null:
				return StageStopUITests._fail(m, tag + "no drawn guard line")
			m[0].free()
	var src := FileAccess.get_file_as_string("res://ui/components/BondChoiceBar.gd")
	var sizes := FileAccess.get_file_as_string("res://ui/components/PathHudSizes.gd")
	if not src.contains("\"bond_bar_height\"") or not src.contains("\"bond_bar_button_width\"") or not sizes.contains("\"path_band_gap\"") or not sizes.contains("\"bond_bar_width\""):
		return { "ok": false, "error": "sizes must go through ShareSize with presentation keys" }
	return { "ok": true }


static func _t_absent() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(false))
	var screen := m[2] as StageExploreScreen
	var bar := _bar(screen)
	if bar.is_shown() or bar.visible or not (screen.get("_bond_actions") as Dictionary).is_empty():
		return StageStopUITests._fail(m, "no bar without data.bond_interrupt")
	if (screen.get_node("%ReturnButton") as Button).disabled:
		return StageStopUITests._fail(m, "the Sanctum button stays enabled without a stop")
	(m[1] as RealmShell).set_snapshot(_snap(true))
	if not bar.is_shown() or not (screen.get_node("%ReturnButton") as Button).disabled or not (screen.get_node("%AdvanceButton") as Button).disabled:
		return StageStopUITests._fail(m, "the bar shows and Sanctum and Advance are disabled while the stop waits")
	(m[1] as RealmShell).set_snapshot(_snap(false))
	if bar.is_shown() or bar.visible or (screen.get_node("%ReturnButton") as Button).disabled:
		return StageStopUITests._fail(m, "the bar leaves when a snapshot has no data.bond_interrupt")
	var only_slots := _snap(true)
	(only_slots["actions"] as Dictionary).erase("cta.bond_abandon")
	(m[1] as RealmShell).set_snapshot(only_slots)
	if bar.is_shown():
		return StageStopUITests._fail(m, "with one answer slot missing there is no bar (the snapshot decides)")
	m[0].free()
	return { "ok": true }


static func _rects(shell: RealmShell, screen: StageExploreScreen) -> Array:
	var out: Array = []
	for n: String in ["ActionBar", "ReturnButton", "BarSlot", "AdvanceButton", "BottomHudRegion", "StepBudgetRow", "PackHudButton"]:
		out.append(str(_vp(screen.get_node("%" + n) as Control)))
	out.append(str(_vp(screen.get_node("HudStrip") as Control)))
	for n: String in ["EchoBarFrame", "PartyCard", "EchoBarScroll"]:
		out.append(str(_vp(shell.get_node("%" + n) as Control)))
	out.append(str(_vp(shell.get_node("OverlayRoot") as Control)))
	var cam := screen.get("camera") as Camera2D
	out.append("%s %s" % [str(cam.position), str(cam.zoom)])
	out.append(str(screen.call("_explore_spatial_rect", screen.get("_layout"))))
	return out


static func _t_nothing_moves() -> Dictionary:
	for size: Vector2 in [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]:
		var plain := _shell(size, _snap(false))
		var with_bar := _shell(size, _snap(true))
		var a := _rects(plain[1], plain[2])
		var b := _rects(with_bar[1], with_bar[2])
		var ok := a == b and _bar(with_bar[2]).is_shown() and not _bar(plain[2]).is_shown()
		var error := "at %s the layout moved when the bar showed: %s vs %s" % [str(size), str(a), str(b)]
		plain[0].free()
		with_bar[0].free()
		if not ok:
			return { "ok": false, "error": error }
	return { "ok": true }


static func _t_guard() -> Dictionary:
	var m := _bare(_snap(true))
	var screen := m[1] as StageExploreScreen
	var bar := _bar(screen)
	var got: Array = []
	screen.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	var c := bar.choices()
	if absf(c.guard_seconds - 0.30) > 0.0001:
		return StageStopUITests._fail(m, "the guard is 0.30 s")
	var now := [1000]
	c.clock = func() -> int: return now[0]
	c.arm()
	c.secondary_button().pressed.emit()
	c.primary_button().pressed.emit()
	now[0] = 1299
	c.secondary_button().pressed.emit()
	if not got.is_empty() or not c.guard_active():
		return StageStopUITests._fail(m, "no press may pass in the first 300 ms: %s" % str(got))
	now[0] = 1300
	c.secondary_button().pressed.emit()
	if got.size() != 1:
		return StageStopUITests._fail(m, "a press at 300 ms must pass once: %s" % str(got))
	m[0].free()
	return { "ok": true }


static func _t_one_action() -> Dictionary:
	for pair: Array in [["rescue", false], ["abandon", true]]:
		var m := _bare(_snap(true))
		var screen := m[1] as StageExploreScreen
		var bar := _bar(screen)
		var got: Array = []
		screen.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
		var c := bar.choices()
		c.guard_seconds = 0.0
		var button := c.primary_button() if pair[1] else c.secondary_button()
		button.pressed.emit()
		button.pressed.emit()
		(c.secondary_button() if pair[1] else c.primary_button()).pressed.emit()
		var want := [{ "type": "stage.bond_interrupt.resolve", "choice": pair[0] }]
		if got != want or not c.primary_button().disabled or not c.secondary_button().disabled:
			return StageStopUITests._fail(m, "%s: want exactly %s and both buttons disabled, got %s" % [pair[0], str(want), str(got)])
		screen.set_snapshot(_snap(true))
		if c.primary_button().disabled or c.secondary_button().disabled:
			return StageStopUITests._fail(m, "a snapshot that still holds the stop must let the Keeper answer again")
		m[0].free()
	return { "ok": true }


## A size in the layout is the drawn size only when the drawing fills its texture.
static func _t_icons_fill() -> Dictionary:
	for name: String in ["arrow", "coin", "pause", "seat", "bond_friend", "bond_rival", "spark_ring"]:
		var image := Image.new()
		if image.load_svg_from_string(FileAccess.get_file_as_string("res://assets/ui/path_icons/icon_%s.svg" % name)) != OK:
			return { "ok": false, "error": "icon_%s does not load" % name }
		var used := image.get_used_rect().size
		var fill := float(maxi(used.x, used.y)) / float(maxi(image.get_width(), image.get_height()))
		if fill < 0.93 or image.get_width() < 32:
			return { "ok": false, "error": "icon_%s fills %.2f of a %d px texture" % [name, fill, image.get_width()] }
	return { "ok": true }


## D-175 P4: one sentence per phrase, neighbours with one phrase joined, the order as given, first names on the bar.
## Mutations: join with a comma, sort the rows, or show full names on the bar -> red.
static func _t_close_line() -> Dictionary:
	var row := func(who: String, tier: int) -> Dictionary: return { "echo_id": who, "name": who, "tier": tier }
	var three: Array = _phrased([row.call("Delali Owusu", 2), row.call("Ebo Addo", 2), row.call("Ama Darko", 2)])
	var mixed: Array = _phrased([row.call("Delali Owusu", 2), row.call("Ebo Addo", 2), row.call("Kofi Mensah", -4)])
	var cases := [
		[three, "Friendly with Delali Owusu, Ebo Addo and Ama Darko."],
		[mixed, "Friendly with Delali Owusu and Ebo Addo. Rival of Kofi Mensah."],
		[[mixed[2], mixed[0]], "Rival of Kofi Mensah. Friendly with Delali Owusu."],
		[[], ""],
	]
	for c: Array in cases:
		if BondChoiceBar.bonds_line(c[0]) != c[1]:
			return { "ok": false, "error": "got '%s', want '%s'" % [BondChoiceBar.bonds_line(c[0]), c[1]] }
	# Trim: [list, shown, sentences]. Each list is mixed and hides a rival.
	var one_rival: Array = _phrased([row.call("Ama", 2), row.call("Ebo", -4), row.call("Kofi", -4), row.call("Yaw", -4)])
	var two_levels: Array = _phrased([row.call("Ama", 2), row.call("Ebo", 2), row.call("Kofi", -4)])
	for c: Array in [
		[one_rival, 2, ["Friendly with Ama.", "Rival of Ebo and 2 more."]],
		[one_rival, 1, ["Friendly with Ama.", "And 3 more."]],
		# The first hidden partner matches, the second does not.
		[two_levels, 1, ["Friendly with Ama.", "And 2 more."]],
	]:
		var entries := BondChoiceBar.bond_entries(c[0])
		var got := Array(BondChoiceBar._sentences(entries, entries.map(func(e: Array) -> String: return e[1]), c[1]))
		if got != c[2]:
			return { "ok": false, "error": "%d shown: got %s, want %s" % [c[1], str(got), str(c[2])] }
	var snap := _snap(true)
	snap["data"]["bond_interrupt"]["bonds"] = mixed
	var m := _shell(Vector2(1280, 720), snap)
	var full_name := "Efua. %s %s" % [BondChoiceBar.reason_line("damage", "her", "her"), cases[1][1]]
	if _bar(m[2]).accessibility_name != full_name:
		return StageStopUITests._fail(m, "the accessible name has one full stop after each part: '%s', want '%s'" % [_bar(m[2]).accessibility_name, full_name])
	# A cut reason keeps its full text in the tooltip; the name and the reason let it show.
	var bar := _bar(m[2])
	var cause := bar.get_node("%CauseLabel") as Label
	var name_label := bar.get_node("%NameLabel") as Label
	bar._fit_text(60.0, 14)
	if not cause.text.ends_with("…") or cause.tooltip_text != BondChoiceBar.reason_line("damage", "her", "her"):
		return StageStopUITests._fail(m, "a cut reason has its full text as tooltip: '%s' / '%s'" % [cause.text, cause.tooltip_text])
	bar._fit_text(400.0, 14)
	if not cause.tooltip_text.is_empty():
		return StageStopUITests._fail(m, "a whole reason has no tooltip, got '%s'" % cause.tooltip_text)
	for shown: Label in [cause, name_label]:
		if shown.mouse_filter != Control.MOUSE_FILTER_PASS:
			return StageStopUITests._fail(m, "%s lets its tooltip show" % shown.name)
	bar._fit_text((bar.get_node("%TextArea") as Control).custom_minimum_size.x, 14)
	var label := _bar(m[2]).get_node("%BondsLabel") as Label
	if not label.visible or label.text != "Friendly with Delali and Ebo.\nRival of Kofi." or label.tooltip_text != cases[1][1]:
		return StageStopUITests._fail(m, "first names on the bar, one sentence on each of the 2 lines, full names in the tooltip: '%s'" % label.text)
	# Two party members named Efua, the stopped Echo included: the card's short form tells them apart.
	var twin := _snap(true)
	twin["data"]["bond_interrupt"]["bonds"] = _phrased([row.call("Efua Sarpong", 3)])
	(twin["data"]["party_preview"] as Array)[1]["name"] = "Efua Sarpong"
	(m[1] as RealmShell).set_snapshot(twin)
	if _said(label) != "Trusted by Efua S.":
		return StageStopUITests._fail(m, "a shared first name takes the initial, with one full stop: '%s'" % _said(label))
	(twin["data"]["bond_interrupt"]["bonds"] as Array).append_array(_phrased([row.call("Yaw Darko", -4)]))
	(m[1] as RealmShell).set_snapshot(twin)
	if _said(label) != "Trusted by Efua S. Rival of Yaw.":
		return StageStopUITests._fail(m, "one full stop before the next sentence too: '%s'" % _said(label))
	var lone := _snap(true)
	lone["data"]["bond_interrupt"]["bonds"] = []
	(m[1] as RealmShell).set_snapshot(lone)
	if label.visible or _said(label) != "":
		return StageStopUITests._fail(m, "the line is hidden when the stop has no bonds")
	m[0].free()
	return { "ok": true }


## D-175 P1 to P3 with the Echo's pronouns, and the joining word and button words from the label map and the cta slots.
static func _t_words() -> Dictionary:
	for c: Array in [["fear", "her", "She's scared."], ["fear", "his", "He's scared."], ["damage", "his", "His Health is low."], ["both", "his", "Low on Health, and scared."], ["other", "her", ""]]:
		var got := BondChoiceBar.reason_line(c[0], c[1], c[1])
		if got != c[2]:
			return { "ok": false, "error": "%s reason '%s', want '%s'" % [c[0], got, c[2]] }
	StageWhyText.text("ui", "bond_list_and")
	var ui: Dictionary = StageWhyText._data["ui"]
	var old := str(ui.get("bond_list_and", ""))
	ui["bond_list_and"] = "&"
	var joined := BondChoiceBar.bonds_line(_phrased([{ "name": "Sena", "tier": 2 }, { "name": "Yaw", "tier": 2 }]))
	ui["bond_list_and"] = old
	var m := _shell(Vector2(1280, 720), _snap(true, ["Turn back", "Press on"]))
	var bar := _bar(m[2])
	var rescue := (bar.get_node("%BackTitle") as Label).text
	var abandon := (bar.get_node("%KeepTitle") as Label).text
	m[0].free()
	var src := FileAccess.get_file_as_string("res://ui/components/BondChoiceBar.gd")
	if joined != "Friendly with Sena & Yaw." or src.contains("Friendly with") or src.contains("Go back"):
		return { "ok": false, "error": "the words come from the label map and the snapshot: '%s'" % joined }
	if rescue != "Turn back" or abandon != "Press on":
		return { "ok": false, "error": "the button words follow the cta slots, got '%s' and '%s'" % [rescue, abandon] }
	return { "ok": true }


static func _t_focus() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(true))
	var screen := m[2] as StageExploreScreen
	var bar := _bar(screen)
	var c := bar.choices()
	var rescue := c.secondary_button()
	var abandon := c.primary_button()
	var got: Array = []
	screen.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
	var now := [1000]
	c.clock = func() -> int: return now[0]
	c.arm()
	bar.call("_process", 0.0)
	if rescue.has_focus() or abandon.has_focus():
		return StageStopUITests._fail(m, "no focus lands during the guard")
	now[0] = 1300
	bar.call("_process", 0.0)
	if not rescue.has_focus():
		return StageStopUITests._fail(m, "after the guard the focus lands on Go back (the safe answer)")
	if rescue.find_next_valid_focus() != abandon or abandon.find_prev_valid_focus() != rescue:
		return StageStopUITests._fail(m, "Tab order inside the bar is Go back, then Keep going")
	if rescue.focus_mode != Control.FOCUS_ALL or abandon.focus_mode != Control.FOCUS_ALL:
		return StageStopUITests._fail(m, "both answers take focus")
	var sanctum := screen.get_node("%ReturnButton") as Button
	var advance := screen.get_node("%AdvanceButton") as Button
	if not sanctum.disabled or not advance.disabled or advance.has_focus() or sanctum.has_focus():
		return StageStopUITests._fail(m, "Sanctum and Advance are disabled and hold no focus")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	(m[0] as Viewport).push_input(esc)
	if not got.is_empty() or not bar.is_shown():
		return StageStopUITests._fail(m, "Escape does nothing")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	(m[0] as Viewport).push_input(enter)
	var release := enter.duplicate() as InputEventKey
	release.pressed = false
	(m[0] as Viewport).push_input(release)
	var accepted: bool = got.size() == 1 and got[0].get("choice", "") == "rescue"
	m[0].free()
	return { "ok": accepted, "error": "Enter on the focused Go back sends one rescue answer, got %s" % str(got) }


static func _t_waiting() -> Dictionary:
	var m := _shell(Vector2(1280, 720), _snap(true))
	var shell := m[1] as RealmShell
	# Mockup v4 (D-94): the party card holds the glyph and its ring; the distressed Echo's card shows the Needs help pill instead.
	var hurt := shell.call("_card_for_id", "e0") as EchoCardItem
	var holder := shell.get_node("%PartyCard") as EchoCardItem
	if hurt == null or hurt.has_stop_glyph() or not holder.has_stop_glyph():
		return StageStopUITests._fail(m, "the glyph of a bond stop sits on the party card, not on the distressed Echo's card")
	if hurt.pill_kind != "needs_help" or not (hurt.get_node("%HelpPill") as Control).visible or (hurt.get_node("%BondTags") as Control).visible:
		return StageStopUITests._fail(m, "the distressed Echo's card shows the Needs help pill and hides its tags")
	if (hurt.get_node("%HelpPillLabel") as Label).text != StageWhyText.text("ui", "pill_needs_help"):
		return StageStopUITests._fail(m, "the pill word comes from the label map")
	if not holder.is_stop_waiting() or hurt.is_stop_waiting():
		return StageStopUITests._fail(m, "the holder shows the waiting ring")
	for child in shell.get_node("%EchoBar").get_children():
		if child is EchoCardItem and child != holder and (child as EchoCardItem).is_stop_waiting():
			return StageStopUITests._fail(m, "only the holder waits")
	var ring := holder.get_node("%WaitRing") as Control
	if ring.get_parent() != holder.get_node("%StopGlyph") or not ring.show_behind_parent:
		return StageStopUITests._fail(m, "the ring is drawn behind the existing glyph; no new glyph shape")
	var live: bool = holder.get("_motion").get("_wait") != null and (holder.get("_motion").get("_wait") as Tween).is_valid()
	if not live:
		return StageStopUITests._fail(m, "with motion the ring breathes")
	shell.set_snapshot(_snap(false))
	if holder.is_stop_waiting() or hurt.pill_kind != "":
		return StageStopUITests._fail(m, "no ring and no pill once the snapshot has no bond stop")
	StopMarkMotion.reduced = true
	shell.set_snapshot(_snap(true))
	var holder2 := shell.get_node("%PartyCard") as EchoCardItem
	var wait_tween: Variant = holder2.get("_motion").get("_wait")
	var still: bool = holder2.is_stop_waiting() and is_equal_approx((holder2.get_node("%WaitRing") as Control).modulate.a, 1.0) \
		and (wait_tween == null or not (wait_tween as Tween).is_valid())
	StopMarkMotion.reduced = false
	m[0].free()
	return { "ok": still, "error": "reduced motion: a static full ring and no tween" }


## A travel snapshot of `bond` or of a held contact popup, then the same snapshot again (a bank timer, a pack move) before the walk ends.
static func _walk_then_refresh(bond: bool) -> Array:
	var m := StageHazardCueTests._parked()
	var data := StageHazardUITests._data([])
	var snap := _snap(bond)
	for k: String in ["party_preview", "stop", "travel_why"]:
		data[k] = snap["data"][k]
	if bond:
		data["bond_interrupt"] = snap["data"]["bond_interrupt"]
	else:
		data["contact_pending"] = { "id": "c0" }
	data["turn_count"] = 1
	data["party_pos"] = { "col": 2, "row": 1 }
	data["traveled_path"] = StageHazardCueTests.PATH
	var travel := { "type": "flow.stage_explore", "data": data, "actions": snap["actions"] }
	var popups: Array = []
	(m[1] as StageExploreScreen).modal_requested.connect(func(id: StringName, _p: Dictionary) -> void: popups.append(id))
	(m[1] as StageExploreScreen).set_snapshot(travel)
	# Two steps walked: the refresh must not clear them.
	((m[1] as Node).get_node("%StepProgressBar") as Control).call("set_spent", 2)
	(m[1] as StageExploreScreen).set_snapshot(travel.duplicate(true))
	return [m, popups]


static func _t_refresh_during_walk() -> Dictionary:
	for choice: String in ["rescue", "abandon"]:
		var m: Array = _walk_then_refresh(true)[0]
		var screen := m[1] as StageExploreScreen
		var bar := _bar(screen)
		if bar.is_shown():
			return StageStopUITests._fail(m, "the bar must wait for the party to arrive")
		var spent := int((screen.get_node("%StepProgressBar") as Control).call("spent"))
		if spent != 2:
			return StageStopUITests._fail(m, "the walked steps stay spent, got %d" % spent)
		(screen.get("_travel_tween") as Tween).custom_step(60.0)
		if not bar.is_shown():
			return StageStopUITests._fail(m, "the bar must be there when the walk ends")
		var got: Array = []
		screen.action_requested.connect(func(a: Dictionary) -> void: got.append(a))
		var c := bar.choices()
		c.guard_seconds = 0.0
		(c.secondary_button() if choice == "rescue" else c.primary_button()).pressed.emit()
		if got != [{ "type": "stage.bond_interrupt.resolve", "choice": choice }]:
			return StageStopUITests._fail(m, "%s: want one answer, got %s" % [choice, str(got)])
		m[0].free()
	var held := _walk_then_refresh(false)
	var m2: Array = held[0]
	var popups: Array = held[1]
	var advance := (m2[1] as Node).get_node("%AdvanceButton") as Button
	if not popups.is_empty() or not advance.disabled:
		return StageStopUITests._fail(m2, "mid-walk: no popup and no Advance, got %s" % str(popups))
	((m2[1] as Node).get("_travel_tween") as Tween).custom_step(60.0)
	if popups != [&"realm.contact"] or advance.disabled:
		return StageStopUITests._fail(m2, "on arrival: the held popup once, and Advance as the snapshot says; got %s" % str(popups))
	m2[0].free()
	return { "ok": true }


static func _t_hold_cap() -> Dictionary:
	var m := StageHazardCueTests._parked()
	var screen := m[1] as StageExploreScreen
	var data := StageHazardUITests._data(StageHazardCueTests.THREE_KNOWN)
	var snap := _snap(true)
	for k: String in ["party_preview", "bond_interrupt", "stop", "travel_why"]:
		data[k] = snap["data"][k]
	data["presentation"] = StageHazardCueTests.CAP_PRES
	data["turn_count"] = 1
	data["party_pos"] = { "col": 2, "row": 1 }
	data["traveled_path"] = StageHazardCueTests.PATH
	data["hazard_beats"] = StageHazardCueTests._three_noticed()
	screen.set_snapshot({ "type": "flow.stage_explore", "data": data, "actions": snap["actions"] })
	var bar := _bar(screen)
	var holds: Dictionary = screen.call("_beat_holds", 3)
	var raw := 1.5
	var capped := 0.0
	for h: float in holds.values():
		capped += h
	if holds.is_empty() or capped >= raw or absf(capped - 0.9) > 0.01:
		return StageStopUITests._fail(m, "the fixture must hold longer than the cap: raw 1.5 s, capped %s" % str(holds))
	if bar.is_shown():
		return StageStopUITests._fail(m, "the bar waits for the walk and the mark")
	var tw := screen.get("_travel_tween") as Tween
	tw.custom_step(1.3)
	if bar.is_shown():
		return StageStopUITests._fail(m, "the bar must not show in the middle of the held walk")
	tw.custom_step(60.0)
	if not bar.is_shown() or not (screen.get_node("%AdvanceButton") as Button).disabled:
		return StageStopUITests._fail(m, "the bar shows after the walk and Advance stays disabled")
	var stop_tween := screen.get("_stop_tween") as Tween
	if stop_tween != null and stop_tween.is_valid():
		stop_tween.custom_step(600.0)
	screen.call("_cut_effects")
	screen.call("_finish_hazard_beats")
	if not bar.is_shown() or not (screen.get_node("%AdvanceButton") as Button).disabled:
		return StageStopUITests._fail(m, "no timer or cap may remove the bar before the snapshot clears the stop (D-13)")
	screen.set_snapshot({ "type": "flow.stage_explore", "data": StageHazardUITests._data([]), "actions": {} })
	var gone := not bar.is_shown()
	m[0].free()
	return { "ok": gone, "error": "the snapshot without the stop removes the bar" }


static func _t_reload() -> Dictionary:
	for _pass in range(2):
		var m := _bare(_snap(true))
		var bar := _bar(m[1])
		var now := [5000]
		bar.choices().clock = func() -> int: return now[0]
		bar.choices().arm()
		if not bar.is_shown() or not bar.choices().guard_active():
			return StageStopUITests._fail(m, "a screen built on a pending stop shows the bar with the guard armed")
		m[0].free()
	return { "ok": true }


## The runtime fixture of the bond stop, with every pair marked as met so the snapshot rows carry their bonds (the builder shows met pairs only).
static func _rt_met(n: int) -> FlowRuntime:
	var rt := StageBondInterruptTests._rt_c8(n)
	for edge_v in rt.flow_ctx.save_data["sanctum"]["bonds"]:
		(edge_v as Dictionary)["met"] = { "source": BondService.MET_SOURCE_LEGACY }
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)
	return rt


static func _t_dispatch() -> Dictionary:
	for choice: String in ["rescue", "abandon"]:
		var rt := _rt_met(3)
		var before: Dictionary = rt.flow_ctx.last_snapshot
		if not (before.get("data", {}) as Dictionary).has("bond_interrupt"):
			return { "ok": false, "error": "the fixture must hold a waiting stop" }
		var m := _shell(Vector2(1280, 720), before)
		var shell := m[1] as RealmShell
		var screen := m[2] as StageExploreScreen
		var bar := _bar(screen)
		var sent: Array = []
		shell.action_requested.connect(func(a: Dictionary) -> void:
			sent.append(a)
			rt.dispatch(a))
		var c := bar.choices()
		c.guard_seconds = 0.0
		var bond: Dictionary = before["data"]["bond_interrupt"]
		var line := (bar.get_node("%BondsLabel") as Label).tooltip_text
		var name_text := str(bond["name"])
		var expect := BondChoiceBar.bonds_line(bond["bonds"])
		if name_text.is_empty() or expect.is_empty() or line != expect or not line.contains(str((bond["bonds"] as Array)[0]["phrase"])):
			return StageStopUITests._fail(m, "%s: the bar names the Echo and her close partners from the snapshot: '%s' / '%s'" % [choice, line, expect])
		var button := c.primary_button() if choice == "abandon" else c.secondary_button()
		button.pressed.emit()
		button.pressed.emit()
		if sent.size() != 1 or sent[0].get("choice", "") != choice:
			return StageStopUITests._fail(m, "%s: one action with the choice id, got %s" % [choice, str(sent)])
		var after: Dictionary = rt.flow_ctx.last_snapshot
		if (after.get("data", {}) as Dictionary).has("bond_interrupt") or str(after.get("type", "")) != FlowStateIds.STAGE_EXPLORE:
			return StageStopUITests._fail(m, "%s: the answered snapshot has no stop" % choice)
		shell.set_snapshot(after)
		# The moment after the answer (D4-3) is finished before the screen is read.
		screen.finish_bond_answer()
		# The walk hides the mark with a short fade. Finish that too.
		for card: Node in StageStopUITests._cards(shell) + [shell.get_node("%PartyCard")]:
			var fade := (card.get("_motion") as StopMarkMotion).get("_fade") as Tween
			if fade != null and fade.is_valid():
				fade.custom_step(100.0)
		var benched := StageBondInterruptTests._bench(rt)
		var out := shell.call("_card_for_id", str(bond["echo_id"])) as EchoCardItem
		var ok_cards: bool = (out != null and out.pill_kind == "out") if choice == "abandon" else (benched.is_empty() and out != null and out.pill_kind != "out")
		if bar.is_shown() or not ok_cards or (screen.get_node("%ReturnButton") as Button).disabled or (screen.get_node("%AdvanceButton") as Button).disabled:
			return StageStopUITests._fail(m, "%s: after the answer the bar is gone, Advance and Sanctum work, and the card is %s" % [choice, "Out" if choice == "abandon" else "normal"])
		# Mockup v4 rescued and abandoned: no card shows the mark. data.stop names the Echo only while the party stays on the stop cell.
		var holders := StageStopUITests._cards(shell).filter(func(c: Node) -> bool: return (c as EchoCardItem).has_stop_glyph())
		if not holders.is_empty() or (shell.get_node("%PartyCard") as EchoCardItem).has_stop_glyph() or str((after["data"]["stop"] as Dictionary).get("echo_id", "")).is_empty() != (choice == "rescue"):
			return StageStopUITests._fail(m, "%s: the answered stop shows no glyph on any card (data.stop %s)" % [choice, str(after["data"]["stop"])])
		var adv := screen.get_node("%AdvanceButton") as Button
		var rest := choice == "rescue"
		if bool((after["data"] as Dictionary).get("tending", false)) != rest \
				or adv.text != (StageWhyText.text("ui", "advance_rest_here") if rest else str(screen.get("_advance_text"))) or (adv.icon != null) != rest:
			return StageStopUITests._fail(m, "%s: Advance reads '%s' (icon %s); want Rest here with the pause icon only after a rescue" % [choice, adv.text, str(adv.icon != null)])
		m[0].free()
	return { "ok": true }


## D-180: the reason line, and one line of costs in words under each title, joined with a middle dot. A cost that does not
## apply is left out; with none the title stands alone and the buttons keep their size.
static func _t_costs() -> Dictionary:
	var ui := func(key: String) -> String: return StageWhyText.text("ui", key)
	var snap := _snap(true)
	snap["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 6, "ekwan": 2, "tending": 1, "band": "heavy" },
		"abandon": { "benched": true, "bond": "thinner" } }
	var m := _shell(Vector2(1280, 720), snap)
	var bar := _bar(m[2])
	var back_cost := bar.get_node("%BackCost") as Label
	var keep_cost := bar.get_node("%KeepCost") as Label
	var want_back := "6 %s · 2 %s · %s" % [ui.call("answer_cost_ase"), ui.call("answer_cost_ekwan"), ui.call("bond_cost_rest")]
	var want_keep := "%s · %s" % [ui.call("bond_cost_sits_out"), ui.call("bond_cost_thinner")]
	if back_cost.text != want_back or keep_cost.text != want_keep or not back_cost.is_visible_in_tree() or not keep_cost.is_visible_in_tree():
		return StageStopUITests._fail(m, "costs '%s' / '%s', want '%s' / '%s'" % [back_cost.text, keep_cost.text, want_back, want_keep])
	var cause := bar.get_node("%CauseLabel") as Label
	if cause.text != BondChoiceBar.reason_line("damage", "her", "her") or not cause.visible or cause.text.contains("Efua"):
		return StageStopUITests._fail(m, "the cause line comes from ui.bond_cause_damage, got '%s'" % cause.text)
	var back := bar.choices().secondary_button()
	var keep := bar.choices().primary_button()
	if back.accessibility_name != "Go back, " + want_back.replace(" · ", ", ") or keep.accessibility_name != "Keep going, " + want_keep.replace(" · ", ", "):
		return StageStopUITests._fail(m, "the screen reader names carry the word and the costs: '%s' / '%s'" % [back.accessibility_name, keep.accessibility_name])
	for pair: Array in [[back, back_cost], [keep, keep_cost]]:
		if not _vp(pair[0]).grow(0.5).encloses(_vp(pair[1])):
			return StageStopUITests._fail(m, "each cost line sits inside its own button")
	# D-176: the last Echo. "Path ends" takes the place of "Stays behind".
	var last := _snap(true)
	last["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 6 }, "abandon": { "benched": false, "ends_path": true, "bond": "none" } }
	(m[1] as RealmShell).set_snapshot(last)
	if keep_cost.text != ui.call("bond_cost_path_ends"):
		return StageStopUITests._fail(m, "an ending path says so: '%s'" % keep_cost.text)
	var none := _snap(true)
	none["data"]["bond_interrupt"]["cause"] = "something_new"
	none["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 0, "tending": 0 }, "abandon": { "benched": false, "bond": "none" } }
	(m[1] as RealmShell).set_snapshot(none)
	StageStopUITests._settle_layout(m[1])
	if back_cost.visible or keep_cost.visible or back.size != keep.size or back.size != Vector2(BUTTON_W[1], BUTTON_H[1]):
		return StageStopUITests._fail(m, "no costs: titles alone, buttons as before: %s %s" % [str(back.size), str(keep.size)])
	if cause.visible:
		return StageStopUITests._fail(m, "an unknown cause shows no line")
	m[0].free()
	return { "ok": true }


## Mockup v4 (D-94): Advance stays in view, disabled, with the pause icon and the waiting word; the band spans the width and holds every card.
static func _t_band() -> Dictionary:
	for size: Vector2 in SIZES:
		var m := _shell(size, _snap(true))
		var shell := m[1] as RealmShell
		var screen := m[2] as StageExploreScreen
		var adv := screen.get_node("%AdvanceButton") as Button
		if not adv.disabled or adv.text != StageWhyText.text("ui", "advance_waiting") or adv.icon == null or adv.theme_type_variation != &"PathAdvanceWaiting":
			return StageStopUITests._fail(m, "while the stop waits Advance shows the pause icon and the waiting word")
		var band := _vp(shell.get_node("%PathBand") as Control)
		var band_h := PathHudSizes.band_height({}, size.y)
		if not shell.get_node("%PathBand").visible or absf(band.size.x - size.x) > 0.5 or absf(band.end.y - size.y) > 0.5 or absf(band.size.y - band_h) > 0.5:
			return StageStopUITests._fail(m, "the band is full width at the bottom edge, %s high, at %s: %s" % [str(band_h), str(size), str(band)])
		# 960x540 is below the supported floor (AGENTS.md, D-39): four cards may still need the scroll fallback there.
		var frame := _vp(shell.get_node("%EchoBarFrame") as Control)
		if size.y < 700.0:
			shell.set_snapshot(_snap(false))
			m[0].free()
			continue
		if not band.encloses(frame):
			return StageStopUITests._fail(m, "the cards sit inside the band at %s: band %s frame %s" % [str(size), str(band), str(frame)])
		var scroll := shell.get_node("%EchoBarScroll") as ScrollContainer
		if scroll.get_h_scroll_bar().visible:
			return StageStopUITests._fail(m, "the party of four fits without a scroll bar at %s" % str(size))
		var region := _vp(screen.get_node("%BottomHudRegion") as Control)
		if absf(band.position.y - region.end.y - PathHudSizes.band_gap({}, size.y)) > 0.5:
			return StageStopUITests._fail(m, "the clear space above the band is the band gap at %s" % str(size))
		shell.set_snapshot(_snap(false))
		if adv.text != "Advance →" or adv.icon != null or adv.theme_type_variation != &"RealmModalPrimaryButton":
			return StageStopUITests._fail(m, "Advance returns to its own word and look once the stop clears")
		m[0].free()
	return { "ok": true }


## What does not fit 2 lines becomes "and N more" by whole names; the tooltip and the accessible name keep the full line.
## Mutations: drop the "and N more", or cut a name to fit -> red.
static func _t_close_trim() -> Dictionary:
	var snap := _snap(true)
	var bonds: Array = []
	var names := ["Adwoaa Kwarteng", "Ewurabena Boadu", "Emmanuel Agyapong", "Kwabena Owusu", "Akosua Mensah", "Adutwumwaa Darko", "Abena Sarpong"]
	for i in names.size():
		bonds.append({ "echo_id": "p%d" % i, "name": names[i], "tier": [5, 4, 3, 2, 1, -1, -2][i] })
	snap["data"]["bond_interrupt"]["bonds"] = _phrased(bonds)
	for size: Vector2 in SIZES:
		var m := _shell(size, snap)
		var bar := _bar(m[2])
		StageStopUITests._settle_layout(m[1])
		var line := bar.get_node("%BondsLabel") as Label
		var full := BondChoiceBar.bonds_line(bonds)
		var shown := _said(line)
		var tag := "%s: " % str(size)
		if _lines(line) > 2 or line.tooltip_text != full or not bar.accessibility_name.contains(full):
			return StageStopUITests._fail(m, tag + "2 lines, full line in tooltip and name: '%s' (%d lines)" % [shown, _lines(line)])
		var listed := names.filter(func(n: String) -> bool: return shown.contains(n.get_slice(" ", 0))).size()
		# Seven levels, so the hidden ones differ from the last shown: the count is its own sentence.
		var more := StageWhyText.text("ui", "bond_choice_close_more_sentence").replace("{n}", str(names.size() - listed))
		if listed < 1 or listed >= names.size() or not shown.ends_with(" %s." % more):
			return StageStopUITests._fail(m, tag + "whole names, then '%s': '%s'" % [more, shown])
		if _vp(bar).size.y > 80.5:
			return StageStopUITests._fail(m, tag + "the bar keeps its height, got %s" % str(_vp(bar).size.y))
		m[0].free()
	return { "ok": true }


## The longest party names with every P form and the worst cost row: nothing is cut, every partner is named, the text block
## fits the 80 bar. Below the supported floor (960x540) only the bar height is checked.
static func _t_short_names() -> Dictionary:
	var row := func(who: String, tier: int) -> Dictionary: return { "echo_id": who, "name": who, "tier": tier }
	var sets: Array = [
		_phrased([row.call("Adutwumwaa Acheampong", 3), row.call("Ewurabena Boadu", 3), row.call("Emmanuel Agyapong", 3)]),
		_phrased([row.call("Adutwumwaa Acheampong", 2), row.call("Ewurabena Boadu", 2), row.call("Emmanuel Agyapong", -4)]),
	]
	for size: Vector2 in SIZES:
		for bonds: Array in sets:
			for cause_id: String in ["fear", "damage", "both"]:
				var snap := _snap(true)
				var d: Dictionary = snap["data"]["bond_interrupt"]
				(snap["data"]["party_preview"] as Array)[0]["name"] = "Kwabena Owusu-Ansah"
				d["name"] = "Kwabena Owusu-Ansah"
				d["cause"] = cause_id
				d["bonds"] = bonds
				d["costs"] = { "rescue": { "ase": 45, "ekwan": 12, "tending": 1 }, "abandon": { "benched": true, "bond": "thinner" } }
				var m := _shell(size, snap)
				var bar := _bar(m[2])
				StageStopUITests._settle_layout(m[1])
				var shown := _said(bar.get_node("%BondsLabel"))
				var cause := _said(bar.get_node("%CauseLabel"))
				var block := (bar.get_node("%TextArea").get_node("TextColumn") as Control).get_combined_minimum_size().y
				var tag := "%s %s: " % [str(size), cause_id]
				if _vp(bar).size.y > 80.5:
					return StageStopUITests._fail(m, tag + "the bar keeps its height: %s '%s' / '%s'" % [str(_vp(bar).size.y), cause, shown])
				if size.y >= 700.0:
					var all_named := ["Adutwumwaa", "Ewurabena", "Emmanuel"].all(func(n: String) -> bool: return shown.contains(n))
					# A reason on two lines leaves one line for the partners, so very long names become a count (V2-PROG-017 D-34).
					var wrapped: bool = (bar.get_node("%CauseLabel") as Label).text.contains("\n")
					var counted: bool = wrapped and str(shown).contains("3")
					if shown.contains("…") or cause.contains("…") or not (all_named or counted) or block > 76.5:
						return StageStopUITests._fail(m, tag + "every partner named in a block of %s: '%s' / '%s'" % [str(block), cause, shown])
				m[0].free()
	return { "ok": true }


## D-180: the text takes what two equal buttons leave, and both widen together when a cost line needs it.
static func _t_text_column() -> Dictionary:
	# [Keep going costs, column floor per size].
	var cases := [[{}, [200.0, 220.0, 290.0]], [{ "benched": true, "bond": "thinner" }, [120.0, 200.0, 290.0]]]
	var snap := _snap(true)
	for case: Array in cases:
		snap["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 6, "tending": 1 }, "abandon": case[0] }
		for i in SIZES.size():
			var m := _shell(SIZES[i], snap)
			var bar := _bar(m[2])
			var area := bar.get_node("%TextArea") as Control
			if area.custom_minimum_size.x < case[1][i] or _vp(area).end.x > _vp(bar.choices().secondary_button()).position.x - 7.5:
				return StageStopUITests._fail(m, "%s: text column %s, want at least %s, clear of the buttons" % [str(SIZES[i]), str(area.custom_minimum_size.x), str(case[1][i])])
			StageStopUITests._settle_layout(m[1])
			for pair: Array in [[bar.choices().secondary_button(), "%BackTitle"], [bar.choices().primary_button(), "%KeepTitle"]]:
				var button := pair[0] as Button
				var need := (bar.get_node(pair[1]) as Label).get_combined_minimum_size().x + 20.0
				if button.size.x + 0.5 < need or button.size.y < 48.0:
					return StageStopUITests._fail(m, "%s: button %s must hold its title (%s) and be 48 high, got %s" % [str(SIZES[i]), button.name, str(need), str(button.size)])
			m[0].free()
	return { "ok": true }


## Both buttons are one size: the share width, or the longer cost line and its margins. The bar keeps its slot and height.
static func _t_ekwan_width() -> Dictionary:
	for i in SIZES.size():
		var size := SIZES[i]
		var snap := _snap(true)
		var m := _shell(size, snap)
		var bar := _bar(m[2])
		var back := bar.choices().secondary_button()
		var keep := bar.choices().primary_button()
		var bar_size := bar.size
		var both := { "benched": true, "bond": "thinner" }
		var widths: Array = []
		for cost: Array in [[6, 0, both], [45, 12, both], [6, 0, {}]]:
			var next := snap.duplicate(true)
			next["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": cost[0], "ekwan": cost[1], "tending": 1 }, "abandon": cost[2] }
			(m[1] as RealmShell).set_snapshot(next)
			var want: float = BUTTON_W[i]
			for name: String in ["%BackCost", "%KeepCost"]:
				var label := bar.get_node(name) as Label
				var text_w := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
				# At least 10 units on each side of the longest cost line.
				want = maxf(want, ceilf(text_w + 20.0))
			widths.append(back.custom_minimum_size.x)
			if back.custom_minimum_size != keep.custom_minimum_size or absf(back.custom_minimum_size.x - want) > 0.5 or bar.size != bar_size:
				return StageStopUITests._fail(m, "%s cost %s: buttons %s / %s, want %s, bar %s" % [str(size), str(cost), str(back.custom_minimum_size), str(keep.custom_minimum_size), str(want), str(bar.size)])
		# The 154 buttons of the narrow size must widen, or this test proves nothing.
		if size.y < 600.0 and widths[0] <= widths[2]:
			return StageStopUITests._fail(m, "%s: the long cost line must widen the buttons: %s" % [str(size), str(widths)])
		m[0].free()
	return { "ok": true }


## The name shortens by whole word, the reason stays whole on one or two lines (Jeff, V2-PROG-017: the low-Health line wraps), nothing ends in an ellipsis and the bar keeps its 80 height.
static func _t_cause_whole_words() -> Dictionary:
	var line := BondChoiceBar.reason_line("both", "her", "her")
	for size: Vector2 in SIZES:
		var snap := _snap(true)
		(snap["data"]["party_preview"] as Array)[0]["name"] = "Emmanuel Agyapong-Boadu Kwarteng"
		snap["data"]["bond_interrupt"]["name"] = "Emmanuel Agyapong-Boadu Kwarteng"
		snap["data"]["bond_interrupt"]["cause"] = "both"
		var m := _shell(size, snap)
		var bar := _bar(m[2])
		var cause := bar.get_node("%CauseLabel") as Label
		var who := bar.get_node("%NameLabel") as Label
		var room := (bar.get_node("%TextArea") as Control).custom_minimum_size.x
		var tag := "at %s: " % str(size)
		for label: Label in [cause, who]:
			var width := 0.0
			for text_line: String in label.text.split("\n"):
				width = maxf(width, label.get_theme_font("font").get_string_size(text_line, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x)
			if label.text.contains("…") or width > room + 0.5:
				return StageStopUITests._fail(m, tag + "'%s' must fit the %s column by whole words" % [label.text, str(room)])
		if cause.text.replace("\n", " ") != line or not who.text.begins_with("Emmanuel") or not bar.accessibility_name.contains(line):
			return StageStopUITests._fail(m, tag + "the whole reason and a whole-word name: '%s' / '%s'" % [cause.text, who.text])
		if _vp(bar).size.y > 80.5:
			return StageStopUITests._fail(m, tag + "the bar keeps its 80 height, got %s" % str(_vp(bar).size.y))
		m[0].free()
	return { "ok": true }


## ANSWERS #89: the live text equals the approved set in the fixture, key for key.
## Mutation: change one letter of any wired line -> red.
static func _t_approved_copy() -> Dictionary:
	var fx: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/BondApprovedCopy.json"))
	if not (fx is Dictionary):
		return { "ok": false, "error": "fixture does not parse" }
	var want: Dictionary = fx
	want.erase("_status")
	var live := {}
	for key: String in ["bond_cause_damage", "bond_cause_fear", "bond_cause_both", "answer_bond_apart", "answer_bond_closer", "answer_cost_none",
			"answer_cost_ase", "answer_cost_ekwan", "answer_fear", "bond_cost_rest", "bond_cost_sits_out", "bond_cost_thinner", "bond_cost_path_ends",
			"resolve_bond_pair", "resolve_bond_a11y", "resolve_bond_a11y_same", "advance_waiting", "advance_rest_here", "pill_needs_help", "pill_out",
			"popover_bonds_title", "resolve_bonds_title", "popover_why_title", "popover_close", "close_why", "bond_list_and",
			"bond_choice_close_more"]:
		live[key] = StageWhyText.text("ui", key)
	for key: String in StageBondInterrupt.ANSWER_LINES:
		live["line_" + key] = StageBondInterrupt.ANSWER_LINES[key]
	for key: String in BondService.REASON_WORDS:
		live["reason_" + key] = BondService.REASON_WORDS[key]
	for key: String in BondService.LEFT_BEHIND_WORDS:
		live["left_behind_" + key] = BondService.LEFT_BEHIND_WORDS[key]
	for key: String in BondService.RITE_FALLOUT_WORDS:
		live["rite_" + key] = BondService.RITE_FALLOUT_WORDS[key]
	for tier in range(-5, 6):
		if tier != 0:
			live["phrase_" + BondService.get_tier_name(tier).to_lower()] = BondService.get_tier_phrase(tier)
	live["unknown_echo"] = BondService._display_name({}, "nobody")
	live["rescue_lost_name"] = PayoutCausePresentation.row_name("rescue_lost", "")
	live["rescue_lost_tooltip"] = PayoutCausePresentation.tooltip("rescue_lost", { "lost_ase": 5, "lost_ekwan": 2 }, "stage")
	live["all_benched_line"] = CarriedHomePresentation.ALL_BENCHED_LINE
	live["all_benched_banner"] = CarriedHomePresentation.RETREAT_TITLE
	live["thread_marked_line"] = CarriedHomePresentation.THREAD_MARKED_LINE
	var rt := StageBondInterruptTests._rt_c5(2, [[0, 1, 50]])
	var actions: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 1)["actions"]
	for choice: String in ["rescue", "abandon"]:
		live["choice_" + choice] = (actions.get("cta.bond_" + choice, {}) as Dictionary).get("label", "")
	var section := (load("res://ui/components/BondsSection.tscn") as PackedScene).instantiate()
	for label: Label in section.find_children("*", "Label", true, false):
		if label.text == str(want.get("no_bonds", "")):
			live["no_bonds"] = label.text
	section.free()
	for key: String in want.keys() + live.keys():
		if want.get(key) != live.get(key):
			return { "ok": false, "error": "%s is '%s', approved '%s'" % [key, str(live.get(key)), str(want.get(key))] }
	# {them} follows the gender of the abandoned Echo.
	var bonds: Array = BondService.apply_marks([], [{ "a": "s", "b": "x", "mark": BondService.left_behind_mark("x") }])
	for row: Array in [["male", "him"], ["female", "her"]]:
		var got: Array = BondService.left_behind_lines(bonds, "x", [{ "id": "x", "name": "Kofi", "gender": row[0] }])
		if got != [{ "dir": "was", "text": str(want["left_behind_was"]).replace("{them}", row[1]) }]:
			return { "ok": false, "error": "%s was-line: %s" % [row[0], str(got)] }
	return { "ok": true }


## Mockup v4 rescued: while data.tending is true the Advance button reads the label map's Rest here with the pause icon, enabled;
## the action it sends is the plain Advance. Without the flag it is Advance again; a waiting stop still reads Waiting.
static func _t_rest_here() -> Dictionary:
	var snap := _snap(false)
	snap["data"]["stop"] = { "kind": "", "col": 1, "row": 1, "echo_id": "" }
	snap["data"]["tending"] = true
	var m := _shell(Vector2(1280, 720), snap)
	var screen := m[2] as StageExploreScreen
	var adv := screen.get_node("%AdvanceButton") as Button
	if adv.text != StageWhyText.text("ui", "advance_rest_here") or adv.icon == null or adv.disabled or adv.theme_type_variation != &"PathAdvanceRest":
		return StageStopUITests._fail(m, "tending: Advance must read Rest here with the pause icon, got '%s'" % adv.text)
	var ink := Color(0.23921569, 0.15686275, 0.09019608, 1)
	if adv.get_theme_color("icon_normal_color") != ink:
		return StageStopUITests._fail(m, "the pause icon is ink on the gold button")
	if str(screen.get("_cached_advance_action").get("type", "")) != "stage.advance_turn":
		return StageStopUITests._fail(m, "Rest here sends the plain Advance action")
	snap["data"].erase("tending")
	(m[1] as RealmShell).set_snapshot(snap)
	if adv.text != str(screen.get("_advance_text")) or adv.icon != null:
		return StageStopUITests._fail(m, "without tending the button reads Advance again, got '%s'" % adv.text)
	(m[1] as RealmShell).set_snapshot(_snap(true))
	if adv.text != StageWhyText.text("ui", "advance_waiting"):
		return StageStopUITests._fail(m, "a waiting stop still reads Waiting, got '%s'" % adv.text)
	m[0].free()
	return { "ok": true }


## D-162: the pause icon and the word are centred together. The button keeps its size and place.
static func _t_pause_pair() -> Dictionary:
	for size: Vector2 in SIZES:
		var rest := _snap(false)
		rest["data"]["stop"] = { "kind": "", "col": 1, "row": 1, "echo_id": "" }
		var m := _shell(size, rest)
		var shell := m[1] as RealmShell
		var adv := (m[2] as StageExploreScreen).get_node("%AdvanceButton") as Button
		var icon := adv.get_node("AdvancePairIcon") as TextureRect
		var plain := adv.get_rect()
		if icon.visible:
			return StageStopUITests._fail(m, "plain Advance has no icon")
		var tending := rest.duplicate(true)
		tending["data"]["tending"] = true
		for snap: Dictionary in [tending, _snap(true)]:
			shell.set_snapshot(snap)
			StageStopUITests._settle_layout(shell)
			icon.get_parent().emit_signal("draw")
			var word := adv.get_theme_font("font").get_string_size(adv.text, HORIZONTAL_ALIGNMENT_LEFT, -1, adv.get_theme_font_size("font_size")).x
			var sep := float(adv.get_theme_constant("h_separation"))
			var box := adv.get_theme_stylebox("disabled" if adv.disabled else "normal")
			var left := box.get_margin(SIDE_LEFT) + icon.size.x + sep
			var word_x := left + (adv.size.x - box.get_margin(SIDE_RIGHT) - left - word) * 0.5
			var tag := "%s '%s': " % [str(size), adv.text]
			if not icon.visible or icon.texture == null or not _draws_nothing(adv.icon):
				return StageStopUITests._fail(m, tag + "only the pair icon draws the pause")
			if absf(icon.position.x + icon.size.x + sep - word_x) > 1.5 or absf(icon.position.x + (icon.size.x + sep + word) * 0.5 - adv.size.x * 0.5) > 1.0:
				return StageStopUITests._fail(m, tag + "icon %s, word at %s, button %s" % [str(icon.position.x), str(word_x), str(adv.size.x)])
			if adv.get_rect() != plain:
				return StageStopUITests._fail(m, tag + "the button must not move or grow: %s was %s" % [str(adv.get_rect()), str(plain)])
		m[0].free()
	return { "ok": true }


## The button's own icon only holds room: any visible pixel is a second mark beside the word.
static func _draws_nothing(texture: Texture2D) -> bool:
	var gradient := (texture as GradientTexture2D).gradient if texture is GradientTexture2D else null
	return gradient != null and Array(gradient.colors).all(func(c: Color) -> bool: return c.a == 0.0)


static func _t_line_14() -> Dictionary:
	var snap := _snap(true)
	var rows: Array = snap["data"]["party_preview"]
	rows[0]["name"] = "Ekow Boateng"
	var bonds: Array = []
	for who: String in ["Emmanuel Agyapong", "Ewurabena Boadu", "Adwoaa Kwarteng"]:
		bonds.append({ "echo_id": who, "name": who, "tier": 3, "tier_name": "Trusted", "strength": 60, "bond_type": "friend" })
	_phrased(bonds)
	rows[0]["bonds"] = bonds
	rows[0]["bond_levels"] = _levels(3, 0)
	var d: Dictionary = snap["data"]["bond_interrupt"]
	d["name"] = "Ekow Boateng"
	d["bonds"] = bonds
	d["costs"] = { "rescue": { "ase": 6, "ekwan": 2, "tending": 1 }, "abandon": { "benched": true, "bond": "thinner" } }
	var m := _shell(Vector2(1280, 720), snap)
	var bar := _bar(m[2])
	var line := bar.get_node("%BondsLabel") as Label
	var shown := _said(line)
	if line.get_theme_font_size("font_size") != 14:
		return StageStopUITests._fail(m, "the bonds line is 14 at 720")
	var block := (bar.get_node("%TextArea").get_node("TextColumn") as Control).get_combined_minimum_size().y
	if not shown.contains("Emmanuel") or _lines(line) > 2 or block > 76.5 or absf(bar.size.y - 80.0) > 0.5:
		return StageStopUITests._fail(m, "a named bond in an 80 bar: '%s', %d lines, block %s, height %s" % [shown, _lines(line), str(block), str(bar.size.y)])
	m[0].free()
	return { "ok": true }


static func _t_spoken() -> Dictionary:
	var snap := _snap(true)
	snap["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 6, "tending": 1 }, "abandon": {} }
	var m := _shell(Vector2(1280, 720), snap)
	var screen := m[2] as StageExploreScreen
	var bar := _bar(screen)
	var cause := BondChoiceBar.reason_line("damage", "her", "her")
	for button: Button in [bar.choices().secondary_button(), bar.choices().primary_button()]:
		if not button.accessibility_description.contains("Efua") or not button.accessibility_description.contains(cause):
			return StageStopUITests._fail(m, "each button says who and why: '%s'" % button.accessibility_description)
	if not bar.choices().secondary_button().accessibility_name.contains("6 Ase"):
		return StageStopUITests._fail(m, "the cost is spoken with Ase: '%s'" % bar.choices().secondary_button().accessibility_name)
	var bond_line := screen.get_node("%BondNotice").get_node("%NoticeLabel") as Label
	var chip := (m[1] as RealmShell).get_node("%CoinChip") as RisingChip
	var chip_label := chip.get_node("ChipRow/ChipLabel") as Label
	# 1 = polite (DisplayServer.AccessibilityLiveMode).
	if int(bar.accessibility_live) != 1 or int(bond_line.accessibility_live) != 1 or int(chip_label.accessibility_live) != 1:
		return StageStopUITests._fail(m, "the stop, the bond line and the chips are announced politely")
	chip.fill("-6", true, false, {}, 720.0)
	chip.set_spoken("-6 Ase")
	var named := chip_label.accessibility_name
	chip.fill("Fear", true, true, {}, 720.0)
	chip.set_spoken("Fear")
	if named != "-6 Ase" or chip_label.accessibility_name != "" or chip.accessibility_name != "":
		return StageStopUITests._fail(m, "a chip has one spoken text, on its label only")
	m[0].free()
	return { "ok": true }
