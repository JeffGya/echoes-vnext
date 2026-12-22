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
## Expected values per size from mockup v4 (D-94; share x height with floor and cap): button height and width, bar height and width,
## and the clear space from the bar's bottom to the band top (band gap minus half the bar over the row: 72 - 12 = 60 at 720).
const BUTTON_H := [56.0, 56.0, 72.0]
const BUTTON_W := [154.0, 155.0, 232.0]
const BAR_H := [80.0, 80.0, 80.0]
const BAR_W := [560.0, 644.0, 860.0]
const GAP := [42.0, 60.0, 96.0]


static func register(runner: CoreTestRunner) -> void:
	var t := BondChoiceBarUITests
	BondAnswerTests.register(runner)
	runner.register_test("bond_choice_ui/structure_and_sizes_three_sizes", Callable(t, "_t_structure"))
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
	runner.register_test("bond_choice_ui/each_button_grows_for_its_costs_and_shrinks_back", Callable(t, "_t_ekwan_width"))
	runner.register_test("bond_choice_ui/advance_waits_and_the_band_holds_the_cards", Callable(t, "_t_band"))
	runner.register_test("bond_choice_ui/bonds_line_drops_whole_entries_to_fit_two_lines", Callable(t, "_t_close_trim"))
	runner.register_test("bond_choice_ui/names_shorten_before_the_level_counts", Callable(t, "_t_short_names"))
	runner.register_test("bond_choice_ui/fallback_line_counts_whole_level_groups_on_one_line", Callable(t, "_t_fallback_levels"))
	runner.register_test("bond_choice_ui/narrow_buttons_leave_the_text_column_at_least_the_mockup_width", Callable(t, "_t_text_column"))
	runner.register_test("bond_choice_ui/name_and_cause_line_shorten_by_whole_word_no_ellipsis_at_supported_sizes", Callable(t, "_t_cause_whole_words"))
	runner.register_test("bond_choice_ui/advance_reads_rest_here_only_while_tending", Callable(t, "_t_rest_here"))
	runner.register_test("bond_choice_ui/pause_icon_sits_beside_the_word_and_the_button_does_not_change", Callable(t, "_t_pause_pair"))
	runner.register_test("bond_choice_ui/bonds_line_is_14_in_an_80_bar_with_a_name_at_the_largest_row", Callable(t, "_t_line_14"))
	runner.register_test("bond_choice_ui/screen_reader_hears_who_why_the_cost_and_the_stop", Callable(t, "_t_spoken"))


## The stopped Echo's bond rows as core builds them: strongest first by absolute strength, both signs, no neutral tie.
static func _stop_bonds() -> Array:
	return [
		{ "echo_id": "e1", "name": "Sena", "tier": 3, "tier_name": "Trusted", "strength": 55, "bond_type": "friend" },
		{ "echo_id": "e3", "name": "Yaw", "tier": -2, "tier_name": "Tense", "strength": -40, "bond_type": "rival" },
		{ "echo_id": "e2", "name": "Kweku", "tier": 2, "tier_name": "Friendly", "strength": 30, "bond_type": "friend" },
	]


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
		d["bond_interrupt"] = { "echo_id": "e0", "name": "Efua", "cause": "damage", "candidates": [], "bonds": _stop_bonds() }
		for i in range(2):
			var choice: String = ["rescue", "abandon"][i]
			(snap["actions"] as Dictionary)["cta.bond_" + choice] = { "type": "stage.bond_interrupt.resolve", "choice": choice, "label": labels[i], "slot": "cta.bond_" + choice }
	return snap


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
			# The bar is BAR_H; it grows (both ways, centred on the row) only when the close line needs its second line.
			var one_line := (bar.get_node("%BondsLabel") as RichTextLabel).get_line_count() <= 1
			if rect.size.y < BAR_H[i] - 0.5 or (one_line and absf(rect.size.y - BAR_H[i]) > 0.5) or rect.size.y > BAR_H[i] + 8.0:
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
			for arrow: String in ["%BackArrow", "%KeepArrow"]:
				if not (bar.get_node(arrow) as Control).is_visible_in_tree() or (bar.get_node(arrow) as TextureRect).texture == null:
					return StageStopUITests._fail(m, tag + "each answer carries its arrow")
			if _vp(abandon).position.x - _vp(rescue).end.x < 8.0 or not rect.encloses(_vp(rescue)) or not rect.encloses(_vp(abandon)):
				return StageStopUITests._fail(m, tag + "the buttons need 8 units between them and must sit inside the bar")
			if rescue.position.x >= abandon.position.x:
				return StageStopUITests._fail(m, tag + "order is Go back (rescue) on the left, Keep going (abandon) on the right")
			var line := bar.get_node("%BondsLabel") as RichTextLabel
			# Mockup v4: 14 px (D-162), at most two lines, names bold; a longer line drops whole entries ("and N more"); the tooltip holds all of it.
			var used := _long_names(_snap(true)) if long_line else _snap(true)
			var full := BondChoiceBar.bonds_line(str(used["data"]["bond_interrupt"]["name"]), used["data"]["bond_interrupt"]["bonds"])
			var count_tag := EchoCardItem.levels_line(_levels(2, 1))
			if line.get_theme_font_size("normal_font_size") != 14 or line.get_theme_font_size("bold_font_size") != 14 or not line.visible \
					or line.get_line_count() > 2 or line.tooltip_text != full or not (line.text.contains("[b]") or line.text == count_tag):
				return StageStopUITests._fail(m, tag + "the line must show at 14 on at most 2 lines with bold names, with the full line as tooltip: '%s' / '%s'" % [line.text, line.tooltip_text])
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


static func _t_close_line() -> Dictionary:
	var snap := _snap(true)
	var line := BondChoiceBar.bonds_line("Efua", snap["data"]["bond_interrupt"]["bonds"])
	if line != "Efua's bonds: Sena Trusted, Yaw Tense, Kweku Friendly":
		return { "ok": false, "error": "both signs together, in the order the snapshot gives; got '%s'" % line }
	if BondChoiceBar.bonds_line("Efua", []) != "":
		return { "ok": false, "error": "no bonds gives an empty line" }
	var mid: Array = [{ "echo_id": "e3", "name": "Yaa", "tier": 1, "tier_name": "Familiar", "strength": 12, "bond_type": "neutral" }, { "echo_id": "e1", "name": "Sena", "tier": -1, "tier_name": "Wary", "strength": -9, "bond_type": "" }]
	if BondChoiceBar.bonds_line("Efua", mid) != "Efua's bonds: Yaa Familiar, Sena Wary":
		return { "ok": false, "error": "mid tiers are bonds too: the line lists them with their words" }
	var swapped: Array = [_stop_bonds()[2], _stop_bonds()[1], _stop_bonds()[0]]
	if BondChoiceBar.bonds_line("Efua", swapped) != "Efua's bonds: Kweku Friendly, Yaw Tense, Sena Trusted":
		return { "ok": false, "error": "the bar sorts nothing: the order is the snapshot's" }
	var m := _shell(Vector2(1280, 720), snap)
	var label := _bar(m[2]).get_node("%BondsLabel") as RichTextLabel
	if label.get_parsed_text() != "Efua's bonds: Sena Trusted, Yaw Tense, Kweku Friendly" or not label.visible \
			or label.text != "Efua's bonds: [b]Sena[/b] Trusted, [b]Yaw[/b] Tense, [b]Kweku[/b] Friendly":
		return StageStopUITests._fail(m, "the bar must show the line with the names bold, got '%s'" % label.text)
	var lone := _snap(true)
	lone["data"]["bond_interrupt"]["bonds"] = []
	(m[1] as RealmShell).set_snapshot(lone)
	if label.visible or label.get_parsed_text() != "":
		return StageStopUITests._fail(m, "the line is hidden when the stop has no bonds")
	var words := _snap(true)
	words["data"]["bond_interrupt"]["bonds"] = [{ "echo_id": "e1", "name": "Sena", "tier": 4, "tier_name": "Kin", "strength": 80, "bond_type": "friend" }]
	(m[1] as RealmShell).set_snapshot(words)
	if label.get_parsed_text() != "Efua's bonds: Sena Kin":
		return StageStopUITests._fail(m, "the tier word is the row's tier_name as given, got '%s'" % label.get_parsed_text())
	m[0].free()
	return { "ok": true }


static func _t_words() -> Dictionary:
	StageWhyText.text("ui", "bond_choice_bonds_of")
	var ui: Dictionary = StageWhyText._data["ui"]
	var old := str(ui.get("bond_choice_bonds_of", ""))
	if old.is_empty():
		return { "ok": false, "error": "ui.bond_choice_bonds_of must exist in the label map" }
	ui["bond_choice_bonds_of"] = "Near {name}:"
	var m := _shell(Vector2(1280, 720), _snap(true, ["Turn back", "Press on"]))
	var bar := _bar(m[2])
	var label_text := (bar.get_node("%BondsLabel") as RichTextLabel).get_parsed_text()
	var rescue := (bar.get_node("%BackTitle") as Label).text
	var abandon := (bar.get_node("%KeepTitle") as Label).text
	ui["bond_choice_bonds_of"] = old
	m[0].free()
	var src := FileAccess.get_file_as_string("res://ui/components/BondChoiceBar.gd")
	if label_text != "Near Efua: Sena Trusted, Yaw Tense, Kweku Friendly" or src.contains("Close to") or src.contains("Go back"):
		return { "ok": false, "error": "the line must come from ui.bond_choice_bonds_of, got '%s'" % label_text }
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
		var line := (bar.get_node("%BondsLabel") as RichTextLabel).tooltip_text
		var name_text := str(bond["name"])
		var expect := BondChoiceBar.bonds_line(name_text, bond["bonds"])
		if name_text.is_empty() or expect.is_empty() or line != expect or not line.begins_with(StageWhyText.text("ui", "bond_choice_bonds_of").replace("{name}", name_text)):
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


## Mockup v4 (D-93 e, D-95): the cause line and the small cost line on each button come from data.bond_interrupt and the label map.
static func _t_costs() -> Dictionary:
	var snap := _snap(true)
	snap["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 6, "ekwan": 1, "tending": 1, "band": "heavy" },
		"abandon": { "benched": true, "bond": "thinner" } }
	var m := _shell(Vector2(1280, 720), snap)
	var bar := _bar(m[2])
	var want := { "%CostCoinLabel": "-6", "%CostEkwanLabel": "-1 " + StageWhyText.text("ui", "answer_cost_ekwan"), "%CostRestLabel": StageWhyText.text("ui", "bond_cost_rest"),
		"%CostSitsOutLabel": StageWhyText.text("ui", "bond_cost_sits_out"), "%CostThinnerLabel": StageWhyText.text("ui", "bond_cost_thinner") }
	for path: String in want:
		var l := bar.get_node(path) as Label
		if l.text != str(want[path]) or not l.is_visible_in_tree():
			return StageStopUITests._fail(m, "%s shows '%s', want '%s'" % [path, l.text, want[path]])
	var cause := bar.get_node("%CauseLabel") as Label
	if cause.text != StageWhyText.text("ui", "bond_cause_damage").replace("{name}", "Efua") or not cause.visible:
		return StageStopUITests._fail(m, "the cause line comes from ui.bond_cause_damage, got '%s'" % cause.text)
	if (bar.get_node("%InitialLabel") as Label).text != "EF" or not (bar.get_node("%NameLabel") as Label).visible:
		return StageStopUITests._fail(m, "the mini card shows two initials and the name")
	var back := bar.choices().secondary_button()
	if not back.accessibility_name.contains("-6 Ase, " + str(want["%CostEkwanLabel"])) or not back.accessibility_name.begins_with("Go back"):
		return StageStopUITests._fail(m, "the screen reader name carries the word and the costs: '%s'" % back.accessibility_name)
	for row: String in ["%BackCostRow", "%KeepCostRow"]:
		if not _vp(bar.choices().secondary_button()).grow(0.5).encloses(_vp(bar.get_node("%BackCostRow") as Control)) \
				or not _vp(bar.choices().primary_button()).grow(0.5).encloses(_vp(bar.get_node("%KeepCostRow") as Control)):
			return StageStopUITests._fail(m, "each cost line sits inside its own button")
	var none := _snap(true)
	none["data"]["bond_interrupt"]["cause"] = "something_new"
	none["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 0, "tending": 0 }, "abandon": { "benched": false, "bond": "none" } }
	(m[1] as RealmShell).set_snapshot(none)
	for g: String in ["%CostCoin", "%CostEkwanLabel", "%CostRest", "%CostSitsOut", "%CostThinner"]:
		if (bar.get_node(g) as Control).visible:
			return StageStopUITests._fail(m, "%s hides when the cost does not apply" % g)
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


## Mockup v4: the close line keeps the 80-unit bar. Seven partners do not fit two lines, so whole entries drop into "and N more";
## a shown entry is never cut. The full line stays in the tooltip and the bar's accessible name.
static func _t_close_trim() -> Dictionary:
	var snap := _snap(true)
	var rows: Array = snap["data"]["party_preview"]
	var names := ["Adwoaa Kwarteng", "Ewurabena Boadu", "Emmanuel Agyapong", "Kwabena Owusu", "Akosua Mensah", "Yaw Darko", "Abena Sarpong"]
	var bonds: Array = []
	rows.resize(1)
	for i in names.size():
		rows.append({ "id": "p%d" % i, "name": names[i], "hp": 10, "max_hp": 12, "rank": 1, "calling_origin": "x", "emotional_status": "grounded" })
		bonds.append({ "echo_id": "p%d" % i, "name": names[i], "tier": 3 if i < 5 else -2, "tier_name": "Trusted" if i < 5 else "Tense", "strength": 70 - i, "bond_type": "friend" if i < 5 else "rival" })
	rows[0]["bonds"] = bonds
	rows[0]["bond_tags"] = { "friend": 5, "rival": 2 }
	rows[0]["bond_levels"] = _levels(5, 2)
	snap["data"]["bond_interrupt"]["bonds"] = bonds
	for size: Vector2 in SIZES:
		var m := _shell(size, snap)
		var bar := _bar(m[2])
		StageStopUITests._settle_layout(m[1])
		var line := bar.get_node("%BondsLabel") as RichTextLabel
		var full := BondChoiceBar.bonds_line("Efua", bonds)
		var shown := line.get_parsed_text()
		var more := StageWhyText.text("ui", "bond_choice_close_more").split("{n}")[0].strip_edges()
		var tag := "%s: " % str(size)
		if line.get_line_count() > 2 or not shown.contains(more) or line.tooltip_text != full or not bar.accessibility_name.contains(full):
			return StageStopUITests._fail(m, tag + "two lines at most, the rest as 'and N more', full line in tooltip and name: '%s' (%d lines)" % [shown, line.get_line_count()])
		var listed := shown.split(" " + more)[0].trim_prefix("Efua's bonds: ").split(", ")
		for i in listed.size():
			var full_entry := "%s %s" % [names[i], bonds[i]["tier_name"]]
			var words: PackedStringArray = str(names[i]).split(" ")
			var short_entry := "%s %s. %s" % [words[0], words[1].substr(0, 1), bonds[i]["tier_name"]]
			if listed[i] != full_entry and listed[i] != short_entry:
				return StageStopUITests._fail(m, tag + "entry %d must be whole, full or with an initial: '%s' of '%s'" % [i, listed[i], shown])
		var dropped := int(shown.get_slice(" ", shown.get_slice_count(" ") - 2))
		if dropped < 1 or listed.size() + dropped != names.size():
			return StageStopUITests._fail(m, tag + "shown entries plus N must count every partner: '%s'" % shown)
		if _vp(bar).size.y > ShareSize.px({}, "bond_bar_height", size.y, 0.111, 80.0, 80.0) + 0.5:
			return StageStopUITests._fail(m, tag + "the bar keeps its height, got %s" % str(_vp(bar).size.y))
		m[0].free()
	return { "ok": true }


## D-151: too little room for the full line shortens names ("Emmanuel A.") before it drops people, and the level counts are
## the last resort. Friend, rival and neutral bonds all read the same way. The full names stay in the tooltip and the name.
static func _t_short_names() -> Dictionary:
	var friend := func(id: String, who: String) -> Dictionary: return { "echo_id": id, "name": who, "tier": 3, "tier_name": "Trusted", "strength": 60, "bond_type": "friend" }
	var rival := { "echo_id": "e2", "name": "Emmanuel Agyapong", "tier": -3, "tier_name": "Resentful", "strength": -55, "bond_type": "rival" }
	var neutral := { "echo_id": "e3", "name": "Ewurabena Boadu", "tier": -1, "tier_name": "Wary", "strength": -9, "bond_type": "" }
	var wary := { "echo_id": "e2", "name": "Emmanuel Agyapong", "tier": -2, "tier_name": "Tense", "strength": -40, "bond_type": "rival" }
	var friends: Array = [friend.call("e2", "Emmanuel Agyapong"), friend.call("e3", "Ewurabena Boadu"), friend.call("e1", "Adwoaa Kwarteng")]
	var enemy := { "echo_id": "e4", "name": "Kwabena Owusu", "tier": -2, "tier_name": "Tense", "strength": -35, "bond_type": "rival" }
	var none := {}
	var full_keep := { "benched": true, "bond": "thinner" }
	var cases := [
		# [size, ase, ekwan, bonds, bond levels, text that must show, text that must not show, Keep going costs]
		[Vector2(1280, 720), 6, 0, [friend.call("e1", "Adwoaa Kwarteng"), rival, friend.call("e3", "Ewurabena Boadu")], _levels(2, 1),
			["Adwoaa K. Trusted, Emmanuel A. Resentful and 1 more"], [], none],
		# At 14 px (D-162) two entries need the 1920 column.
		[Vector2(1920, 1080), 6, 2, [wary, neutral, friend.call("e1", "Adwoaa Kwarteng")], _levels(1, 0),
			["Emmanuel A. Tense, Ewurabena B. Wary"], [], none],
		# A form with "Emmanuel A." holds an entry here, so first names alone must not be used to add names.
		[Vector2(1280, 720), 6, 2, friends, _levels(3, 0), ["Emmanuel A", "more"], ["Emmanuel Trusted"], none],
		[Vector2(1920, 1080), 6, 2, friends, _levels(3, 0), ["Emmanuel A. Trusted, Ewurabena B. Trusted, Adwoaa K. Trusted"], [], none],
		# Only the first name fits.
		[Vector2(960, 540), 6, 0, [friend.call("e1", "Adwoaa Kwarteng"), friend.call("e2", "Emmanuel Agyapong"), friend.call("e3", "Ewurabena Boadu")], _levels(3, 0), ["Adwoaa Trusted and 2 more"], [], none],
		# The largest price leaves no room for any entry: the level counts.
		[Vector2(960, 540), 45, 12, [friends[0], friends[1], friends[2], enemy], _levels(3, 1), [EchoCardItem.levels_line(_levels(3, 1))], ["Emmanuel"], none],
		# Both buttons grow (D-156): at the supported 1280 at least one named bond still shows.
		[Vector2(1280, 720), 6, 2, [friend.call("e1", "Adwoaa Kwarteng"), rival, friend.call("e3", "Ewurabena Boadu")], _levels(2, 1),
			["Adwoaa", "Trusted and 2 more"], [], full_keep],
		[Vector2(1280, 720), 6, 2, friends, _levels(3, 0), ["Emmanuel", "Trusted and 2 more"], [], full_keep],
		[Vector2(960, 540), 6, 0, friends, _levels(3, 0), [EchoCardItem.levels_line(_levels(3, 0))], ["Emmanuel"], full_keep],
	]
	for c: Array in cases:
		var snap := _snap(true)
		var rows: Array = snap["data"]["party_preview"]
		rows[0]["name"] = "Ekow Boateng"
		rows[0]["bonds"] = c[3]
		rows[0]["bond_levels"] = c[4]
		var d: Dictionary = snap["data"]["bond_interrupt"]
		d["name"] = "Ekow Boateng"
		d["bonds"] = c[3]
		d["costs"] = { "rescue": { "ase": c[1], "ekwan": c[2], "tending": 1 }, "abandon": c[7] }
		var m := _shell(c[0], snap)
		var bar := _bar(m[2])
		var line := bar.get_node("%BondsLabel") as RichTextLabel
		var shown := line.get_parsed_text()
		var full := BondChoiceBar.bonds_line("Ekow Boateng", c[3])
		var tag := "%s cost %d/%d: " % [str(c[0]), c[1], c[2]]
		for want: String in c[5]:
			if not shown.contains(want):
				return StageStopUITests._fail(m, tag + "want '%s' in '%s' (column %s)" % [want, shown, str(line.custom_minimum_size.x)])
		if c[6] == ["Emmanuel"] and shown != c[5][0]:
			return StageStopUITests._fail(m, tag + "the counts alone, friend levels first: '%s' in '%s'" % [c[5][0], shown])
		for unwanted: String in c[6]:
			if shown.contains(unwanted):
				return StageStopUITests._fail(m, tag + "do not want '%s' in '%s'" % [unwanted, shown])
		if line.get_line_count() > 2 or line.tooltip_text != full or not bar.accessibility_name.contains(full) or _vp(bar).size.y > 80.5:
			return StageStopUITests._fail(m, tag + "two lines in an 80 bar, the full names in the tooltip and the accessible name: '%s' / '%s'" % [shown, line.tooltip_text])
		m[0].free()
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


## Jeff: the buttons took more than half the bar. The mockup text column is 186 at 1280 (230 wide block minus the 36 square and 8 gap).
## The buttons stay wide enough for the widest cost row, and the bonds line shows at least the first two entries of five.
static func _t_text_column() -> Dictionary:
	# [Keep going costs, column floor per size]. With both costs Keep going grows (D-156) and the column narrows.
	var cases := [[{}, [150.0, 186.0, 280.0]], [{ "benched": true, "bond": "thinner" }, [125.0, 204.0, 300.0]]]
	var snap := _snap(true)
	snap["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 6, "tending": 1 }, "abandon": { "benched": true, "bond": "thinner" } }
	var rows: Array = snap["data"]["party_preview"]
	var bonds: Array = _stop_bonds()
	bonds.append({ "echo_id": "e4", "name": "Yaa", "tier": 1, "tier_name": "Familiar", "strength": 12, "bond_type": "neutral" })
	bonds.append({ "echo_id": "e5", "name": "Ama", "tier": -1, "tier_name": "Wary", "strength": -9, "bond_type": "" })
	snap["data"]["bond_interrupt"]["bonds"] = bonds
	rows[0]["bond_levels"] = _levels(2, 1)
	for case: Array in cases:
		snap["data"]["bond_interrupt"]["costs"]["abandon"] = case[0]
		for i in SIZES.size():
			var m := _shell(SIZES[i], snap)
			var bar := _bar(m[2])
			var label := bar.get_node("%BondsLabel") as RichTextLabel
			var tag := "at %s: " % str(SIZES[i])
			if label.custom_minimum_size.x < case[1][i]:
				return StageStopUITests._fail(m, tag + "text column %s, want at least %s" % [str(label.custom_minimum_size.x), str(case[1][i])])
			for pair: Array in [[bar.choices().secondary_button(), "%BackCostRow", "%BackTitle"], [bar.choices().primary_button(), "%KeepCostRow", "%KeepTitle"]]:
				var button := pair[0] as Button
				var inner := button.size.x - 16.0
				var need := maxf((bar.get_node(pair[1]) as Control).get_combined_minimum_size().x, (bar.get_node(pair[2]) as Control).get_combined_minimum_size().x + 24.0)
				if inner + 0.5 < need or button.size.y < 48.0:
					return StageStopUITests._fail(m, tag + "button %s inner %s must hold its widest row %s, height %s" % [button.name, str(inner), str(need), str(button.size.y)])
			if label.get_parsed_text().find("Sena Trusted") < 0 or (i > 0 and label.get_parsed_text().find("Yaw Tense") < 0) or label.get_line_count() > 2:
				return StageStopUITests._fail(m, tag + "the first entries show on at most 2 lines: '%s'" % label.get_parsed_text())
			m[0].free()
	return { "ok": true }


## Each button is the share width, or its cost row and margins when those need more. The bar keeps its slot and height, and a
## later stop with a small price has the share width again. "Stays behind" + "Thinner" makes Keep going grow below 1920.
static func _t_ekwan_width() -> Dictionary:
	for i in SIZES.size():
		var size := SIZES[i]
		var widths: Array = []
		var snap := _snap(true)
		snap["data"]["bond_interrupt"]["bonds"] = _stop_bonds()
		var m := _shell(size, snap)
		var bar := _bar(m[2])
		var back := bar.choices().secondary_button()
		var keep := bar.choices().primary_button()
		var both := { "benched": true, "bond": "thinner" }
		for cost: Array in [[6, 0, both], [6, 2, both], [45, 12, both], [6, 0, {}], [6, 0, both]]:
			var next := snap.duplicate(true)
			next["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": cost[0], "ekwan": cost[1], "tending": 1 }, "abandon": cost[2] }
			(m[1] as RealmShell).set_snapshot(next)
			widths.append([back.custom_minimum_size.x, keep.custom_minimum_size.x, bar.size])
			var tag := "%s cost %s: " % [str(size), str(cost)]
			for pair: Array in [[back, "%BackCostRow"], [keep, "%KeepCostRow"]]:
				var button := pair[0] as Button
				var row := bar.get_node(pair[1]) as Control
				# 16 = the two 8-unit margins of the button content.
				var want := maxf(BUTTON_W[i], ceilf(row.get_combined_minimum_size().x) + 16.0)
				if absf(button.custom_minimum_size.x - want) > 0.5:
					return StageStopUITests._fail(m, tag + "%s is %s, want %s for a row of %s" % [pair[1], str(button.custom_minimum_size.x), str(want), str(row.get_combined_minimum_size().x)])
			if bar.size != widths[0][2]:
				return StageStopUITests._fail(m, tag + "the bar stays as it was: %s" % str(widths))
		# The large price and the two Keep going costs must need growth below 1920, or this test proves nothing.
		var grows := size.y < 1000.0
		if widths[4] != widths[0] or (grows and widths[2][0] <= widths[0][0]) or (grows and widths[0][1] <= widths[3][1]) \
				or absf(widths[3][1] - BUTTON_W[i]) > 0.5:
			return StageStopUITests._fail(m, "%s: a button grows only when its costs need it: %s" % [str(size), str(widths)])
		m[0].free()
	return { "ok": true }


## D-156: the fallback line shows the most whole level groups on one line, then "and N more" for the bonds not shown.
static func _t_fallback_levels() -> Dictionary:
	var group := func(tier: int, n: int) -> Dictionary: return { "tier_name": BondService.get_tier_name(tier), "count": n }
	var more := func(n: int) -> String: return " " + StageWhyText.text("ui", "bond_choice_close_more").replace("{n}", str(n))
	var line := func(groups: Array) -> String: return EchoCardItem.levels_line(groups)
	var mixed: Array = [group.call(5, 2), group.call(3, 1), group.call(-5, 1), group.call(-2, 3)]
	var cases := [
		# [name, groups, the text that must show at a width just wide enough for it]
		["friend only", [group.call(3, 2)], line.call([group.call(3, 2)])],
		["rival only, two levels", [group.call(-5, 1), group.call(-2, 3)], line.call([group.call(-5, 1), group.call(-2, 3)])],
		["all groups", mixed, line.call(mixed)],
		["two of four groups", mixed, line.call(mixed.slice(0, 2)) + more.call(4)],
		["one of four groups", mixed, line.call(mixed.slice(0, 1)) + more.call(5)],
	]
	var m := _shell(Vector2(1280, 720), _snap(true))
	var bar := _bar(m[2])
	var label := bar.get_node("%BondsLabel") as RichTextLabel
	var font := label.get_theme_font("normal_font")
	var px := label.get_theme_font_size("normal_font_size")
	for c: Array in cases:
		bar.set("_own_levels", c[1])
		var width := font.get_string_size(c[2], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 2.0
		var got := str(bar.call("_fallback_counts", width))
		if got != c[2]:
			return StageStopUITests._fail(m, "%s: '%s', want '%s'" % [c[0], got, c[2]])
	bar.set("_own_levels", mixed)
	var narrow := str(bar.call("_fallback_counts", 10.0))
	if narrow != line.call(mixed.slice(0, 1)) + more.call(5):
		return StageStopUITests._fail(m, "a column too narrow for any group still shows the first one: '%s'" % narrow)
	m[0].free()
	return { "ok": true }


## The cause line under a long name used to end in "h…". It now shortens the name by whole word ("The ground burned Emmanuel A.")
## inside the text column, the bar keeps its 80 height, and the full text stays in the tooltip and the accessible name. At 960x540,
## below the supported floor, the cause line alone may end in an ellipsis (D-156).
static func _t_cause_whole_words() -> Dictionary:
	var line := BondChoiceBar.cause_line("damage", "Emmanuel Agyapong")
	if BondChoiceBar.cause_line("damage", "Emmanuel A.") != line.replace("Emmanuel Agyapong.", "Emmanuel A."):
		return { "ok": false, "error": "a shortened name must end the line with one full stop: %s" % BondChoiceBar.cause_line("damage", "Emmanuel A.") }
	for size: Vector2 in SIZES:
		var snap := _snap(true)
		(snap["data"]["party_preview"] as Array)[0]["name"] = "Emmanuel Agyapong"
		snap["data"]["bond_interrupt"]["name"] = "Emmanuel Agyapong"
		var m := _shell(size, snap)
		var bar := _bar(m[2])
		var cause := bar.get_node("%CauseLabel") as Label
		var who := bar.get_node("%NameLabel") as Label
		var room := (bar.get_node("%BondsLabel") as Control).custom_minimum_size.x
		var tag := "at %s: " % str(size)
		for label: Label in ([who] if size.y < 600.0 else [cause, who]):
			var width := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			if label.text.contains("…") or width > room + 0.5 or not label.text.contains("Emmanuel") or (label.text.contains("Agyap") and label.text.contains("Agyapon") and not label.text.contains("Agyapong")):
				return StageStopUITests._fail(m, tag + "'%s' must fit the %s column by whole words" % [label.text, str(room)])
		var cut := cause.text != line
		if (cut and cause.tooltip_text != line) or (not cut and cause.tooltip_text != "") or not bar.accessibility_name.contains(line):
			return StageStopUITests._fail(m, tag + "the full text stays in the tooltip when shortened and always in the accessible name: '%s'" % cause.tooltip_text)
		if size.y < 600.0 and not cut:
			return StageStopUITests._fail(m, tag + "the 960 column is narrower than the full cause line, so it must shorten: '%s'" % cause.text)
		if _vp(bar).size.y > 80.5:
			return StageStopUITests._fail(m, tag + "the bar keeps its 80 height, got %s" % str(_vp(bar).size.y))
		m[0].free()
	var short := _shell(Vector2(1280, 720), _snap(true))
	var plain := _bar(short[2]).get_node("%CauseLabel") as Label
	if plain.text != BondChoiceBar.cause_line("damage", "Efua") or plain.tooltip_text != "":
		return StageStopUITests._fail(short, "a short name is left whole: '%s'" % plain.text)
	short[0].free()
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
			"answer_cost_ekwan", "answer_fear", "bond_cost_rest", "bond_cost_sits_out", "bond_cost_thinner",
			"resolve_bond_pair", "resolve_bond_a11y", "resolve_bond_a11y_same", "advance_waiting", "advance_rest_here", "pill_needs_help", "pill_out",
			"popover_bonds_title", "resolve_bonds_title", "popover_why_title", "popover_close", "close_why", "bond_choice_bonds_of",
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
	rows[0]["bonds"] = bonds
	rows[0]["bond_levels"] = _levels(3, 0)
	var d: Dictionary = snap["data"]["bond_interrupt"]
	d["name"] = "Ekow Boateng"
	d["bonds"] = bonds
	d["costs"] = { "rescue": { "ase": 6, "ekwan": 2, "tending": 1 }, "abandon": { "benched": true, "bond": "thinner" } }
	var m := _shell(Vector2(1280, 720), snap)
	var bar := _bar(m[2])
	var line := bar.get_node("%BondsLabel") as RichTextLabel
	var shown := line.get_parsed_text()
	if line.get_theme_font_size("normal_font_size") != 14 or line.get_theme_font_size("bold_font_size") != 14:
		return StageStopUITests._fail(m, "the bonds line is 14")
	if not shown.contains("Emmanuel") or not line.text.contains("[b]") or line.get_line_count() > 2 or absf(bar.size.y - 80.0) > 0.5:
		return StageStopUITests._fail(m, "a named bond in an 80 bar: '%s', %d lines, height %s" % [shown, line.get_line_count(), str(bar.size.y)])
	m[0].free()
	return { "ok": true }


static func _t_spoken() -> Dictionary:
	var snap := _snap(true)
	snap["data"]["bond_interrupt"]["costs"] = { "rescue": { "ase": 6, "tending": 1 }, "abandon": {} }
	var m := _shell(Vector2(1280, 720), snap)
	var screen := m[2] as StageExploreScreen
	var bar := _bar(screen)
	var cause := BondChoiceBar.cause_line("damage", "Efua")
	for button: Button in [bar.choices().secondary_button(), bar.choices().primary_button()]:
		if not button.accessibility_description.contains("Efua") or not button.accessibility_description.contains(cause):
			return StageStopUITests._fail(m, "each button says who and why: '%s'" % button.accessibility_description)
	if not bar.choices().secondary_button().accessibility_name.contains("-6 Ase"):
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
