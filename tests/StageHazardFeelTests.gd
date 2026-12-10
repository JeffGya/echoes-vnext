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
	"emotion_card_stagger_seconds": 0.06, "feedback_hold_fallback_seconds": 2.0,
}
const KEYS := ["emotion_dim_delay_seconds", "emotion_dim_seconds", "emotion_dim_peak", "emotion_chip_delay_seconds",
	"emotion_chip_seconds", "emotion_chip_scale_peak", "emotion_card_stagger_seconds", "feedback_hold_fallback_seconds"]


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
