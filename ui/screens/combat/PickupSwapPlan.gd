class_name PickupSwapPlan
extends RefCounted

## Pure helpers for the pickup swap (V2-ITEM-001b U3). Port of the swap reducer of `pickup-event-playable.html`
## (`partners`, `twinPartners`, `swapRefusal`, `confirm`, preview). Reads a `flow.pickup` snapshot, returns plain data.
## The core decides every rule (`swap.targets`, `swap.twins`, `swap.reason_key`); this file only reads them.
## Ids are find ids (`finds[].find_id`) and pack entry ids (`pack.slots[].id`). Never shown to the player.

const PHASE_IDLE := "idle"
const REFUSAL_SAME := "same"
const REFUSAL_NO_TARGET := "no_target"
const REFUSAL_NOT_PARTNER := "not_partner"
## The only reason keys `button_state` returns; the UI keeps one tooltip text per key. `frozen` is not one: it has no button (D-54).
const REFUSAL_KEYS: Array = ["used", "has_room", "nothing_left", REFUSAL_SAME, REFUSAL_NO_TARGET]
const PHASE_PICK := "swap_pick"
const PHASE_PREVIEW := "swap_preview"
const ACTION_PICK := "pickup.swap.pick"
const TAP_PICK := "pick"
const TAP_TWIN := "twin"
const TAP_NONE := "none"
const MODE_ORIGIN := "origin"
const MODE_LEGAL := "legal"
const MODE_TWIN := "twin"
const MODE_DIM := "dim"
const MODE_INCOMING := "incoming"
const MODE_DROPPED := "dropped"
const GHOST_PREVIEW := "preview"
const GHOST_LOST := "lost"
const SIDE_FIELD := "field"
const SIDE_PACK := "pack"
const _ON_FIELD := ["left", "tried"]
## The look keys `trade` reads (`PickupEventPlan.swap_look`).
const TRADE_KEYS: Array = ["trade_len", "trade_arc", "trade_scale", "trade_settle", "line_hold", "token_pulse_ring_px", "reduced_trade_len", "lit_fade"]
## The keyframe of the mockup's token pulse where the peak lies (`@keyframes tokp`: 0%, 40%, 100%). Shape only; every time and size is config.
const PULSE_PEAK_AT := 0.4


## Ids the origin may be traded with (both directions are in the snapshot). [] when the swap is not offered.
static func legal_targets(snapshot: Dictionary, origin_id: String) -> Array:
	var out: Array = []
	var t_v: Variant = _swap(snapshot).get("targets", {})
	var list_v: Variant = (t_v as Dictionary).get(origin_id, []) if t_v is Dictionary else []
	for id: Variant in (list_v if list_v is Array else []):
		out.append(str(id))
	return out


## True when the player taps an item of the same type as the origin (mockup: 'These two are the same.').
## `swap.twins` holds them for the origin of the snapshot; for any other origin the type ids decide.
static func is_twin_refusal(snapshot: Dictionary, origin_id: String, target_id: String) -> bool:
	var sw := _swap(snapshot)
	# The core's own twin list is the authority for the origin it was built for; the type compare below covers
	# every other origin (the snapshot lists twins for one origin only).
	if str(sw.get("origin", "")) == origin_id and not origin_id.is_empty():
		return _strings(sw.get("twins", [])).has(target_id)
	var a := _item(snapshot, origin_id)
	var b := _item(snapshot, target_id)
	return not a.is_empty() and not b.is_empty() and a["side"] != b["side"] \
		and str(a["type_id"]) == str(b["type_id"]) and not str(a["type_id"]).is_empty()


## The trade of `origin_id` and `target_id` before it is confirmed. { ok, reason } when it is not a legal pair
## ("same" for a twin, "not_partner" otherwise). When ok:
##   find_id, pack_id, from_slot (index of the dropped entry in `pack.slots` now), slot (index of the incoming find in
##   the NEW order: the same index, D-105), cell (the find's field place),
##   pack_after: [{ id, type_id, name, ghost, from, slot }]  the pack panel in the order the core gives after the
##     commit: the incoming find (a ghost, id = its pack entry id) takes the dropped entry's index; the others keep theirs (D-105),
##   field_after: [{ id, type_id, name, ghost, from, cell }]  finds still on the field, plus the dropped item as a ghost,
##   dropped: { id, type_id, name, was_find, find_id }  the pack item that goes to the field and is lost (D-27, D-28);
##     `was_find` = a find taken in this event; it goes back to left (design 6.2),
##   lost_at_end: true, swap_left_after: 0.
static func preview(snapshot: Dictionary, origin_id: String, target_id: String) -> Dictionary:
	var a := _item(snapshot, origin_id)
	var b := _item(snapshot, target_id)
	if a.is_empty() or b.is_empty() or a["side"] == b["side"]:
		return { "ok": false, "reason": REFUSAL_NOT_PARTNER }
	if not legal_targets(snapshot, origin_id).has(target_id):
		return { "ok": false, "reason": REFUSAL_SAME if is_twin_refusal(snapshot, origin_id, target_id) else REFUSAL_NOT_PARTNER }
	var field: Dictionary = a if a["side"] == SIDE_FIELD else b
	var pack: Dictionary = a if a["side"] == SIDE_PACK else b
	var dropped := _dropped_of(snapshot, pack)
	var from_slot := int(pack["slot"])
	var pack_after: Array = []
	for i in _slots(snapshot).size():
		var s: Dictionary = _slots(snapshot)[i]
		if i == from_slot:
			pack_after.append({ "id": "item:%s:%s" % [str(_data(snapshot).get("situation_id", "")), str(field["id"])],
				"type_id": str(field["type_id"]), "name": str(field["name"]), "ghost": true, "from": SIDE_FIELD, "slot": i })
		else:
			pack_after.append({ "id": str(s.get("id", "")), "type_id": str(s.get("type_id", "")), "name": str(s.get("name", "")),
				"ghost": false, "from": SIDE_PACK, "slot": i })
	var field_after: Array = []
	for f: Dictionary in _field_finds(snapshot):
		if str(f["find_id"]) != str(field["id"]):
			field_after.append({ "id": str(f["find_id"]), "type_id": str(f["type_id"]), "name": str(f["name"]),
				"ghost": false, "from": SIDE_FIELD, "cell": int(f["cell"]) })
	field_after.append({ "id": str(pack["id"]), "type_id": str(pack["type_id"]), "name": str(pack["name"]),
		"ghost": true, "from": SIDE_PACK, "cell": int(field["cell"]) })
	return { "ok": true, "reason": "", "find_id": str(field["id"]), "pack_id": str(pack["id"]),
		"from_slot": from_slot, "slot": from_slot,
		"cell": int(field["cell"]), "pack_after": pack_after, "field_after": field_after, "dropped": dropped,
		"lost_at_end": true, "swap_left_after": 0 }


## What the UI shows after the core confirmed the swap (read the new snapshot). { ok: false } when no swap is
## spent or nothing was dropped. When ok: dropped { id, type_id, name, was_find, find_id }, in_find_id (the find now
## in the pack), slot (its place in `pack.slots`, which is the core order: -1 when not listed), lost_at_end, swap_left, pack_ids.
static func after_confirm(snapshot: Dictionary) -> Dictionary:
	var sw := _swap(snapshot)
	var d_v: Variant = sw.get("dropped", {})
	var dropped_raw: Dictionary = d_v if d_v is Dictionary else {}
	var pack_ids: Array = _slots(snapshot).map(func(s: Dictionary) -> String: return str(s.get("id", "")))
	if not bool(sw.get("spent", false)) or dropped_raw.is_empty():
		return { "ok": false, "pack_ids": pack_ids, "swap_left": int(_data(snapshot).get("swap_left", 0)) }
	var fid := _find_id_of_pack_id(snapshot, str(dropped_raw.get("id", "")))
	var dropped := { "id": str(dropped_raw.get("id", "")), "type_id": str(dropped_raw.get("type_id", "")),
		"name": str(dropped_raw.get("name", "")), "was_find": not fid.is_empty(), "find_id": fid }
	var in_id := ""
	var best := -1
	for f: Dictionary in _finds(snapshot):
		if str(f.get("status", "")) == "taken" and int(f.get("pick_index", -1)) > best:
			best = int(f["pick_index"])
			in_id = str(f["find_id"])
	var slot := -1
	for i in _slots(snapshot).size():
		if str((_slots(snapshot)[i] as Dictionary).get("find_id", "")) == in_id and not in_id.is_empty():
			slot = i
	return { "ok": true, "dropped": dropped, "in_find_id": in_id, "slot": slot, "lost_at_end": true,
		"swap_left": int(_data(snapshot).get("swap_left", 0)), "pack_ids": pack_ids }


## The Swap button of the details panel (D-25, D-54). The selected item comes from `data.selected`.
## { visible, enabled, refusal_key, action }.
##   frozen chooser or any phase but idle or nothing selected: not visible (no button at all, D-54);
##   offered and the selected item has a legal partner: visible and enabled, `action` = the `cta.swap` action;
##   otherwise visible and disabled, `refusal_key` = swap.reason_key when it is in REFUSAL_KEYS, "same" when every possible
##   partner is a twin, "no_target" when the selected id cannot be swapped or the core key is unknown. A `frozen` reason: no button.
static func button_state(snapshot: Dictionary) -> Dictionary:
	var data := _data(snapshot)
	var hidden := { "visible": false, "enabled": false, "refusal_key": "", "action": {} }
	var sel_v: Variant = data.get("selected", {})
	var sel: Dictionary = sel_v if sel_v is Dictionary else {}
	if bool(data.get("frozen", false)) or str(data.get("phase", "")) != PHASE_IDLE or sel.is_empty():
		return hidden
	var sw := _swap(snapshot)
	var id := str(sel.get("id", ""))
	var targets_v: Variant = sw.get("targets", {})
	var targets: Dictionary = targets_v if targets_v is Dictionary else {}
	if bool(sw.get("offered", false)):
		if not targets.has(id):
			return { "visible": true, "enabled": false, "refusal_key": REFUSAL_NO_TARGET, "action": {} }
		if not (targets[id] as Array).is_empty():
			var act_v: Variant = (snapshot.get("actions", {}) as Dictionary).get("cta.swap", {}) if snapshot.get("actions", {}) is Dictionary else {}
			return { "visible": true, "enabled": true, "refusal_key": "", "action": act_v if act_v is Dictionary else {} }
		return { "visible": true, "enabled": false, "refusal_key": REFUSAL_SAME, "action": {} }
	var key := str(sw.get("reason_key", ""))
	if key == "frozen":
		return hidden
	return { "visible": true, "enabled": false, "refusal_key": key if REFUSAL_KEYS.has(key) else REFUSAL_NO_TARGET, "action": {} }


## Which items stay lit while the player picks the other side of the swap (mockup `idleView` swapPick).
## `origin_id` "" reads `swap.origin`. { origin, items: { id: { role, dim, tappable } } } for every find on the
## field and every pack entry. role: "origin", "legal", "twin" or "other". Legal items and the origin are lit;
## a twin is dimmed but tappable (it shows the refusal line); other items are dimmed and not tappable.
static func dim_map(snapshot: Dictionary, origin_id: String) -> Dictionary:
	var origin := origin_id if not origin_id.is_empty() else str(_swap(snapshot).get("origin", ""))
	var legal := legal_targets(snapshot, origin)
	var items := {}
	for id: String in _ids(snapshot):
		var role := "other"
		if id == origin:
			role = "origin"
		elif legal.has(id):
			role = "legal"
		elif not origin.is_empty() and is_twin_refusal(snapshot, origin, id):
			role = "twin"
		items[id] = { "role": role, "dim": role == "twin" or role == "other", "tappable": role == "legal" or role == "twin" }
	return { "origin": origin, "items": items }


## What a tap on `tapped_id` does while the player picks the other side of the swap. { kind, action }.
##   "pick": send `action` (`pickup.swap.pick { id }`); the id is a legal partner of the origin, so the core accepts it.
##   "twin": send nothing, show the twin line (the tapped item has the origin's type).
##   "none": do nothing (origin, same side, dim item, ghost, unknown id, wrong phase, or `origin_id` is not the snapshot's origin).
## `origin_id` "" reads `swap.origin`. The core only reads `swap.origin`, so any other origin is refused here.
static func tap(snapshot: Dictionary, origin_id: String, tapped_id: String) -> Dictionary:
	var none := { "kind": TAP_NONE, "action": {} }
	var origin := str(_swap(snapshot).get("origin", ""))
	if str(_data(snapshot).get("phase", "")) != PHASE_PICK or origin.is_empty() or tapped_id.is_empty() \
			or (not origin_id.is_empty() and origin_id != origin):
		return none
	if legal_targets(snapshot, origin).has(tapped_id):
		return { "kind": TAP_PICK, "action": { "type": ACTION_PICK, "payload": { "id": tapped_id } } }
	if tapped_id != origin and not _item(snapshot, tapped_id).is_empty() and is_twin_refusal(snapshot, origin, tapped_id):
		return { "kind": TAP_TWIN, "action": {} }
	return none


## One mode per find on the field and per pack entry, for `swap_pick` and `swap_preview`. { phase, origin, target, items }.
## items: { id: { mode, side ("field" or "pack"), tappable } }; {} outside the two phases.
##   swap_pick: "origin", "legal" (lit, tappable), "twin" (dim, tappable: it shows the twin line), "dim" (not tappable). Same source as `dim_map`.
##   swap_preview: "incoming" (the find that goes into the pack), "dropped" (the pack item that is lost), "dim" for the rest. None is tappable.
## A preview whose pair is not legal reads as all "dim".
static func modes(snapshot: Dictionary) -> Dictionary:
	var phase := str(_data(snapshot).get("phase", ""))
	var sw := _swap(snapshot)
	var out := { "phase": phase, "origin": "", "target": "", "items": {} }
	if phase != PHASE_PICK and phase != PHASE_PREVIEW:
		return out
	var origin := str(sw.get("origin", ""))
	out["origin"] = origin
	var items := {}
	if phase == PHASE_PICK:
		var role_mode := { "origin": MODE_ORIGIN, "legal": MODE_LEGAL, "twin": MODE_TWIN, "other": MODE_DIM }
		var dm: Dictionary = dim_map(snapshot, origin)["items"]
		for id: String in dm:
			items[id] = { "mode": role_mode[str(dm[id]["role"])], "side": str(_item(snapshot, id).get("side", "")),
				"tappable": bool(dm[id]["tappable"]) }
	else:
		var target := str(sw.get("target", ""))
		out["target"] = target
		var pv := preview(snapshot, origin, target)
		for id: String in _ids(snapshot):
			var mode := MODE_DIM
			if bool(pv["ok"]):
				if id == str(pv["find_id"]):
					mode = MODE_INCOMING
				elif id == str(pv["pack_id"]):
					mode = MODE_DROPPED
			items[id] = { "mode": mode, "side": str(_item(snapshot, id).get("side", "")), "tappable": false }
	out["items"] = items
	return out


## The ghosts drawn on the ground: [{ item, tile, kind, side }]. `item` = { id, type_id, name, kind, grade, quantity }; `tile` = { col, row };
## `side` = PickupHitRules.SIDE_GHOST, which can_select refuses.
##   "preview" (swap_preview, legal pair): the pack item that is dropped, on the tile of the incoming find.
##   "lost" (a swap is spent): the dropped item, on the tile of the find that went into the pack. Not drawn when the dropped item
##     was a find of this event: the core put it back to `left`, so it already shows as its own normal find (never twice).
##     A dropped held piece or stack has no find row and no tile; only this ghost shows it.
## [] otherwise.
static func ghosts(snapshot: Dictionary) -> Array:
	var data := _data(snapshot)
	var phase := str(data.get("phase", ""))
	var sw := _swap(snapshot)
	if phase == PHASE_PREVIEW:
		var pv := preview(snapshot, str(sw.get("origin", "")), str(sw.get("target", "")))
		if not bool(pv["ok"]):
			return []
		var tile := _tile_of(snapshot, str(pv["find_id"]))
		var slot: Dictionary = _slots(snapshot)[int(pv["from_slot"])]
		if tile.is_empty():
			return []
		return [{ "item": _item_view(slot, str(slot.get("id", ""))), "tile": tile, "kind": GHOST_PREVIEW, "side": PickupHitRules.SIDE_GHOST }]
	if phase == PHASE_PICK:
		return []
	var res := after_confirm(snapshot)
	if not bool(res["ok"]):
		return []
	var gone: Dictionary = res["dropped"]
	if bool(gone["was_find"]) and str(_find_row(snapshot, str(gone["find_id"])).get("status", "")) != "taken":
		return []
	var lost_tile := _tile_of(snapshot, str(res["in_find_id"]))
	if lost_tile.is_empty():
		return []
	var raw: Dictionary = sw["dropped"]
	return [{ "item": _item_view(raw, str(raw.get("id", ""))), "tile": lost_tile, "kind": GHOST_LOST, "side": PickupHitRules.SIDE_GHOST }]


## The incoming find as a ghost in the pack slot of the dropped item (swap_preview only): { item, slot } or {}.
## `slot` = index in `pack.slots` of the item that is dropped.
static func pack_ghost(snapshot: Dictionary) -> Dictionary:
	if str(_data(snapshot).get("phase", "")) != PHASE_PREVIEW:
		return {}
	var sw := _swap(snapshot)
	var pv := preview(snapshot, str(sw.get("origin", "")), str(sw.get("target", "")))
	if not bool(pv["ok"]):
		return {}
	return { "item": _item_view(_find_row(snapshot, str(pv["find_id"])), str(pv["find_id"])), "slot": int(pv["from_slot"]) }


## The trade after a confirm (D-87 i). `prev` is the snapshot the board showed before (it must be the legal `swap_preview`), `snapshot` the
## `idle` snapshot that follows with `swap.spent`, `look` = `PickupEventPlan.swap_look(snapshot)`. { valid: false } for anything else (a reload,
## a first snapshot, another event, a pair that does not match, a missing look key): the caller then draws the end state at once.
## When valid: in_row / out_row (the rows of the incoming find and the dropped pack item, for the two flying tiles), in_tile (where the find lay),
## out_tile (where the dropped item ends: the find's tile for a held item, its own tile for a gathered find), from_slot (the dropped item's slot in `prev`),
## to_slot (the incoming find's slot in `snapshot`), out_mark_id (the ground mark of the dropped item), reduced, len (flight or fade), arc, grow,
## settle, lit_fade, line_hold, ring_px, total (the time when nothing moves any more).
static func trade(prev: Dictionary, snapshot: Dictionary, look: Dictionary, reduced: bool) -> Dictionary:
	var none := { "valid": false }
	for key: String in TRADE_KEYS:
		if not (typeof(look.get(key, null)) in [TYPE_INT, TYPE_FLOAT]):
			return none
	if str(_data(prev).get("phase", "")) != PHASE_PREVIEW or str(_data(snapshot).get("phase", "")) != PHASE_IDLE or identity_of(_data(prev)) != identity_of(_data(snapshot)):
		return none
	var sw := _swap(prev)
	var pv := preview(prev, str(sw.get("origin", "")), str(sw.get("target", "")))
	var res := after_confirm(snapshot)
	if not bool(pv["ok"]) or not bool(res["ok"]):
		return none
	var gone: Dictionary = res["dropped"]
	if str(gone["id"]) != str(pv["pack_id"]) or str(res["in_find_id"]) != str(pv["find_id"]):
		return none
	var in_tile := _tile_of(prev, str(pv["find_id"]))
	var out_tile := _tile_of(snapshot, str(gone["find_id"])) if bool(gone["was_find"]) else in_tile
	if in_tile.is_empty() or out_tile.is_empty():
		return none
	var fly := float(look["reduced_trade_len"] if reduced else look["trade_len"])
	var settle := float(look["trade_settle"])
	var lit := float(look["lit_fade"])
	return { "valid": true, "reduced": reduced, "in_row": _find_row(prev, str(pv["find_id"])).duplicate(), "out_row": (_slots(prev)[int(pv["from_slot"])] as Dictionary).duplicate(),
		"in_tile": in_tile, "out_tile": out_tile, "from_slot": int(pv["from_slot"]), "to_slot": int(res["slot"]) if int(res["slot"]) >= 0 else int(pv["slot"]),
		"out_mark_id": str(gone["find_id"]) if bool(gone["was_find"]) else str(gone["id"]),
		"len": fly, "arc": float(look["trade_arc"]), "grow": float(look["trade_scale"]), "settle": settle, "lit_fade": lit,
		"line_hold": float(look["line_hold"]), "ring_px": float(look["token_pulse_ring_px"]), "total": fly if reduced else fly + maxf(settle, lit) }


## The trade at time `t` (seconds from the confirm). Pure.
##   in_k / out_k: 0..1 along the path of the incoming find (ground to pack slot) and of the dropped item (pack slot to ground); in_arc / out_arc: the
##     vertical offset in px (the find rises, the dropped item dips); in_scale / out_scale: the size factor (the find grows, the dropped item shrinks back);
##   fly_alpha: the alpha of the two flying tiles; dest_alpha: the alpha of the pack slot of the find and of the ground mark of the dropped item;
##   lit: the cream ring of the pack slot (1 at the landing, 0 after `lit_fade`); landed: the items have arrived (the done line shows from here).
## Reduced motion: no path, no arc, no scale, no lit ring; the two tiles stay where they are and fade out while their places fade in over `len`.
static func trade_frame(plan: Dictionary, t: float) -> Dictionary:
	var fly := float(plan["len"])
	var u := clampf(t / maxf(fly, 0.0001), 0.0, 1.0)
	var landed := t >= fly
	var lit := 0.0
	if landed and not bool(plan["reduced"]):
		lit = 1.0 - PickupEventPlan.eased("out", clampf((t - fly) / maxf(float(plan["lit_fade"]), 0.0001), 0.0, 1.0))
	if bool(plan["reduced"]):
		return { "landed": landed, "in_k": 0.0, "out_k": 0.0, "in_arc": 0.0, "out_arc": 0.0, "in_scale": 1.0, "out_scale": 1.0,
			"fly_alpha": 1.0 - u, "dest_alpha": u, "lit": lit }
	var e := PickupEventPlan.eased("smooth", u)
	var lift := sin(PI * e) * float(plan["arc"])
	var grow := float(plan["grow"])
	return { "landed": landed, "in_k": e, "out_k": e, "in_arc": -lift, "out_arc": lift, "in_scale": 1.0 + grow * e, "out_scale": 1.0 + grow * (1.0 - e),
		"fly_alpha": 0.0 if landed else 1.0, "dest_alpha": 1.0 if landed else 0.0, "lit": lit }


## True when the swap token pulses for this snapshot (D-87 j): the swap has just become offered. `prev` is the snapshot shown before ({} for the first one
## of the event: a reload or a first view never pulses). It is offered now in `idle`, and it was not before: the intro was on, or `prev` was an idle
## snapshot with no offer. A return from the swap pick or preview never pulses.
static func pulse_due(prev: Dictionary, snapshot: Dictionary) -> bool:
	if prev.is_empty() or identity_of(_data(prev)) != identity_of(_data(snapshot)):
		return false
	if str(_data(snapshot).get("phase", "")) != PHASE_IDLE or not bool(_swap(snapshot).get("offered", false)):
		return false
	var before := str(_data(prev).get("phase", ""))
	return before == "intro" or (before == PHASE_IDLE and not bool(_swap(prev).get("offered", false)))


## The token pulse at progress `p` (0..1): the token scale, and the ring (its growth in px and its alpha), from the config values. Peak at `PULSE_PEAK_AT`.
## Each leg eases out, like the mockup's CSS keyframes.
static func pulse_at(p: float, peak_scale: float, ring_px: float, ring_alpha: float) -> Dictionary:
	var q := clampf(p, 0.0, 1.0)
	var k := PickupEventPlan.eased("out", q / PULSE_PEAK_AT) if q < PULSE_PEAK_AT else PickupEventPlan.eased("out", (1.0 - q) / (1.0 - PULSE_PEAK_AT))
	return { "scale": 1.0 + (peak_scale - 1.0) * k, "ring_px": ring_px * k, "ring_alpha": ring_alpha * k }


## The id of a given-up find of this event that lies on the ground again ("" for a held item or no spent swap). The scene gives it the lost look (D-89).
static func lost_find_id(snapshot: Dictionary) -> String:
	var res := after_confirm(snapshot)
	if not bool(res["ok"]) or not bool((res["dropped"] as Dictionary)["was_find"]):
		return ""
	var fid := str((res["dropped"] as Dictionary)["find_id"])
	return fid if str(_find_row(snapshot, fid).get("status", "")) != "taken" else ""


# ---------------------------------------------------------------------------
# Snapshot readers
# ---------------------------------------------------------------------------

## The name of an event: situation_id + run_count of a snapshot's `data`.
static func identity_of(data: Dictionary) -> String:
	return "%s#%d" % [str(data.get("situation_id", "")), int(data.get("run_count", 0))]


## The dim of the finds and tiles that are not partners: `dim_pick` in the swap pick, `dim_preview` in the preview (1.0 without the look values).
static func dim_of(snapshot: Dictionary, picking: bool) -> float:
	return float(PickupEventPlan.swap_look(snapshot).get("dim_pick" if picking else "dim_preview", 1.0))


static func _data(snapshot: Dictionary) -> Dictionary:
	var d: Variant = snapshot.get("data", {})
	return d if d is Dictionary else {}


static func _swap(snapshot: Dictionary) -> Dictionary:
	var s: Variant = _data(snapshot).get("swap", {})
	return s if s is Dictionary else {}


static func _strings(v: Variant) -> Array:
	var out: Array = []
	for x: Variant in (v if v is Array else []):
		out.append(str(x))
	return out


static func _finds(snapshot: Dictionary) -> Array:
	var v: Variant = _data(snapshot).get("finds", [])
	return (v as Array).filter(func(f: Variant) -> bool: return f is Dictionary) if v is Array else []


static func _field_finds(snapshot: Dictionary) -> Array:
	return _finds(snapshot).filter(func(f: Dictionary) -> bool: return _ON_FIELD.has(str(f.get("status", ""))))


static func _slots(snapshot: Dictionary) -> Array:
	var pack_v: Variant = _data(snapshot).get("pack", {})
	var v: Variant = (pack_v as Dictionary).get("slots", []) if pack_v is Dictionary else []
	return (v as Array).filter(func(s: Variant) -> bool: return s is Dictionary) if v is Array else []


## { id, side, type_id, name, slot, cell } of a field find or a pack entry; {} when the id is neither.
static func _item(snapshot: Dictionary, id: String) -> Dictionary:
	for f: Dictionary in _field_finds(snapshot):
		if str(f["find_id"]) == id:
			return { "id": id, "side": SIDE_FIELD, "type_id": str(f.get("type_id", "")), "name": str(f.get("name", "")),
				"slot": -1, "cell": int(f.get("cell", 0)) }
	var slots := _slots(snapshot)
	for i in slots.size():
		if str((slots[i] as Dictionary).get("id", "")) == id:
			return { "id": id, "side": SIDE_PACK, "type_id": str((slots[i] as Dictionary).get("type_id", "")),
				"name": str((slots[i] as Dictionary).get("name", "")), "slot": i, "cell": -1 }
	return {}


## The find id behind a pack entry id of this event, "" for a held piece. Same prefix rule as the snapshot builder.
static func _find_id_of_pack_id(snapshot: Dictionary, pack_id: String) -> String:
	var prefix := "item:%s:" % str(_data(snapshot).get("situation_id", ""))
	if not pack_id.begins_with(prefix):
		return ""
	var fid := pack_id.trim_prefix(prefix)
	for f: Dictionary in _finds(snapshot):
		if str(f.get("find_id", "")) == fid:
			return fid
	return ""


static func _dropped_of(snapshot: Dictionary, pack: Dictionary) -> Dictionary:
	var fid := ""
	for s: Dictionary in _slots(snapshot):
		if str(s.get("id", "")) == str(pack["id"]):
			fid = str(s.get("find_id", ""))
	var was_find := false
	for f: Dictionary in _finds(snapshot):
		if str(f.get("find_id", "")) == fid and str(f.get("status", "")) == "taken":
			was_find = not fid.is_empty()
	return { "id": str(pack["id"]), "type_id": str(pack["type_id"]), "name": str(pack["name"]),
		"was_find": was_find, "find_id": fid if was_find else "" }


## Find ids on the field, then pack entry ids.
static func _ids(snapshot: Dictionary) -> Array:
	var ids: Array = _field_finds(snapshot).map(func(f: Dictionary) -> String: return str(f["find_id"]))
	ids.append_array(_slots(snapshot).map(func(s: Dictionary) -> String: return str(s.get("id", ""))))
	return ids


static func _find_row(snapshot: Dictionary, find_id: String) -> Dictionary:
	for f: Dictionary in _finds(snapshot):
		if str(f.get("find_id", "")) == find_id and not find_id.is_empty():
			return f
	return {}


## `finds[].tile` as { col, row }, or {} when the find or its tile is missing.
static func _tile_of(snapshot: Dictionary, find_id: String) -> Dictionary:
	var t_v: Variant = _find_row(snapshot, find_id).get("tile", {})
	return (t_v as Dictionary).duplicate() if t_v is Dictionary else {}


static func _item_view(row: Dictionary, id: String) -> Dictionary:
	return { "id": id, "type_id": str(row.get("type_id", "")), "name": str(row.get("name", "")), "kind": str(row.get("kind", "")),
		"grade": str(row.get("grade", "")), "quantity": int(row.get("quantity", 1)) }
