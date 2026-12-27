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
# The waiting ring takes its colour here (D-65): gold on an Echo card, ink on the parchment party card.
const _WAIT_GOLD := Color(0.831, 0.686, 0.216, 1.0)
const _WAIT_INK := Color(0.239, 0.157, 0.09, 1.0)

@onready var hp_bar: HealthBar       = %HpBar
@onready var hp_label: Label         = hp_bar.label
@onready var portrait_label: Label   = %PortraitLabel
@onready var name_label: Label       = %NameLabel
@onready var status_label: Label     = %StatusLabel
@onready var spirit_badge: Label     = %SpiritBadge
@onready var progress_label: Label   = %ProgressLabel
@onready var ally_badge: Label       = %AllyBadge
@onready var companion_tag: Label    = %CompanionTag
@onready var _stop_glyph: TextureRect = %StopGlyph
@onready var _wait_ring: Panel = %WaitRing
var _row_floor := 0.0
@onready var _party_glyph_slot: Control = %PartyGlyphSlot
@onready var party_label: Label = %PartyLabel
@onready var _token_disc: Panel = %TokenDisc
@onready var _portrait: ColorRect = %PortraitPanel
@onready var _dim: ColorRect = %PortraitDim
@onready var _chip: EmotionChip = %FeedbackChip
@onready var _bond_tags: HBoxContainer = %BondTags
@onready var _friend_tag: PanelContainer = %FriendTag
@onready var _friend_tag_label: Label = %FriendTagLabel
@onready var _rival_tag: PanelContainer = %RivalTag
@onready var _rival_tag_label: Label = %RivalTagLabel
@onready var _status_row: HBoxContainer = %StatusRow
@onready var _body_margin: MarginContainer = %BodyMargin
@onready var _body_row: HBoxContainer = %BodyRow
@onready var _out_pill: PanelContainer = %OutPill
@onready var _out_pill_label: Label = %OutPillLabel
@onready var _out_pill_icon: TextureRect = %OutPillIcon
@onready var _help_pill: PanelContainer = %HelpPill
@onready var _help_pill_label: Label = %HelpPillLabel
@onready var _name_row: HBoxContainer = %NameRow
@onready var _help_pill_name: PanelContainer = %HelpPillName
@onready var _help_pill_name_label: Label = %HelpPillNameLabel
@onready var _portrait_rest: Color = _portrait.color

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
## Which pill the card shows: "" for none, "out" or "needs_help".
var pill_kind := ""
## True when the Out card is for a fall (actor.out_reason "fell"): the pill reads "Fell".
var _fell := false
var _fall_tween: Tween
## How far the Out card sits below the others, in px. Set by RealmShell from a share of the logical height.
var out_drop_px := 0.0
const _OUT_PORTRAIT_MIX := 0.25
const _OUT_HP_ALPHA := 0.7
var _bond_tag_counts: Dictionary = {}
var _on_dark := false
var _full_name := ""
var _fitting := false
var _bond_levels: Array = []
var _drop_held := false
# How much of the Out drop shows, 0..1. Below 1 only while the drop is animated.
var _drop_share := 1.0
var _drop_tween: Tween
## A card of the path screen takes focus, so Enter opens its details.
var opens_details := false:
	set(value):
		opens_details = value
		if value and focus_mode == Control.FOCUS_NONE:
			focus_mode = Control.FOCUS_ALL
# The status word the last snapshot gave (after any effect), and the word before it. The before word is only
# valid in the frame that changed it: the shell holds it in that same call, or never.
var _status := ""
var _prev_status := ""
var _prev_frame := -1
var _feedback: Tween
var _fallback: Tween
# The health the last snapshot gave (after any effect). The bar and label show it again at every settle.
var _hp := 0
var _max_hp := 1
var _has_hp := false
var _hp_tween: Tween
# Weight pass: the card squash and kick. The kick sits on a base x. A container sort during the squash writes another x; that x becomes the new base and is never overwritten at the end.
var _hit_tween: Tween
var _hit_on := false
var _hit_base_x := 0.0
var _hit_last_x := 0.0
var _hit_side := 1.0
var _hit_strength := 1.0
var _hp_start := 0.0
var _hp_low := 0.0
var _hp_power := 3.0

func _ready() -> void:
	focus_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	_status_row.resized.connect(_fit_row)
	status_label.minimum_size_changed.connect(_fit_row)
	name_label.resized.connect(_fit_name)
	_pointer.space_held_fn = Callable(self, "_never")
	_pointer.tap.connect(_on_pointer_tap)
	gui_input.connect(_on_gui_input)
	mouse_exited.connect(_release_glyph)
	_motion = StopMarkMotion.new(_stop_glyph, self)
	_party_glyph_slot.item_rect_changed.connect(_place_glyph)
	item_rect_changed.connect(_place_glyph)
	item_rect_changed.connect(_hold_out_drop)

## Side of the stop glyph in px.
func set_stop_glyph_px(px: float) -> void:
	_stop_glyph.custom_minimum_size = Vector2(px, px)
	# The slot also holds the waiting ring, which reaches past the glyph on each side, so the ring never covers the label.
	_party_glyph_slot.custom_minimum_size = Vector2(px + 2.0 * _ring_reach(), px)
	_place_glyph()


func _ring_reach() -> float:
	return -_wait_ring.offset_left


## An Echo's glyph sits at the bottom left corner, 1 px in. It goes further down only so far as the initials need.
func _echo_glyph_top(card_h: float, px: float) -> float:
	var font := portrait_label.get_theme_font("font")
	var font_px := portrait_label.get_theme_font_size("font_size")
	# The portrait is centred in the card, and the initials in the portrait.
	var baseline := ceilf((card_h + font.get_ascent(font_px) - font.get_descent(font_px)) * 0.5)
	return maxf(card_h - 1.0 - px, baseline)


## The party card keeps a slot for the glyph beside the label, so the card does not change width when the mark appears.
func _place_glyph() -> void:
	var px := _stop_glyph.custom_minimum_size.x
	var at := Vector2(1.0, _echo_glyph_top(size.y, px))
	if _is_party:
		at = _party_glyph_slot.global_position - global_position + Vector2(_ring_reach(), 0.0)
	_stop_glyph.offset_right = at.x + px
	_stop_glyph.offset_bottom = at.y + px
	_stop_glyph.offset_left = at.x
	_stop_glyph.offset_top = at.y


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
	_motion.wait(_wait_ring, false, presentation)
	focus_mode = Control.FOCUS_ALL if tex != null or _is_party or opens_details else Control.FOCUS_NONE
	accessibility_name = party_label.text if _is_party else (accessible_name if tex != null else _out_accessible_name())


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
	_portrait.color = Color.TRANSPARENT
	_party_glyph_slot.visible = true
	_token_disc.visible = true
	hp_bar.visible = false
	name_label.visible = false
	status_label.visible = false
	party_label.visible = true
	party_label.text = label
	focus_mode = Control.FOCUS_ALL
	accessibility_name = label
	_place_glyph()


## "2 Trusted, 1 Tense": `levels` is data.party_preview[].bond_levels, in its order. The level names come from the snapshot.
static func levels_line(levels: Array) -> String:
	var parts: PackedStringArray = []
	for g_v in levels:
		if g_v is Dictionary:
			parts.append("%d %s" % [int((g_v as Dictionary).get("count", 0)), str((g_v as Dictionary).get("tier_name", ""))])
	return ", ".join(parts)


## A card that shows a pill hides the bond tags.
static func tags_hidden_by_pill(kind: String) -> bool:
	return kind == "out" or kind == "needs_help"


## `tags` is the row's bond_tags: { friend, rival }, a key only for a count above 0. A chip is an icon (a heart for friends,
## crossed swords for rivals: the shape is the cue) and the count. The level counts (`levels`, the row's bond_levels) live in the
## tooltip and the accessible name through tag_line(); the card never types a bond word.
## Both sides show, friends first. When they do not fit beside the status word, both drop together (see _fit_row).
func set_bond_tags(tags: Dictionary, levels: Array = []) -> void:
	_bond_tag_counts = tags
	_bond_levels = levels
	var friends := int(tags.get("friend", 0))
	var rivals := int(tags.get("rival", 0))
	if friends > 0:
		_friend_tag_label.text = str(friends)
	if rivals > 0:
		_rival_tag_label.text = str(rivals)
	tooltip_text = tag_line()
	if not _is_party and not has_stop_glyph():
		accessibility_name = _out_accessible_name()
	_fit_row()


## The width the status row may use. It comes from the assigned card width, not from the row's own size: the row
## grows with its content, so a measure of it would accept what it already holds.
func _row_room() -> float:
	if custom_minimum_size.x <= 0.0:
		return _status_row.size.x
	var chrome := get_theme_stylebox("panel").get_minimum_size().x + float(_body_margin.get_theme_constant("margin_left")) \
		+ float(_body_margin.get_theme_constant("margin_right")) + _portrait.custom_minimum_size.x + float(_body_row.get_theme_constant("separation"))
	return custom_minimum_size.x - chrome


## The status word is never cut: what sits beside it yields when the row is too narrow. The Out pill loses its icon
## first (the word stays). The Needs help pill sits beside the word, else on the name row when the first whole word of the
## name leaves room for it, else it drops (the ring, the bar, the tooltip and the accessible name keep the cue). Tags drop together.
func _fit_row() -> void:
	if _fitting or _status_row == null:
		return
	_fitting = true
	var friends := int(_bond_tag_counts.get("friend", 0)) > 0
	var rivals := int(_bond_tag_counts.get("rival", 0)) > 0
	var sep := float(_status_row.get_theme_constant("separation"))
	var room := _row_room()
	var measured := room >= 1.0 and _status_row.size.x >= 1.0
	var left := room - (status_label.get_minimum_size().x if status_label.visible else 0.0)
	_out_pill.visible = pill_kind == "out"
	_out_pill_icon.visible = true
	if _out_pill.visible and measured and left < sep + _out_pill.get_combined_minimum_size().x:
		_out_pill_icon.visible = false
	var help_wanted := pill_kind == "needs_help" and measured
	var beside := help_wanted and sep + _help_pill.get_combined_minimum_size().x <= left
	var on_name := false
	if help_wanted and not beside and name_label.visible and not _full_name.is_empty():
		var first := _full_name.split(" ", false)[0]
		var first_w := name_label.get_theme_font("font").get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, name_label.get_theme_font_size("font_size")).x
		on_name = first_w + float(_name_row.get_theme_constant("separation")) + _help_pill_name.get_combined_minimum_size().x <= room
	_help_pill.visible = beside
	_help_pill_name.visible = on_name
	# What a taller name row takes, the status row gives back (tags are hidden with this pill), so the card keeps its height.
	var taken := maxf(0.0, _help_pill_name.get_combined_minimum_size().y - name_label.get_combined_minimum_size().y) if on_name else 0.0
	_status_row.custom_minimum_size.y = maxf(0.0, _row_floor - taken)
	# Friend and rival are equal: every present tag shows, or none does. The count stays in the tooltip and the accessible name.
	var show_tags := false
	if measured and not tags_hidden_by_pill(pill_kind) and (friends or rivals):
		var gap := float(_bond_tags.get_theme_constant("separation"))
		var need := (_friend_tag.get_combined_minimum_size().x if friends else 0.0) + (_rival_tag.get_combined_minimum_size().x if rivals else 0.0) \
			+ (gap if friends and rivals else 0.0)
		show_tags = sep + need <= left
	var show_friend := show_tags and friends
	var show_rival := show_tags and rivals
	_friend_tag.visible = show_friend
	_rival_tag.visible = show_rival
	_bond_tags.visible = show_friend or show_rival
	_fitting = false
	_fit_name()


## The name is never cut inside a word: trailing words shrink to an initial ("Emmanuel A."), then drop, until the line fits.
## The first word always stays whole.
## The full name stays in the tooltip and in display_name(). A single word wider than the room is the only case the label clips.
func _fit_name() -> void:
	var room := _row_room()
	if _help_pill_name.visible:
		room -= float(_name_row.get_theme_constant("separation")) + _help_pill_name.get_combined_minimum_size().x
	if room < 1.0 or _full_name.is_empty():
		return
	var font := name_label.get_theme_font("font")
	var font_size := name_label.get_theme_font_size("font_size")
	var shown := fit_words(_full_name, room, func(t: String) -> float: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	name_label.text = shown
	name_label.tooltip_text = _full_name if shown != _full_name else ""


## The longest form of `full` whose measured width fits `room`: the name, then trailing words as an initial, then the
## first word alone. `measure` maps text to its width. Never cuts inside a word. Shared by the card and the choice bar.
static func fit_words(full: String, room: float, measure: Callable) -> String:
	var words := full.split(" ", false)
	var shown := full
	var k := words.size()
	while k > 1 and float(measure.call(shown)) > room:
		k -= 1
		var parts := PackedStringArray()
		for i in words.size():
			parts.append(words[i] if i < k else words[i].substr(0, 1) + ".")
		shown = " ".join(parts)
	if words.size() > 1 and float(measure.call(shown)) > room:
		shown = words[0]
	return shown


## Sets the pill the card shows and applies the hide rule again. "out" also gives the card the Out look:
## ink edge, grey portrait, dim health, the pill and its drop. Colour alone is never the cue: the pill word is.
func set_pill(kind: String) -> void:
	pill_kind = kind
	var out := kind == "out"
	_out_pill.visible = out
	_help_pill.visible = kind == "needs_help"
	if kind == "needs_help":
		_help_pill_label.text = StageWhyText.text("ui", "pill_needs_help")
		_help_pill_name_label.text = _help_pill_label.text
	theme_type_variation = &"EchoCardOut" if out else &""
	_portrait.color = _out_portrait_color() if out else _portrait_rest
	# Dims the painted bar only: the health text stays at full strength, so it keeps its contrast (D-162).
	hp_bar.art_alpha = _OUT_HP_ALPHA if out else 1.0
	hp_bar.show_low_mark = not out
	if out:
		_out_pill_label.text = StageWhyText.text("ui", "pill_fell" if _fell else "pill_out")
	accessibility_name = _out_accessible_name()
	_fit_row()
	_hold_out_drop()


## The portrait with its hue taken out, mixed a quarter toward the card fill (the mockup's 75 percent grey).
func _out_portrait_color() -> Color:
	var grey := Color.from_hsv(0.0, 0.0, _portrait_rest.get_luminance())
	var fill := (get_theme_stylebox("panel") as StyleBoxFlat).bg_color
	return grey.lerp(Color(fill, 1.0), _OUT_PORTRAIT_MIX)


## The card's spoken name: the name, the pill word and the side counts. "" for a plain card without tags.
func _out_accessible_name() -> String:
	var tags := tag_line()
	var low := hp_bar.visible and hp_bar.show_low_mark and hp_bar.is_low()
	if _is_party or (pill_kind == "" and tags.is_empty() and not low):
		return ""
	var parts: PackedStringArray = [_full_name]
	if low:
		parts.append(StageWhyText.text("ui", "health_low_spoken"))
	if pill_kind != "":
		parts.append(_out_pill_label.text if pill_kind == "out" else _help_pill_label.text)
	if not tags.is_empty():
		parts.append(tags)
	return ", ".join(parts)


## The bond counts by level as one line. "" when the card has none.
func tag_line() -> String:
	return levels_line(_bond_levels)


## Pill text and seat icon sides in px (a share of the logical height, set by RealmShell), and the drop of the Out card.
func set_out_px(text_px: int, icon_px: float, drop_px: float) -> void:
	_out_pill_label.add_theme_font_size_override("font_size", text_px)
	_help_pill_label.add_theme_font_size_override("font_size", text_px)
	_help_pill_name_label.add_theme_font_size_override("font_size", text_px)
	_out_pill_icon.custom_minimum_size = Vector2(icon_px, icon_px)
	out_drop_px = drop_px
	_hold_row_height()
	_hold_out_drop()


## The parent container puts every card at the top of its row. The Out card sits lower, same size, so the
## drop is written after each sort. Writing the same value again does nothing, so this cannot loop.
func _hold_out_drop() -> void:
	var want := out_drop_px * _drop_share if pill_kind == "out" else 0.0
	if want == 0.0 and not _drop_held:
		return
	_drop_held = want != 0.0
	if get_parent() is Container and position.y != want:
		position.y = want


## Tag text and icon size in px (a share of the logical height, set by RealmShell).
func set_bond_tag_px(px: int, icon_px: float) -> void:
	_friend_tag_label.add_theme_font_size_override("font_size", px)
	_rival_tag_label.add_theme_font_size_override("font_size", px)
	for tag: Control in [_friend_tag, _rival_tag]:
		(tag.find_children("*", "TextureRect", true, false)[0] as Control).custom_minimum_size = Vector2(icon_px, icon_px)
		# 3 px above and below the icon, so it does not fill its chip.
		tag.custom_minimum_size.y = icon_px + 6.0
	_hold_row_height()
	_fit_row()


## The status row keeps one height, chip shown or not, so a card does not grow when a tag or a pill appears. 24 holds the
## largest tag (18 icon) and keeps the card at 76.
func _hold_row_height() -> void:
	var tallest := 24.0
	for chip: Control in [_friend_tag, _rival_tag, _out_pill, _help_pill]:
		tallest = maxf(tallest, chip.get_combined_minimum_size().y)
	_row_floor = tallest
	_status_row.custom_minimum_size.y = tallest


func stop_glyph_rect() -> Rect2:
	return _stop_glyph.get_global_rect()


## The mark waits for the Keeper's answer: a ring round the glyph. Only a card that holds a glyph shows it.
func set_stop_waiting(on: bool) -> void:
	_wait_ring.self_modulate = _WAIT_INK if _is_party else _WAIT_GOLD
	_motion.wait(_wait_ring, on and _stop_glyph.visible, presentation)


func is_stop_waiting() -> bool:
	return _wait_ring.visible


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
	_kill(_drop_tween)
	_set_drop(1.0)


## The Out look, with the card sliding down to its drop over `seconds` (mockup v4). Reduced motion: at once.
func play_out_drop(seconds: float) -> void:
	_kill(_drop_tween)
	if StopMarkMotion.reduced or seconds <= 0.0:
		set_pill("out")
		return
	_drop_share = 0.0
	set_pill("out")
	_drop_tween = create_tween()
	_drop_tween.tween_method(_set_drop, 0.0, 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_drop(share: float) -> void:
	_drop_share = share
	_hold_out_drop()


## An effect is about to fire: the card keeps the word it had, and the health from before when `hp_before` is given
## (more than the real health), until the impact beat. A fallback timer releases the hold when no impact arrives.
## Reduced motion holds nothing.
func hold_before(hp_before: int = -1) -> void:
	if StopMarkMotion.reduced:
		return
	if _has_hp and hp_before > _hp:
		_show_hp(hp_before)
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


## Seconds from the impact beat to the start of this card's reaction: the hit-stop, then the stagger of its place in the bar.
static func reaction_delay(p: Dictionary, order: int) -> float:
	return StopMarkMotion.pres(p, "hazard_token_hitstop_seconds", 0.06) \
		+ float(order) * StopMarkMotion.pres(p, "damage_number_stagger_seconds", 0.06)


## Which way a hurt card sends its number: even place in the bar right (+1), odd left (-1). The card kicks the other way.
static func side_for(order: int) -> float:
	return 1.0 if order % 2 == 0 else -1.0


## The squash and kick `t` seconds after the reaction starts: x is the scale on x, y the scale on y, z the kick factor
## (multiply by the card width share and the side). One decaying oscillation: it starts squashed at once, bounces, rests.
static func hit_pose(p: Dictionary, t: float) -> Vector3:
	var start := StopMarkMotion.pres(p, "hit_squash_start_seconds", 0.1)
	var end := maxf(start + 0.001, StopMarkMotion.pres(p, "hit_squash_end_seconds", 0.5))
	var q := clampf((t - start) / (end - start), 0.0, 1.0)
	var sq := exp(-StopMarkMotion.pres(p, "hit_squash_decay", 5.0) * q) * cos(StopMarkMotion.pres(p, "hit_squash_frequency", 22.0) * q)
	var kick := exp(-StopMarkMotion.pres(p, "hit_kick_decay", 6.0) * q) * sin(StopMarkMotion.pres(p, "hit_kick_frequency", 20.0) * q)
	return Vector3(
		1.0 + StopMarkMotion.pres(p, "hit_squash_x_widen", 0.05) * maxf(0.0, -sq),
		1.0 - StopMarkMotion.pres(p, "hit_squash_y_down", 0.14) * maxf(0.0, sq) + StopMarkMotion.pres(p, "hit_squash_y_up", 0.06) * minf(0.0, sq),
		kick)


## The one entry point for the hurt reaction of the card: a squash and a sideways kick, card-local, transform only (layout stays).
## `order` is the card's place in the bar. `strength` scales the whole motion, so the camera shake pass can merge or scale it.
## Reduced motion shows the card at rest.
func play_hit(order: int = 0, strength: float = 1.0) -> void:
	_kill(_hit_tween)
	if StopMarkMotion.reduced:
		_settle_hit()
		return
	_hit_side = side_for(order)
	_hit_strength = strength
	var end := StopMarkMotion.pres(presentation, "hit_squash_end_seconds", 0.5)
	_hit_tween = create_tween()
	_hit_tween.tween_method(_set_hit, 0.0, end, end).set_delay(reaction_delay(presentation, order))
	_hit_tween.tween_callback(_settle_hit)


func _set_hit(t: float) -> void:
	if not _hit_on:
		_hit_on = true
		_hit_last_x = NAN
		pivot_offset = Vector2(size.x * 0.5, size.y)
	var pose := hit_pose(presentation, t)
	scale = Vector2(1.0 + (pose.x - 1.0) * _hit_strength, 1.0 + (pose.y - 1.0) * _hit_strength)
	var share := StopMarkMotion.pres(presentation, "hit_kick_card_width_share", 0.018)
	var kick := -_hit_side * share * size.x * pose.z * _hit_strength
	if position.x != _hit_last_x:
		_hit_base_x = position.x
	position.x = _hit_base_x + kick
	_hit_last_x = position.x


## Scale 1 and the old position again, exactly. Touches the transform only when a squash ran.
func _settle_hit() -> void:
	_kill(_hit_tween)
	if _hit_on:
		_hit_on = false
		scale = Vector2.ONE
		if position.x == _hit_last_x:
			position.x = _hit_base_x
		pivot_offset = Vector2.ZERO


## The effect hurt this Echo: the bar drops from `hp_before` fast then slower (ease-out power curve) to a little below the real health,
## then recoils back to it, with one white-fill pulse (alpha up, same hue). The label shows the new health when the drop starts.
## The drop starts after the hit-stop and the stagger. Reduced motion shows the real health at once.
func play_hp_drop(hp_before: int, order: int = 0) -> void:
	if StopMarkMotion.reduced or not _has_hp or hp_before <= _hp:
		_settle_hp()
		return
	_kill(_fallback)
	_kill(_hp_tween)
	var p := presentation
	var delay := reaction_delay(p, order)
	var drop := StopMarkMotion.pres(p, "hp_drop_seconds", 0.35)
	var flash_half := StopMarkMotion.pres(p, "hp_flash_seconds", 0.2) * 0.5
	var peak := StopMarkMotion.pres(p, "hp_flash_alpha_peak", 0.75)
	var rest := StopMarkMotion.pres(p, "hp_flash_alpha_rest", 0.4)
	_hp_power = maxf(1.0, StopMarkMotion.pres(p, "hp_drop_ease_power", 3.0))
	_hp_start = float(hp_before)
	_hp_low = float(_hp) - StopMarkMotion.pres(p, "hp_drop_recoil_share", 0.03) * float(_max_hp)
	_show_hp(hp_before)
	_hp_tween = create_tween().set_parallel(true)
	_hp_tween.tween_callback(_set_hp_label.bind(_hp)).set_delay(delay)
	_hp_tween.tween_method(_set_hp_drop, 0.0, 1.0, drop).set_delay(delay)
	_hp_tween.tween_method(_set_hp_recoil, 0.0, 1.0, StopMarkMotion.pres(p, "hp_drop_recoil_seconds", 0.2)).set_delay(delay + drop)
	_hp_tween.tween_property(hp_bar, "flash", peak - rest, flash_half).set_delay(delay)
	_hp_tween.tween_property(hp_bar, "flash", 0.0, flash_half).set_delay(delay + flash_half)
	_hp_tween.chain().tween_callback(_settle_hp)


func _set_hp_drop(t: float) -> void:
	hp_bar.value = lerpf(_hp_start, _hp_low, 1.0 - pow(1.0 - t, _hp_power))


func _set_hp_recoil(t: float) -> void:
	hp_bar.value = lerpf(_hp_low, float(_hp), 1.0 - pow(1.0 - t, _hp_power))


## The Echo fell in this step (D-27, ACTION-24): the card stays as it was until the health has dropped, then turns into
## the Out card with "Fell". Reduced motion shows the Out card at once.
func play_fall(delay: float) -> void:
	_kill(_fall_tween)
	if StopMarkMotion.reduced or pill_kind != "out":
		return
	set_pill("")
	_fall_tween = create_tween()
	_fall_tween.tween_interval(delay)
	_fall_tween.tween_callback(play_out_drop.bind(StopMarkMotion.pres(presentation, "out_card_drop_seconds", 0.25)))


func health() -> int:
	return _hp if _has_hp else -1


## Ends any feedback or hold at once and shows the real word. The one safe point: setup() and every press call it.
func settle_feedback() -> void:
	if _fall_tween != null and _fall_tween.is_valid():
		set_pill("out")
	_kill(_fall_tween)
	_kill(_fallback)
	_kill(_feedback)
	_dim.color.a = 0.0
	_chip.visible = false
	_chip.scale = Vector2.ONE
	_settle_hit()
	_settle_hp()
	if _status != "":
		_show_status(_status)


func _settle_hp() -> void:
	_kill(_hp_tween)
	hp_bar.flash = 0.0
	if _has_hp:
		_show_hp(_hp)


func _show_hp(hp: int) -> void:
	hp_bar.value = clampi(hp, 0, _max_hp)
	_set_hp_label(hp)


func _set_hp_label(hp: int) -> void:
	hp_bar.set_numbers(hp, _max_hp)


func _show_status(status: String) -> void:
	status_label.text = EmotionPresentation.display_name(status)
	status_label.theme_type_variation = &"RealmModalBody" if _on_dark else EmotionPresentation.text_theme(status)


## The one place for the colours of a dark card. Only the ally and spirit cards override the panel, and their fill is dark.
func _apply_card_colours() -> void:
	_on_dark = has_theme_stylebox_override("panel")
	name_label.theme_type_variation = &"RealmModalBody" if _on_dark else &""
	if _status != "":
		_show_status(_status)


func _set_dim(q: float) -> void:
	_dim.color.a = StopMarkMotion.pres(presentation, "emotion_dim_peak", 0.55) * sin(PI * q)


## Fades in over the first 15 percent, holds, fades out over the last 30 percent. The scale pops over the fade-in with a
## back-out overshoot from 1 to the peak.
func _set_chip(q: float) -> void:
	_chip.visible = true
	_chip.modulate.a = q / 0.15 if q < 0.15 else ((1.0 - q) / 0.3 if q > 0.7 else 1.0)
	var peak := StopMarkMotion.pres(presentation, "emotion_chip_scale_peak", 1.08)
	var pop := StopMarkMotion.back_out(clampf(q / 0.15, 0.0, 1.0), StopMarkMotion.pres(presentation, "emotion_chip_pop_overshoot", 2.2))
	_chip.scale = Vector2.ONE * (1.0 + (peak - 1.0) * pop)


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
	return _full_name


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
	_apply_card_colours()

	_actor_id = str(actor.get("id", ""))
	var name_str := str(actor.get("name", "?"))
	_full_name = name_str
	name_label.text     = name_str
	_fit_name()
	portrait_label.text = name_str.substr(0, 2).to_upper()

	if actor.has("hp") and actor.has("max_hp"):
		var hp: int     = int(actor.get("hp", 0))
		var max_hp: int = maxi(1, int(actor.get("max_hp", 1)))
		hp_bar.max_value = max_hp
		hp_bar.value     = clampi(hp, 0, max_hp)
		hp_bar.set_numbers(hp, max_hp)
		hp_bar.visible   = true
		_hp = hp
		_max_hp = max_hp
		_has_hp = true
	else:
		hp_bar.visible = false
		_has_hp = false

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
	var tags_v: Variant = actor.get("bond_tags", {})
	var levels_v: Variant = actor.get("bond_levels", [])
	set_bond_tags(tags_v if tags_v is Dictionary else {}, levels_v if levels_v is Array else [])
	# A benched Echo is drawn as the Out card. A row with no status field (the fight bar's benched row) shows no word: normalize() would invent one.
	var benched := bool(actor.get("benched", false))
	_fell = str(actor.get("out_reason", "")) == "fell"
	if benched:
		status_label.visible = str(actor.get("emotional_status", "")).strip_edges() != ""
		set_pill("out")
	else:
		status_label.visible = true
		if pill_kind == "out":
			set_pill("")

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
	_apply_card_colours()

## Applies the base card bind, then promotes the card to the combat RECRUITED_ALLY slot:
## reveals the Mist Blue "⊕ ALLY" badge and paints the Mist Blue accent border. Unlike the
## GUIDE_SPIRIT variant, an ally is a normal party-side card — it renders inline in the echo
## bar loop, not in the single dedicated spirit slot. Non-ally cards never call this.
func setup_ally(actor: Dictionary) -> void:
	setup(actor)
	ally_badge.visible = true
	# Mist Blue left-border accent — authored as EchoCardAllyAccent.tres, toggled on here only.
	add_theme_stylebox_override("panel", _ALLY_PANEL_STYLE)
	_apply_card_colours()
