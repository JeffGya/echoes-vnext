# res://ui/components/EchoCardItem.gd
# UI-003: Echo status card for RealmShell bottom bar.
# Handles two data shapes:
#   Encounter/Resolve: { name, hp, max_hp, emotional_status, faction }
#   Stage/StageMap:    { name, rank, calling_origin, emotional_status, hp, max_hp }
# Data bind only — no colors. All styling via Godot theme.
# V2-EMOTION-002: emotional_status is the sole player-facing feeling field.
# V2-STAGE-004 P3c: an optional GUIDE_SPIRIT ally variant — same card, gold accent +
#   "◆ SPIRIT" badge + objective progress line. Toggled via setup_spirit(); the plain
#   setup() path leaves the spirit nodes hidden and the panel untouched (pixel-identical).
# V2-STAGE-004 P4 S15-UI-A: a combat RECRUITED_ALLY variant — same card, Mist Blue accent +
#   "⊕ ALLY" badge. Toggled via setup_ally(). Separately, any roster echo carrying
#   origin == "recruited_ally" (a durable companion, not a one-off combat ally) shows a
#   "⊕ Companion" tag from plain setup() — the two never show together.

class_name EchoCardItem
extends PanelContainer

## Tap on the card: a press and release on it, with no drag and no scroll of the bar between. actor_id
## is the actor's snapshot id, or "" when the data shape has none.
signal card_pressed(actor_id: String)

const EmotionPresentation := preload("res://ui/components/EmotionPresentation.gd")

# Gold accent border applied only to the spirit ally slot (Akan Gold). Authored declaratively
# as a standalone StyleBox resource; script only toggles it on for the spirit variant.
const _SPIRIT_PANEL_STYLE: StyleBox = preload("res://ui/components/EchoCardSpiritAccent.tres")
# Mist Blue accent border applied only to the combat RECRUITED_ALLY slot. Authored declaratively
# as a standalone StyleBox resource; script only toggles it on for the ally variant.
const _ALLY_PANEL_STYLE: StyleBox = preload("res://ui/components/EchoCardAllyAccent.tres")

@onready var hp_bar: ProgressBar     = %HpBar
@onready var hp_label: Label         = %HpLabel
@onready var portrait_label: Label   = %PortraitLabel
@onready var name_label: Label       = %NameLabel
@onready var status_label: Label     = %StatusLabel
@onready var spirit_badge: Label     = %SpiritBadge
@onready var progress_label: Label   = %ProgressLabel
@onready var ally_badge: Label       = %AllyBadge
@onready var companion_tag: Label    = %CompanionTag
@onready var _stop_glyph: TextureRect = %StopGlyph
@onready var party_label: Label = %PartyLabel
@onready var _token_disc: Panel = %TokenDisc
@onready var _portrait: ColorRect = %PortraitPanel
@onready var _dim: ColorRect = %PortraitDim
@onready var _chip: EmotionChip = %FeedbackChip

var _actor_id: String = ""
var _is_party := false
## Set by RealmShell: which bar slot this card fills (kind and actor id), so a snapshot updates it in place.
var slot_key: String = ""
# Tells a tap from a drag (same 8 px rule as the board) and ignores the engine's emulated twin of a
# mouse click, so one tap is one signal. The card has mouse_filter PASS: a drag that starts on it
# reaches the EchoBar's ScrollContainer, which can scroll.
var _pointer := BoardPointerTracker.new()
var _scroll_at_press := Vector2i.ZERO
var _motion: StopMarkMotion
var _pending_tex: Texture2D
var _pulse: Tween
var _glyph_pressed := false
## The snapshot's presentation timings, set by RealmShell. Read for the press feedback.
var presentation: Dictionary = {}
# The status word the last snapshot gave (after any effect), and the word before it. The before word is only
# valid in the frame that changed it: the shell holds it in that same call, or never.
var _status := ""
var _prev_status := ""
var _prev_frame := -1
var _feedback: Tween
var _fallback: Tween

func _ready() -> void:
	focus_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	_pointer.space_held_fn = Callable(self, "_never")
	_pointer.tap.connect(_on_pointer_tap)
	gui_input.connect(_on_gui_input)
	mouse_exited.connect(_release_glyph)
	_motion = StopMarkMotion.new(_stop_glyph, self)

## Side of the stop glyph in px. The glyph keeps its 1 px inset from the card corner.
func set_stop_glyph_px(px: float) -> void:
	_stop_glyph.custom_minimum_size = Vector2(px, px)
	_stop_glyph.offset_right = _stop_glyph.offset_left + px
	_stop_glyph.offset_bottom = _stop_glyph.offset_top + px


## Shows the stop glyph for `kind`, or hides it for "" or an unknown kind. Only a card that holds a
## glyph takes keyboard focus; its tap opens the why card.
func set_stop_glyph(kind: String, accessible_name: String = "") -> void:
	_motion.stop()
	_pending_tex = null
	_glyph_pressed = false
	var tex := StopGlyphs.texture(kind)
	_stop_glyph.texture = tex
	_stop_glyph.visible = tex != null
	_stop_glyph.modulate = Color.WHITE
	focus_mode = Control.FOCUS_ALL if tex != null or _is_party else Control.FOCUS_NONE
	accessibility_name = party_label.text if _is_party else (accessible_name if tex != null else "")


## Same holder, new mark: the old shape fades out, the new one is swapped in unseen and settles at its beat.
func swap_stop_glyph_after_fade(kind: String, accessible_name: String, seconds: float) -> void:
	_pending_tex = StopGlyphs.texture(kind)
	accessibility_name = accessible_name
	_motion.fade_out(seconds, _apply_pending_glyph)


func _apply_pending_glyph() -> void:
	if _pending_tex != null:
		_stop_glyph.texture = _pending_tex
		_pending_tex = null
	_stop_glyph.modulate.a = 0.0


## The old mark while the next Advance computes.
func dim_stop_glyph() -> void:
	_motion.stop()
	_stop_glyph.modulate.a = 0.5


## The party card: the blue token, a short label, no HP or status. Always takes focus and taps.
func setup_party(label: String) -> void:
	_is_party = true
	_actor_id = ""
	portrait_label.visible = false
	_token_disc.visible = true
	hp_bar.visible = false
	name_label.visible = false
	status_label.visible = false
	party_label.visible = true
	party_label.text = label
	focus_mode = Control.FOCUS_ALL
	accessibility_name = label


func stop_glyph_rect() -> Rect2:
	return _stop_glyph.get_global_rect()


func has_stop_glyph() -> bool:
	return _stop_glyph.visible


## The glyph is set but has not appeared yet: invisible, still not a tap target for the shell.
func hide_stop_glyph_for_beat() -> void:
	if _pending_tex == null:
		_motion.hide_for_beat()


func settle_stop_glyph(p: Dictionary) -> void:
	_apply_pending_glyph()
	_motion.settle(p, true)


func fade_out_stop_glyph(seconds: float) -> void:
	_motion.fade_out(seconds, set_stop_glyph.bind("", ""))


## One brightness cycle on the portrait of the named Echo. Brightness, not scale: the card sits in a container.
func pulse_portrait(p: Dictionary) -> void:
	stop_pulse()
	if StopMarkMotion.reduced:
		return
	var half := StopMarkMotion.pres(p, "portrait_pulse_seconds", 0.5) * 0.5
	var peak := StopMarkMotion.pres(p, "portrait_pulse_peak", 1.25)
	_pulse = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse.tween_property(_portrait, "modulate", Color(peak, peak, peak, 1.0), half)
	_pulse.tween_property(_portrait, "modulate", Color.WHITE, half)


func stop_pulse() -> void:
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_portrait.modulate = Color.WHITE


func stop_motion() -> void:
	stop_pulse()
	_motion.stop()
	settle_feedback()


## An effect is about to fire: the card keeps the word it had until the impact beat. A fallback timer releases the
## hold when no impact arrives. Reduced motion holds nothing.
func hold_before() -> void:
	if StopMarkMotion.reduced:
		return
	if _prev_status != "" and Engine.get_process_frames() == _prev_frame:
		_show_status(_prev_status)
	_arm_fallback()


## A noticed beat is not the impact yet: a hold that is active gets a fresh fallback time. No hold, no timer.
func rearm_fallback() -> void:
	if _fallback != null and _fallback.is_valid():
		_arm_fallback()


func _arm_fallback() -> void:
	_kill(_fallback)
	_fallback = create_tween()
	_fallback.tween_interval(StopMarkMotion.pres(presentation, "feedback_hold_fallback_seconds", 2.0))
	_fallback.tween_callback(settle_feedback)


## The effect fired: a portrait dim pulse and a status chip with the real word, then the word swaps in the status row.
## `order` is the card's place in the bar; each later card starts a little after the one before.
func play_feedback(order: int = 0) -> void:
	if StopMarkMotion.reduced or _status == "":
		settle_feedback()
		return
	_kill(_fallback)
	_kill(_feedback)
	var p := presentation
	var stagger := float(order) * StopMarkMotion.pres(p, "emotion_card_stagger_seconds", 0.06)
	var dim_delay := stagger + StopMarkMotion.pres(p, "emotion_dim_delay_seconds", 0.1)
	var dim_seconds := StopMarkMotion.pres(p, "emotion_dim_seconds", 0.5)
	var chip_delay := stagger + StopMarkMotion.pres(p, "emotion_chip_delay_seconds", 0.3)
	var chip_seconds := StopMarkMotion.pres(p, "emotion_chip_seconds", 0.8)
	_chip.setup(_status, true)
	_chip.pivot_offset = _chip.size * 0.5
	_feedback = create_tween().set_parallel(true)
	_feedback.tween_method(_set_dim, 0.0, 1.0, dim_seconds).set_delay(dim_delay)
	_feedback.tween_callback(_show_status.bind(_status)).set_delay(chip_delay)
	_feedback.tween_method(_set_chip, 0.0, 1.0, chip_seconds).set_delay(chip_delay)
	_feedback.tween_callback(settle_feedback).set_delay(maxf(dim_delay + dim_seconds, chip_delay + chip_seconds))


## Ends any feedback or hold at once and shows the real word. The one safe point: setup() and every press call it.
func settle_feedback() -> void:
	_kill(_fallback)
	_kill(_feedback)
	_dim.color.a = 0.0
	_chip.visible = false
	_chip.scale = Vector2.ONE
	if _status != "":
		_show_status(_status)


func _show_status(status: String) -> void:
	status_label.text = EmotionPresentation.display_name(status)
	status_label.theme_type_variation = EmotionPresentation.text_theme(status)


func _set_dim(q: float) -> void:
	_dim.color.a = StopMarkMotion.pres(presentation, "emotion_dim_peak", 0.55) * sin(PI * q)


## Fades in over the first 15 percent, holds, fades out over the last 30 percent; the scale pops once.
func _set_chip(q: float) -> void:
	_chip.visible = true
	_chip.modulate.a = q / 0.15 if q < 0.15 else ((1.0 - q) / 0.3 if q > 0.7 else 1.0)
	var peak := StopMarkMotion.pres(presentation, "emotion_chip_scale_peak", 1.08)
	_chip.scale = Vector2.ONE * (1.0 + (peak - 1.0) * sin(PI * clampf(q * 1.6, 0.0, 1.0)))


func _kill(t: Tween) -> void:
	if t != null and t.is_valid():
		t.kill()


func _release_glyph() -> void:
	if _glyph_pressed:
		_glyph_pressed = false
		_motion.press(false, presentation)


func actor_id() -> String:
	return _actor_id


func display_name() -> String:
	return name_label.text


func _draw() -> void:
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size), StopGlyphs.FOCUS_RING, false, 3.0)


func _gui_input(event: InputEvent) -> void:
	if has_focus() and event.is_action_pressed("ui_accept"):
		card_pressed.emit(_actor_id)
		accept_event()


func _never() -> bool:
	return false

func _on_gui_input(event: InputEvent) -> void:
	var down := (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
			or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if down:
		_scroll_at_press = _scroll_position()
		if _stop_glyph.visible and _stop_glyph.modulate.a > 0.01 and not _glyph_pressed:
			_glyph_pressed = true
			_motion.press(true, presentation)
	elif event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_release_glyph()
	_pointer.handle_event(event)

# A release outside the card is no tap (press on one card, release on another). A bar that scrolled
# since the press is no tap either.
func _on_pointer_tap(release_pos: Vector2) -> void:
	if not Rect2(Vector2.ZERO, size).has_point(release_pos):
		return
	if _scroll_position() != _scroll_at_press:
		return
	card_pressed.emit(_actor_id)

func _scroll_position() -> Vector2i:
	var node := get_parent()
	while node != null and not (node is ScrollContainer):
		node = node.get_parent()
	if node == null:
		return Vector2i.ZERO
	var scroll := node as ScrollContainer
	return Vector2i(scroll.scroll_horizontal, scroll.scroll_vertical)

func setup(actor: Dictionary) -> void:
	# Reset any accent stylebox left over from a prior setup_ally()/setup_spirit() call on a
	# reused card instance, so a plain setup() is fully back to the default panel look.
	remove_theme_stylebox_override("panel")

	_actor_id = str(actor.get("id", ""))
	var name_str := str(actor.get("name", "?"))
	name_label.text     = name_str
	portrait_label.text = name_str.substr(0, 2).to_upper()

	if actor.has("hp") and actor.has("max_hp"):
		var hp: int     = int(actor.get("hp", 0))
		var max_hp: int = maxi(1, int(actor.get("max_hp", 1)))
		hp_bar.max_value = max_hp
		hp_bar.value     = clampi(hp, 0, max_hp)
		hp_label.text    = "HP %d/%d" % [hp, max_hp]
		hp_bar.visible   = true
	else:
		hp_bar.visible = false

	var status := EmotionPresentation.normalize(str(actor.get("emotional_status", "")))
	if status != _status:
		_prev_status = _status
		_prev_frame = Engine.get_process_frames()
	_status = status
	settle_feedback()

	# Recruited-ally companion tag: a durable roster echo recruited via V2-STAGE-004 Phase 4
	# (origin == "recruited_ally") is tagged in any list that uses this card. Distinct from the
	# per-encounter ALLY badge below, which is applied via setup_ally() and never both at once.
	ally_badge.visible = false
	companion_tag.visible = str(actor.get("origin", "")) == "recruited_ally"

## Applies the base card bind, then promotes the card to the distinct GUIDE_SPIRIT ally
## slot: reveals the gold badge + objective-progress line and paints the gold accent border.
## progress_text is pre-composed by the shell from objective_state (e.g. "3 rounds left",
## "Arrived", "Fallen"). Non-spirit cards never call this — they stay visually identical.
func setup_spirit(actor: Dictionary, progress_text: String) -> void:
	setup(actor)
	spirit_badge.visible   = true
	progress_label.visible = not progress_text.is_empty()
	progress_label.text    = progress_text
	# Gold left-border accent — authored as EchoCardSpiritAccent.tres, toggled on here only.
	add_theme_stylebox_override("panel", _SPIRIT_PANEL_STYLE)

## Applies the base card bind, then promotes the card to the combat RECRUITED_ALLY slot:
## reveals the Mist Blue "⊕ ALLY" badge and paints the Mist Blue accent border. Unlike the
## GUIDE_SPIRIT variant, an ally is a normal party-side card — it renders inline in the echo
## bar loop, not in the single dedicated spirit slot. Non-ally cards never call this.
func setup_ally(actor: Dictionary) -> void:
	setup(actor)
	ally_badge.visible = true
	# Mist Blue left-border accent — authored as EchoCardAllyAccent.tres, toggled on here only.
	add_theme_stylebox_override("panel", _ALLY_PANEL_STYLE)
