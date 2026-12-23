class_name BarkPopupLayer
extends Control

# V2-VOICE-002: Simultaneous per-actor bark popup layer for CombatBoardScreen.
#
# Each echo can show their own speech bubble at the same time.
# Positions update every render pass so bubbles follow moving tokens.
# Reactions appear 0.4s after their trigger (call-and-response feel).
#
# Popup visual spec (Living Grove Design System) — authored in BarkPopupLayer.tscn:
#   Original   : Dark forest green panel, Akan Gold border, rounded corners, triangle tail
#   Reaction   : Warm cream panel, amber border, rounded corners, triangle tail
#   Divergence : Indigo panel, bright gold border, rounded corners, triangle tail —
#                V2-PROG-012: the moment an Echo's own judgment out-votes the
#                Directive (bark_context == "combat_divergence"). Indigo (Adire
#                cloth) reads as depth/self-possession, deliberately distinct
#                from the red urgent banner (CombatBoardScreen.gd), which owns
#                danger — see StyleBoxFlat_diverge in the .tscn for the rationale.
#
# This .gd only sets text, position, modulate, and drives Tweens.
# No nodes or StyleBoxes are created here (Lesson 5).

# ── scene refs ───────────────────────────────────────────────────────────────
@onready var _original_template: Control = $BarkPopupOriginal
@onready var _reaction_template: Control = $BarkPopupReaction
@onready var _divergence_template: Control = $BarkPopupDivergence
@onready var _card_template: Control = $BarkPopupCard

## A tap, Enter or Space on a card bubble. The bubble is gone when this fires.
signal dismissed(key: String)

# ── state ────────────────────────────────────────────────────────────────────
# actor_id → { "node": Control, "tween": Tween, "offset": Vector2 }
var _active_popups: Dictionary = {}

# Duration constants (seconds)
const HOLD_DURATION: float      = 2.5
const FADE_IN_DURATION: float   = 0.15
const FADE_OUT_DURATION: float  = 0.5
const REACTION_DELAY: float     = 0.4   # reactions appear this many seconds after originals

# Pixel offsets from the actor token screen position (bubble center → token)
const ORIGINAL_OFFSET: Vector2 = Vector2(0.0, -72.0)
const REACTION_OFFSET: Vector2 = Vector2(28.0, -50.0)
const REACTION_PREFIX: String  = "↩ "


func _ready() -> void:
	if _original_template:
		_original_template.visible = false
	if _reaction_template:
		_reaction_template.visible = false
	if _divergence_template:
		_divergence_template.visible = false
	if _card_template:
		_card_template.visible = false
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows bark events. Originals appear immediately; reactions after REACTION_DELAY seconds.
## A second bark for the same actor replaces the existing popup (refreshes text + duration).
## An event with `persist: true` skips the hold and fade-out: it stays until clear_all() or a replacing bark.
func show_barks(bark_events: Array) -> void:
	var originals: Array = []
	var reactions: Array = []
	for ev_v in bark_events:
		if not (ev_v is Dictionary):
			continue
		if bool(ev_v.get("is_response", false)):
			reactions.append(ev_v)
		else:
			originals.append(ev_v)

	for ev in originals:
		_show_bark_popup(ev)

	if not reactions.is_empty():
		get_tree().create_timer(REACTION_DELAY).timeout.connect(
			func() -> void:
				for ev in reactions:
					_show_bark_popup(ev),
			CONNECT_ONE_SHOT
		)


## Repositions all active popups to match current actor positions.
## Removes popups for actors no longer present (dead / left combat).
## positions: Dictionary — actor_id (String) → screen_pos (Vector2) in BarkPopupLayer local space.
func update_actor_positions(positions: Dictionary) -> void:
	var dead_ids: Array = []
	for actor_id in _active_popups.keys():
		if not positions.has(actor_id):
			dead_ids.append(actor_id)
			continue
		var entry: Dictionary = _active_popups[actor_id]
		var popup: Control = entry.get("node")
		if popup == null or not is_instance_valid(popup):
			dead_ids.append(actor_id)
			continue
		var offset: Vector2 = entry.get("offset", ORIGINAL_OFFSET)
		var screen_pos: Vector2 = positions[actor_id]
		var sz: Vector2 = popup.size
		if sz == Vector2.ZERO:
			sz = popup.get_combined_minimum_size()
		popup.position = screen_pos + offset - sz * 0.5

	for actor_id in dead_ids:
		_kill_popup(actor_id)


## The screen rect of every live popup (the layer does not follow the camera, so these are screen px).
func popup_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for entry: Dictionary in _active_popups.values():
		var popup := entry.get("node") as Control
		if popup != null and is_instance_valid(popup):
			var sz := popup.size if popup.size != Vector2.ZERO else popup.get_combined_minimum_size()
			out.append(Rect2(popup.get_global_transform_with_canvas().origin, sz * popup.get_global_transform_with_canvas().get_scale()))
	return out


## True while a popup for this actor is alive.
func has_popup(actor_id: String) -> bool:
	return _active_popups.has(actor_id)


## Kills all active popups immediately. Call on combat-end.
func clear_all() -> void:
	for actor_id in _active_popups.keys().duplicate():
		_kill_popup(actor_id)
	clear_card_barks()


# ── card barks ───────────────────────────────────────────────────────────────
# A card bubble sits above one Control (an Echo card), has no speaker name and stays until it is
# dismissed. It is an overlay (D-89): it never changes any layout. Placement follows the card every frame.

const _CARD_MIN_WIDTH: float = 96.0
const _CARD_TAIL_INSET: float = 12.0
const _CARD_NEIGHBOUR_GAP: float = 8.0
const CARD_MIN_TARGET: float = 48.0

# key → { "node": Control, "line": String, "anchor": Control, "clip": Control, "tween": Tween }
var _card_popups: Dictionary = {}
var _card_sizes: Dictionary = {}
var _card_bounds: Rect2 = Rect2()


## Sizes of the card bubble, all from the logical screen size. Heights are shares of the height, the
## width is a share of the width; each has a floor and a cap.
static func card_sizes(pres: Dictionary, logical: Vector2) -> Dictionary:
	var bubble := maxf(CARD_MIN_TARGET, ShareSize.px(pres, "card_bark_bubble", logical.y, 0.0667, 48.0, 64.0))
	var tail := ShareSize.px(pres, "card_bark_tail", logical.y, 0.0125, 9.0, 14.0)
	var gap := ShareSize.px(pres, "card_bark_gap", logical.y, 0.0056, 4.0, 8.0)
	return {
		"bubble_h": bubble, "tail_h": tail, "tail_w": roundf(tail * 16.0 / 9.0), "gap": gap,
		"mark": ShareSize.px(pres, "card_bark_mark", logical.y, 0.025, 15.0, 26.0),
		"max_w": ShareSize.px(pres, "card_bark_width", logical.x, 0.21, 220.0, 340.0),
	}


## Makes the card bubbles equal `entries`: [{ key, line, anchor: Control, clip: Control or null }].
## A key with the same line stays as it is (no new fade); a new key or a new line gets a fresh bubble.
## `bounds` is the area a bubble may use, in this layer's space. `clip` hides the bubble when its card scrolls out of view.
func sync_card_barks(entries: Array, sizes: Dictionary, bounds: Rect2, reduced: bool = false, fade_seconds: float = FADE_IN_DURATION) -> void:
	_card_sizes = sizes
	_card_bounds = bounds
	var wanted: Dictionary = {}
	for e: Dictionary in entries:
		wanted[str(e["key"])] = e
	for key: String in _card_popups.keys().duplicate():
		if not wanted.has(key) or str(_card_popups[key]["line"]) != str(wanted[key]["line"]):
			_kill_card(key)
	for e: Dictionary in entries:
		var key := str(e["key"])
		if not _card_popups.has(key):
			_make_card(key, str(e["line"]), reduced, fade_seconds)
		_card_popups[key]["anchor"] = e["anchor"]
		var speaker := e["anchor"] as EchoCardItem
		if speaker != null:
			card_bark_button(key).accessibility_name = "%s: %s" % [speaker.display_name(), str(e["line"])]
		_card_popups[key]["clip"] = e.get("clip")
		_size_card(key)
	_place_cards()
	set_process(not _card_popups.is_empty())


func clear_card_barks() -> void:
	for key: String in _card_popups.keys().duplicate():
		_kill_card(key)
	set_process(false)


func has_card_bark(key: String) -> bool:
	return _card_popups.has(key)


func card_bark_node(key: String) -> Control:
	return _card_popups[key]["node"] if _card_popups.has(key) else null


func card_bark_button(key: String) -> Button:
	var node := card_bark_node(key)
	return node.get_node("BarkCardButton") as Button if node != null else null


## The screen rect of one card bubble, tail included.
func card_bark_rect(key: String) -> Rect2:
	var node := card_bark_node(key)
	if node == null:
		return Rect2()
	return Rect2(node.get_global_transform_with_canvas().origin, node.size)


func _process(_delta: float) -> void:
	_place_cards()


func _make_card(key: String, line: String, reduced: bool, fade_seconds: float) -> void:
	var popup: Control = _card_template.duplicate()
	add_child(popup)
	popup.visible = true
	popup.modulate.a = 0.0
	var button := popup.get_node("BarkCardButton") as Button
	button.text = line
	button.pressed.connect(_on_card_pressed.bind(key))
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(popup, "modulate:a", 1.0, fade_seconds)
	if not reduced:
		popup.scale = Vector2(0.9, 0.9)
		tween.tween_property(popup, "scale", Vector2.ONE, fade_seconds)
	_card_popups[key] = { "node": popup, "line": line, "anchor": null, "clip": null, "tween": tween }


func _size_card(key: String) -> void:
	var popup: Control = _card_popups[key]["node"]
	var button := popup.get_node("BarkCardButton") as Button
	_size_cross(button.get_node("BarkCardClose") as Control, float(_card_sizes.get("mark", 18.0)))
	var font := button.get_theme_font("font")
	var text_w := ceilf(font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x)
	var width := clampf(text_w + button.get_theme_stylebox("normal").get_minimum_size().x + 2.0, _CARD_MIN_WIDTH, float(_card_sizes.get("max_w", 270.0)))
	# The height is authored here: a wrapped Button reports its wrapped height only after a layout pass.
	var margins := button.get_theme_stylebox("normal").get_minimum_size()
	var text_h := ceilf(font.get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, width - margins.x, button.get_theme_font_size("font_size")).y)
	button.custom_minimum_size = Vector2(width, maxf(float(_card_sizes.get("bubble_h", CARD_MIN_TARGET)), text_h + margins.y))
	var tail_h := float(_card_sizes.get("tail_h", 9.0))
	var tail_w := float(_card_sizes.get("tail_w", 16.0))
	(popup.get_node("BarkTailRow") as Control).custom_minimum_size.y = tail_h
	var tail := popup.get_node("BarkTailRow/BarkTail") as Control
	tail.size = Vector2(tail_w, tail_h)
	popup.reset_size()


## The cross is two strokes, so `mark` is the size the player sees. It stays in the button's right content margin (authored for
## the largest mark), so the line never runs under it. A round cap reaches half a width past its point.
func _size_cross(cross: Control, mark: float) -> void:
	cross.offset_left = cross.offset_right - mark
	cross.offset_top = -mark * 0.5
	cross.offset_bottom = mark * 0.5
	var width := mark * 0.125
	var low := width * 0.5
	var high := mark - low
	var strokes := [[Vector2(low, low), Vector2(high, high)], [Vector2(low, high), Vector2(high, low)]]
	for i in strokes.size():
		var stroke := cross.get_child(i) as Line2D
		stroke.width = width
		stroke.points = PackedVector2Array(strokes[i])


## Puts each bubble fully above its card, centred on it. A bubble that would leave `bounds` is moved inside, and
## neighbours that would touch are pushed apart; the tail keeps pointing at the card centre.
func _place_cards() -> void:
	var to_local := get_global_transform_with_canvas().affine_inverse()
	var gap := float(_card_sizes.get("gap", 4.0))
	var shown: Array = []
	for key: String in _card_popups.keys():
		var entry: Dictionary = _card_popups[key]
		var popup: Control = entry["node"]
		var anchor := entry["anchor"] as Control
		var clip := entry["clip"] as Control
		var live := anchor != null and is_instance_valid(anchor) and anchor.is_visible_in_tree()
		var card := Rect2()
		if live:
			var xf := anchor.get_global_transform_with_canvas()
			card = Rect2(to_local * xf.origin, anchor.size * xf.get_scale())
			if clip != null and is_instance_valid(clip):
				var cxf := clip.get_global_transform_with_canvas()
				var view := Rect2(to_local * cxf.origin, clip.size * cxf.get_scale())
				live = view.has_point(card.get_center())
		popup.visible = live
		popup.size = popup.get_combined_minimum_size()
		if live:
			shown.append({ "popup": popup, "card": card, "x": card.get_center().x - popup.size.x * 0.5 })
	shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["card"].get_center().x < b["card"].get_center().x)
	var left := _card_bounds.position.x
	var right := _card_bounds.end.x
	var cursor := left
	for item: Dictionary in shown:
		var w: float = (item["popup"] as Control).size.x
		item["x"] = maxf(maxf(float(item["x"]), cursor), left)
		cursor = float(item["x"]) + w + _CARD_NEIGHBOUR_GAP
	var limit := right
	for i in range(shown.size() - 1, -1, -1):
		var item: Dictionary = shown[i]
		var w: float = (item["popup"] as Control).size.x
		item["x"] = minf(float(item["x"]), limit - w)
		limit = float(item["x"]) - _CARD_NEIGHBOUR_GAP
	for item: Dictionary in shown:
		var popup: Control = item["popup"]
		var card: Rect2 = item["card"]
		var x := maxf(float(item["x"]), left)
		# Fully above the card. Only a card too near the top of the bounds moves the bubble down (it stays on screen).
		popup.position = Vector2(x, maxf(card.position.y - gap - popup.size.y, _card_bounds.position.y))
		popup.pivot_offset = Vector2(popup.size.x * 0.5, popup.size.y)
		var tail := popup.get_node("BarkTailRow/BarkTail") as Control
		tail.position.x = clampf(card.get_center().x - x - tail.size.x * 0.5, _CARD_TAIL_INSET, maxf(_CARD_TAIL_INSET, popup.size.x - tail.size.x - _CARD_TAIL_INSET))


func _on_card_pressed(key: String) -> void:
	_kill_card(key)
	set_process(not _card_popups.is_empty())
	dismissed.emit(key)


func _kill_card(key: String) -> void:
	if not _card_popups.has(key):
		return
	var entry: Dictionary = _card_popups[key]
	var tw := entry["tween"] as Tween
	if tw != null:
		tw.kill()
	var node := entry["node"] as Control
	if node != null and is_instance_valid(node):
		node.get_parent().remove_child(node)
		node.queue_free()
	_card_popups.erase(key)


# ── internal ─────────────────────────────────────────────────────────────────

const _TEMPLATE_KIND_DIVERGENCE: String = "divergence"
const _TEMPLATE_KIND_REACTION: String   = "reaction"
const _TEMPLATE_KIND_ORIGINAL: String   = "original"

## Contexts that route to the BarkPopupDivergence template. combat_divergence
## is V2-PROG-012's report of her judgment against the standing Directive.
## combat_guidance_object, _refuse and _interpret are V2-COMBAT-003 phase 9-10
## (TEMPORARY — V2-COMBAT-004 removes this bark surface and replaces it with
## real UI): her answer to the Keeper's suggestion (GuidanceContribution.gd).
## These are different moments with different inputs — they share only this
## visual template, never a context key.
const _DIVERGENCE_TEMPLATE_CONTEXTS: Array = [
	"combat_divergence", "combat_guidance_object", "combat_guidance_refuse",
	"combat_guidance_interpret"
]


## Pure selection logic — no scene tree, no nodes, just the bark_context/
## is_response inputs mapped to which template kind an event resolves to.
## Extracted (V2-PROG-012 playtest fix review) so the three-way choice can be
## unit-tested without a live SceneTree host — see tests/BarkPopupLayerTests.gd.
##
## V2-PROG-012: divergence takes precedence over reaction styling. In practice
## the two never coexist on the same event — ActorStateMachine._check_reactive_bark()
## always overwrites _bark_context (to "combat_rally_ally") in the SAME assignment
## that sets _bark_is_response = true, so a divergence bark is never also flagged
## as a reaction. This ordering is still explicit (not accidental) so the
## structurally-distinct divergence template wins if that upstream invariant
## ever changes.
static func resolve_template_kind(bark_context: String, is_response: bool) -> String:
	if _DIVERGENCE_TEMPLATE_CONTEXTS.has(bark_context):
		return _TEMPLATE_KIND_DIVERGENCE
	elif is_response:
		return _TEMPLATE_KIND_REACTION
	else:
		return _TEMPLATE_KIND_ORIGINAL


func _template_for_kind(kind: String) -> Control:
	match kind:
		_TEMPLATE_KIND_DIVERGENCE:
			return _divergence_template
		_TEMPLATE_KIND_REACTION:
			return _reaction_template
		_:
			return _original_template


func _show_bark_popup(ev: Dictionary) -> void:
	var actor_id: String  = str(ev.get("actor_id", ""))
	var bark_line: String = str(ev.get("bark_line", ""))
	if bark_line.is_empty() or actor_id.is_empty():
		return

	# Replace existing popup for this actor (same echo barking again).
	if _active_popups.has(actor_id):
		_kill_popup(actor_id)

	var is_response: bool = bool(ev.get("is_response", false))
	var bark_context: String = str(ev.get("bark_context", ""))
	var template_kind: String = resolve_template_kind(bark_context, is_response)
	var is_divergence: bool = template_kind == _TEMPLATE_KIND_DIVERGENCE

	var template: Control = _template_for_kind(template_kind)
	if template == null:
		return

	var popup: Control = template.duplicate()
	add_child(popup)
	popup.visible = true
	popup.modulate.a = 0.0
	popup.scale = Vector2(0.9, 0.9)

	var label: Label = _find_label(popup)
	if label:
		label.text = (REACTION_PREFIX + bark_line) if (is_response and not is_divergence) else bark_line

	# Initial position from the event's screen_pos (will be refined by update_actor_positions).
	var offset: Vector2 = REACTION_OFFSET if (is_response and not is_divergence) else ORIGINAL_OFFSET
	var screen_pos: Vector2 = ev.get("screen_pos", Vector2.ZERO)
	var min_sz: Vector2 = popup.get_combined_minimum_size()
	popup.position = screen_pos + offset - min_sz * 0.5

	# Animate: fade in → hold → fade out → free.
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.parallel().tween_property(popup, "scale", Vector2(1.0, 1.0), FADE_IN_DURATION)
	tween.parallel().tween_property(popup, "modulate:a", 1.0, FADE_IN_DURATION)
	if not bool(ev.get("persist", false)):
		tween.tween_interval(HOLD_DURATION)
		tween.tween_property(popup, "modulate:a", 0.0, FADE_OUT_DURATION)
		tween.tween_callback(func() -> void:
			_active_popups.erase(actor_id)
			popup.queue_free()
		)

	_active_popups[actor_id] = { "node": popup, "tween": tween, "offset": offset }


func _kill_popup(actor_id: String) -> void:
	if not _active_popups.has(actor_id):
		return
	var entry: Dictionary = _active_popups[actor_id]
	var tw: Tween = entry.get("tween")
	if tw:
		tw.kill()
	var node: Control = entry.get("node")
	if node and is_instance_valid(node):
		node.queue_free()
	_active_popups.erase(actor_id)


func _find_label(node: Control) -> Label:
	# New structure: VBoxContainer → BarkPanel (PanelContainer) → BarkLabel
	var named: Node = node.get_node_or_null("BarkPanel/BarkLabel")
	if named is Label:
		return named as Label
	# Legacy fallback: BarkLabel directly on node
	named = node.get_node_or_null("BarkLabel")
	if named is Label:
		return named as Label
	# Last resort: first Label anywhere one level deep
	for child in node.get_children():
		if child is Label:
			return child as Label
		for grandchild in (child as Node).get_children():
			if grandchild is Label:
				return grandchild as Label
	return null
