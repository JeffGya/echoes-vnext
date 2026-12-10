# res://tests/StageHazardFeelTests.gd
# V2-STAGE-010 step U6: emotion feedback after a hazard effect (D-23, D-113). Suite: `hazard_feel`.
# Dim pulse on every active Echo portrait and a chip flash with the card's real status word. The card holds the word from before
# until the impact, then swaps. Timings (proposed defaults of data.stages.presentation): dim 0.1 s delay, 0.5 s long, peak 0.55;
# chip 0.3 s delay, 0.8 s long; stagger 0.06 s per card; hold fallback 2.0 s.

class_name StageHazardFeelTests
extends RefCounted

const RealmShellScene := preload("res://ui/shells/RealmShell.tscn")
const CardScene := preload("res://ui/components/EchoCardItem.tscn")
const CARD_SCRIPT := "res://ui/components/EchoCardItem.gd"
const NEUTRAL := "6f7180"
const PRES := {
	"emotion_dim_delay_seconds": 0.1, "emotion_dim_seconds": 0.5, "emotion_dim_peak": 0.55,
	"emotion_chip_delay_seconds": 0.3, "emotion_chip_seconds": 0.8, "emotion_chip_scale_peak": 1.08,
	"emotion_card_stagger_seconds": 0.06, "feedback_hold_fallback_seconds": 2.0, "emotion_chip_pop_overshoot": 2.2,
}
# Every value differs from the code default, so a key the code reads by a wrong name falls back and fails a test.
const HEALTH_PRES := {
	"damage_number_fade_in_seconds": 0.1, "damage_number_stagger_seconds": 0.07, "damage_number_font_share": 0.04,
	"damage_number_font_floor_px": 18.0, "damage_number_font_cap_px": 36.0,
	"damage_number_outline_font_share": 0.2, "damage_number_outline_floor_px": 1.0, "damage_number_outline_cap_px": 6.0,
	"hp_drop_seconds": 0.4, "hp_flash_alpha_peak": 0.9, "hp_flash_alpha_rest": 0.5, "hp_flash_seconds": 0.3,
}
# The weight pass (D-117). Every value differs from the code default and from the shipped value.
const WEIGHT_PRES := {
	"hazard_token_hitstop_seconds": 0.05,
	"hit_squash_start_seconds": 0.12, "hit_squash_end_seconds": 0.6, "hit_squash_decay": 4.0, "hit_squash_frequency": 18.0,
	"hit_squash_y_down": 0.2, "hit_squash_y_up": 0.08, "hit_squash_x_widen": 0.07,
	"hit_kick_card_width_share": 0.03, "hit_kick_decay": 5.0, "hit_kick_frequency": 16.0,
	"hp_drop_ease_power": 2.0, "hp_drop_recoil_share": 0.05, "hp_drop_recoil_seconds": 0.25,
	"damage_number_arc_vx_font_multiple": 4.0, "damage_number_arc_up_font_multiple": 9.0,
	"damage_number_arc_gravity_font_multiple": 22.0, "damage_number_arc_lean_degrees": 25.0,
	"damage_number_arc_lean_cap_seconds": 0.6, "damage_number_pop_seconds": 0.2, "damage_number_pop_scale_from": 0.5,
	"damage_number_pop_scale_peak": 1.2, "damage_number_pop_overshoot": 1.5,
	"damage_number_fade_out_start_seconds": 0.9, "damage_number_gone_seconds": 1.4, "emotion_chip_pop_overshoot": 3.0,
}
const NEUTRAL_VAR := {
	"damage_number_var_vx_min": 1.0, "damage_number_var_vx_max": 1.0, "damage_number_var_up_min": 1.0, "damage_number_var_up_max": 1.0,
	"damage_number_var_gravity_min": 1.0, "damage_number_var_gravity_max": 1.0, "damage_number_var_lean_min": 1.0,
	"damage_number_var_lean_max": 1.0, "damage_number_var_pop_peak_min": 1.0, "damage_number_var_pop_peak_max": 1.0,
	"damage_number_var_start_x_share": 0.0, "damage_number_var_delay_max_seconds": 0.0,
}
# Shot variation (Jeff 2026-12-10). Every value differs from the shipped value and from the neutral code fallback.
const VAR_PRES := {
	"damage_number_var_vx_min": 0.5, "damage_number_var_vx_max": 1.5, "damage_number_var_up_min": 0.7, "damage_number_var_up_max": 1.3,
	"damage_number_var_gravity_min": 0.8, "damage_number_var_gravity_max": 1.2, "damage_number_var_lean_min": 0.4,
	"damage_number_var_lean_max": 1.6, "damage_number_var_pop_peak_min": 0.9, "damage_number_var_pop_peak_max": 1.2,
	"damage_number_var_start_x_share": 0.3, "damage_number_var_delay_max_seconds": 0.04,
}
const DEAD_KEYS := ["damage_number_rise_seconds", "damage_number_visible_seconds", "damage_number_rise_font_multiple", "hp_flash_peak"]
const KEYS := ["emotion_dim_delay_seconds", "emotion_dim_seconds", "emotion_dim_peak", "emotion_chip_delay_seconds",
	"emotion_chip_seconds", "emotion_chip_scale_peak", "emotion_card_stagger_seconds", "feedback_hold_fallback_seconds", "emotion_chip_pop_overshoot"]


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardFeelTests
	runner.register_test("hazard_feel/chip_word_is_card_status_after", Callable(t, "_t_word_after"))
	runner.register_test("hazard_feel/chip_word_not_chosen_by_hazard_type", Callable(t, "_t_word_not_by_type"))
	runner.register_test("hazard_feel/flash_border_neutral_existing_chips_keep_red", Callable(t, "_t_border"))
	runner.register_test("hazard_feel/flash_chip_no_hp_text", Callable(t, "_t_no_hp"))
	runner.register_test("hazard_feel/hold_before_then_settle_on_setup", Callable(t, "_t_hold_setup"))
	runner.register_test("hazard_feel/press_cuts_feedback_and_settles", Callable(t, "_t_press"))
	runner.register_test("hazard_feel/replay_guard_no_second_flash", Callable(t, "_t_replay"))
	runner.register_test("hazard_feel/reduced_motion_shows_resolved_no_hold", Callable(t, "_t_reduced"))
	runner.register_test("hazard_feel/fallback_timer_settles_unfired_hold", Callable(t, "_t_fallback"))
	runner.register_test("hazard_feel/nodes_authored_in_tscn", Callable(t, "_t_nodes"))
	runner.register_test("hazard_feel/chip_fixed_size_all_heights", Callable(t, "_t_chip_size"))
	runner.register_test("hazard_feel/tokens_in_presentation_block", Callable(t, "_t_tokens"))
	runner.register_test("hazard_feel/every_active_echo_gets_chip", Callable(t, "_t_every_echo"))
	runner.register_test("hazard_feel/effect_signals_once_per_hazard_type", Callable(t, "_t_signals"))
	runner.register_test("hazard_feel/slip_without_push_fires_at_walk_end", Callable(t, "_t_latch"))
	runner.register_test("hazard_feel/unstable_held_fires_at_walk_end", Callable(t, "_t_unstable_held"))
	runner.register_test("hazard_feel/walks_without_effect_emit_nothing", Callable(t, "_t_negative"))
	runner.register_test("hazard_feel/hold_in_later_frame_keeps_after_word", Callable(t, "_t_later_frame"))
	runner.register_test("hazard_feel/play_feedback_cancels_fallback", Callable(t, "_t_play_cancels_fallback"))
	runner.register_test("hazard_feel/hold_before_cancels_old_fallback", Callable(t, "_t_hold_cancels_old"))
	runner.register_test("hazard_feel/noticed_beats_rearm_fallback", Callable(t, "_t_rearm"))
	runner.register_test("hazard_feel/card_hp_always_shown_in_stage", Callable(t, "_t_hp_shown"))
	runner.register_test("hazard_feel/card_shows_before_hp_until_fired", Callable(t, "_t_hp_held"))
	runner.register_test("hazard_feel/damage_number_per_row_staggered_006", Callable(t, "_t_number_stagger"))
	runner.register_test("hazard_feel/damage_number_layer_not_clipped_by_scroll", Callable(t, "_t_layer"))
	runner.register_test("hazard_feel/damage_number_fill_stroke_and_minus", Callable(t, "_t_number_look"))
	runner.register_test("hazard_feel/number_pool_ge_party_max", Callable(t, "_t_pool"))
	runner.register_test("hazard_feel/no_number_when_amount_zero", Callable(t, "_t_zero"))
	runner.register_test("hazard_feel/settle_on_setup_shows_after_hp", Callable(t, "_t_hp_settle"))
	runner.register_test("hazard_feel/reduced_motion_no_numbers_after_hp_shown", Callable(t, "_t_hp_reduced"))
	runner.register_test("hazard_feel/number_size_share_floor_cap_at_540_720_864_1080", Callable(t, "_t_number_sizes"))
	runner.register_test("hazard_feel/hp_flash_no_colour_change", Callable(t, "_t_flash"))
	runner.register_test("hazard_feel/number_text_matches_row_amount", Callable(t, "_t_number_text"))
	runner.register_test("hazard_feel/numbers_only_for_hurt_echoes", Callable(t, "_t_only_hurt"))
	runner.register_test("hazard_feel/press_cuts_hp_drop_and_numbers", Callable(t, "_t_hp_press"))
	runner.register_test("hazard_feel/fallback_settles_held_hp", Callable(t, "_t_hp_fallback"))
	runner.register_test("hazard_feel/health_keys_in_production_config", Callable(t, "_t_health_keys"))
	runner.register_test("hazard_feel/five_hurt_echoes_five_numbers", Callable(t, "_t_five"))
	runner.register_test("hazard_feel/empty_rows_clear_old_burns", Callable(t, "_t_clear_rows"))
	runner.register_test("hazard_feel/hp_drop_delayed_per_card", Callable(t, "_t_drop_stagger"))
	runner.register_test("hazard_feel/weight_hit_stop_delays_card_reaction", Callable(t, "_t_weight_hitstop"))
	runner.register_test("hazard_feel/weight_squash_and_kick_follow_curve_tokens", Callable(t, "_t_weight_squash"))
	runner.register_test("hazard_feel/weight_squash_pivot_bottom_layout_unchanged", Callable(t, "_t_weight_layout"))
	runner.register_test("hazard_feel/weight_squash_restores_exactly_on_every_settle", Callable(t, "_t_weight_restore"))
	runner.register_test("hazard_feel/weight_no_squash_on_unhurt_cards", Callable(t, "_t_weight_unhurt"))
	runner.register_test("hazard_feel/weight_strength_scales_the_hit", Callable(t, "_t_weight_strength"))
	runner.register_test("hazard_feel/weight_side_alternates_by_index_deterministic", Callable(t, "_t_weight_side"))
	runner.register_test("hazard_feel/weight_number_arc_gravity_and_fade", Callable(t, "_t_weight_arc"))
	runner.register_test("hazard_feel/weight_number_pop_overshoot_and_lean", Callable(t, "_t_weight_pop"))
	runner.register_test("hazard_feel/weight_hp_bar_ease_out_with_recoil", Callable(t, "_t_weight_bar"))
	runner.register_test("hazard_feel/weight_chip_pop_back_out", Callable(t, "_t_weight_chip"))
	runner.register_test("hazard_feel/weight_reduced_motion_no_motion", Callable(t, "_t_weight_reduced"))
	runner.register_test("hazard_feel/reduced_motion_card_squash_rests", Callable(t, "_t_squash_rests"))
	runner.register_test("hazard_feel/weight_no_walk_time_added", Callable(t, "_t_weight_walk"))
	runner.register_test("hazard_feel/shot_same_row_same_arc", Callable(t, "_t_shot_same"))
	runner.register_test("hazard_feel/shot_different_rows_different_arcs", Callable(t, "_t_shot_differ"))
	runner.register_test("hazard_feel/shot_draws_cover_config_ranges", Callable(t, "_t_shot_ranges"))
	runner.register_test("hazard_feel/shot_side_never_varies_and_guard_rails", Callable(t, "_t_shot_rails"))
	runner.register_test("hazard_feel/shot_no_clock_no_random_numbers", Callable(t, "_t_shot_source"))
	runner.register_test("hazard_feel/shot_draws_are_independent", Callable(t, "_t_shot_independent"))
	runner.register_test("hazard_feel/shot_delay_jitter_capped_by_stagger", Callable(t, "_t_shot_jitter_cap"))
	runner.register_test("hazard_feel/burn_start_from_lowest_step_row", Callable(t, "_t_burn_lowest_step"))
	runner.register_test("hazard_feel/weight_container_sort_during_squash_wins", Callable(t, "_t_weight_sort_wins"))


static func _fail(m: Array, error: String) -> Dictionary:
	m[0].free()
	return { "ok": false, "error": error }


static func _near(a: float, b: float, eps: float = 0.01) -> bool:
	return absf(a - b) <= eps


## A shell whose bar holds `count` cards. The cards first show `before`, then the next snapshot gives `after`, in the same frame.
static func _shell(before: Array, after: Array) -> Array:
	var m := StageStopUITests._mount(RealmShellScene)
	for words in [before, after]:
		var snap := StageStopUITests._party_snap("", "", words.size())
		snap["data"]["presentation"] = PRES.duplicate()
		for i in range(words.size()):
			snap["data"]["party_preview"][i]["emotional_status"] = words[i]
			snap["data"]["party_preview"][i]["hp"] = 7
			snap["data"]["party_preview"][i]["max_hp"] = 9
		StageStopUITests._feed(m[1], snap)
	return m


static func _cards(m: Array) -> Array:
	return StageStopUITests._cards(m[1])


static func _chip(card: EchoCardItem) -> EmotionChip:
	return card.get_node("%FeedbackChip") as EmotionChip


static func _chip_text(card: EchoCardItem) -> String:
	return (_chip(card).get_node("Margin/Label") as Label).text


static func _tween(card: EchoCardItem, name: String) -> Tween:
	return card.get(name) as Tween


static func _dim(card: EchoCardItem) -> ColorRect:
	return card.get_node("%PortraitDim") as ColorRect


# The chip and the status row show the card's own AFTER word, and the row keeps the BEFORE word until the chip starts.
# Mutation: pass a fixed word to _chip.setup in play_feedback, or swap the word at the start: the checks fail.
static func _t_word_after() -> Dictionary:
	var m := _shell(["grounded"], ["pressed"])
	var card := _cards(m)[0] as EchoCardItem
	card.hold_before()
	if card.status_label.text != "Grounded":
		return _fail(m, "a held card must show the word from before, got %s" % card.status_label.text)
	card.play_feedback(0)
	var tw := _tween(card, "_feedback")
	tw.custom_step(0.29)
	if card.status_label.text != "Grounded" or _chip(card).visible:
		return _fail(m, "before the chip starts the row keeps the old word and the chip is hidden")
	tw.custom_step(0.06)
	var chip := _chip(card)
	var ok: bool = card.status_label.text == "Pressed" and chip.visible and _chip_text(card) == "Pressed" \
		and chip.theme_type_variation == &"EmotionChipFlashPressed"
	m[0].free()
	return { "ok": ok, "error": "the chip and the row must show Pressed with the flash variation" }


# The hazard never reaches the card: the signals carry no argument, and the same flow shows each card's own word.
# Mutation: choose the chip word by hazard type (a constant word in play_feedback): the second word fails.
static func _t_word_not_by_type() -> Dictionary:
	var screen := StageExploreScreen.new()
	var signals := screen.get_signal_list()
	screen.free()
	for s in signals:
		if str(s["name"]) in ["hazard_effect_planned", "hazard_effect_fired"] and (s["args"] as Array).size() != 0:
			return { "ok": false, "error": "%s must carry no hazard type" % str(s["name"]) }
	for word in ["strained", "radiant"]:
		var m := _shell(["grounded"], [word])
		var card := _cards(m)[0] as EchoCardItem
		m[1].call("_on_hazard_effect_planned")
		m[1].call("_on_hazard_effect_fired")
		_tween(card, "_feedback").custom_step(0.35)
		var got := _chip_text(card)
		m[0].free()
		if got != EmotionPresentation.display_name(word):
			return { "ok": false, "error": "chip shows %s, the card word is %s" % [got, word] }
	return { "ok": true }


# Mutation: point the flash at the word's own variation (red for pressed and strained): the neutral check fails. Existing chips stay.
static func _t_border() -> Dictionary:
	var theme := EmotionPresentation.LIVING_TREE_THEME
	for s in EmotionPresentation.STATUSES:
		var flash := theme.get_stylebox(&"panel", EmotionPresentation.chip_theme(s, true)) as StyleBoxFlat
		var base := theme.get_stylebox(&"panel", EmotionPresentation.chip_theme(s)) as StyleBoxFlat
		if flash == null or base == null:
			return { "ok": false, "error": "%s has no chip style" % s }
		if flash.border_color.to_html(false) != NEUTRAL or flash.border_color.a != 1.0:
			return { "ok": false, "error": "%s flash border is %s" % [s, flash.border_color.to_html(true)] }
		if flash.bg_color != base.bg_color or flash.corner_radius_top_left != base.corner_radius_top_left:
			return { "ok": false, "error": "%s flash must keep its own fill" % s }
		if EmotionPresentation.chip_theme(s, true) == EmotionPresentation.chip_theme(s) or base.border_color == flash.border_color \
				or base.border_width_left != 1:
			return { "ok": false, "error": "%s: the existing chip must keep its own border" % s }
	for s in ["pressed", "strained"]:
		var red := theme.get_stylebox(&"panel", EmotionPresentation.chip_theme(s)) as StyleBoxFlat
		if red.border_color.to_html(false) != "c85a54":
			return { "ok": false, "error": "existing %s chip lost its red border" % s }
	return { "ok": true }


# Mutation: add the HP text to the chip label: the digit check fails.
static func _t_no_hp() -> Dictionary:
	var m := _shell(["grounded"], ["strained"])
	var card := _cards(m)[0] as EchoCardItem
	card.play_feedback(0)
	_tween(card, "_feedback").custom_step(0.4)
	var text := _chip_text(card)
	var ok := text == "Strained" and not text.contains("HP") and text.to_int() == 0 and not text.contains("7") and not text.contains("9")
	m[0].free()
	return { "ok": ok, "error": "the chip must show the word only, got '%s'" % text }


# Mutation: remove settle_feedback() from setup(): the hold and the running feedback survive a new snapshot.
static func _t_hold_setup() -> Dictionary:
	var m := _shell(["grounded"], ["pressed"])
	var card := _cards(m)[0] as EchoCardItem
	card.hold_before()
	var held_ok: bool = card.status_label.text == "Grounded" and _tween(card, "_fallback") != null
	card.setup({ "id": card.actor_id(), "name": "Echo 0", "emotional_status": "pressed" })
	var fallback := _tween(card, "_fallback")
	if not held_ok or card.status_label.text != "Pressed" or (fallback != null and fallback.is_valid()):
		return _fail(m, "a new snapshot must release the hold and show the real word")
	card.play_feedback(0)
	_tween(card, "_feedback").custom_step(0.5)
	card.setup({ "id": card.actor_id(), "name": "Echo 0", "emotional_status": "pressed" })
	var fb := _tween(card, "_feedback")
	var ok: bool = not _chip(card).visible and _dim(card).color.a == 0.0 and (fb == null or not fb.is_valid())
	m[0].free()
	return { "ok": ok, "error": "a new snapshot must cancel the running feedback" }


# Mutation: leave settle_feedback() out of stop_motion(): the press leaves the chip and the old word.
static func _t_press() -> Dictionary:
	var m := _shell(["grounded", "grounded"], ["pressed", "grounded"])
	m[1].call("_on_hazard_effect_planned")
	for card in _cards(m):
		if (card as EchoCardItem).status_label.text != "Grounded" and (card as EchoCardItem).actor_id() == "e0":
			return _fail(m, "the card must hold the word from before")
	m[1].call("_on_hazard_effect_fired")
	for card in _cards(m):
		_tween(card, "_feedback").custom_step(0.4)
	m[1].call("_on_advance_started")
	for card in _cards(m):
		var c := card as EchoCardItem
		var fb := _tween(c, "_feedback")
		if _chip(c).visible or _dim(c).color.a != 0.0 or (fb != null and fb.is_valid()):
			return _fail(m, "a press must hide the chip, clear the dim and kill the tween")
	var first := _cards(m)[0] as EchoCardItem
	var ok: bool = first.status_label.text == "Pressed"
	m[0].free()
	return { "ok": ok, "error": "a press must show the real word" }


static func _count(m: Array, planned: Array, fired: Array) -> void:
	(m[1] as StageExploreScreen).hazard_effect_planned.connect(func() -> void: planned.append(1))
	(m[1] as StageExploreScreen).hazard_effect_fired.connect(func() -> void: fired.append(1))


static func _walk_binding(m: Array, turn: int) -> void:
	var known := [{ "type": "binding", "col": 2, "row": 1, "triggered": false }]
	StageHazardCueTests._walk(m, known, [], turn, Vector2i(2, 1), "held")


## The party is back at the start and the snapshot carries `turn`, as when the same Advance is shown again.
static func _repark(m: Array, turn: int) -> void:
	var data := StageHazardUITests._data([])
	data["turn_count"] = turn
	(m[1] as StageExploreScreen).set_snapshot({ "type": "flow.stage_explore", "data": data, "actions": {} })


# The same turn never plays twice (replay), a later turn does. Mutation: emit planned without _token_play: the replay plans again.
static func _t_replay() -> Dictionary:
	var m := StageHazardCueTests._parked()
	var planned := []
	var fired := []
	_count(m, planned, fired)
	_walk_binding(m, 1)
	StageHazardCueTests._tween(m).custom_step(10.0)
	if planned.size() != 1 or fired.size() != 1:
		return _fail(m, "turn 1 must plan once and fire once (%d, %d)" % [planned.size(), fired.size()])
	_repark(m, 1)
	_walk_binding(m, 1)
	StageHazardCueTests._tween(m).custom_step(10.0)
	if planned.size() != 1 or fired.size() != 1:
		return _fail(m, "a replay of turn 1 must not flash again (%d, %d)" % [planned.size(), fired.size()])
	_repark(m, 1)
	_walk_binding(m, 2)
	StageHazardCueTests._tween(m).custom_step(10.0)
	var ok: bool = planned.size() == 2 and fired.size() == 2
	m[0].free()
	return { "ok": ok, "error": "turn 2 must flash again" }


# Reduced motion: no hold, no chip, the real word at once; the screen announces nothing.
# Mutation: ignore StopMarkMotion.reduced in hold_before and play_feedback: the old word or the chip shows.
static func _t_reduced() -> Dictionary:
	StopMarkMotion.reduced = true
	var m := _shell(["grounded"], ["pressed"])
	var card := _cards(m)[0] as EchoCardItem
	card.hold_before()
	var fallback := _tween(card, "_fallback")
	var held: bool = card.status_label.text != "Pressed" or (fallback != null and fallback.is_valid())
	card.play_feedback(0)
	var fb := _tween(card, "_feedback")
	var flashed: bool = _chip(card).visible or (fb != null and fb.is_valid())
	var shown := card.status_label.text
	m[0].free()
	var s := StageHazardCueTests._parked()
	var planned := []
	var fired := []
	_count(s, planned, fired)
	_walk_binding(s, 1)
	StageHazardCueTests._tween(s).custom_step(10.0)
	StopMarkMotion.reduced = false
	var announced: bool = planned.size() + fired.size() > 0
	s[0].free()
	return { "ok": not held and not flashed and shown == "Pressed" and not announced,
		"error": "reduced motion: held %s, flashed %s, word %s, announced %s" % [held, flashed, shown, announced] }


# Mutation: remove the fallback tween from hold_before: the card keeps the old word.
static func _t_fallback() -> Dictionary:
	var m := _shell(["grounded"], ["pressed"])
	var card := _cards(m)[0] as EchoCardItem
	card.hold_before()
	var tw := _tween(card, "_fallback")
	if tw == null or not tw.is_valid():
		return _fail(m, "a hold must arm the fallback timer")
	tw.custom_step(1.99)
	if card.status_label.text != "Grounded":
		return _fail(m, "the hold must last until the fallback time")
	tw.custom_step(0.02)
	var ok: bool = card.status_label.text == "Pressed"
	m[0].free()
	return { "ok": ok, "error": "the fallback must show the real word at 2.0 s" }


static func _t_nodes() -> Dictionary:
	var card := CardScene.instantiate() as Control
	var row := "VBoxContainer/BodyMargin/BodyRow/PortraitPanel/"
	var dim := card.get_node_or_null(row + "PortraitDim") as ColorRect
	var overlay := card.get_node_or_null("FeedbackOverlay") as Control
	var chip := card.get_node_or_null("FeedbackOverlay/FeedbackChip") as Control
	var error := ""
	if dim == null or overlay == null or chip == null:
		error = "PortraitDim, FeedbackOverlay and FeedbackChip must be authored in the .tscn"
	elif dim.color.to_html(true) != "120e0c00" or dim.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		error = "PortraitDim must be ink 120E0C, alpha 0, mouse ignore (%s)" % dim.color.to_html(true)
	elif overlay.mouse_filter != Control.MOUSE_FILTER_IGNORE or overlay.get_parent() != card.get_node("GlyphOverlay").get_parent():
		error = "FeedbackOverlay must ignore the mouse and sit beside GlyphOverlay"
	elif chip.visible or chip.mouse_filter != Control.MOUSE_FILTER_IGNORE or chip.scene_file_path != "res://ui/components/EmotionChip.tscn":
		error = "FeedbackChip must be a hidden, mouse-ignoring EmotionChip instance"
	elif chip.custom_minimum_size != Vector2(84, 28):
		error = "the chip keeps its 84 x 28 size"
	card.free()
	if error != "":
		return { "ok": false, "error": error }
	var src := FileAccess.get_file_as_string(CARD_SCRIPT)
	for banned in ["add_child(", "ColorRect.new", "Control.new", "EmotionChip.new", "StyleBoxFlat.new"]:
		if src.contains(banned):
			return { "ok": false, "error": "EchoCardItem.gd must not build nodes (%s)" % banned }
	var m := StageStopUITests._mount(CardScene)
	var c := m[1] as EchoCardItem
	c.setup({ "name": "Kofi", "emotional_status": "grounded", "hp": 5, "max_hp": 9 })
	var hidden_min := c.get_combined_minimum_size()
	(c.get_node("%FeedbackChip") as Control).visible = true
	var shown_min := c.get_combined_minimum_size()
	m[0].free()
	return { "ok": hidden_min == shown_min and hidden_min.x >= 280.0, "error": "the chip must not change the card minimum size (%s, %s)" % [hidden_min, shown_min] }


# Documented fixed-unit exception: the chip is 84 wide at every height, and as high as its 14 pt label needs (31; the scene asks
# for 28 at least), because the card sits in the 88-unit EchoBar. Mutation: let the chip grow with the height: 864 and 1080 fail.
static func _t_chip_size() -> Dictionary:
	var first := Vector2.ZERO
	for h in [540, 720, 864, 1080]:
		var m := _shell(["grounded"], ["pressed"])
		var shell := m[1] as RealmShell
		shell.set_layout({ "profile": &"standard", "logical_size": Vector2(1280, h), "safe_insets": Vector4.ZERO })
		var card := _cards(m)[0] as EchoCardItem
		var chip := _chip(card)
		chip.setup("pressed", true)
		chip.visible = true
		StageStopUITests._settle_layout(shell)
		var size := chip.size
		var card_h := card.size.y
		m[0].free()
		if first == Vector2.ZERO:
			first = size
		if size != first or size.x != 84.0 or size.y < 28.0 or size.y > 32.0 or card_h < size.y:
			return { "ok": false, "error": "height %d: chip %s in a card %f high" % [h, str(size), card_h] }
	return { "ok": true }


static func _t_tokens() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return { "ok": false, "error": "could not load production balance.json" }
	var pres := ConfigService.get_stage_presentation_cfg(cs)
	for k in KEYS:
		var v: Variant = pres.get(k)
		if not (v is int or v is float) or not _near(float(v), float(PRES[k]), 0.0001):
			return { "ok": false, "error": "presentation.%s is %s, the proposed default is %s" % [k, str(v), str(PRES[k])] }
	for k in pres:
		if str(k).begins_with("emotion_") and not KEYS.has(k):
			return { "ok": false, "error": "unexpected feel key %s" % k }
	return { "ok": true }


# D-113: the flash runs on EVERY active Echo, also where the word did not change. Mutation: skip a card whose word is unchanged.
# The chip fades in at once at 0.30 s and the dim peaks 0.25 s after its 0.1 s delay; each card starts 0.06 s after the one before.
static func _t_every_echo() -> Dictionary:
	var m := _shell(["grounded", "grounded", "grounded"], ["grounded", "pressed", "grounded"])
	m[1].call("_on_hazard_effect_planned")
	m[1].call("_on_hazard_effect_fired")
	var cards := _cards(m)
	if cards.size() != 3:
		return _fail(m, "wanted three cards")
	for i in range(cards.size()):
		var c := cards[i] as EchoCardItem
		var tw := _tween(c, "_feedback")
		if tw == null or not tw.is_valid():
			return _fail(m, "card %d got no feedback" % i)
		tw.custom_step(0.35 + 0.06 * i)
		if not _chip(c).visible or _chip_text(c) != c.status_label.text or not _near(_dim(c).color.a, 0.55):
			return _fail(m, "card %d: chip %s word %s dim %f" % [i, _chip(c).visible, _chip_text(c), _dim(c).color.a])
		if _dim(c).color.to_html(false) != "120e0c":
			return _fail(m, "the dim must stay ink 120E0C")
	m[0].free()
	return { "ok": true }


static func _t_signals() -> Dictionary:
	var cases := {
		"binding": [{ "type": "binding", "col": 2, "row": 1, "triggered": false }, "held"],
		"burning": [{ "type": "burning", "col": 2, "row": 1, "triggered": false }, "burned"],
		"unstable": [{ "type": "unstable", "col": 2, "row": 0, "triggered": false }, "slipped"],
	}
	for type in cases:
		var m := StageHazardCueTests._parked()
		var log: Array[String] = []
		(m[1] as StageExploreScreen).hazard_effect_planned.connect(func() -> void: log.append("planned"))
		(m[1] as StageExploreScreen).hazard_effect_fired.connect(func() -> void: log.append("fired"))
		StageHazardCueTests._walk(m, [cases[type][0]], [], 1, Vector2i(2, 1), cases[type][1])
		if log != ["planned"]:
			return _fail(m, "%s: the effect is announced before the walk starts, got %s" % [type, str(log)])
		StageHazardCueTests._tween(m).custom_step(10.0)
		var got := str(log)
		m[0].free()
		if got != str(["planned", "fired"]):
			return { "ok": false, "error": "%s: wanted planned then fired once, got %s" % [type, got] }
	return { "ok": true }


# A slip with no side cell has no push and no impact: the latch at the end of the walk fires it once.
static func _t_latch() -> Dictionary:
	var m := StageHazardCueTests._parked()
	var planned := []
	var fired := []
	_count(m, planned, fired)
	StageHazardCueTests._walk(m, [], [], 1, Vector2i(2, 1), "slipped")
	var announced: bool = planned.size() == 1 and fired.is_empty()
	StageHazardCueTests._tween(m).custom_step(10.0)
	var ok: bool = announced and fired.size() == 1
	m[0].free()
	return { "ok": ok, "error": "a slip without a push must be announced and fired once (%d, %d)" % [planned.size(), fired.size()] }


## Runs one walk to its end and returns the signal log.
static func _run_walk(known: Array, beats: Array, note: String) -> Array:
	var m := StageHazardCueTests._parked()
	var log: Array[String] = []
	(m[1] as StageExploreScreen).hazard_effect_planned.connect(func() -> void: log.append("planned"))
	(m[1] as StageExploreScreen).hazard_effect_fired.connect(func() -> void: log.append("fired"))
	StageHazardCueTests._walk(m, known, beats, 1, Vector2i(2, 1), note)
	StageHazardCueTests._tween(m).custom_step(10.0)
	m[0].free()
	return log


# D-113: an unstable hold with no side cell also flashes. Core writes "held"; the end cell is unstable. The latch fires it once.
# Mutation: plan only on "slipped": the log stays empty.
static func _t_unstable_held() -> Dictionary:
	var log := _run_walk([{ "type": "unstable", "col": 2, "row": 1, "triggered": false }], [], "held")
	return { "ok": log == ["planned", "fired"], "error": "unstable held must plan then fire once, got %s" % str(log) }


# Nothing fires: a "held" note from a binding that was avoided (not the end cell), from an unstable that is not the end cell, a
# walk with only a noticed beat, and a spent burn (no note). Mutation: plan on every walk: each case plans.
static func _t_negative() -> Dictionary:
	var cases := {
		"binding avoided": [[{ "type": "binding", "col": 2, "row": 0, "triggered": false }], [], "held"],
		"unstable not at end": [[{ "type": "unstable", "col": 1, "row": 0, "triggered": false }], [], "held"],
		"noticed only": [[{ "type": "burning", "col": 1, "row": 0, "triggered": false }],
			[StageHazardCueTests._beat("burning", 1, 0, 0, "noticed", "e0")], ""],
		"spent burn": [[{ "type": "burning", "col": 2, "row": 1, "triggered": true }], [], ""],
		"plain walk": [[], [], ""],
	}
	for name in cases:
		var log := _run_walk(cases[name][0], cases[name][1], cases[name][2])
		if not log.is_empty():
			return { "ok": false, "error": "%s must emit nothing, got %s" % [name, str(log)] }
	return { "ok": true }


# The before word is valid only in the frame that changed it. Mutation: drop the frame check in hold_before: the old word shows.
static func _t_later_frame() -> Dictionary:
	var m := _shell(["grounded"], ["pressed"])
	var card := _cards(m)[0] as EchoCardItem
	card.set("_prev_frame", Engine.get_process_frames() - 1)
	card.hold_before()
	var ok: bool = card.status_label.text == "Pressed"
	m[0].free()
	return { "ok": ok, "error": "a hold in a later frame must keep the real word" }


# Mutation: remove the kill of _fallback in play_feedback: the timer survives and would settle the card mid-flash.
static func _t_play_cancels_fallback() -> Dictionary:
	var m := _shell(["grounded"], ["pressed"])
	var card := _cards(m)[0] as EchoCardItem
	card.hold_before()
	card.play_feedback(0)
	var fb := _tween(card, "_fallback")
	var ok: bool = fb == null or not fb.is_valid()
	m[0].free()
	return { "ok": ok, "error": "play_feedback must cancel the running fallback" }


# Mutation: remove the kill in _arm_fallback: the first timer stays valid next to the second.
static func _t_hold_cancels_old() -> Dictionary:
	var m := _shell(["grounded"], ["pressed"])
	var card := _cards(m)[0] as EchoCardItem
	card.hold_before()
	var first := _tween(card, "_fallback")
	card.hold_before()
	var ok: bool = first != null and not first.is_valid() and _tween(card, "_fallback").is_valid()
	m[0].free()
	return { "ok": ok, "error": "a new hold must cancel the old fallback" }


# Three noticed beats 1.5 s apart (each under the 2.0 s fallback) keep the hold for 4.5 s. With no fired signal at all, the card
# settles one fallback time after the last beat. No hold, no timer. Mutation: remove rearm_fallback from the shell: settles at 2.0 s.
static func _t_rearm() -> Dictionary:
	var m := _shell(["grounded"], ["pressed"])
	var card := _cards(m)[0] as EchoCardItem
	card.rearm_fallback()
	if _tween(card, "_fallback") != null:
		return _fail(m, "no hold: rearm must not start a timer")
	m[1].call("_on_hazard_effect_planned")
	for i in range(3):
		_tween(card, "_fallback").custom_step(1.5)
		if card.status_label.text != "Grounded":
			return _fail(m, "beat %d: the hold settled early" % i)
		m[1].call("_on_hazard_noticed", "e0")
	var tw := _tween(card, "_fallback")
	tw.custom_step(1.99)
	if card.status_label.text != "Grounded":
		return _fail(m, "the hold must last one fallback time after the last beat")
	tw.custom_step(0.02)
	var ok: bool = card.status_label.text == "Pressed"
	m[0].free()
	return { "ok": ok, "error": "with no fired signal the card must settle after the last beat" }


# ---- U6b: health feedback (D-84, D-89, D-114). Fill #ff8d79, stroke #2b1f1c, true minus, bar drop with one white-fill alpha pulse (D-116). ----

static func _row(id: String, before: int, after: int, step: int = 0) -> Dictionary:
	return { "echo_id": id, "hp_before": before, "hp_after": after, "amount": before - after, "max_hp": 12, "col": 2, "row": 1, "step_index": step }


## A shell with `count` cards at 7 of 12 health (after the burn) and the given burn rows; `height` is the logical height.
static func _hsnap(count: int, rows: Array, pres: Dictionary) -> Dictionary:
	var snap := StageStopUITests._party_snap("", "", count)
	snap["data"]["presentation"] = pres
	snap["data"]["hazard_damage"] = rows
	for i in range(count):
		snap["data"]["party_preview"][i]["hp"] = 7
		snap["data"]["party_preview"][i]["max_hp"] = 12
	return snap


static func _hshell(count: int, rows: Array, height: int = 720, pres: Dictionary = {}) -> Array:
	var m := StageStopUITests._mount(RealmShellScene)
	var snap := _hsnap(count, rows, PRES.merged(HEALTH_PRES).merged(WEIGHT_PRES, true) if pres.is_empty() else pres)
	(m[1] as RealmShell).set_layout({ "profile": &"standard", "logical_size": Vector2(1280, height), "safe_insets": Vector4.ZERO })
	StageStopUITests._feed(m[1], snap)
	StageStopUITests._settle_layout(m[1])
	return m


static func _numbers(m: Array) -> Array:
	return (m[1] as Node).get_node("%FeedbackLayer").get_children()


static func _visible_numbers(m: Array) -> Array:
	return _numbers(m).filter(func(n: Node) -> bool: return (n as Control).visible)


static func _ntween(n: Label) -> Tween:
	return n.get("_tween") as Tween


static func _hp_tween(card: EchoCardItem) -> Tween:
	return card.get("_hp_tween") as Tween


static func _plan_and_fire(m: Array) -> void:
	m[1].call("_on_hazard_effect_planned")
	m[1].call("_on_hazard_effect_fired")


# Mutation: hide the HP bar in setup() for a stage card: the shown check fails.
static func _t_hp_shown() -> Dictionary:
	var m := _hshell(2, [])
	for c in _cards(m):
		var card := c as EchoCardItem
		if not card.hp_bar.visible or card.hp_label.text != "HP 7/12" or card.hp_bar.value != 7.0:
			return _fail(m, "a stage card must show its health, got '%s'" % card.hp_label.text)
	m[0].free()
	return { "ok": true }


# The card writes the AFTER health at once; it must show the BEFORE health from the plan beat until the row plays.
# Mutation: skip the HP part of hold_before (bar), or skip the label part: the bar or the label check fails.
static func _t_hp_held() -> Dictionary:
	var m := _hshell(2, [_row("e0", 10, 7)])
	var hurt := _cards(m)[0] as EchoCardItem
	var spared := _cards(m)[1] as EchoCardItem
	m[1].call("_on_hazard_effect_planned")
	if hurt.hp_bar.value != 10.0 or hurt.hp_label.text != "HP 10/12":
		return _fail(m, "the hurt card must hold the health from before, got %f '%s'" % [hurt.hp_bar.value, hurt.hp_label.text])
	if spared.hp_bar.value != 7.0 or spared.hp_label.text != "HP 7/12":
		return _fail(m, "an Echo with no burn row keeps its real health")
	m[1].call("_on_hazard_effect_fired")
	var tw := _hp_tween(hurt)
	if tw == null or not tw.is_valid():
		return _fail(m, "the impact must start the drop")
	tw.custom_step(0.25)
	var mid := hurt.hp_bar.value
	# Test values: hit-stop 0.05 s, drop 0.4 s, ease power 2, recoil 0.05 of 12 = 0.6 past 7. Half way (0.2 s in) is 10 - 3.6 * 0.75 = 7.3.
	if not _near(mid, 7.3, 0.02) or hurt.hp_label.text != "HP 7/12":
		return _fail(m, "half way the bar is between and the label shows the new health, got %f '%s'" % [mid, hurt.hp_label.text])
	tw.custom_step(0.6)
	var ok: bool = hurt.hp_bar.value == 7.0 and _at_rest(hurt)
	m[0].free()
	return { "ok": ok, "error": "the drop must end on the real health with the bar back to white" }


# One number per hurt Echo, 0.07 s apart (test value; the shipped default is 0.06) in bar order, after a hit-stop of 0.05 s. Mutation: delay = 0 for every number: the second and third show at once.
static func _t_number_stagger() -> Dictionary:
	var rows := [_row("e0", 10, 7), _row("e1", 10, 7), _row("e2", 10, 7)]
	for pass_index in range(2):
		var m := _hshell(3, rows)
		_plan_and_fire(m)
		var numbers := _visible_numbers(m)
		if numbers.size() != 3:
			return _fail(m, "wanted three numbers, got %d" % numbers.size())
		for i in range(3):
			var n := numbers[i] as Label
			var step := 0.05 + 0.07 * i + (0.05 if pass_index == 0 else -0.01)
			_ntween(n).custom_step(maxf(step, 0.0))
			var want := 0.5 if pass_index == 0 else 0.0
			if not _near(n.modulate.a, want, 0.02):
				return _fail(m, "number %d at %.2f s has alpha %f, wanted %f" % [i, step, n.modulate.a, want])
		m[0].free()
	return { "ok": true }


# Mutation: move the FeedbackLayer into EchoBarScroll, or before EchoBarFrame in the tree.
static func _t_layer() -> Dictionary:
	var m := _hshell(2, [_row("e0", 10, 7)])
	var shell := m[1] as Node
	var layer := shell.get_node("%FeedbackLayer") as Control
	var frame := shell.get_node("%EchoBarFrame") as Control
	var scroll := shell.get_node("%EchoBarScroll") as ScrollContainer
	var error := ""
	if layer.get_parent() != frame.get_parent() or layer.get_index() <= frame.get_index():
		error = "FeedbackLayer must sit after EchoBarFrame in the same parent"
	elif layer.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		error = "FeedbackLayer must ignore the mouse"
	elif scroll.is_ancestor_of(layer) or layer.get_children().any(func(n: Node) -> bool: return n is CanvasLayer or scroll.is_ancestor_of(n)):
		error = "numbers must not live in the scroll container"
	else:
		var node: Node = layer
		while node != null and node != shell:
			if (node is Control and (node as Control).clip_contents) or node is ScrollContainer:
				error = "%s would clip the numbers" % node.name
			node = node.get_parent()
	if error != "":
		return _fail(m, error)
	_plan_and_fire(m)
	var n := _visible_numbers(m)[0] as Label
	_ntween(n).custom_step(0.05 + 0.41)
	var card := _cards(m)[0] as EchoCardItem
	var ok: bool = n.get_global_rect().end.y <= card.get_global_rect().position.y + 0.5
	m[0].free()
	return { "ok": ok, "error": "at the top of its arc the number must be above the card top" }


# Mutation: change the fill to a red, the stroke to black, the minus to a hyphen or a plus: the checks fail.
static func _t_number_look() -> Dictionary:
	var m := _hshell(1, [_row("e0", 10, 7)])
	_plan_and_fire(m)
	var n := _visible_numbers(m)[0] as Label
	var fill := n.get_theme_color("font_color").to_html(false)
	var stroke := n.get_theme_color("font_outline_color").to_html(false)
	var font := n.get_theme_font("font")
	var text := n.text
	var outline := n.get_theme_constant("outline_size")
	var no_override := not n.has_theme_color_override("font_color")
	m[0].free()
	if fill != "ff8d79" or stroke != "2b1f1c" or not no_override:
		return { "ok": false, "error": "fill %s stroke %s (wanted ff8d79 and 2b1f1c from the theme)" % [fill, stroke] }
	if text != "\u22123" or text.unicode_at(0) != 0x2212:
		return { "ok": false, "error": "the text must be a true minus and the amount, got '%s'" % text }
	if font == null or not font.resource_path.ends_with("Spectral-Bold.ttf") or not font.has_char(0x2212):
		return { "ok": false, "error": "the number must use Spectral Bold, which has the minus glyph" }
	return { "ok": outline == 6, "error": "outline at 720 must be 6 with the test values, got %d" % outline }


static func _t_pool() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return { "ok": false, "error": "could not load production balance.json" }
	var m := _hshell(1, [])
	var pool := _numbers(m).filter(func(n: Node) -> bool: return n is FloatingNumber and not (n as Control).visible).size()
	m[0].free()
	var want := ConfigService.get_party_max_size(cs)
	return { "ok": pool >= want, "error": "the pool holds %d numbers, the party can hold %d" % [pool, want] }


# Amount 0, no row, or a walk with no burn (unstable held, binding): no number, no pulse, no drop.
# Mutation: drop the amount > 0 guard in _sum_burns: a zero row shows a number.
static func _t_zero() -> Dictionary:
	for rows in [[_row("e0", 7, 7)], []]:
		var m := _hshell(2, rows)
		_plan_and_fire(m)
		var c := _cards(m)[0] as EchoCardItem
		var tw := _hp_tween(c)
		var drops: bool = tw != null and tw.is_valid()
		var ok: bool = _visible_numbers(m).is_empty() and not drops and _at_rest(c) and c.hp_bar.value == 7.0
		m[0].free()
		if not ok:
			return { "ok": false, "error": "rows %s: no number, no drop, no pulse" % str(rows) }
	return { "ok": true }


# Mutation: leave _settle_hp out of settle_feedback: a held or running drop survives a new snapshot.
static func _t_hp_settle() -> Dictionary:
	var m := _hshell(1, [_row("e0", 10, 7)])
	var card := _cards(m)[0] as EchoCardItem
	var after := { "id": "e0", "name": "Echo 0", "emotional_status": "grounded", "hp": 7, "max_hp": 12 }
	m[1].call("_on_hazard_effect_planned")
	card.setup(after)
	if card.hp_bar.value != 7.0 or card.hp_label.text != "HP 7/12":
		return _fail(m, "a new snapshot must release the held health")
	_plan_and_fire(m)
	_hp_tween(card).custom_step(0.1)
	card.setup(after)
	var tw := _hp_tween(card)
	var ok: bool = card.hp_bar.value == 7.0 and _at_rest(card) and (tw == null or not tw.is_valid())
	m[0].free()
	return { "ok": ok, "error": "a new snapshot must end a running drop and pulse" }


# Mutation: ignore StopMarkMotion.reduced in the shell or in play_hp_drop: a number shows or the bar holds the old value.
static func _t_hp_reduced() -> Dictionary:
	StopMarkMotion.reduced = true
	var m := _hshell(2, [_row("e0", 10, 7), _row("e1", 9, 7)])
	_plan_and_fire(m)
	var ok := _visible_numbers(m).is_empty()
	for c in _cards(m):
		var card := c as EchoCardItem
		var tw := _hp_tween(card)
		ok = ok and card.hp_bar.value == 7.0 and card.hp_label.text == "HP 7/12" and _at_rest(card) \
			and (tw == null or not tw.is_valid())
	StopMarkMotion.reduced = false
	m[0].free()
	return { "ok": ok, "error": "reduced motion: after health at once, no number, no pulse" }


# Font 4.5 percent of the height, 24 to 32; outline 15 percent of the font, 2 to 5; the arc scales with the font. Mutation: remove the floor or the cap.
static func _t_number_sizes() -> Dictionary:
	var want := { 540: [24.0, 4.0], 720: [32.0, 5.0], 864: [32.0, 5.0], 1080: [32.0, 5.0] }
	var cs := ConfigService.new()
	if not cs.load_balance():
		return { "ok": false, "error": "could not load production balance.json" }
	var prod := ConfigService.get_stage_presentation_cfg(cs)
	# The shipped values never reach the outline floor or cap, so force both.
	if FloatingNumber.outline_px({ "damage_number_outline_font_share": 0.05 }, 20.0) != 2.0 \
			or FloatingNumber.outline_px({ "damage_number_outline_font_share": 0.5 }, 32.0) != 5.0:
		return { "ok": false, "error": "the outline must keep its floor and its cap" }
	# 4.5 percent of 540 is 24.3, so the font floor (24) only binds below 534: check it directly.
	if FloatingNumber.font_px(prod, 400.0) != 24.0 or FloatingNumber.font_px(prod, 2000.0) != 32.0:
		return { "ok": false, "error": "the font must keep its floor (24 px) and its cap (32 px)" }
	for h in want:
		var font := FloatingNumber.font_px(prod, float(h))
		var line := FloatingNumber.outline_px(prod, font)
		if font != want[h][0] or line != want[h][1]:
			return { "ok": false, "error": "height %d: font %f outline %f, wanted %s" % [h, font, line, str(want[h])] }
		var m := _hshell(1, [_row("e0", 10, 7)], h, prod.merged(PRES).merged(NEUTRAL_VAR, true))
		_plan_and_fire(m)
		var n := _visible_numbers(m)[0] as Label
		var start := n.position
		_ntween(n).custom_step(0.06 + 0.3)
		# The arc is in font multiples (prod: vx 3.65, up 8.1, g 20): at 0.3 s it is 1.095 fonts across and 1.53 fonts up.
		var rise := (start.y - n.position.y) / float(want[h][0])
		var across := (n.position.x - start.x) / float(want[h][0])
		var got_font := n.get_theme_font_size("font_size")
		var got_line := n.get_theme_constant("outline_size")
		m[0].free()
		if float(got_font) != want[h][0] or float(got_line) != want[h][1] or not _near(rise, 1.53, 0.01) or not _near(across, 1.095, 0.01):
			return { "ok": false, "error": "height %d: shown font %d outline %d rise %f fonts across %f fonts, wanted %s and 1.53, 1.095" % [h, got_font, got_line, rise, across, str(want[h])] }
	return { "ok": true }


static func _vpres() -> Dictionary:
	return PRES.merged(HEALTH_PRES).merged(WEIGHT_PRES, true).merged(VAR_PRES, true)


static func _vkey(i: int) -> String:
	return "e%d|%d|%d|2|1|%d" % [i % 5, 40 + i * 7, 3 + i % 4, i]


## The same row on two fresh shells: the numbers sit at identical places at the same times.
## Mutation: add a clock or a random draw to the shot.
static func _t_shot_same() -> Dictionary:
	var spots: Array = []
	for _i in range(2):
		var m := _hshell(2, [_row("e0", 10, 7), _row("e1", 9, 6)], 720, _vpres())
		_plan_and_fire(m)
		var one: Array = []
		for n in _visible_numbers(m):
			var tw := _ntween(n as Label)
			tw.custom_step(0.1 + 0.2)
			one.append((n as Label).position)
			tw.custom_step(0.3)
			one.append((n as Label).position)
		spots.append(one)
		m[0].free()
	return { "ok": spots[0] == spots[1] and spots[0].size() == 4, "error": "same rows must give the same places: %s versus %s" % [str(spots[0]), str(spots[1])] }


## Five different rows give five different (vx, up, gravity) triples; two rows that differ only in hp_before differ too.
## Mutations: variation off (all multipliers 1.0); the key ignores hp_before.
static func _t_shot_differ() -> Dictionary:
	var seen: Dictionary = {}
	var p := _vpres()
	for i in range(5):
		var sh := FloatingNumber.shot(p, _vkey(i))
		seen["%f|%f|%f" % [sh["vx"], sh["up"], sh["gravity"]]] = true
	if seen.size() != 5:
		return { "ok": false, "error": "five rows gave %d different triples" % seen.size() }
	var pos: Array = []
	for before in [10, 12]:
		var m := _hshell(1, [_row("e0", before, before - 3)], 720, _vpres())
		_plan_and_fire(m)
		var n := _visible_numbers(m)[0] as Label
		_ntween(n).custom_step(0.1 + 0.4)
		pos.append(n.position - Vector2(0.0, 0.0))
		m[0].free()
	return { "ok": pos[0] != pos[1], "error": "rows that differ only in hp_before must differ: %s" % str(pos) }


## Many rows: every draw stays inside its config range and, taken together, reaches both thirds of it. A key read by a wrong name
## falls back to 1.0 or 0.0 and shrinks the observed range. Mutation: misspell one var key in FloatingNumber.shot.
static func _t_shot_ranges() -> Dictionary:
	var p := _vpres()
	var pairs := { "vx": ["damage_number_var_vx_min", "damage_number_var_vx_max"], "up": ["damage_number_var_up_min", "damage_number_var_up_max"],
		"gravity": ["damage_number_var_gravity_min", "damage_number_var_gravity_max"], "lean": ["damage_number_var_lean_min", "damage_number_var_lean_max"],
		"pop_peak": ["damage_number_var_pop_peak_min", "damage_number_var_pop_peak_max"] }
	var lows: Dictionary = {}
	var highs: Dictionary = {}
	for i in range(60):
		var sh := FloatingNumber.shot(p, _vkey(i))
		for k in pairs:
			var v := float(sh[k])
			lows[k] = minf(float(lows.get(k, 99.0)), v)
			highs[k] = maxf(float(highs.get(k, -99.0)), v)
		var share := float(p["damage_number_var_start_x_share"])
		var delay := float(sh["delay"])
		if absf(float(sh["start_x"])) > share + 0.0001 or delay < 0.0 or delay > float(p["damage_number_var_delay_max_seconds"]) + 0.0001 or delay >= 0.05:
			return { "ok": false, "error": "row %d: start_x %f delay %f outside the config" % [i, float(sh["start_x"]), delay] }
		lows["sx"] = minf(float(lows.get("sx", 99.0)), float(sh["start_x"]))
		highs["sx"] = maxf(float(highs.get("sx", -99.0)), float(sh["start_x"]))
		highs["delay"] = maxf(float(highs.get("delay", -99.0)), delay)
	for k in pairs:
		var lo := float(p[pairs[k][0]])
		var hi := float(p[pairs[k][1]])
		if float(lows[k]) < lo - 0.0001 or float(highs[k]) > hi + 0.0001:
			return { "ok": false, "error": "%s left its range %f to %f: %f to %f" % [k, lo, hi, float(lows[k]), float(highs[k])] }
		if float(lows[k]) > lo + (hi - lo) * 0.25 or float(highs[k]) < hi - (hi - lo) * 0.25:
			return { "ok": false, "error": "%s does not reach its range %f to %f: %f to %f" % [k, lo, hi, float(lows[k]), float(highs[k])] }
	var share2 := float(p["damage_number_var_start_x_share"])
	return { "ok": float(lows["sx"]) < -share2 * 0.5 and float(highs["sx"]) > share2 * 0.5 and float(highs["delay"]) > 0.01,
		"error": "start_x or delay never varies: start_x %f to %f, delay up to %f" % [float(lows["sx"]), float(highs["sx"]), float(highs["delay"])] }


## Real shell, five hurt cards, the varied config: even places move right, odd left, all the way; every number starts on the card
## top, rises no higher than the cap font x (up_k x up_max)^2 / (2 x g_k x g_min), lands below its start line with the test values (at the corner up_max with gravity_min it lands after the gone time, when it is already faded) and is faded by the gone time.
## Mutation: let the variation flip the side.
static func _t_shot_rails() -> Dictionary:
	var rows: Array = []
	for i in range(5):
		rows.append(_row("e%d" % i, 20 + i * 3, 17 + i * 3))
	var p := _vpres()
	var m := _hshell(5, rows, 720, p)
	_plan_and_fire(m)
	var cards := _cards(m)
	var font := float(FloatingNumber.font_px(p, 720.0))
	var cap := font * pow(float(p["damage_number_arc_up_font_multiple"]) * float(p["damage_number_var_up_max"]), 2.0) \
		/ (2.0 * float(p["damage_number_arc_gravity_font_multiple"]) * float(p["damage_number_var_gravity_min"]))
	var nums := _visible_numbers(m)
	if nums.size() != 5:
		return _fail(m, "five numbers wanted, got %d" % nums.size())
	var gone := float(p["damage_number_gone_seconds"])
	for i in range(5):
		var n := nums[i] as Label
		var tw := _ntween(n)
		var start := n.position
		var card_top: Rect2 = (cards[i] as Control).get_global_rect()
		var spread := float(p["damage_number_var_start_x_share"]) * card_top.size.x + 1.0
		var origin_x := start.x + n.size.x * 0.5
		var card_mid: float = card_top.position.x + card_top.size.x * 0.5 - ((m[1] as Node).get_node("%FeedbackLayer") as Control).get_global_rect().position.x
		if absf(origin_x - card_mid) > spread:
			return _fail(m, "number %d starts %f off the card middle, allowed %f" % [i, origin_x - card_mid, spread])
		var side := 1.0 if i % 2 == 0 else -1.0
		var highest := 0.0
		var lowest := 0.0
		var elapsed := 0.0
		var t0 := 0.2
		tw.custom_step(t0)
		elapsed = t0
		for k in range(1, 70):
			var dt := 0.04
			tw.custom_step(dt)
			elapsed += dt
			if n.visible:
				highest = maxf(highest, start.y - n.position.y)
				lowest = maxf(lowest, n.position.y - start.y)
				if (n.position.x - start.x) * side < -0.01:
					return _fail(m, "number %d moved against its side" % i)
		if highest > cap + 0.5 or highest < 1.0 or lowest < 1.0:
			return _fail(m, "number %d peak %f (cap %f) or fall %f is wrong" % [i, highest, cap, lowest])
		if n.visible and n.modulate.a > 0.0:
			return _fail(m, "number %d not faded at %f s (gone %f)" % [i, elapsed, gone])
	m[0].free()
	return { "ok": true }


## The shot draws only from the row hash: no clock, no random numbers, no core RNG in the number or in the row key.
## Mutation: add randf() to FloatingNumber.shot.
static func _t_shot_source() -> Dictionary:
	var num_src := FileAccess.get_file_as_string("res://ui/components/FloatingNumber.gd")
	var shell_src := FileAccess.get_file_as_string("res://ui/shells/RealmShell.gd")
	var key_src := shell_src.substr(shell_src.find("static func _sum_burns"), 900)
	for bad in ["randf", "randi", "RandomNumberGenerator", "Time.", "OS.get_ticks", "OS.get_unix", "ticks_msec", "RngService", "get_process_delta"]:
		if num_src.contains(bad) or key_src.contains(bad):
			return { "ok": false, "error": "the shot must not use %s" % bad }
	return { "ok": num_src.contains("sha256_buffer") and key_src.contains("hp_before") and key_src.contains("step_index"),
		"error": "the shot must hash the row fields" }


## Over 200 keys no two draws correlate: each draw reads its own hash byte. Mutation: every draw reads b[0].
static func _t_shot_independent() -> Dictionary:
	var p := _vpres()
	var names := ["vx", "up", "gravity", "lean", "pop_peak", "start_x", "delay"]
	var cols: Dictionary = {}
	for k in names:
		cols[k] = []
	for i in range(200):
		var sh := FloatingNumber.shot(p, _vkey(i) + "|%d" % i)
		for k in names:
			(cols[k] as Array).append(float(sh[k]))
	for i in range(names.size()):
		for j in range(i + 1, names.size()):
			var a: Array = cols[names[i]]
			var b: Array = cols[names[j]]
			var ma := 0.0
			var mb := 0.0
			for n in range(200):
				ma += float(a[n]) / 200.0
				mb += float(b[n]) / 200.0
			var sab := 0.0
			var saa := 0.0
			var sbb := 0.0
			for n in range(200):
				sab += (float(a[n]) - ma) * (float(b[n]) - mb)
				saa += pow(float(a[n]) - ma, 2.0)
				sbb += pow(float(b[n]) - mb, 2.0)
			var r := sab / maxf(0.000001, sqrt(saa * sbb))
			if absf(r) > 0.3:
				return { "ok": false, "error": "draws %s and %s correlate: r = %f" % [names[i], names[j], r] }
	return { "ok": true }


## The jitter stays under 0.8 x the stagger, so card order holds. Test values: stagger 0.04, config maximum 0.1: cap 0.032.
## Mutation: remove the cap.
static func _t_shot_jitter_cap() -> Dictionary:
	var p := _vpres()
	p["damage_number_stagger_seconds"] = 0.04
	p["damage_number_var_delay_max_seconds"] = 0.1
	var top := 0.0
	for i in range(80):
		top = maxf(top, float(FloatingNumber.shot(p, _vkey(i))["delay"]))
	return { "ok": top <= 0.032 + 0.000001 and top > 0.02, "error": "largest jitter %f, wanted between 0.02 and 0.032" % top }


## Rows that arrive in reverse order: the bar starts from the row with the lowest step_index, and the amounts add up.
## Mutation: take the first row that arrives.
static func _t_burn_lowest_step() -> Dictionary:
	var rows: Array = [_row("e0", 7, 4, 1), _row("e0", 10, 7, 0)]
	var m := _hshell(1, rows, 720, _vpres())
	var burns: Dictionary = m[1].get("_burn_by_echo")
	var e: Dictionary = burns.get("e0", {})
	var ok: bool = int(e.get("before", -1)) == 10 and int(e.get("amount", -1)) == 6 and str(e.get("key", "")).begins_with("e0|10|3|")
	var report := "before %s amount %s key %s: wanted 10, 6 and a key from the step 0 row" % [str(e.get("before")), str(e.get("amount")), str(e.get("key"))]
	m[0].free()
	return { "ok": ok, "error": report }


## A container sort during the squash (a sibling is hidden) moves the card; the end of the squash must not put the old x back.
## Mutation: capture the rest x once and write it at the end.
static func _t_weight_sort_wins() -> Dictionary:
	var m := _hshell(3, [_row("e1", 10, 7)])
	var cards := _cards(m)
	var card := cards[1] as EchoCardItem
	var rest_x := card.position.x
	_plan_and_fire(m)
	_hit_tween(card).custom_step(0.05 + 0.3)
	if card.position.x == rest_x or card.scale == Vector2.ONE:
		return _fail(m, "the squash must be running")
	(cards[0] as Control).visible = false
	StageStopUITests._settle_layout(m[1])
	var truth := card.position.x
	if absf(truth - rest_x) < 20.0:
		return _fail(m, "hiding a sibling must move the card (rest %f, now %f)" % [rest_x, truth])
	var running := card.scale != Vector2.ONE
	card.settle_feedback()
	var ok: bool = card.position.x == truth or (running and absf(card.position.x - truth) < 0.001)
	var report := "after the squash x = %f, the container put it at %f" % [card.position.x, truth]
	m[0].free()
	return { "ok": ok, "error": report }


## The bar fill is white at 40 percent from the scene; a pulse only moves its alpha.
static func _fill_color(card: EchoCardItem) -> Color:
	return (card.hp_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color


static func _at_rest(card: EchoCardItem) -> bool:
	return _fill_color(card) == Color(1, 1, 1, 0.4) and card.hp_bar.modulate == Color.WHITE and card.hp_label.modulate == Color.WHITE


# D-116: one pulse of the fill alpha, 0.4 up to the peak and back to the rest value; the hue stays white, the bar and the label
# keep modulate white, an unhurt card keeps its own fill. Test values: peak 0.9, rest 0.5, 0.3 s long.
# Mutations: alpha never rises; tint the hue; drop the rest restore in _settle_hp; brighten the bar (label follows); misspell the peak key.
static func _t_flash() -> Dictionary:
	var m := _hshell(2, [_row("e0", 10, 7)])
	_plan_and_fire(m)
	var card := _cards(m)[0] as EchoCardItem
	var other := _cards(m)[1] as EchoCardItem
	var tw := _hp_tween(card)
	tw.custom_step(0.05 + 0.15)
	var c := _fill_color(card)
	var ok: bool = _near(c.a, 0.9, 0.001) and c.r == 1.0 and c.g == 1.0 and c.b == 1.0
	ok = ok and card.hp_bar.modulate == Color.WHITE and card.hp_label.modulate == Color.WHITE and _at_rest(other)
	tw.custom_step(0.1)
	var falling := _fill_color(card)
	ok = ok and _near(falling.a, 0.9 - 0.4 * (0.1 / 0.15), 0.01) and falling.r == 1.0 and falling.g == 1.0 and falling.b == 1.0
	tw.custom_step(0.7)
	ok = ok and _at_rest(card) and _at_rest(other)
	m[0].free()
	return { "ok": ok, "error": "the fill pulse must reach 0.9 (white), fall toward 0.5 and end at the authored 0.4; got peak %s, falling %s" % [str(c), str(falling)] }


# Each number shows its own Echo's amount; an Echo hit twice shows the sum and its first before. Mutation: take row 0 for all.
static func _t_number_text() -> Dictionary:
	var rows := [_row("e0", 10, 7), _row("e1", 12, 7), _row("e2", 9, 7, 0), _row("e2", 7, 3, 1)]
	var m := _hshell(3, rows)
	m[1].call("_on_hazard_effect_planned")
	var third := _cards(m)[2] as EchoCardItem
	var held := third.hp_label.text
	m[1].call("_on_hazard_effect_fired")
	var texts: Array = _visible_numbers(m).map(func(n: Node) -> String: return (n as Label).text)
	m[0].free()
	return { "ok": texts == ["\u22123", "\u22125", "\u22126"] and held == "HP 9/12", "error": "texts %s, held '%s'" % [str(texts), held] }


# Mutation: build a number for every card: the unhurt Echo gets one.
static func _t_only_hurt() -> Dictionary:
	var m := _hshell(3, [_row("e1", 10, 7)])
	_plan_and_fire(m)
	var shown := _visible_numbers(m)
	var cards := _cards(m)
	var tweens: Array = cards.map(func(c: Node) -> bool: var t := _hp_tween(c as EchoCardItem); return t != null and t.is_valid())
	var origin_x: float = (shown[0] as Label).position.x + (shown[0] as Label).size.x * 0.5 if shown.size() == 1 else -1.0
	var card_mid: float = (cards[1] as EchoCardItem).get_global_rect().get_center().x - (m[1] as Node).get_node("%FeedbackLayer").get_global_rect().position.x
	m[0].free()
	return { "ok": shown.size() == 1 and tweens == [false, true, false] and _near(origin_x, card_mid, 1.0),
		"error": "one number above the hurt card only (%d numbers, drops %s)" % [shown.size(), str(tweens)] }


# Mutation: leave the number stop out of _stop_motion_off, or settle_feedback out of stop_motion: the press leaves them.
static func _t_hp_press() -> Dictionary:
	var m := _hshell(2, [_row("e0", 10, 7), _row("e1", 10, 7)])
	_plan_and_fire(m)
	for c in _cards(m):
		_hp_tween(c as EchoCardItem).custom_step(0.25)
		if _at_rest(c as EchoCardItem):
			return _fail(m, "the pulse must be running before the press")
	m[1].call("_on_advance_started")
	var ok: bool = _visible_numbers(m).is_empty()
	for c in _cards(m):
		var card := c as EchoCardItem
		ok = ok and card.hp_bar.value == 7.0 and _at_rest(card) and card.hp_label.text == "HP 7/12"
	m[0].free()
	return { "ok": ok, "error": "a press must hide the numbers and show the real health" }


# Mutation: remove _arm_fallback from hold_before: the held health never returns. A noticed beat re-arms the hold (U6 path).
static func _t_hp_fallback() -> Dictionary:
	var m := _hshell(1, [_row("e0", 10, 7)])
	var card := _cards(m)[0] as EchoCardItem
	m[1].call("_on_hazard_effect_planned")
	var tw := _tween(card, "_fallback")
	if tw == null or not tw.is_valid() or card.hp_bar.value != 10.0:
		return _fail(m, "a health hold must arm the fallback timer")
	tw.custom_step(1.99)
	if card.hp_bar.value != 10.0:
		return _fail(m, "the hold must last until the fallback time")
	tw.custom_step(0.02)
	var ok: bool = card.hp_bar.value == 7.0 and card.hp_label.text == "HP 7/12"
	m[0].free()
	return { "ok": ok, "error": "the fallback must show the real health at 2.0 s" }


# The production config carries all 16 health and number keys as numbers, and its rest alpha matches the scene fill. Mutation: rename a key in balance.json: this fails.
static func _t_health_keys() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return { "ok": false, "error": "could not load production balance.json" }
	var pres := ConfigService.get_stage_presentation_cfg(cs)
	for source in [HEALTH_PRES, WEIGHT_PRES, VAR_PRES]:
		for k in source:
			var v: Variant = pres.get(k)
			if not (v is int or v is float):
				return { "ok": false, "error": "presentation.%s is missing or not a number" % k }
	for k in DEAD_KEYS:
		if pres.has(k):
			return { "ok": false, "error": "the dead key %s must be gone" % k }
	var card := CardScene.instantiate() as Control
	var authored := ((card.get_node("VBoxContainer/BodyMargin/BodyRow/InfoCol/HpBar") as ProgressBar).get_theme_stylebox("fill") as StyleBoxFlat).bg_color
	card.free()
	return { "ok": authored == Color(1, 1, 1, float(pres["hp_flash_alpha_rest"])),
		"error": "hp_flash_alpha_rest must equal the scene fill alpha (white, %s)" % str(authored) }


# Mutation: cap the number loop at three (used < 3): the fourth and fifth Echo get none.
static func _t_five() -> Dictionary:
	var rows: Array = []
	for i in range(5):
		rows.append(_row("e%d" % i, 10, 7))
	var m := _hshell(5, rows)
	_plan_and_fire(m)
	var got := _visible_numbers(m).size()
	m[0].free()
	return { "ok": got == 5, "error": "five hurt Echoes must show five numbers, got %d" % got }


# A newer snapshot with no burn rows must not keep the burns of the older one.
# Mutation: skip the rebuild of _burn_by_echo when the rows are empty: the old burn still shows a number and a drop.
static func _t_clear_rows() -> Dictionary:
	var m := _hshell(2, [_row("e0", 10, 7)])
	StageStopUITests._feed(m[1], _hsnap(2, [], PRES.merged(HEALTH_PRES).merged(WEIGHT_PRES, true)))
	_plan_and_fire(m)
	var c := _cards(m)[0] as EchoCardItem
	var tw := _hp_tween(c)
	var ok: bool = _visible_numbers(m).is_empty() and (tw == null or not tw.is_valid()) and c.hp_bar.value == 7.0
	m[0].free()
	return { "ok": ok, "error": "a snapshot with no burn rows must show no number and no drop" }


# The bar of the second card starts 0.07 s after the first, like its number. Mutation: delay 0 in play_hp_drop, or a misspelt key.
static func _t_drop_stagger() -> Dictionary:
	var rows := [_row("e0", 10, 7), _row("e1", 10, 7), _row("e2", 10, 7)]
	var m := _hshell(3, rows)
	_plan_and_fire(m)
	var cards := _cards(m)
	for i in range(1, 3):
		var card := cards[i] as EchoCardItem
		_hp_tween(card).custom_step(0.05 + 0.07 * i - 0.01)
		if card.hp_bar.value != 10.0 or not _at_rest(card):
			return _fail(m, "card %d: its bar must not move before %.2f s, got %f" % [i, 0.07 * i, card.hp_bar.value])
		_hp_tween(card).custom_step(0.1)
		if not (card.hp_bar.value < 10.0 and card.hp_bar.value > 7.0):
			return _fail(m, "card %d: its bar must be dropping 0.1 s after its start, got %f" % [i, card.hp_bar.value])
	m[0].free()
	return { "ok": true }


# ---- Weight pass (D-117). Test values (WEIGHT_PRES): hit-stop 0.05, stagger 0.07, squash ramp 0.12 to 0.6 s, number font 29 px at 720. ----

static func _hit_tween(card: EchoCardItem) -> Tween:
	return card.get("_hit_tween") as Tween


## The squash and kick written out from the test values, not from the code: [scale x, scale y, kick factor].
static func _pose(t: float) -> Array:
	var q := clampf((t - 0.12) / 0.48, 0.0, 1.0)
	var sq := exp(-4.0 * q) * cos(18.0 * q)
	return [1.0 + 0.07 * maxf(0.0, -sq), 1.0 - 0.2 * maxf(0.0, sq) + 0.08 * minf(0.0, sq), exp(-5.0 * q) * sin(16.0 * q)]


## `count` hurt cards, the impact fired. Returns the shell array.
static func _fired(count: int) -> Array:
	var rows: Array = []
	for i in range(count):
		rows.append(_row("e%d" % i, 10, 7))
	var m := _hshell(count, rows)
	_plan_and_fire(m)
	return m


# Mutation: no hit-stop in reaction_delay, or a misspelt hazard_token_hitstop_seconds: the card moves before 0.05 s.
static func _t_weight_hitstop() -> Dictionary:
	var m := _fired(1)
	var card := _cards(m)[0] as EchoCardItem
	var n := _visible_numbers(m)[0] as Label
	var hit := _hit_tween(card)
	hit.custom_step(0.04)
	_hp_tween(card).custom_step(0.04)
	_ntween(n).custom_step(0.04)
	if card.scale != Vector2.ONE or card.hp_bar.value != 10.0 or n.modulate.a != 0.0 or not _near(_fill_color(card).a, 0.4, 0.001):
		return _fail(m, "inside the hit-stop the card must not move: scale %s bar %f number alpha %f fill %f" % [str(card.scale), card.hp_bar.value, n.modulate.a, _fill_color(card).a])
	hit.custom_step(0.02)
	_hp_tween(card).custom_step(0.02)
	_ntween(n).custom_step(0.02)
	var ok: bool = card.scale.y < 1.0 and card.hp_bar.value < 10.0 and n.modulate.a > 0.0
	m[0].free()
	return { "ok": ok, "error": "0.06 s after the impact the squash, the bar and the number must have started" }


# The squash and the kick follow the curve tokens. Mutations: misspell any hit_* key; squash y sign; kick on x scale; side sign.
static func _t_weight_squash() -> Dictionary:
	var m := _fired(2)
	var cards := _cards(m)
	for i in range(2):
		var card := cards[i] as EchoCardItem
		var rest_x := card.position.x
		var side := 1.0 if i == 0 else -1.0
		var elapsed := 0.0
		for at in [0.01, 0.15, 0.30, 0.42, 0.55]:
			var target: float = 0.05 + 0.07 * i + at
			_hit_tween(card).custom_step(target - elapsed)
			elapsed = target
			var want := _pose(at)
			var want_x := rest_x - side * 0.03 * card.size.x * float(want[2])
			if not _near(card.scale.x, float(want[0]), 0.0005) or not _near(card.scale.y, float(want[1]), 0.0005) \
					or not _near(card.position.x, want_x, 0.01):
				return _fail(m, "card %d at %.2f s: scale %s x %.3f, wanted %.4f %.4f x %.3f" % [i, at, str(card.scale), card.position.x, want[0], want[1], want_x])
	m[0].free()
	return { "ok": true }


# The squash is a transform: pivot at the bottom centre, size, minimum size and the siblings do not change.
# Mutation: pivot at the card centre; or write custom_minimum_size or size in _set_hit.
static func _t_weight_layout() -> Dictionary:
	var m := _hshell(2, [_row("e0", 10, 7)])
	var card := _cards(m)[0] as EchoCardItem
	var other := _cards(m)[1] as EchoCardItem
	var size_before := card.size
	var min_before := card.get_combined_minimum_size()
	var other_x := other.position.x
	_plan_and_fire(m)
	_hit_tween(card).custom_step(0.05 + 0.3)
	var ok: bool = card.pivot_offset == Vector2(card.size.x * 0.5, card.size.y) and card.size == size_before \
		and card.get_combined_minimum_size() == min_before and other.position.x == other_x and card.scale != Vector2.ONE
	var report := "pivot %s size %s min %s: pivot must be the bottom centre and the layout unchanged" % [str(card.pivot_offset), str(card.size), str(card.get_combined_minimum_size())]
	m[0].free()
	return { "ok": ok, "error": report }


# Every way out of the squash restores scale 1 and the exact position: run to the end, a press, a new snapshot, settle_feedback.
# Mutation: skip _settle_hit in settle_feedback, or the position restore, or the end callback.
static func _t_weight_restore() -> Dictionary:
	for way in ["end", "press", "snapshot", "settle"]:
		var m := _hshell(1, [_row("e0", 10, 7)])
		var card := _cards(m)[0] as EchoCardItem
		var rest_x := card.position.x
		_plan_and_fire(m)
		_hit_tween(card).custom_step(0.05 + 0.3)
		if card.scale == Vector2.ONE or card.position.x == rest_x:
			return _fail(m, "%s: the squash must be running before the cut" % way)
		match way:
			"end":
				_hit_tween(card).custom_step(1.0)
			"press":
				m[1].call("_on_advance_started")
			"snapshot":
				StageStopUITests._feed(m[1], _hsnap(1, [], PRES.merged(HEALTH_PRES).merged(WEIGHT_PRES, true)))
			"settle":
				card.settle_feedback()
		if card.scale != Vector2.ONE or card.position.x != rest_x or card.pivot_offset != Vector2.ZERO:
			return _fail(m, "%s: scale %s x %f (rest %f)" % [way, str(card.scale), card.position.x, rest_x])
		var tw := _hit_tween(card)
		if tw != null and tw.is_valid():
			return _fail(m, "%s: the squash tween must be dead" % way)
		m[0].free()
	return { "ok": true }


# Mutation: call play_hit for every card, not for the hurt ones.
static func _t_weight_unhurt() -> Dictionary:
	var m := _hshell(3, [_row("e1", 10, 7)])
	var rest: Array = _cards(m).map(func(c: Node) -> float: return (c as Control).position.x)
	_plan_and_fire(m)
	for c in _cards(m):
		var tw := _hit_tween(c as EchoCardItem)
		if tw != null and tw.is_valid():
			tw.custom_step(0.5)
	var ok := true
	for i in range(3):
		var card := _cards(m)[i] as EchoCardItem
		var moved: bool = card.scale != Vector2.ONE or card.position.x != float(rest[i])
		ok = ok and (moved == (i == 1))
	m[0].free()
	return { "ok": ok, "error": "only the hurt card (index 1) may squash and kick" }


# One entry point: strength scales the deviation from rest, so the shake pass can merge or scale it.
# Mutation: ignore the strength argument.
static func _t_weight_strength() -> Dictionary:
	var m := _hshell(1, [_row("e0", 10, 7)])
	var card := _cards(m)[0] as EchoCardItem
	var rest_x := card.position.x
	card.play_hit(0, 0.5)
	_hit_tween(card).custom_step(0.05 + 0.3)
	var want := _pose(0.3)
	var ok: bool = _near(card.scale.y, 1.0 + (float(want[1]) - 1.0) * 0.5, 0.0005) \
		and _near(card.position.x, rest_x - 0.5 * 0.03 * card.size.x * float(want[2]), 0.01)
	m[0].free()
	return { "ok": ok, "error": "strength 0.5 must halve the squash and the kick" }


## The positions of four numbers (cards 0 to 3) at fixed times, and the cards' kick signs.
static func _four_runs() -> Array:
	var m := _fired(4)
	var out: Array = []
	var nums := _visible_numbers(m)
	for i in range(4):
		var n := nums[i] as Label
		var start := n.position
		_ntween(n).custom_step(0.05 + 0.07 * i + 0.5)
		out.append([n.position - start, n.rotation_degrees, n.scale])
	var kicks: Array = []
	for i in range(4):
		var card := _cards(m)[i] as EchoCardItem
		var rest := card.position.x
		_hit_tween(card).custom_step(0.05 + 0.07 * i + 0.20)
		kicks.append(card.position.x - rest)
	m[0].free()
	return [out, kicks]


# Even bar index shoots right and lean right, odd left; the card kicks the other way; no random numbers: two runs agree exactly.
# Mutations: side always right; side from a random number; the kick on the same side as the number.
static func _t_weight_side() -> Dictionary:
	var a := _four_runs()
	var b := _four_runs()
	if a != b:
		return { "ok": false, "error": "two runs differ: %s and %s" % [str(a), str(b)] }
	var nums: Array = a[0]
	for i in range(4):
		var want := 1.0 if i % 2 == 0 else -1.0
		var dx: float = (nums[i][0] as Vector2).x
		var lean: float = nums[i][1]
		if dx * want <= 0.0 or lean * want <= 0.0:
			return { "ok": false, "error": "number %d must go to side %+d: dx %f lean %f" % [i, int(want), dx, lean] }
		if not _near(dx, want * 116.0 * 0.5, 0.01):
			return { "ok": false, "error": "number %d dx %f, wanted %f (4.0 fonts of 29 px per second, 0.5 s)" % [i, dx, want * 58.0] }
	var kicks: Array = a[1]
	for i in range(4):
		var want := -1.0 if i % 2 == 0 else 1.0
		if float(kicks[i]) * want <= 0.0:
			return { "ok": false, "error": "card %d must kick to side %+d, moved %f" % [i, int(want), float(kicks[i])] }
	return { "ok": true }


# The arc: y first rises, then falls below the start; fully gone at the gone time. Test values: font 29, vx 4.0, up 9.0, g 22.0,
# fade in 0.1, fade out 0.9 to 1.4.
# Mutations: gravity 0 (straight line); fade never reaches 0; misspell an arc key.
static func _t_weight_arc() -> Dictionary:
	var m := _fired(1)
	var n := _visible_numbers(m)[0] as Label
	var tw := _ntween(n)
	var start := n.position
	var elapsed := 0.0
	var rose := false
	var fell := false
	for a in [0.1, 0.2, 0.41, 0.6, 0.9, 1.15]:
		tw.custom_step(0.05 + a - elapsed)
		elapsed = 0.05 + a
		var want := Vector2(116.0 * a, -261.0 * a + 0.5 * 638.0 * a * a)
		if not _near((n.position - start).x, want.x, 0.01) or not _near((n.position - start).y, want.y, 0.02):
			return _fail(m, "at %.2f s the offset is %s, wanted %s" % [a, str(n.position - start), str(want)])
		rose = rose or n.position.y < start.y - 40.0
		fell = fell or n.position.y > start.y + 10.0
	var alpha_out := n.modulate.a
	tw.custom_step(0.3)
	var gone: bool = not n.visible and n.modulate.a == 0.0
	m[0].free()
	return { "ok": rose and fell and _near(alpha_out, 0.5, 0.02) and gone,
		"error": "rose %s fell %s alpha at 1.15 s %f (wanted 0.5) gone %s" % [str(rose), str(fell), alpha_out, str(gone)] }


# Pop: scale 0.5 to 1.2 over 0.2 s with a back-out of 1.5 (it passes 1.2, then rests there); lean 25 degrees a second, capped at 0.6 s.
# Mutations: remove the overshoot (c = 0); misspell a pop key; no lean cap.
static func _t_weight_pop() -> Dictionary:
	var m := _fired(1)
	var n := _visible_numbers(m)[0] as Label
	var tw := _ntween(n)
	tw.custom_step(0.05 + 0.05)
	var u := 1.0 + 2.5 * pow(-0.75, 3.0) + 1.5 * pow(-0.75, 2.0)
	var early := n.scale.x
	var peak := early
	for i in range(8):
		tw.custom_step(0.02)
		peak = maxf(peak, n.scale.x)
	var at_end := n.scale.x
	var lean_early := n.rotation_degrees
	tw.custom_step(0.5)
	var lean_late := n.rotation_degrees
	m[0].free()
	var ok: bool = _near(early, 0.5 + 0.7 * u, 0.003) and peak > 1.22 and _near(at_end, 1.2, 0.002) \
		and _near(lean_early, 0.21 * 25.0, 0.01) and _near(lean_late, 0.6 * 25.0, 0.01)
	return { "ok": ok, "error": "scale at 0.05 s %f (wanted %f), peak %f (wanted over 1.22), end %f, lean %f then %f" % [early, 0.5 + 0.7 * u, peak, at_end, lean_early, lean_late] }


# The bar eases out (fast first), dips past the real health by 0.05 of the bar, then recoils. Test values: 10 to 7 of 12, drop 0.4 s,
# power 2, low point 6.4, recoil 0.25 s. Mutations: linear again; no recoil; recoil share ignored; misspell the power key.
static func _t_weight_bar() -> Dictionary:
	var m := _fired(1)
	var card := _cards(m)[0] as EchoCardItem
	var tw := _hp_tween(card)
	tw.custom_step(0.05 + 0.1)
	var quarter := card.hp_bar.value
	tw.custom_step(0.1)
	var half := card.hp_bar.value
	tw.custom_step(0.2)
	var low := card.hp_bar.value
	tw.custom_step(0.125)
	var recoil_mid := card.hp_bar.value
	tw.custom_step(0.5)
	var end := card.hp_bar.value
	m[0].free()
	var ok: bool = _near(quarter, 10.0 - 3.6 * (1.0 - 0.5625), 0.02) and _near(half, 7.3, 0.02) and _near(low, 6.4, 0.02) \
		and _near(recoil_mid, 6.4 + 0.6 * 0.75, 0.02) and end == 7.0
	return { "ok": ok, "error": "bar values %f %f %f %f %f (wanted 8.375 7.3 6.4 6.85 7.0)" % [quarter, half, low, recoil_mid, end] }


# The chip pops with a back-out from 1 to 1.08 over its fade-in (15 percent of 0.8 s). Test overshoot 3.0: at x = 0.5 the factor is 1.25.
# Mutation: the sine pop again; misspell emotion_chip_pop_overshoot.
static func _t_weight_chip() -> Dictionary:
	var m := _hshell(1, [])
	var card := _cards(m)[0] as EchoCardItem
	card.presentation = PRES.merged(WEIGHT_PRES, true)
	card.play_feedback(0)
	var tw := _tween(card, "_feedback")
	tw.custom_step(0.3 + 0.06)
	var scale_mid := _chip(card).scale.x
	var want := 1.0 + 0.08 * (1.0 + 4.0 * pow(-0.5, 3.0) + 3.0 * pow(-0.5, 2.0))
	tw.custom_step(0.3)
	var after := _chip(card).scale.x
	m[0].free()
	return { "ok": _near(scale_mid, want, 0.002) and scale_mid > 1.08 and _near(after, 1.08, 0.001),
		"error": "chip scale %f (wanted %f, over 1.08), later %f (wanted 1.08)" % [scale_mid, want, after] }


# Reduced motion: no squash, no kick, no number, the real health at once.
# Mutation: skip the reduced check in play_hit.
static func _t_weight_reduced() -> Dictionary:
	StopMarkMotion.reduced = true
	var m := _hshell(2, [_row("e0", 10, 7), _row("e1", 10, 7)])
	var rest: Array = _cards(m).map(func(c: Node) -> float: return (c as Control).position.x)
	_plan_and_fire(m)
	var ok := _visible_numbers(m).is_empty()
	for i in range(2):
		var card := _cards(m)[i] as EchoCardItem
		var tw := _hit_tween(card)
		ok = ok and (tw == null or not tw.is_valid()) and card.scale == Vector2.ONE and card.position.x == float(rest[i]) and card.hp_bar.value == 7.0
	StopMarkMotion.reduced = false
	m[0].free()
	return { "ok": ok, "error": "reduced motion must show the resolved state with no squash, kick or number" }


# A hit under reduced motion leaves the card at rest: scale 1, x unchanged, no tween running.
# Mutation: skip the reduced check in play_hit.
static func _t_squash_rests() -> Dictionary:
	var m := _hshell(1, [_row("e0", 10, 7)])
	var card := _cards(m)[0] as EchoCardItem
	var x := card.position.x
	StopMarkMotion.reduced = true
	card.play_hit(0, 1.0)
	var tw := _hit_tween(card)
	var ok := card.scale == Vector2.ONE and card.position.x == x and (tw == null or not tw.is_valid())
	StopMarkMotion.reduced = false
	var error := "reduced motion: card scale %s, x %f (was %f), tween running %s" % [str(card.scale), card.position.x, x, str(tw != null and tw.is_valid())]
	m[0].free()
	return { "ok": ok, "error": error }


# The hit-stop lives in the cards only: the screens never read the card delay, and the shell handler returns at once.
# Mutation: call reaction_delay from a screen or a walk tween.
static func _t_weight_walk() -> Dictionary:
	for path in ["res://ui/screens/venture/StageExploreScreen.gd", "res://ui/shared/BoardHazardCue.gd", "res://ui/screens/combat/CombatBoardScreen.gd"]:
		var src := FileAccess.get_file_as_string(path)
		if src.contains("reaction_delay") or src.contains("play_hit"):
			return { "ok": false, "error": "%s must not use the card hit-stop" % path }
	var shell_src := FileAccess.get_file_as_string("res://ui/shells/RealmShell.gd")
	var handler := shell_src.substr(shell_src.find("func _on_hazard_effect_fired"), 1400)
	handler = handler.substr(0, handler.find("func _stop_motion_off"))
	if handler.contains("await") or handler.contains("tween_interval"):
		return { "ok": false, "error": "the shell handler must not wait" }
	var m := _hshell(1, [_row("e0", 10, 7)])
	m[1].call("_on_hazard_effect_planned")
	var t0 := Time.get_ticks_msec()
	m[1].call("_on_hazard_effect_fired")
	var quick := Time.get_ticks_msec() - t0 < 200
	m[0].free()
	return { "ok": quick, "error": "the shell handler must return at once" }
