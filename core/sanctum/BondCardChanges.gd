class_name BondCardChanges
extends RefCounted

## The Bonds rows of the fight Resolve card (D-111). Read only: two bond arrays in, rows out. No write, no event.
## The clamp reasons exist only as `clamped` on the pair events `BondService.apply_pair_changes` wrote, so the rows
## read the events that `after` holds and `before` does not.

const MAX_ROWS: int = 4


## { rows: Array, more: int }. A pair gets a row when its tier changed or a cap or floor held its change back.
## Strongest absolute change first, ties keep the order of the `bonds` array. A pair with an Echo that is not in the
## roster (a guide spirit, an ally) or has no name gets no row (D-111, Jeff). `more` counts the rows past MAX_ROWS.
static func rows_between(before: Array, after: Array, roster: Array, cfg: Dictionary) -> Dictionary:
	var names := _names(roster)
	var found: Array = []
	for edge_v in after:
		if not (edge_v is Dictionary):
			continue
		var edge: Dictionary = edge_v
		var a_id := str(edge.get("actor_a", ""))
		var b_id := str(edge.get("actor_b", ""))
		if not names.has(a_id) or not names.has(b_id):
			continue
		var old_edge: Dictionary = BondService.get_edge(before, a_id, b_id)
		var from_view: Dictionary = BondService.view(before, cfg, a_id, b_id)
		var to_view: Dictionary = BondService.view(after, cfg, a_id, b_id)
		var held := _held_back(_new_events(old_edge.get("events", []), edge.get("events", [])))
		var crossed: bool = int(from_view["tier"]) != int(to_view["tier"])
		if not crossed and held.is_empty():
			continue
		var row: Dictionary = {
			"a_id": a_id, "b_id": b_id,
			"a_name": str(names[a_id]), "b_name": str(names[b_id]),
			"tier_from": int(from_view["tier"]), "tier_to": int(to_view["tier"]),
			"tier_from_name": str(from_view["tier_name"]), "tier_to_name": str(to_view["tier_name"]),
			"bond_type": str(to_view["type"]),
			"crossed": crossed,
		}
		if not held.is_empty():
			var net: int = int(to_view["strength"]) - int(from_view["strength"])
			var id := _reason_id(held, net)
			row["reason"] = str(held["reason"])
			row["reason_text"] = str(BondService.REASON_WORDS[id])
		found.append({ "row": row, "size": absi(int(to_view["strength"]) - int(from_view["strength"])), "at": found.size() })
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if int(x["size"]) != int(y["size"]):
			return int(x["size"]) > int(y["size"])
		return int(x["at"]) < int(y["at"]))
	var rows: Array = []
	for f in found:
		rows.append(f["row"])
	var more: int = maxi(0, rows.size() - MAX_ROWS)
	return { "rows": rows.slice(0, MAX_ROWS), "more": more }


## The ONE pair whose strength changed most between two bond arrays: { a_id, b_id, a_name, b_name, direction:
## "closer"|"apart" }, or {} when no strength changed (D-143). Order: largest absolute net change, then a changed tier,
## then the larger absolute strength after, then `after` order. Roster Echoes with a name only.
static func biggest_change(before: Array, after: Array, roster: Array, cfg: Dictionary) -> Dictionary:
	var names := _names(roster)
	var best: Dictionary = {}
	var best_rank: Array = []
	for edge_v in after:
		if not (edge_v is Dictionary):
			continue
		var a_id := str((edge_v as Dictionary).get("actor_a", ""))
		var b_id := str((edge_v as Dictionary).get("actor_b", ""))
		if not names.has(a_id) or not names.has(b_id):
			continue
		var from_view: Dictionary = BondService.view(before, cfg, a_id, b_id)
		var to_view: Dictionary = BondService.view(after, cfg, a_id, b_id)
		var net := int(to_view["strength"]) - int(from_view["strength"])
		if net == 0:
			continue
		var rank: Array = [absi(net), 1 if int(from_view["tier"]) != int(to_view["tier"]) else 0, absi(int(to_view["strength"]))]
		# Strictly greater only, so the earlier pair keeps a full tie.
		if best_rank.is_empty() or rank > best_rank:
			best_rank = rank
			best = { "a_id": a_id, "b_id": b_id, "a_name": str(names[a_id]), "b_name": str(names[b_id]),
				"direction": "closer" if net > 0 else "apart" }
	return best


static func _names(roster: Array) -> Dictionary:
	var names: Dictionary = {}
	for r_v in roster:
		if r_v is Dictionary:
			var nm := str((r_v as Dictionary).get("name", "")).strip_edges()
			if not nm.is_empty():
				names[str((r_v as Dictionary).get("id", ""))] = nm
	return names


## The events `after_events` holds past `before_events`. The ring drops its oldest events, so the old list may
## have lost its head: find the smallest drop where the rest of the old list is the front of the new one.
static func _new_events(before_events: Variant, after_events: Variant) -> Array:
	var b: Array = before_events if before_events is Array else []
	var a: Array = after_events if after_events is Array else []
	for drop in range(b.size() + 1):
		var keep: int = b.size() - drop
		if keep <= a.size() and a.slice(0, keep) == b.slice(drop):
			return a.slice(keep)
	return a


## The clamped events that cut their change: { reason (the last one's), requested (the first one's) } or {}.
static func _held_back(events: Array) -> Dictionary:
	var out: Dictionary = {}
	for e_v in events:
		if not (e_v is Dictionary):
			continue
		var c_v: Variant = (e_v as Dictionary).get("clamped", null)
		if c_v is Dictionary and int((c_v as Dictionary).get("applied", 0)) != int((c_v as Dictionary).get("requested", 0)):
			out = { "reason": str((c_v as Dictionary).get("reason", "")),
				"requested": int(out.get("requested", (c_v as Dictionary).get("requested", 0))) }
	return out


## A cap reads the net direction over the fight; a net of 0 reads the first held-back request.
static func _reason_id(held: Dictionary, net: int) -> String:
	if str(held["reason"]) == "floor":
		return "floor"
	var dir: int = net if net != 0 else int(held["requested"])
	return "cap_up" if dir > 0 else "cap_down"
