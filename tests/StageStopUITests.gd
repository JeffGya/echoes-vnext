extends RefCounted
class_name StageStopUITests

## V2-DIRECTIVE-002 B+C frontend, structure and data only: the stop glyph, the party card, the popover's Why section,
## the step row, the Directive badge and the presentation reads. Each test mounts the real .tscn.

const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const StageScene := preload("res://ui/screens/venture/StageExploreScreen.tscn")
const WhySectionScene := preload("res://ui/components/WhySection.tscn")
const CardScene := preload("res://ui/components/EchoCardItem.tscn")
const PARTY: Array[String] = ["Ama", "Kofi", "Yaa"]


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("stage_stop_ui/scenes_load", Callable(StageStopUITests, "_t_scenes_load"))
	runner.register_test("stage_stop_ui/glyph_on_named_card_for_all_seven_kinds", Callable(StageStopUITests, "_t_glyph_per_kind"))
	runner.register_test("stage_stop_ui/glyph_matches_by_id_when_names_repeat", Callable(StageStopUITests, "_t_glyph_by_id"))
	runner.register_test("stage_stop_ui/glyph_on_party_card_when_no_echo_named", Callable(StageStopUITests, "_t_party_glyph_alone"))
	runner.register_test("stage_stop_ui/echo_card_glyph_and_tags_have_room", Callable(StageStopUITests, "_t_echo_glyph_and_tag_room"))
	runner.register_test("stage_stop_ui/echo_card_glyph_moves_no_card", Callable(StageStopUITests, "_t_echo_glyph_moves_no_card"))
	runner.register_test("stage_stop_ui/no_mark_without_a_stop_kind", Callable(StageStopUITests, "_t_no_mark_without_kind"))
	runner.register_test("stage_stop_ui/why_card_has_no_digit_and_no_id", Callable(StageStopUITests, "_t_why_card_clean"))
	runner.register_test("stage_stop_ui/why_card_unknown_token_shows_nothing", Callable(StageStopUITests, "_t_why_unknown_token"))
	runner.register_test("stage_stop_ui/step_row_crosses_budget_minus_effective", Callable(StageStopUITests, "_t_step_row_lost"))
	runner.register_test("stage_stop_ui/step_fraction_label_is_gone", Callable(StageStopUITests, "_t_fraction_label_gone"))
	runner.register_test("stage_stop_ui/presentation_read_with_literal_fallback", Callable(StageStopUITests, "_t_presentation_read"))
	runner.register_test("stage_stop_ui/motion_calm_timeline_from_snapshot", Callable(StageStopUITests, "_t_motion_calm"))
	runner.register_test("stage_stop_ui/motion_shaken_shake_and_crosses", Callable(StageStopUITests, "_t_motion_shaken"))
	runner.register_test("stage_stop_ui/motion_snippet_waits_on_travel_only", Callable(StageStopUITests, "_t_motion_snippet"))
	runner.register_test("stage_stop_ui/motion_advance_ready_then_second_advance_cuts", Callable(StageStopUITests, "_t_motion_cut"))
	runner.register_test("stage_stop_ui/motion_reduced_has_no_shake_no_scale_no_pulse", Callable(StageStopUITests, "_t_motion_reduced"))
	runner.register_test("stage_stop_ui/motion_mark_hidden_until_beat_then_tappable", Callable(StageStopUITests, "_t_motion_shell_mark"))
	runner.register_test("stage_stop_ui/motion_press_and_pulse_values", Callable(StageStopUITests, "_t_motion_press_pulse"))
	runner.register_test("stage_stop_ui/motion_leaves_snapshot_untouched_and_frees_tweens", Callable(StageStopUITests, "_t_motion_no_leak"))
	runner.register_test("stage_stop_ui/party_card_first_gap_12_whole_party_fits_the_band", Callable(StageStopUITests, "_t_party_pinned"))
	runner.register_test("stage_stop_ui/glyph_on_exactly_one_card_seven_kinds_both_cases", Callable(StageStopUITests, "_t_glyph_one_card"))
	runner.register_test("stage_stop_ui/party_card_tap_rules", Callable(StageStopUITests, "_t_party_tap"))
	runner.register_test("stage_stop_ui/cards_never_shift_when_glyph_shows_or_hides", Callable(StageStopUITests, "_t_no_shift"))
	runner.register_test("stage_stop_ui/combat_echo_bar_has_no_party_card", Callable(StageStopUITests, "_t_combat_bar"))
	runner.register_test("stage_stop_ui/advance_ready_when_walk_ends_beats_never_block", Callable(StageStopUITests, "_t_lock_walk_end"))
	runner.register_test("stage_stop_ui/press_in_stop_beats_cuts_them_one_advance", Callable(StageStopUITests, "_t_press_in_beats"))
	runner.register_test("stage_stop_ui/step_row_crossed_is_budget_minus_commitment_depth", Callable(StageStopUITests, "_t_step_row_depth"))
	runner.register_test("stage_stop_ui/glyph_sits_on_portrait_corner_party_glyph_beside_label", Callable(StageStopUITests, "_t_glyph_corner"))
	runner.register_test("stage_stop_ui/path_bar_sanctum_left_advance_right_sizes_by_share", Callable(StageStopUITests, "_t_path_bar"))
	runner.register_test("stage_stop_ui/party_card_fitted_share_height_glyph_slot_holds_width", Callable(StageStopUITests, "_t_party_card_fitted"))
	runner.register_test("stage_stop_ui/top_left_card_has_no_panel_outlined_text_vignette_by_share", Callable(StageStopUITests, "_t_hud_bare"))
	runner.register_test("stage_stop_ui/why_popover_above_holder_tail_on_holder_inside_safe_area", Callable(StageStopUITests, "_t_why_place"))
	runner.register_test("stage_stop_ui/overlay_opens_after_the_mark_lands", Callable(StageStopUITests, "_t_overlay_after_mark"))
	runner.register_test("stage_stop_ui/token_tap_closes_open_why_popover", Callable(StageStopUITests, "_t_token_tap_closes"))
	runner.register_test("stage_stop_ui/hidden_shell_closes_popover_and_leaves_cancel", Callable(StageStopUITests, "_t_hidden_shell"))
	runner.register_test("stage_stop_ui/token_tap_rules", Callable(StageStopUITests, "_t_token_tap_rules"))
	runner.register_test("stage_stop_ui/same_holder_old_glyph_fades_then_new_settles", Callable(StageStopUITests, "_t_same_holder_fade"))
	runner.register_test("stage_stop_ui/no_directive_id_literal_in_ui", Callable(StageStopUITests, "_t_no_directive_literal"))
	runner.register_test("stage_stop_ui/glyph_textures_are_256_rgba", Callable(StageStopUITests, "_t_glyph_textures"))
	runner.register_test("stage_stop_ui/no_svg_glyph_left", Callable(StageStopUITests, "_t_no_svg_glyph"))
	runner.register_test("stage_stop_ui/glyph_rects_use_mipmap_filter", Callable(StageStopUITests, "_t_glyph_filter"))
	runner.register_test("stage_stop_ui/all_glyphs_differ", Callable(StageStopUITests, "_t_glyphs_differ"))
	runner.register_test("stage_stop_ui/ambush_helper_truth_table", Callable(StageStopUITests, "_t_ambush_truth"))
	runner.register_test("stage_stop_ui/ambush_latch_one_dispatch_per_id", Callable(StageStopUITests, "_t_ambush_latch"))
	runner.register_test("stage_stop_ui/ambush_engaged_by_screen_once_without_popup", Callable(StageStopUITests, "_t_ambush_engages"))
	runner.register_test("stage_stop_ui/ambush_passed_or_normal_situation_gets_popup", Callable(StageStopUITests, "_t_ambush_popup"))
	runner.register_test("stage_stop_ui/ambush_locks_input_and_cancel_restores", Callable(StageStopUITests, "_t_ambush_lock"))
	runner.register_test("stage_stop_ui/ambush_reduced_motion_short_delay_no_fade", Callable(StageStopUITests, "_t_ambush_reduced"))
	runner.register_test("stage_stop_ui/ambush_banner_hidden_when_engage_stays_on_screen", Callable(StageStopUITests, "_t_ambush_banner_after_send"))
	runner.register_test("stage_stop_ui/ambush_banner_set_equals_approved_copy", Callable(StageStopUITests, "_t_banner_approved"))
	runner.register_test("stage_stop_ui/ambush_banner_pick_is_stable_per_id", Callable(StageStopUITests, "_t_banner_pick"))
	runner.register_test("stage_stop_ui/ambush_reduced_motion_sends_engage_without_flash", Callable(StageStopUITests, "_t_ambush_reduced_no_flash"))
	runner.register_test("stage_stop_ui/card_glyph_share_of_height", Callable(StageStopUITests, "_t_card_glyph_share"))
	runner.register_test("stage_stop_ui/why_glyph_share_of_height", Callable(StageStopUITests, "_t_why_glyph_share"))
	runner.register_test("stage_stop_ui/glyph_size_follows_snapshot_config_and_fallback", Callable(StageStopUITests, "_t_glyph_config_read"))
	runner.register_test("stage_stop_ui/glyph_tokens_in_config", Callable(StageStopUITests, "_t_glyph_tokens_config"))
	runner.register_test("stage_stop_ui/hazard_lines_equal_approved_copy", Callable(StageStopUITests, "_t_hazard_approved"))
	runner.register_test("stage_stop_ui/why_card_hazard_row_by_note", Callable(StageStopUITests, "_t_why_hazard_row"))
	runner.register_test("stage_stop_ui/log_row_by_token", Callable(StageStopUITests, "_t_log_row_by_token"))
	runner.register_test("stage_stop_ui/log_row_needs_the_noticing_name", Callable(StageStopUITests, "_t_log_row_name"))
	runner.register_test("stage_stop_ui/known_slowing_row_on_and_off", Callable(StageStopUITests, "_t_known_slowing"))
	runner.register_test("stage_stop_ui/derived_noticed_and_missed_rows", Callable(StageStopUITests, "_t_derived_rows"))
	runner.register_test("stage_stop_ui/effect_note_wins_over_derived_rows", Callable(StageStopUITests, "_t_effect_wins"))
	runner.register_test("stage_stop_ui/log_row_replaces_derived_row", Callable(StageStopUITests, "_t_log_beats_derived"))
	runner.register_test("stage_stop_ui/slowing_row_never_beside_effect_row", Callable(StageStopUITests, "_t_slowing_vs_effect"))
	runner.register_test("stage_stop_ui/worst_case_is_six_rows", Callable(StageStopUITests, "_t_worst_case_rows"))
	runner.register_test("stage_stop_ui/avoided_name_from_snapshot_key", Callable(StageStopUITests, "_t_avoided_name_from_key"))
	runner.register_test("stage_stop_ui/unstable_hold_hides_log_row", Callable(StageStopUITests, "_t_unstable_hold_hides_log"))
	runner.register_test("stage_stop_ui/beats_name_comes_from_party_preview", Callable(StageStopUITests, "_t_beats_names"))
	runner.register_test("stage_stop_ui/wired_rows_equal_fixture", Callable(StageStopUITests, "_t_rows_equal_fixture"))
	runner.register_test("stage_stop_ui/journey_entry_ignores_false_flag", Callable(StageStopUITests, "_t_has_entry"))
	runner.register_test("stage_stop_ui/unstable_hold_gets_its_own_line", Callable(StageStopUITests, "_t_unstable_hold"))
	runner.register_test("stage_stop_ui/held_up_mark_on_party_card", Callable(StageStopUITests, "_t_held_up_party"))
	runner.register_test("stage_stop_ui/pick_ignores_underscore_tokens", Callable(StageStopUITests, "_t_pick_underscore"))
	runner.register_test("stage_stop_ui/answered_bond_stop_shows_no_glyph_waiting_one_on_party_card", Callable(StageStopUITests, "_t_answered_bond_no_glyph"))
	runner.register_test("stage_stop_ui/party_wait_ring_clears_the_label_inside_the_card", Callable(StageStopUITests, "_t_party_ring_clear"))
	runner.register_test("stage_stop_ui/token_shadow_is_the_mockup_ellipse", Callable(StageStopUITests, "_t_token_shadow"))


static func _mount(scene: PackedScene, view_size := Vector2i(1280, 720)) -> Array:
	var host := (Engine.get_main_loop() as SceneTree).current_scene.get_node("UISnapshotRenderer")
	var viewport := SubViewport.new()
	viewport.size = view_size
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	host.add_child(viewport)
	var node := scene.instantiate() as Control
	viewport.add_child(node)
	return [viewport, node]


static func _fail(m: Array, error: String) -> Dictionary:
	m[0].free()
	return { "ok": false, "error": error }


static func _snap(kind: String, named: String, echo_id: String = "internal_echo_id") -> Dictionary:
	var preview: Array = []
	for n in PARTY:
		preview.append({ "name": n, "rank": 1, "calling_origin": "x", "emotional_status": "grounded" })
	return {
		"type": "flow.stage_explore",
		"data": {
			"party_preview": preview,
			"stop": { "kind": kind, "col": 1, "row": 2, "echo_id": echo_id if named != "" else "" },
			"travel_why": { "cause": "terrain", "purpose_family": "advance", "route_character": "direct",
				"stop_kind": kind, "named_echo_name": named, "echo_reason_class": "fear" if named != "" else "" },
		},
	}


## Runs the shell's bar and mark update on a fake snapshot, without mounting a stage screen.
static func _feed(shell: Control, snap: Dictionary) -> void:
	shell.call("_update_echo_bar", snap)
	shell.call("_update_stop_mark", snap)


static func _cards(shell: Control) -> Array:
	return shell.get_node("%EchoBar").get_children().filter(func(c: Node) -> bool: return c is EchoCardItem)


static func _t_scenes_load() -> Dictionary:
	for scene in [RealmShellScene, StageScene, WhySectionScene, CardScene]:
		var m := _mount(scene)
		var ok: bool = m[1] != null
		m[0].free()
		if not ok:
			return { "ok": false, "error": "scene did not load" }
	return { "ok": true }


static func _t_glyph_per_kind() -> Dictionary:
	var m := _mount(RealmShellScene)
	for kind in StopGlyphs.KINDS:
		_feed(m[1], _snap(kind, "Kofi"))
		var holders := 0
		for card in _cards(m[1]):
			var c := card as EchoCardItem
			if c.has_stop_glyph():
				holders += 1
				if c.display_name() != "Kofi" or c.get_node("%StopGlyph").texture != StopGlyphs.texture(kind):
					return _fail(m, "%s: wrong card or texture" % kind)
		if holders != 1:
			return _fail(m, "%s: %d cards hold a glyph" % [kind, holders])
		if (m[1].get_node("%PartyCard") as EchoCardItem).has_stop_glyph():
			return _fail(m, "%s: party card holds a glyph next to a named card" % kind)
	m[0].free()
	return { "ok": true }


static func _t_glyph_by_id() -> Dictionary:
	var m := _mount(RealmShellScene)
	var snap := _snap("capacity_spent", "Kofi", "echo_b")
	var rows: Array = []
	for id in ["echo_a", "echo_b"]:
		rows.append({ "id": id, "name": "Kofi", "rank": 1, "calling_origin": "x", "emotional_status": "grounded" })
	snap["data"]["party_preview"] = rows
	_feed(m[1], snap)
	var holders: Array[String] = []
	for card in _cards(m[1]):
		if (card as EchoCardItem).has_stop_glyph():
			holders.append((card as EchoCardItem).actor_id())
	if holders != ["echo_b"]:
		return _fail(m, "glyph must sit on echo_b only, got %s" % str(holders))
	m[0].free()
	return { "ok": true }


static func _t_party_glyph_alone() -> Dictionary:
	var m := _mount(RealmShellScene)
	_feed(m[1], _snap("capacity_spent", ""))
	var card := m[1].get_node("%PartyCard") as EchoCardItem
	var cards_with_glyph := _cards(m[1]).filter(func(c: Node) -> bool: return (c as EchoCardItem).has_stop_glyph())
	var ok: bool = card.visible and card.has_stop_glyph() and cards_with_glyph.is_empty() \
		and card.custom_minimum_size.x >= 48.0 and card.custom_minimum_size.y >= 48.0
	m[0].free()
	return { "ok": ok, "error": "the party card must hold the glyph alone, at least 48 x 48" }


## An Echo's own card draws a larger stop glyph at its bottom left corner and stays 76 high; a bond tag keeps room around its icon.
## Mutations: give the Echo card the party glyph size, or drop the tag chip's minimum height -> red. Put the glyph back at the
## top left, place it 1 px inside at every size (initials covered), always clip the scroll (cut at 1080), or move it in settle -> red.
static func _t_echo_glyph_and_tag_room() -> Dictionary:
	var glyphs := [28.0, 36.0, 46.0]
	var overlaps := [Vector2(23, 11), Vector2(31, 14), Vector2(40, 14)]
	for i in 3:
		var size: Vector2 = [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)][i]
		var snap := _party_snap("capacity_spent", "Echo 1", 3)
		# A real path card has a health bar, which makes it 76 high.
		for row: Dictionary in snap["data"]["party_preview"]:
			row.merge({ "hp": 10, "max_hp": 12 })
		(snap["data"]["party_preview"] as Array)[0]["bond_tags"] = { "friend": 2 }
		var m := BondChoiceBarUITests._shell(size, snap)
		var shell := m[1] as RealmShell
		_settle_layout(shell)
		var holder := _cards(shell)[1] as EchoCardItem
		var glyph := holder.stop_glyph_rect()
		var box := holder.get_global_rect()
		if not holder.has_stop_glyph() or glyph.size.x != glyphs[i] or absf(holder.size.y - 76.0) > 0.5:
			return _fail(m, "%s: glyph %s, want %s on a 76 card %s" % [str(size), str(glyph), str(glyphs[i]), str(holder.size)])
		if absf(glyph.position.x - box.position.x - 1.0) > 0.5 or glyph.end.y < box.end.y - 1.5:
			return _fail(m, "%s: glyph %s must sit at the bottom left corner of %s" % [str(size), str(glyph), str(box)])
		var label := holder.get_node("%PortraitLabel") as Label
		var font := label.get_theme_font("font")
		var px := label.get_theme_font_size("font_size")
		var baseline := label.get_global_rect().get_center().y + (font.get_ascent(px) - font.get_descent(px)) * 0.5
		var covered := glyph.intersection((holder.get_node("%PortraitPanel") as Control).get_global_rect()).size
		if glyph.position.y < baseline - 0.5 or (covered - overlaps[i]).length() > 1.0:
			return _fail(m, "%s: glyph top %s below the initials %s, portrait overlap %s, want %s" % [str(size), str(glyph.position.y), str(baseline), str(covered), str(overlaps[i])])
		# Name, status word, tags and pill all sit in the info column.
		if glyph.end.x > (holder.name_label.get_parent().get_parent() as Control).get_global_rect().position.x:
			return _fail(m, "%s: glyph %s must stay left of the info column" % [str(size), str(glyph)])
		var clip := (shell.get_node("%EchoBarScroll") as Control).get_global_rect()
		var cut := (shell.get_node("%EchoBarScroll") as Control).clip_contents and not clip.grow(0.5).encloses(glyph)
		if cut or glyph.end.y > size.y or glyph.position.x < 0.0:
			return _fail(m, "%s: glyph %s clipped by the bar %s or off the screen" % [str(size), str(glyph), str(clip)])
		var mark := holder.get_node("%StopGlyph") as Control
		var placed := Vector2(mark.offset_left, mark.offset_top)
		holder.settle_stop_glyph({})
		if Vector2(mark.offset_left, mark.offset_top) != placed or mark.pivot_offset != mark.size * 0.5:
			return _fail(m, "%s: the mark beat must land on the corner, about its own centre" % str(size))
		var card := _cards(shell)[0] as EchoCardItem
		var tag := card.get_node("%FriendTag") as Control
		var icon := tag.find_children("*", "TextureRect", true, false)[0] as Control
		if tag.custom_minimum_size.y < icon.custom_minimum_size.y + 6.0:
			return _fail(m, "%s: the tag %s must leave room around its icon %s" % [str(size), str(tag.custom_minimum_size.y), str(icon.custom_minimum_size.y)])
		# A 960 card has no room for tags beside the status word.
		if size.y >= 700.0 and not tag.visible:
			return _fail(m, "%s: a card with no pill shows its tag, card %s" % [str(size), str(card.size)])
		m[0].free()
	return { "ok": true }


## The stop glyph on an Echo card moves no card: the party card and the Echo cards keep one rectangle with and without it,
## and the party card stays centred on the Echo cards' row. Mutations: grow the bar frame, or a card, for the glyph -> red.
static func _t_echo_glyph_moves_no_card() -> Dictionary:
	for size: Vector2 in [Vector2(960, 540), Vector2(1280, 720), Vector2(1920, 1080)]:
		for inset in [0.0, 48.0]:
			var seen: Array = []
			var where := "%s inset %d" % [str(size), int(inset)]
			for named in ["", "Echo 1"]:
				var snap := _party_snap("capacity_spent", named, 3)
				for row: Dictionary in snap["data"]["party_preview"]:
					row.merge({ "hp": 10, "max_hp": 12 })
				var m := BondChoiceBarUITests._shell(size, snap)
				var shell := m[1] as RealmShell
				shell.set_layout({ "profile": &"standard", "logical_size": size, "safe_insets": Vector4(inset, inset, inset, inset) })
				_settle_layout(shell)
				var party := (shell.get_node("%PartyCard") as Control).get_global_rect()
				var frame := (shell.get_node("%EchoBarFrame") as Control).get_global_rect()
				seen.append([party] + _cards(shell).map(func(c: Node) -> Rect2: return (c as Control).get_global_rect()))
				if absf(party.get_center().y - frame.get_center().y) > 1.0 or party.end.y > size.y - inset + 0.5:
					return _fail(m, "%s named '%s': party card %s must stay centred in the bar %s, above the inset" % [where, named, str(party), str(frame)])
				m[0].free()
			if seen[0] != seen[1]:
				return { "ok": false, "error": "%s: cards moved with the Echo glyph: %s vs %s" % [where, str(seen[0]), str(seen[1])] }
	return { "ok": true }


static func _settle_layout(shell: Control) -> void:
	for pass_index in range(4):
		shell.propagate_notification(Control.NOTIFICATION_RESIZED)
		shell.propagate_notification(Container.NOTIFICATION_SORT_CHILDREN)


static func _party_snap(kind: String, named: String, count: int) -> Dictionary:
	var snap := _snap(kind, named, "e1")
	var rows: Array = []
	for i in range(count):
		rows.append({ "id": "e%d" % i, "name": "Echo %d" % i, "rank": 1, "calling_origin": "x", "emotional_status": "grounded" })
	snap["data"]["party_preview"] = rows
	return snap


static func _t_party_pinned() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var frame := shell.get_node("%EchoBarFrame") as Control
	var scroll := shell.get_node("%EchoBarScroll") as ScrollContainer
	var card := shell.get_node("%PartyCard") as Control
	for count in [1, 3, 5]:
		for inset in [0.0, 48.0]:
			shell.set_layout({ "profile": &"standard", "logical_size": Vector2(1280, 720), "safe_insets": Vector4(inset, inset, inset, inset) })
			for kind in ["capacity_spent", ""]:
				_feed(shell, _party_snap(kind, "", count))
				_settle_layout(shell)
				var edge := maxf(16.0, inset)
				var view := Rect2(Vector2(edge, edge), Vector2(1280.0 - 2.0 * edge, 720.0 - 2.0 * edge))
				var where := "party %d inset %d kind '%s'" % [count, int(inset), kind]
				var first := (_cards(shell)[0] as Control).get_global_rect()
				var rect := card.get_global_rect()
				if card.get_parent() != frame or card.get_index() != 0:
					return _fail(m, "%s: the party card must be the first child of the bar frame" % where)
				if not card.visible or not view.encloses(rect):
					return _fail(m, "%s: party card %s outside view %s" % [where, str(rect), str(view)])
				if rect.size.x < 150.0 or rect.size.x > 176.0 or absf(rect.size.y - 52.0) > 1.0:
					return _fail(m, "%s: party card must be about 161 x 52, got %s" % [where, str(rect.size)])
				# Mockup v4 (D-94): one 12-unit gap, the cards narrow so the whole party fits the band; no scroll bar at 1280x720.
				if absf((first.position.x - rect.end.x) - 12.0) > 1.0:
					return _fail(m, "%s: gap to the first Echo card must be 12, got %f" % [where, first.position.x - rect.end.x])
				if absf(rect.get_center().y - frame.get_global_rect().get_center().y) > 1.0:
					return _fail(m, "%s: party card must be centred in the bar" % where)
				if scroll.get_h_scroll_bar().visible or (_cards(shell).back() as Control).get_global_rect().end.x > view.end.x + 0.5:
					return _fail(m, "%s: the whole party fits the band without a scroll bar" % where)
				for c in _cards(shell):
					var want := 280.0 if count <= 3 else PathHudSizes.card_width({}, 720.0, float(shell.get("_frame_width")) - rect.size.x - 12.0, count, 12.0)
					if absf((c as Control).size.x - want) > 0.5 or want < 176.0:
						return _fail(m, "%s: card %s wide, want %s (280 when the party fits, else narrower, floor 176)" % [where, str((c as Control).size.x), str(want)])
				if (_bar_gap(shell) != 12.0):
					return _fail(m, "%s: Echo cards must sit 12 apart" % where)
	m[0].free()
	return { "ok": true }


static func _bar_gap(shell: Control) -> float:
	return float((shell.get_node("%EchoBar") as HBoxContainer).get_theme_constant("separation"))


static func _t_glyph_one_card() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var party := shell.get_node("%PartyCard") as EchoCardItem
	for kind in StopGlyphs.KINDS:
		for named in ["", "Echo 1"]:
			_feed(shell, _party_snap(kind, named, 3))
			var holders: Array[String] = []
			for c in _cards(shell):
				if (c as EchoCardItem).has_stop_glyph():
					holders.append((c as EchoCardItem).display_name())
			var where := "%s named '%s'" % [kind, named]
			if party.has_stop_glyph() == (named != ""):
				return _fail(m, "%s: the party card holds the glyph if and only if no Echo is named" % where)
			if holders.size() + int(party.has_stop_glyph()) != 1:
				return _fail(m, "%s: exactly one card must hold the glyph, got %s and party %s" % [where, str(holders), str(party.has_stop_glyph())])
			if named != "" and holders != [named]:
				return _fail(m, "%s: wrong holder %s" % [where, str(holders)])
	m[0].free()
	return { "ok": true }


## The Why section (D-96, Jeff 2026-12-18) sits in the popover of the card that holds the glyph, first; with no glyph, the party card holds the
## last journey entry. A card without it shows Bonds only; the party card without it opens nothing.
static func _t_party_tap() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var pop := shell.get_node("%EchoPopover") as EchoPopover
	var party := shell.get_node("%PartyCard") as EchoCardItem
	var cases := {
		"glyph on the party card": [_party_snap("capacity_spent", "", 3), true],
		"no mark, entry exists": [_party_snap("", "", 3), true],
	}
	var empty := _party_snap("", "", 3)
	empty["data"]["travel_why"] = {}
	cases["no mark, no entry"] = [empty, false]
	var blank := _party_snap("", "", 3)
	blank["data"]["travel_why"] = { "cause": "", "purpose_family": "" }
	cases["no mark, only empty slots"] = [blank, false]
	for name in cases:
		_feed(shell, cases[name][0])
		_settle_layout(shell)
		party.card_pressed.emit("")
		if pop.is_open() != cases[name][1]:
			return _fail(m, "%s: the party popover open state must be %s" % [name, str(cases[name][1])])
		if pop.is_open():
			if pop.section_titles() != [StageWhyText.text("ui", "popover_why_title")] or pop.header_name() != party.party_label.text:
				return _fail(m, "%s: the party popover holds the Why section only, got %s" % [name, str(pop.section_titles())])
			if absf(pop.tail_rect().get_center().x - party.get_global_rect().get_center().x) > 1.0 or pop.frame_rect().end.y > party.get_global_rect().position.y:
				return _fail(m, "%s: the popover must sit above the party card, its tail on the card centre" % name)
			party.card_pressed.emit("")
			if pop.is_open():
				return _fail(m, "%s: a second tap must close the popover" % name)
	_feed(shell, _party_snap("capacity_spent", "Echo 1", 3))
	_settle_layout(shell)
	var named: EchoCardItem
	for c in _cards(shell):
		if (c as EchoCardItem).has_stop_glyph():
			named = c
	shell.call("_on_echo_card_pressed", "e1", named)
	var why_bonds := [StageWhyText.text("ui", "popover_why_title"), StageWhyText.text("ui", "popover_bonds_title")]
	if not pop.is_open() or pop.section_titles() != why_bonds or absf(pop.tail_rect().get_center().x - named.get_global_rect().get_center().x) > 1.0:
		return _fail(m, "a tap on the named card must open its popover above that card, Why first then Bonds: %s" % str(pop.section_titles()))
	shell.call("_on_echo_card_pressed", "e1", named)
	if pop.is_open():
		return _fail(m, "a second tap on the named card must close the popover")
	var other: EchoCardItem = _cards(shell)[0] if _cards(shell)[0] != named else _cards(shell)[2]
	shell.call("_on_echo_card_pressed", other.actor_id(), other)
	if not pop.is_open() or pop.section_titles() != [StageWhyText.text("ui", "popover_bonds_title")]:
		return _fail(m, "a card without the glyph opens its popover with no Why section: %s" % str(pop.section_titles()))
	pop.hide_now()
	party.card_pressed.emit("")
	if pop.is_open():
		return _fail(m, "named stop: the Why sits on the named card, so the party card has nothing to open")
	m[0].free()
	return { "ok": true }


static func _t_no_shift() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	for count in [1, 3, 5]:
		var seen: Array = []
		for kind in ["capacity_spent", "", "interrupted"]:
			for named in ["", "Echo 1"]:
				_feed(shell, _party_snap(kind, named, count))
				_settle_layout(shell)
				var rects: Array = [(shell.get_node("%PartyCard") as Control).get_global_rect()]
				for c in _cards(shell):
					rects.append((c as Control).get_global_rect())
				seen.append(rects)
		for rects in seen:
			if rects != seen[0]:
				return _fail(m, "party %d: cards moved between glyph states: %s vs %s" % [count, str(rects), str(seen[0])])
	m[0].free()
	return { "ok": true }


static func _t_combat_bar() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var actors: Array = []
	for i in range(3):
		actors.append({ "id": "a%d" % i, "name": "Ally %d" % i, "faction": "echo", "hp": 10, "max_hp": 10, "emotional_status": "grounded" })
	actors.append({ "id": "foe", "name": "Foe", "faction": "enemy", "hp": 5, "max_hp": 5 })
	shell.call("_update_echo_bar", { "type": "flow.encounter", "data": { "actors": actors } })
	_settle_layout(shell)
	var bar := shell.get_node("%EchoBar")
	var party := shell.get_node("%PartyCard") as Control
	var frame := shell.get_node("%EchoBarFrame")
	var visible_children := frame.get_children().filter(func(c: Node) -> bool: return (c as Control).visible)
	var ok: bool = bar.get_child_count() == 3 and not party.visible and visible_children.size() == 1
	m[0].free()
	return { "ok": ok, "error": "combat bar must hold 3 Echo cards and no party card" }


static func _t_glyph_corner() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var error := ""
	for named in ["Echo 1", ""]:
		_feed(shell, _party_snap("capacity_spent", named, 3))
		_settle_layout(shell)
		var holder: EchoCardItem = shell.get_node("%PartyCard")
		for c in _cards(shell):
			if (c as EchoCardItem).has_stop_glyph():
				holder = c
		if not holder.has_stop_glyph():
			return _fail(m, "no card holds the glyph")
		var glyph := holder.stop_glyph_rect()
		var portrait := (holder.get_node("%PortraitPanel") as Control).get_global_rect()
		var name_left := portrait.end.x
		# An Echo's own card: 5 percent of 720. The party card: the snapshot default, floor 24.
		var side := 24.0 if holder == shell.get_node("%PartyCard") else 36.0
		if glyph.size.x != side or glyph.size.y != side:
			error = "glyph must be %s px at 1280x720, got %s" % [str(side), str(glyph.size)]
		elif holder == shell.get_node("%PartyCard"):
			var label := (holder.get_node("%PartyLabel") as Control).get_global_rect()
			if glyph.position.x < label.position.x or glyph.get_center().y < label.position.y or glyph.get_center().y > label.end.y:
				error = "party glyph %s must sit beside the party label %s" % [str(glyph), str(label)]
		elif glyph.get_center().x > portrait.get_center().x or glyph.get_center().y < portrait.get_center().y:
			error = "glyph centre %s must sit at the bottom left of the portrait %s" % [str(glyph.get_center()), str(portrait)]
		if error != "":
			break
	m[0].free()
	return { "ok": error == "", "error": error }


## The popover that holds the Why section sits above the glyph holder (its tail on the holder centre), inside the safe area, with the
## popover gap and tail between it and the card. It is the shared Echo popover: an overlay over the action row, as in mockup v4.
static func _t_why_place() -> Dictionary:
	for view_size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		for count in [3, 5]:
			for source in ["party", "named", "token_party", "token_named"]:
				var m := _mount(RealmShellScene, view_size)
				var shell := m[1] as RealmShell
				shell.set_layout({ "profile": &"standard", "logical_size": Vector2(view_size), "safe_insets": Vector4.ZERO })
				var party_holds: bool = source.ends_with("party")
				var snap := _explore_snap(1, "capacity_spent", "" if party_holds else "Echo 1", 0)
				snap["data"]["party_preview"] = _party_snap("x", "", count)["data"]["party_preview"]
				snap["data"]["stop"]["echo_id"] = "" if party_holds else "e1"
				shell.set_snapshot(snap)
				_settle_layout(shell)
				shell.call("_on_stop_beat", &"mark")
				var pop := shell.get_node("%EchoPopover") as EchoPopover
				var holder := shell.get("_stop_holder") as EchoCardItem
				var where := "%s party %d source %s" % [str(view_size), count, source]
				if holder == null:
					return _fail(m, "%s: no mark holder" % where)
				match source:
					"party", "named": shell.call("_toggle_popover", holder)
					_: shell.call("_on_why_requested")
				if not pop.is_open() or shell.get("_popover_card") != holder or pop.section_titles().is_empty() \
						or pop.section_titles()[0] != StageWhyText.text("ui", "popover_why_title"):
					return _fail(m, "%s: the holder's popover did not open with the Why section first" % where)
				var h := float(view_size.y)
				var gap := ShareSize.px({}, "echo_popover_gap", h, 0.0111, 6.0, 12.0)
				var tail := ShareSize.px({}, "echo_popover_tail", h, 0.0125, 9.0, 14.0)
				var rect := pop.frame_rect()
				var icon := holder.get_global_rect()
				var safe := Rect2(Vector2(16, 16), Vector2(view_size) - Vector2(32, 32))
				var error := ""
				if absf(rect.end.y + tail + gap - icon.position.y) > 1.0:
					error = "frame bottom %f + tail %f + gap %f must meet the card top %f" % [rect.end.y, tail, gap, icon.position.y]
				elif absf(pop.tail_rect().get_center().x - icon.get_center().x) > 1.0:
					error = "tail centre %f must match the holder centre %f" % [pop.tail_rect().get_center().x, icon.get_center().x]
				elif not safe.encloses(rect):
					error = "popover %s outside the safe area" % str(rect)
				elif rect.size.y > h * 0.5 or pop.get_node("%Scroll").get_v_scroll_bar().visible:
					# A wrapped row measured at width 0 made the popover fill the screen; the Why rows are short.
					error = "popover %s is taller than half the screen or scrolls" % str(rect.size)
				if error != "":
					return _fail(m, "%s: %s" % [where, error])
				m[0].free()
	return { "ok": true }


static func _t_token_tap_rules() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var card := shell.get_node("%EchoPopover") as EchoPopover
	var empty := _snap("", "")
	empty["data"]["travel_why"] = {}
	var cases := {
		"mark": [_snap("capacity_spent", ""), true],
		"no mark, entry exists": [_snap("", ""), true],
		"no mark, no entry": [empty, false],
	}
	for name in cases:
		_feed(shell, cases[name][0])
		shell.call("_on_why_requested")
		if card.is_open() != cases[name][1]:
			return _fail(m, "token tap, %s: open state must be %s" % [name, str(cases[name][1])])
		if card.is_open() and (shell.get("_popover_card") != shell.get_node("%PartyCard") or card.section_titles() != [StageWhyText.text("ui", "popover_why_title")]):
			return _fail(m, "token tap, %s: the party card's popover with the Why section must open" % name)
		card.hide_now()
	m[0].free()
	return { "ok": true }


static func _t_token_tap_closes() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var card := shell.get_node("%EchoPopover") as EchoPopover
	_feed(shell, _snap("capacity_spent", ""))
	shell.call("_on_why_requested")
	if not card.is_open():
		return _fail(m, "first token tap must open the card")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(640, 300)
	shell.call("_input", press)
	shell.call("_on_why_requested")
	if card.is_open():
		return _fail(m, "second token tap (press closes, release taps) must leave the popover closed")
	m[0].free()
	return { "ok": true }


static func _t_hidden_shell() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var card := shell.get_node("%EchoPopover") as EchoPopover
	_feed(shell, _snap("capacity_spent", ""))
	shell.call("_on_why_requested")
	if not card.is_open():
		return _fail(m, "the card must open before the shell is hidden")
	shell.visible = false  # AppRoot hides non-target shells the same way
	if card.is_open():
		return _fail(m, "hiding the shell must close the popover")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	shell.call("_input", cancel)
	if (m[0] as Viewport).is_input_handled():
		return _fail(m, "a hidden shell must not handle ui_cancel")
	m[0].free()
	return { "ok": true }


static func _t_same_holder_fade() -> Dictionary:
	for early_beat in [false, true]:
		var m := _mount(RealmShellScene)
		var shell := m[1] as RealmShell
		_feed(shell, _snap("capacity_spent", "Kofi"))
		var card: EchoCardItem
		for c in _cards(shell):
			if (c as EchoCardItem).has_stop_glyph():
				card = c
		var glyph := card.get_node("%StopGlyph") as TextureRect
		var old_tex := StopGlyphs.texture("capacity_spent")
		var new_tex := StopGlyphs.texture("interrupted")
		shell.call("_on_advance_started")
		shell.call("_on_travel_started")
		_feed(shell, _snap("interrupted", "Kofi"))
		if glyph.texture != old_tex or not is_equal_approx(glyph.modulate.a, 0.5):
			return _fail(m, "old glyph must stay at alpha 0.5 until the fade runs, got alpha %f" % glyph.modulate.a)
		if early_beat:
			shell.call("_on_stop_beat", &"mark")
			if glyph.texture != new_tex:
				return _fail(m, "a beat before the fade ends must show the new shape")
		else:
			var fade: Tween = (card.get("_motion") as StopMarkMotion).get("_fade")
			fade.custom_step(0.1)
			if glyph.texture != old_tex or not (glyph.modulate.a > 0.0 and glyph.modulate.a < 0.5):
				return _fail(m, "old glyph must fade, not cut: alpha %f" % glyph.modulate.a)
			fade.custom_step(0.15)
			if glyph.texture != new_tex or glyph.modulate.a != 0.0:
				return _fail(m, "after the fade the new shape waits unseen")
			shell.call("_on_stop_beat", &"mark")
		var settle: Tween = (card.get("_motion") as StopMarkMotion).get("_settle")
		settle.custom_step(1.0)
		if glyph.texture != new_tex or not is_equal_approx(glyph.modulate.a, 1.0):
			return _fail(m, "new glyph must settle in")
		m[0].free()
	return { "ok": true }


static func _t_no_mark_without_kind() -> Dictionary:
	var m := _mount(RealmShellScene)
	_feed(m[1], _snap("", ""))
	var party := m[1].get_node("%PartyCard") as EchoCardItem
	var any_glyph := party.has_stop_glyph() or _cards(m[1]).any(func(c: Node) -> bool: return (c as EchoCardItem).has_stop_glyph())
	var ok: bool = party.visible and not any_glyph
	m[0].free()
	return { "ok": ok, "error": "no stop kind must show no mark" }


static func _visible_texts(root: Node) -> Array[String]:
	var out: Array[String] = []
	for n in root.find_children("*", "Label", true, false):
		if (n as Label).is_visible_in_tree() or (n as Label).visible:
			out.append((n as Label).text)
	return out


const _WHY_ROWS: Array[String] = ["%RowCause", "%RowPurpose", "%RowRoute", "%RowHazard", "%RowLog", "%RowSlowing", "%RowEcho"]


static func _t_why_card_clean() -> Dictionary:
	var m := _mount(WhySectionScene)
	var card := m[1] as WhySection
	for echo in ["", "Ama"]:
		card.fill({ "cause": "echo", "purpose_family": "read", "route_character": "skirted", "stop_kind": "paused_to_read",
			"named_echo_name": echo, "echo_reason_class": "fear" if echo != "" else "" })
		var shown := 0
		for text in _visible_texts(card):
			for ch in text:
				if ch >= "0" and ch <= "9":
					return _fail(m, "digit in why card text: " + text)
			if text.contains("internal_echo_id"):
				return _fail(m, "id in why card text")
		for row in _WHY_ROWS:
			var label := card.get_node(row) as Label
			if label.visible:
				shown += 1
				if label.text.is_empty():
					return _fail(m, "empty row visible: " + row)
		if shown > 4 or shown == 0:
			return _fail(m, "rows shown: %d" % shown)
	card.fill({ "cause": "echo", "purpose_family": "advance", "route_character": "direct", "named_echo_name": "Ama", "echo_reason_class": "fear",
		"hazard_note": "burned", "hazard_log": "missed_burning", "known_slowing": true })
	var worst := 0
	for row in _WHY_ROWS:
		var label := card.get_node(row) as Label
		if label.visible:
			worst += 1
			if label.text.is_empty():
				return _fail(m, "empty row visible: " + row)
	if worst > 6:
		return _fail(m, "worst case shows %d rows, the rules give 6" % worst)
	m[0].free()
	return { "ok": true }


static func _t_why_unknown_token() -> Dictionary:
	var m := _mount(WhySectionScene)
	var card := m[1] as WhySection
	card.fill({ "cause": "e_0142", "purpose_family": "_status", "route_character": "7", "stop_kind": "nope", "named_echo_name": "", "echo_reason_class": "" })
	var texts := _visible_texts(card).filter(func(t: String) -> bool: return not t.is_empty() and t != "✕")
	m[0].free()
	return { "ok": texts.is_empty(), "error": "unknown tokens must show nothing, got %s" % str(texts) }


static func _t_step_row_lost() -> Dictionary:
	var m := _mount(StageScene)
	var screen := m[1] as StageExploreScreen
	var data := { "map_width": 6, "map_height": 6, "party_pos": { "col": 1, "row": 1 }, "step_budget": 5, "effective_steps": 3,
		"party_preview": [], "situations": [], "terrain": {} }
	screen.set_snapshot({ "type": "flow.stage_explore", "data": data, "actions": {} })
	var bar := screen.get_node("%StepProgressBar")
	var ok: bool = int(bar.get("_budget")) == 5 and int(bar.get("_lost")) == 2 \
		and bar.get_parent() == screen.get_node("%StepBudgetRow") and not screen.has_node("%StepBarShake")
	m[0].free()
	return { "ok": ok, "error": "bar must hold 5 diamonds with 2 lost, directly in the step row" }


static func _t_fraction_label_gone() -> Dictionary:
	var m := _mount(StageScene)
	var gone: bool = m[1].get_node_or_null("%StepFractionLabel") == null
	m[0].free()
	return { "ok": gone, "error": "StepFractionLabel must be deleted (D-43)" }


static func _t_presentation_read() -> Dictionary:
	var m := _mount(StageScene)
	var screen := m[1] as StageExploreScreen
	var fallback: float = screen.call("_pres", "walk_seconds", 0.5)
	screen.set("_presentation", { "walk_seconds": 0.9, "bad": "text" })
	var read: float = screen.call("_pres", "walk_seconds", 0.5)
	var bad: float = screen.call("_pres", "bad", 0.25)
	m[0].free()
	return { "ok": is_equal_approx(fallback, 0.5) and is_equal_approx(read, 0.9) and is_equal_approx(bad, 0.25), "error": "_pres read or fallback wrong" }


static func _t_no_directive_literal() -> Dictionary:
	var re := RegEx.create_from_string("[\"']directive\\.(?!(select|confirm)[\"'])[a-z_]+[\"']")
	var stack: Array[String] = ["res://ui"]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			stack.append(dir + "/" + sub)
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") or f.ends_with(".tscn"):
				if re.search(FileAccess.get_file_as_string(dir + "/" + f)) != null:
					return { "ok": false, "error": "Directive id literal in " + dir + "/" + f }
	return { "ok": true }


# ─── Stop motion (F2) ─────────────────────────────────────────────────────────

static func _pres_full() -> Dictionary:
	return { "walk_seconds": 0.5, "snippet_fade_in_seconds": 0.4, "snippet_hold_seconds": 2.1, "snippet_fade_out_seconds": 0.5,
		"stop_rest_seconds": 0.2, "beat_gap_seconds": 0.1, "glyph_fade_seconds": 0.2, "glyph_settle_seconds": 0.4,
		"glyph_settle_from_scale": 0.9, "glyph_settle_overshoot_scale": 1.2, "chip_settle_seconds": 0.3, "glyph_press_seconds": 0.08,
		"why_open_seconds": 0.15, "why_close_seconds": 0.1, "portrait_pulse_seconds": 0.6, "portrait_pulse_peak": 1.5,
		"readiness_shake_seconds": 0.25, "readiness_shake_strength": 0.7, "readiness_shake_cycles": 2.0, "readiness_shake_decay": 4.0, "cross_stagger_seconds": 0.1, "cross_in_seconds": 0.2,
		"reduced_motion_fade_seconds": 0.15, "overlay_hold_seconds": 0.35 }


static func _explore_snap(col: int, kind: String, named: String, lost: int, snippet: String = "") -> Dictionary:
	var snap := _snap(kind, named)
	var d: Dictionary = snap["data"]
	d.merge({ "map_width": 6, "map_height": 6, "party_pos": { "col": col, "row": 1 }, "step_budget": 5, "effective_steps": 5 - lost,
		"situations": [], "terrain": {}, "presentation": _pres_full(), "travel_snippet": snippet,
		"traveled_origin": { "col": 1, "row": 1 }, "traveled_path": [{ "col": 2, "row": 1 }, { "col": 3, "row": 1 }] if col > 1 else [] })
	snap["actions"] = { "cta.advance_turn": {} }
	return snap


## Mounts the stage screen on its first-entry snapshot, then sends a travel snapshot. Returns [viewport, screen, beats].
static func _travel(kind: String, named: String, lost: int, snippet: String = "") -> Array:
	var m := _mount(StageScene)
	var screen := m[1] as StageExploreScreen
	var beats: Array = []
	screen.stop_beat.connect(func(b: StringName) -> void: beats.append(b))
	screen.set_snapshot(_explore_snap(1, kind, named, 0))
	screen.set_snapshot(_explore_snap(3, kind, named, lost, snippet))
	return [m[0], screen, beats]


static func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.002


static func _t_motion_calm() -> Dictionary:
	var t := _travel("capacity_spent", "Kofi", 0)
	var screen := t[1] as StageExploreScreen
	var plan: Dictionary = screen.get("_stop_plan")
	var ok: bool = _near(plan["mark_at"], 0.2) and _near(plan["ready_at"], 0.6) and _near(plan["pulse_at"], 0.7) and _near(plan["snippet_at"], 0.7)
	if not ok:
		return _fail(t, "calm plan wrong: %s" % str(plan))
	var walk := screen.get("_travel_tween") as Tween
	walk.custom_step(0.5001)
	var stop := screen.get("_stop_tween") as Tween
	if stop == null or not stop.is_valid():
		return _fail(t, "walk end must start the stop beats")
	stop.custom_step(0.19)
	if not (t[2] as Array).is_empty():
		return _fail(t, "mark must wait for stop_rest_seconds")
	stop.custom_step(0.02)
	if t[2] != [&"mark"]:
		return _fail(t, "mark beat missing at rest end: %s" % str(t[2]))
	stop.custom_step(0.5001)
	if t[2] != [&"mark", &"pulse"]:
		return _fail(t, "pulse must follow the mark: %s" % str(t[2]))
	t[0].free()
	return { "ok": true }


static func _t_overlay_after_mark() -> Dictionary:
	for lost in [0, 2, 5]:
		var m := _mount(StageScene)
		var screen := m[1] as StageExploreScreen
		var events: Array = []
		var clock := [0.0]
		screen.stop_beat.connect(func(b: StringName) -> void: events.append([b, clock[0]]))
		screen.modal_requested.connect(func(_id: StringName, _payload: Dictionary) -> void: events.append([&"modal", clock[0]]))
		screen.set_snapshot(_explore_snap(1, "capacity_spent", "Kofi", 0))
		var travel := _explore_snap(3, "capacity_spent", "Kofi", lost)
		travel["data"]["contact_pending"] = { "x": 1 }
		screen.set_snapshot(travel)
		var walk := screen.get("_travel_tween") as Tween
		for i in range(300):
			clock[0] += 0.01
			walk.custom_step(0.01)
			var stop: Tween = screen.get("_stop_tween")
			if stop != null and stop.is_valid() and clock[0] > 0.5:
				stop.custom_step(0.01)
		var mark_at := -1.0
		var modal_at := -1.0
		for e in events:
			if e[0] == &"mark":
				mark_at = e[1]
			elif e[0] == &"modal":
				modal_at = e[1]
		if modal_at < 0.0 or mark_at < 0.0 or modal_at < mark_at:
			return _fail(m, "lost %d: mark at %f, modal at %f" % [lost, mark_at, modal_at])
		m[0].free()
	return { "ok": true }


static func _t_motion_shaken() -> Dictionary:
	var t := _travel("capacity_spent", "", 2)
	var screen := t[1] as StageExploreScreen
	var plan: Dictionary = screen.get("_stop_plan")
	# shake 0.25 vs crosses 0.1 + 0.2 = 0.3: the longer one sets the beat; the mark follows after the gap.
	if not (_near(plan["cross_at"], 0.2) and _near(plan["mark_at"], 0.6) and float(plan["pulse_at"]) < 0.0):
		return _fail(t, "shaken plan wrong: %s" % str(plan))
	var bar := screen.get_node("%StepProgressBar")
	var layer := screen.get_node("%PartyTokenLayer") as Node2D
	var cam := screen.camera
	cam.zoom = Vector2(2, 2)
	(screen.get("_travel_tween") as Tween).custom_step(0.5001)
	var stop := screen.get("_stop_tween") as Tween
	if cam.is_shaking():
		return _fail(t, "the readiness shake must wait for its beat")
	stop.custom_step(0.201)
	var cross := screen.get("_cross_tween") as Tween
	if cross == null or not cross.is_valid() or not cam.is_shaking():
		return _fail(t, "the beat must start the crosses and the camera shake")
	if (bar.get("_cross_alpha") as Array).any(func(a: float) -> bool: return a > 0.0):
		return _fail(t, "crosses must be hidden before the beat")
	cam._process(0.025)
	# U7 D-119: readiness shakes the camera sideways (strength 0.7 of the table above), never the bar or the token.
	# Screen px = 0.016 x 720 x 0.7 x jitter (0.9 to 1.1) x pose(0.025 of 0.25 s, decay 4, 2 cycles) = 0.637; offset = px / zoom 2.
	var px := cam.offset.x * 2.0
	var lo := 11.52 * 0.7 * 0.9 * 0.637 * cos(deg_to_rad(10.0)) - 0.01
	if not (absf(px) >= lo and absf(px) <= 11.52 * 0.7 * 1.1 * 0.637 + 0.01 and absf(cam.offset.y) <= absf(cam.offset.x) * tan(deg_to_rad(10.0)) + 0.001):
		return _fail(t, "readiness shake: camera offset %s at zoom 2 (screen px x %.2f, want %.2f..%.2f sideways)" % [cam.offset, px, lo, 11.52 * 0.7 * 1.1 * 0.637])
	if layer.position != Vector2.ZERO or (bar as Control).position.x != 0.0:
		return _fail(t, "the shake must not move the token or the bar: token %s bar %f" % [layer.position, (bar as Control).position.x])
	cam._process(0.3)
	if cam.offset != Vector2.ZERO or cam.is_shaking():
		return _fail(t, "shake must end at offset zero, got %s" % str(cam.offset))
	cross.custom_step(0.31)
	if (bar.get("_cross_alpha") as Array).any(func(a: float) -> bool: return not _near(a, 1.0)):
		return _fail(t, "all crosses must be in after the stagger")
	t[0].free()
	return { "ok": true }


static func _t_motion_snippet() -> Dictionary:
	var t := _travel("capacity_spent", "Kofi", 0, "A line.")
	var screen := t[1] as StageExploreScreen
	var label := screen.get_node("%TravelSnippetLabel") as Label
	var tween := screen.get("_snippet_tween") as Tween
	tween.custom_step(0.5 + 0.7 - 0.01)
	var early := label.modulate.a
	tween.custom_step(0.21)
	var later := label.modulate.a
	t[0].free()
	if early != 0.0 or later < 0.4:
		return { "ok": false, "error": "snippet must start 0.7 s after the walk begins; early %f later %f" % [early, later] }
	var m := _mount(StageScene)
	var screen2 := m[1] as StageExploreScreen
	screen2.set_snapshot(_explore_snap(1, "capacity_spent", "Kofi", 0, "Entry line."))
	(screen2.get("_snippet_tween") as Tween).custom_step(0.2)
	var at_once: float = (screen2.get_node("%TravelSnippetLabel") as Label).modulate.a
	m[0].free()
	return { "ok": at_once > 0.4, "error": "a stage entry must play the snippet at once" }


static func _t_motion_cut() -> Dictionary:
	var t := _travel("capacity_spent", "", 2, "A line.")
	var screen := t[1] as StageExploreScreen
	var btn := screen.get_node("%AdvanceButton") as Button
	if not btn.disabled:
		return _fail(t, "Advance must wait during the walk")
	(screen.get("_travel_tween") as Tween).custom_step(0.5001)
	var stop := screen.get("_stop_tween") as Tween
	stop.custom_step(0.201)
	var cam := screen.camera
	cam._process(0.06)
	stop.custom_step(0.9 - 0.201 + 0.01)
	if btn.disabled:
		return _fail(t, "Advance must be ready when the mark has settled")
	var ready_at := float((screen.get("_stop_plan") as Dictionary)["ready_at"])
	if ready_at < 0.8:
		return _fail(t, "ready_at too early: %f" % ready_at)
	var started := [0]
	screen.advance_started.connect(func() -> void: started[0] += 1)
	screen.call("_on_advance_pressed")
	var layer := screen.get_node("%PartyTokenLayer") as Node2D
	var bar := screen.get_node("%StepProgressBar")
	var dead := not cam.is_shaking() and cam.offset == Vector2.ZERO and not stop.is_valid() and not (screen.get("_cross_tween") as Tween).is_valid()
	var ok: bool = dead and started[0] == 1 and layer.position.x == 0.0 and (bar as Control).position.x == 0.0 \
		and not (bar.get("_cross_alpha") as Array).any(func(a: float) -> bool: return a < 1.0)
	t[0].free()
	return { "ok": ok, "error": "a new Advance must kill every stop tween and reset the board" }


static func _t_lock_walk_end() -> Dictionary:
	for lost in [0, 2]:
		var t := _travel("capacity_spent", "", lost)
		var screen := t[1] as StageExploreScreen
		var btn := screen.get_node("%AdvanceButton") as Button
		var walk := screen.get("_travel_tween") as Tween
		if not btn.disabled:
			return _fail(t, "lost %d: Advance must be off during the walk" % lost)
		walk.custom_step(0.4)
		if not btn.disabled:
			return _fail(t, "lost %d: Advance must stay off until the walk ends" % lost)
		walk.custom_step(0.1001)
		if btn.disabled:
			return _fail(t, "lost %d: Advance must be ready when the walk ends" % lost)
		var stop := screen.get("_stop_tween") as Tween
		if stop == null or not stop.is_valid():
			return _fail(t, "lost %d: the stop beats must still run" % lost)
		for i in range(150):
			if stop.is_valid():
				stop.custom_step(0.01)
			if btn.disabled:
				return _fail(t, "lost %d: a stop beat disabled Advance at step %d" % [lost, i])
		t[0].free()
	return { "ok": true }


static func _t_press_in_beats() -> Dictionary:
	var t := _travel("capacity_spent", "Kofi", 2, "A line.")
	var screen := t[1] as StageExploreScreen
	var started := [0]
	screen.advance_started.connect(func() -> void: started[0] += 1)
	(screen.get("_travel_tween") as Tween).custom_step(0.5001)
	var stop := screen.get("_stop_tween") as Tween
	stop.custom_step(0.21)
	var cam := screen.camera
	cam._process(0.05)
	var was_shaking := cam.offset != Vector2.ZERO
	screen.call("_on_advance_pressed")
	screen.call("_on_advance_pressed")
	var bar := screen.get_node("%StepProgressBar")
	var layer := screen.get_node("%PartyTokenLayer") as Node2D
	var dead := was_shaking and not stop.is_valid() and not cam.is_shaking() and cam.offset == Vector2.ZERO and not (screen.get("_cross_tween") as Tween).is_valid()
	var reset: bool = layer.position.x == 0.0 and (bar as Control).position.x == 0.0 \
		and not (bar.get("_cross_alpha") as Array).any(func(a: float) -> bool: return a < 1.0)
	var ok: bool = dead and reset and started[0] == 1 and bool(screen.get("_advance_pending"))
	t[0].free()
	return { "ok": ok, "error": "a press in the stop beats must kill them, reset the board and start one Advance (dead %s, reset %s, started %d)" % [str(dead), str(reset), started[0]] }


static func _t_step_row_depth() -> Dictionary:
	# budget, effective, depth (-1 = absent), crossed, lost to readiness
	var cases := [[3, 3, 2, 1, 0], [6, 6, 5, 1, 0], [6, 5, 4, 2, 1], [3, 3, 0, 3, 0], [6, 6, 6, 0, 0], [6, 6, 9, 0, 0], [5, 3, -1, 2, 2]]
	for c in cases:
		var m := _mount(StageScene)
		var screen := m[1] as StageExploreScreen
		var data := { "map_width": 6, "map_height": 6, "party_pos": { "col": 1, "row": 1 }, "step_budget": c[0], "effective_steps": c[1],
			"party_preview": [], "situations": [], "terrain": {} }
		if c[2] >= 0:
			data["commitment_depth"] = c[2]
		screen.set_snapshot({ "type": "flow.stage_explore", "data": data, "actions": {} })
		var bar := screen.get_node("%StepProgressBar")
		var plan: Dictionary = screen.call("_build_stop_plan", data)
		var ok: bool = int(bar.get("_budget")) == c[0] and int(bar.get("_lost")) == c[3] and int(plan["crossed"]) == c[3] and int(plan["lost"]) == c[4] \
			and (float(plan["cross_at"]) >= 0.0) == (c[3] > 0)
		m[0].free()
		if not ok:
			return { "ok": false, "error": "case %s: crossed %d lost %d plan %s" % [str(c), int(bar.get("_lost")), c[4], str(plan)] }
	return { "ok": true }


static func _t_motion_reduced() -> Dictionary:
	StopMarkMotion.reduced = true
	var t := _travel("capacity_spent", "Kofi", 2)
	var screen := t[1] as StageExploreScreen
	var plan: Dictionary = screen.get("_stop_plan")
	(screen.get("_travel_tween") as Tween).custom_step(0.5001)
	(screen.get("_stop_tween") as Tween).custom_step(0.001)
	screen.camera._process(0.05)
	var no_shake: bool = not screen.camera.is_shaking() and screen.camera.offset == Vector2.ZERO
	var crosses := screen.get("_cross_tween") as Tween
	var plan_ok: bool = _near(plan["cross_at"], 0.0) and _near(plan["mark_at"], 0.15 + 0.1) and float(plan["pulse_at"]) < 0.0
	StopMarkMotion.reduced = false
	t[0].free()
	var m := _mount(RealmShellScene)
	StopMarkMotion.reduced = true
	var snap := _snap("capacity_spent", "Kofi")
	snap["data"]["presentation"] = _pres_full()
	m[1].call("_on_travel_started")
	_feed(m[1], snap)
	m[1].call("_on_stop_beat", &"mark")
	var holder: EchoCardItem
	for card in _cards(m[1]):
		if (card as EchoCardItem).has_stop_glyph():
			holder = card
	var glyph := holder.get_node("%StopGlyph") as Control
	m[1].call("_on_stop_beat", &"pulse")
	var settle := holder.get("_motion").get("_settle") as Tween
	settle.custom_step(0.05)
	var scale_flat: bool = glyph.scale == Vector2.ONE
	var no_pulse: bool = holder.get("_pulse") == null
	StopMarkMotion.reduced = false
	m[0].free()
	var ok: bool = no_shake and crosses != null and plan_ok and scale_flat and no_pulse
	return { "ok": ok, "error": "reduced: shake %s crosses %s plan %s flat %s nopulse %s" % [no_shake, crosses != null, plan_ok, scale_flat, no_pulse] }


static func _t_motion_shell_mark() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell: Control = m[1]
	var snap := _snap("interrupted", "Kofi")
	snap["data"]["presentation"] = _pres_full()
	shell.call("_on_travel_started")
	_feed(shell, snap)
	var holder: EchoCardItem
	for card in _cards(shell):
		if (card as EchoCardItem).has_stop_glyph():
			holder = card
	var glyph := holder.get_node("%StopGlyph") as Control
	var why := shell.get_node("%EchoPopover") as EchoPopover
	if glyph.modulate.a != 0.0:
		return _fail(m, "the mark must be invisible before its beat")
	holder.card_pressed.emit(holder.actor_id())
	if why.is_open():
		return _fail(m, "a tap before the mark shows must do nothing")
	shell.call("_on_stop_beat", &"mark")
	var settle := holder.get("_motion").get("_settle") as Tween
	if settle == null or not settle.is_valid():
		return _fail(m, "the mark must settle on its beat")
	holder.card_pressed.emit(holder.actor_id())
	if not why.is_open() or why.section_titles().is_empty() or why.section_titles()[0] != StageWhyText.text("ui", "popover_why_title"):
		return _fail(m, "a tap must open the popover with its Why section from the first visible frame")
	settle.custom_step(0.239)
	var over := glyph.scale.x
	settle.custom_step(0.5001)
	var rest := glyph.scale.x
	var alpha := glyph.modulate.a
	m[0].free()
	return { "ok": over > 1.15 and over <= 1.2001 and _near(rest, 1.0) and _near(alpha, 1.0), "error": "settle must overshoot to 1.2 then rest at 1 (over %f)" % over }


static func _t_motion_press_pulse() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell: Control = m[1]
	var snap := _snap("interrupted", "Kofi")
	snap["data"]["presentation"] = _pres_full()
	_feed(shell, snap)
	var holder: EchoCardItem
	for card in _cards(shell):
		if (card as EchoCardItem).has_stop_glyph():
			holder = card
	var glyph := holder.get_node("%StopGlyph") as Control
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	holder.call("_on_gui_input", down)
	(holder.get("_motion").get("_press") as Tween).custom_step(0.09)
	var pressed_ok: bool = _near(glyph.modulate.r, 0.85) and _near(glyph.scale.x, 0.95)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	holder.call("_on_gui_input", up)
	(holder.get("_motion").get("_press") as Tween).custom_step(0.09)
	var back_ok: bool = _near(glyph.modulate.r, 1.0) and _near(glyph.scale.x, 1.0)
	shell.call("_on_stop_beat", &"pulse")
	var portrait := holder.get_node("%PortraitPanel") as Control
	var pulse := holder.get("_pulse") as Tween
	pulse.custom_step(0.301)
	var peak := portrait.modulate.r
	pulse.custom_step(0.31)
	var end := portrait.modulate.r
	m[0].free()
	return { "ok": pressed_ok and back_ok and _near(peak, 1.5) and _near(end, 1.0),
		"error": "press %s back %s pulse peak %f end %f" % [pressed_ok, back_ok, peak, end] }


static func _t_motion_no_leak() -> Dictionary:
	var snap1 := _explore_snap(1, "capacity_spent", "", 2)
	var snap2 := _explore_snap(3, "capacity_spent", "", 2, "A line.")
	var before := [snap1.hash(), snap2.hash()]
	var m := _mount(StageScene)
	var screen := m[1] as StageExploreScreen
	screen.set_snapshot(snap1)
	screen.set_snapshot(snap2)
	(screen.get("_travel_tween") as Tween).custom_step(0.5001)
	(screen.get("_stop_tween") as Tween).custom_step(0.25)
	var tweens: Array = []
	for name in ["_travel_tween", "_stop_tween", "_cross_tween", "_snippet_tween"]:
		tweens.append(screen.get(name))
	if tweens.any(func(x: Variant) -> bool: return x == null or not (x as Tween).is_valid()):
		return _fail(m, "every effect tween must run before the exit")
	m[0].free()
	var leaked := tweens.any(func(x: Variant) -> bool: return (x as Tween).is_valid())
	return { "ok": not leaked and before == [snap1.hash(), snap2.hash()], "error": "a tween outlived the screen, or a snapshot changed" }


static func _t_glyph_textures() -> Dictionary:
	for kind in StopGlyphs.KINDS:
		var tex := StopGlyphs.texture(kind)
		if tex == null:
			return { "ok": false, "error": "%s: no texture" % kind }
		var img := tex.get_image()
		if tex.get_width() != 256 or tex.get_height() != 256 or not img.detect_alpha():
			return { "ok": false, "error": "%s: must be 256 x 256 with alpha" % kind }
	if StopGlyphs.texture("not_a_kind") != null:
		return { "ok": false, "error": "an unknown kind must give null" }
	return { "ok": true }


static func _t_no_svg_glyph() -> Dictionary:
	for f in DirAccess.get_files_at("res://assets/ui/stage_stop_glyphs"):
		if f.contains(".svg"):
			return { "ok": false, "error": "svg glyph left: %s" % f }
	if FileAccess.get_file_as_string("res://ui/components/StopGlyphs.gd").contains(".svg"):
		return { "ok": false, "error": "StopGlyphs.gd still names .svg" }
	return { "ok": true }


static func _t_glyph_filter() -> Dictionary:
	var card := CardScene.instantiate() as Control
	var why := WhySectionScene.instantiate() as Control
	var ok: bool = (card.get_node("%StopGlyph") as TextureRect).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS \
		and (why.get_node("%HeaderGlyph") as TextureRect).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	card.free()
	why.free()
	return { "ok": ok, "error": "both glyph rects need linear-with-mipmaps filtering" }


static func _t_glyphs_differ() -> Dictionary:
	var seen := {}
	for kind in StopGlyphs.KINDS:
		var h := StopGlyphs.texture(kind).get_image().get_data().hex_encode().hash()
		if seen.has(h):
			return { "ok": false, "error": "%s has the same image as %s" % [kind, seen[h]] }
		seen[h] = kind
	return { "ok": true }


# ---- ambush hand-off (D-97, D-98) ----

static func _ambush_snap(col: int, ambush: bool, passed: bool, pending: bool = true) -> Dictionary:
	var snap := _explore_snap(col, "capacity_spent", "Kofi", 0)
	var d: Dictionary = snap["data"]
	d["situations"] = [{ "id": "ambush.0.1", "type": "combat", "pos": { "col": 3, "row": 1 }, "revealed": true, "resolved": false,
		"is_objective": false, "passed": passed, "ambush": ambush }]
	if pending:
		d["situation_pending"] = { "situation_id": "ambush.0.1", "revealed": true, "type": "combat", "is_objective": false,
			"intel_clues": [], "choices": [], "intel_quality": "", "enemy_estimate": "" }
		snap["actions"]["cta.engage_situation"] = { "type": "stage.engage_situation", "situation_id": "ambush.0.1", "label": "Enter", "slot": "cta.engage_situation" }
		snap["actions"]["cta.ignore_situation"] = { "type": "stage.ignore_situation", "situation_id": "ambush.0.1", "label": "Ignore", "slot": "cta.ignore_situation" }
	return snap


## Mounts the screen, sends a travel snapshot that ends on `snap`, and steps the walk until the hand-off or the popup starts.
## Returns [viewport, screen, modals, actions].
static func _arrive(snap: Dictionary) -> Array:
	var m := _mount(StageScene)
	var screen := m[1] as StageExploreScreen
	var modals: Array = []
	var acts: Array = []
	screen.modal_requested.connect(func(id: StringName, _p: Dictionary) -> void: modals.append(id))
	screen.action_requested.connect(func(a: Dictionary) -> void: acts.append(a))
	screen.set_snapshot(_explore_snap(1, "capacity_spent", "Kofi", 0))
	screen.set_snapshot(snap)
	var walk := screen.get("_travel_tween") as Tween
	for i in range(400):
		if walk.is_valid() and walk.is_running():
			walk.custom_step(0.01)
	return [m[0], screen, modals, acts]


## Hand-computed. Mutation: drop `not bool(sit.get("passed", false))` in StageAmbushHandoff -> the passed row is true -> red;
## drop the `ambush` term -> the ambush-false row is true -> red.
static func _t_ambush_truth() -> Dictionary:
	var eng := { "cta.engage_situation": { "type": "stage.engage_situation" } }
	var rows := [
		["ambush, not passed, engage present", _ambush_snap(3, true, false)["data"], eng, true],
		["passed", _ambush_snap(3, true, true)["data"], eng, false],
		["not an ambush", _ambush_snap(3, false, false)["data"], eng, false],
		["no pending", _ambush_snap(3, true, false, false)["data"], eng, false],
		["engage action missing", _ambush_snap(3, true, false)["data"], {}, false],
	]
	for r in rows:
		if StageAmbushHandoff.should_auto_engage(r[1], r[2]) != r[3]:
			return { "ok": false, "error": "row '%s' must be %s" % [r[0], r[3]] }
	return { "ok": true }


## Hand-computed: a spent id is not claimable again, a new id is, an empty id never is.
## Mutation: make is_claimable ignore latched_id -> the second row is true -> red.
static func _t_ambush_latch() -> Dictionary:
	if not StageAmbushHandoff.is_claimable("", "ambush.0.1"):
		return { "ok": false, "error": "a fresh latch must allow the first claim" }
	if StageAmbushHandoff.is_claimable("ambush.0.1", "ambush.0.1"):
		return { "ok": false, "error": "the same id must not be claimed twice" }
	if not StageAmbushHandoff.is_claimable("ambush.0.1", "ambush.0.2") or StageAmbushHandoff.is_claimable("", ""):
		return { "ok": false, "error": "a new id is claimable, an empty id never" }
	var t := _arrive(_ambush_snap(3, true, false))
	var screen := t[1] as StageExploreScreen
	(screen.get("_ambush_tween") as Tween).custom_step(5.0)
	if screen.get("_ambush_latch") != "ambush.0.1":
		return _fail(t, "the dispatch must latch the id")
	screen.set_snapshot(_explore_snap(1, "capacity_spent", "Kofi", 0))
	screen.set_snapshot(_ambush_snap(3, true, false))
	if screen.get("_ambush_latch") != "":
		return _fail(t, "a new travel snapshot (a new Advance) must clear the latch")
	t[0].free()
	return { "ok": true }


## Hand-computed (hold 0.35 s, banner 0.8 s, fade 0.32 s): at 0.5 s of the delay nothing is sent; at 0.8 s one engage is sent and
## no modal is asked. A rebuild with the same snapshot sends nothing more. The test steps the tween by hand, as the other motion tests do.
## Mutation: drop the latch check in _ambush_to_handle -> the rebuild starts a second delay -> second dispatch -> red.
## Mutation: emit modal_requested in the ambush branch -> modals not empty -> red.
static func _t_ambush_engages() -> Dictionary:
	var t := _arrive(_ambush_snap(3, true, false))
	var screen := t[1] as StageExploreScreen
	var tween := screen.get("_ambush_tween") as Tween
	if tween == null or not tween.is_valid():
		return _fail(t, "the hand-off must start when the walk ends")
	var banner := screen.get_node("%TravelSnippetLabel") as Label
	if not banner.visible or banner.text != StageWhyText.pick("ambush", "banner", "ambush.0.1") or banner.text.is_empty():
		return _fail(t, "the banner must show: '%s'" % banner.text)
	tween.custom_step(0.5)
	if not t[3].is_empty():
		return _fail(t, "nothing may be sent before the banner delay ends")
	tween.custom_step(0.31)
	if not t[2].is_empty():
		return _fail(t, "the ambush must not ask for a popup: %s" % [t[2]])
	if t[3].size() != 1 or str(t[3][0].get("type", "")) != "stage.engage_situation" or str(t[3][0].get("situation_id", "")) != "ambush.0.1":
		return _fail(t, "one engage_situation for ambush.0.1 expected, got %s" % [t[3]])
	screen.set_snapshot(_ambush_snap(3, true, false))
	if t[3].size() != 1:
		return _fail(t, "a rebuild must not dispatch again: %s" % [t[3]])
	if t[2] != [&"realm.engagement"]:
		return _fail(t, "a spent id falls back to the normal popup, never a loop: %s" % [t[2]])
	t[0].free()
	return { "ok": true }


## Passed ambush and a plain situation both get the normal engagement popup and no engage dispatch.
## Mutation: let ambush_id ignore `passed` -> the first case sends an engage and no popup -> red.
static func _t_ambush_popup() -> Dictionary:
	for case in [[true, true], [false, false]]:
		var t := _arrive(_ambush_snap(3, case[0], case[1]))
		var screen := t[1] as StageExploreScreen
		if t[2] != [&"realm.engagement"] or not t[3].is_empty():
			return _fail(t, "ambush %s passed %s: want one popup and no dispatch, got modals %s actions %s" % [case[0], case[1], t[2], t[3]])
		if (screen.get("_ambush_tween") as Tween) != null:
			return _fail(t, "no hand-off may start")
		t[0].free()
	return { "ok": true }


## During the delay Advance and Return are disabled; a snapshot with no pending ambush cancels the wait and gives them back.
## Mutation: drop `or _ambush_locked` from the Advance line in _on_input_ready -> Advance live at walk end -> red; from the line in
## _enter_explore_mode -> Advance live after the rebuild -> red.
static func _t_ambush_lock() -> Dictionary:
	var t := _arrive(_ambush_snap(3, true, false))
	var screen := t[1] as StageExploreScreen
	var advance := screen.get_node("%AdvanceButton") as Button
	var back := screen.get_node("%ReturnButton") as Button
	if not advance.disabled or not back.disabled:
		return _fail(t, "Advance %s and Return %s must be disabled during the delay (walk end already ran _on_input_ready)" % [advance.disabled, back.disabled])
	var tween := screen.get("_ambush_tween") as Tween
	screen.set_snapshot(_ambush_snap(3, true, false))
	if not advance.disabled or not back.disabled or not tween.is_valid():
		return _fail(t, "a rebuild during the delay must keep input locked and the wait running")
	screen.set_snapshot(_ambush_snap(3, true, false, false))
	if tween.is_valid() or advance.disabled or back.disabled or banner_visible(screen):
		return _fail(t, "a snapshot without the ambush must stop the wait and restore input")
	if not t[3].is_empty():
		return _fail(t, "a cancelled hand-off must send nothing")
	t[0].free()
	return { "ok": true }


static func banner_visible(screen: Control) -> bool:
	return (screen.get_node("%TravelSnippetLabel") as Label).visible


## Reduced motion: the banner is fully opaque at once and the delay is reduced_motion_fade_seconds (0.15 s in _pres_full).
## Mutation: ignore StopMarkMotion.reduced in _begin_ambush_handoff -> alpha 0 and 0.8 s -> red.
static func _t_ambush_reduced() -> Dictionary:
	StopMarkMotion.reduced = true
	var t := _arrive(_ambush_snap(3, true, false))
	StopMarkMotion.reduced = false
	var screen := t[1] as StageExploreScreen
	var banner := screen.get_node("%TravelSnippetLabel") as Label
	if banner.modulate.a != 1.0 or not banner.visible:
		return _fail(t, "reduced motion shows the banner at once, alpha %f" % banner.modulate.a)
	var tween := screen.get("_ambush_tween") as Tween
	tween.custom_step(0.14)
	if not t[3].is_empty():
		return _fail(t, "the delay still happens in reduced motion")
	tween.custom_step(0.02)
	if t[3].size() != 1:
		return _fail(t, "one engage after 0.15 s, got %s" % [t[3]])
	t[0].free()
	return { "ok": true }


## After the engage is sent the banner shows. The first snapshot afterwards hides it: one without the ambush (refused engage) and one with
## the same pending ambush (popup fallback, no second dispatch). Hand-computed: banner visible before, invisible after, lock cleared, 1 action.
## Mutation: remove the `_ambush_sent` block in set_snapshot -> the banner stays visible -> red.
static func _t_ambush_banner_after_send() -> Dictionary:
	for same_ambush in [false, true]:
		var t := _arrive(_ambush_snap(3, true, false))
		var screen := t[1] as StageExploreScreen
		var banner := screen.get_node("%TravelSnippetLabel") as Label
		(screen.get("_ambush_tween") as Tween).custom_step(5.0)
		if t[3].size() != 1 or not banner.visible:
			return _fail(t, "fixture: one engage sent and the banner still shown, got %s, visible %s" % [t[3], banner.visible])
		screen.set_snapshot(_ambush_snap(3, true, false, same_ambush))
		if banner.visible:
			return _fail(t, "same_ambush %s: the banner must be hidden after the first snapshot" % same_ambush)
		if (screen.get_node("%AdvanceButton") as Button).disabled or (screen.get_node("%ReturnButton") as Button).disabled:
			return _fail(t, "same_ambush %s: the lock must be cleared" % same_ambush)
		if same_ambush and (t[2] != [&"realm.engagement"] or t[3].size() != 1):
			return _fail(t, "the spent id must get the normal popup and no second dispatch: modals %s actions %s" % [t[2], t[3]])
		t[0].free()
	return { "ok": true }


## Reduced motion sends the engage once and runs no flash. The flash resets the node alpha to 0 when it starts, so a pre-set alpha of 0.5
## survives only when no flash runs. The normal path is checked first, so the probe is known to see a flash.
## Mutation: drop the `not StopMarkMotion.reduced` guard -> alpha 0.0 -> red.
static func _t_ambush_reduced_no_flash() -> Dictionary:
	for reduced in [false, true]:
		StopMarkMotion.reduced = reduced
		var t := _arrive(_ambush_snap(3, true, false))
		var screen := t[1] as StageExploreScreen
		var flash := screen.get("_transition_flash") as ColorRect
		flash.modulate = Color(1, 1, 1, 0.5)
		(screen.get("_ambush_tween") as Tween).custom_step(5.0)
		StopMarkMotion.reduced = false
		var want := 0.5 if reduced else 0.0
		if t[3].size() != 1 or not is_equal_approx(flash.modulate.a, want):
			return _fail(t, "reduced %s: want one engage and flash alpha %f, got %d and %f" % [reduced, want, t[3].size(), flash.modulate.a])
		t[0].free()
	return { "ok": true }


## ANSWERS #89: the banner set in the data file equals the approved set in the fixture, in order.
## Mutation: change one word in data/ui/stage_why_text.json ambush.banner -> red.
static func _t_banner_approved() -> Dictionary:
	var fx: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/StageHazardApprovedCopy.json"))
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui/stage_why_text.json"))
	if not (fx is Dictionary) or not (data is Dictionary):
		return { "ok": false, "error": "fixture or data file does not parse" }
	var live: Variant = ((data as Dictionary).get("ambush", {}) as Dictionary).get("banner", null)
	var want: Variant = (fx as Dictionary).get("ambush_banner", null)
	if not (live is Array) or not (want is Array) or (want as Array).size() != 3 or live != want:
		return { "ok": false, "error": "banner set %s differs from the approved set %s" % [live, want] }
	return { "ok": true }


## Hand-computed: "ambush.0.1".hash() is 166821122, and the next id ends one character higher, so its hash is one higher.
## 166821122 mod 3 = 2, 166821123 mod 3 = 0, 166821124 mod 3 = 1. Each id always gives the same line; all 3 lines are reached.
## Mutation: pick by `key.length()` instead of `key.hash()` -> the three ids give one line -> red.
static func _t_banner_pick() -> Dictionary:
	var lines: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/StageHazardApprovedCopy.json")) as Dictionary)["ambush_banner"]
	var expect := { "ambush.0.1": 2, "ambush.0.2": 0, "ambush.0.3": 1 }
	for id in expect:
		for _round in 2:
			var got := StageWhyText.pick("ambush", "banner", id)
			if got != lines[expect[id]]:
				return { "ok": false, "error": "id %s gave '%s', wanted line %d" % [id, got, expect[id]] }
	return { "ok": true }


# ---- hazard stop text and glyph size (V2-STAGE-010 U5) ----

const _GLYPH_TOKENS := { "glyph_card_share": 0.03, "glyph_card_floor_px": 24.0, "glyph_card_cap_px": 26.0,
	"glyph_why_share": 0.04, "glyph_why_floor_px": 28.0, "glyph_why_cap_px": 40.0 }


## Hand-computed round(share x height), then floor and cap. Card: 540 -> 16.2 floor 24; 720 -> 21.6 floor 24; 864 -> 25.92 -> 26;
## 1080 -> 32.4 -> 26 (cap 26; 32.4 is above it). Mutation: drop the floor clamp in StopGlyphs.size_px -> 540 gives 16 -> red.
## The Echo card has its own size, not from the config: 5 percent, floor 28, cap 46.
static func _t_card_glyph_share() -> Dictionary:
	var want := { 540: 24.0, 720: 24.0, 864: 26.0, 1080: 26.0, 1500: 26.0 }
	var want_echo := { 540: 28.0, 720: 36.0, 864: 43.0, 1080: 46.0, 1500: 46.0 }
	for h in want:
		var m := _mount(RealmShellScene)
		var shell := m[1] as RealmShell
		shell.set_layout({ "profile": &"standard", "logical_size": Vector2(1280, h), "safe_insets": Vector4.ZERO })
		var snap := _party_snap("held_up", "", 3)
		snap["data"]["presentation"] = _GLYPH_TOKENS.duplicate()
		_feed(shell, snap)
		_settle_layout(shell)
		var got := (shell.get_node("%PartyCard") as EchoCardItem).stop_glyph_rect().size
		var echo_got: Vector2 = (_cards(shell)[0] as EchoCardItem).get_node("%StopGlyph").custom_minimum_size
		m[0].free()
		if got != Vector2(want[h], want[h]) or echo_got != Vector2(want_echo[h], want_echo[h]):
			return { "ok": false, "error": "height %d: party glyph %s want %s, Echo glyph %s want %s" % [h, str(got), str(want[h]), str(echo_got), str(want_echo[h])] }
	return { "ok": true }


## The glyph opens the party card's popover and reads its Why section header glyph.
static func _why_glyph(shell: RealmShell) -> Vector2:
	shell.call("_toggle_popover", shell.get_node("%PartyCard"))
	var why := (shell.get_node("%EchoPopover") as EchoPopover).section_content(0) as WhySection
	return (why.get_node("%HeaderGlyph") as Control).custom_minimum_size if why != null else Vector2.ZERO


## Why section glyph: 540 -> 21.6 floor 28; 720 -> 28.8 -> 29; 864 -> 34.56 -> 35; 1080 -> 43.2 cap 40.
## Mutation: swap the why floor and cap keys in StopGlyphs.size_px -> 1080 gives 43 -> red.
static func _t_why_glyph_share() -> Dictionary:
	var want := { 540: 28.0, 720: 29.0, 864: 35.0, 1080: 40.0, 1500: 40.0 }
	for h in want:
		var m := _mount(RealmShellScene)
		var shell := m[1] as RealmShell
		shell.set_layout({ "profile": &"standard", "logical_size": Vector2(1280, h), "safe_insets": Vector4.ZERO })
		var snap := _party_snap("held_up", "", 3)
		snap["data"]["presentation"] = _GLYPH_TOKENS.duplicate()
		_feed(shell, snap)
		var got := _why_glyph(shell)
		m[0].free()
		if got != Vector2(want[h], want[h]):
			return { "ok": false, "error": "height %d: why glyph %s, wanted %s" % [h, str(got), str(want[h])] }
	return { "ok": true }


## Other values than the shipped ones, so a shell that ignores the snapshot config is seen. Hand values, floor and cap applied.
## Card at 720: share 0.04 + cap 40 -> 28.8 -> 29; share 0.04 alone -> default cap 26 (not tested); share 0.05 -> 36 -> default cap 26; share 0.05 + cap 40 -> 36.
## Why at 720: share 0.05 -> 36; share 0.06 -> 43.2 -> 43 -> default cap 40; share 0.06 + cap 50 -> 43.
## Keys missing: at 720 card 21.6 -> floor 24, why 28.8 -> 29; at 1500 card 45 -> cap 26, why 60 -> cap 40.
## Untouched side keeps its fallback (card 24, why 29 at 720).
## Mutations: shell calls size_px({}, ...) -> first case red; fallback cap 26 changed to 99 -> the 1500 case red.
static func _t_glyph_config_read() -> Dictionary:
	var cases: Array = [
		[720, { "glyph_card_share": 0.04, "glyph_card_cap_px": 40.0 }, 29.0, 29.0],
		[720, { "glyph_card_share": 0.05 }, 26.0, 29.0],
		[720, { "glyph_card_share": 0.05, "glyph_card_cap_px": 40.0 }, 36.0, 29.0],
		[720, { "glyph_why_share": 0.05 }, 24.0, 36.0],
		[720, { "glyph_why_share": 0.06 }, 24.0, 40.0],
		[720, { "glyph_why_share": 0.06, "glyph_why_cap_px": 50.0 }, 24.0, 43.0],
		[720, {}, 24.0, 29.0],
		[1500, {}, 26.0, 40.0],
	]
	for c in cases:
		var m := _mount(RealmShellScene)
		var shell := m[1] as RealmShell
		shell.set_layout({ "profile": &"standard", "logical_size": Vector2(1280, c[0]), "safe_insets": Vector4.ZERO })
		var snap := _party_snap("held_up", "", 3)
		snap["data"]["presentation"] = (c[1] as Dictionary).duplicate()
		_feed(shell, snap)
		var card_got: Vector2 = (shell.get_node("%PartyCard") as EchoCardItem).get_node("%StopGlyph").custom_minimum_size
		var why_got: Vector2 = _why_glyph(shell)
		m[0].free()
		if card_got != Vector2(c[2], c[2]) or why_got != Vector2(c[3], c[3]):
			return { "ok": false, "error": "height %d config %s: card glyph %s wanted %s, why glyph %s wanted %s" % [c[0], str(c[1]), str(card_got), str(c[2]), str(why_got), str(c[3])] }
	return { "ok": true }


## The six keys sit in the presentation block with the proposed defaults, and the cap is not below the floor.
static func _t_glyph_tokens_config() -> Dictionary:
	var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var pres: Variant = (((cfg as Dictionary).get("data", {}) as Dictionary).get("stages", {}) as Dictionary).get("presentation", null) \
		if cfg is Dictionary else null
	if not (pres is Dictionary):
		return { "ok": false, "error": "presentation block not found at data.stages.presentation" }
	for key in _GLYPH_TOKENS:
		if not (pres as Dictionary).has(key) or float((pres as Dictionary)[key]) != float(_GLYPH_TOKENS[key]):
			return { "ok": false, "error": "key %s is %s, wanted %s" % [key, str((pres as Dictionary).get(key)), str(_GLYPH_TOKENS[key])] }
	return { "ok": true }


## ANSWERS #89: one hand-written expected text per fixture key. The expected strings are NOT read from the fixture;
## the fixture is read only to prove it still holds the same words. Mutation: change one letter in data/ui/stage_why_text.json.
static func _t_hazard_approved() -> Dictionary:
	var fx: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/StageHazardApprovedCopy.json"))
	if not (fx is Dictionary):
		return { "ok": false, "error": "the approved-copy fixture does not parse" }
	var live := {
		"why_noticed": StageWhyText.text("hazard", "noticed"),
		"why_missed": StageWhyText.text("hazard", "missed"),
		"why_slipped": StageWhyText.text("hazard", "slipped"),
		"why_held": StageWhyText.text("hazard", "held"),
		"why_burned": StageWhyText.text("hazard", "burned"),
		"why_unstable_no_side_cell": StageWhyText.text("hazard", "unstable_held"),
		"stop_title_held_up": StageWhyText.text("stop", "held_up"),
		"known_slowing": StageWhyText.text("known", "slowing"),
		"log_noticed_avoided": StageWhyText.text("log", "noticed_avoided"),
		"log_missed_triggered": StageWhyText.text("log", "missed_triggered"),
		"log_missed_binding": StageWhyText.text("log", "missed_binding"),
		"log_missed_burning": StageWhyText.text("log", "missed_burning"),
	}
	var expected := {
		"why_noticed": "{name} spots bad ground ahead.",
		"why_missed": "Nobody saw it in time.",
		"why_slipped": "The ground has given way.",
		"why_held": "The ground restricts. They can't move.",
		"why_burned": "The ground burns!",
		"why_unstable_no_side_cell": "The ground shifts. It holds.",
		"stop_title_held_up": "They are held up.",
		"known_slowing": "The ground looks wrong. They slow down.",
		"log_noticed_avoided": "{name} spotted bad ground. They went around it.",
		"log_missed_triggered": "Nobody saw it in time. The ground gave way under them.",
		"log_missed_binding": "Nobody saw it in time. Something held on to them.",
		"log_missed_burning": "Nobody saw it in time. The ground burned them.",
	}
	for key in expected:
		if (fx as Dictionary).get(key, null) != expected[key]:
			return { "ok": false, "error": "fixture key %s changed: %s" % [key, str((fx as Dictionary).get(key))] }
		if live[key] != expected[key]:
			return { "ok": false, "error": "wired line %s is '%s', approved '%s'" % [key, live[key], expected[key]] }
	return { "ok": true }


## The text of the one row that holds a hazard line, or "<hidden>". The rows are positional, so the label is not the test.
static func _hazard_row(note: String, named: String) -> String:
	var m := _mount(WhySectionScene)
	var card := m[1] as WhySection
	card.fill({ "cause": "terrain", "purpose_family": "advance", "route_character": "direct", "stop_kind": "held_up",
		"named_echo_name": named, "echo_reason_class": "", "hazard_note": note })
	var all := ["spots bad ground", "Nobody saw", "given way", "restricts", "burns", "shifts"]
	var out := "<hidden>"
	for text in _visible_texts(card):
		for part in all:
			if text.contains(part):
				out = text
	m[0].free()
	return out


## Each note shows its approved line in the hazard row; {name} is the noticing Echo; an unknown note shows no row.
## Mutation: map "held" to the "burned" key in the JSON -> red.
static func _t_why_hazard_row() -> Dictionary:
	var want := { "noticed": "Kofi spots bad ground ahead.", "missed": "Nobody saw it in time.", "slipped": "The ground has given way.",
		"held": "The ground restricts. They can't move.", "burned": "The ground burns!", "": "<hidden>", "_status": "<hidden>", "nope": "<hidden>" }
	for note in want:
		var got := _hazard_row(note, "Kofi")
		if got != want[note]:
			return { "ok": false, "error": "note '%s' shows '%s', wanted '%s'" % [note, got, want[note]] }
	if _hazard_row("noticed", "") != "<hidden>":
		return { "ok": false, "error": "a noticed line with no Echo name must not show a bare {name}" }
	return { "ok": true }


## Core writes "held" for binding and for unstable with no side cell. Only the end cell tells them apart.
static func _t_unstable_hold() -> Dictionary:
	var why := { "hazard_note": "held" }
	var path := [{ "col": 1, "row": 1 }, { "col": 2, "row": 1 }]
	var unstable := [{ "type": "unstable", "col": 2, "row": 1, "triggered": true }]
	var binding := [{ "type": "binding", "col": 2, "row": 1, "triggered": true }]
	var elsewhere := [{ "type": "unstable", "col": 1, "row": 1, "triggered": true }]
	var a := StageWhyText.with_ground_note(why, path, unstable)
	var b := StageWhyText.with_ground_note(why, path, binding)
	var c := StageWhyText.with_ground_note(why, path, elsewhere)
	var d := StageWhyText.with_ground_note({ "hazard_note": "slipped" }, path, unstable)
	var e := StageWhyText.with_ground_note(why, [], unstable)
	if a["hazard_note"] != "unstable_held" or b["hazard_note"] != "held" or c["hazard_note"] != "held" or d["hazard_note"] != "slipped" or e["hazard_note"] != "held":
		return { "ok": false, "error": "notes: %s %s %s %s %s" % [a["hazard_note"], b["hazard_note"], c["hazard_note"], d["hazard_note"], e["hazard_note"]] }
	if why["hazard_note"] != "held":
		return { "ok": false, "error": "the input dictionary was changed" }
	if StageWhyText.compose(a)["rows"].back() != "The ground shifts. It holds.":
		return { "ok": false, "error": "unstable hold row is not the approved line" }
	return { "ok": true }


static func _t_held_up_party() -> Dictionary:
	if not StopGlyphs.KINDS.has("held_up") or StopGlyphs.KINDS.size() != 7 or StopGlyphs.texture("held_up") == null:
		return { "ok": false, "error": "held_up must be the seventh kind with a texture" }
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	_feed(shell, _party_snap("held_up", "", 3))
	_settle_layout(shell)
	var party := shell.get_node("%PartyCard") as EchoCardItem
	var ok: bool = party.has_stop_glyph() and party.get_node("%StopGlyph").texture == StopGlyphs.texture("held_up") \
		and StageWhyText.compose({ "stop_kind": "held_up" })["title"] == "They are held up."
	m[0].free()
	return { "ok": ok, "error": "the party card must carry the held_up arch and the why title must be 'They are held up.'" }


## The pick guard matches text(): a note key never reaches a player. Mutation: remove the begins_with("_") guard in pick -> red.
## The cache is filled by hand, then emptied so the next reader loads the real file.
static func _t_pick_underscore() -> Dictionary:
	StageWhyText._data = { "g": { "_note": "secret", "_list": ["secret"], "ok": ["fine"] } }
	var note := StageWhyText.pick("g", "_note", "k")
	var list := StageWhyText.pick("g", "_list", "k")
	var fine := StageWhyText.pick("g", "ok", "k")
	StageWhyText._data = {}
	return { "ok": note.is_empty() and list.is_empty() and fine == "fine", "error": "pick returned '%s' '%s' '%s'" % [note, list, fine] }


# ---- U5 log row, slowing row, derived rows (D-101, D-102, D-104, D-107). Expected strings are written by hand. ----

const _SLOW_LINE := "The ground looks wrong. They slow down."
const _PREVIEW: Array = [{ "id": "e_a", "name": "Ama" }, { "id": "e_k", "name": "Kofi" }]


## The visible, non-empty row texts of a why card opened on `why` (the close mark is not a row).
static func _rows_of(why: Dictionary) -> Array[String]:
	var m := _mount(WhySectionScene)
	var card := m[1] as WhySection
	card.fill(why)
	var out: Array[String] = []
	for t in _visible_texts(card):
		if not t.is_empty() and t != "\u2715":
			out.append(t)
	m[0].free()
	return out


static func _beat(mode: String, echo_id: String, col := 3, row := 1) -> Dictionary:
	return { "type": "unstable", "col": col, "row": row, "step_index": 1, "mode": mode, "echo_id": echo_id }


## `why` as the shell builds it: the beats and the preview fold in. `log_echo` is the snapshot key `hazard_log_echo_id` (D-109).
static func _with(why: Dictionary, beats: Array, log_echo := "") -> Dictionary:
	var w := why.duplicate()
	w["hazard_log_echo_id"] = log_echo
	return StageWhyText.with_beats(w, beats, _PREVIEW)


static func _expect_rows(got: Array[String], want: Array, label: String) -> Dictionary:
	if got != want:
		return { "ok": false, "error": "%s: rows %s, wanted %s" % [label, str(got), str(want)] }
	return { "ok": true }


## Mutation: map missed_binding to the "missed_burning" text key in compose -> red.
static func _t_log_row_by_token() -> Dictionary:
	var beats := [_beat("noticed", "e_k", 5, 5)]
	# The noticed beat is there for every token. With no log line, the derived noticed row shows instead.
	var derived := ["Kofi spots bad ground ahead."]
	var want := {
		"noticed_avoided": ["Kofi spotted bad ground. They went around it."],
		"missed_binding": ["Nobody saw it in time. Something held on to them."],
		"missed_burning": ["Nobody saw it in time. The ground burned them."],
		"missed_triggered": ["Nobody saw it in time. The ground gave way under them."],
		"": derived, "nope": derived, "_status": derived,
	}
	for token in want:
		var r := _expect_rows(_rows_of(_with({ "hazard_log": token }, beats, "e_k")), want[token], "token '%s'" % token)
		if not r["ok"]:
			return r
	return { "ok": true }


## Mutation: let log_line() fall back to "" -> "{name}" replace with an empty name -> red.
static func _t_log_row_name() -> Dictionary:
	var bad := [
		[[_beat("noticed", "e_k", 5, 5)], "e_unknown"],
		[[_beat("noticed", "e_k", 5, 5)], ""],
		[[], ""],
	]
	for c in bad:
		var beats: Array = c[0]
		var got := _rows_of(_with({ "hazard_log": "noticed_avoided" }, beats, c[1]))
		for t in got:
			if t.contains("went around") or t.contains("{") or t.contains("e_k") or t.contains("noticed_avoided"):
				return { "ok": false, "error": "no avoiding Echo name must give no log row, got '%s' for %s" % [t, str(beats)] }
	return { "ok": true }


## Mutation: test `known_slowing` with str() != "" instead of == true -> red on the false case.
static func _t_known_slowing() -> Dictionary:
	var cases := [[true, [_SLOW_LINE]], [false, []], ["true", []], [null, []]]
	for c in cases:
		var r := _expect_rows(_rows_of({ "known_slowing": c[0] }), c[1], "known_slowing %s" % str(c[0]))
		if not r["ok"]:
			return r
	return { "ok": true }


## Mutation: swap the missed and noticed branches in compose -> red.
static func _t_derived_rows() -> Dictionary:
	var r := _expect_rows(_rows_of(_with({}, [_beat("noticed", "e_k")])), ["Kofi spots bad ground ahead."], "noticed")
	if not r["ok"]:
		return r
	r = _expect_rows(_rows_of(_with({}, [_beat("missed", "")])), ["Nobody saw it in time."], "missed")
	if not r["ok"]:
		return r
	r = _expect_rows(_rows_of(_with({}, [_beat("noticed", "e_a"), _beat("missed", "")])), ["Nobody saw it in time."], "both: missed wins")
	if not r["ok"]:
		return r
	r = _expect_rows(_rows_of(_with({}, [_beat("missed", ""), _beat("noticed", "e_a")])), ["Nobody saw it in time."], "both, other order")
	if not r["ok"]:
		return r
	return _expect_rows(_rows_of(_with({}, [_beat("noticed", "e_unknown")])), [], "noticed with no name shows no row")


## Mutation: drop the `hazard_note` is-empty test in compose -> red.
static func _t_effect_wins() -> Dictionary:
	var beats := [_beat("noticed", "e_k"), _beat("missed", "")]
	return _expect_rows(_rows_of(_with({ "hazard_note": "burned" }, beats)), ["The ground burns!"], "effect note")


## Mutation: remove `log_text.is_empty()` from the derived-row test -> red.
static func _t_log_beats_derived() -> Dictionary:
	var r := _expect_rows(_rows_of(_with({ "hazard_log": "missed_binding" }, [_beat("missed", "")])),
		["Nobody saw it in time. Something held on to them."], "missed beat + binding log")
	if not r["ok"]:
		return r
	r = _expect_rows(_rows_of(_with({ "hazard_log": "noticed_avoided" }, [_beat("noticed", "e_k", 5, 5)], "e_k")),
		["Kofi spotted bad ground. They went around it."], "noticed beat + avoided log")
	if not r["ok"]:
		return r
	# A missed unstable hazard: effect note and log row show together, no derived row, no slowing row.
	for note in [["slipped", "The ground has given way."], ["held", "The ground restricts. They can't move."]]:
		r = _expect_rows(_rows_of(_with({ "hazard_note": note[0], "hazard_log": "missed_triggered", "known_slowing": true }, [_beat("missed", "")])),
			[note[1], "Nobody saw it in time. The ground gave way under them."], "missed unstable, note %s" % note[0])
		if not r["ok"]:
			return r
	return r


## Mutation: remove `not effect_shown` from the slowing test -> red.
static func _t_slowing_vs_effect() -> Dictionary:
	return _expect_rows(_rows_of({ "hazard_note": "held", "known_slowing": true }), ["The ground restricts. They can't move."], "effect + slowing")


## Every slot full at once. The rules give six rows, never seven. Mutation: remove the slowing rule -> seven rows, red.
static func _t_worst_case_rows() -> Dictionary:
	var why := { "cause": "echo", "purpose_family": "advance", "route_character": "direct", "named_echo_name": "Ama", "echo_reason_class": "fear",
		"hazard_note": "burned", "hazard_log": "missed_burning", "known_slowing": true }
	var rows := _rows_of(why)
	var want := ["They are leading the way.", "They keep moving forward.", "No hesitation. They go straight at it.", "The ground burns!",
		"Nobody saw it in time. The ground burned them.", "Ama's nerves are on edge."]
	var r := _expect_rows(rows, want, "worst case")
	if not r["ok"]:
		return r
	var m := _mount(WhySectionScene)
	var count: int = (m[1] as WhySection).get("_rows").size()
	m[0].free()
	return { "ok": count == 7, "error": "the card needs 7 row labels for 6 rows plus the dropped slot, has %d" % count }


## Names are found by id in party_preview. The noticing Echo comes from the last noticed beat; the avoiding Echo comes from the key
## `hazard_log_echo_id`. An id that is not there, or an empty id, gives no name. Mutation: match on an empty echo_id -> red.
static func _t_beats_names() -> Dictionary:
	var a := _with({}, [_beat("noticed", "e_a", 1, 1), _beat("noticed", "e_k", 9, 9)], "e_a")
	if a["noticing_name"] != "Kofi" or a["avoided_name"] != "Ama" or not a["beat_noticed"] or a["beat_missed"]:
		return { "ok": false, "error": "noticing is the last noticed beat (Kofi), avoided is the key (Ama): %s" % str(a) }
	var b := _with({}, [_beat("noticed", "e_a", 1, 1)])
	if b["noticing_name"] != "Ama" or b["avoided_name"] != "":
		return { "ok": false, "error": "no key gives no avoided name: %s" % str(b) }
	var c := StageWhyText.with_beats({ "hazard_log_echo_id": "" }, [_beat("noticed", "", 1, 1)], [{ "name": "Nobody-with-no-id" }])
	if c["noticing_name"] != "" or c["avoided_name"] != "":
		return { "ok": false, "error": "an empty echo_id must not match a preview row without id: %s" % str(c) }
	return { "ok": true }


## D-109: the card names the Echo of `hazard_log_echo_id`, even when a later noticed beat belongs to another Echo.
## Mutation: take the last noticed beat in with_beats for avoided_name -> red.
static func _t_avoided_name_from_key() -> Dictionary:
	var beats := [_beat("noticed", "e_a", 5, 5), _beat("noticed", "e_k", 9, 9)]
	var got := _with({ "hazard_log": "noticed_avoided" }, beats, "e_a")
	if got["avoided_name"] != "Ama" or got["noticing_name"] != "Kofi":
		return { "ok": false, "error": "key names Ama, last noticed beat is Kofi: %s" % str(got) }
	return _expect_rows(_rows_of(got), ["Ama spotted bad ground. They went around it."], "row names the key's Echo")


## D-111/D-112: the unstable-hold line hides the log row only for missed_triggered. noticed_avoided and a binding hold keep it.
## Mutations: no hide -> missed_triggered case red; hide for any token -> noticed_avoided case red.
static func _t_unstable_hold_hides_log() -> Dictionary:
	var path := [{ "col": 1, "row": 1 }, { "col": 2, "row": 1 }]
	var why := { "hazard_note": "held", "hazard_log": "missed_triggered" }
	var beats := [_beat("missed", "")]
	var unstable := StageWhyText.with_beats(StageWhyText.with_ground_note(why, path, [{ "type": "unstable", "col": 2, "row": 1, "triggered": true }]), beats, _PREVIEW)
	var r := _expect_rows(_rows_of(unstable), ["The ground shifts. It holds."], "unstable hold, no log row")
	if not r["ok"]:
		return r
	var passed := { "hazard_note": "held", "hazard_log": "noticed_avoided" }
	var kept := StageWhyText.with_beats(StageWhyText.with_ground_note(passed, path, [{ "type": "unstable", "col": 2, "row": 1, "triggered": true }]), [], _PREVIEW)
	kept["hazard_log_echo_id"] = "e_a"
	kept = StageWhyText.with_beats(kept, [], _PREVIEW)
	r = _expect_rows(_rows_of(kept), ["The ground shifts. It holds.", "Ama spotted bad ground. They went around it."], "passed hazard keeps the log row")
	if not r["ok"]:
		return r
	var binding := StageWhyText.with_beats(StageWhyText.with_ground_note(why, path, [{ "type": "binding", "col": 2, "row": 1, "triggered": true }]), beats, _PREVIEW)
	return _expect_rows(_rows_of(binding), ["The ground restricts. They can't move.", "Nobody saw it in time. The ground gave way under them."], "other hold keeps the log row")


## Each wired row equals the approved fixture line, with {name} filled. The fixture is read for the words only.
static func _t_rows_equal_fixture() -> Dictionary:
	var fx: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/StageHazardApprovedCopy.json"))
	if not (fx is Dictionary):
		return { "ok": false, "error": "fixture does not parse" }
	var f: Dictionary = fx
	var cases := [
		[_with({ "hazard_log": "noticed_avoided" }, [_beat("noticed", "e_k", 5, 5)], "e_k"), str(f["log_noticed_avoided"]).replace("{name}", "Kofi")],
		[_with({ "hazard_log": "missed_triggered" }, []), str(f["log_missed_triggered"])],
		[_with({ "hazard_log": "missed_binding" }, []), str(f["log_missed_binding"])],
		[_with({ "hazard_log": "missed_burning" }, []), str(f["log_missed_burning"])],
		[{ "known_slowing": true }, str(f["known_slowing"])],
		[_with({}, [_beat("noticed", "e_k")]), str(f["why_noticed"]).replace("{name}", "Kofi")],
		[_with({}, [_beat("missed", "")]), str(f["why_missed"])],
	]
	for c in cases:
		var r := _expect_rows(_rows_of(c[0]), [c[1]], "fixture")
		if not r["ok"]:
			return r
	return { "ok": true }


## A false flag is not a journey entry. Mutation: use str(v) != "" in has_entry -> red.
static func _t_has_entry() -> Dictionary:
	var ok := not StageWhyText.has_entry({ "cause": "", "known_slowing": false, "hazard_log": "", "beat_missed": true, "noticing_name": "Ama", "hazard_log_echo_id": "e_k" }) \
		and StageWhyText.has_entry({ "known_slowing": true }) and StageWhyText.has_entry({ "hazard_log": "missed_binding" })
	return { "ok": ok, "error": "has_entry must ignore false flags and the derived beat keys" }


## Logical sizes the three supported windows give: 960x540 compact, 1280x720 standard, 1920x1080 wide (scaled to 1536x864).
const _LOGICAL: Array[Vector2i] = [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1536, 864)]
## Expected [primary height, quiet height, Advance width, Return width, party card height] for each size above. At 540 the share (38.9)
## is below the 48 floor; the card content (40 + 2 x 4) is 48 too since the card margins match the mockup's 76 card (D-96).
const _PATH_SIZES: Array = [[56.0, 48.0, 160.0, 140.0, 48.0], [56.0, 48.0, 170.0, 150.0, 52.0], [56.0, 56.0, 204.0, 180.0, 62.0]]


## Return (quiet, left) then the slot, then Advance (right). Sizes follow the share, floor and cap at each size; every target is 48 or more.
static func _t_path_bar() -> Dictionary:
	for i in range(_LOGICAL.size()):
		var m := _mount(StageScene, _LOGICAL[i])
		var screen := m[1] as Control
		screen.call("set_layout", { "profile": &"standard", "logical_size": Vector2(_LOGICAL[i]), "safe_insets": Vector4.ZERO })
		SanctumLayoutTests._force_control_layout(screen)
		var bar := screen.get_node("%ActionBar") as Control
		var ret := screen.get_node("%ReturnButton") as Button
		var adv := screen.get_node("%AdvanceButton") as Button
		var slot := screen.get_node("%BarSlot") as Control
		var want: Array = _PATH_SIZES[i]
		var where := str(_LOGICAL[i])
		var error := ""
		if not (ret.get_index() < slot.get_index() and slot.get_index() < adv.get_index()):
			error = "%s: bar order must be Return, slot, Advance" % where
		elif ret.theme_type_variation != &"ButtonQuietOutline":
			error = "%s: Return must be the quiet outline button" % where
		elif adv.custom_minimum_size != Vector2(want[2], want[0]) or ret.custom_minimum_size != Vector2(want[3], want[1]):
			error = "%s: Advance %s Return %s, want %s and %s" % [where, str(adv.custom_minimum_size), str(ret.custom_minimum_size), str(Vector2(want[2], want[0])), str(Vector2(want[3], want[1]))]
		elif ret.custom_minimum_size.y < 48.0 or adv.custom_minimum_size.y < 56.0:
			error = "%s: touch targets below 48 and 56" % where
		elif ret.get_global_rect().position.x > adv.get_global_rect().position.x - 8.0 - ret.get_global_rect().size.x:
			error = "%s: Return must sit left of Advance with 8 or more between" % where
		elif absf(adv.get_global_rect().end.x - bar.get_global_rect().end.x) > 0.5 or absf(ret.get_global_rect().position.x - bar.get_global_rect().position.x) > 0.5:
			error = "%s: Return must touch the left edge and Advance the right edge of the bar" % where
		m[0].free()
		if error != "":
			return { "ok": false, "error": error }
	return { "ok": true }


## The party card is as high as its share says and as wide as its content. The glyph slot keeps the width when the mark shows.
static func _t_party_card_fitted() -> Dictionary:
	for i in range(_LOGICAL.size()):
		var m := _mount(RealmShellScene, _LOGICAL[i])
		var shell := m[1] as RealmShell
		shell.set_layout({ "profile": &"standard", "logical_size": Vector2(_LOGICAL[i]), "safe_insets": Vector4.ZERO })
		var card := shell.get_node("%PartyCard") as EchoCardItem
		var widths: Array[float] = []
		for kind in ["", "capacity_spent"]:
			_feed(shell, _party_snap(kind, "", 3))
			_settle_layout(shell)
			widths.append(card.get_global_rect().size.x)
		var want_h: float = (_PATH_SIZES[i] as Array)[4]
		var label := card.get_node("%PartyLabel") as Label
		var error := ""
		if absf(card.get_global_rect().size.y - want_h) > 0.5:
			error = "%s: party card height %f, want %f" % [str(_LOGICAL[i]), card.get_global_rect().size.y, want_h]
		elif widths[0] != widths[1] or widths[0] > 200.0 or widths[0] < 48.0:
			error = "%s: party card width %s must be fitted (under 200) and the same with and without the mark" % [str(_LOGICAL[i]), str(widths)]
		elif not label.visible or label.get_global_rect().size.x < 20.0:
			error = "%s: the party label must not be clipped away" % str(_LOGICAL[i])
		elif card.get_global_rect().size.y < 48.0:
			error = "%s: party card below the 48 touch target" % str(_LOGICAL[i])
		m[0].free()
		if error != "":
			return { "ok": false, "error": error }
	return { "ok": true }


## Expected [vignette width, vignette height, outline px] at each size above (share 0.778 and 0.264 of height, floors 480 and 150, caps 840 and 285; outline 0.0028 of height, floor 2, cap 4).
const _HUD_SIZES: Array = [[480.0, 150.0, 2], [560.0, 190.0, 2], [672.0, 228.0, 2]]


## The top-left card has an empty panel, cream outlined text and a soft vignette sized by share; the vignette ignores the pointer.
static func _t_hud_bare() -> Dictionary:
	var theme := load("res://assets/theme/LivingTreeSystem.tres") as Theme
	for i in range(_LOGICAL.size()):
		var m := _mount(StageScene, _LOGICAL[i])
		var screen := m[1] as Control
		screen.call("set_layout", { "profile": &"standard", "logical_size": Vector2(_LOGICAL[i]), "safe_insets": Vector4.ZERO })
		screen.call("set_snapshot", _snap("", ""))
		SanctumLayoutTests._force_control_layout(screen)
		var strip := screen.get_node("HudStrip") as PanelContainer
		var vig := screen.get_node("%HudVignette") as Control
		var turn := screen.get_node("%TurnLabel") as Label
		var want: Array = _HUD_SIZES[i]
		var where := str(_LOGICAL[i])
		var error := ""
		if not (theme.get_stylebox("panel", strip.theme_type_variation) is StyleBoxEmpty):
			error = "%s: the top-left card must have no panel background" % where
		elif theme.get_color("font_color", turn.theme_type_variation).get_luminance() < 0.85 or theme.get_color("font_outline_color", turn.theme_type_variation).get_luminance() > 0.2:
			error = "%s: the text must be cream with a dark outline" % where
		elif turn.get_theme_constant("outline_size") != int(want[2]):
			error = "%s: outline %d px, want %d" % [where, turn.get_theme_constant("outline_size"), int(want[2])]
		elif not vig.visible or vig.mouse_filter != Control.MOUSE_FILTER_IGNORE or vig.get_index() > strip.get_index():
			error = "%s: the vignette must show, ignore the pointer and sit behind the card" % where
		elif vig.get_global_rect().position != Vector2.ZERO or vig.size != Vector2(want[0], want[1]):
			error = "%s: vignette %s at %s, want %s at the corner" % [where, str(vig.size), str(vig.get_global_rect().position), str(Vector2(want[0], want[1]))]
		m[0].free()
		if error != "":
			return { "ok": false, "error": error }
	return { "ok": true }


## Mockup v4 (D-96): a bond stop (travel_why cause "party") shows its glyph on the party card only while data.bond_interrupt waits.
## After the answer data.stop still names the Echo, also after a reload, but no card shows a glyph. A non-bond named stop keeps its glyph.
static func _t_answered_bond_no_glyph() -> Dictionary:
	var m := _mount(RealmShellScene)
	var shell := m[1] as RealmShell
	var party := shell.get_node("%PartyCard") as EchoCardItem
	var snap := _party_snap("held_up", "Echo 1", 3)
	snap["data"]["travel_why"]["cause"] = "party"
	snap["data"]["bond_interrupt"] = { "echo_id": "e1", "name": "Echo 1", "cause": "damage", "candidates": [] }
	_feed(shell, snap)
	var holders := _cards(shell).filter(func(c: Node) -> bool: return (c as EchoCardItem).has_stop_glyph())
	if not party.has_stop_glyph() or not holders.is_empty() or not party.is_stop_waiting():
		return _fail(m, "a waiting bond stop puts the glyph and the ring on the party card only")
	snap["data"].erase("bond_interrupt")
	_feed(shell, snap)
	holders = _cards(shell).filter(func(c: Node) -> bool: return (c as EchoCardItem).has_stop_glyph())
	if party.has_stop_glyph() or not holders.is_empty() or shell.get("_stop_holder") != null:
		return _fail(m, "an answered bond stop shows no glyph on any card")
	var plain := _party_snap("held_up", "Echo 1", 3)
	_feed(shell, plain)
	holders = _cards(shell).filter(func(c: Node) -> bool: return (c as EchoCardItem).has_stop_glyph())
	if holders.size() != 1 or (holders[0] as EchoCardItem).display_name() != "Echo 1":
		return _fail(m, "a named stop that is not a bond stop keeps its glyph on the named card")
	m[0].free()
	return { "ok": true }


## The party card's slot holds the glyph and its waiting ring: the ring never covers the label and stays inside the card (mockup v4).
static func _t_party_ring_clear() -> Dictionary:
	for h in [540, 720, 1080]:
		var m := _mount(RealmShellScene, Vector2i(int(h * 16.0 / 9.0), h))
		var shell := m[1] as RealmShell
		shell.set_layout({ "profile": &"standard", "logical_size": Vector2(h * 16.0 / 9.0, h), "safe_insets": Vector4.ZERO })
		var snap := _party_snap("held_up", "", 3)
		snap["data"]["bond_interrupt"] = { "echo_id": "e1", "name": "Echo 1", "cause": "damage", "candidates": [] }
		_feed(shell, snap)
		_settle_layout(shell)
		var party := shell.get_node("%PartyCard") as EchoCardItem
		var ring := (party.get_node("%WaitRing") as Control).get_global_rect()
		var label := (party.get_node("%PartyLabel") as Control).get_global_rect()
		var label_ink := Rect2(label.position, Vector2((party.get_node("%PartyLabel") as Label).get_minimum_size().x, label.size.y))
		if not party.is_stop_waiting() or ring.position.x < label_ink.end.x or not party.get_global_rect().encloses(ring):
			return _fail(m, "%d: ring %s must sit right of the label text %s and inside the card %s" % [h, str(ring), str(label_ink), str(party.get_global_rect())])
		m[0].free()
	return { "ok": true }


## Mockup v4 bond-kit.js: a 40 x 16 ground ellipse, 20 below the centre of a 50 token, black at 38 percent. Same ratios on the board token.
static func _t_token_shadow() -> Dictionary:
	var layer: GDScript = load("res://ui/screens/venture/PartyTokenLayer.gd")
	var r: Rect2 = layer.call("shadow_rect")
	var d: float = layer.get("TOKEN_RADIUS") * 2.0
	var ok := r.size.is_equal_approx(Vector2(0.8 * d, 0.32 * d)) and r.get_center().is_equal_approx(Vector2(0.0, 0.4 * d)) \
		and is_equal_approx((layer.get("SHADOW_COLOR") as Color).a, 0.38)
	return { "ok": ok, "error": "shadow %s for a token of %s" % [str(r), str(d)] }
