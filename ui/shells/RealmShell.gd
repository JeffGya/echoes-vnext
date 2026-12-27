class_name RealmShell
extends Control

signal action_requested(action: Dictionary)
signal modal_requested(modal_id: StringName, payload: Dictionary)

var _active_overlay: Control = null
var _bar_is_stage := false
var _resolve_overlay: Control = null
var _layout: Dictionary = {}
var _active_modal_id: StringName = &""
var _active_modal_payload: Dictionary = {}

var _stage_map_scene      := preload("res://ui/screens/venture/StageMapScreen.tscn")
var _stage_explore_scene  := preload("res://ui/screens/venture/StageExploreScreen.tscn")  # V2-STAGE-001
var _combat_board_scene   := preload("res://ui/screens/combat/CombatBoardScreen.tscn")
var _resolve_scene        := preload("res://ui/screens/venture/ResolveScreen.tscn")
var _directive_modal_scene := preload("res://ui/screens/venture/DirectiveSelectOverlay.tscn")
var _prebattle_modal_scene := preload("res://ui/overlays/realm/PrebattleModal.tscn")
var _contact_modal_scene := preload("res://ui/overlays/realm/ContactModal.tscn")
var _engagement_modal_scene := preload("res://ui/overlays/realm/EngagementModal.tscn")
var _situation_modal_scene := preload("res://ui/overlays/realm/SituationModal.tscn")
var _return_home_modal_scene := preload("res://ui/overlays/realm/ReturnHomeModal.tscn")
var _discard_modal_scene := preload("res://ui/overlays/ItemDiscardModal.tscn")

const EchoCardScene := preload("res://ui/components/EchoCardItem.tscn")
const _CHROME_EDGE_INSET := 16.0
const _ECHO_BAR_MAX_WIDTH := 1440.0
const _PATH_BOTTOM_HUD := 100.0  # the path screen's step row, gap and buttons: panels stop above them
const BondsSectionScene := preload("res://ui/components/BondsSection.tscn")
const WhySectionScene := preload("res://ui/components/WhySection.tscn")

var _scene_by_flow_type: Dictionary = {}

@onready var _overlay_root: Control      = $OverlayRoot
@onready var _chrome_layer: CanvasLayer = $ChromeLayer
# The popover is an overlay above the path screen's HUD layer (30), where the choice bar lives, and below the modal host (40).
@onready var _popover_layer: CanvasLayer = $PopoverLayer
@onready var _echo_bar_frame: HBoxContainer = %EchoBarFrame
@onready var _path_band: Panel = %PathBand
@onready var _party_card: EchoCardItem = %PartyCard
@onready var _echo_bar_scroll: ScrollContainer = %EchoBarScroll
@onready var _echo_bar:     HBoxContainer = %EchoBar
@onready var _inventory_panels: Control = %InventoryPanels
@onready var _feedback_layer: Control = %FeedbackLayer
@onready var _card_bark_layer: BarkPopupLayer = %CardBarkLayer
@onready var _popover: EchoPopover = %EchoPopover
@onready var _coin_chip: RisingChip = %CoinChip
@onready var _fear_chip: RisingChip = %FearChip

# The last stop mark: the snapshot's travel_why for the popover's Why section, and the card that holds the glyph.
var _stop_why: Dictionary = {}
var _stop_holder: Control = null
var _why_glyph_px := 29.0
var _safe_rect := Rect2(16, 16, 1248, 688)
var _frame_width := 1248.0
# The mark is set but its beat has not come: it is invisible and a tap on it does nothing yet.
var _mark_hidden := false
# A press outside every card closed the popover; the token tap that follows on release must not reopen it.
var _press_closed_card := false
var _pres: Dictionary = {}
# Health the last snapshot's burns took, one entry per Echo id: { before, amount }. Empty when nothing burned.
var _burn_by_echo: Dictionary = {}
# Card barks the last snapshot gave for Echoes that have a card: [{ key (echo id), line, anchor, clip }].
var _card_barks: Array = []
# "echo id|line" of each bubble the player dismissed. It lasts until a snapshot has no card barks, so a refresh
# of the same list does not bring a dismissed bubble back.
var _dismissed_barks: Dictionary = {}
# The last snapshot's party rows by card slot key, and the card whose popover is open.
var _party_rows: Dictionary = {}
var _popover_card: EchoCardItem = null
var _popover_has_why := false
# The party bar's last scroll position.
var _echo_scroll_at := 0.0
# The moment after a bond stop answer (D4-3): which barks show ("hold" none, "turn" the turn-back line, "" all) and the card
# that waits for its Out look.
var _bark_gate := ""
var _answer_out_card: EchoCardItem = null
var _placing_frame := false
var _frame_dirty := false

func _ready() -> void:
	_scene_by_flow_type = {
		"flow.stage_map":     _stage_map_scene,
		"flow.stage":         _stage_explore_scene,   # V2-STAGE-001: merged into StageExploreScreen
		"flow.stage_explore": _stage_explore_scene,   # V2-STAGE-001
		"flow.encounter":     _combat_board_scene,
		"flow.keeper_trial":  _combat_board_scene,
		"flow.pickup":        _combat_board_scene,   # V2-ITEM-001b: the board hosts the pickup event
		# flow.resolve is NOT in this dict — handled as a dim modal overlay by _show_resolve_overlay()
	}
	# CanvasLayer visibility is independent of its Control parent. Keep Realm
	# chrome inactive whenever routing or an ancestor hides this shell.
	visibility_changed.connect(_sync_chrome_layer_visibility)
	_sync_chrome_layer_visibility()
	_party_card.setup_party(StageWhyText.text("ui", "party_card_label"))
	_party_card.card_pressed.connect(_on_party_card_pressed)
	_card_bark_layer.dismissed.connect(_on_card_bark_dismissed)
	_popover.closed.connect(_on_popover_closed)
	_echo_bar_scroll.get_h_scroll_bar().value_changed.connect(_on_echo_bar_scrolled)
	# The scroll bar shows or hides one sort after the cards change width; place the frame again once it has.
	_echo_bar_frame.minimum_size_changed.connect(_place_echo_bar)
	_inventory_panels.action_requested.connect(_on_overlay_action_requested)
	_inventory_panels.modal_requested.connect(_on_overlay_modal_requested)
	_inventory_panels.open_state_changed.connect(_on_inventory_state_changed)
	_apply_shell_layout()

func _sync_chrome_layer_visibility() -> void:
	if _chrome_layer != null:
		_chrome_layer.visible = is_visible_in_tree()
	if _popover_layer != null:
		_popover_layer.visible = is_visible_in_tree()
	if not is_visible_in_tree():
		_popover.hide_now()
		_end_bond_answer()
		FocusReturn.reset()

func set_snapshot(snap: Dictionary) -> void:
	# A running moment ends on the cards it began on. Still chips (reduced motion) stay on a refresh of the path.
	_finish_screen_answer()
	_settle_answer(str(snap.get("type", "")) != "flow.stage_explore")
	_update_echo_bar(snap)
	# The barks before the screen: an answer's beats hide and place around them, some in the screen's own call.
	_update_card_barks(snap)
	# The screen next: on a travel snapshot it announces the walk, and the mark waits for its beat.
	_show_overlay_for_type(str(snap.get("type", "")), snap)
	_update_stop_mark(snap)
	_sync_card_barks()  # again, over the cards as the mark left them
	_inventory_panels.set_snapshot(snap)
	_on_inventory_state_changed()

func set_layout(layout: Dictionary) -> void:
	if not _layout.is_empty() and layout.get("logical_size") != _layout.get("logical_size"):
		_end_bond_answer()
	_layout = layout.duplicate(true)
	_apply_shell_layout()
	_apply_glyph_sizes()
	if _active_overlay != null and _active_overlay.has_method("set_layout"):
		_active_overlay.call("set_layout", _layout)
	_sync_card_barks()
	if _resolve_overlay != null and _resolve_overlay.has_method("set_layout"):
		_resolve_overlay.call("set_layout", _layout)
	if _active_modal_id != &"" and _can_refresh_active_modal_on_layout():
		var payload := _active_modal_payload.duplicate(true)
		payload["layout"] = _modal_layout()
		modal_requested.emit(_active_modal_id, payload)

func modal_scene_for(_modal_id: StringName) -> PackedScene:
	if _modal_id == &"realm.resolve":
		return _resolve_scene
	if _modal_id == &"realm.directive":
		return _directive_modal_scene
	if _modal_id == &"realm.prebattle":
		return _prebattle_modal_scene
	if _modal_id == &"realm.contact":
		return _contact_modal_scene
	if _modal_id == &"realm.engagement":
		return _engagement_modal_scene
	if _modal_id == &"realm.situation":
		return _situation_modal_scene
	if _modal_id == &"realm.return_home":
		return _return_home_modal_scene
	if _modal_id == &"inventory.discard":
		return _discard_modal_scene
	return null

func _can_refresh_active_modal_on_layout() -> bool:
	if not visible:
		return false
	if is_inside_tree() and not is_visible_in_tree():
		return false
	return true

# ─────────────────────────────────────────────────────────────
# Echo bar — shell-owned, live-updates on every snapshot
# ─────────────────────────────────────────────────────────────

## Extracts party actors from the snapshot and rebuilds the bar.
## Called on every set_snapshot() — always reflects the latest HP + emotional state.
func _update_echo_bar(snap: Dictionary) -> void:
	var snap_type := str(snap.get("type", ""))
	_bar_is_stage = snap_type.begins_with("flow.stage")
	var data: Dictionary = snap.get("data", {})
	_party_card.visible = _bar_is_stage

	var party: Array = []
	# GUIDE_SPIRIT: the escorted/protected ally is projected into data.actors with is_spirit=true.
	# It may carry faction "echo" (fights alongside) or "structure" (a protected totem) — so the
	# regular faction filter would either miss it or blend it in. We pull it out separately and
	# render it as a distinct gold-accented ally slot at the end of the bar.
	var spirit_actor: Dictionary = {}
	match snap_type:
		"flow.encounter", "flow.keeper_trial", "flow.resolve", "flow.pickup":
			# Encounter snapshots include all combatants — filter for echoes only.
			for a in data.get("actors", []):
				if not (a is Dictionary):
					continue
				if bool(a.get("is_spirit", false)):
					spirit_actor = a
				elif bool(a.get("is_ally", false)):
					# V2-STAGE-004 P4 S15-UI-A: a combat RECRUITED_ALLY is a normal party-side
					# card (rendered inline, not the single dedicated spirit slot) with the
					# Mist Blue "⊕ ALLY" badge via setup_ally().
					party.append(a)
				elif str(a.get("faction", "")) == "echo":
					if str(a.get("status", "")) == "dead":
						var fallen: Dictionary = a.duplicate()
						fallen["benched"] = true
						fallen["out_reason"] = "fell"
						party.append(fallen)
					else:
						party.append(a)
				elif bool(a.get("out", false)):
					# A Resolve card's Out row (D-110) has no faction: the bar draws it as the Out card, after the fighters. The snapshot row stays as it is.
					var out_card: Dictionary = a.duplicate()
					out_card["benched"] = true
					party.append(out_card)
			party = _with_benched(party, data.get("benched", []))
		"flow.stage", "flow.stage_map", "flow.stage_explore":
			var preview: Variant = data.get("party_preview", [])
			if preview is Array:
				party = preview

	# Cards live across snapshots and are updated in place. A card that took a press must still be
	# there for its release, and the bar must not jump. Cards are matched by kind and actor id (by
	# kind and position when the id is empty); new ones are added, gone ones removed.
	var pres_v: Variant = data.get("presentation", {})
	var pres: Dictionary = pres_v if pres_v is Dictionary else {}
	_pres = pres
	_burn_by_echo = _sum_burns(data.get("hazard_damage", []) if _bar_is_stage else [])
	var wanted: Array[Dictionary] = []
	var empty_ids: Dictionary = {}
	_party_rows = {}
	for actor in party:
		if actor is Dictionary:
			var kind := "ally" if bool(actor.get("is_ally", false)) else "plain"
			wanted.append({ "key": _card_key(kind, str(actor.get("id", "")), empty_ids), "kind": kind, "actor": actor, "progress": "" })
	# Append the spirit ally slot last so it reads as "one of the party" but stays distinct.
	if not spirit_actor.is_empty():
		var obj_state: Variant = data.get("objective_state", {})
		var progress_text: String = _spirit_progress_text(
			obj_state if obj_state is Dictionary else {})
		wanted.append({ "key": _card_key("spirit", str(spirit_actor.get("id", "")), empty_ids), "kind": "spirit", "actor": spirit_actor, "progress": progress_text })

	var existing: Dictionary = {}
	for child in _echo_bar.get_children():
		if child is EchoCardItem and not child.is_queued_for_deletion():
			existing[(child as EchoCardItem).slot_key] = child
	for i in range(wanted.size()):
		var entry: Dictionary = wanted[i]
		var card: EchoCardItem = existing.get(entry["key"]) as EchoCardItem
		if card == null:
			card = EchoCardScene.instantiate()
			_echo_bar.add_child(card)
			card.card_pressed.connect(_on_echo_card_pressed.bind(card))
			card.slot_key = str(entry["key"])
		else:
			existing.erase(entry["key"])
		# V2-PROG-017 D-27: the health this card showed, when it already showed the same Echo.
		var was_hp := card.health() if card.actor_id() == str((entry["actor"] as Dictionary).get("id", "")) else -1
		var was_out := card.pill_kind == "out"
		match str(entry["kind"]):
			"ally":
				card.setup_ally(entry["actor"])
			"spirit":
				card.setup_spirit(entry["actor"], str(entry["progress"]))
			_:
				card.setup(entry["actor"])
		_echo_bar.move_child(card, i)
		card.presentation = pres
		card.opens_details = _bar_is_stage
		if was_hp >= 0 and card.health() >= 0 and card.health() != was_hp:
			_move_card_health(card, was_hp, was_out, snap_type)
		_party_rows[str(entry["key"])] = entry["actor"]
	for gone in existing.values():
		_echo_bar.remove_child(gone)
		(gone as Node).queue_free()
	_place_echo_bar()
	_refresh_popover()


## A fight hit drops the bar a little after the blow on the board, shows the loss and, at 0, turns the card into "Fell".
## A heal rises. Hazard burns on the path have their own beat (_on_hazard_effect_fired).
func _move_card_health(card: EchoCardItem, was_hp: int, was_out: bool, snap_type: String) -> void:
	var now := card.health()
	if now > was_hp:
		card.hp_bar.play_rise(was_hp, now, int(card.hp_bar.max_value), 0.0, HealthBar.seconds("heal_rise_seconds", 0.8), false)
		return
	if _bar_is_stage or snap_type == "flow.pickup":
		return
	var delay := HealthBar.seconds("fight_contact_seconds", 0.14) + HealthBar.seconds("fight_card_delay_seconds", 0.12)
	var pres := card.presentation.duplicate()
	pres["hazard_token_hitstop_seconds"] = delay
	card.presentation = pres
	card.play_hp_drop(was_hp)
	if now <= 0 and not was_out:
		card.play_fall(delay + StopMarkMotion.pres(pres, "hp_drop_seconds", 0.35))
	else:
		card.play_hit()
	if not StopMarkMotion.reduced:
		_show_loss.call_deferred(card, was_hp - now, delay, pres)


func _show_loss(card: EchoCardItem, amount: int, delay: float, pres: Dictionary) -> void:
	for number: FloatingNumber in _feedback_layer.get_children():
		if number.visible:
			continue
		var top := card.get_global_rect()
		number.play(amount, Vector2(top.position.x + top.size.x * 0.5, top.position.y) - _feedback_layer.get_global_rect().position,
			delay, pres, _logical_height(), EchoCardItem.side_for(card.get_index()), "", top.size.x)
		return


## The fight bar draws a benched Echo as the Out card in her own seat (D-54). `benched` rows come in seat order and are not
## actors: no token, no turn order row. Seats count the whole party, so each row goes in at its seat once the earlier
## ones are in. Allies join after the party, so a seat never lands behind an ally. No `benched` key: the party comes back unchanged.
static func _with_benched(party: Array, benched: Variant) -> Array:
	if not (benched is Array) or (benched as Array).is_empty():
		return party
	var rows: Array = (benched as Array).filter(func(r: Variant) -> bool: return r is Dictionary)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("seat", 0)) < int(b.get("seat", 0)))
	var out := party.duplicate()
	for row: Dictionary in rows:
		var echoes := out.filter(func(a: Variant) -> bool: return not (a is Dictionary and bool((a as Dictionary).get("is_ally", false)))).size()
		var card := row.duplicate()
		card["benched"] = true
		out.insert(clampi(int(row.get("seat", 0)), 0, echoes), card)
	return out


## The party card, the gap and the cards form one centred group. The cards' scroll area takes the width
## the cards need, or what is left of the frame. On the path the cards narrow first, so the scroll bar is a last resort.
func _fit_echo_scroll() -> void:
	if _echo_bar_scroll == null or _echo_bar_frame == null or _party_card == null:
		return
	var left_of_cards := 0.0
	if _party_card.visible:
		left_of_cards = _party_card.get_combined_minimum_size().x + _echo_bar_frame.get_theme_constant("separation")
	_echo_bar_scroll.custom_minimum_size.x = minf(_echo_bar.get_combined_minimum_size().x, maxf(0.0, _frame_width - left_of_cards))


## The path and the fight draw mockup v4's bottom band (D-94, s2-fight): full width to the screen edge, the cards centred in it with
## one gap, every card narrowed so the whole party fits. The path adds the party card in front.
func _place_echo_bar() -> void:
	if _echo_bar_frame == null or _path_band == null:
		return
	if _placing_frame:
		_frame_dirty = true
		return
	_placing_frame = true
	for _pass in range(3):
		_frame_dirty = false
		_place_echo_bar_once()
		if not _frame_dirty:
			break
	_placing_frame = false


func _place_echo_bar_once() -> void:
	var height := _logical_height()
	var insets: Vector4 = _layout.get("safe_insets", Vector4.ZERO)
	_path_band.visible = true
	var gap := PathHudSizes.card_gap(_pres, height)
	_echo_bar_frame.add_theme_constant_override("separation", int(gap))
	_echo_bar.add_theme_constant_override("separation", int(gap))
	var cards: Array = _echo_bar.get_children().filter(func(c: Node) -> bool: return c is EchoCardItem and not c.is_queued_for_deletion())
	var room := _frame_width - (_party_card.get_combined_minimum_size().x + gap if _party_card.visible else 0.0)
	var width := PathHudSizes.card_width(_pres, height, room, cards.size(), gap)
	var fits := width * cards.size() + gap * maxf(0.0, cards.size() - 1.0) <= room
	for card: EchoCardItem in cards:
		card.custom_minimum_size.x = width
	# The cards narrow so the party fits (mockup: no scroll bar). A party too wide even at the card floor keeps the scroll bar,
	# so the overflow stays reachable.
	_echo_bar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if fits else ScrollContainer.SCROLL_MODE_AUTO
	var band_h := PathHudSizes.band_height(_pres, height)
	var bottom := ceilf(insets.w)
	_path_band.offset_top = -(band_h + bottom)
	# Room for the Out card's drop below the others (D-92), inside the band.
	var card_h := maxf(_echo_bar.get_combined_minimum_size().y, _party_card.get_combined_minimum_size().y if _party_card.visible else 0.0) \
		+ ShareSize.px(_pres, "out_card_drop", height, 0.0069, 4.0, 8.0)
	var top := -(bottom + band_h) + maxf(0.0, (band_h - card_h) * 0.5)
	# The scroll's minimum first: the frame measures again on the offset change below, and keeps any wider size it measures.
	_fit_echo_scroll()
	_clip_echo_scroll()
	_set_frame_offsets(top, top + minf(card_h, band_h))


## An Echo's stop glyph may hang under its card, so a bar that does not scroll lets it. A taller frame would instead
## move the party card, which centres in it.
func _clip_echo_scroll() -> void:
	var marked := _echo_bar.get_children().any(func(c: Node) -> bool: return c is EchoCardItem and (c as EchoCardItem).has_stop_glyph())
	_echo_bar_scroll.clip_contents = _echo_bar_scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_SHOW_NEVER or not marked


## A Control below its minimum size grows and keeps that size after the minimum drops; only a changed offset makes it measure again.
func _set_frame_offsets(top: float, bottom: float) -> void:
	_echo_bar_frame.offset_bottom = bottom
	_echo_bar_frame.offset_top = top - 1.0
	_echo_bar_frame.offset_top = top


func _logical_height() -> float:
	var size_v: Variant = _layout.get("logical_size", Vector2(1280, 720))
	return (size_v as Vector2).y if size_v is Vector2 and (size_v as Vector2).y > 0.0 else 720.0


## One entry per Echo that lost health: the health before its first burn and the sum of its burns.
static func _sum_burns(rows: Variant) -> Dictionary:
	var out: Dictionary = {}
	for row_v in (rows if rows is Array else []):
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v
		var id := str(row.get("echo_id", ""))
		var amount := int(row.get("amount", 0))
		if id.is_empty() or amount <= 0:
			continue
		var step := int(row.get("step_index", 0))
		var before := int(row.get("hp_before", 0))
		var key := "%s|%d|%d|%d|%d|%d" % [id, before, amount, int(row.get("col", 0)), int(row.get("row", 0)), step]
		var entry: Dictionary = out.get(id, { "before": before, "amount": 0, "step": step, "key": key })
		if step < int(entry["step"]):
			entry["before"] = before
			entry["step"] = step
			entry["key"] = key
		entry["amount"] = int(entry["amount"]) + amount
		out[id] = entry
	return out


static func _card_key(kind: String, actor_id: String, empty_ids: Dictionary) -> String:
	if not actor_id.is_empty():
		return "%s|%s" % [kind, actor_id]
	var n := int(empty_ids.get(kind, 0))
	empty_ids[kind] = n + 1
	return "%s|#%d" % [kind, n]


# ─────────────────────────────────────────────────────────────
# Stop mark (D-41, D-42) and the popover's Why section (D-32)
# ─────────────────────────────────────────────────────────────

## The mark is drawn from snapshot.stop, so it survives a reload. It sits on the named Echo's card,
## or on the party card when no Echo is named. The card is found by stop.echo_id; the display name
## in travel_why is the fallback for a row without an id. The id is never shown.
func _update_stop_mark(snap: Dictionary) -> void:
	var data: Dictionary = snap.get("data", {})
	var stop_v: Variant = data.get("stop", {})
	var stop: Dictionary = stop_v if stop_v is Dictionary else {}
	var why_v: Variant = data.get("travel_why", {})
	_stop_why = why_v if why_v is Dictionary else {}
	var path_v: Variant = data.get("traveled_path", [])
	var known_v: Variant = data.get("known_hazards", [])
	_stop_why = StageWhyText.with_ground_note(_stop_why, path_v if path_v is Array else [], known_v if known_v is Array else [])
	var beats_v: Variant = data.get("hazard_beats", [])
	var preview_v: Variant = data.get("party_preview", [])
	_stop_why = StageWhyText.with_beats(_stop_why, beats_v if beats_v is Array else [], preview_v if preview_v is Array else [])
	var pres_v: Variant = data.get("presentation", {})
	_pres = pres_v if pres_v is Dictionary else {}
	_party_card.presentation = _pres
	_apply_glyph_sizes()
	var kind := str(stop.get("kind", "")) if str(snap.get("type", "")) == "flow.stage_explore" else ""
	if StopGlyphs.texture(kind) == null:
		kind = ""
	var named := str(_stop_why.get("named_echo_name", ""))
	var echo_id := str(stop.get("echo_id", ""))
	# Mockup v4 (D-94): a bond stop puts the glyph on the party card; the distressed Echo's card shows the Needs help pill.
	var bond_v: Variant = data.get("bond_interrupt", {}) if str(snap.get("type", "")) == "flow.stage_explore" else {}
	var bond: Dictionary = bond_v if bond_v is Dictionary else {}
	if not bond.is_empty():
		echo_id = ""
	# Core writes cause "party" only for a bond stop. Once it is answered, data.stop still names the Echo until the next Advance,
	# but the mockup (v4 rescued, abandoned) shows no mark after the answer.
	elif str(_stop_why.get("cause", "")) == "party":
		kind = ""
	var help_id := str(bond.get("echo_id", ""))
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			var c := child as EchoCardItem
			if not help_id.is_empty() and c.actor_id() == help_id and c.pill_kind != "out":
				c.set_pill("needs_help")
			elif c.pill_kind == "needs_help":
				c.set_pill("")
	var holder: EchoCardItem = null
	for child in _echo_bar.get_children():
		if not (child is EchoCardItem) or kind == "" or holder != null or echo_id.is_empty():
			continue
		var card := child as EchoCardItem
		var by_id := not card.actor_id().is_empty()
		if (by_id and card.actor_id() == echo_id) or (not by_id and not named.is_empty() and card.display_name() == named):
			holder = card
	var open_name := StageWhyText.text("ui", "open_why")
	var fade := StopMarkMotion.pres(_pres, "reduced_motion_fade_seconds" if StopMarkMotion.reduced else "glyph_fade_seconds", 0.2)
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			var card := child as EchoCardItem
			card.presentation = _pres
			if child == holder:
				if _mark_hidden and card.has_stop_glyph():
					card.swap_stop_glyph_after_fade(kind, open_name, fade)
				else:
					card.set_stop_glyph(kind, open_name)
			elif _mark_hidden and card.has_stop_glyph():
				card.fade_out_stop_glyph(fade)
			else:
				card.set_stop_glyph("", open_name)
	var party_name := _party_card.party_label.text
	if holder == null and kind != "":
		if _mark_hidden and _party_card.has_stop_glyph():
			_party_card.swap_stop_glyph_after_fade(kind, party_name, fade)
		else:
			_party_card.set_stop_glyph(kind, party_name)
	elif _mark_hidden and _party_card.has_stop_glyph():
		_party_card.fade_out_stop_glyph(fade)
	else:
		_party_card.set_stop_glyph("", party_name)
	_stop_holder = holder if holder != null else (_party_card if kind != "" else null)
	# D-11: while a bond stop waits for the answer, the holder's mark shows the waiting ring.
	var waiting := not bond.is_empty() and kind != ""
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			(child as EchoCardItem).set_stop_waiting(waiting and child == _stop_holder)
	_party_card.set_stop_waiting(waiting and _party_card == _stop_holder)
	_clip_echo_scroll()
	if _stop_holder == null:
		_mark_hidden = false
	elif _mark_hidden:
		_stop_holder.call("hide_stop_glyph_for_beat")
	_place_echo_bar()  # the glyph widens the party card
	_refresh_popover()


## Stop glyph sides and the party card height: a share of the logical height, with a floor and a cap (config `glyph_card_*`, `glyph_why_*`, `path_party_card_height_*`).
func _apply_glyph_sizes() -> void:
	if _party_card == null or _popover == null:
		return
	var size_v: Variant = _layout.get("logical_size", Vector2(1280, 720))
	var height := (size_v as Vector2).y if size_v is Vector2 else 720.0
	var card_px := StopGlyphs.size_px(_pres, "glyph_card", height)
	_party_card.set_stop_glyph_px(card_px)
	_party_card.custom_minimum_size.y = ShareSize.px(_pres, "path_party_card_height", height, 0.072, 48.0, 64.0)
	# An Echo's own card has a larger glyph than the party card. It is an overlay, so it does not size the card.
	var echo_px := roundf(ShareSize.px(_pres, "echo_card_stop_glyph", height, 0.05, 28.0, 46.0))
	var tag_px := int(ShareSize.px(_pres, "bond_tag_text", height, 0.0194, 14.0, 14.0))
	var tag_icon := ShareSize.px(_pres, "bond_tag_icon", height, 0.025, 15.0, 18.0)
	var pill_px := int(ShareSize.px(_pres, "pill_text", height, 0.0167, 12.0, 12.0))
	var pill_icon := ShareSize.px(_pres, "out_pill_icon", height, 0.025, 15.0, 18.0)
	var out_drop := ShareSize.px(_pres, "out_card_drop", height, 0.0069, 4.0, 8.0)
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			(child as EchoCardItem).set_stop_glyph_px(echo_px)
			(child as EchoCardItem).set_bond_tag_px(tag_px, tag_icon)
			(child as EchoCardItem).set_out_px(pill_px, pill_icon, out_drop)
	_why_glyph_px = StopGlyphs.size_px(_pres, "glyph_why", height)
	_place_echo_bar()


## The Why section belongs to the card that holds the stop glyph, once the glyph shows. With no glyph anywhere, the party card
## holds the last journey entry (a travel_why with a non-empty slot or a true flag).
func _why_applies(card: EchoCardItem) -> bool:
	if _mark_hidden or card == null:
		return false
	if _stop_holder != null:
		return card == _stop_holder
	return card == _party_card and StageWhyText.has_entry(_stop_why)


## The party token is an alias for the card that holds the Why section. Its tap fires on release; a press that just closed the
## popover already made the net result "closed", so the release must not open it again.
func _on_why_requested() -> void:
	if _press_closed_card:
		_press_closed_card = false
		return
	var card := (_stop_holder if _stop_holder != null else _party_card) as EchoCardItem
	if _why_applies(card) and not (_popover.is_open() and _popover_card == card):
		_toggle_popover(card)


## One popover at a time. A tap on the open card closes it. Focus goes into it and returns to the card on close.
func _toggle_popover(card: EchoCardItem) -> void:
	if _popover.is_open() and _popover_card == card:
		_popover.close()
		return
	# The party card has no bonds: without a Why section it has nothing to show. A mark that waits for its beat is not tappable yet.
	if (card == _party_card and not _why_applies(card)) or (_mark_hidden and card == _stop_holder):
		return
	if _popover.is_open():
		_popover.hide_now()
	_popover_card = card
	var fade_key := "reduced_motion_fade_seconds" if StopMarkMotion.reduced else "why_open_seconds"
	_popover.open_seconds = StopMarkMotion.pres(_pres, fade_key, 0.15)
	_popover.close_seconds = StopMarkMotion.pres(_pres, "reduced_motion_fade_seconds" if StopMarkMotion.reduced else "why_close_seconds", 0.1)
	_fill_popover()
	_popover.open()


## Builds the header and the sections from the card's snapshot row, then places the popover above the card. The Why section comes
## first and only on the card that holds the stop glyph; the party card has no Bonds section.
func _fill_popover() -> void:
	var size_v: Variant = _layout.get("logical_size", Vector2(1280, 720))
	var height := (size_v as Vector2).y if size_v is Vector2 else 720.0
	var tail_h := ShareSize.px(_pres, "echo_popover_tail", height, 0.0125, 9.0, 14.0)
	var gap := ShareSize.px(_pres, "echo_popover_gap", height, 0.0111, 6.0, 12.0)
	var width := ShareSize.px(_pres, "echo_popover_width", height, 0.5, 360.0, 440.0)
	var is_party := _popover_card == _party_card
	var row_v: Variant = {} if is_party else _party_rows.get(_popover_card.slot_key, {})
	var row: Dictionary = row_v if row_v is Dictionary else {}
	var header := { "name": _party_card.party_label.text, "initials": "P" }
	if not is_party:
		var status_word := EmotionPresentation.display_name(EmotionPresentation.normalize(str(row.get("emotional_status", "")))) \
			if not (bool(row.get("benched", false)) and str(row.get("emotional_status", "")).strip_edges().is_empty()) else ""
		if _popover_card.pill_kind == "out":
			var out_word := StageWhyText.text("ui", "pill_fell" if str(row.get("out_reason", "")) == "fell" else "pill_out")
			status_word = out_word if status_word.is_empty() else "%s, %s" % [status_word, out_word]
		header = { "name": str(row.get("name", "")), "status": status_word }
		if row.has("hp") and row.has("max_hp"):
			header["hp"] = row["hp"]
			header["max_hp"] = row["max_hp"]
	_popover_has_why = _why_applies(_popover_card)
	_popover.begin(header, StageWhyText.text("ui", "close_why" if _popover_has_why else "popover_close"))
	if _popover_has_why:
		var why := WhySectionScene.instantiate() as WhySection
		_popover.add_section(StageWhyText.text("ui", "popover_why_title"), why)
		why.set_glyph_px(_why_glyph_px)
		why.set_wrap_width(_popover.content_width(width))
		why.fill(_stop_why)
	elif not is_party and _popover_card.pill_kind == "out":
		# V2-PROG-017 T14: an Out card says why she does not walk or fight.
		var line := Label.new()
		line.theme_type_variation = &"RealmExploreHudPrimary"
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = _popover.content_width(width)
		line.text = StageWhyText.text("ui", "health_fell_why" if str(row.get("out_reason", "")) == "fell" else "bond_cost_sits_out")
		_popover.add_section(StageWhyText.text("ui", "popover_why_title"), line)
	if not is_party:
		var bonds_v: Variant = row.get("bonds", [])
		var section := BondsSectionScene.instantiate() as BondsSection
		_popover.add_section(StageWhyText.text("ui", "popover_bonds_title"), section)
		section.set_entries(bonds_v if bonds_v is Array else [], true)
	_popover.place_above(_popover_card.get_global_rect(), _safe_rect, width, gap, tail_h)


## A snapshot arrived: an open popover follows its card, or closes when the card or the path screen is gone.
func _refresh_popover() -> void:
	if not _popover.is_open():
		return
	var gone := _popover_card == null or not is_instance_valid(_popover_card) \
		or (_popover_card != _party_card and _popover_card.get_parent() != _echo_bar) \
		or (_popover_card == _party_card and not _why_applies(_party_card))
	if not _bar_is_stage or gone:
		_popover.hide_now()
		_popover_card = null
		_popover_has_why = false
		return
	_fill_popover()


## Drag, wheel and keys all move this one value, and an Echo's popover does not follow its card. A value that changes
## because the old one is past the new end comes from a layout, not from the player.
func _on_echo_bar_scrolled(value: float) -> void:
	var bar := _echo_bar_scroll.get_h_scroll_bar()
	var by_player := _echo_scroll_at <= bar.max_value - bar.page + 0.5
	_echo_scroll_at = value
	if by_player and _popover.is_open() and _popover_card != _party_card:
		_popover.close()


func _on_popover_closed() -> void:
	var card := _popover_card
	_popover_card = null
	if card != null and is_instance_valid(card) and card.is_visible_in_tree() and card.focus_mode != Control.FOCUS_NONE:
		FocusReturn.give(card)


## Escape and a press outside close the popover. The press is not consumed, so the control under it still gets it. A press on the
## popover's own card is left to that card's tap, which closes it. Returns true when the event is handled.
func _popover_input(event: InputEvent) -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	if event.is_action_pressed("ui_cancel") and (focused == null or _popover.is_ancestor_of(focused)):
		_popover.close()
		get_viewport().set_input_as_handled()
		return true
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		var point: Vector2 = (event as InputEventMouse).position if event is InputEventMouse else (event as InputEventScreenTouch).position
		var on_card := _popover_card != null and is_instance_valid(_popover_card) and _popover_card.get_global_rect().has_point(point)
		if not _popover.shown_rect().has_point(point) and not on_card:
			_popover.close()
			# Another card's tap on release opens that card; any other release (the board token) must not reopen this one.
			_press_closed_card = not _point_on_a_card(point)
	return false


func _point_on_a_card(point: Vector2) -> bool:
	if _party_card.visible and _party_card.get_global_rect().has_point(point):
		return true
	return _echo_bar.get_children().any(func(c: Node) -> bool: return c is EchoCardItem and (c as EchoCardItem).get_global_rect().has_point(point))


## The Echoes' own lines, drawn above their cards (D-59). Read from the snapshot like the stop mark. A line for an Echo
## with no card in the bar is ignored. Only the stage explore snapshot carries them.
func _update_card_barks(snap: Dictionary) -> void:
	var data_v: Variant = snap.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var raw_v: Variant = data.get("card_barks", []) if str(snap.get("type", "")) == "flow.stage_explore" else []
	var raw: Array = raw_v if raw_v is Array else []
	if raw.is_empty():
		_dismissed_barks.clear()
	_card_barks = []
	for row_v in raw:
		var row: Dictionary = row_v if row_v is Dictionary else {}
		var echo_id := str(row.get("echo_id", ""))
		var line := str(row.get("line", ""))
		var card := _card_for_id(echo_id)
		if echo_id.is_empty() or line.is_empty() or card == null:
			continue
		_card_barks.append({ "key": echo_id, "line": line, "anchor": card, "clip": _echo_bar_scroll })
	# The turn-back line (one time, in bond_answer) stays until a settled line of the same Echo takes its place (mockup v4).
	var turned := _turned_back(data.get("bond_answer", {}) if str(snap.get("type", "")) == "flow.stage_explore" else {})
	var turned_id := str(turned.get("echo_id", ""))
	if _card_for_id(turned_id) != null and not str(turned.get("line", "")).is_empty():
		_card_barks.append({ "key": turned_id, "line": str(turned["line"]), "anchor": _card_for_id(turned_id), "clip": _echo_bar_scroll,
			"turn": true })
	_sync_card_barks()


static func _turned_back(answer: Variant) -> Dictionary:
	var v: Variant = (answer as Dictionary).get("turned_back", {}) if answer is Dictionary else {}
	return v if v is Dictionary else {}


func _card_for_id(echo_id: String) -> EchoCardItem:
	for child in _echo_bar.get_children():
		if child is EchoCardItem and not child.is_queued_for_deletion() and not echo_id.is_empty() and (child as EchoCardItem).actor_id() == echo_id:
			return child as EchoCardItem
	return null


## Draws the bubbles that are not dismissed. They are an overlay: the screen is told nothing.
func _sync_card_barks() -> void:
	# A layout can arrive before the nodes.
	if _card_bark_layer == null:
		return
	var size_v: Variant = _layout.get("logical_size", Vector2.ZERO)
	var logical: Vector2 = size_v if size_v is Vector2 and (size_v as Vector2).x > 0.0 and (size_v as Vector2).y > 0.0 else get_viewport_rect().size
	var live: Array = []
	var settled: Array = _card_barks.filter(func(e: Dictionary) -> bool: return not e.get("turn", false)) \
		.map(func(e: Dictionary) -> String: return str(e["key"]))
	for e: Dictionary in _card_barks:
		var turn: bool = e.get("turn", false)
		if _bark_gate == "hold" or (_bark_gate == "turn" and not turn) or (_bark_gate == "" and turn and settled.has(e["key"])) \
				or _dismissed_barks.has("%s|%s" % [e["key"], e["line"]]):
			continue
		live.append(e)
	var fade := StopMarkMotion.pres(_pres, "reduced_motion_fade_seconds", 0.15) if StopMarkMotion.reduced else 0.15
	_card_bark_layer.sync_card_barks(live, BarkPopupLayer.card_sizes(_pres, logical), _safe_rect, StopMarkMotion.reduced, fade)


func _on_card_bark_dismissed(key: String) -> void:
	for e: Dictionary in _card_barks:
		if str(e["key"]) == key:
			_dismissed_barks["%s|%s" % [key, e["line"]]] = true
	_sync_card_barks()
	_focus_advance()


func _focus_advance() -> void:
	if _active_overlay != null and _active_overlay.has_method("focus_advance"):
		_active_overlay.call("focus_advance")


## The next Advance has started: the old mark goes dim and a popover that shows its Why closes. A new snapshot redraws both.
func _on_advance_started() -> void:
	_settle_answer(true)
	for e: Dictionary in _card_barks:
		_dismissed_barks["%s|%s" % [e["key"], e["line"]]] = true
	_sync_card_barks()
	if _popover.is_open() and _popover_has_why:
		_popover.close()
	_stop_motion_off()
	if _stop_holder != null and not _mark_hidden:
		_stop_holder.call("dim_stop_glyph")


func _on_travel_started() -> void:
	_stop_motion_off()
	_mark_hidden = true


## The beats come from the screen's walk tween, so the shell and the screen share one clock.
func _on_stop_beat(beat: StringName) -> void:
	if _stop_holder == null:
		return
	match beat:
		&"mark":
			_mark_hidden = false
			_stop_holder.call("settle_stop_glyph", _pres)
		&"pulse":
			if _stop_holder is EchoCardItem:
				(_stop_holder as EchoCardItem).pulse_portrait(_pres)


## A noticed hazard is released on the board: the noticing Echo's portrait pulses (U4).
func _on_hazard_noticed(echo_id: String) -> void:
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			(child as EchoCardItem).rearm_fallback()
			if (child as EchoCardItem).actor_id() == echo_id:
				(child as EchoCardItem).pulse_portrait(_pres)


## An unstable, binding or burning effect is about to fire: every Echo card keeps its word from before until the impact.
func _on_hazard_effect_planned() -> void:
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			var card := child as EchoCardItem
			card.hold_before(int((_burn_by_echo.get(card.actor_id(), {}) as Dictionary).get("before", -1)))


## The effect fired: every active Echo card plays the dim pulse and the chip, one after the other. An Echo that lost
## health also squashes and kicks, drops its bar and shoots one number out of the top of its card, all after the hit-stop.
func _on_hazard_effect_fired() -> void:
	var order := 0
	var numbers := _feedback_layer.get_children()
	var used := 0
	var size_v: Variant = _layout.get("logical_size", Vector2(1280, 720))
	var height := (size_v as Vector2).y if size_v is Vector2 else 720.0
	var layer_origin := _feedback_layer.get_global_rect().position
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			var card := child as EchoCardItem
			card.play_feedback(order)
			if _burn_by_echo.has(card.actor_id()):
				var burn: Dictionary = _burn_by_echo[card.actor_id()]
				card.play_hp_drop(int(burn["before"]), order)
				card.play_hit(order)
				if not StopMarkMotion.reduced and used < numbers.size():
					var top := card.get_global_rect()
					(numbers[used] as FloatingNumber).play(int(burn["amount"]), Vector2(top.position.x + top.size.x * 0.5, top.position.y) - layer_origin,
						EchoCardItem.reaction_delay(_pres, order), _pres, height, EchoCardItem.side_for(order), str(burn["key"]), top.size.x)
					used += 1
			order += 1


# ─────────────────────────────────────────────────────────────
# After a bond stop answer (D4-3): the card side of the moment. The screen owns the times (bond_answer_beat).
# ─────────────────────────────────────────────────────────────

func _on_bond_answer_beat(beat: StringName, answer: Dictionary) -> void:
	var rescue := str(answer.get("applied", "")) == "rescue"
	match beat:
		&"start":
			_start_answer_cards(answer, rescue)
		&"turn_back":
			_bark_gate = "turn"
			_sync_card_barks()
		&"fear":
			_show_fear_chip(answer)
		&"out":
			if _answer_out_card != null:
				_answer_out_card.play_out_drop(StopMarkMotion.pres(_pres, "bond_answer_out_seconds", 0.3))
				_answer_out_card = null
		&"settle":
			_bark_gate = ""
			_sync_card_barks()
			# A settled line can be taller than the turn-back line: the still tag moves above it.
			if StopMarkMotion.reduced and _fear_chip.visible:
				_show_fear_chip(answer)
			if rescue:
				_play_answer_costs(answer)
		&"end":
			_settle_answer(false)
			_sync_card_barks()
		&"gone":
			_settle_answer(true)


## The snapshot already shows the end values: the Echo left behind keeps its plain look until its beat.
func _start_answer_cards(answer: Dictionary, rescue: bool) -> void:
	_bark_gate = "hold"
	_coin_chip.stop()
	_fear_chip.stop()
	if not rescue:
		_answer_out_card = _card_for_id(str(answer.get("echo_id", "")))
		if _answer_out_card != null:
			_answer_out_card.set_pill("")
	_sync_card_barks()


func _play_answer_costs(answer: Dictionary) -> void:
	var cost: Dictionary = answer.get("cost", {})
	if cost.is_empty():
		return
	var height := _logical_height()
	var ase := int(cost.get("ase", 0))
	var size_px := _coin_chip.fill(coin_text(ase, int(cost.get("ekwan", 0))), ase > 0, false, _pres, height)
	if ase > 0:
		# The coin icon is silent, so the spoken cost names the currency (D-162).
		var coin := FloatingNumber.MINUS + str(ase)
		_coin_chip.set_spoken(coin_text(ase, int(cost.get("ekwan", 0))).replace(coin, "-%d Ase" % ase))
	var party := _party_card.get_global_rect()
	# Left of the first Echo card and its bubble, so it does not cover them.
	var limit := party.end.x + size_px.x
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			var first := child as EchoCardItem
			limit = first.get_global_rect().position.x
			var bubble := _card_bark_layer.card_bark_rect(first.actor_id())
			if bubble.has_area():
				limit = minf(limit, bubble.position.x)
			break
	var x := maxf(minf(party.get_center().x - size_px.x * 0.5, limit - ShareSize.px(_pres, "card_bark_gap", height, 0.0056, 4.0, 8.0) - size_px.x), _safe_rect.position.x)
	_show_chip(_coin_chip, Vector2(x, party.position.y - size_px.y - 4.0))


## Above the Echo that turned back and above its bubble, so it does not cover them.
func _show_fear_chip(answer: Dictionary) -> void:
	var id := str(_turned_back(answer).get("echo_id", ""))
	var card := _card_for_id(id)
	if card == null:
		return
	var size_px := _fear_chip.fill(StageWhyText.text("ui", "answer_fear"), true, true, _pres, _logical_height())
	var rect := card.get_global_rect()
	var bubble := _card_bark_layer.card_bark_rect(id)
	var top := minf(rect.position.y, bubble.position.y) if bubble.has_area() else rect.position.y
	var x := clampf(rect.get_center().x - size_px.x * 0.5, _safe_rect.position.x, _safe_rect.end.x - size_px.x)
	_show_chip(_fear_chip, Vector2(x, top - size_px.y - 4.0))


func _show_chip(chip: RisingChip, global_at: Vector2) -> void:
	var at := global_at - (chip.get_parent() as Control).get_global_rect().position
	if StopMarkMotion.reduced:
		chip.place_still(at)
	else:
		chip.rise(at)


## "−25  −3 Ekwan": a part of 0 is left out; both 0 reads "Nothing lost" (mockup v4). The coin icon stands for Ase.
static func coin_text(ase: int, ekwan: int) -> String:
	var parts := PackedStringArray()
	if ase > 0:
		parts.append(FloatingNumber.MINUS + str(ase))
	if ekwan > 0:
		parts.append("%s%d %s" % [FloatingNumber.MINUS, ekwan, StageWhyText.text("ui", "answer_cost_ekwan")])
	return "  ".join(parts) if not parts.is_empty() else StageWhyText.text("ui", "answer_cost_none")


## The end state on the cards. `clear_chips` also removes the still chips of reduced motion.
func _settle_answer(clear_chips: bool) -> void:
	_bark_gate = ""
	if _answer_out_card != null and is_instance_valid(_answer_out_card):
		_answer_out_card.set_pill("out")
	_answer_out_card = null
	for card in _echo_bar.get_children():
		if card is EchoCardItem and (card as EchoCardItem).pill_kind == "out":
			(card as EchoCardItem).stop_motion()
	if clear_chips or not StopMarkMotion.reduced:
		_coin_chip.stop()
		_fear_chip.stop()


func _finish_screen_answer() -> void:
	if _active_overlay != null and _active_overlay.has_method("finish_bond_answer"):
		_active_overlay.call("finish_bond_answer", false)


## Resize or hide: the moment ends now and every chip goes.
func _end_bond_answer() -> void:
	if not is_node_ready():
		return
	if _active_overlay != null and _active_overlay.has_method("finish_bond_answer"):
		_active_overlay.call("finish_bond_answer")
	_settle_answer(true)
	_sync_card_barks()


func _stop_motion_off() -> void:
	for child in _echo_bar.get_children():
		if child is EchoCardItem:
			(child as EchoCardItem).stop_motion()
	_party_card.stop_motion()
	for number in _feedback_layer.get_children():
		(number as FloatingNumber).stop()


func _exit_tree() -> void:
	_stop_motion_off()
	FocusReturn.reset()


# A press outside the popover closes it and is not consumed, so the Advance button still gets it.
func _input(event: InputEvent) -> void:
	# A hidden shell records nothing: its record would hide focus on the screens of another shell.
	if is_visible_in_tree():
		FocusReturn.note(event, get_viewport().gui_get_focus_owner())
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and not event.is_pressed():
		set_deferred("_press_closed_card", false)  # after this release's tap has been handled
	if is_visible_in_tree() and _popover.is_open():
		_popover_input(event)


## ANSWERS.md #77: a card tap locks the active screen's camera onto that actor. On a Stage
## snapshot the id only matches the stop glyph, so the tap means the party ("").
func _on_echo_card_pressed(actor_id: String, card: EchoCardItem) -> void:
	if _bar_is_stage:
		_toggle_popover(card)
	if _active_overlay != null and _active_overlay.has_method("select_board_target"):
		_active_overlay.call("select_board_target", "" if _bar_is_stage else actor_id)


## A tap on the party card: its popover, when the party card holds the Why section.
func _on_party_card_pressed(_actor_id: String) -> void:
	_toggle_popover(_party_card)


## Composes the spirit ally's one-line objective status from objective_state.
## escort → "Arrived" (destination reached) / "Escorting"; protect → "N rounds left" / "Protect".
## Returns "Fallen" when the spirit is dead. Empty objective_state degrades to "" (no line).
func _spirit_progress_text(obj_state: Dictionary) -> String:
	if obj_state.is_empty():
		return ""
	if obj_state.has("spirit_alive") and not bool(obj_state.get("spirit_alive", true)):
		return "Fallen"
	var guide_mode: String = str(obj_state.get("guide_mode", ""))
	if guide_mode == "escort":
		return "Arrived" if bool(obj_state.get("destination_reached", false)) else "Escorting"
	var rounds_remaining: int = int(obj_state.get("rounds_remaining", 0))
	if rounds_remaining > 0:
		return "%d rounds left" % rounds_remaining
	return "Protect"

func _apply_shell_layout() -> void:
	var insets: Vector4 = _layout.get("safe_insets", Vector4.ZERO)
	var logical_size_v: Variant = _layout.get("logical_size", Vector2(1280, 720))
	var logical_size: Vector2 = logical_size_v if logical_size_v is Vector2 else Vector2(1280, 720)
	var safe_left := maxf(_CHROME_EDGE_INSET, ceilf(insets.x))
	var safe_right := maxf(_CHROME_EDGE_INSET, ceilf(insets.z))
	var safe_bottom := maxf(_CHROME_EDGE_INSET, ceilf(insets.w))
	var available_width := maxf(0.0, logical_size.x - safe_left - safe_right)
	var frame_width := minf(_ECHO_BAR_MAX_WIDTH, available_width)
	_frame_width = frame_width
	_safe_rect = Rect2(safe_left, maxf(_CHROME_EDGE_INSET, ceilf(insets.y)), available_width, maxf(0.0, logical_size.y - maxf(_CHROME_EDGE_INSET, ceilf(insets.y)) - safe_bottom))
	var frame_left := safe_left + maxf(0.0, (available_width - frame_width) * 0.5)
	if _echo_bar_frame == null:
		_echo_bar_frame = get_node_or_null("%EchoBarFrame") as HBoxContainer
	if _echo_bar_scroll == null:
		_echo_bar_scroll = get_node_or_null("%EchoBarScroll") as ScrollContainer
	if _echo_bar_frame != null:
		_echo_bar_frame.offset_left = frame_left
		_echo_bar_frame.offset_right = frame_left + frame_width
	_place_echo_bar()
	if _echo_bar_scroll != null:
		_echo_bar_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if _inventory_panels != null:
		_inventory_panels.set_layout(_layout)
		var h := logical_size.y
		_inventory_panels.set_bottom_content_exclusion(int(ceilf(PathHudSizes.band_height(_pres, h) + ceilf(insets.w) + PathHudSizes.band_gap(_pres, h) + _PATH_BOTTOM_HUD)))
	if _popover != null and _popover.is_open():
		_fill_popover()


# ─────────────────────────────────────────────────────────────
# Overlay routing
# ─────────────────────────────────────────────────────────────

func _show_overlay_for_type(snap_type: String, snap: Dictionary) -> void:
	# flow.resolve is a dim modal overlay drawn ON TOP of the active venture screen.
	# It does NOT swap _active_overlay — the screen behind stays mounted. (V2-STAGE-004)
	if snap_type == "flow.resolve":
		var combat := _active_overlay as CombatBoardScreen
		if combat != null:
			combat.clear_pursue_exit()
		_emit_realm_modal(&"realm.resolve", {
			"snapshot": snap.duplicate(true),
			"layout": _layout.duplicate(true),
		})
		return

	_clear_tracked_modal()

	# Arriving at any non-resolve type: tear down any existing resolve overlay first
	# so the destination screen shows cleanly without the modal on top.
	if _resolve_overlay != null:
		_resolve_overlay.queue_free()
		_resolve_overlay = null

	if not _scene_by_flow_type.has(snap_type):
		push_warning("RealmShell: no overlay mapped for snapshot type: " + snap_type)
		return

	var packed: PackedScene = _scene_by_flow_type[snap_type]
	if packed == null:
		return

	# Scene reuse: if same scene is already active, just update snapshot
	if _active_overlay != null and _active_overlay.scene_file_path == packed.resource_path:
		if _active_overlay.has_method("set_snapshot"):
			_active_overlay.call("set_snapshot", snap)
		return

	# Otherwise replace overlay
	if _active_overlay != null:
		_active_overlay.queue_free()
		_active_overlay = null

	var overlay := packed.instantiate()
	_overlay_root.add_child(overlay)
	_active_overlay = overlay as Control

	if _active_overlay != null and _active_overlay.has_signal("action_requested"):
		var ok := _active_overlay.connect("action_requested", Callable(self, "_on_overlay_action_requested"))
		if ok != OK:
			push_warning("RealmShell: failed to connect overlay action_requested (err=%d)" % ok)
	if _active_overlay != null and _active_overlay.has_signal("advance_started"):
		_active_overlay.connect("advance_started", _on_advance_started)
	if _active_overlay != null and _active_overlay.has_signal("travel_started"):
		_active_overlay.connect("travel_started", _on_travel_started)
	if _active_overlay != null and _active_overlay.has_signal("stop_beat"):
		_active_overlay.connect("stop_beat", _on_stop_beat)
	if _active_overlay != null and _active_overlay.has_signal("hazard_noticed"):
		_active_overlay.connect("hazard_noticed", _on_hazard_noticed)
	if _active_overlay != null and _active_overlay.has_signal("bond_answer_beat"):
		_active_overlay.connect("bond_answer_beat", _on_bond_answer_beat)
	if _active_overlay != null and _active_overlay.has_signal("hazard_effect_planned"):
		_active_overlay.connect("hazard_effect_planned", _on_hazard_effect_planned)
	if _active_overlay != null and _active_overlay.has_signal("hazard_effect_fired"):
		_active_overlay.connect("hazard_effect_fired", _on_hazard_effect_fired)
	if _active_overlay != null and _active_overlay.has_signal("why_requested"):
		_active_overlay.connect("why_requested", _on_why_requested)
	if _active_overlay != null and _active_overlay.has_signal("modal_requested"):
		var modal_ok := _active_overlay.connect("modal_requested", Callable(self, "_on_overlay_modal_requested"))
		if modal_ok != OK:
			push_warning("RealmShell: failed to connect overlay modal_requested (err=%d)" % modal_ok)

	if _active_overlay != null and _active_overlay.has_method("set_snapshot"):
		_active_overlay.call("set_snapshot", snap)
	if _active_overlay != null and _active_overlay.has_method("set_layout"):
		_active_overlay.call("set_layout", _layout)

## Renders flow.resolve as a dim modal overlay added directly to RealmShell as the LAST
## child so it draws — and receives input — on top of both the active venture screen
## (_active_overlay, inside _overlay_root) AND the persistent %EchoBar (P4 playtest fix).
## Reuses the existing instance on repeated resolve snapshots (e.g. score update mid-scene).
func _show_resolve_overlay(snap: Dictionary) -> void:
	# Snapshot-reuse: overlay already live — just push updated data.
	if _resolve_overlay != null and is_instance_valid(_resolve_overlay):
		if _resolve_overlay.has_method("set_snapshot"):
			_resolve_overlay.call("set_snapshot", snap)
		return

	# Fresh instantiation.
	# P4 playtest fix: parent directly to RealmShell (not _overlay_root) and force
	# it to be the LAST child so it draws — and receives input — above %EchoBar.
	# _overlay_root reserves bottom space for the EchoBar (offset_bottom = -133)
	# and sits BEFORE %EchoBar in the tree, so anything mounted inside it is
	# occluded by the persistent bar. flow.resolve is a true full-screen modal
	# (its DimBackdrop must cover the EchoBar too), so it escapes that reserved
	# region entirely instead of being bounded by it.
	var overlay := _resolve_scene.instantiate()
	add_child(overlay)
	move_child(overlay, get_child_count() - 1)
	_resolve_overlay = overlay as Control

	if _resolve_overlay != null and _resolve_overlay.has_signal("action_requested"):
		var ok := _resolve_overlay.connect("action_requested", Callable(self, "_on_overlay_action_requested"))
		if ok != OK:
			push_warning("RealmShell: failed to connect resolve overlay action_requested (err=%d)" % ok)

	if _resolve_overlay != null and _resolve_overlay.has_method("set_snapshot"):
		_resolve_overlay.call("set_snapshot", snap)
	if _resolve_overlay != null and _resolve_overlay.has_method("set_layout"):
		_resolve_overlay.call("set_layout", _layout)

func _on_overlay_action_requested(action: Dictionary) -> void:
	# The pack panel is UI-local state: the HUD pack button toggles it and nothing is dispatched.
	if str(action.get("type", "")) == "ui.toggle_pack_panel":
		_inventory_panels.toggle_pack()
		return
	action_requested.emit(action)


func _on_inventory_state_changed() -> void:
	if _active_overlay != null and _active_overlay.has_method("set_pack_open"):
		_active_overlay.call("set_pack_open", _inventory_panels.is_pack_open())

func _on_overlay_modal_requested(modal_id: StringName, payload: Dictionary) -> void:
	_emit_realm_modal(modal_id, payload)

func _emit_realm_modal(modal_id: StringName, payload: Dictionary) -> void:
	var next_payload := payload.duplicate(true)
	next_payload["layout"] = _modal_layout()
	modal_requested.emit(modal_id, next_payload)


## The layout a modal gets, with the height of the party bar from the screen bottom; 0 for a bar with no cards.
func _modal_layout() -> Dictionary:
	var layout := _layout.duplicate(true)
	layout["bottom_bar_height"] = -_path_band.offset_top if _echo_bar.get_child_count() > 0 else 0.0
	return layout

func on_modal_accepted(modal_id: StringName, payload: Dictionary) -> void:
	if _popover != null:
		_popover.hide_now()
	_active_modal_id = modal_id
	_active_modal_payload = payload.duplicate(true)

func _clear_tracked_modal() -> void:
	_active_modal_id = &""
	_active_modal_payload = {}

func on_modal_dismissed(modal_id: StringName) -> void:
	if modal_id == &"inventory.discard":
		_inventory_panels.note_discard_modal_closed()
	if modal_id == _active_modal_id:
		_clear_tracked_modal()
