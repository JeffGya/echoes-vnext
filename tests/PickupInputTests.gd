# res://tests/PickupInputTests.gd
# V2-ITEM-001b U7: input on the pickup event. A tap or a key chooses a find or a pack tile, the details card opens, the camera keeps
# the finds apart, the allowance tokens show their line. Real snapshots through the real builder (PickupRealBoard); real mouse events
# pushed through the viewport. The pure rules are tested without a node.

class_name PickupInputTests
extends RefCounted

const PickupRealBoard := preload("res://tests/fixtures/PickupRealBoard.gd")
const ItemUiText := preload("res://ui/components/ItemUiText.gd")
const ItemMovePlan := preload("res://ui/components/ItemMovePlan.gd")
const InventoryPanelsScene := preload("res://ui/components/InventoryPanels.tscn")
const _SUITE := "pickup_ui"
const _NEW_FILES: Array = [
	"res://ui/screens/combat/PickupHitRules.gd", "res://ui/screens/combat/PickupDetailsCard.gd",
	"res://ui/components/ItemDetailsBlock.gd", "res://ui/screens/combat/PickupDetailsPlan.gd", "res://ui/screens/combat/PickupPackStrip.gd", "res://ui/screens/combat/PickupEventStage.gd",
	"res://ui/screens/combat/PickupSwapBar.gd", "res://ui/screens/combat/PickupFocusPlan.gd", "res://ui/screens/combat/PickupChoiceBar.gd",
	"res://ui/screens/combat/PickupLeaveRules.gd",
]
const _BANNED_WORDS: Array = ["dispatch", "FlowContext", "Node.new", "StyleBoxFlat.new", "add_child", "Color(", ".new("]

static var _cache := {}


static func register(runner: CoreTestRunner) -> void:
	var t := func(name: String, fn: String) -> void:
		runner.register_test("%s/input_%s" % [_SUITE, name], Callable(PickupInputTests, fn))
	t.call("select_rule_allows_idle_ground_finds_and_pack_only", "_t_can_select")
	t.call("hit_test_takes_the_later_find_and_the_edge", "_t_hit")
	t.call("min_zoom_keeps_a_48_target_and_an_8_gap", "_t_min_zoom")
	t.call("plan_takes_the_first_side_without_coverage_in_the_order_of_the_item", "_t_plan_order")
	t.call("plan_find_near_the_right_edge_picks_left_and_near_the_left_edge_picks_right", "_t_plan_edges")
	t.call("plan_with_a_token_on_each_side_picks_the_least_covered_side", "_t_plan_least")
	t.call("plan_never_covers_its_anchor_and_stays_in_the_usable_rect", "_t_plan_anchor")
	t.call("plan_fully_blocked_picks_least_coverage_and_a_bark_weighs_half", "_t_plan_blocked")
	t.call("plan_pack_tile_uses_left_only_as_first_and_right_only_as_last", "_t_plan_pack_ends")
	t.call("plan_keeps_its_side_until_a_free_side_exists_or_it_no_longer_fits", "_t_plan_sticky")
	t.call("card_arrow_points_out_of_all_four_sides", "_t_arrow_sides")
	t.call("first_pack_slot_of_the_select_pack_fixture_picks_left_with_no_coverage", "_t_plan_first_slot")
	t.call("every_pack_slot_card_sits_close_to_its_tile_and_covers_no_slot", "_t_plan_pack_slots")
	t.call("pack_card_obstacles_leave_out_actors_finds_and_the_strip", "_t_pack_obstacles")
	t.call("find_card_still_avoids_the_actors_and_picks_its_least_covered_side", "_t_find_avoids")
	t.call("planner_uses_the_obstacles_of_the_real_snapshot_and_layers", "_t_plan_real_obstacles")
	t.call("hit_target_covers_the_drawn_find_at_zoom_2", "_t_hit_zoom")
	t.call("forward_tab_from_the_last_target_wraps_to_the_first_find", "_t_tab_wrap")
	t.call("a_hidden_board_or_a_resolve_card_closes_the_card_and_keeps_esc", "_t_hidden")
	t.call("a_real_click_on_a_pack_tile_selects_and_leaves_no_focus_ring", "_t_click_tile")
	t.call("a_real_esc_closes_the_card", "_t_real_esc")
	t.call("an_empty_slot_sends_nothing_unless_a_card_is_open", "_t_empty_slot")
	t.call("the_card_reads_x1_of_n_for_a_stack_find_and_a_stack_in_the_pack", "_t_stack_line")
	t.call("pack_card_may_cover_the_bark_and_a_find_card_may_not", "_t_bark_obstacle")
	t.call("usable_rect_keeps_the_16_unit_safe_zone", "_t_usable")
	t.call("a_joypad_dpad_right_or_down_enters_the_first_find_like_tab", "_t_pad")
	t.call("the_card_returns_the_focus_to_what_opened_the_current_card", "_t_opener")
	t.call("a_changed_finds_list_moves_or_drops_the_keyboard_focus", "_t_focus_list")
	t.call("keys_stay_with_a_control_outside_the_pickup_event", "_t_foreign_focus")
	t.call("the_camera_fit_wins_over_the_floor_when_the_box_does_not_fit", "_t_fit_wins")
	t.call("camera_frame_probe_spacing_1", "_t_frame_probe")
	t.call("selection_reads_the_find_and_the_pack_row", "_t_selection")
	t.call("hit_a_real_mouse_event_reaches_the_board_tap_and_no_world_button", "_t_real_mouse")
	t.call("tap_on_a_find_selects_and_a_second_tap_closes", "_t_tap_toggle")
	t.call("nothing_opens_in_the_intro", "_t_intro_inert")
	t.call("tap_on_open_board_closes_the_card_and_never_releases_the_camera", "_t_tap_empty")
	t.call("card_shows_the_shared_block_above_the_bark", "_t_card")
	t.call("card_closes_when_its_item_leaves_the_screen", "_t_card_offscreen")
	t.call("close_button_is_outline_48_high_and_esc_closes", "_t_close")
	t.call("pack_tile_chooses_in_idle_only", "_t_pack_choose")
	t.call("selected_find_and_focused_find_share_the_cream_ring", "_t_rings")
	t.call("pack_tile_ring_and_focus_use_the_cream_look", "_t_pack_ring")
	t.call("keyboard_focus_enters_after_a_key_and_tab_walks_the_order", "_t_tab")
	t.call("accept_on_a_focused_find_chooses_it_and_close_returns_the_focus", "_t_accept")
	t.call("allowance_tokens_open_the_cause_tooltip", "_t_tokens")
	t.call("swap_button_is_a_gold_item_action_button_in_the_close_row", "_t_swap_row")
	t.call("swap_button_shows_when_enabled_and_is_absent_for_a_frozen_chooser", "_t_swap_states")
	t.call("blocked_swap_shows_the_core_reason_in_the_tooltip_only", "_t_swap_blocked")
	t.call("swap_press_relays_the_snapshot_action_only_when_enabled", "_t_swap_press")
	t.call("swap_tooltip_signals_reach_the_one_cause_tooltip_above_the_card", "_t_swap_tooltip")
	t.call("cursor_is_a_pointing_hand_over_a_selectable_find_in_idle_only", "_t_cursor")
	t.call("camera_floor_follows_the_finds_and_leave_restores_it", "_t_floor")
	t.call("card_arrow_is_the_only_new_variation_and_reuses_theme_colours", "_t_theme")
	t.call("strip_box_separation_is_8", "_t_separation")
	t.call("swap_pick_rings_the_origin_and_the_partners_and_dims_the_rest_from_config", "_t_pick_look")
	t.call("swap_pick_names_every_item_for_a_screen_reader", "_t_pick_names")
	t.call("swap_pick_tap_sends_pick_for_a_partner_on_either_side_and_never_selects", "_t_pick_tap")
	t.call("swap_pick_tap_on_a_twin_shows_the_line_for_the_hold_time_and_sends_nothing", "_t_pick_twin")
	t.call("swap_pick_prompt_shows_top_centre_and_goes_with_the_pick", "_t_pick_prompt")
	t.call("swap_pick_back_button_shows_with_the_back_slot_and_esc_presses_it_after_a_tooltip", "_t_pick_back")
	t.call("swap_pick_keys_walk_origin_partners_twins_and_enter_acts_like_a_tap", "_t_pick_keys")
	t.call("swap_pick_focus_order_is_origin_then_partners_then_twins_as_a_ring", "_t_focus_plan")
	t.call("leaving_the_swap_pick_restores_the_idle_picture_and_the_keyboard_focus", "_t_pick_leave")
	t.call("swap_bar_shows_the_prompt_then_a_line_for_its_hold_then_the_prompt", "_t_bar")
	t.call("swap_preview_draws_two_ghosts_and_dims_the_rest_from_config", "_t_preview_look")
	t.call("swap_preview_ghosts_leave_with_the_preview", "_t_preview_leave")
	t.call("swap_preview_confirm_bar_is_two_shared_buttons_that_relay_the_snapshot_actions", "_t_preview_bar")
	t.call("swap_confirm_bar_is_the_shared_choice_bar_and_shows_a_line_only_when_set", "_t_choice_bar")
	t.call("swap_preview_confirm_bar_stands_right_of_the_strip_clear_of_the_echo_bar", "_t_preview_place")
	t.call("controls_fade_by_the_planner_frame_and_skip_sends_the_snapshot_action", "_t_controls_look")
	t.call("controls_continue_ignores_presses_for_the_arm_length_after_the_flip_to_idle", "_t_controls_arm")
	t.call("intro_end_sends_the_snapshot_skip_once_and_a_repeat_intro_does_not_send_again", "_t_end_sends_once")
	t.call("intro_end_sends_nothing_after_a_skip_press_or_a_phase_change_or_without_the_action", "_t_end_sends_nothing")
	t.call("intro_end_sends_nothing_on_a_reload_or_without_a_plan", "_t_end_no_clock")
	t.call("intro_end_send_is_armed_again_by_a_new_event_identity", "_t_end_rearms")
	t.call("controls_stand_on_the_strip_line_clear_of_the_strip_and_the_echo_bar_and_block_the_card", "_t_controls_place")
	t.call("controls_are_hidden_in_the_swap_pick_and_preview", "_t_controls_swap")
	t.call("swap_preview_taps_on_items_and_open_board_do_nothing", "_t_preview_taps")
	t.call("swap_trade_plan_is_a_pure_function_of_the_preview_the_confirm_and_the_config", "_t_trade_plan")
	t.call("swap_of_a_later_pack_slot_puts_the_incoming_item_in_that_slot", "_t_swap_mid_slot")
	t.call("reduced_trade_has_no_lit_ring", "_t_reduced_trade_no_lit")
	t.call("swap_trade_frame_crosses_two_arcs_lands_lights_the_slot_and_fades_in_reduced_motion", "_t_trade_frame")
	t.call("swap_token_pulses_once_when_the_swap_becomes_offered_and_never_on_a_reload", "_t_pulse_rule")
	t.call("swap_given_up_item_is_one_lost_look_mark_never_twice", "_t_lost_rows")
	t.call("swap_trade_plays_on_the_board_ignores_input_lands_and_ends_at_rest", "_t_trade_scene")
	t.call("swap_trade_cut_short_by_a_snapshot_continue_or_the_end_leaves_nothing_behind", "_t_trade_cleanup")
	t.call("swap_trade_in_reduced_motion_is_a_plain_fade_and_the_line_still_shows", "_t_trade_reduced")
	t.call("swap_first_snapshot_after_a_reload_draws_the_end_state_at_once", "_t_trade_reload")
	t.call("swap_token_pulse_runs_once_from_config_and_stops_in_reduced_motion", "_t_pulse_scene")
	t.call("leave_rule_asks_once_in_idle_when_the_directive_asks_and_the_swap_is_on_offer", "_t_leave_rule")
	t.call("leave_continue_without_the_rule_sends_the_snapshot_continue_at_once", "_t_leave_no_prompt")
	t.call("leave_continue_with_the_rule_shows_the_prompt_sends_nothing_hides_continue_and_closes_the_card", "_t_leave_opens")
	t.call("leave_stay_sends_nothing_and_the_next_continue_goes_straight_through", "_t_leave_stay")
	t.call("leave_sends_exactly_the_snapshot_continue", "_t_leave_leave")
	t.call("leave_a_tap_on_the_board_the_strip_or_a_find_counts_as_stay_and_sends_nothing", "_t_leave_taps")
	t.call("leave_a_click_as_the_engine_sends_it_with_its_touch_twin_answers_stay_on_the_release_and_reaches_nothing_behind", "_t_leave_pair")
	t.call("leave_a_drag_or_a_pinch_on_the_shield_is_not_stay_and_a_small_wobble_is", "_t_leave_drag")
	t.call("leave_stay_clears_the_selection_made_before_continue_with_one_close_action", "_t_leave_stay_clears")
	t.call("leave_prompt_hides_a_open_tooltip", "_t_leave_tooltip")
	t.call("cursor_is_an_arrow_over_finds_while_the_prompt_shows_or_the_event_closes", "_t_cursor_locked")
	t.call("controls_guard_arms_at_the_flip_from_the_intro_to_idle", "_t_controls_arm_flip")
	t.call("leave_prompt_is_a_second_shared_bar_with_stay_last_standing_where_the_confirm_bar_stands", "_t_leave_bar")
	t.call("leave_prompt_follows_the_snapshot_a_new_event_and_clear", "_t_leave_lifecycle")
	t.call("close_continue_closes_first_then_sends_the_snapshot_continue_exactly_once", "_t_close_continue")
	t.call("close_leave_in_the_prompt_closes_first_and_stay_does_not", "_t_close_leave")
	t.call("close_ignores_every_press_and_key_until_it_ends", "_t_close_inert")
	t.call("close_in_reduced_motion_is_a_cut_that_sends_at_once_and_hides_the_stage_content", "_t_close_reduced")
	t.call("close_draws_the_walk_back_the_fade_of_the_finds_and_the_bark_and_ends_bare", "_t_close_board")
	t.call("close_cut_short_by_a_snapshot_a_new_event_or_clear_sends_nothing_and_leaves_nothing", "_t_close_cancel")
	t.call("close_ends_with_the_stage_content_hidden_and_a_new_event_shows_it_and_closes_again", "_t_close_rearm")
	t.call("source_scan", "_t_scan")
	runner.register_test("inventory_ui/item_tile_setup_without_the_new_ring_option_is_unchanged", Callable(PickupInputTests, "_t_tile_no_ring"))
	runner.register_test("inventory_ui/details_block_is_one_component_for_the_panels_and_the_pickup_card", Callable(PickupInputTests, "_t_one_block"))


# ── Helpers ─────────────────────────────────────────────────────────────────

static func _snap(kind: String, phase: String = "idle", variant: String = "none") -> Dictionary:
	var key := "%s/%s/%s" % [kind, phase, variant]
	if not _cache.has(key):
		_cache[key] = PickupRealBoard.snapshot(kind, phase, variant, "")
	return (_cache[key] as Dictionary).duplicate(true)


## { fx, combat, layer, strip, stage, snap, sent } or { error }. The camera is framed at once; `sent` collects the actions the board emits.
static func _open(kind: String = "many", phase: String = "idle", variant: String = "none") -> Dictionary:
	var snap := _snap(kind, phase, variant)
	if snap.is_empty():
		return { "error": "the fixture fight did not reach the event" }
	var fx := PickupUiHostTests._mount(snap)
	if fx.is_empty():
		return { "error": "mount failed" }
	var combat := fx["combat"] as CombatBoardScreen
	combat.frame_pickup_camera(false)
	var sent: Array = []
	combat.action_requested.connect(func(a: Dictionary) -> void: sent.append(a))
	return { "fx": fx, "combat": combat, "layer": combat.get_node("%PickupFindsLayer") as PickupFindsLayer,
		"stage": combat.get_node("%PickupEventStage") as PickupEventStage, "snap": snap, "sent": sent,
		"vp": fx["viewport"] as SubViewport }


static func _stripof(o: Dictionary) -> PickupPackStrip:
	return (o["stage"] as PickupEventStage).pack_strip()


static func _done(o: Dictionary, errors: Array) -> Dictionary:
	if o.has("fx"):
		PickupUiHostTests._free(o["fx"])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _fail(o: Dictionary) -> Dictionary:
	return { "ok": false, "error": str(o["error"]) }


## The same snapshot with `data.selected` set the way the builder writes it.
static func _select(o: Dictionary, side: String, id: String) -> void:
	var snap: Dictionary = (o["snap"] as Dictionary).duplicate(true)
	(snap["data"] as Dictionary)["selected"] = { "id": id, "side": side } if not id.is_empty() else {}
	o["snap"] = snap
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(snap)


static func _first_find_id(o: Dictionary) -> String:
	return (o["layer"] as PickupFindsLayer).find_id_at(0)


static func _click(o: Dictionary, point: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = point
		ev.global_position = point
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev.pressed = pressed
		(o["vp"] as SubViewport).push_input(ev, true)


## One click as the engine sends it with `emulate_touch_from_mouse`: the mouse event and its touch twin, for the press (`pressed` true) or the release.
static func _click_pair(o: Dictionary, point: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = point
	mouse.global_position = point
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	mouse.pressed = pressed
	(o["vp"] as SubViewport).push_input(mouse, true)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = point
	touch.pressed = pressed
	(o["vp"] as SubViewport).push_input(touch, true)


static func _key(o: Dictionary, code: Key, shift: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.shift_pressed = shift
	ev.pressed = true
	(o["vp"] as SubViewport).push_input(ev, false)


## A key press and its release: a Button acts on the release.
static func _tap_key(o: Dictionary, code: Key) -> void:
	_key(o, code)
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = false
	(o["vp"] as SubViewport).push_input(ev, false)


static func _selects(sent: Array) -> Array:
	return sent.filter(func(a: Dictionary) -> bool: return str(a.get("type", "")) == "pickup.select")


# ── Pure rules ──────────────────────────────────────────────────────────────

static func _t_can_select() -> Dictionary:
	var errors: Array = []
	for status in ["left", "tried", "lost"]:
		if not PickupHitRules.can_select("idle", "find", status):
			errors.append("a %s find must be selectable in idle" % status)
	if PickupHitRules.can_select("idle", "find", "taken"):
		errors.append("a taken find has no mark and is not selectable")
	for phase in ["intro", "swap_pick", "swap_preview", ""]:
		if PickupHitRules.can_select(phase, "find", "left") or PickupHitRules.can_select(phase, "pack", ""):
			errors.append("nothing is selectable in phase '%s'" % phase)
	if not PickupHitRules.can_select("idle", "pack", ""):
		errors.append("a pack tile is selectable in idle")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_hit() -> Dictionary:
	var errors: Array = []
	var centers: Array = [Vector2(100, 100), Vector2(120, 100)]
	if PickupHitRules.hit(Vector2(110, 100), centers) != 1:
		errors.append("a pile gives the tap to the later (drawn on top) find")
	if PickupHitRules.hit(Vector2(100, 100) + Vector2(24, 0), [Vector2(100, 100)]) != 0:
		errors.append("the edge of the 48 target hits")
	if PickupHitRules.hit(Vector2(100, 100) + Vector2(24.5, 0), [Vector2(100, 100)]) != -1:
		errors.append("a point outside the target hits")
	if PickupHitRules.hit(Vector2.ZERO, []) != -1:
		errors.append("no centres gives -1")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_min_zoom() -> Dictionary:
	var errors: Array = []
	# Two finds 2 tiles apart on the nearest diagonal of a 128 x 64 board: (64, 96) tile steps x 1 = 115.4 px.
	var near := Vector2(64.0, 96.0).length()
	var z := PickupHitRules.min_zoom([Vector2.ZERO, Vector2(64, 96), Vector2(500, 500)])
	if absf(z - 56.0 / near) > 0.0001 or z < 0.48 or z > 0.49:
		errors.append("floor %f, wanted 56 / %f (about 0.485)" % [z, near])
	if near * z < PickupHitRules.TARGET + PickupHitRules.GAP - 0.001:
		errors.append("at the floor two finds are closer than 48 + 8")
	if PickupHitRules.min_zoom([Vector2.ZERO]) != 0.0 or PickupHitRules.min_zoom([]) != 0.0:
		errors.append("fewer than two finds need no floor")
	if PickupHitRules.min_zoom([Vector2.ZERO, Vector2.ZERO]) != 0.0:
		errors.append("two finds on one point give no floor (a divide by zero)")
	var pile := PickupHitRules.min_zoom([Vector2.ZERO, Vector2.ZERO, Vector2(100, 0)])
	if absf(pile - 0.56) > 0.0001:
		errors.append("a pile plus a third find: %f, wanted 56 / 100 (the pile is one target)" % pile)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_selection() -> Dictionary:
	var data := { "selected": { "id": "f1", "side": "find" }, "finds": [{ "find_id": "f0", "status": "left" }, { "find_id": "f1", "status": "tried" }],
		"pack": { "slots": [{ "id": "p1", "name": "x" }] } }
	var errors: Array = []
	var a := PickupHitRules.selection(data)
	if str(a.get("id", "")) != "f1" or str(a.get("status", "")) != "tried" or str(a.get("side", "")) != "find":
		errors.append("find selection %s" % [a])
	data["selected"] = { "id": "p1", "side": "pack" }
	var b := PickupHitRules.selection(data)
	if str(b.get("id", "")) != "p1" or str((b["row"] as Dictionary).get("name", "")) != "x":
		errors.append("pack selection %s" % [b])
	data["selected"] = { "id": "gone", "side": "pack" }
	if not PickupHitRules.selection(data).is_empty() or not PickupHitRules.selection({}).is_empty():
		errors.append("an id with no row, or no selection, gives {}")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


# ── Card placement (PickupDetailsPlan) ──────────────────────────────────────

const _SCREEN := Rect2(8, 8, 1264, 600)
const _CARD := Vector2(320, 200)


## `at` is "first", "last" or "middle" for a pack tile; a find is both first and last. `prev` is the side the card had.
static func _plan(anchor: Rect2, obstacles: Array = [], kind: String = "find", at: String = "middle", prev: String = "") -> Dictionary:
	return PickupDetailsPlan.plan(anchor, _CARD, _SCREEN, obstacles, kind, 12.0, 24.0, kind != "pack" or at == "first", kind != "pack" or at == "last", prev)


static func _ob(r: Rect2, w: float = 1.0) -> Dictionary:
	return PickupDetailsPlan.obstacle(r, w)


static func _t_plan_order() -> Dictionary:
	var errors: Array = []
	var a := Rect2(600, 300, 48, 48)
	if str(_plan(a)["side"]) != "left":
		errors.append("a find with nothing round it takes left, got %s" % _plan(a)["side"])
	var strip := Rect2(480, 480, 340, 130)
	var tile := Rect2(488, 540, 48, 48)
	if str(_plan(tile, [], "pack", "first")["side"]) != "left":
		errors.append("the first pack tile takes left, got %s" % _plan(tile, [], "pack", "first")["side"])
	# Tie order: block left, then right, then above in turn; every other side stays free.
	var card_left := Rect2((_plan(a)["position"] as Vector2), Vector2(40, _CARD.y))
	var f1 := _plan(a, [_ob(card_left)])
	if str(f1["side"]) != "right":
		errors.append("find, left blocked: %s, wanted right" % f1["side"])
	var f2 := _plan(a, [_ob(card_left), _ob(Rect2(a.end.x + 22, 330, 100, 40))])
	if str(f2["side"]) != "above":
		errors.append("find, left and right blocked: %s, wanted above" % f2["side"])
	var p1 := _plan(tile, [_ob(Rect2(tile.position.x - 12 - _CARD.x - 10, 300, _CARD.x + 40, 400))], "pack", "first")
	if str(p1["side"]) != "above":
		errors.append("pack tile, left blocked: %s, wanted above (before right)" % p1["side"])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_plan_edges() -> Dictionary:
	var errors: Array = []
	var right := _plan(Rect2(1200, 300, 48, 48))
	if str(right["side"]) != "left":
		errors.append("a find near the right edge picks %s, wanted left" % right["side"])
	var left := _plan(Rect2(20, 300, 48, 48))
	if str(left["side"]) != "right":
		errors.append("a find near the left edge picks %s, wanted right" % left["side"])
	var corner := _plan(Rect2(20, 20, 48, 48))
	if str(corner["side"]) not in ["right", "below"] or not bool(corner["valid"]):
		errors.append("a find in the corner picks %s" % corner["side"])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_plan_least() -> Dictionary:
	var errors: Array = []
	var a := Rect2(600, 300, 48, 48)
	# A token on each side; the right side gets the smallest one.
	var obs: Array = [_ob(Rect2(a.position.x - 12 - 100, 300, 40, 40)), _ob(Rect2(a.end.x + 12 + 100, 300, 20, 20)),
		_ob(Rect2(560, a.position.y - 12 - 150, 60, 60)), _ob(Rect2(560, a.end.y + 12 + 50, 60, 60))]
	var p := _plan(a, obs)
	var best := INF
	for side in p["covered"]:
		best = minf(best, float(p["covered"][side]))
	if str(p["side"]) != "right" or absf(float(p["covered"][p["side"]]) - best) > 0.001 or best <= 0.0:
		errors.append("picked %s with %s, wanted right with the least area" % [p["side"], p["covered"]])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_plan_anchor() -> Dictionary:
	var errors: Array = []
	var checked := 0
	for x in range(8, 1230, 97):
		for y in range(8, 560, 83):
			var a := Rect2(x, y, 48, 48)
			var p := _plan(a)
			checked += 1
			if not bool(p["valid"]):
				continue
			var card := Rect2(p["position"], _CARD)
			if card.intersects(a):
				errors.append("the card covers its item at %s: side %s" % [a.position, p["side"]])
			if not _SCREEN.grow(0.01).encloses(card):
				errors.append("the card leaves the usable rect at %s: %s" % [a.position, card])
	if checked < 50:
		errors.append("%d anchors checked" % checked)
	# A usable rect that fits the card but leaves no side: the plan is invalid and still lies inside the rect.
	var tight := Rect2(300, 200, 330, 210)
	for centre in [Vector2(465, 305), Vector2(320, 220), Vector2(610, 390)]:
		var inv := PickupDetailsPlan.plan(Rect2(centre - Vector2(24, 24), Vector2(48, 48)), _CARD, tight, [], "find", 12.0, 24.0)
		if bool(inv["valid"]) or not tight.grow(0.01).encloses(Rect2(inv["position"], _CARD)):
			errors.append("an invalid plan at %s leaves the usable rect: %s" % [centre, inv["position"]])
	return { "ok": errors.is_empty(), "error": "; ".join(errors.slice(0, 4)) }


static func _t_plan_blocked() -> Dictionary:
	var errors: Array = []
	var a := Rect2(600, 300, 48, 48)
	var wide := Rect2(0, 0, 1280, 720)
	# Every side is covered, left by most and below by least.
	var big: Array = [_ob(Rect2(a.position.x - 12 - 320, 200, 320, 200), 1.0), _ob(Rect2(a.end.x + 12, 200, 200, 200), 1.0),
		_ob(Rect2(520, a.position.y - 12 - 200, 320, 100), 1.0), _ob(Rect2(520, a.end.y + 12, 100, 100), 1.0)]
	var p := _plan(a, big)
	if str(p["side"]) != "below" or float(p["covered"]["below"]) <= 0.0:
		errors.append("fully blocked: picked %s with %s, wanted the least covered (below)" % [p["side"], p["covered"]])
	# A bark of 1.5 times the area of a token costs 0.75 of it, so the card covers the bark.
	var token := _ob(Rect2(a.position.x - 12 - 100, 250, 100, 100), 1.0)
	var bark := _ob(Rect2(a.end.x + 12, 250, 150, 100), PickupDetailsPlan.BARK_WEIGHT)
	var fill: Array = [_ob(Rect2(560, 100, 100, 100), 5.0), _ob(Rect2(600, 480, 100, 80), 5.0)]
	var q := _plan(a, [token, bark] + fill)
	if str(q["side"]) != "right":
		errors.append("bark against token: picked %s with %s, wanted right (the bark)" % [q["side"], q["covered"]])
	if is_equal_approx(PickupDetailsPlan.BARK_WEIGHT, 0.5) == false:
		errors.append("the bark weight is not one half")
	# Everything covered by the same area: the order decides (left for a find, left for a pack tile).
	var all: Array = [_ob(wide)]
	var strip := Rect2(480, 480, 340, 130)
	var first := Rect2(488, 540, 48, 48)
	if str(_plan(a, all)["side"]) != "left" or str(_plan(first, all, "pack", "first")["side"]) != "left":
		errors.append("equal coverage: the order must decide, got %s and %s" % [_plan(a, all)["side"], _plan(first, all, "pack", "first")["side"]])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_plan_pack_ends() -> Dictionary:
	var errors: Array = []
	var middle := Rect2(600, 540, 48, 48)
	var m := _plan(middle, [], "pack", "middle")
	if str(m["side"]) != "above":
		errors.append("a middle tile: %s, wanted above (left needs the first tile, right the last)" % m["side"])
	# Close above the tile: the card bottom is `gap` over the tile top, so it covers the strip header (no strip obstacle).
	var card := Rect2(m["position"], _CARD)
	if absf(card.end.y - (middle.position.y - 12.0)) > 0.01:
		errors.append("the middle card is not close above its tile: %s" % card)
	var last := Rect2(764, 540, 48, 48)
	if str(_plan(last, [], "pack", "last")["side"]) != "above":
		errors.append("the last tile: %s, wanted above (Jeff, D-86)" % _plan(last, [], "pack", "last")["side"])
	var above_block := Rect2(500, 150, 400, 380)
	var l2 := _plan(last, [_ob(above_block)], "pack", "last")
	if str(l2["side"]) != "right":
		errors.append("the last tile with above blocked: %s, wanted right" % l2["side"])
	var first := Rect2(488, 540, 48, 48)
	if str(_plan(first, [], "pack", "first")["side"]) != "left":
		errors.append("the first tile takes left")
	var l3 := _plan(first, [_ob(Rect2(0, 400, 480, 220))], "pack", "first")
	if str(l3["side"]) != "above":
		errors.append("the first tile with the left blocked: %s, wanted above" % l3["side"])
	if str(_plan(middle, [_ob(Rect2(0, 0, 1280, 720))], "pack", "middle")["side"]) not in ["above", "below"]:
		errors.append("a middle tile never takes left or right")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## F13: the card keeps its side while it fits, unless it covers something and another side covers nothing.
static func _t_plan_sticky() -> Dictionary:
	var errors: Array = []
	var a := Rect2(600, 300, 48, 48)
	var base := _plan(a)
	if str(base["side"]) != "left":
		errors.append("free find: %s" % base["side"])
	if str(_plan(a, [], "find", "middle", "above")["side"]) != "above":
		errors.append("a free side it has is kept even when an earlier side is free too")
	var right_pos := PickupDetailsPlan._position("right", a, _CARD, _SCREEN, 12.0)
	# The previous side (right) covers a little and the left side covers nothing: the card moves.
	if str(_plan(a, [_ob(Rect2(right_pos + Vector2(10, 10), Vector2(20, 20)))], "find", "middle", "right")["side"]) != "left":
		errors.append("a side with coverage is left when another side is free")
	# Every side covers something and the previous one is not the least: it stays.
	var each: Array = []
	for side in PickupDetailsPlan.SIDES:
		var pos := PickupDetailsPlan._position(side, a, _CARD, _SCREEN, 12.0)
		each.append(_ob(Rect2(pos + Vector2(10, 10), Vector2(20 if side != "below" else 5, 20)), 1.0))
	var keep := _plan(a, each, "find", "middle", "right")
	if str(keep["side"]) != "right":
		errors.append("the previous side is kept when none is free, got %s with %s" % [keep["side"], keep["covered"]])
	var fresh := _plan(a, each)
	if str(fresh["side"]) != "below":
		errors.append("with no previous side the least covered wins, got %s" % fresh["side"])
	# A previous side that no longer fits is dropped.
	var edge := Rect2(1240, 300, 24, 48)
	if str(_plan(edge, [], "find", "middle", "right")["side"]) == "right":
		errors.append("a side that does not fit is kept")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_arrow_sides() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var card := (o["stage"] as PickupEventStage).card()
	var layer: PickupFindsLayer = o["layer"]
	_select(o, "find", layer.find_id_at(0))
	var errors: Array = []
	var anchor := Rect2(600, 300, 48, 48)
	var panel := card.get_node("%Panel") as Control
	var arrow := card.get_node("%Arrow") as Control
	var usable := Rect2(8, 8, 1264, 700)
	for side in PickupDetailsPlan.SIDES:
		# Block every other side so that the planner has to take `side`; the card forgets its earlier side.
		card.hide_card()
		var obs: Array = []
		for other in PickupDetailsPlan.SIDES:
			if other != side:
				var pos := PickupDetailsPlan._position(other, anchor, panel.get_combined_minimum_size(), usable, PickupDetailsCard.GAP)
				if pos != Vector2.INF:
					obs.append(PickupDetailsPlan.obstacle(Rect2(pos, panel.get_combined_minimum_size()), 10.0))
		var p := card.place(anchor, usable, obs, "find")
		if str(p["side"]) != side:
			errors.append("could not force %s, got %s" % [side, p["side"]])
			continue
		var c := arrow.position + arrow.size * 0.5
		var r := Rect2(panel.position, panel.size)
		var on_edge := false
		match side:
			"left":
				on_edge = absf(c.x - r.end.x) < 0.5 and c.y >= r.position.y and c.y <= r.end.y
			"right":
				on_edge = absf(c.x - r.position.x) < 0.5 and c.y >= r.position.y and c.y <= r.end.y
			"above":
				on_edge = absf(c.y - r.end.y) < 0.5 and c.x >= r.position.x and c.x <= r.end.x
			"below":
				on_edge = absf(c.y - r.position.y) < 0.5 and c.x >= r.position.x and c.x <= r.end.x
		if not on_edge:
			errors.append("the arrow centre %s is not on the %s edge of %s" % [c, side, r])
		if arrow.theme_type_variation != &"PickupCardArrow":
			errors.append("arrow variation")
	return _done(o, errors)


static func _slots_of(o: Dictionary) -> Array:
	return ((o["snap"] as Dictionary)["data"]["pack"]["slots"] as Array)


static func _chosen_coverage(o: Dictionary, pack_card: bool = false) -> float:
	var card := (o["stage"] as PickupEventStage).card()
	var p := card.last_plan()
	return PickupDetailsPlan.coverage(Rect2(p["position"], (card.get_node("%Panel") as Control).size), (o["combat"] as CombatBoardScreen)._pickup_obstacles("", pack_card))


static func _t_plan_first_slot() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var card := (o["stage"] as PickupEventStage).card()
	var errors: Array = []
	_select(o, "pack", str(_slots_of(o)[0]["id"]))
	var p := card.last_plan()
	if str(p.get("side", "")) != "left" or not bool(p.get("valid", false)):
		errors.append("the first pack slot picks %s, covered %s" % [p.get("side", ""), p.get("covered", {})])
	if _chosen_coverage(o, true) > 0.0001:
		errors.append("the card on the left covers %f of obstacles" % _chosen_coverage(o, true))
	var panel := card.get_node("%Panel") as Control
	if not (o["combat"] as CombatBoardScreen)._pickup_usable_rect().grow(0.01).encloses(Rect2(panel.position, panel.size)):
		errors.append("the card is not inside the usable rect")
	return _done(o, errors)


static func _slot_rects(o: Dictionary) -> Array:
	var strip := _stripof(o)
	var out: Array = []
	for i in strip.slot_count():
		out.append(strip.slot_global_rect(i))
	return out


## Every listed pack slot in turn: the card sits close to its tile, never covers it or any slot, and keeps the allowed sides.
static func _t_plan_pack_slots() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var card := (o["stage"] as PickupEventStage).card()
	var strip := _stripof(o)
	var panel := card.get_node("%Panel") as Control
	var combat: CombatBoardScreen = o["combat"]
	var errors: Array = []
	var n := mini(_slots_of(o).size(), strip.slot_count())
	for i in n:
		_select(o, "pack", str(_slots_of(o)[i]["id"]))
		var p := card.last_plan()
		var r := Rect2(panel.position, panel.size)
		var tile := strip.slot_global_rect(i)
		if not bool(p.get("valid", false)):
			errors.append("slot %d has no valid side" % i)
		for slot_rect: Rect2 in _slot_rects(o):
			if r.intersects(slot_rect):
				errors.append("the card of slot %d covers a slot of the row" % i)
		var side := str(p.get("side", ""))
		if (i > 0 and i < n - 1 and side != "above") or (i == 0 and side not in ["left", "above"]) or (i == n - 1 and i > 0 and side not in ["right", "above"]):
			errors.append("slot %d picked %s" % [i, side])
		# Short arrow: the card edge on the tile side is `gap` from the tile.
		var edge := {"left": tile.position.x - r.end.x, "right": r.position.x - tile.end.x, "above": tile.position.y - r.end.y, "below": r.position.y - tile.end.y}
		if side in edge and absf(float(edge[side]) - PickupDetailsCard.GAP) > 0.51:
			errors.append("slot %d: the card is %f from its tile, wanted %f" % [i, edge[side], PickupDetailsCard.GAP])
		if side == "above":
			# The header band lies between the strip top and the tiles. Which header parts it covers depends on the slot: a slot at the
			# right end covers the tokens and not the title (the card is 320 wide, the strip 344).
			var strip_rect := strip.panel_global_rect()
			if not r.intersects(Rect2(strip_rect.position, Vector2(strip_rect.size.x, tile.position.y - strip_rect.position.y))):
				errors.append("slot %d: an above card must cover the strip header" % i)
		if combat._pickup_obstacles("", true).any(func(d: Dictionary) -> bool: return (d["rect"] as Rect2) == strip.panel_global_rect()):
			errors.append("the strip is an obstacle of a pack card")
	return _done(o, errors)


static func _t_pack_obstacles() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var layer: PickupFindsLayer = o["layer"]
	var strip := _stripof(o)
	var errors: Array = []
	var rects: Array = combat._pickup_obstacles("", true).map(func(d: Dictionary) -> Rect2: return d["rect"])
	if rects.has(strip.panel_global_rect()):
		errors.append("the strip is an obstacle of a pack card")
	var centers := layer.screen_centers()
	for c: Vector2 in centers:
		if rects.any(func(r: Rect2) -> bool: return r.get_center().distance_to(c) < 0.01):
			errors.append("a find is an obstacle of a pack card")
	var find_rects: Array = combat._pickup_obstacles(layer.find_id_at(0)).map(func(d: Dictionary) -> Rect2: return d["rect"])
	if find_rects.size() <= rects.size() + 1:
		errors.append("a find card must keep its actors, finds and strip: %d against %d" % [find_rects.size(), rects.size()])
	var bar := combat._echo_bar_top()
	if not is_nan(bar) and not rects.any(func(r: Rect2) -> bool: return is_equal_approx(r.position.y, bar)):
		errors.append("the EchoBar is not an obstacle of a pack card")
	return _done(o, errors)


static func _t_find_avoids() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var layer: PickupFindsLayer = o["layer"]
	var card := (o["stage"] as PickupEventStage).card()
	var errors: Array = []
	var any_token := false
	for i in layer.mark_count():
		_select(o, "find", layer.find_id_at(i))
		var p := card.last_plan()
		var best := INF
		for side in p["covered"]:
			best = minf(best, float(p["covered"][side]))
		if not bool(p.get("valid", false)) or absf(float(p["covered"][p["side"]]) - best) > 0.001:
			errors.append("find %d picks %s with %s" % [i, p.get("side", ""), p.get("covered", {})])
		var again := PickupDetailsPlan.coverage(Rect2(p["position"], (card.get_node("%Panel") as Control).size), combat._pickup_obstacles(layer.find_id_at(i)))
		if absf(again - float(p["covered"][p["side"]])) > 0.01:
			errors.append("find %d: the plan used other obstacles than the board gives" % i)
		any_token = any_token or combat._pickup_obstacles(layer.find_id_at(i)).size() > 4
	if not any_token:
		errors.append("a find card has no actor obstacles")
	return _done(o, errors)


static func _t_hit_zoom() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	combat.camera.zoom = Vector2(2.0, 2.0)
	var scale := layer.get_global_transform_with_canvas().get_scale().x
	var half := combat._pickup_find_half()
	if scale < 1.9 or half < layer.bed() * scale * 0.5 - 0.01 or half <= PickupHitRules.TARGET * 0.5:
		errors.append("at zoom 2 the half size is %f (scale %f)" % [half, scale])
	var c: Vector2 = layer.screen_centers()[0]
	if combat._pickup_find_at(c + Vector2(half - 2.0, 0.0)) != 0:
		errors.append("a tap on the drawn find edge (%f from its centre) misses" % (half - 2.0))
	if combat._pickup_find_at(c + Vector2(half + 6.0, 0.0)) == 0:
		errors.append("a tap outside the drawn find hits")
	var anchor: Rect2 = combat._pickup_anchor_rect(PickupHitRules.selection({ "selected": { "id": layer.find_id_at(0), "side": "find" }, "finds": (o["snap"] as Dictionary)["data"]["finds"] }))
	if absf(anchor.size.x - half * 2.0) > 0.01:
		errors.append("the card anchor (%f) and the hit target (%f) differ" % [anchor.size.x, half * 2.0])
	return _done(o, errors)


static func _t_tab_wrap() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var layer: PickupFindsLayer = o["layer"]
	var vp := o["vp"] as SubViewport
	var errors: Array = []
	var cont: Button = (o["stage"] as PickupEventStage).controls().continue_button()
	cont.grab_focus()
	_key(o, KEY_TAB)
	if layer.focus_index() != 0 or vp.gui_get_focus_owner() != null:
		errors.append("Tab from Continue: find %d, owner %s" % [layer.focus_index(), vp.gui_get_focus_owner()])
	# Without the Continue control the last pack tile is the last target.
	layer.set_focus_index(-1)
	cont.hide()
	var last := _stripof(o).focus_targets().back() as Control
	last.grab_focus()
	_key(o, KEY_TAB)
	if layer.focus_index() != 0 or vp.gui_get_focus_owner() != null:
		errors.append("Tab from the last pack tile: find %d, owner %s" % [layer.focus_index(), vp.gui_get_focus_owner()])
	return _done(o, errors)


static func _t_hidden() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var stage: PickupEventStage = o["stage"]
	var card := stage.card()
	var errors: Array = []
	_select(o, "find", _first_find_id(o))
	if not card.is_open():
		errors.append("the card did not open")
	o["sent"].clear()
	combat.hide()
	var layer := stage.get_node("%CardLayer") as CanvasLayer
	if layer.visible or card.is_open():
		errors.append("a hidden board leaves the card layer on (%s) or the card open" % layer.visible)
	_key(o, KEY_ESCAPE)
	if not (o["sent"] as Array).is_empty():
		errors.append("Esc closed a card of a hidden board: %s" % [o["sent"]])
	combat.show()
	if not layer.visible:
		errors.append("the card layer does not come back with the board")
	PickupUiHostTests._free(o["fx"])
	# The held Resolve card opens over the board after Continue: the card is gone and Esc is not taken.
	var snap := _snap("many", "resolve", "")
	var open := _open()
	if snap.is_empty() or open.has("error"):
		return { "ok": false, "error": "no resolve snapshot or mount" }
	_select(open, "find", _first_find_id(open))
	open["sent"].clear()
	# Continue goes out through the board; then the Resolve snapshot opens over the board, which stays mounted.
	var open_controls := (open["stage"] as PickupEventStage).controls()
	open_controls.advance(1.0)
	open_controls.continue_button().pressed.emit()
	# The Directive asks before the event ends: Leave sends the Continue.
	(open["stage"] as PickupEventStage).swap_bar().leave_bar().secondary_button().pressed.emit()
	# Leave closes the event first; the Continue goes out when the close ends.
	(open["stage"] as PickupEventStage).advance_close(10.0)
	((open["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(snap)
	open["sent"] = (open["sent"] as Array).filter(func(a: Dictionary) -> bool: return str(a.get("type", "")) != "pickup.continue")
	var st := open["stage"] as PickupEventStage
	if st.card().is_open():
		errors.append("the card is still open after the Resolve snapshot")
	_key(open, KEY_ESCAPE)
	_key(open, KEY_TAB)
	if not _selects(open["sent"]).is_empty() or (open["layer"] as PickupFindsLayer).focus_index() != -1:
		errors.append("the event took input after the Resolve snapshot: %s, focus %d" % [open["sent"], (open["layer"] as PickupFindsLayer).focus_index()])
	return _done(open, errors)


static func _rings(o: Dictionary) -> int:
	var n := 0
	var layer: PickupFindsLayer = o["layer"]
	for i in layer.mark_count():
		n += 1 if _ring_of(layer.mark(i)).visible else 0
	for t: Control in _stripof(o).focus_targets():
		if t is Button and _ring_of(t as Button).visible:
			n += 1
	return n


## Applies the last `pickup.select` the board sent, as core would: the next snapshot carries it.
static func _apply_sent(o: Dictionary) -> void:
	var sel := _selects(o["sent"])
	var p: Dictionary = sel.back()["payload"] if not sel.is_empty() else {}
	if p.has("find_id"):
		_select(o, "find", str(p["find_id"]))
	elif p.has("pack_id"):
		_select(o, "pack", str(p["pack_id"]))
	else:
		_select(o, "", "")


static func _t_click_tile() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var strip := _stripof(o)
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	var tile := strip.focus_targets()[2] as Button
	var row: Dictionary = _slots_of(o)[0]
	_click(o, tile.get_global_rect().get_center())
	var sel := _selects(o["sent"])
	if sel.size() != 1 or str((sel[0]["payload"] as Dictionary).get("pack_id", "")) != str(row["id"]):
		errors.append("a real click on a pack tile sent %s" % [o["sent"]])
	if tile.has_focus():
		errors.append("the tile keeps the engine focus after a mouse click")
	_apply_sent(o)
	if _rings(o) != 1:
		errors.append("%d rings after the click (the selected tile only)" % _rings(o))
	o["sent"].clear()
	_click(o, tile.get_global_rect().get_center())
	if tile.has_focus() or _selects(o["sent"]).size() != 1 or not (_selects(o["sent"])[0]["payload"] as Dictionary).is_empty():
		errors.append("a second click must close and leave no focus: %s" % [o["sent"]])
	_apply_sent(o)
	if _rings(o) != 0:
		errors.append("%d rings after the second click" % _rings(o))
	o["sent"].clear()
	_click(o, tile.get_global_rect().get_center())
	_apply_sent(o)
	o["sent"].clear()
	_click(o, layer.screen_centers()[1])
	_apply_sent(o)
	if _rings(o) != 1 or not _ring_of(layer.mark(1)).visible:
		errors.append("after a find tap there must be one ring, on the find: %d" % _rings(o))
	return _done(o, errors)


static func _t_empty_slot() -> Dictionary:
	var o := _open("empty")
	if o.has("error"):
		return _fail(o)
	var strip := _stripof(o)
	var errors: Array = []
	var empty := strip.slot_count() - 1
	if _slots_of(o).size() >= strip.slot_count():
		errors.append("the fixture has no empty slot")
	strip._on_slot_chosen("pack", empty)
	if not (o["sent"] as Array).is_empty():
		errors.append("an empty slot with nothing selected sent %s" % [o["sent"]])
	_select(o, "pack", str(_slots_of(o)[0]["id"]))
	o["sent"].clear()
	strip._on_slot_chosen("pack", empty)
	var sel := _selects(o["sent"])
	if sel.size() != 1 or not (sel[0]["payload"] as Dictionary).is_empty():
		errors.append("an empty slot with a card open must close it, sent %s" % [o["sent"]])
	return _done(o, errors)


static func _pad(o: Dictionary, button: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = true
	(o["vp"] as SubViewport).push_input(ev, false)


## N1: the D-pad enters like Tab, through the default `ui_right` and `ui_down` actions (project.godot has no [input] section).
static func _t_pad() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	var probe := InputEventJoypadButton.new()
	probe.button_index = JOY_BUTTON_DPAD_RIGHT
	probe.pressed = true
	if not probe.is_action_pressed("ui_right"):
		errors.append("the default ui_right has no joypad D-pad event")
	_pad(o, JOY_BUTTON_DPAD_RIGHT)
	if layer.focus_index() != 0:
		errors.append("D-pad right with no focus entered find %d, wanted 0" % layer.focus_index())
	_pad(o, JOY_BUTTON_DPAD_RIGHT)
	if layer.focus_index() != 1:
		errors.append("D-pad right again went to %d, wanted 1" % layer.focus_index())
	layer.set_focus_index(-1)
	_pad(o, JOY_BUTTON_DPAD_DOWN)
	if layer.focus_index() != 0:
		errors.append("D-pad down with no focus entered find %d, wanted 0" % layer.focus_index())
	# `project.godot` adds the pad's bottom button (A) to `ui_accept`, so a pad can press a focused mark.
	var pad_a := InputEventJoypadButton.new()
	pad_a.button_index = JOY_BUTTON_A
	pad_a.pressed = true
	if not InputMap.event_is_action(pad_a, "ui_accept"):
		errors.append("ui_accept has no joypad A event")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	if not InputMap.event_is_action(space, "ui_accept"):
		errors.append("ui_accept lost Space")
	# Not read: a stick (InputEventJoypadMotion) never enters.
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	layer.set_focus_index(-1)
	(o["vp"] as SubViewport).push_input(stick, false)
	if layer.focus_index() != -1:
		errors.append("a stick entered a find")
	return _done(o, errors)


## N2: Esc returns the focus to what opened the CURRENT card, not to an older opener.
static func _t_opener() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var strip := _stripof(o)
	var card := (o["stage"] as PickupEventStage).card()
	var vp := o["vp"] as SubViewport
	var errors: Array = []
	_key(o, KEY_TAB)
	_key(o, KEY_ENTER)
	_apply_sent(o)
	if not card.is_open() or not card.close_button().has_focus():
		errors.append("Enter on find A did not open the card with the focus on Close")
	var tile := strip.focus_targets()[2] as Button
	tile.grab_focus()
	o["sent"].clear()
	_tap_key(o, KEY_ENTER)
	_apply_sent(o)
	if card.current_id() != str(_slots_of(o)[0]["id"]):
		errors.append("Enter on the pack tile did not switch the card to it")
	o["sent"].clear()
	_key(o, KEY_ESCAPE)
	_apply_sent(o)
	if card.is_open() or not tile.has_focus() or layer.focus_index() != -1:
		errors.append("Esc must return the focus to the pack tile: open %s, tile focus %s, find focus %d, owner %s" % [card.is_open(), tile.has_focus(), layer.focus_index(), vp.gui_get_focus_owner()])
	# The other way round: a tile opened the card, then a find does.
	tile.grab_focus()
	_tap_key(o, KEY_ENTER)
	_apply_sent(o)
	tile.release_focus()
	layer.set_focus_index(1)
	o["sent"].clear()
	_key(o, KEY_ENTER)
	_apply_sent(o)
	_key(o, KEY_ESCAPE)
	_apply_sent(o)
	if layer.focus_index() != 1 or tile.has_focus():
		errors.append("Esc must return the focus to find 1, got find %d, tile focus %s" % [layer.focus_index(), tile.has_focus()])
	return _done(o, errors)


## N3: the focus follows its find by id when the list changes and drops when the find leaves.
static func _t_focus_list() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	if layer.mark_count() < 3:
		return _done(o, ["the fixture needs three finds"])
	var focused := layer.find_id_at(2)
	layer.set_focus_index(2)
	var snap: Dictionary = (o["snap"] as Dictionary).duplicate(true)
	((snap["data"]["finds"] as Array)[0] as Dictionary)["status"] = "taken"
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(snap)
	if layer.mark_count() != 2 or layer.focus_index() != 1 or layer.find_id_at(layer.focus_index()) != focused:
		errors.append("an earlier find left: focus %d of %d, wanted 1 on %s" % [layer.focus_index(), layer.mark_count(), focused])
	var snap2: Dictionary = (o["snap"] as Dictionary).duplicate(true)
	for f: Dictionary in snap2["data"]["finds"]:
		if str(f["find_id"]) == focused:
			f["status"] = "taken"
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(snap2)
	if layer.focus_index() != -1 or _rings(o) != 0:
		errors.append("the focused find left: focus %d, rings %d" % [layer.focus_index(), _rings(o)])
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(o["snap"])
	if layer.focus_index() != -1:
		errors.append("the focus came back by itself: %d" % layer.focus_index())
	return _done(o, errors)


## N4: a Control outside the event (the F1 debug field) that owns the focus keeps Enter and Tab.
static func _t_foreign_focus() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	var field := LineEdit.new()
	combat.add_child(field)
	field.grab_focus()
	if not field.has_focus():
		errors.append("the test field did not take the focus")
	_key(o, KEY_TAB)
	if layer.focus_index() != -1:
		errors.append("Tab entered a find while a LineEdit had the focus")
	# The field's own Tab moved the focus on; give it back before Enter.
	field.grab_focus()
	layer.set_focus_index(0)
	o["sent"].clear()
	_key(o, KEY_ENTER)
	if not (o["sent"] as Array).is_empty():
		errors.append("Enter selected a find while a LineEdit had the focus: %s" % [o["sent"]])
	field.release_focus()
	layer.set_focus_index(0)
	o["sent"].clear()
	_key(o, KEY_ENTER)
	if _selects(o["sent"]).size() != 1:
		errors.append("Enter does not select the focused find without the field: %s" % [o["sent"]])
	field.free()
	return _done(o, errors)


## N5 probe: two finds 64 board px apart (spacing 1) ask for a floor of 0.875. `frame` clamps to its minimum, so it stays valid and
## keeps zoom 0.875 even when the box does not fit: the finds' floor wins over the fit unless the board lowers it.
static func _t_frame_probe() -> Dictionary:
	var errors: Array = []
	var floor := PickupHitRules.min_zoom([Vector2.ZERO, Vector2(0, 64)])
	if absf(floor - 0.875) > 0.0001:
		errors.append("spacing 1 diagonal floor %f, wanted 0.875" % floor)
	var points := PackedVector2Array([Vector2(0, 0), Vector2(0, 64), Vector2(900, 300), Vector2(-700, 200)])
	var usable := Rect2(16, 16, 700, 300)
	var tile := Vector2(128, 64)
	var fit := PickupCameraFrame.fit_zoom(points, tile, usable, 48.0)
	var framed := PickupCameraFrame.frame(points, tile, Vector2(1280, 720), usable, 1.3, floor, 2.2, 0.75, 48.0)
	if not bool(framed["valid"]) or absf(float(framed["zoom"]) - floor) > 0.0001 or fit >= floor:
		errors.append("probe: valid %s zoom %f fit %f floor %f" % [framed["valid"], float(framed["zoom"]), fit, floor])
	var low := PickupCameraFrame.frame(points, tile, Vector2(1280, 720), usable, 1.3, minf(floor, fit), 2.2, 0.75, 48.0)
	if absf(float(low["zoom"]) - fit) > 0.0001:
		errors.append("with the floor lowered to the fit the frame gives %f, wanted %f" % [float(low["zoom"]), fit])
	if PickupCameraFrame.fit_zoom(PackedVector2Array(), tile, usable, 48.0) != 0.0:
		errors.append("no points must give fit 0")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## N5: a screen too small for the box at the finds' floor: the fit wins, every find stays on screen, and the camera floor gives way.
## Seed 12 puts two of the finds near each other in a wide box, so the finds ask for more zoom than the box allows. The fight's own seed
## spreads them on the first Realm's small board, and then there is no conflict. The fit is also above the zoom limit of that board.
static func _t_fit_wins() -> Dictionary:
	var snap := PickupRealBoard.snapshot("many", "idle", "none", "12")
	if snap.is_empty():
		return { "ok": false, "error": "no snapshot" }
	# 16:9 below the smallest supported size. The band sits on the screen edge (D-94), 16 px lower than the old inset bar, so
	# 800 x 450 now fits the box; 768 x 432 gives the old 800 x 450 room (bar top 344 against 346).
	var fx := PickupPackStripTests._mount_at(snap, Vector2i(768, 432), &"compact")
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var combat := fx["combat"] as CombatBoardScreen
	var layer := combat.get_node("%PickupFindsLayer") as PickupFindsLayer
	var errors: Array = []
	combat.frame_pickup_camera(false)
	var view := Rect2(Vector2.ZERO, Vector2(768, 432))
	if combat._pickup_fit_cap == INF:
		errors.append("no conflict at 768 x 432: floor %f, zoom %f" % [combat._pickup_floor_derived, combat.camera.zoom.x])
	else:
		if absf(combat._pickup_zoom_floor - combat._pickup_fit_cap) > 0.0001 or combat._pickup_zoom_floor >= combat._pickup_floor_derived:
			errors.append("the camera floor %f must give way to the fit %f (finds ask %f)" % [combat._pickup_zoom_floor, combat._pickup_fit_cap, combat._pickup_floor_derived])
		if combat.camera.zoom.x > combat._pickup_fit_cap + 0.0001:
			errors.append("the camera zoom %f is above the fit %f" % [combat.camera.zoom.x, combat._pickup_fit_cap])
	for c: Vector2 in layer.screen_centers():
		if not view.has_point(c):
			errors.append("a find lies off screen at %s" % c)
	PickupUiHostTests._free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors.slice(0, 4)) }


static func _t_real_esc() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	_select(o, "find", _first_find_id(o))
	o["sent"].clear()
	_key(o, KEY_ESCAPE)
	var sel := _selects(o["sent"])
	if sel.size() != 1 or not (sel[0]["payload"] as Dictionary).is_empty():
		errors.append("a real Esc sent %s" % [o["sent"]])
	return _done(o, errors)


static func _t_stack_line() -> Dictionary:
	var errors: Array = []
	var found := 0
	for kind in ["many", "near"]:
		var o := _open(kind)
		if o.has("error"):
			return _fail(o)
		var card := (o["stage"] as PickupEventStage).card()
		var data: Dictionary = (o["snap"] as Dictionary)["data"]
		var cases: Array = []
		for f: Dictionary in data["finds"]:
			if ItemMovePlan.is_stack(f) and str(f["status"]) != "taken":
				cases.append(["find", str(f["find_id"]), f])
		for sl: Dictionary in data["pack"]["slots"]:
			if ItemMovePlan.is_stack(sl):
				cases.append(["pack", str(sl["id"]), sl])
		for c: Array in cases:
			found += 1
			_select(o, str(c[0]), str(c[1]))
			var row: Dictionary = c[2]
			var want := "%s: %s" % [ItemUiText.COUNT_LABEL, ItemUiText.stack_count(int(row.get("quantity", 0)), int(row.get("stack_limit", 0)))]
			var text := (card.block().get_node("%CountLabel") as Label).text
			if int(row.get("stack_limit", 0)) <= 0 or text != want or not text.contains(" of "):
				errors.append("%s row of %s: the card reads '%s', wanted '%s' (stack_limit %s)" % [c[0], kind, text, want, row.get("stack_limit", "missing")])
		PickupUiHostTests._free(o["fx"])
	if found == 0:
		errors.append("the fixtures have no stack row")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_bark_obstacle() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var errors: Array = []
	var barks: Array = combat._bark_popup_layer.popup_rects()
	if barks.is_empty():
		errors.append("the fixture shows no bark")
	var pack_rects: Array = combat._pickup_obstacles("", true).map(func(d: Dictionary) -> Rect2: return d["rect"])
	var find_obs: Array = combat._pickup_obstacles(_first_find_id(o))
	var find_rects: Array = find_obs.map(func(d: Dictionary) -> Rect2: return d["rect"])
	for r: Rect2 in barks:
		if pack_rects.has(r):
			errors.append("a bark is an obstacle of a pack card")
		if not find_rects.has(r):
			errors.append("a bark is no obstacle of a find card")
	for d: Dictionary in find_obs:
		if barks.has(d["rect"]) and not is_equal_approx(float(d["weight"]), PickupDetailsPlan.BARK_WEIGHT):
			errors.append("a bark has weight %f" % float(d["weight"]))
	return _done(o, errors)


static func _t_usable() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var u: Rect2 = (o["combat"] as CombatBoardScreen)._pickup_usable_rect()
	var errors: Array = []
	var view := Rect2(Vector2.ZERO, Vector2(1280, 720))
	if u.position.x < 16.0 - 0.01 or u.position.y < 16.0 - 0.01 or u.end.x > view.end.x - 16.0 + 0.01:
		errors.append("the usable rect %s is closer than 16 to the screen edge" % u)
	return _done(o, errors)


static func _t_plan_real_obstacles() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var layer: PickupFindsLayer = o["layer"]
	var strip := _stripof(o)
	var errors: Array = []
	var obs: Array = combat._pickup_obstacles(layer.find_id_at(0))
	var rects: Array = obs.map(func(d: Dictionary) -> Rect2: return d["rect"])
	if not rects.has(strip.panel_global_rect()):
		errors.append("the strip rect is not an obstacle")
	var tokens := combat.get_node("%TokenLayer") as CombatTokenLayer
	var xf := tokens.get_global_transform_with_canvas()
	var radius: float = tokens.visual_config.token_radius * xf.get_scale().x
	var token_rects := 0
	for a: Dictionary in combat._last_actors:
		var at := tokens.display_cell_position(str(a["id"]))
		if at == Vector2.INF:
			continue
		token_rects += 1
		var c := xf * (at + Vector2(0.0, tokens.visual_config.feet_offset_y))
		if not rects.has(Rect2(c - Vector2(radius, radius), Vector2(radius, radius) * 2.0)):
			errors.append("the drawn token of %s is not an obstacle" % a["id"])
	if token_rects == 0:
		errors.append("no token in the scene")
	var marks := layer.mark_count() - 1
	var centers := layer.screen_centers()
	var found := 0
	for i in range(1, layer.mark_count()):
		if rects.any(func(r: Rect2) -> bool: return r.get_center().distance_to(centers[i]) < 0.01):
			found += 1
	if found != marks or rects.any(func(r: Rect2) -> bool: return r.get_center().distance_to(centers[0]) < 0.01):
		errors.append("other finds are obstacles, the own find is not: %d of %d" % [found, marks])
	# Not hand-copied: moving the finds layer moves its obstacles.
	layer.position += Vector2(40, 0)
	var moved: Array = combat._pickup_obstacles(layer.find_id_at(0)).map(func(d: Dictionary) -> Rect2: return d["rect"])
	if moved == rects:
		errors.append("the obstacles did not follow the finds layer")
	return _done(o, errors)


# ── Real input ──────────────────────────────────────────────────────────────

## F3: a real mouse press and release pushed through the viewport reaches the board's tap and no world button gets it.
static func _t_real_mouse() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	var pressed := [0]
	for i in layer.get_child_count():
		(layer.get_child(i) as Button).pressed.connect(func() -> void: pressed[0] += 1)
	var at: Vector2 = layer.screen_centers()[0]
	if not Rect2(Vector2.ZERO, Vector2(1280, 720)).has_point(at):
		errors.append("the first find lies off screen at %s" % at)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	(o["vp"] as SubViewport).push_input(motion, true)
	var hovered := (o["vp"] as SubViewport).gui_get_hovered_control()
	if hovered != null and layer.is_ancestor_of(hovered):
		errors.append("a world button is under the pointer: %s" % hovered.name)
	_click(o, at)
	var sel := _selects(o["sent"])
	if sel.size() != 1 or str((sel[0]["payload"] as Dictionary).get("find_id", "")) != _first_find_id(o):
		errors.append("the tap sent %s, wanted select of the first find" % [o["sent"]])
	if pressed[0] != 0:
		errors.append("a world button took the press")
	return _done(o, errors)


static func _t_tap_toggle() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	var second: Vector2 = layer.screen_centers()[1]
	_click(o, second)
	var sel := _selects(o["sent"])
	if sel.size() != 1 or str((sel[0]["payload"] as Dictionary).get("find_id", "")) != layer.find_id_at(1):
		errors.append("a tap on the second find sent %s" % [o["sent"]])
	_select(o, "find", layer.find_id_at(1))
	o["sent"].clear()
	_click(o, second)
	sel = _selects(o["sent"])
	if sel.size() != 1 or not (sel[0]["payload"] as Dictionary).is_empty():
		errors.append("a second tap on the selected find must close, sent %s" % [o["sent"]])
	return _done(o, errors)


static func _t_intro_inert() -> Dictionary:
	var o := _open("many", "intro", "")
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	if layer.mark_count() == 0:
		errors.append("the intro draws no find")
	for c: Vector2 in layer.screen_centers():
		_click(o, c)
	if not (o["sent"] as Array).is_empty():
		errors.append("a tap in the intro sent %s; Skip is the only action" % [o["sent"]])
	if (o["stage"] as PickupEventStage).card().is_open():
		errors.append("the card is open in the intro")
	return _done(o, errors)


static func _t_tap_empty() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var errors: Array = []
	var far := Vector2(20, 120)
	for c: Vector2 in (o["layer"] as PickupFindsLayer).screen_centers():
		if c.distance_to(far) < 60.0:
			far = Vector2(1200, 120)
	var mode_before := int(combat.camera.mode)
	_click(o, far)
	if not (o["sent"] as Array).is_empty():
		errors.append("an empty tap with no card open sent %s" % [o["sent"]])
	_select(o, "find", _first_find_id(o))
	_click(o, far)
	var sel := _selects(o["sent"])
	if sel.size() != 1 or not (sel[0]["payload"] as Dictionary).is_empty():
		errors.append("an empty tap with the card open must close it, sent %s" % [o["sent"]])
	if int(combat.camera.mode) != mode_before:
		errors.append("an empty tap changed the camera mode")
	return _done(o, errors)


static func _t_card() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var card := (o["stage"] as PickupEventStage).card()
	var errors: Array = []
	if card.is_open():
		errors.append("the card is open with nothing selected")
	_select(o, "find", layer.find_id_at(0))
	var row: Dictionary = (PickupHitRules.selection((o["snap"] as Dictionary)["data"]))["row"]
	if not card.is_open() or card.current_id() != layer.find_id_at(0):
		errors.append("the card did not open for the selected find")
	var name_label := card.block().get_node("%NameLabel") as Label
	if name_label.text != ItemUiText.display_name(row):
		errors.append("name line '%s'" % name_label.text)
	if (card.block().get_node("%WhereLabel") as Label).text != PickupUiText.where_text("ground"):
		errors.append("where line for a find on the ground")
	if card.close_button().text != PickupUiText.line("btn.close"):
		errors.append("close text '%s'" % card.close_button().text)
	var anchor := Rect2((layer.screen_centers()[0] as Vector2) - Vector2(24, 24), Vector2(48, 48))
	var panel := card.get_node("%Panel") as Control
	var rect := Rect2(panel.position, panel.size)
	if rect.intersects(anchor):
		errors.append("the card covers its item")
	if not Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(rect):
		errors.append("the card leaves the screen: %s" % rect)
	var bark := (o["combat"] as Node).get_node("%BarkPopupLayer") as Node
	var bark_layer := _canvas_layer_of(bark)
	var card_layer := (o["stage"] as Node).get_node("%CardLayer") as CanvasLayer
	if bark_layer == null or card_layer.layer <= bark_layer.layer or card_layer.layer >= 40:
		errors.append("the card layer %d must be above the bark layer and below the modal layer 40" % card_layer.layer)
	# A pack tile selected: the pack line.
	var slot_row: Dictionary = ((o["snap"] as Dictionary)["data"]["pack"]["slots"] as Array)[0]
	_select(o, "pack", str(slot_row["id"]))
	if (card.block().get_node("%WhereLabel") as Label).text != ItemUiText.WHERE_PACK:
		errors.append("where line for a pack item")
	_select(o, "", "")
	if card.is_open():
		errors.append("the card stays open after the selection cleared")
	return _done(o, errors)


static func _canvas_layer_of(node: Node) -> CanvasLayer:
	var n := node
	while n != null:
		if n is CanvasLayer:
			return n as CanvasLayer
		n = n.get_parent()
	return null


static func _t_card_offscreen() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var combat: CombatBoardScreen = o["combat"]
	var errors: Array = []
	_select(o, "find", _first_find_id(o))
	o["sent"].clear()
	layer.position += Vector2(6000, 0)
	combat.call("_update_pickup_card", false)
	combat.call("_update_pickup_card", false)
	var sel := _selects(o["sent"])
	if sel.size() != 1 or not (sel[0]["payload"] as Dictionary).is_empty():
		errors.append("an item off screen must close the card once, sent %s" % [o["sent"]])
	return _done(o, errors)


static func _t_close() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var card := (o["stage"] as PickupEventStage).card()
	var errors: Array = []
	_select(o, "find", _first_find_id(o))
	var b := card.close_button()
	if b.theme_type_variation != &"ItemButtonOutline" or b.get_combined_minimum_size().y < 48.0:
		errors.append("Close is %s, %s high" % [b.theme_type_variation, b.get_combined_minimum_size().y])
	o["sent"].clear()
	b.pressed.emit()
	var sel := _selects(o["sent"])
	if sel.size() != 1 or not (sel[0]["payload"] as Dictionary).is_empty():
		errors.append("Close sent %s" % [o["sent"]])
	o["sent"].clear()
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	card._input(esc)
	if _selects(o["sent"]).size() != 1:
		errors.append("Esc sent %s" % [o["sent"]])
	return _done(o, errors)


static func _t_pack_choose() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var strip := _stripof(o)
	var errors: Array = []
	var row: Dictionary = (((o["snap"] as Dictionary)["data"] as Dictionary)["pack"]["slots"] as Array)[0]
	strip._on_slot_chosen("pack", 0)
	var sel := _selects(o["sent"])
	if sel.size() != 1 or str((sel[0]["payload"] as Dictionary).get("pack_id", "")) != str(row["id"]):
		errors.append("a pack tile sent %s" % [o["sent"]])
	_select(o, "pack", str(row["id"]))
	o["sent"].clear()
	strip._on_slot_chosen("pack", 0)
	sel = _selects(o["sent"])
	if sel.size() != 1 or not (sel[0]["payload"] as Dictionary).is_empty():
		errors.append("the selected pack tile again must close, sent %s" % [o["sent"]])
	var tile := strip.focus_targets().back() as Button
	if tile == null or tile.focus_mode != Control.FOCUS_ALL:
		errors.append("a pack tile takes focus in idle")
	PickupUiHostTests._free(o["fx"])
	var intro := _open("many", "intro", "")
	if intro.has("error"):
		return _fail(intro)
	var s2 := _stripof(intro)
	s2._on_slot_chosen("pack", 0)
	if not (intro["sent"] as Array).is_empty():
		errors.append("a pack tile sent %s in the intro" % [intro["sent"]])
	if s2.focus_targets().size() != 2:
		errors.append("in the intro only the two tokens take focus, got %d targets" % s2.focus_targets().size())
	return _done(intro, errors)


static func _ring_of(tile: Button) -> Panel:
	return tile.get_node("%SelectedRing") as Panel


static func _t_rings() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	for i in layer.mark_count():
		if _ring_of(layer.mark(i)).visible:
			errors.append("mark %d shows a ring with nothing selected" % i)
	_select(o, "find", layer.find_id_at(1))
	var r := _ring_of(layer.mark(1))
	if not r.visible or r.theme_type_variation != &"ItemTileSelectedDark":
		errors.append("the selected find shows %s, visible %s" % [r.theme_type_variation, r.visible])
	if _ring_of(layer.mark(0)).visible:
		errors.append("an unselected find shows a ring")
	layer.set_focus_index(2)
	var f := _ring_of(layer.mark(2))
	if not f.visible or f.theme_type_variation != &"ItemTileSelectedDark":
		errors.append("the focused find shows %s, visible %s" % [f.theme_type_variation, f.visible])
	layer.set_focus_index(-1)
	if _ring_of(layer.mark(2)).visible:
		errors.append("the ring stays after the focus left")
	return _done(o, errors)


static func _t_pack_ring() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var strip := _stripof(o)
	var errors: Array = []
	var row: Dictionary = (((o["snap"] as Dictionary)["data"] as Dictionary)["pack"]["slots"] as Array)[0]
	_select(o, "pack", str(row["id"]))
	var tile := strip.focus_targets()[2] as Button
	var r := _ring_of(tile)
	if not tile.ring or not r.visible or r.theme_type_variation != &"ItemTileSelectedDark":
		errors.append("selected pack tile: ring %s, visible %s, %s" % [tile.ring, r.visible, r.theme_type_variation])
	var other := strip.focus_targets()[3] as Button
	if _ring_of(other).visible:
		errors.append("an unselected pack tile shows a ring")
	other.grab_focus()
	if not other.has_focus() or not _ring_of(other).visible:
		errors.append("a focused pack tile shows the cream ring (focus %s)" % other.has_focus())
	other.release_focus()
	if _ring_of(other).visible:
		errors.append("the ring stays after the focus left")
	return _done(o, errors)


static func _t_tab() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var strip := _stripof(o)
	var vp := o["vp"] as SubViewport
	var errors: Array = []
	if layer.focus_index() != -1 or vp.gui_get_focus_owner() != null:
		errors.append("focus is taken before any key")
	_key(o, KEY_TAB)
	if layer.focus_index() != 0:
		errors.append("the first Tab enters on the first find, at %d" % layer.focus_index())
	for k in range(1, layer.mark_count()):
		_key(o, KEY_TAB)
		if layer.focus_index() != k:
			errors.append("Tab %d reached find %d" % [k, layer.focus_index()])
	_key(o, KEY_TAB)
	if layer.focus_index() != -1 or vp.gui_get_focus_owner() != strip.focus_targets()[0]:
		errors.append("after the last find Tab goes to the first token (find %d)" % layer.focus_index())
	_key(o, KEY_TAB, true)
	if layer.focus_index() != layer.mark_count() - 1:
		errors.append("Shift+Tab from the first token goes back to the last find, at %d" % layer.focus_index())
	for _k in range(layer.mark_count() - 1):
		_key(o, KEY_TAB, true)
	if layer.focus_index() != 0:
		errors.append("Shift+Tab walks the finds backward, at %d" % layer.focus_index())
	_key(o, KEY_TAB, true)
	if layer.focus_index() != -1:
		errors.append("Shift+Tab before the first find leaves the finds, at %d" % layer.focus_index())
	_key(o, KEY_TAB)
	# A mouse press clears the keyboard focus.
	var click_at := Vector2(20, 120)
	_click(o, click_at)
	if layer.focus_index() != -1:
		errors.append("a mouse press leaves the keyboard focus on a find")
	return _done(o, errors)


static func _t_accept() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var card := (o["stage"] as PickupEventStage).card()
	var errors: Array = []
	_key(o, KEY_TAB)
	_key(o, KEY_ENTER)
	var sel := _selects(o["sent"])
	if sel.size() != 1 or str((sel[0]["payload"] as Dictionary).get("find_id", "")) != layer.find_id_at(0):
		errors.append("Enter on the focused find sent %s" % [o["sent"]])
	_select(o, "find", layer.find_id_at(0))
	if not card.close_button().has_focus():
		errors.append("the card takes the focus after a key")
	if layer.focus_index() != -1:
		errors.append("the mark keeps the keyboard focus while the card has it")
	_select(o, "", "")
	if layer.focus_index() != 0:
		errors.append("closing returns the focus to the find, at %d" % layer.focus_index())
	# After a mouse tap the card does not take the focus.
	_click(o, layer.screen_centers()[1])
	_select(o, "find", layer.find_id_at(1))
	if card.close_button().has_focus():
		errors.append("the card took the focus after a mouse tap")
	return _done(o, errors)


static func _t_tokens() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var strip := _stripof(o)
	var swap := strip.get_node("%SwapToken") as PanelContainer
	var tip := stage.tooltip()
	var errors: Array = []
	swap.mouse_entered.emit()
	if not tip.is_open() or tip.anchor() != swap or (tip.get_node("%BodyLabel") as Label).text != strip.token_line(true):
		errors.append("hover did not open the tooltip with the swap line")
	swap.mouse_exited.emit()
	if tip.is_open():
		errors.append("the tooltip stays after the mouse left")
	swap.focus_entered.emit()
	if not tip.is_open():
		errors.append("focus did not open the tooltip")
	swap.focus_exited.emit()
	if tip.is_open():
		errors.append("the tooltip stays after the focus left")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	swap.gui_input.emit(tap)
	swap.mouse_exited.emit()
	if not tip.is_open() or not tip.is_pinned():
		errors.append("a tap must pin the tooltip")
	var destroy := strip.get_node("%DestroyToken") as PanelContainer
	destroy.mouse_entered.emit()
	if (tip.get_node("%BodyLabel") as Label).text != strip.token_line(false) or (tip.get_node("%TitleLabel") as Label).text != ItemUiText.BTN_LET_GO:
		errors.append("the destroy token shows another line")
	if not swap.tooltip_text.is_empty() or not destroy.tooltip_text.is_empty():
		errors.append("a native tooltip would show beside the CauseTooltip")
	if swap.focus_mode != Control.FOCUS_ALL or destroy.focus_mode != Control.FOCUS_ALL:
		errors.append("the tokens take no focus")
	return _done(o, errors)


# ── Swap button (U8 step 3) ─────────────────────────────────────────────────

const _ACTION_SCENE := "res://ui/components/ItemActionButton.tscn"


## The first pack slot id of the open snapshot.
static func _first_pack_id(o: Dictionary) -> String:
	return str((((o["snap"] as Dictionary)["data"]["pack"]["slots"] as Array)[0] as Dictionary)["id"])


static func _t_swap_row() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var card := (o["stage"] as PickupEventStage).card()
	var errors: Array = []
	_select(o, "find", _first_find_id(o))
	var swap := card.get_node_or_null("%SwapButton") as ItemActionButton
	var close := card.close_button()
	if swap == null or swap.scene_file_path != _ACTION_SCENE:
		errors.append("the card has no SwapButton from the shared ItemActionButton scene")
		return _done(o, errors)
	if swap.theme_type_variation != &"ItemButtonGold" or close.theme_type_variation != &"ItemButtonOutline":
		errors.append("Swap is %s, Close is %s" % [swap.theme_type_variation, close.theme_type_variation])
	if swap.get_parent() != close.get_parent() or swap.get_index() != 0 or close.get_index() != 1:
		errors.append("Swap and Close must share one row, Swap first")
	var row := swap.get_parent() as BoxContainer
	var gap := row.get_theme_constant("separation") if row != null else 0
	if gap != 8:
		errors.append("the row gap is %d, wanted 8" % gap)
	for b: Button in [swap, close]:
		if b.get_combined_minimum_size().y < 48.0:
			errors.append("%s is %s high" % [b.text, b.get_combined_minimum_size().y])
	var panel := card.get_node("%Panel") as PanelContainer
	var inner := panel.custom_minimum_size.x - panel.get_theme_stylebox("panel").get_minimum_size().x
	var need := swap.get_combined_minimum_size().x + close.get_combined_minimum_size().x + float(gap)
	if need > inner:
		errors.append("both buttons need %s, the card has %s inside" % [need, inner])
	var with_swap := panel.get_combined_minimum_size().y
	swap.visible = false
	var without_swap := panel.get_combined_minimum_size().y
	swap.visible = true
	if not is_equal_approx(with_swap, without_swap):
		errors.append("the Swap row changes the card height: %s against %s" % [with_swap, without_swap])
	if swap.find_next_valid_focus() != close:
		errors.append("Tab from Swap must reach Close")
	return _done(o, errors)


static func _t_swap_states() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var card := (o["stage"] as PickupEventStage).card()
	var swap := card.swap_button()
	var errors: Array = []
	_select(o, "find", _first_find_id(o))
	if not swap.visible or swap.is_blocked() or swap.theme_type_variation != &"ItemButtonGold" or swap.text != PickupUiText.line("btn.swap"):
		errors.append("a ground find with a partner: Swap must show, enabled, gold, text from the keys")
	_select(o, "pack", _first_pack_id(o))
	if not swap.visible or swap.is_blocked():
		errors.append("a pack tile with a partner: Swap must show and be enabled")
	# No text under any button: the card box holds the block and the one row, and the row holds buttons only.
	var box := card.get_node("%Panel/Box") as Node
	for child: Node in box.get_children():
		if child is Label:
			errors.append("a text line %s sits in the card" % child.name)
	if box.get_child(box.get_child_count() - 1) != swap.get_parent():
		errors.append("the button row must be the last child of the card box")
	for child: Node in swap.get_parent().get_children():
		if not (child is Button):
			errors.append("the button row holds %s" % child.name)
	_select(o, "", "")
	if card.is_open() or swap.visible:
		errors.append("the card or Swap stays after the selection cleared")
	var frozen := _open("near", "idle", "frozen")
	if frozen.has("error"):
		return _done(o, errors + [str(frozen["error"])])
	var fcard := (frozen["stage"] as PickupEventStage).card()
	_select(frozen, "pack", _first_pack_id(frozen))
	if not fcard.is_open() or fcard.swap_button().visible:
		errors.append("a frozen chooser must show the card with no Swap button")
	if (frozen["stage"] as PickupEventStage).tooltip().is_open():
		errors.append("a frozen chooser must show no reason line")
	var done := _done(frozen, errors)
	return _done(o, [] if bool(done["ok"]) else [str(done["error"])])


## One blocked case: { fixture, side, id (or "" for the first find / first pack tile), key, edit }.
static func _t_swap_blocked() -> Dictionary:
	var cases: Array = [
		{ "name": "has_room", "kind": "near", "variant": "none", "side": "pack" },
		{ "name": "same", "kind": "twins", "variant": "none", "side": "find" },
		{ "name": "used", "kind": "many", "variant": "swapped", "side": "pack" },
		{ "name": "no_target", "kind": "many", "variant": "none", "side": "find", "erase_targets": true },
	]
	var errors: Array = []
	for c: Dictionary in cases:
		var o := _open(str(c["kind"]), "idle", str(c["variant"]))
		if o.has("error"):
			errors.append("%s: %s" % [c["name"], o["error"]])
			continue
		var id := _first_find_id(o) if c["side"] == "find" else _first_pack_id(o)
		if c.has("erase_targets"):
			var edited: Dictionary = (o["snap"] as Dictionary).duplicate(true)
			(((edited["data"] as Dictionary)["swap"] as Dictionary)["targets"] as Dictionary).erase(id)
			o["snap"] = edited
		_select(o, str(c["side"]), id)
		var card := (o["stage"] as PickupEventStage).card()
		var swap := card.swap_button()
		var tip := (o["stage"] as PickupEventStage).tooltip()
		var key := str(PickupSwapPlan.button_state(o["snap"])["refusal_key"])
		var text := PickupUiText.refusal(str(c["name"]))
		if key != str(c["name"]) or text.is_empty():
			errors.append("%s: core key '%s', text '%s'" % [c["name"], key, text])
		if not swap.visible or not swap.is_blocked() or swap.theme_type_variation != &"ItemButtonBlocked":
			errors.append("%s: Swap must show blocked" % c["name"])
		if swap.disabled or swap.focus_mode != Control.FOCUS_ALL:
			errors.append("%s: a blocked Swap must stay focusable" % c["name"])
		swap.mouse_entered.emit()
		if not tip.is_open() or tip.anchor() != swap or (tip.get_node("%BodyLabel") as Label).text != text \
				or (tip.get_node("%TitleLabel") as Label).text != PickupUiText.line("btn.swap"):
			errors.append("%s: hover did not show '%s'" % [c["name"], text])
		swap.mouse_exited.emit()
		if tip.is_open():
			errors.append("%s: the tooltip stays after the mouse left" % c["name"])
		swap.focus_entered.emit()
		if not tip.is_open() or (tip.get_node("%BodyLabel") as Label).text != text:
			errors.append("%s: focus did not show the reason" % c["name"])
		swap.focus_exited.emit()
		if tip.is_open():
			errors.append("%s: the tooltip stays after the focus left" % c["name"])
		if "accessibility_description" in swap and str(swap.get("accessibility_description")) != text:
			errors.append("%s: the reason is not in the accessible description" % c["name"])
		swap.mouse_entered.emit()
		_select(o, "", "")
		if tip.is_open():
			errors.append("%s: the tooltip stays after the card closed" % c["name"])
		var done := _done(o, [])
		if not bool(done["ok"]):
			errors.append(str(done["error"]))
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_swap_press() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var card := (o["stage"] as PickupEventStage).card()
	var errors: Array = []
	_select(o, "find", _first_find_id(o))
	var want: Dictionary = (o["snap"] as Dictionary)["actions"]["cta.swap"]
	o["sent"].clear()
	card.swap_button().pressed.emit()
	if (o["sent"] as Array).size() != 1 or (o["sent"] as Array)[0] != want or str(want.get("type", "")) != "pickup.swap.start":
		errors.append("an enabled Swap must send the snapshot action %s, sent %s" % [want, o["sent"]])
	var room := _open("near")
	if room.has("error"):
		return _done(o, errors + [str(room["error"])])
	var rcard := (room["stage"] as PickupEventStage).card()
	var rtip := (room["stage"] as PickupEventStage).tooltip()
	_select(room, "pack", _first_pack_id(room))
	room["sent"].clear()
	rcard.swap_button().pressed.emit()
	if not (room["sent"] as Array).is_empty():
		errors.append("a blocked Swap sent %s" % [room["sent"]])
	if not rtip.is_open() or not rtip.is_pinned():
		errors.append("a press on a blocked Swap must pin the reason")
	rcard.swap_button().pressed.emit()
	if rtip.is_open():
		errors.append("a second press must close the pinned reason")
	if not (room["sent"] as Array).is_empty():
		errors.append("the second press sent %s" % [room["sent"]])
	var done := _done(room, errors)
	return _done(o, [] if bool(done["ok"]) else [str(done["error"])])


static func _t_swap_tooltip() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var card := stage.card()
	var tip := stage.tooltip()
	var errors: Array = []
	var tips := stage.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is CauseTooltip)
	if tips.size() != 1:
		errors.append("the stage holds %d CauseTooltip nodes, wanted 1" % tips.size())
	var swap := card.swap_button()
	for sig: Signal in [swap.reason_shown, swap.reason_hidden]:
		var targets: Array = sig.get_connections().map(func(c: Dictionary) -> Object: return (c["callable"] as Callable).get_object())
		if targets != [tip]:
			errors.append("%s reaches %s, wanted the one CauseTooltip" % [sig.get_name(), targets])
	var token_targets: Array = _stripof(o).token_shown.get_connections().map(func(c: Dictionary) -> Object: return (c["callable"] as Callable).get_object())
	if not token_targets.has(tip):
		errors.append("the pack tokens use another tooltip")
	# The tooltip lives in the card layer, drawn after the card, so it shows over the card.
	var card_layer := stage.get_node("%CardLayer") as CanvasLayer
	if _canvas_layer_of(tip) != card_layer or tip.get_index() <= card.get_index():
		errors.append("the tooltip must sit in the card layer after the card")
	if tip.z_index <= card.z_index:
		errors.append("the tooltip z_index %d must be above the card %d" % [tip.z_index, card.z_index])
	return _done(o, errors)


static func _t_cursor() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var layer: PickupFindsLayer = o["layer"]
	var combat: CombatBoardScreen = o["combat"]
	var errors: Array = []
	# A motion with no button down never reaches _gui_input through push_input in a headless viewport (proved by a print), so the
	# handler is called directly; the click tests above prove the real-event path of the same function.
	var move := func(p: Vector2) -> void:
		var ev := InputEventMouseMotion.new()
		ev.position = p
		ev.global_position = p
		combat._gui_input(ev)
	move.call(layer.screen_centers()[0])
	if combat.mouse_default_cursor_shape != Control.CURSOR_POINTING_HAND:
		errors.append("no hand over a selectable find")
	move.call(Vector2(20, 120))
	if combat.mouse_default_cursor_shape != Control.CURSOR_ARROW:
		errors.append("the hand stays on open board")
	move.call(layer.screen_centers()[0])
	combat.call("_leave_pickup")
	if combat.mouse_default_cursor_shape != Control.CURSOR_ARROW:
		errors.append("the hand stays after the event ended")
	PickupUiHostTests._free(o["fx"])
	var intro := _open("many", "intro", "")
	if intro.has("error"):
		return _fail(intro)
	var c2: CombatBoardScreen = intro["combat"]
	var ev2 := InputEventMouseMotion.new()
	var p2: Vector2 = (intro["layer"] as PickupFindsLayer).screen_centers()[0]
	ev2.position = p2
	ev2.global_position = p2
	c2._gui_input(ev2)
	if c2.mouse_default_cursor_shape != Control.CURSOR_ARROW:
		errors.append("a hand over a find in the intro")
	return _done(intro, errors)


static func _t_floor() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var combat: CombatBoardScreen = o["combat"]
	var errors: Array = []
	var points: Array = []
	var tiles := combat._board as TileMapLayer
	for f: Dictionary in PickupFindsLayer.ground_finds((o["snap"] as Dictionary)["data"]):
		points.append(tiles.map_to_local(Vector2i(int(f["tile"]["col"]), int(f["tile"]["row"]))))
	var want := PickupHitRules.min_zoom(points)
	# A large board lowers the normal minimum under the floor, so the floor is the one that binds.
	combat._board_span_px = Vector2(9000.0, 4500.0)
	combat._pickup_zoom_floor = 0.0
	combat.call("_apply_pickup_zoom_floor", (o["snap"] as Dictionary)["data"])
	var base := combat._min_zoom_for_span(combat._board_span_px)
	if base >= want:
		errors.append("the test board is too small: base %f, floor %f" % [base, want])
	var floor_now := float(combat.camera.get("_min_zoom"))
	if want <= 0.0:
		errors.append("the fixture has fewer than two finds")
	if absf(floor_now - maxf(base, want)) > 0.0001:
		errors.append("camera floor %f, wanted max(%f, %f)" % [floor_now, base, want])
	var nearest := INF
	for i in points.size():
		for j in range(i + 1, points.size()):
			nearest = minf(nearest, (points[i] as Vector2).distance_to(points[j] as Vector2))
	if nearest * floor_now < PickupHitRules.TARGET + PickupHitRules.GAP - 0.01 and want > base:
		errors.append("at the floor the nearest finds are %f px apart" % (nearest * floor_now))
	combat.camera.zoom = Vector2(want * 1.5, want * 1.5)
	combat.camera.call("_zoom_by", 0.01, Vector2(640, 360))
	if combat.camera.zoom.x < floor_now - 0.0001:
		errors.append("the camera zoomed below the floor: %f" % combat.camera.zoom.x)
	combat.call("_leave_pickup")
	if absf(float(combat.camera.get("_min_zoom")) - base) > 0.0001:
		errors.append("leaving did not restore the normal minimum: %f vs %f" % [float(combat.camera.get("_min_zoom")), base])
	return _done(o, errors)


static func _t_theme() -> Dictionary:
	var theme := load("res://assets/theme/LivingTreeSystem.tres") as Theme
	var errors: Array = []
	if not theme.has_stylebox("panel", &"PickupCardArrow") or theme.get_type_variation_base(&"PickupCardArrow") != &"Panel" \
			or theme.get_type_variation_base(&"PayoutTooltipArrow") != &"Panel":
		errors.append("PickupCardArrow must be a Panel variation like PayoutTooltipArrow")
	else:
		var arrow := theme.get_stylebox("panel", &"PickupCardArrow") as StyleBoxFlat
		var card := theme.get_stylebox("panel", &"ItemDetailsPanel") as StyleBoxFlat
		if arrow.bg_color != card.bg_color or arrow.border_color != card.border_color:
			errors.append("the arrow uses another fill or border than the card")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_separation() -> Dictionary:
	var o := _open()
	if o.has("error"):
		return _fail(o)
	var box := _stripof(o).get_node("Panel/Box") as VBoxContainer
	var errors: Array = []
	if box.get_theme_constant("separation") != 8:
		errors.append("strip box separation %d" % box.get_theme_constant("separation"))
	return _done(o, errors)


static func _t_scan() -> Dictionary:
	var errors: Array = []
	for path: String in _NEW_FILES:
		var text := FileAccess.get_file_as_string(path)
		if text.is_empty():
			errors.append("%s unreadable" % path)
		for word: String in _BANNED_WORDS:
			if text.contains(word):
				errors.append("%s contains %s" % [path, word])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


# ── Swap pick (U8 step 5) ───────────────────────────────────────────────────
# Real snapshots: `PickupRealBoard` plays real select and `pickup.swap.start` actions on a real won fight.

## Publishes `snap` again through the real shell and keeps it as the open snapshot.
static func _publish(o: Dictionary, snap: Dictionary) -> void:
	o["snap"] = snap
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(snap)


static func _pick_open(variant: String = "swap_pick") -> Dictionary:
	return _open("many", "idle", variant)


## The first id whose mode is `mode` (and side, when given), or "".
static func _id_with(modes: Dictionary, mode: String, side: String = "") -> String:
	for id: String in modes["items"]:
		var item: Dictionary = (modes["items"] as Dictionary)[id]
		if str(item["mode"]) == mode and (side.is_empty() or str(item["side"]) == side):
			return id
	return ""


static func _slot_of_pack(o: Dictionary, pack_id: String) -> Control:
	return _stripof(o).get_node("%Slots").get_child(_stripof(o).slot_index_of_pack(pack_id)) as Control


## Where a tap on the item with `id` lands: the centre of its mark or of its pack tile.
static func _point_of(o: Dictionary, id: String) -> Vector2:
	var layer: PickupFindsLayer = o["layer"]
	if layer.index_of_find(id) >= 0:
		return layer.screen_centers()[layer.index_of_find(id)]
	return ((_slot_of_pack(o, id).call("tile")) as Button).get_global_rect().get_center()


## The ring and the alpha of the item with `id`, on its mark or on its pack tile.
static func _look_of(o: Dictionary, id: String) -> Dictionary:
	var layer: PickupFindsLayer = o["layer"]
	var i := layer.index_of_find(id)
	if i >= 0:
		return { "ring": _ring_of(layer.mark(i)).visible, "alpha": layer.mark(i).modulate.a }
	var slot := _slot_of_pack(o, id)
	return { "ring": _ring_of(slot.call("tile") as Button).visible, "alpha": slot.modulate.a }


static func _t_pick_look() -> Dictionary:
	var o := _pick_open()
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	var modes := PickupSwapPlan.modes(o["snap"] as Dictionary)
	var dim := float(PickupEventPlan.swap_look(o["snap"] as Dictionary)["dim_pick"])
	if str(modes["phase"]) != "swap_pick" or dim >= 1.0 or dim <= 0.0:
		errors.append("premise: phase %s, dim_pick %s" % [modes["phase"], dim])
	var seen := { "origin": 0, "legal": 0, "twin": 0, "dim": 0, "field_ringed": 0, "pack_ringed": 0 }
	for id: String in modes["items"]:
		var item: Dictionary = (modes["items"] as Dictionary)[id]
		var mode := str(item["mode"])
		var look := _look_of(o, id)
		var lit := mode == "origin" or mode == "legal"
		seen[mode] += 1
		if lit:
			seen["field_ringed" if str(item["side"]) == "field" else "pack_ringed"] += 1
		if bool(look["ring"]) != lit:
			errors.append("%s item %s: ring %s, wanted %s" % [mode, id, look["ring"], lit])
		if absf(float(look["alpha"]) - (1.0 if lit else dim)) > 0.001:
			errors.append("%s item %s: alpha %s, wanted %s" % [mode, id, look["alpha"], 1.0 if lit else dim])
	if seen["origin"] != 1 or seen["legal"] < 1 or seen["twin"] + seen["dim"] < 1 or seen["field_ringed"] < 1 or seen["pack_ringed"] < 1:
		errors.append("the fixture does not show both sides lit and a dim item: %s" % [seen])
	# The dim is read from the snapshot: a moved config value moves the picture.
	var moved: Dictionary = (o["snap"] as Dictionary).duplicate(true)
	(((moved["data"] as Dictionary)["pointer_look"] as Dictionary)["swap"] as Dictionary)["dim_pick"] = 0.2
	_publish(o, moved)
	var dim_id := _id_with(modes, "twin") if not _id_with(modes, "twin").is_empty() else _id_with(modes, "dim")
	if absf(float(_look_of(o, dim_id)["alpha"]) - 0.2) > 0.001:
		errors.append("a changed swap.dim_pick (0.2) gave alpha %s" % _look_of(o, dim_id)["alpha"])
	# Marks and tiles take no engine focus in the pick.
	if not _stripof(o).focus_targets().filter(func(c: Control) -> bool: return c is Button).is_empty():
		errors.append("a pack tile takes the engine focus in the swap pick")
	return _done(o, errors)


static func _t_pick_names() -> Dictionary:
	var o := _pick_open("swap_pick_twin")
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	var modes := PickupSwapPlan.modes(o["snap"] as Dictionary)
	var role := { "origin": "origin", "legal": "partner", "twin": "twin" }
	var seen := {}
	for id: String in modes["items"]:
		var item: Dictionary = (modes["items"] as Dictionary)[id]
		var layer: PickupFindsLayer = o["layer"]
		var field := layer.index_of_find(id) >= 0
		var node: Button = layer.mark(layer.index_of_find(id)) if field else (_slot_of_pack(o, id).call("tile") as Button)
		var name_now := str(node.get("accessibility_name"))
		var base := node.call("display_name") as String
		var where := "ground" if field else "pack"
		var want := PickupUiText.pick_label(base, where, str(role[str(item["mode"])])) if role.has(str(item["mode"])) else PickupUiText.item_label(base, where)
		seen[str(item["mode"])] = true
		if name_now != want:
			errors.append("%s item name '%s', wanted '%s'" % [item["mode"], name_now, want])
	if not (seen.has("origin") and seen.has("legal") and seen.has("twin")):
		errors.append("the fixture lacks a role: %s" % [seen.keys()])
	return _done(o, errors)


static func _t_pick_tap() -> Dictionary:
	var errors: Array = []
	# Origin is a find: a legal partner is a pack tile.
	var o := _pick_open()
	if o.has("error"):
		return _fail(o)
	var modes := PickupSwapPlan.modes(o["snap"] as Dictionary)
	var legal := _id_with(modes, "legal", "pack")
	var origin := _id_with(modes, "origin")
	var dim := _id_with(modes, "dim")
	var wrong_side := _id_with(modes, "legal", "field")
	if legal.is_empty() or origin.is_empty() or not wrong_side.is_empty():
		errors.append("premise (find origin): legal pack '%s', origin '%s', legal field '%s'" % [legal, origin, wrong_side])
	_click(o, _point_of(o, legal))
	var want := { "type": "pickup.swap.pick", "payload": { "id": legal } }
	if (o["sent"] as Array) != [want]:
		errors.append("a tap on a legal pack tile sent %s, wanted exactly %s" % [o["sent"], want])
	o["sent"].clear()
	_click(o, _point_of(o, origin))
	if not (o["sent"] as Array).is_empty():
		errors.append("a tap on the origin sent %s" % [o["sent"]])
	if not dim.is_empty():
		_click(o, _point_of(o, dim))
		if not (o["sent"] as Array).is_empty():
			errors.append("a tap on a dim item sent %s" % [o["sent"]])
	if not _selects(o["sent"]).is_empty():
		errors.append("a tap in the pick selected an item")
	var done1 := _done(o, errors)
	# Origin is a pack tile: a legal partner is a find on the ground.
	var p := _pick_open("swap_pick_pack")
	if p.has("error"):
		return _fail(p)
	var pm := PickupSwapPlan.modes(p["snap"] as Dictionary)
	var find := _id_with(pm, "legal", "field")
	var errs2: Array = []
	if find.is_empty():
		errs2.append("premise (pack origin): no legal find")
	else:
		_click(p, _point_of(p, find))
		var want2 := { "type": "pickup.swap.pick", "payload": { "id": find } }
		if (p["sent"] as Array) != [want2]:
			errs2.append("a tap on a legal find sent %s, wanted exactly %s" % [p["sent"], want2])
		p["sent"].clear()
		_click(p, _point_of(p, _id_with(pm, "origin")))
		if not (p["sent"] as Array).is_empty():
			errs2.append("a tap on the pack origin sent %s" % [p["sent"]])
	var done2 := _done(p, errs2)
	return { "ok": bool(done1["ok"]) and bool(done2["ok"]), "error": "; ".join([str(done1["error"]), str(done2["error"])]).strip_edges() }


static func _t_pick_twin() -> Dictionary:
	var o := _pick_open("swap_pick_twin")
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	var bar := (o["stage"] as PickupEventStage).swap_bar()
	var modes := PickupSwapPlan.modes(o["snap"] as Dictionary)
	var twin := _id_with(modes, "twin")
	var hold := float(PickupEventPlan.swap_look(o["snap"] as Dictionary)["line_hold"])
	if twin.is_empty() or hold <= 0.0:
		return _done(o, ["premise: twin '%s', line_hold %s" % [twin, hold]])
	if bar.shown_text() != PickupUiText.line("line.pick"):
		errors.append("before the tap the bar shows '%s'" % bar.shown_text())
	_click(o, _point_of(o, twin))
	if not (o["sent"] as Array).is_empty():
		errors.append("a tap on a twin sent %s" % [o["sent"]])
	if bar.shown_text() != "These are the same" or bar.shown_text() != PickupUiText.refusal("same"):
		errors.append("the twin line is '%s'" % bar.shown_text())
	bar.call("_process", hold - 0.5)
	if bar.shown_text() != PickupUiText.refusal("same"):
		errors.append("the line left before its hold time (%s s): '%s'" % [hold, bar.shown_text()])
	bar.call("_process", 0.6)
	if bar.shown_text() != PickupUiText.line("line.pick"):
		errors.append("after the hold time the bar shows '%s', wanted the prompt" % bar.shown_text())
	return _done(o, errors)


static func _t_pick_prompt() -> Dictionary:
	var o := _pick_open()
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	var bar := (o["stage"] as PickupEventStage).swap_bar()
	var pill := bar.pill()
	if bar.shown_text() != "Choose an item to swap" or not pill.visible:
		errors.append("the prompt is '%s', visible %s" % [bar.shown_text(), pill.visible])
	if pill.theme_type_variation != &"PickupBar" or (pill.get_child(0) as Label).theme_type_variation != &"PickupBarText":
		errors.append("the pill is %s with %s" % [pill.theme_type_variation, (pill.get_child(0) as Label).theme_type_variation])
	if pill.anchor_left != 0.5 or pill.anchor_right != 0.5 or pill.anchor_top != 0.0 or pill.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		errors.append("the pill is not a top centre, mouse-ignoring control")
	(o["stage"] as PickupEventStage).set_layout({ "profile": &"standard", "safe_insets": Vector4(0, 24, 0, 0) })
	if pill.offset_top != PickupSwapBar.TOP_MARGIN + 24.0:
		errors.append("the top inset did not move the pill: offset_top %s" % pill.offset_top)
	# A repeat of the same snapshot keeps a running line.
	var twin := _id_with(PickupSwapPlan.modes(o["snap"] as Dictionary), "twin")
	if not twin.is_empty():
		(o["stage"] as PickupEventStage).tap_swap(twin)
		_publish(o, (o["snap"] as Dictionary).duplicate(true))
		if bar.shown_text() != PickupUiText.refusal("same"):
			errors.append("a repeat snapshot ended the twin line: '%s'" % bar.shown_text())
	# Leaving the pick hides the pill and drops the line.
	var idle: Dictionary = (o["snap"] as Dictionary).duplicate(true)
	_to_idle(idle)
	_publish(o, idle)
	if pill.visible or not bar.shown_text().is_empty():
		errors.append("the pill stays after the pick: '%s'" % bar.shown_text())
	return _done(o, errors)


## The snapshot of the pick turned into the idle snapshot of the same event (what core publishes after a cancel).
static func _to_idle(snap: Dictionary) -> void:
	var data: Dictionary = snap["data"]
	data["phase"] = "idle"
	(data["swap"] as Dictionary)["origin"] = ""
	(data["swap"] as Dictionary)["twins"] = []
	snap["actions"] = { "cta.continue": { "type": "pickup.continue", "slot": "cta.continue" } }


static func _t_pick_back() -> Dictionary:
	var o := _pick_open()
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	var combat := o["combat"] as CombatBoardScreen
	var back := combat.get_node("%BackButton") as Button
	var want: Dictionary = (o["snap"] as Dictionary)["actions"]["back"]
	if not back.visible or str(want.get("type", "")) != "pickup.swap.cancel":
		errors.append("premise: back visible %s, action %s" % [back.visible, want])
	back.pressed.emit()
	if (o["sent"] as Array) != [want]:
		errors.append("Back sent %s, wanted exactly %s" % [o["sent"], want])
	o["sent"].clear()
	_key(o, KEY_ESCAPE)
	if (o["sent"] as Array) != [want]:
		errors.append("Esc sent %s, wanted the Back action %s" % [o["sent"], want])
	# One Esc rule: an open tooltip takes the first Esc and sends nothing; the second Esc acts.
	o["sent"].clear()
	var tip := (o["stage"] as PickupEventStage).tooltip()
	_stripof(o).get_node("%SwapToken").mouse_entered.emit()
	if not tip.is_open():
		errors.append("premise: the token tooltip did not open")
	_key(o, KEY_ESCAPE)
	if tip.is_open() or not (o["sent"] as Array).is_empty():
		errors.append("the first Esc: tooltip open %s, sent %s" % [tip.is_open(), o["sent"]])
	_key(o, KEY_ESCAPE)
	if (o["sent"] as Array) != [want]:
		errors.append("the second Esc sent %s" % [o["sent"]])
	# No back slot, no button, and Esc does nothing.
	var idle: Dictionary = (o["snap"] as Dictionary).duplicate(true)
	_to_idle(idle)
	_publish(o, idle)
	o["sent"].clear()
	_key(o, KEY_ESCAPE)
	if back.visible or not (o["sent"] as Array).is_empty():
		errors.append("idle: back visible %s, Esc sent %s" % [back.visible, o["sent"]])
	return _done(o, errors)


## The id the board's keyboard cursor is on in the pick ("" for none).
static func _cursor(o: Dictionary) -> String:
	return str((o["combat"] as CombatBoardScreen).get("_swap_focus_id"))


static func _t_pick_keys() -> Dictionary:
	var o := _pick_open("swap_pick_twin")
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	var modes := PickupSwapPlan.modes(o["snap"] as Dictionary)
	var order := PickupFocusPlan.swap_order(modes["items"])
	var vp := o["vp"] as SubViewport
	if order.size() < 3 or _cursor(o) != "" or vp.gui_get_focus_owner() != null:
		errors.append("premise: order %s, cursor '%s'" % [order, _cursor(o)])
	for k in order.size():
		_key(o, KEY_TAB)
		if _cursor(o) != str(order[k]):
			errors.append("Tab %d reached '%s', wanted '%s'" % [k + 1, _cursor(o), order[k]])
	_key(o, KEY_TAB)
	if _cursor(o) != str(order[0]):
		errors.append("Tab after the last item did not wrap to the origin")
	_key(o, KEY_TAB, true)
	if _cursor(o) != str(order[order.size() - 1]):
		errors.append("Shift+Tab from the origin did not wrap to the last item")
	if vp.gui_get_focus_owner() != null:
		errors.append("the cursor took an engine focus owner")
	# Enter on the origin does nothing; on a twin shows the line and sends nothing; on a partner sends the pick.
	for id: String in order:
		var mode := str((modes["items"] as Dictionary)[id]["mode"])
		while _cursor(o) != id:
			_key(o, KEY_TAB)
		o["sent"].clear()
		_key(o, KEY_ENTER)
		var sent: Array = o["sent"]
		if mode == "legal" and sent != [{ "type": "pickup.swap.pick", "payload": { "id": id } }]:
			errors.append("Enter on a partner sent %s" % [sent])
		if mode != "legal" and not sent.is_empty():
			errors.append("Enter on a %s sent %s" % [mode, sent])
		if mode == "twin" and (o["stage"] as PickupEventStage).swap_bar().shown_text() != PickupUiText.refusal("same"):
			errors.append("Enter on a twin did not show the line")
	# Space and the pad's A act like Enter.
	var partner := _id_with(modes, "legal")
	while _cursor(o) != partner:
		_key(o, KEY_TAB)
	for press: Callable in [func() -> void: _key(o, KEY_SPACE), func() -> void: _pad(o, JOY_BUTTON_A)]:
		o["sent"].clear()
		press.call()
		if (o["sent"] as Array).size() != 1 or str(((o["sent"] as Array)[0] as Dictionary)["type"]) != "pickup.swap.pick":
			errors.append("Space or pad A on a partner sent %s" % [o["sent"]])
	# The D-pad enters with no cursor, and a mouse press ends the cursor.
	_click(o, Vector2(20, 120))
	if _cursor(o) != "":
		errors.append("a mouse press left the cursor on '%s'" % _cursor(o))
	_pad(o, JOY_BUTTON_DPAD_RIGHT)
	if _cursor(o) != str(order[0]):
		errors.append("D-pad right with no cursor reached '%s', wanted the origin" % _cursor(o))
	# A twin has no marker ring, so the ring on it is the cursor's: it shows on the cursor and goes when the cursor moves on.
	var twin := _id_with(modes, "twin")
	while _cursor(o) != twin:
		_key(o, KEY_TAB)
	if not bool(_look_of(o, twin)["ring"]):
		errors.append("the cursor on a twin shows no ring")
	_key(o, KEY_TAB)
	if bool(_look_of(o, twin)["ring"]):
		errors.append("the ring stays on the twin after the cursor moved on")
	return _done(o, errors)


static func _t_focus_plan() -> Dictionary:
	var errors: Array = []
	var items := {
		"a": { "mode": "dim" }, "b": { "mode": "legal" }, "c": { "mode": "twin" }, "d": { "mode": "origin" }, "e": { "mode": "legal" },
		"f": { "mode": "twin" } }
	var order := PickupFocusPlan.swap_order(items)
	if order != ["d", "b", "e", "c", "f"]:
		errors.append("order %s, wanted the origin, the legal partners, the twins, no dim item" % [order])
	if PickupFocusPlan.step(order, "", 1) != "d" or PickupFocusPlan.step(order, "", -1) != "f":
		errors.append("entering forward or back")
	if PickupFocusPlan.step(order, "d", 1) != "b" or PickupFocusPlan.step(order, "f", 1) != "d" or PickupFocusPlan.step(order, "d", -1) != "f":
		errors.append("the order is not a ring")
	if PickupFocusPlan.step(order, "a", 1) != "d":
		errors.append("an id outside the order must enter at the first")
	if PickupFocusPlan.step([], "d", 1) != "" or PickupFocusPlan.step(order, "d", 0) != "":
		errors.append("an empty order or no direction gives no id")
	if PickupFocusPlan.label_role("origin") != "origin" or PickupFocusPlan.label_role("legal") != "partner" \
			or PickupFocusPlan.label_role("twin") != "twin" or PickupFocusPlan.label_role("dim") != "":
		errors.append("label roles")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_pick_leave() -> Dictionary:
	var errors: Array = []
	for variant: String in ["swap_pick", "swap_pick_pack"]:
		var o := _pick_open(variant)
		if o.has("error"):
			return _fail(o)
		var modes := PickupSwapPlan.modes(o["snap"] as Dictionary)
		var origin := _id_with(modes, "origin")
		var layer: PickupFindsLayer = o["layer"]
		var on_find := layer.index_of_find(origin) >= 0
		_key(o, KEY_TAB)
		var idle: Dictionary = (o["snap"] as Dictionary).duplicate(true)
		_to_idle(idle)
		_publish(o, idle)
		for id: String in modes["items"]:
			var look := _look_of(o, id)
			var focused := id == origin
			if bool(look["ring"]) != focused or float(look["alpha"]) != 1.0:
				errors.append("%s: after the pick '%s' shows ring %s alpha %s" % [variant, id, look["ring"], look["alpha"]])
		if _cursor(o) != "":
			errors.append("%s: the swap cursor outlives the pick" % variant)
		# Back to idle by keyboard returns the focus to the origin: a mark's ring, or the engine focus on its pack tile.
		var back_ok := layer.focus_index() == layer.index_of_find(origin) if on_find else (_slot_of_pack(o, origin).call("tile") as Button).has_focus()
		if not back_ok:
			errors.append("%s: the focus did not return to the origin" % variant)
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_bar() -> Dictionary:
	var bar := (load("res://ui/screens/combat/PickupSwapBar.tscn") as PackedScene).instantiate() as PickupSwapBar
	var host := Control.new()
	host.add_child(bar)
	if not _mount_host(host):
		host.free()
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var errors: Array = []
	if bar.pill().visible or not bar.shown_text().is_empty():
		errors.append("the bar shows text with no prompt")
	bar.set_prompt("P")
	bar.show_line("L", 2.0)
	if bar.shown_text() != "L":
		errors.append("a line must show over the prompt")
	bar.call("_process", 1.9)
	if bar.shown_text() != "L":
		errors.append("the line left early")
	bar.call("_process", 0.2)
	if bar.shown_text() != "P" or bar.is_processing():
		errors.append("after the hold the bar shows '%s'" % bar.shown_text())
	bar.show_line("S", 0.0)
	if bar.shown_text() != "S" or bar.is_processing():
		errors.append("a line with no hold time must stay")
	bar.set_prompt("")
	if bar.pill().visible or not bar.shown_text().is_empty():
		errors.append("an empty prompt must hide the pill and the line")
	host.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


# ── Swap preview (U8 step 6) ────────────────────────────────────────────────
# Real snapshots: `PickupRealBoard` plays real select, `pickup.swap.start` and `pickup.swap.pick` actions on a real won fight.

## [scene, variant]: a find is the origin, a pack item is the origin. The `gathered` scene is only a still (`pickup_swap_preview_gathered`): no suite depends on it.
const _PREVIEW_VARIANTS: Array = [["many", "swap_preview_find"], ["many", "swap_preview_pack"]]


static func _preview_open(pair: Array) -> Dictionary:
	return _open(str(pair[0]), "idle", str(pair[1]))


## The `ItemTile` state ("", "lost") of the mark or the pack tile of the item with `id`.
static func _state_of(o: Dictionary, id: String) -> String:
	var layer: PickupFindsLayer = o["layer"]
	if layer.index_of_find(id) >= 0:
		return str(layer.mark(layer.index_of_find(id)).get("state"))
	return str((_slot_of_pack(o, id).call("tile") as Button).get("state"))


## The name the tile of the item with `id` shows now.
static func _shown_name(o: Dictionary, id: String) -> String:
	var layer: PickupFindsLayer = o["layer"]
	if layer.index_of_find(id) >= 0:
		return str(layer.mark(layer.index_of_find(id)).call("display_name"))
	return str((_slot_of_pack(o, id).call("tile") as Button).call("display_name"))


static func _t_preview_look() -> Dictionary:
	var errors: Array = []
	for pair: Array in _PREVIEW_VARIANTS:
		var tag := str(pair[1])
		var o := _preview_open(pair)
		if o.has("error"):
			errors.append("%s: %s" % [tag, o["error"]])
			continue
		var snap: Dictionary = o["snap"]
		var modes := PickupSwapPlan.modes(snap)
		var dim := float(PickupEventPlan.swap_look(snap)["dim_preview"])
		var incoming := _id_with(modes, "incoming")
		var dropped := _id_with(modes, "dropped")
		var ghosts := PickupSwapPlan.ghosts(snap)
		var pg := PickupSwapPlan.pack_ghost(snap)
		if str(modes["phase"]) != "swap_preview" or incoming.is_empty() or dropped.is_empty() or ghosts.size() != 1 or pg.is_empty() or dim <= 0.0 or dim >= 1.0:
			errors.append("%s premise: phase %s, incoming '%s', dropped '%s', ghosts %d, pack ghost %s, dim_preview %s" % [tag, modes["phase"], incoming, dropped, ghosts.size(), pg, dim])
			_done(o, [])
			continue
		var layer: PickupFindsLayer = o["layer"]
		var strip := _stripof(o)
		var ghost_item: Dictionary = (ghosts[0] as Dictionary)["item"]
		# The ground ghost: the dropped item in the lost look on the mark of the incoming find. The find is not drawn a second time.
		if _state_of(o, incoming) != "lost" or _shown_name(o, incoming) != ItemUiText.display_name(ghost_item):
			errors.append("%s: the incoming find's mark is '%s' in state '%s', wanted '%s' in the lost look" % [tag, _shown_name(o, incoming), _state_of(o, incoming), ItemUiText.display_name(ghost_item)])
		if layer.mark_count() != PickupFindsLayer.ground_finds(snap["data"] as Dictionary).size():
			errors.append("%s: %d marks for %d ground finds" % [tag, layer.mark_count(), PickupFindsLayer.ground_finds(snap["data"] as Dictionary).size()])
		# The pack ghost: the incoming find in the lost look on the tile of the dropped item.
		var pack_item: Dictionary = pg["item"]
		if strip.slot_index_of_pack(dropped) != int(pg["slot"]):
			errors.append("%s: the dropped item is in slot %d, the pack ghost in slot %d" % [tag, strip.slot_index_of_pack(dropped), int(pg["slot"])])
		if _state_of(o, dropped) != "lost" or _shown_name(o, dropped) != ItemUiText.display_name(pack_item):
			errors.append("%s: the dropped item's tile is '%s' in state '%s', wanted '%s' in the lost look" % [tag, _shown_name(o, dropped), _state_of(o, dropped), ItemUiText.display_name(pack_item)])
		for id: String in modes["items"]:
			var mode := str(((modes["items"] as Dictionary)[id] as Dictionary)["mode"])
			var lit := mode == "incoming" or mode == "dropped"
			var look := _look_of(o, id)
			if bool(look["ring"]):
				errors.append("%s: %s item %s shows a ring in the preview" % [tag, mode, id])
			if absf(float(look["alpha"]) - (1.0 if lit else dim)) > 0.001:
				errors.append("%s: %s item %s has alpha %s, wanted %s" % [tag, mode, id, look["alpha"], 1.0 if lit else dim])
			if not lit and _state_of(o, id) != "":
				errors.append("%s: dim item %s is in state '%s'" % [tag, id, _state_of(o, id)])
		if (o["stage"] as PickupEventStage).swap_bar().pill().visible:
			errors.append("%s: the prompt shows in the preview" % tag)
		# The dim is read from `swap.dim_preview`, not from `dim_pick`.
		var moved: Dictionary = snap.duplicate(true)
		(((moved["data"] as Dictionary)["pointer_look"] as Dictionary)["swap"] as Dictionary)["dim_preview"] = 0.2
		_publish(o, moved)
		var dim_id := _id_with(modes, "dim")
		if dim_id.is_empty() or absf(float(_look_of(o, dim_id)["alpha"]) - 0.2) > 0.001:
			errors.append("%s: a changed swap.dim_preview (0.2) gave alpha %s for '%s'" % [tag, _look_of(o, dim_id)["alpha"] if not dim_id.is_empty() else "none", dim_id])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_preview_leave() -> Dictionary:
	var errors: Array = []
	for pair: Array in _PREVIEW_VARIANTS:
		var tag := str(pair[1])
		var o := _preview_open(pair)
		if o.has("error"):
			errors.append("%s: %s" % [tag, o["error"]])
			continue
		var snap: Dictionary = o["snap"]
		var modes := PickupSwapPlan.modes(snap)
		var incoming := _id_with(modes, "incoming")
		var dropped := _id_with(modes, "dropped")
		var find_name := ""
		for f: Dictionary in (snap["data"] as Dictionary)["finds"]:
			if str(f["find_id"]) == incoming:
				find_name = ItemUiText.display_name(f)
		var pack_name := ""
		for slot: Dictionary in ((snap["data"] as Dictionary)["pack"] as Dictionary)["slots"]:
			if str(slot["id"]) == dropped:
				pack_name = ItemUiText.display_name(slot)
		var idle: Dictionary = snap.duplicate(true)
		_to_idle(idle)
		_publish(o, idle)
		if _state_of(o, incoming) != "" or _shown_name(o, incoming) != find_name or _state_of(o, dropped) != "" or _shown_name(o, dropped) != pack_name:
			errors.append("%s: after the preview the find shows '%s' (%s), wanted '%s'; the pack tile shows '%s' (%s), wanted '%s'" % [tag, _shown_name(o, incoming),
				_state_of(o, incoming), find_name, _shown_name(o, dropped), _state_of(o, dropped), pack_name])
		for id: String in modes["items"]:
			if absf(float(_look_of(o, id)["alpha"]) - 1.0) > 0.001:
				errors.append("%s: item %s still dims after the preview" % [tag, id])
		var bar := (o["stage"] as PickupEventStage).swap_bar()
		bar.confirm_button().pressed.emit()
		bar.keep_button().pressed.emit()
		if bar.confirm_bar().visible or not (o["sent"] as Array).is_empty():
			errors.append("%s: after the preview the confirm bar shows (%s) or a button sent %s" % [tag, bar.confirm_bar().visible, o["sent"]])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_preview_bar() -> Dictionary:
	var o := _preview_open(_PREVIEW_VARIANTS[0])
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	var snap: Dictionary = o["snap"]
	var bar := (o["stage"] as PickupEventStage).swap_bar()
	var panel := bar.confirm_bar()
	var confirm := bar.confirm_button()
	var keep := bar.keep_button()
	var actions: Dictionary = snap["actions"]
	if not panel.visible or str((actions.get("cta.confirm", {}) as Dictionary).get("type", "")) != "pickup.swap.confirm" or str((actions.get("back", {}) as Dictionary).get("type", "")) != "pickup.swap.cancel":
		errors.append("premise: bar visible %s, actions %s" % [panel.visible, actions.keys()])
	const ACTION := "res://ui/components/ItemActionButton.tscn"
	if confirm.scene_file_path != ACTION or keep.scene_file_path != ACTION:
		errors.append("the buttons come from '%s' and '%s', wanted the shared %s" % [confirm.scene_file_path, keep.scene_file_path, ACTION])
	if panel.theme_type_variation != &"PickupBar" or (panel.get_node("%Buttons") as HBoxContainer).get_theme_constant("separation") != 8:
		errors.append("the bar is %s with separation %s, wanted PickupBar and 8" % [panel.theme_type_variation, (panel.get_node("%Buttons") as HBoxContainer).get_theme_constant("separation")])
	if confirm.text != PickupUiText.line("btn.swap_confirm") or confirm.theme_type_variation != &"ItemButtonGold" or confirm.custom_minimum_size.y != 56.0:
		errors.append("the confirm button is '%s', %s, min height %s" % [confirm.text, confirm.theme_type_variation, confirm.custom_minimum_size.y])
	if keep.text != PickupUiText.line("btn.keep") or keep.theme_type_variation != &"ItemButtonOutline" or keep.get_combined_minimum_size().y != 48.0:
		errors.append("the keep button is '%s', %s, min height %s" % [keep.text, keep.theme_type_variation, keep.get_combined_minimum_size().y])
	if confirm.is_blocked() or keep.is_blocked():
		errors.append("a button of the bar is blocked")
	# The screen reader name carries both item names: give up the dropped one, take the incoming one.
	var give := ItemUiText.display_name((PickupSwapPlan.ghosts(snap)[0] as Dictionary)["item"])
	var take := ItemUiText.display_name(PickupSwapPlan.pack_ghost(snap)["item"])
	if give.is_empty() or take.is_empty() or give == take:
		errors.append("premise: give '%s', take '%s'" % [give, take])
	if "accessibility_name" in confirm and str(confirm.get("accessibility_name")) != PickupUiText.swap_confirm_label(give, take):
		errors.append("the confirm name is '%s', wanted '%s'" % [confirm.get("accessibility_name"), PickupUiText.swap_confirm_label(give, take)])
	var want_confirm: Dictionary = actions["cta.confirm"]
	var want_back: Dictionary = actions["back"]
	confirm.pressed.emit()
	if (o["sent"] as Array) != [want_confirm]:
		errors.append("Confirm sent %s, wanted exactly %s" % [o["sent"], want_confirm])
	o["sent"].clear()
	keep.pressed.emit()
	if (o["sent"] as Array) != [want_back]:
		errors.append("Keep sent %s, wanted exactly %s" % [o["sent"], want_back])
	# The board's Back control and Esc send the same `back` in the preview.
	o["sent"].clear()
	var back := (o["combat"] as CombatBoardScreen).get_node("%BackButton") as Button
	if not back.visible:
		errors.append("the board Back control is hidden in the preview")
	back.pressed.emit()
	_key(o, KEY_ESCAPE)
	if (o["sent"] as Array) != [want_back, want_back]:
		errors.append("Back and Esc sent %s, wanted the back action twice" % [o["sent"]])
	return _done(o, errors)


static func _t_choice_bar() -> Dictionary:
	var errors: Array = []
	var bar := (load("res://ui/screens/combat/PickupSwapBar.tscn") as PackedScene).instantiate() as PickupSwapBar
	var host := Control.new()
	host.add_child(bar)
	if not _mount_host(host):
		host.free()
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	const CHOICE := "res://ui/screens/combat/PickupChoiceBar.tscn"
	var panel := bar.confirm_bar()
	if panel.scene_file_path != CHOICE:
		errors.append("the confirm bar comes from '%s', wanted the shared %s" % [panel.scene_file_path, CHOICE])
	if panel.line_label().visible or panel.line_label().get_parent().get_child(0) != panel.line_label():
		errors.append("the line of the confirm bar shows with no text, or is not above the buttons")
	panel.setup({ "line_text": "Leave these behind?" })
	if not panel.line_label().visible or panel.line_label().text != "Leave these behind?":
		errors.append("the line shows '%s' (visible %s) after it was set" % [panel.line_label().text, panel.line_label().visible])
	panel.setup({ "line_text": "" })
	if panel.line_label().visible:
		errors.append("the line still shows after it was set empty")
	var seen: Array = []
	panel.primary_pressed.connect(func() -> void: seen.append("primary"))
	panel.secondary_pressed.connect(func() -> void: seen.append("secondary"))
	panel.primary_button().pressed.emit()
	panel.secondary_button().pressed.emit()
	if seen != ["primary", "secondary"]:
		errors.append("the two signals sent %s" % [seen])
	host.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_preview_place() -> Dictionary:
	var o := _preview_open(_PREVIEW_VARIANTS[0])
	if o.has("error"):
		return _fail(o)
	var errors: Array = []
	var combat := o["combat"] as CombatBoardScreen
	var panel := (o["stage"] as PickupEventStage).swap_bar().confirm_bar()
	var controls := (o["stage"] as PickupEventStage).controls()
	for profile: StringName in [&"standard", &"compact"]:
		combat.set_layout({ "profile": profile, "safe_insets": Vector4.ZERO, "logical_size": Vector2(1280, 720) })
		combat.call("_place_pickup_strip")
		var strip := _stripof(o).get_global_rect()
		var rect := panel.get_global_rect()
		var echo_top := float(combat.call("_echo_bar_top"))
		var view := (o["vp"] as SubViewport).size
		if absf(rect.position.x - (strip.end.x + PickupSwapBar.STRIP_GAP)) > 0.5 or absf(rect.end.y - strip.end.y) > 0.5:
			errors.append("%s: the bar is %s, the strip %s: wanted its left %s right of the strip and its bottom on the strip's" % [profile, rect, strip, PickupSwapBar.STRIP_GAP])
		if not is_nan(echo_top) and rect.end.y > echo_top - PickupPackStrip.GAP_ABOVE_BAR + 0.5:
			errors.append("%s: the bar bottom %s is under the EchoBar gap (EchoBar top %s)" % [profile, rect.end.y, echo_top])
		if rect.end.x > float(view.x) - 16.0 or rect.position.y < 0.0:
			errors.append("%s: the bar %s leaves the %s frame or its 16 unit margin" % [profile, rect, view])
	# Core gives neither Skip nor Continue in the preview, so the bar and the controls never share the screen.
	if controls.is_shown():
		errors.append("the controls show in the swap preview (core gives no skip or continue there)")
	return _done(o, errors)


static func _t_controls_look() -> Dictionary:
	var o := _open("many", "intro", "")
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var plan := stage.plan()
	if not bool(plan.get("valid", false)):
		return _done(o, ["the real intro snapshot gave no plan"])
	var look: Dictionary = plan["buttons_look"]
	var controls := stage.controls()
	var skip := controls.skip_button()
	var cont := controls.continue_button()
	var sent: Array = o["sent"]
	var errors: Array = []
	if skip.visible or cont.visible:
		errors.append("a control shows at the start of the intro (Skip fades in from %s s)" % look["skip_in_from"])
	var mid := (float(look["skip_in_from"]) + float(look["skip_in_to"])) * 0.5
	stage.advance(mid)
	var want := float(PickupEventPlan.frame_at(plan, mid)["skip_o"])
	if want <= 0.0 or want >= 1.0 or not skip.visible or absf(skip.modulate.a - want) > 0.001 or cont.visible:
		errors.append("mid fade-in: Skip visible %s at %s, wanted %s; Continue visible %s" % [skip.visible, skip.modulate.a, want, cont.visible])
	stage.advance(float(look["skip_in_to"]) - mid)
	if not skip.visible or absf(skip.modulate.a - 1.0) > 0.001 or cont.visible:
		errors.append("after the fade-in: Skip %s at %s, Continue visible %s" % [skip.visible, skip.modulate.a, cont.visible])
	skip.pressed.emit()
	if sent != [((o["snap"] as Dictionary)["actions"] as Dictionary)["overlay.skip"]]:
		errors.append("Skip sent %s, wanted the snapshot's overlay.skip" % [sent])
	# The cross-fade at the end of the intro follows the frame.
	var total := float(plan["total"])
	var at := total - float(look["skip_out_len"]) * 0.5
	stage.advance(at - stage.clock_time())
	var frame := PickupEventPlan.frame_at(plan, at)
	if absf(skip.modulate.a - float(frame["skip_o"])) > 0.001 or absf(cont.modulate.a - float(frame["cont_o"])) > 0.001 or not skip.visible or not cont.visible:
		errors.append("cross-fade at %s: Skip %s/%s, Continue %s/%s, wanted %s/%s" % [at, skip.visible, skip.modulate.a, cont.visible, cont.modulate.a, frame["skip_o"], frame["cont_o"]])
	stage.advance(total)
	if skip.visible or not cont.visible or absf(cont.modulate.a - 1.0) > 0.001:
		errors.append("at the end of the intro: Skip visible %s, Continue %s at %s" % [skip.visible, cont.visible, cont.modulate.a])
	cont.pressed.emit()
	if sent.size() != 1:
		errors.append("Continue sent an action in the intro: %s" % [sent])
	if cont.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		errors.append("the fading Continue takes the mouse in the intro")
	return _done(o, errors)


static func _t_controls_arm() -> Dictionary:
	var o := _open("many", "idle", "")
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var snap: Dictionary = o["snap"]
	var arm := float(PickupEventPlan.build(snap)["buttons_look"]["cont_arm_len"])
	var controls := stage.controls()
	var cont := controls.continue_button()
	var sent: Array = o["sent"]
	var errors: Array = []
	# This test is about the guard alone: with no leave prompt a press that passes the guard closes the event and sends the Continue.
	(snap["data"] as Dictionary)["confirm_leave_items"] = false
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(snap)
	if arm <= 0.1:
		errors.append("the look has no usable cont_arm_len (%s)" % arm)
	if not cont.visible or controls.skip_button().visible or absf(cont.modulate.a - 1.0) > 0.001:
		errors.append("idle must show Continue only, at full opacity")
	cont.pressed.emit()
	controls.advance(arm - 0.05)
	cont.pressed.emit()
	if not sent.is_empty():
		errors.append("Continue sent %s before its guard of %s s ended" % [sent, arm])
	# A repeat snapshot of the same idle must not start the guard again.
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(snap)
	controls.advance(0.06)
	cont.pressed.emit()
	if not sent.is_empty() or not stage.is_closing():
		errors.append("a press after the guard must start the close and send nothing yet (sent %s, closing %s)" % [sent, stage.is_closing()])
	stage.advance_close(10.0)
	if sent != [(snap["actions"] as Dictionary)["cta.continue"]]:
		errors.append("after the guard Continue sent %s, wanted the snapshot's cta.continue" % [sent])
	return _done(o, errors)


## The intro clock end sends the snapshot's own `overlay.skip`: core leaves `intro` only on `pickup.skip`.
static func _t_end_sends_once() -> Dictionary:
	var o := _open("many", "intro", "")
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var snap: Dictionary = o["snap"]
	var sent: Array = o["sent"]
	var total := float(stage.plan().get("total", 0.0))
	var errors: Array = []
	if total <= 0.0:
		return _done(o, ["the real intro snapshot gave no plan"])
	stage.advance(total * 0.5)
	if not sent.is_empty():
		errors.append("sent %s before the intro ended" % [sent])
	stage.advance(total)
	var want: Dictionary = (snap["actions"] as Dictionary)["overlay.skip"]
	if sent != [want]:
		errors.append("the clock end sent %s, wanted the snapshot's own overlay.skip" % [sent])
	stage.advance(1.0)
	stage.call("_send_skip")
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(snap)
	stage.advance(1.0)
	if sent.size() != 1 or stage.is_clock_running():
		errors.append("a later tick, a direct second send or a repeated intro snapshot sent again: %d sends, clock running %s" % [sent.size(), stage.is_clock_running()])
	return _done(o, errors)


static func _t_end_sends_nothing() -> Dictionary:
	var errors: Array = []
	# A Skip press whose reply has not come yet: the end of the clock must not send a second one.
	var pressed := _open("many", "intro", "")
	if pressed.has("error"):
		return _fail(pressed)
	var stage: PickupEventStage = pressed["stage"]
	var look: Dictionary = stage.plan()["buttons_look"]
	var total := float(stage.plan()["total"])
	stage.advance(float(look["skip_in_to"]))
	stage.controls().skip_button().pressed.emit()
	stage.advance(total)
	if (pressed["sent"] as Array).size() != 1:
		errors.append("press then clock end sent %d actions, wanted the one press" % (pressed["sent"] as Array).size())
	_done(pressed, [])
	# The phase leaves `intro` (the snapshot keeps its actions on purpose): the pending send is cancelled.
	var flipped := _open("many", "intro", "")
	var flip_stage: PickupEventStage = flipped["stage"]
	var idle: Dictionary = (flipped["snap"] as Dictionary).duplicate(true)
	(idle["data"] as Dictionary)["phase"] = "idle"
	flip_stage.advance(float(flip_stage.plan()["total"]) * 0.5)
	((flipped["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(idle)
	flip_stage.advance(float(flip_stage.plan()["total"]))
	if not (flipped["sent"] as Array).is_empty():
		errors.append("a phase change before the end still sent %s" % [flipped["sent"]])
	_done(flipped, [])
	# No `overlay.skip` in the snapshot: nothing to send, and nothing is built by hand.
	var bare := _open("many", "intro", "")
	var bare_stage: PickupEventStage = bare["stage"]
	var no_skip: Dictionary = (bare["snap"] as Dictionary).duplicate(true)
	(no_skip["actions"] as Dictionary).erase("overlay.skip")
	((bare["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(no_skip)
	bare_stage.advance(float(bare_stage.plan()["total"]))
	if not (bare["sent"] as Array).is_empty():
		errors.append("sent %s without overlay.skip in the snapshot" % [bare["sent"]])
	return _done(bare, errors)


## No clock, no send: a reload that starts in idle, and an intro with no plan (Skip shows at once and the player presses it).
static func _t_end_no_clock() -> Dictionary:
	var errors: Array = []
	var reload := _open("many", "idle", "")
	if reload.has("error"):
		return _fail(reload)
	var reload_stage: PickupEventStage = reload["stage"]
	reload_stage.advance(1000.0)
	reload_stage.call("_send_skip")
	if reload_stage.is_clock_running() or not (reload["sent"] as Array).is_empty():
		errors.append("a reload in idle ran a clock or sent %s" % [reload["sent"]])
	_done(reload, [])
	var snap := PickupUiHostTests._pickup("sit_a", 1, "intro")
	var fx := PickupUiHostTests._mount(snap)
	if fx.is_empty():
		return { "ok": false, "error": "mount failed" }
	var sent: Array = []
	(fx["combat"] as CombatBoardScreen).action_requested.connect(func(a: Dictionary) -> void: sent.append(a))
	var stage := PickupUiHostTests._stage(fx)
	if bool(stage.plan().get("valid", false)):
		errors.append("the hand-built intro was meant to have no plan")
	stage.advance(1000.0)
	if stage.is_clock_running() or not sent.is_empty():
		errors.append("an intro with no plan ran a clock or sent %s" % [sent])
	PickupUiHostTests._free(fx)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_end_rearms() -> Dictionary:
	var o := _open("many", "intro", "")
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var sent: Array = o["sent"]
	var errors: Array = []
	stage.advance(float(stage.plan()["total"]))
	var next: Dictionary = (o["snap"] as Dictionary).duplicate(true)
	var data: Dictionary = next["data"]
	data["run_count"] = int(data.get("run_count", 0)) + 1
	# A marker only the snapshot's own action has: a hand-built action would lack it.
	((next["actions"] as Dictionary)["overlay.skip"] as Dictionary)["marker"] = "second event"
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot(next)
	if not stage.is_clock_running():
		errors.append("a new event identity did not start the clock")
	stage.advance(float(stage.plan()["total"]))
	if sent.size() != 2 or sent[1] != (next["actions"] as Dictionary)["overlay.skip"]:
		errors.append("the second event sent %s, wanted its own overlay.skip as the second action" % [sent])
	return _done(o, errors)


# ── Leave prompt (U9 step 4) ────────────────────────────────────────────────

## `many` in idle with the default Directive: the swap is on offer and the Directive asks, so a Continue press shows the prompt. The Continue guard is over.
static func _leave_open_event() -> Dictionary:
	var o := _open("many", "idle", "")
	if o.has("error"):
		return o
	var data: Dictionary = (o["snap"] as Dictionary)["data"]
	if not PickupLeaveRules.needs_prompt(data, false):
		PickupUiHostTests._free(o["fx"])
		return { "error": "premise: the real many/idle snapshot does not need the prompt (confirm_leave_items %s, swap %s)" % [data.get("confirm_leave_items"), data.get("swap")] }
	(o["stage"] as PickupEventStage).controls().advance(1.0)
	return o


static func _continue_action(o: Dictionary) -> Dictionary:
	return ((o["snap"] as Dictionary)["actions"] as Dictionary)["cta.continue"]


static func _t_leave_rule() -> Dictionary:
	var errors: Array = []
	var base := { "phase": "idle", "confirm_leave_items": true, "swap": { "offered": true } }
	var cases: Array = [
		["Scout Carefully, swap on offer", base, false, true],
		["asked once already", base, true, false],
		["Seek Signs (the Directive does not ask)", _with(base, "confirm_leave_items", false), false, false],
		["no confirm_leave_items key", _without(base, "confirm_leave_items"), false, false],
		["swap not offered (frozen chooser, spent swap, pack with room, nothing left, all twins)", _with(base, "swap", { "offered": false }), false, false],
		["no swap key", _without(base, "swap"), false, false],
		["phase intro", _with(base, "phase", "intro"), false, false],
		["phase swap_pick", _with(base, "phase", "swap_pick"), false, false],
		["phase swap_preview", _with(base, "phase", "swap_preview"), false, false],
	]
	for c: Array in cases:
		var got := PickupLeaveRules.needs_prompt(c[1] as Dictionary, bool(c[2]))
		if got != bool(c[3]):
			errors.append("%s: %s, wanted %s" % [c[0], got, c[3]])
	# The real builder: many is the Scout case, near (room) and twins give no swap, intro is not idle.
	for real: Array in [["many", "idle", true], ["near", "idle", false], ["empty", "idle", false], ["twins", "idle", false], ["many", "intro", false]]:
		var snap := _snap(str(real[0]), str(real[1]), "")
		if snap.is_empty():
			errors.append("no real snapshot for %s" % [real])
			continue
		var got_real := PickupLeaveRules.needs_prompt(snap["data"] as Dictionary, false)
		if got_real != bool(real[2]):
			errors.append("real %s/%s: %s, wanted %s" % [real[0], real[1], got_real, real[2]])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _with(data: Dictionary, key: String, value: Variant) -> Dictionary:
	var copy := data.duplicate(true)
	copy[key] = value
	return copy


static func _without(data: Dictionary, key: String) -> Dictionary:
	var copy := data.duplicate(true)
	copy.erase(key)
	return copy


static func _t_leave_no_prompt() -> Dictionary:
	# `near`: the pack has room, core offers no swap, so the rule is false whatever the Directive says.
	var o := _open("near", "idle", "")
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var errors: Array = []
	stage.controls().advance(1.0)
	stage.controls().continue_button().pressed.emit()
	if stage.swap_bar().is_leave_shown() or stage.is_leave_open():
		errors.append("the prompt shows although the rule is false")
	if not stage.is_closing() or not (o["sent"] as Array).is_empty():
		errors.append("Continue without the prompt must close first and send nothing yet (closing %s, sent %s)" % [stage.is_closing(), o["sent"]])
	stage.advance_close(10.0)
	if o["sent"] != [_continue_action(o)]:
		errors.append("Continue sent %s, wanted the snapshot's cta.continue after the close" % [o["sent"]])
	return _done(o, errors)


static func _t_leave_opens() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var bar := stage.swap_bar()
	var errors: Array = []
	_select(o, "find", _first_find_id(o))
	if not stage.card().is_open():
		errors.append("premise: the card did not open")
	o["sent"].clear()
	stage.controls().continue_button().pressed.emit()
	if not (o["sent"] as Array).is_empty():
		errors.append("the prompt case sent %s, wanted nothing" % [o["sent"]])
	if not bar.is_leave_shown() or not bar.shield().visible or not stage.is_leave_open():
		errors.append("the prompt or its shield does not show")
	if bar.leave_bar().line_label().text != PickupUiText.line("leave.prompt") or not bar.leave_bar().line_label().visible:
		errors.append("the prompt line is '%s'" % bar.leave_bar().line_label().text)
	if bar.leave_bar().primary_button().text != PickupUiText.line("btn.stay") or bar.leave_bar().secondary_button().text != PickupUiText.line("btn.leave"):
		errors.append("the buttons read '%s' and '%s'" % [bar.leave_bar().primary_button().text, bar.leave_bar().secondary_button().text])
	if stage.controls().continue_button().visible:
		errors.append("Continue still shows under the prompt")
	if stage.card().is_open():
		errors.append("the details card is still open when the prompt shows")
	if bar.confirm_bar().visible:
		errors.append("the confirm bar shows with the prompt")
	return _done(o, errors)


static func _t_leave_stay() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var cont := stage.controls().continue_button()
	var errors: Array = []
	cont.pressed.emit()
	stage.swap_bar().leave_bar().primary_button().pressed.emit()
	if not (o["sent"] as Array).is_empty():
		errors.append("Stay sent %s, wanted nothing" % [o["sent"]])
	if stage.swap_bar().is_leave_shown() or stage.swap_bar().shield().visible or stage.is_leave_open():
		errors.append("the prompt or the shield stays after Stay")
	if not cont.visible:
		errors.append("Continue does not come back after Stay")
	cont.pressed.emit()
	stage.advance_close(10.0)
	if o["sent"] != [_continue_action(o)] or stage.swap_bar().is_leave_shown():
		errors.append("the second Continue sent %s (prompt %s), wanted the snapshot's cta.continue after the close" % [o["sent"], stage.swap_bar().is_leave_shown()])
	return _done(o, errors)


static func _t_leave_leave() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var errors: Array = []
	stage.controls().continue_button().pressed.emit()
	stage.swap_bar().leave_bar().secondary_button().pressed.emit()
	if not (o["sent"] as Array).is_empty() or not stage.is_closing():
		errors.append("Leave must close first and send nothing yet (closing %s, sent %s)" % [stage.is_closing(), o["sent"]])
	stage.advance_close(10.0)
	if o["sent"] != [_continue_action(o)]:
		errors.append("Leave sent %s, wanted exactly the snapshot's cta.continue" % [o["sent"]])
	if stage.swap_bar().is_leave_shown() or stage.swap_bar().shield().visible:
		errors.append("the prompt or the shield stays after Leave")
	return _done(o, errors)


## Every way a press can reach the event while the prompt shows. Each case gets its own event: the prompt asks once.
static func _t_leave_taps() -> Dictionary:
	var errors: Array = []
	for how: String in ["a real click on the open board", "a real click on a find", "a real click on a pack tile", "the board tap", "the strip signal"]:
		var o := _leave_open_event()
		if o.has("error"):
			return _fail(o)
		var stage: PickupEventStage = o["stage"]
		var combat: CombatBoardScreen = o["combat"]
		var vp := o["vp"] as SubViewport
		var find_at: Vector2 = (o["layer"] as PickupFindsLayer).screen_centers()[0]
		var slot_id := str((((o["snap"] as Dictionary)["data"] as Dictionary)["pack"] as Dictionary)["slots"][0]["id"])
		stage.controls().continue_button().pressed.emit()
		o["sent"].clear()
		match how:
			"a real click on the open board":
				_click(o, Vector2(float(vp.size.x) * 0.5, float(vp.size.y) * 0.12))
			"a real click on a find":
				_click(o, find_at)
			"a real click on a pack tile":
				_click(o, _stripof(o).slot_global_center(0))
			"the board tap":
				combat.call("_on_pickup_tap", find_at)
			_:
				_stripof(o).pack_chosen.emit(slot_id)
		if not (o["sent"] as Array).is_empty():
			errors.append("%s sent %s, wanted nothing" % [how, o["sent"]])
		if stage.is_leave_open() or stage.swap_bar().is_leave_shown() or not stage.controls().continue_button().visible:
			errors.append("%s did not count as Stay (open %s, Continue %s)" % [how, stage.is_leave_open(), stage.controls().continue_button().visible])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## The realistic click: the mouse event and its touch twin, press pair then release pair. Stay comes on the release; nothing reaches the board, a find or a tile.
static func _t_leave_pair() -> Dictionary:
	var errors: Array = []
	for how: String in ["the open board", "a find", "a pack tile", "the open board with a selection made before Continue"]:
		var o := _leave_open_event()
		if o.has("error"):
			return _fail(o)
		var stage: PickupEventStage = o["stage"]
		var vp := o["vp"] as SubViewport
		var point := Vector2(float(vp.size.x) * 0.5, float(vp.size.y) * 0.12)
		if how == "a find":
			point = (o["layer"] as PickupFindsLayer).screen_centers()[0]
		elif how == "a pack tile":
			point = _stripof(o).slot_global_center(0)
		var selected := how.contains("selection")
		if selected:
			_select(o, "find", _first_find_id(o))
		var chosen := [0]
		_stripof(o).pack_chosen.connect(func(_id: String) -> void: chosen[0] += 1)
		stage.controls().continue_button().pressed.emit()
		o["sent"].clear()
		_click_pair(o, point, true)
		if not stage.is_leave_open() or not (o["sent"] as Array).is_empty():
			errors.append("%s: the press answered or sent (open %s, sent %s); Stay comes on the release" % [how, stage.is_leave_open(), o["sent"]])
		_click_pair(o, point, false)
		var want: Array = [PickupHitRules.close_action()] if selected else []
		if stage.is_leave_open() or stage.swap_bar().is_leave_shown() or not stage.controls().continue_button().visible:
			errors.append("%s: the click did not answer Stay (open %s)" % [how, stage.is_leave_open()])
		if o["sent"] != want or chosen[0] != 0 or not _selects(o["sent"]).filter(func(a: Dictionary) -> bool: return not (a["payload"] as Dictionary).is_empty()).is_empty():
			errors.append("%s: sent %s with %d pack_chosen, wanted %s and nothing else" % [how, o["sent"], chosen[0], want])
		if stage.card().is_open() or stage.is_closing():
			errors.append("%s: a card opened or the event closed" % how)
		if not stage.swap_bar().shield().visible:
			errors.append("%s: the shield went down before the twin of the release was taken" % how)
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## The shield takes a tap as Stay, never a drag or a pinch. Events go straight to the shield signal: a headless viewport does not carry a drag.
static func _t_leave_drag() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var shield := stage.swap_bar().shield()
	var errors: Array = []
	stage.controls().continue_button().pressed.emit()
	o["sent"].clear()
	var start := Vector2(200.0, 200.0)
	var far := start + Vector2(BoardPointerTracker.DRAG_THRESHOLD + 4.0, 0.0)
	var near := start + Vector2(BoardPointerTracker.DRAG_THRESHOLD - 4.0, 0.0)
	var mouse_button := func(at: Vector2, pressed: bool) -> void:
		var ev := InputEventMouseButton.new()
		ev.position = at
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev.pressed = pressed
		shield.gui_input.emit(ev)
	var mouse_move := func(at: Vector2) -> void:
		var ev := InputEventMouseMotion.new()
		ev.position = at
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		shield.gui_input.emit(ev)
	var touch := func(index: int, at: Vector2, pressed: bool) -> void:
		var ev := InputEventScreenTouch.new()
		ev.index = index
		ev.position = at
		ev.pressed = pressed
		shield.gui_input.emit(ev)
	var touch_move := func(index: int, at: Vector2) -> void:
		var ev := InputEventScreenDrag.new()
		ev.index = index
		ev.position = at
		shield.gui_input.emit(ev)
	mouse_button.call(start, true)
	mouse_move.call(far)
	mouse_button.call(far, false)
	if not stage.is_leave_open():
		errors.append("a mouse drag past the slop answered Stay")
	touch.call(0, start, true)
	touch_move.call(0, far)
	touch.call(0, far, false)
	if not stage.is_leave_open():
		errors.append("a touch drag past the slop answered Stay")
	touch.call(0, start, true)
	touch.call(1, start + Vector2(60.0, 0.0), true)
	touch.call(1, start + Vector2(60.0, 0.0), false)
	touch.call(0, start, false)
	if not stage.is_leave_open():
		errors.append("a pinch answered Stay")
	mouse_button.call(start, true)
	touch.call(0, start, true)
	mouse_move.call(near)
	touch.call(0, near, false)
	mouse_button.call(near, false)
	if stage.is_leave_open() or not (o["sent"] as Array).is_empty():
		errors.append("a tap that wobbled inside the slop did not answer Stay (open %s, sent %s)" % [stage.is_leave_open(), o["sent"]])
	return _done(o, errors)


## Stay with an item selected before Continue sends one `pickup.select` with no id; with nothing selected it sends nothing; Leave never sends it.
static func _t_leave_stay_clears() -> Dictionary:
	var errors: Array = []
	for how: String in ["stay_selected", "stay_nothing", "leave_selected"]:
		var o := _leave_open_event()
		if o.has("error"):
			return _fail(o)
		var stage: PickupEventStage = o["stage"]
		if how != "stay_nothing":
			_select(o, "find", _first_find_id(o))
		stage.controls().continue_button().pressed.emit()
		o["sent"].clear()
		if how == "leave_selected":
			stage.swap_bar().leave_bar().secondary_button().pressed.emit()
			if not (o["sent"] as Array).is_empty():
				errors.append("Leave sent %s before the close ended" % [o["sent"]])
			stage.advance_close(10.0)
			if o["sent"] != [_continue_action(o)]:
				errors.append("Leave with a selection sent %s, wanted only the snapshot's cta.continue" % [o["sent"]])
		else:
			stage.swap_bar().leave_bar().primary_button().pressed.emit()
			var want: Array = [PickupHitRules.close_action()] if how == "stay_selected" else []
			if o["sent"] != want:
				errors.append("%s: Stay sent %s, wanted %s" % [how, o["sent"], want])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_leave_tooltip() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var errors: Array = []
	(_stripof(o).get_node("%SwapToken") as PanelContainer).mouse_entered.emit()
	if not stage.tooltip().is_open():
		errors.append("premise: the token tooltip did not open")
	stage.controls().continue_button().pressed.emit()
	if not stage.is_leave_open() or stage.tooltip().is_open():
		errors.append("the tooltip stays up under the leave prompt (prompt %s, tooltip %s)" % [stage.is_leave_open(), stage.tooltip().is_open()])
	return _done(o, errors)


## The hand cursor never shows over a find while the prompt shows or the event closes (the trade is checked in `_t_trade_scene`).
static func _t_cursor_locked() -> Dictionary:
	var errors: Array = []
	for how: String in ["the leave prompt", "the close"]:
		var o := _leave_open_event()
		if o.has("error"):
			return _fail(o)
		var stage: PickupEventStage = o["stage"]
		var combat: CombatBoardScreen = o["combat"]
		var at: Vector2 = (o["layer"] as PickupFindsLayer).screen_centers()[0]
		if int(combat.call("_pickup_find_at", at)) < 0:
			errors.append("premise: no selectable find under the first mark")
		stage.controls().continue_button().pressed.emit()
		if how == "the close":
			stage.swap_bar().leave_bar().secondary_button().pressed.emit()
		if not (stage.is_leave_open() if how == "the leave prompt" else stage.is_closing()):
			errors.append("premise: %s is not on" % how)
		var hover := InputEventMouseMotion.new()
		hover.position = at
		hover.global_position = at
		combat.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		combat._gui_input(hover)
		if combat.mouse_default_cursor_shape != Control.CURSOR_ARROW:
			errors.append("the hand shows over a find during %s" % how)
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## The Continue guard arms at the flip from the intro, not only at a reload that starts in idle.
static func _t_controls_arm_flip() -> Dictionary:
	var o := _open("many", "intro", "")
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var idle := _snap("many", "idle", "")
	var arm := float(PickupEventPlan.build(idle)["buttons_look"]["cont_arm_len"])
	(idle["data"] as Dictionary)["confirm_leave_items"] = false
	var sent: Array = o["sent"]
	var errors: Array = []
	if arm <= 0.1:
		errors.append("premise: the look has no usable cont_arm_len (%s)" % arm)
	_publish(o, idle)
	var cont := stage.controls().continue_button()
	cont.pressed.emit()
	if stage.is_closing() or not sent.is_empty():
		errors.append("a Continue press right after the flip from the intro went through (closing %s, sent %s)" % [stage.is_closing(), sent])
	stage.controls().advance(arm + 0.01)
	cont.pressed.emit()
	if not stage.is_closing():
		errors.append("a Continue press after the guard did not start the close")
	return _done(o, errors)


static func _t_leave_bar() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var combat: CombatBoardScreen = o["combat"]
	var bar := stage.swap_bar()
	const CHOICE := "res://ui/screens/combat/PickupChoiceBar.tscn"
	var errors: Array = []
	if bar.leave_bar().scene_file_path != CHOICE or bar.confirm_bar().scene_file_path != CHOICE or bar.leave_bar() == bar.confirm_bar():
		errors.append("the prompt ('%s') and the confirm bar ('%s') must be two instances of %s" % [bar.leave_bar().scene_file_path, bar.confirm_bar().scene_file_path, CHOICE])
	var stay := bar.leave_bar().primary_button()
	var leave := bar.leave_bar().secondary_button()
	if stay.get_index() < leave.get_index() or bar.confirm_bar().primary_button().get_index() > bar.confirm_bar().secondary_button().get_index():
		errors.append("order: the prompt must end on Stay (gold) and the confirm bar keep its primary first")
	if stay.custom_minimum_size.y < 56.0 or leave.get_combined_minimum_size().y < 48.0 or leave.theme_type_variation != &"ItemButtonOutline":
		errors.append("Stay is %s, Leave %s (%s): wanted 56 gold and 48 outline" % [stay.custom_minimum_size, leave.get_combined_minimum_size(), leave.theme_type_variation])
	stage.controls().continue_button().pressed.emit()
	var view := (o["vp"] as SubViewport).size
	for profile: StringName in [&"standard", &"compact"]:
		combat.set_layout({ "profile": profile, "safe_insets": Vector4.ZERO, "logical_size": Vector2(1280, 720) })
		combat.call("_place_pickup_strip")
		var strip := _stripof(o).get_global_rect()
		var rect := bar.leave_bar().get_global_rect()
		var echo_top := float(combat.call("_echo_bar_top"))
		if absf(rect.position.x - (strip.end.x + PickupSwapBar.STRIP_GAP)) > 0.5 or absf(rect.end.y - strip.end.y) > 0.5:
			errors.append("%s: the prompt is %s, the strip %s: wanted its left %s right of the strip and its bottom on the strip's" % [profile, rect, strip, PickupSwapBar.STRIP_GAP])
		if rect.intersects(strip):
			errors.append("%s: the prompt %s overlaps the strip %s" % [profile, rect, strip])
		if not is_nan(echo_top) and rect.end.y > echo_top - PickupPackStrip.GAP_ABOVE_BAR + 0.5:
			errors.append("%s: the prompt bottom %s is under the EchoBar gap (EchoBar top %s)" % [profile, rect.end.y, echo_top])
		if rect.end.x > float(view.x) - 16.0 or rect.position.y < 0.0:
			errors.append("%s: the prompt %s leaves the %s frame or its 16 unit margin" % [profile, rect, view])
	var gap := (bar.leave_bar().get_node("Box/Buttons") as HBoxContainer).get_theme_constant("separation")
	if gap != 8:
		errors.append("the two buttons are %d apart, wanted 8" % gap)
	return _done(o, errors)


static func _t_leave_lifecycle() -> Dictionary:
	var errors: Array = []
	# A snapshot that is no longer idle hides the prompt.
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	stage.controls().continue_button().pressed.emit()
	var next := _snap("many", "idle", "swap_pick")
	if str((next.get("data", {}) as Dictionary).get("phase", "")) != "swap_pick":
		_done(o, [])
		return { "ok": false, "error": "premise: no real swap_pick snapshot" }
	_publish(o, next)
	if stage.is_leave_open() or stage.swap_bar().is_leave_shown() or stage.swap_bar().shield().visible:
		errors.append("a swap_pick snapshot leaves the prompt or the shield up")
	_done(o, [])
	# A new event asks again, a repeat of the same event does not.
	var again := _leave_open_event()
	var again_stage: PickupEventStage = again["stage"]
	again_stage.controls().continue_button().pressed.emit()
	again_stage.swap_bar().leave_bar().primary_button().pressed.emit()
	_publish(again, (again["snap"] as Dictionary).duplicate(true))
	again_stage.controls().continue_button().pressed.emit()
	again_stage.advance_close(10.0)
	if again["sent"] != [_continue_action(again)]:
		errors.append("after Stay and a repeat snapshot Continue sent %s, wanted the Continue after the close" % [again["sent"]])
	again["sent"].clear()
	var fresh: Dictionary = (again["snap"] as Dictionary).duplicate(true)
	(fresh["data"] as Dictionary)["run_count"] = int((fresh["data"] as Dictionary).get("run_count", 0)) + 1
	_publish(again, fresh)
	again_stage.controls().advance(1.0)
	again_stage.controls().continue_button().pressed.emit()
	if not again_stage.is_leave_open() or not (again["sent"] as Array).is_empty():
		errors.append("a new event did not ask again (open %s, sent %s)" % [again_stage.is_leave_open(), again["sent"]])
	# `clear` takes the prompt down and asks again at the next entry.
	again_stage.clear()
	if again_stage.is_leave_open() or again_stage.swap_bar().shield().visible or again_stage.swap_bar().is_leave_shown():
		errors.append("clear leaves the prompt or the shield up")
	again["sent"].clear()
	_publish(again, fresh)
	again_stage.controls().advance(1.0)
	again_stage.controls().continue_button().pressed.emit()
	if not again_stage.is_leave_open() or not (again["sent"] as Array).is_empty():
		errors.append("after clear the same event did not ask again (open %s, sent %s)" % [again_stage.is_leave_open(), again["sent"]])
	return _done(again, errors)


# ── Close (U9 step 5) ───────────────────────────────────────────────────────
# Continue, or Leave in the prompt, closes the event first (`PickupEventPlan.close_frame` on the stage's close clock); the snapshot's own `cta.continue` goes out when it ends.

static func _close_len(o: Dictionary) -> float:
	return float(PickupEventPlan.build(o["snap"] as Dictionary)["close_look"]["close_len"])


static func _bark_layer(o: Dictionary) -> BarkPopupLayer:
	return (o["combat"] as CombatBoardScreen).get("_bark_popup_layer") as BarkPopupLayer


static func _t_close_continue() -> Dictionary:
	# `near`: the pack has room, core offers no swap, so the Directive does not ask and Continue goes straight to the close.
	var o := _open("near", "idle", "")
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var sent: Array = o["sent"]
	var cont := stage.controls().continue_button()
	var errors: Array = []
	stage.controls().advance(1.0)
	var total := _close_len(o)
	cont.pressed.emit()
	if not stage.is_closing() or not sent.is_empty() or not stage.is_processing() or cont.visible or stage.is_leave_open():
		errors.append("the press must start the close with nothing sent, the clock running and Continue hidden (closing %s, sent %s, processing %s, Continue %s)" % [stage.is_closing(), sent, stage.is_processing(), cont.visible])
	if total <= 0.0 or absf(float(stage.close_plan()["total"]) - total) > 0.0001:
		errors.append("the close lasts %s, the config says close_len %s" % [stage.close_plan().get("total"), total])
	stage.advance_close(total * 0.5)
	if not sent.is_empty() or not stage.is_closing():
		errors.append("half way through the close: sent %s, closing %s; wanted nothing sent and still closing" % [sent, stage.is_closing()])
	cont.pressed.emit()
	stage.advance_close(total * 0.5 - 0.001)
	if not sent.is_empty():
		errors.append("the Continue went out before close_len: %s" % [sent])
	stage.advance_close(0.002)
	if sent != [_continue_action(o)]:
		errors.append("after close_len the board sent %s, wanted exactly the snapshot's own cta.continue" % [sent])
	if stage.is_closing() or not stage.is_closed() or stage.is_processing():
		errors.append("after the close: closing %s, closed %s, processing %s" % [stage.is_closing(), stage.is_closed(), stage.is_processing()])
	stage.advance_close(5.0)
	cont.pressed.emit()
	stage.advance_close(10.0)
	if sent.size() != 1 or stage.is_closing():
		errors.append("a later tick or press sent again or closed again: %s (closing %s)" % [sent, stage.is_closing()])
	return _done(o, errors)


static func _t_close_leave() -> Dictionary:
	var errors: Array = []
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	stage.controls().continue_button().pressed.emit()
	if stage.is_closing() or not stage.is_leave_open():
		errors.append("Continue with the rule must show the prompt and not close (closing %s)" % [stage.is_closing()])
	stage.swap_bar().leave_bar().primary_button().pressed.emit()
	if stage.is_closing() or not (o["sent"] as Array).is_empty():
		errors.append("Stay closed the event or sent %s" % [o["sent"]])
	stage.controls().continue_button().pressed.emit()
	if not stage.is_closing() or not (o["sent"] as Array).is_empty():
		errors.append("the second Continue (no more prompt) must close (closing %s, sent %s)" % [stage.is_closing(), o["sent"]])
	_done(o, [])
	var l := _leave_open_event()
	var ls: PickupEventStage = l["stage"]
	ls.controls().continue_button().pressed.emit()
	ls.swap_bar().leave_bar().secondary_button().pressed.emit()
	if not ls.is_closing() or ls.is_leave_open() or ls.swap_bar().is_leave_shown() or ls.swap_bar().shield().visible or ls.controls().continue_button().visible:
		errors.append("Leave must hide the prompt and Continue and start the close (closing %s)" % [ls.is_closing()])
	ls.advance_close(_close_len(l) + 0.01)
	if l["sent"] != [_continue_action(l)]:
		errors.append("Leave sent %s after the close, wanted the snapshot's cta.continue" % [l["sent"]])
	return _done(l, errors)


static func _t_close_inert() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var combat: CombatBoardScreen = o["combat"]
	var vp := o["vp"] as SubViewport
	var errors: Array = []
	var find_at: Vector2 = (o["layer"] as PickupFindsLayer).screen_centers()[0]
	var slot_id := str((((o["snap"] as Dictionary)["data"] as Dictionary)["pack"] as Dictionary)["slots"][0]["id"])
	stage.controls().continue_button().pressed.emit()
	stage.swap_bar().leave_bar().secondary_button().pressed.emit()
	var at := stage.close_time()
	stage.controls().continue_button().pressed.emit()
	stage.controls().skip_button().pressed.emit()
	_click(o, Vector2(float(vp.size.x) * 0.5, float(vp.size.y) * 0.12))
	_click(o, find_at)
	_click(o, _stripof(o).slot_global_center(0))
	combat.call("_on_pickup_tap", find_at)
	_stripof(o).pack_chosen.emit(slot_id)
	for code: int in [KEY_ESCAPE, KEY_TAB, KEY_ENTER, KEY_RIGHT]:
		_key(o, code as Key)
	if not (o["sent"] as Array).is_empty() or stage.card().is_open() or (o["layer"] as PickupFindsLayer).focus_index() != -1:
		errors.append("an input got through while the event closes: sent %s, card %s, focus %d" % [o["sent"], stage.card().is_open(), (o["layer"] as PickupFindsLayer).focus_index()])
	if not stage.is_closing() or stage.close_time() != at:
		errors.append("an ignored input changed the close (closing %s, time %s, was %s)" % [stage.is_closing(), stage.close_time(), at])
	stage.advance_close(_close_len(o) + 0.01)
	if o["sent"] != [_continue_action(o)]:
		errors.append("after the close the board sent %s, wanted the one cta.continue" % [o["sent"]])
	return _done(o, errors)


static func _t_close_reduced() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var layer: PickupFindsLayer = o["layer"]
	var errors: Array = []
	StopMarkMotion.reduced = true
	stage.controls().continue_button().pressed.emit()
	stage.swap_bar().leave_bar().secondary_button().pressed.emit()
	StopMarkMotion.reduced = false
	if o["sent"] != [_continue_action(o)]:
		errors.append("reduced motion sent %s at once, wanted exactly the snapshot's cta.continue" % [o["sent"]])
	if stage.is_closing() or not stage.is_closed() or stage.is_processing():
		errors.append("a cut left the clock running (closing %s, closed %s, processing %s)" % [stage.is_closing(), stage.is_closed(), stage.is_processing()])
	if _stripof(o).visible or stage.swap_bar().visible or stage.controls().visible or stage.card().is_open() or layer.visible:
		errors.append("the stage content shows after the cut (strip %s, bars %s, controls %s, finds %s)" % [_stripof(o).visible, stage.swap_bar().visible, stage.controls().visible, layer.visible])
	return _done(o, errors)


## The board side, on `many` (three finds left on the ground, the chooser steps out and holds one): the walk back, the fade of the finds and the bark, and the bare board at the end.
static func _t_close_board() -> Dictionary:
	var o := _leave_open_event()
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var combat: CombatBoardScreen = o["combat"]
	var layer: PickupFindsLayer = o["layer"]
	var bark := _bark_layer(o)
	var plan := PickupEventPlan.build(o["snap"] as Dictionary)
	var chooser := str(plan["chooser_id"])
	var errors: Array = []
	var had_bark := bark.has_popup(chooser)
	stage.controls().continue_button().pressed.emit()
	stage.swap_bar().leave_bar().secondary_button().pressed.emit()
	if not layer.visible or not stage.is_closing() or (plan["legs"] as Array).is_empty():
		_done(o, [])
		return { "ok": false, "error": "premise: no close, no finds on the ground or no chooser walk (closing %s, finds %s)" % [stage.is_closing(), layer.visible] }
	var total := _close_len(o)
	stage.advance_close(total * 0.25)
	var frame := PickupEventPlan.close_frame(stage.close_plan(), stage.close_time())
	if float(frame["items_alpha"]) >= 0.999 or float(frame["bark_alpha"]) >= 0.999 or not bool(frame["walk_started"]) or bool(frame["walk_done"]):
		errors.append("premise: a quarter in, the frame is not mid-close: %s" % [frame])
	if absf(layer.modulate.a - float(frame["items_alpha"])) > 0.001 or absf(layer.position.y - float(frame["items_sink"])) > 0.001:
		errors.append("the finds show alpha %s and sink %s, the frame says %s and %s" % [layer.modulate.a, layer.position.y, frame["items_alpha"], frame["items_sink"]])
	if absf(bark.modulate.a - float(frame["bark_alpha"])) > 0.001:
		errors.append("the bark shows alpha %s, the frame says %s" % [bark.modulate.a, frame["bark_alpha"]])
	var walk: Dictionary = stage.close_plan()["walk"]
	var back: Dictionary = {}
	for a_v: Variant in combat.get("_last_actors"):
		if str((a_v as Dictionary).get("id", "")) == chooser:
			back = a_v
	var row_cell: Dictionary = plan["chooser_cell"]
	if back.is_empty() or int((back["grid_pos"] as Dictionary)["col"]) != int(row_cell["col"]) or int((back["grid_pos"] as Dictionary)["row"]) != int(row_cell["row"]):
		errors.append("the chooser was not sent back to its row tile %s: %s" % [row_cell, back.get("grid_pos")])
	if absf(float(back.get("move_duration", 0.0)) - (float(walk["t1"]) - float(walk["t0"]))) > 0.0001 or absf(float(back.get("move_ease", -1.0)) - float(plan["walk_ease"])) > 0.0001:
		errors.append("the walk back takes %s with ease %s, wanted %s and %s" % [back.get("move_duration"), back.get("move_ease"), float(walk["t1"]) - float(walk["t0"]), plan["walk_ease"]])
	# A repeat of the idle snapshot in the middle of the close must not bring anything back.
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot((o["snap"] as Dictionary).duplicate(true))
	if not stage.is_closing() or absf(layer.modulate.a - float(frame["items_alpha"])) > 0.001 or not layer.visible or not _stripof(o).visible:
		errors.append("a repeat snapshot mid-close reset the picture (closing %s, alpha %s)" % [stage.is_closing(), layer.modulate.a])
	stage.advance_close(total)
	if layer.visible or absf(layer.modulate.a - 1.0) > 0.001 or absf(layer.position.y) > 0.001 or absf(bark.modulate.a - 1.0) > 0.001 or bark.has_popup(chooser):
		errors.append("the board is not bare after the close (finds %s, alpha %s, sink %s, bark %s, popup %s, had %s)" % [layer.visible, layer.modulate.a, layer.position.y, bark.modulate.a, bark.has_popup(chooser), had_bark])
	var after := PickupEventPlan.close_frame(stage.close_plan(), total)
	if not bool(after["done"]) or float(after["items_alpha"]) > 0.0001:
		errors.append("the frame at the end is not done: %s" % [after])
	# A repeat of the idle snapshot after the close shows nothing either.
	((o["fx"] as Dictionary)["realm"] as RealmShell).set_snapshot((o["snap"] as Dictionary).duplicate(true))
	if layer.visible or _stripof(o).visible:
		errors.append("a repeat snapshot after the close brought the finds (%s) or the strip (%s) back" % [layer.visible, _stripof(o).visible])
	return _done(o, errors)


## A snapshot that is not idle, a new event and `clear` each cut the close short: no late send, no stale look, no lock, no new node.
static func _t_close_cancel() -> Dictionary:
	var errors: Array = []
	for how: String in ["a swap_pick snapshot", "a new event", "clear"]:
		var o := _leave_open_event()
		if o.has("error"):
			return _fail(o)
		var stage: PickupEventStage = o["stage"]
		var layer: PickupFindsLayer = o["layer"]
		var ended: Array = []
		stage.close_ended.connect(func(completed: bool) -> void: ended.append(completed))
		var kids := stage.get_child_count()
		stage.controls().continue_button().pressed.emit()
		stage.swap_bar().leave_bar().secondary_button().pressed.emit()
		stage.advance_close(_close_len(o) * 0.4)
		if not stage.is_closing() or layer.modulate.a >= 0.999:
			errors.append("%s: premise: the close does not run (closing %s, alpha %s)" % [how, stage.is_closing(), layer.modulate.a])
		match how:
			"a swap_pick snapshot":
				var next := _snap("many", "idle", "swap_pick")
				if str((next.get("data", {}) as Dictionary).get("phase", "")) != "swap_pick":
					errors.append("premise: no real swap_pick snapshot")
				_publish(o, next)
			"a new event":
				var fresh: Dictionary = (o["snap"] as Dictionary).duplicate(true)
				(fresh["data"] as Dictionary)["run_count"] = int((fresh["data"] as Dictionary).get("run_count", 0)) + 1
				_publish(o, fresh)
			_:
				stage.clear()
		stage.advance_close(10.0)
		if not (o["sent"] as Array).is_empty():
			errors.append("%s: the cancelled close sent %s (never late)" % [how, o["sent"]])
		if stage.is_closing() or stage.is_closed() or stage.is_processing() or stage.absorb_tap() or ended != [false]:
			errors.append("%s: left a lock or a clock (closing %s, closed %s, processing %s, ended %s)" % [how, stage.is_closing(), stage.is_closed(), stage.is_processing(), ended])
		if absf(layer.modulate.a - 1.0) > 0.001 or absf(layer.position.y) > 0.001 or absf(_bark_layer(o).modulate.a - 1.0) > 0.001:
			errors.append("%s: the fade stays (finds alpha %s, sink %s, bark %s)" % [how, layer.modulate.a, layer.position.y, _bark_layer(o).modulate.a])
		if stage.get_child_count() != kids or not _stripof(o).visible or not stage.swap_bar().visible:
			errors.append("%s: the stage has %d children (was %d), strip %s" % [how, stage.get_child_count(), kids, _stripof(o).visible])
		if how == "a new event" and not stage.controls().continue_button().visible:
			errors.append("a new event does not show Continue again")
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_close_rearm() -> Dictionary:
	var o := _open("near", "idle", "")
	if o.has("error"):
		return _fail(o)
	var stage: PickupEventStage = o["stage"]
	var sent: Array = o["sent"]
	var errors: Array = []
	stage.controls().advance(1.0)
	stage.controls().continue_button().pressed.emit()
	stage.advance_close(10.0)
	if _stripof(o).visible or stage.swap_bar().visible or stage.controls().visible or stage.card().is_open():
		errors.append("the stage content shows after the close (strip %s, bars %s, controls %s)" % [_stripof(o).visible, stage.swap_bar().visible, stage.controls().visible])
	var next: Dictionary = (o["snap"] as Dictionary).duplicate(true)
	(next["data"] as Dictionary)["run_count"] = int((next["data"] as Dictionary).get("run_count", 0)) + 1
	# A marker only the snapshot's own action has: a hand-built action would lack it.
	((next["actions"] as Dictionary)["cta.continue"] as Dictionary)["marker"] = "second event"
	_publish(o, next)
	if stage.is_closed() or not _stripof(o).visible or not stage.controls().visible or not stage.controls().continue_button().visible:
		errors.append("a new event does not show the stage again (closed %s, strip %s, Continue %s)" % [stage.is_closed(), _stripof(o).visible, stage.controls().continue_button().visible])
	stage.controls().advance(1.0)
	stage.controls().continue_button().pressed.emit()
	if not stage.is_closing() or sent.size() != 1:
		errors.append("the second event did not close (closing %s, sent %d)" % [stage.is_closing(), sent.size()])
	stage.advance_close(10.0)
	if sent.size() != 2 or sent[1] != (next["actions"] as Dictionary)["cta.continue"]:
		errors.append("the second event sent %s, wanted its own cta.continue as the second action" % [sent])
	return _done(o, errors)


static func _t_controls_place() -> Dictionary:
	var o := _open("many", "idle", "")
	if o.has("error"):
		return _fail(o)
	var combat := o["combat"] as CombatBoardScreen
	var controls := (o["stage"] as PickupEventStage).controls()
	var view := (o["vp"] as SubViewport).size
	var errors: Array = []
	for layout_case: Array in [[&"standard", 0.0], [&"compact", 0.0], [&"standard", 20.0]]:
		var tag := "%s, right inset %s" % [layout_case[0], layout_case[1]]
		combat.set_layout({ "profile": layout_case[0], "safe_insets": Vector4(0.0, 0.0, float(layout_case[1]), 0.0), "logical_size": Vector2(1280, 720) })
		combat.call("_place_pickup_strip")
		var rect := controls.get_global_rect()
		var strip := _stripof(o).panel_global_rect()
		var echo_top := float(combat.call("_echo_bar_top"))
		if not controls.continue_button().visible:
			errors.append("%s: Continue is not shown in idle" % tag)
		if absf(rect.end.y - (echo_top - PickupPackStrip.GAP_ABOVE_BAR)) > 0.5 or absf(rect.end.y - strip.end.y) > 0.5:
			errors.append("%s: the controls %s are not on the strip's bottom line (%s, EchoBar top %s)" % [tag, rect, strip.end.y, echo_top])
		if absf(rect.end.x - (float(view.x) - PickupControls.MARGIN_RIGHT - float(layout_case[1]))) > 0.5:
			errors.append("%s: the controls %s are not %s plus the inset from the right edge" % [tag, rect, PickupControls.MARGIN_RIGHT])
		if rect.intersects(strip) or rect.end.y > echo_top:
			errors.append("%s: the controls %s overlap the strip %s or the EchoBar (top %s)" % [tag, rect, strip, echo_top])
		if rect.size.x < 96.0 or rect.size.y < 56.0:
			errors.append("%s: the controls are %s, under 96x56" % [tag, rect.size])
		var rects: Array = combat._pickup_obstacles("", true).map(func(d: Dictionary) -> Rect2: return d["rect"])
		if not rects.has(rect):
			errors.append("%s: the controls are no obstacle of the details card" % tag)
	return _done(o, errors)


static func _t_controls_swap() -> Dictionary:
	var errors: Array = []
	for variant: String in ["swap_pick", "swap_preview_find"]:
		var o := _open("many", "idle", variant)
		if o.has("error"):
			errors.append("%s: %s" % [variant, o["error"]])
			continue
		var controls := (o["stage"] as PickupEventStage).controls()
		if controls.is_shown():
			errors.append("%s: the controls show (Skip %s, Continue %s)" % [variant, controls.skip_button().visible, controls.continue_button().visible])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_preview_taps() -> Dictionary:
	var errors: Array = []
	for pair: Array in _PREVIEW_VARIANTS:
		var tag := str(pair[1])
		var o := _preview_open(pair)
		if o.has("error"):
			errors.append("%s: %s" % [tag, o["error"]])
			continue
		var modes := PickupSwapPlan.modes(o["snap"] as Dictionary)
		var ids: Array = (modes["items"] as Dictionary).keys()
		for id: String in ids:
			_click(o, _point_of(o, id))
		var view := (o["vp"] as SubViewport).size
		# Open board: the middle of the left edge, away from every mark and the strip.
		_click(o, Vector2(40.0, float(view.y) * 0.5))
		if not (o["sent"] as Array).is_empty():
			errors.append("%s: a tap on %d items and the open board sent %s" % [tag, ids.size(), o["sent"]])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


# ── Swap confirm (U8 step 7) ────────────────────────────────────────────────
# Real snapshots: the preview and the snapshot its own `cta.confirm` publishes, from one fight (`PickupRealBoard.stash`). The scene tests drive the trade clock
# by hand (`advance_trade`), so no frame passes and every value is exact.

## [scene, preview variant, what the dropped item is]: a held piece, and a find of this event.
const _TRADE_CASES: Array = [["many", "swap_preview_find", "held"], ["gathered", "swap_preview_gathered", "gathered"]]


## [preview, after] of one real fight, or []. The preview also replaces the cached open snapshot of its variant, so `_open` shows the same event.
static func _pair(kind: String, variant: String) -> Array:
	var key := "pair/%s/%s" % [kind, variant]
	if not _cache.has(key):
		var preview := PickupRealBoard.snapshot(kind, "idle", variant, "")
		var next: Array = PickupRealBoard.stash.duplicate(true)
		_cache[key] = [preview, next[0]] if not preview.is_empty() and not next.is_empty() else []
	var pair: Array = (_cache[key] as Array).duplicate(true)
	if not pair.is_empty():
		_cache["%s/idle/%s" % [kind, variant]] = (pair[0] as Dictionary).duplicate(true)
	return pair


## `finds[].tile` of a find id in a snapshot, or {}.
static func _tile_in(snap: Dictionary, find_id: String) -> Dictionary:
	for f: Dictionary in (snap["data"] as Dictionary)["finds"]:
		if str(f["find_id"]) == find_id:
			return f["tile"]
	return {}


## The middle of a trade tile on screen. The tile scales about its middle, so `position` plus half its size is the middle.
static func _flyer_middle(stage: PickupEventStage, node_name: String) -> Vector2:
	var tile := stage.get_node("%" + node_name) as Control
	return stage.global_position + tile.position + tile.size * 0.5


static func _t_trade_plan() -> Dictionary:
	var errors: Array = []
	for c: Array in _TRADE_CASES + [["many", "swap_preview_pack", "held"]]:
		var tag := "%s (%s)" % [c[1], c[2]]
		var pair := _pair(str(c[0]), str(c[1]))
		if pair.is_empty():
			errors.append("%s: the fixture fight gave no preview and confirm" % tag)
			continue
		var prev: Dictionary = pair[0]
		var after: Dictionary = pair[1]
		var look := PickupEventPlan.swap_look(after)
		var sw: Dictionary = (prev["data"] as Dictionary)["swap"]
		var pv := PickupSwapPlan.preview(prev, str(sw["origin"]), str(sw["target"]))
		var res := PickupSwapPlan.after_confirm(after)
		var plan := PickupSwapPlan.trade(prev, after, look, false)
		if look.is_empty() or not bool(pv["ok"]) or not bool(res["ok"]) or not bool(plan.get("valid", false)):
			errors.append("%s premise: look %s, preview %s, confirm %s, plan %s" % [tag, not look.is_empty(), pv["ok"], res["ok"], plan.get("valid", false)])
			continue
		if absf(float(plan["len"]) - float(look["trade_len"])) > 0.0001 or absf(float(plan["arc"]) - float(look["trade_arc"])) > 0.0001 \
				or absf(float(plan["grow"]) - float(look["trade_scale"])) > 0.0001 or absf(float(plan["line_hold"]) - float(look["line_hold"])) > 0.0001 \
				or absf(float(plan["total"]) - (float(look["trade_len"]) + maxf(float(look["trade_settle"]), float(look["lit_fade"])))) > 0.0001:
			errors.append("%s: the times and sizes are not the config values: %s" % [tag, plan])
		var dropped: Dictionary = res["dropped"]
		var want_out := _tile_in(after, str(dropped["find_id"])) if str(c[2]) == "gathered" else _tile_in(prev, str(pv["find_id"]))
		if plan["in_tile"] != _tile_in(prev, str(pv["find_id"])) or plan["out_tile"] != want_out or want_out.is_empty():
			errors.append("%s: the tiles are %s -> %s, wanted the find's tile and %s" % [tag, plan["in_tile"], plan["out_tile"], want_out])
		if str(plan["out_mark_id"]) != (str(dropped["find_id"]) if str(c[2]) == "gathered" else str(dropped["id"])):
			errors.append("%s: the ground mark of the dropped item is '%s'" % [tag, plan["out_mark_id"]])
		if int(plan["from_slot"]) != int(pv["from_slot"]) or int(plan["to_slot"]) != int(res["slot"]) or int(res["slot"]) < 0:
			errors.append("%s: slots %s -> %s, wanted %s -> %s" % [tag, plan["from_slot"], plan["to_slot"], pv["from_slot"], res["slot"]])
		if int(plan["from_slot"]) != int(plan["to_slot"]) or int(pv["slot"]) != int(pv["from_slot"]):
			errors.append("%s: the incoming item must take the dropped slot, got preview slot %s, from %s, to %s" % [tag, pv["slot"], plan["from_slot"], plan["to_slot"]])
		if ItemUiText.display_name(plan["in_row"] as Dictionary) != ItemUiText.display_name(PickupSwapPlan.pack_ghost(prev)["item"]) \
				or ItemUiText.display_name(plan["out_row"] as Dictionary) != ItemUiText.display_name(dropped):
			errors.append("%s: the two tiles show '%s' and '%s'" % [tag, ItemUiText.display_name(plan["in_row"] as Dictionary), ItemUiText.display_name(plan["out_row"] as Dictionary)])
		var reduced := PickupSwapPlan.trade(prev, after, look, true)
		if not bool(reduced.get("valid", false)) or absf(float(reduced["len"]) - float(look["reduced_trade_len"])) > 0.0001 or not bool(reduced["reduced"]):
			errors.append("%s: the reduced plan is %s, wanted a plain %s s fade" % [tag, reduced, look["reduced_trade_len"]])
		# Anything but the preview followed by its confirm is no trade: the board then draws the end state at once.
		var other_event: Dictionary = after.duplicate(true)
		(other_event["data"] as Dictionary)["run_count"] = int((other_event["data"] as Dictionary).get("run_count", 0)) + 1
		var no_look: Dictionary = look.duplicate()
		no_look.erase("trade_len")
		var refused := {
			"a reload (no snapshot before)": PickupSwapPlan.trade({}, after, look, false),
			"the confirm after the confirm": PickupSwapPlan.trade(after, after, look, false),
			"a preview that is not followed by idle": PickupSwapPlan.trade(prev, prev, look, false),
			"another event": PickupSwapPlan.trade(prev, other_event, look, false),
			"a missing look key": PickupSwapPlan.trade(prev, after, no_look, false),
			"no look at all": PickupSwapPlan.trade(prev, after, {}, false),
		}
		for why: String in refused:
			if bool((refused[why] as Dictionary).get("valid", false)):
				errors.append("%s: %s must not start a trade" % [tag, why])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## Real fights where the dropped pack item is NOT slot 0 (D-105): the second slot, for a find as the origin and for a pack item as the origin.
const _MID_VARIANTS: Array = [["many", "swap_preview_mid"], ["many", "swap_preview_pack_mid"]]


static func _t_swap_mid_slot() -> Dictionary:
	var errors: Array = []
	for v: Array in _MID_VARIANTS:
		var tag := str(v[1])
		var fx := _pair(str(v[0]), tag)
		if fx.is_empty():
			errors.append("%s: the fixture fight gave no preview and confirm" % tag)
			continue
		var prev: Dictionary = fx[0]
		var after: Dictionary = fx[1]
		var sw: Dictionary = (prev["data"] as Dictionary)["swap"]
		var pv := PickupSwapPlan.preview(prev, str(sw["origin"]), str(sw["target"]))
		var res := PickupSwapPlan.after_confirm(after)
		var plan := PickupSwapPlan.trade(prev, after, PickupEventPlan.swap_look(after), false)
		if not bool(pv["ok"]) or not bool(res["ok"]) or not bool(plan.get("valid", false)) or int(pv["from_slot"]) < 1:
			errors.append("%s premise: preview %s, confirm %s, plan %s, dropped slot %s (wanted 1 or more)" % [tag, pv.get("ok"), res.get("ok"), plan.get("valid"), pv.get("from_slot")])
			continue
		var at := int(pv["from_slot"])
		if int(pv["slot"]) != at or int(res["slot"]) != at or int(plan["from_slot"]) != at or int(plan["to_slot"]) != at:
			errors.append("%s: dropped slot %d, but preview slot %s, confirm slot %s, trade %s -> %s" % [tag, at, pv["slot"], res["slot"], plan["from_slot"], plan["to_slot"]])
		var after_slots: Array = ((after["data"] as Dictionary)["pack"] as Dictionary)["slots"]
		if str((after_slots[at] as Dictionary).get("find_id", "")) != str(pv["find_id"]):
			errors.append("%s: the new snapshot does not list the incoming find at slot %d" % [tag, at])
		var o := _preview_open(v)
		if o.has("error"):
			errors.append("%s: %s" % [tag, o["error"]])
			continue
		var strip := _stripof(o)
		var pg := PickupSwapPlan.pack_ghost(o["snap"] as Dictionary)
		if pg.is_empty() or int(pg["slot"]) != at or strip.slot_index_of_pack(str(pv["pack_id"])) != at:
			errors.append("%s: in the preview the ghost is at slot %s and the dropped tile at slot %d, wanted %d" % [tag, pg.get("slot"), strip.slot_index_of_pack(str(pv["pack_id"])), at])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }



static func _t_trade_frame() -> Dictionary:
	var errors: Array = []
	var plan := { "reduced": false, "len": 0.6, "arc": 28.0, "grow": 0.45, "lit_fade": 0.25 }
	var f0 := PickupSwapPlan.trade_frame(plan, 0.0)
	if bool(f0["landed"]) or absf(float(f0["in_k"])) > 0.0001 or absf(float(f0["in_arc"])) > 0.0001 or absf(float(f0["in_scale"]) - 1.0) > 0.0001 \
			or absf(float(f0["out_scale"]) - 1.45) > 0.0001 or float(f0["fly_alpha"]) != 1.0 or float(f0["dest_alpha"]) != 0.0 or float(f0["lit"]) != 0.0:
		errors.append("the start of the trade is %s" % [f0])
	var mid := PickupSwapPlan.trade_frame(plan, 0.3)
	if absf(float(mid["in_k"]) - 0.5) > 0.0001 or absf(float(mid["in_arc"]) + 28.0) > 0.0001 or absf(float(mid["out_arc"]) - 28.0) > 0.0001 \
			or absf(float(mid["in_scale"]) - 1.225) > 0.0001 or absf(float(mid["out_scale"]) - 1.225) > 0.0001 or bool(mid["landed"]):
		errors.append("the middle of the trade (the find rises, the dropped item dips, both are 1.225 big) is %s" % [mid])
	var land := PickupSwapPlan.trade_frame(plan, 0.6)
	if not bool(land["landed"]) or absf(float(land["in_k"]) - 1.0) > 0.0001 or absf(float(land["in_arc"])) > 0.001 or absf(float(land["in_scale"]) - 1.45) > 0.0001 \
			or absf(float(land["out_scale"]) - 1.0) > 0.0001 or float(land["fly_alpha"]) != 0.0 or float(land["dest_alpha"]) != 1.0 or absf(float(land["lit"]) - 1.0) > 0.0001:
		errors.append("the landing is %s" % [land])
	var fade := PickupSwapPlan.trade_frame(plan, 0.725)
	var done := PickupSwapPlan.trade_frame(plan, 0.9)
	if float(fade["lit"]) <= 0.0 or float(fade["lit"]) >= 1.0 or float(done["lit"]) != 0.0:
		errors.append("the lit ring fades from 1 to 0 over lit_fade: %s then %s" % [fade["lit"], done["lit"]])
	# Reduced motion: no path, no arc, no scale; the two tiles fade out where they are while their places fade in.
	plan["reduced"] = true
	plan["len"] = 0.15
	var half := PickupSwapPlan.trade_frame(plan, 0.075)
	if float(half["in_k"]) != 0.0 or float(half["out_k"]) != 0.0 or float(half["in_arc"]) != 0.0 or float(half["out_arc"]) != 0.0 or float(half["in_scale"]) != 1.0 \
			or float(half["out_scale"]) != 1.0 or absf(float(half["fly_alpha"]) - 0.5) > 0.0001 or absf(float(half["dest_alpha"]) - 0.5) > 0.0001:
		errors.append("the middle of the reduced fade is %s" % [half])
	var end := PickupSwapPlan.trade_frame(plan, 0.15)
	if not bool(end["landed"]) or float(end["fly_alpha"]) != 0.0 or float(end["dest_alpha"]) != 1.0:
		errors.append("the end of the reduced fade is %s" % [end])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_reduced_trade_no_lit() -> Dictionary:
	var errors: Array = []
	var plan := { "reduced": true, "len": 0.15, "arc": 28.0, "grow": 0.45, "lit_fade": 0.25 }
	for i: int in 13:
		var at := 0.05 * float(i)
		if float(PickupSwapPlan.trade_frame(plan, at)["lit"]) != 0.0:
			errors.append("reduced trade shows a lit ring at %s" % at)
	plan["reduced"] = false
	plan["len"] = 0.6
	if float(PickupSwapPlan.trade_frame(plan, 0.6)["lit"]) <= 0.0:
		errors.append("the normal trade has no lit ring at the landing")
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_pulse_rule() -> Dictionary:
	var errors: Array = []
	var idle := _snap("many", "idle", "none")
	var data: Dictionary = idle["data"]
	if not bool((data["swap"] as Dictionary).get("offered", false)):
		return { "ok": false, "error": "premise: the swap is not offered in the many fixture" }
	var variant := func(phase: String, offered: bool) -> Dictionary:
		var copy: Dictionary = idle.duplicate(true)
		(copy["data"] as Dictionary)["phase"] = phase
		((copy["data"] as Dictionary)["swap"] as Dictionary)["offered"] = offered
		return copy
	var other_event: Dictionary = idle.duplicate(true)
	(other_event["data"] as Dictionary)["run_count"] = int(data.get("run_count", 0)) + 7
	# [what is wanted, the snapshot before, the snapshot now, pulse]
	var cases: Array = [
		["the first idle snapshot after the intro", variant.call("intro", false), idle, true],
		["a later snapshot where the swap turns from not offered to offered", variant.call("idle", false), idle, true],
		["a reload or first view (no snapshot before)", {}, idle, false],
		["a repeat of an idle snapshot with the swap offered", idle, idle, false],
		["a return from the swap pick", variant.call("swap_pick", true), idle, false],
		["a return from the swap preview", variant.call("swap_preview", false), idle, false],
		["a snapshot where the swap is not offered", idle, variant.call("idle", false), false],
		["a snapshot of another event", other_event, idle, false],
		["the intro itself", variant.call("intro", false), variant.call("intro", true), false],
	]
	for c: Array in cases:
		if PickupSwapPlan.pulse_due(c[1] as Dictionary, c[2] as Dictionary) != bool(c[3]):
			errors.append("pulse_due for %s is %s, wanted %s" % [c[0], not bool(c[3]), c[3]])
	var peak := PickupSwapPlan.pulse_at(PickupSwapPlan.PULSE_PEAK_AT, 1.1, 3.0, 0.35)
	var start := PickupSwapPlan.pulse_at(0.0, 1.1, 3.0, 0.35)
	var rest := PickupSwapPlan.pulse_at(1.0, 1.1, 3.0, 0.35)
	var rising := PickupSwapPlan.pulse_at(PickupSwapPlan.PULSE_PEAK_AT * 0.5, 1.1, 3.0, 0.35)
	if absf(float(peak["scale"]) - 1.1) > 0.0001 or absf(float(peak["ring_px"]) - 3.0) > 0.0001 or absf(float(peak["ring_alpha"]) - 0.35) > 0.0001:
		errors.append("the peak of the pulse is %s, wanted the config values" % [peak])
	if float(start["scale"]) != 1.0 or float(start["ring_alpha"]) != 0.0 or float(rest["scale"]) != 1.0 or float(rest["ring_alpha"]) != 0.0:
		errors.append("the pulse must start and end at rest: %s and %s" % [start, rest])
	if float(rising["scale"]) <= 1.0 or float(rising["scale"]) >= 1.1:
		errors.append("the pulse rises towards its peak: %s" % [rising])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_lost_rows() -> Dictionary:
	var errors: Array = []
	for c: Array in _TRADE_CASES:
		var tag := "%s (%s)" % [c[1], c[2]]
		var pair := _pair(str(c[0]), str(c[1]))
		if pair.is_empty():
			errors.append("%s: no pair" % tag)
			continue
		var prev_data: Dictionary = (pair[0] as Dictionary)["data"]
		var data: Dictionary = (pair[1] as Dictionary)["data"]
		var ground := PickupFindsLayer.ground_finds(data)
		var rows := PickupFindsLayer.rows_of(data)
		var lost: Array = rows.filter(func(r: Dictionary) -> bool: return bool(r.get("lost_look", false)))
		var res := PickupSwapPlan.after_confirm(pair[1] as Dictionary)
		var dropped: Dictionary = res["dropped"]
		if lost.size() != 1:
			errors.append("%s: %d marks in the lost look, wanted exactly one (never twice)" % [tag, lost.size()])
			continue
		var row: Dictionary = lost[0]
		if str(c[2]) == "held":
			var gone_tile := _tile_in(pair[0] as Dictionary, str(res["in_find_id"]))
			if rows.size() != ground.size() + 1 or str(row["status"]) != "ghost" or str(row["find_id"]) != str(dropped["id"]) or row["tile"] != gone_tile or gone_tile.is_empty():
				errors.append("%s: the held drop must be one ghost on the find's tile: %d rows for %d ground finds, %s" % [tag, rows.size(), ground.size(), row])
		else:
			if rows.size() != ground.size() or str(row["find_id"]) != str(dropped["find_id"]) or str(row["status"]) == "ghost":
				errors.append("%s: the gathered drop must be its own ground find in the lost look, drawn once: %d rows for %d ground finds, %s" % [tag, rows.size(), ground.size(), row])
		# Before the confirm nothing is in the lost look on the ground (the preview's ghost is the swap's own).
		if PickupFindsLayer.rows_of(prev_data).any(func(r: Dictionary) -> bool: return bool(r.get("lost_look", false))):
			errors.append("%s: a mark is in the lost look before the confirm" % tag)
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## The trade on the real board: the places stay empty while the two tiles cross, the input is ignored, the item lands, the line shows, everything ends at rest.
static func _t_trade_scene() -> Dictionary:
	var errors: Array = []
	for c: Array in _TRADE_CASES:
		var tag := "%s (%s)" % [c[1], c[2]]
		var pair := _pair(str(c[0]), str(c[1]))
		var o := _open(str(c[0]), "idle", str(c[1])) if not pair.is_empty() else { "error": "no pair" }
		if o.has("error"):
			errors.append("%s: %s" % [tag, o["error"]])
			continue
		var stage: PickupEventStage = o["stage"]
		var strip := _stripof(o)
		var layer: PickupFindsLayer = o["layer"]
		var combat := o["combat"] as CombatBoardScreen
		var bar := stage.swap_bar()
		var ended := [0]
		stage.trade_ended.connect(func() -> void: ended[0] += 1)
		_publish(o, pair[1] as Dictionary)
		var plan := stage.trade_plan()
		if not stage.is_trading() or not bool(plan.get("valid", false)) or not stage.is_processing():
			errors.append("%s: the confirm did not start the trade (trading %s, plan %s, processing %s)" % [tag, stage.is_trading(), plan.get("valid", false), stage.is_processing()])
			_done(o, [])
			continue
		var fly := float(plan["len"])
		var slot := strip.get_node("%Slots").get_child(int(plan["to_slot"])) as Control
		var mark_at := layer.index_of_find(str(plan["out_mark_id"]))
		if mark_at < 0:
			errors.append("%s: the dropped item has no ground mark '%s'" % [tag, plan["out_mark_id"]])
			_done(o, [])
			continue
		var mark := layer.mark(mark_at)
		# t = 0: both tiles show, the two places are empty, the token already reads 0.
		if not (stage.get_node("%TradeIn") as Control).visible or not (stage.get_node("%TradeOut") as Control).visible or absf(slot.modulate.a) > 0.001 or absf(mark.modulate.a) > 0.001:
			errors.append("%s: at the start both tiles must fly and both places stay empty (slot alpha %s, mark alpha %s)" % [tag, slot.modulate.a, mark.modulate.a])
		if (strip.get_node("%SwapCount") as Label).text != "0" or (strip.get_node("%SwapToken") as Control).theme_type_variation != &"PickupAllowanceSpent":
			errors.append("%s: the swap token must show 0 and the spent look after the swap" % tag)
		# Input is ignored until the trade lands: every mark, every pack tile and Esc.
		var touched := false
		for i in layer.mark_count():
			_click(o, layer.screen_centers()[i] as Vector2)
		for i in strip.slot_count():
			if (strip.get_node("%Slots").get_child(i).call("tile") as Button).visible:
				_click(o, (strip.get_node("%Slots").get_child(i).call("tile") as Button).get_global_rect().get_center())
				touched = true
		_key(o, KEY_ESCAPE)
		if not (o["sent"] as Array).is_empty() or not touched:
			errors.append("%s: input during the trade sent %s (a pack tile was tapped: %s)" % [tag, o["sent"], touched])
		# The Back control has no action in idle, so a trade never meets a Back press. The hand cursor stays off the finds meanwhile.
		if (combat.get_node("%BackButton") as Button).visible or not (combat.get("_nav_back_action") as Dictionary).is_empty():
			errors.append("%s: the Back control shows or holds an action during the trade" % tag)
		for i in layer.mark_count():
			if int(combat.call("_pickup_find_at", layer.screen_centers()[i])) >= 0:
				var hover := InputEventMouseMotion.new()
				hover.position = layer.screen_centers()[i]
				hover.global_position = hover.position
				combat.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				combat._gui_input(hover)
				if combat.mouse_default_cursor_shape != Control.CURSOR_ARROW:
					errors.append("%s: the hand shows over a find during the trade" % tag)
				break
		# The middle: two crossing arcs, both tiles at 1 + grow / 2.
		stage.advance_trade(fly * 0.5)
		var from_in := combat.call("_locate_pickup_tile", plan["in_tile"]) as Dictionary
		var to_out := combat.call("_locate_pickup_tile", plan["out_tile"]) as Dictionary
		var slot_in := strip.slot_global_center(int(plan["to_slot"]))
		var slot_out := strip.slot_global_center(int(plan["from_slot"]))
		var arc := float(plan["arc"])
		var want_in := (from_in["center"] as Vector2).lerp(slot_in, 0.5) + Vector2(0.0, -arc)
		var want_out := slot_out.lerp(to_out["center"] as Vector2, 0.5) + Vector2(0.0, arc)
		var scale_mid := 1.0 + float(plan["grow"]) * 0.5
		if _flyer_middle(stage, "TradeIn").distance_to(want_in) > 0.5 or _flyer_middle(stage, "TradeOut").distance_to(want_out) > 0.5:
			errors.append("%s: the tiles are at %s and %s, wanted %s and %s" % [tag, _flyer_middle(stage, "TradeIn"), _flyer_middle(stage, "TradeOut"), want_in, want_out])
		if absf((stage.get_node("%TradeIn") as Control).scale.x - scale_mid) > 0.001 or absf((stage.get_node("%TradeOut") as Control).scale.x - scale_mid) > 0.001:
			errors.append("%s: the tiles are %s and %s big, wanted %s" % [tag, (stage.get_node("%TradeIn") as Control).scale.x, (stage.get_node("%TradeOut") as Control).scale.x, scale_mid])
		if not stage.is_trading() or not bar.shown_text().is_empty():
			errors.append("%s: in the middle the trade must still run and the line must not show ('%s')" % [tag, bar.shown_text()])
		# The landing: the tiles go, the item shows and settles into the lost look, the slot lights, the line shows. Taps work again.
		stage.advance_trade(fly * 0.5 + 0.001)
		if stage.is_trading() or (stage.get_node("%TradeIn") as Control).visible or (stage.get_node("%TradeOut") as Control).visible:
			errors.append("%s: after the landing the tiles must be gone and the input free" % tag)
		if absf(slot.modulate.a - 1.0) > 0.001 or absf(mark.modulate.a - 1.0) > 0.001 or str(mark.get("state")) != "lost" or layer.side_at(mark_at) != PickupHitRules.SIDE_GHOST:
			errors.append("%s: the landed item must show in the lost look, as a ghost (slot alpha %s, mark alpha %s, state '%s')" % [tag, slot.modulate.a, mark.modulate.a, mark.get("state")])
		var lit := strip.get_node("%LitRing") as Control
		if not lit.visible or lit.modulate.a < 0.5:
			errors.append("%s: the slot must be lit at the landing (ring visible %s, alpha %s)" % [tag, lit.visible, lit.modulate.a])
		if bar.shown_text() != PickupUiText.line("line.swap_done") or not bar.pill().visible:
			errors.append("%s: the done line shows '%s', wanted '%s'" % [tag, bar.shown_text(), PickupUiText.line("line.swap_done")])
		# The end: the ring is gone, nothing runs, no stale state is left.
		stage.advance_trade(float(plan["total"]))
		if lit.visible or stage.is_processing() or stage.is_trading() or ended[0] != 1 or strip.is_pulsing():
			errors.append("%s: the trade must end at rest (ring %s, processing %s, ended %d times)" % [tag, lit.visible, stage.is_processing(), ended[0]])
		# The line holds `line_hold` seconds, then goes.
		bar.call("_process", float(plan["line_hold"]) - 0.1)
		if bar.shown_text() != PickupUiText.line("line.swap_done"):
			errors.append("%s: the line left before its hold time" % tag)
		bar.call("_process", 0.2)
		if bar.pill().visible or not bar.shown_text().is_empty():
			errors.append("%s: the line stayed after its hold time ('%s')" % [tag, bar.shown_text()])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## A snapshot, Continue or the end of the event in the middle of the trade leaves no tile, no clock and no half state.
static func _t_trade_cleanup() -> Dictionary:
	var errors: Array = []
	var pair := _pair("many", "swap_preview_find")
	if pair.is_empty():
		return { "ok": false, "error": "no pair" }
	for how: String in ["a repeat snapshot", "Continue", "the stage is cleared"]:
		var o := _open("many", "idle", "swap_preview_find")
		if o.has("error"):
			errors.append("%s: %s" % [how, o["error"]])
			continue
		var stage: PickupEventStage = o["stage"]
		var strip := _stripof(o)
		var layer: PickupFindsLayer = o["layer"]
		var ended := [0]
		stage.trade_ended.connect(func() -> void: ended[0] += 1)
		_publish(o, pair[1] as Dictionary)
		var plan := stage.trade_plan()
		stage.advance_trade(float(plan["len"]) * 0.3)
		if not stage.is_trading():
			errors.append("%s: premise: the trade is not running" % how)
			_done(o, [])
			continue
		match how:
			"a repeat snapshot":
				_publish(o, (pair[1] as Dictionary).duplicate(true))
			"Continue":
				(o["combat"] as CombatBoardScreen).call("_on_action", { "type": "pickup.continue", "payload": {} })
			_:
				stage.clear()
		var mark: Button = layer.mark(layer.index_of_find(str(plan["out_mark_id"]))) if layer.index_of_find(str(plan["out_mark_id"])) >= 0 else null
		var slot := strip.get_node("%Slots").get_child(int(plan["to_slot"])) as Control
		if stage.is_trading() or stage.is_processing() or ended[0] != 1 or (stage.get_node("%TradeIn") as Control).visible or (stage.get_node("%TradeOut") as Control).visible:
			errors.append("%s: the trade is not over (trading %s, processing %s, ended %d, tiles %s %s)" % [how, stage.is_trading(), stage.is_processing(), ended[0],
				(stage.get_node("%TradeIn") as Control).visible, (stage.get_node("%TradeOut") as Control).visible])
		if absf(slot.modulate.a - 1.0) > 0.001 or (strip.get_node("%LitRing") as Control).visible or (mark != null and (absf(mark.modulate.a - 1.0) > 0.001 or mark.is_ghosting())):
			errors.append("%s: the strip slot or the ground mark is left half drawn (slot alpha %s, lit ring %s)" % [how, slot.modulate.a, (strip.get_node("%LitRing") as Control).visible])
		# A later clock tick must not move anything.
		stage.advance_trade(1.0)
		if ended[0] != 1:
			errors.append("%s: the trade ended again on a later tick" % how)
		if how != "a repeat snapshot" and not stage.swap_bar().shown_text().is_empty():
			errors.append("%s: the done line still shows ('%s')" % [how, stage.swap_bar().shown_text()])
		if how == "a repeat snapshot" and stage.swap_bar().shown_text() != PickupUiText.line("line.swap_done"):
			errors.append("%s: a snapshot mid-trade lands the swap, so the done line shows ('%s')" % [how, stage.swap_bar().shown_text()])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## Reduced motion: a plain fade of `reduced.trade_len`, no arc, no scale, no pulse; the line still shows.
static func _t_trade_reduced() -> Dictionary:
	var pair := _pair("many", "swap_preview_find")
	if pair.is_empty():
		return { "ok": false, "error": "no pair" }
	var errors: Array = []
	var o := _open("many", "idle", "swap_preview_find")
	if o.has("error"):
		return _fail(o)
	StopMarkMotion.reduced = true
	_publish(o, pair[1] as Dictionary)
	StopMarkMotion.reduced = false
	var stage: PickupEventStage = o["stage"]
	var strip := _stripof(o)
	var layer: PickupFindsLayer = o["layer"]
	var plan := stage.trade_plan()
	var look := PickupEventPlan.swap_look(pair[1] as Dictionary)
	if not bool(plan.get("reduced", false)) or absf(float(plan["len"]) - float(look["reduced_trade_len"])) > 0.0001:
		errors.append("the plan is %s, wanted a reduced fade of %s s" % [plan, look["reduced_trade_len"]])
		return _done(o, errors)
	var slot := strip.get_node("%Slots").get_child(int(plan["to_slot"])) as Control
	var mark := layer.mark(layer.index_of_find(str(plan["out_mark_id"])))
	stage.advance_trade(float(plan["len"]) * 0.5)
	var from_in := (o["combat"] as CombatBoardScreen).call("_locate_pickup_tile", plan["in_tile"]) as Dictionary
	var tile_in := stage.get_node("%TradeIn") as Control
	if _flyer_middle(stage, "TradeIn").distance_to(from_in["center"] as Vector2) > 0.5 or tile_in.scale != Vector2.ONE or absf(tile_in.modulate.a - 0.5) > 0.001 \
			or absf(slot.modulate.a - 0.5) > 0.001 or absf(mark.modulate.a - 0.5) > 0.001 or str(mark.get("state")) != "lost":
		errors.append("the middle of the fade: tile at %s (stays at %s), scale %s, tile alpha %s, slot alpha %s, mark alpha %s, mark state '%s'" % [_flyer_middle(stage, "TradeIn"),
			from_in["center"], tile_in.scale, tile_in.modulate.a, slot.modulate.a, mark.modulate.a, mark.get("state")])
	stage.advance_trade(float(plan["len"]) * 0.5)
	if stage.swap_bar().shown_text() != PickupUiText.line("line.swap_done") or tile_in.visible or absf(slot.modulate.a - 1.0) > 0.001 or absf(mark.modulate.a - 1.0) > 0.001:
		errors.append("the end of the fade: line '%s', tile visible %s, slot alpha %s, mark alpha %s" % [stage.swap_bar().shown_text(), tile_in.visible, slot.modulate.a, mark.modulate.a])
	stage.advance_trade(float(plan["total"]))
	return _done(o, errors)


## A reload shows the end state at once: the given-up item in the lost look and not selectable, the token at 0, and no trade, no line, no pulse.
static func _t_trade_reload() -> Dictionary:
	var errors: Array = []
	for c: Array in _TRADE_CASES:
		var tag := "%s (%s)" % [c[1], c[2]]
		var o := _open(str(c[0]), "idle", str(c[1]).replace("swap_preview", "swap_done"))
		if o.has("error"):
			errors.append("%s: %s" % [tag, o["error"]])
			continue
		var stage: PickupEventStage = o["stage"]
		var strip := _stripof(o)
		var layer: PickupFindsLayer = o["layer"]
		var snap: Dictionary = o["snap"]
		var res := PickupSwapPlan.after_confirm(snap)
		if not bool(res["ok"]):
			errors.append("%s premise: no spent swap in the first snapshot" % tag)
			_done(o, [])
			continue
		var dropped: Dictionary = res["dropped"]
		var mark_id := str(dropped["find_id"]) if str(c[2]) == "gathered" else str(dropped["id"])
		var at := layer.index_of_find(mark_id)
		if stage.is_trading() or not stage.trade_plan().is_empty() or not stage.swap_bar().shown_text().is_empty() or strip.is_pulsing() or stage.is_processing():
			errors.append("%s: a reload must draw the end state at once (trading %s, line '%s', pulse %s)" % [tag, stage.is_trading(), stage.swap_bar().shown_text(), strip.is_pulsing()])
		if at < 0 or str(layer.mark(at).get("state")) != "lost" or absf(layer.mark(at).modulate.a - 1.0) > 0.001 or layer.side_at(at) != PickupHitRules.SIDE_GHOST:
			errors.append("%s: the given-up item must show in the lost look at once (mark %d)" % [tag, at])
		var copies := 0
		for i in layer.mark_count():
			if layer.find_id_at(i) == mark_id:
				copies += 1
		if copies != 1 or (str(c[2]) == "gathered" and layer.index_of_find(str(dropped["id"])) >= 0):
			errors.append("%s: the given-up item is drawn %d times, wanted once" % [tag, copies])
		if (strip.get_node("%SwapCount") as Label).text != "0" or (strip.get_node("%SwapToken") as Control).theme_type_variation != &"PickupAllowanceSpent":
			errors.append("%s: the swap token must show 0 and the spent look" % tag)
		# The lost-look item is no find: a tap sends nothing, the cursor stays an arrow, the rule refuses it.
		if at >= 0:
			_click(o, layer.screen_centers()[at] as Vector2)
			if not (o["sent"] as Array).is_empty() or PickupHitRules.can_select("idle", layer.side_at(at), layer.status_at(at)):
				errors.append("%s: a tap on the lost-look item sent %s or the rule allows it" % [tag, o["sent"]])
			(o["combat"] as CombatBoardScreen).call("_pickup_choose_find", at)
			if not (o["sent"] as Array).is_empty():
				errors.append("%s: choosing the lost-look item by key or code sent %s" % [tag, o["sent"]])
		# Every other find can still be chosen.
		for i in layer.mark_count():
			if i != at and layer.side_at(i) == "find" and not PickupHitRules.can_select("idle", layer.side_at(i), layer.status_at(i)):
				errors.append("%s: mark %d is a find and must stay selectable" % [tag, i])
		_done(o, [])
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


## The swap token pulses once when the swap first becomes offered, not on a reload, not on every snapshot, not in reduced motion.
static func _t_pulse_scene() -> Dictionary:
	var errors: Array = []
	var o := _open("many", "idle", "none")
	if o.has("error"):
		return _fail(o)
	var strip := _stripof(o)
	var snap: Dictionary = o["snap"]
	var look := PickupEventPlan.swap_look(snap)
	if strip.is_pulsing():
		errors.append("the first snapshot of the event (a reload) pulsed")
	var off: Dictionary = snap.duplicate(true)
	((off["data"] as Dictionary)["swap"] as Dictionary)["offered"] = false
	_publish(o, off)
	if strip.is_pulsing():
		errors.append("a snapshot with no offer pulsed")
	_publish(o, snap.duplicate(true))
	var token := strip.get_node("%SwapToken") as Control
	var ring := strip.get_node("%PulseRing") as Control
	if not strip.is_pulsing() or absf(strip.pulse_length() - float(look["token_pulse_len"])) > 0.0001:
		errors.append("the swap token did not pulse when the swap became offered (pulsing %s, length %s)" % [strip.is_pulsing(), strip.pulse_length()])
	else:
		strip.advance_pulse(PickupSwapPlan.PULSE_PEAK_AT * strip.pulse_length())
		var middle := token.get_global_transform() * (token.size * 0.5)
		var ring_mid := ring.get_global_rect().get_center()
		if absf(token.scale.x - float(look["token_pulse_scale"])) > 0.001 or not ring.visible or absf(ring.modulate.a - float(look["token_pulse_ring_alpha"])) > 0.001 \
				or ring_mid.distance_to(middle) > 0.6 \
				or absf(ring.size.x - (token.size.x * token.scale.x + 2.0 * float(look["token_pulse_ring_px"]))) > 0.6:
			errors.append("at the peak the token is %s big, the ring visible %s, alpha %s, size %s, middle %s (token middle %s)" % [token.scale.x, ring.visible, ring.modulate.a, ring.size, ring_mid, middle])
		_publish(o, snap.duplicate(true))
		if not strip.is_pulsing():
			errors.append("a repeat snapshot stopped the pulse")
		strip.advance_pulse(strip.pulse_length())
		if strip.is_pulsing() or token.scale != Vector2.ONE or ring.visible or strip.is_processing():
			errors.append("after its length the pulse must be over (scale %s, ring %s)" % [token.scale, ring.visible])
		_publish(o, snap.duplicate(true))
		if strip.is_pulsing():
			errors.append("the pulse ran again on a repeat snapshot")
	# Reduced motion: no pulse.
	_publish(o, off)
	StopMarkMotion.reduced = true
	_publish(o, snap.duplicate(true))
	StopMarkMotion.reduced = false
	if strip.is_pulsing():
		errors.append("the pulse ran in reduced motion")
	return _done(o, errors)


# ── Shared component (inventory_ui) ─────────────────────────────────────────

static func _mount_host(host: Control) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var root: Node = tree.current_scene.get_node_or_null("UISnapshotRenderer") if tree != null and tree.current_scene != null else null
	if root == null:
		return false
	root.add_child(host)
	return true


static func _t_tile_no_ring() -> Dictionary:
	var tile := (load("res://ui/components/ItemTile.tscn") as PackedScene).instantiate() as Button
	var host := Control.new()
	host.add_child(tile)
	if not _mount_host(host):
		host.free()
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var errors: Array = []
	var row := { "kind": "gear", "name": "Test gear", "grade": "g2", "mark_index": 1 }
	tile.setup(row)
	tile.set_selected(true)
	var ring := tile.get_node("%SelectedRing") as Panel
	if tile.ring or not ring.visible or ring.theme_type_variation != &"ItemTileSelected":
		errors.append("a plain tile selects with %s" % ring.theme_type_variation)
	tile.set_selected(false)
	tile.grab_focus()
	if ring.visible:
		errors.append("focus shows a ring on a tile without the ring option")
	tile.release_focus()
	tile.setup(row, { "box": "pack" })
	tile.set_selected(true)
	if ring.theme_type_variation != &"ItemTileSelectedDark":
		errors.append("a pack tile selects with %s" % ring.theme_type_variation)
	tile.setup(row, { "ring": true })
	tile.set_selected(true)
	if not tile.ring or ring.theme_type_variation != &"ItemTileSelectedDark":
		errors.append("the ring option gives %s" % ring.theme_type_variation)
	host.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }


static func _t_one_block() -> Dictionary:
	var errors: Array = []
	var panels := InventoryPanelsScene.instantiate()
	var block_in_panels := panels.get_node("%DetailsBlock") as ItemDetailsBlock
	var card := (load("res://ui/screens/combat/PickupDetailsCard.tscn") as PackedScene).instantiate()
	var block_in_card := card.get_node("%Block") as ItemDetailsBlock
	const BLOCK := "res://ui/components/ItemDetailsBlock.tscn"
	if block_in_panels.scene_file_path != BLOCK or block_in_card.scene_file_path != BLOCK:
		errors.append("the blocks come from %s and %s, wanted %s" % [block_in_panels.scene_file_path, block_in_card.scene_file_path, BLOCK])
	const ACTION := "res://ui/components/ItemActionButton.tscn"
	var swap_in_card := card.get_node_or_null("%SwapButton")
	if swap_in_card == null or swap_in_card.scene_file_path != ACTION:
		errors.append("the card swap button is missing or does not come from %s" % ACTION)
	if panels.get_node("%MoveButton").scene_file_path != ACTION or panels.get_node("%LetGoButton").scene_file_path != ACTION:
		errors.append("the panels buttons do not come from %s" % ACTION)
	var host := Control.new()
	host.add_child(panels)
	host.add_child(card)
	if not _mount_host(host):
		host.free()
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var row := { "kind": "gear", "name": "Test gear", "grade": "g2", "mark_index": 1 }
	block_in_panels.show_row(row, "w", { "box": "pack", "bed": 88 })
	block_in_card.show_row(row, "w", { "box": "pack", "bed": 88 })
	for label in ["NameLabel", "KindLabel", "GradeLabel", "CountLabel", "WhereLabel"]:
		if (block_in_panels.get_node("%" + label) as Label).text != (block_in_card.get_node("%" + label) as Label).text:
			errors.append("%s differs between the panels and the card" % label)
	host.free()
	return { "ok": errors.is_empty(), "error": "; ".join(errors) }
