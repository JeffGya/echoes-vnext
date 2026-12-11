# res://core/sanctum/BondService.gd
# V2-BOND-004: the bond system. Pure static, no state, no RNG, no save call.
# Ask: read-only questions about the bonds array. Resolve: situation to Outcome. Apply: the only writer.
# `cfg` is the dictionary from ConfigService.get_bond_cfg(). A cfg that lacks a key
# falls back to today's literal, so a caller may pass { "thresholds": {...} } alone.

class_name BondService
extends RefCounted

const TIER_NAMES: Array = [
	"Nemesis", "Rival", "Resentful", "Tense", "Wary", "Indifferent",
	"Familiar", "Friendly", "Trusted", "Bonded", "Kindred",
]

## Tier cuts for tiers +1..+5. Negative tiers mirror them: tier -k holds strength > -cuts[k].
const DEFAULT_TIER_CUTS: Array = [10, 30, 50, 70, 90]
const DEFAULT_RIVAL_MAX: int = -30
const DEFAULT_FRIEND_MIN: int = 30
const DEFAULT_MAX_BONDS: float = 4.0
const DEFAULT_RING_SIZE: int = 12
const RING_SIZE_FLOOR: int = 8
const RING_SIZE_CAP: int = 16


# ---------------------------------------------------------------------------
# Primitives (the former SocialGraphService math; SocialGraphService forwards here)
# ---------------------------------------------------------------------------

static func canonical_pair(a: String, b: String) -> Array:
	if a < b:
		return [a, b]
	return [b, a]


## Returns the edge dict for the canonical pair, or {} if none exists.
static func get_edge(bonds: Array, actor_a: String, actor_b: String) -> Dictionary:
	var pair := canonical_pair(actor_a, actor_b)
	for edge_v in bonds:
		if not (edge_v is Dictionary):
			continue
		var edge: Dictionary = edge_v
		if str(edge.get("actor_a", "")) == pair[0] and str(edge.get("actor_b", "")) == pair[1]:
			return edge
	return {}


## Tier -5..+5 for a strength. The positive side is inclusive (>=), the negative side is
## exclusive (> -cut), so strength 10 is tier +1 and strength -10 is tier -1.
static func get_tier(strength: int, cuts: Array = DEFAULT_TIER_CUTS) -> int:
	var n: int = cuts.size()
	for i in range(n - 1, -1, -1):
		if strength >= int(cuts[i]):
			return i + 1
	for i in range(n):
		if strength > -int(cuts[i]):
			return -i
	return -n


static func get_tier_name(tier: int) -> String:
	return TIER_NAMES[clampi(tier + 5, 0, 10)]


## "friend", "neutral" or "rival" from a strength and a thresholds dict.
static func get_bond_type(strength: int, thresholds: Dictionary) -> String:
	var rival_max: int = int(thresholds.get("rival_max", DEFAULT_RIVAL_MAX))
	var friend_min: int = int(thresholds.get("friend_min", DEFAULT_FRIEND_MIN))
	if strength <= rival_max:
		return "rival"
	if strength >= friend_min:
		return "friend"
	return "neutral"


static func get_bonds_for_actor(bonds: Array, actor_id: String) -> Array:
	var result: Array = []
	for edge_v in bonds:
		if not (edge_v is Dictionary):
			continue
		var edge: Dictionary = edge_v
		if str(edge.get("actor_a", "")) == actor_id or str(edge.get("actor_b", "")) == actor_id:
			result.append(edge)
	return result


## Edges, in bonds order, where both actors are in party_ids and the type is `bond_type`.
## Each element is [actor_a_id, actor_b_id].
static func pairs_in_party(bonds: Array, party_ids: Array, thresholds: Dictionary, bond_type: String) -> Array:
	var result: Array = []
	for edge_v in bonds:
		if not (edge_v is Dictionary):
			continue
		var edge: Dictionary = edge_v
		var a := str(edge.get("actor_a", ""))
		var b := str(edge.get("actor_b", ""))
		if not (a in party_ids) or not (b in party_ids):
			continue
		if get_bond_type(int(edge.get("strength", 0)), thresholds) == bond_type:
			result.append([a, b])
	return result


## Rows for one Echo against the given partners, sorted by tier ascending.
## Row: { echo_id, name, tier, tier_name, strength, bond_type }.
static func entries_for(actor_id: String, partner_ids: Array, roster: Array, bonds: Array, cfg: Dictionary) -> Array:
	if actor_id.is_empty() or partner_ids.is_empty():
		return []
	var name_by_id: Dictionary = {}
	for r_v in roster:
		if not (r_v is Dictionary):
			continue
		var r: Dictionary = r_v
		name_by_id[str(r.get("id", ""))] = str(r.get("name", ""))

	var entries: Array = []
	for partner_id_v in partner_ids:
		var partner_id: String = str(partner_id_v)
		var v: Dictionary = view(bonds, cfg, actor_id, partner_id)
		var partner_name := str(name_by_id.get(partner_id, "")).strip_edges()
		if partner_name.is_empty():
			partner_name = "Unknown Echo"
		entries.append({
			"echo_id": partner_id,
			"name": partner_name,
			"tier": v["tier"],
			"tier_name": v["tier_name"],
			"strength": v["strength"],
			"bond_type": v["type"],
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("tier", 0)) < int(b.get("tier", 0))
	)
	return entries


# ---------------------------------------------------------------------------
# Ask face (cfg-driven)
# ---------------------------------------------------------------------------

## One pair. { exists, strength, tier, tier_name, type }. A pair with no edge reads as strength 0.
static func view(bonds: Array, cfg: Dictionary, a: String, b: String) -> Dictionary:
	var edge: Dictionary = get_edge(bonds, a, b)
	var strength: int = int(edge.get("strength", 0))
	var tier: int = get_tier(strength, _cuts(cfg))
	return {
		"exists": not edge.is_empty(),
		"strength": strength,
		"tier": tier,
		"tier_name": get_tier_name(tier),
		"type": get_bond_type(strength, _thresholds(cfg)),
	}


static func type_of(bonds: Array, cfg: Dictionary, a: String, b: String) -> String:
	return get_bond_type(int(get_edge(bonds, a, b).get("strength", 0)), _thresholds(cfg))


## True when the pair is a friend or a rival by strength (a pair with no edge is not connected).
static func connected(bonds: Array, cfg: Dictionary, a: String, b: String) -> bool:
	return type_of(bonds, cfg, a, b) != "neutral"


## Connected pairs among echo_ids, in bonds order. Row: { a, b, strength, type }.
static func web(bonds: Array, cfg: Dictionary, echo_ids: Array) -> Array:
	var thr: Dictionary = _thresholds(cfg)
	var result: Array = []
	for edge_v in bonds:
		if not (edge_v is Dictionary):
			continue
		var edge: Dictionary = edge_v
		var a := str(edge.get("actor_a", ""))
		var b := str(edge.get("actor_b", ""))
		if not (a in echo_ids) or not (b in echo_ids):
			continue
		var strength: int = int(edge.get("strength", 0))
		var t: String = get_bond_type(strength, thr)
		if t != "neutral":
			result.append({ "a": a, "b": b, "strength": strength, "type": t })
	return result


## Edges that join echo_id to any id in ids, in bonds order (the edge dicts themselves).
static func near(bonds: Array, _cfg: Dictionary, echo_id: String, ids: Array) -> Array:
	var result: Array = []
	for edge_v in get_bonds_for_actor(bonds, echo_id):
		var edge: Dictionary = edge_v
		var other: String = str(edge.get("actor_b", "")) if str(edge.get("actor_a", "")) == echo_id \
			else str(edge.get("actor_a", ""))
		if other in ids:
			result.append(edge)
	return result


## Count of rival-type bonds from echo_id to the other members of ids.
static func rival_count(bonds: Array, cfg: Dictionary, echo_id: String, ids: Array) -> int:
	if echo_id.is_empty():
		return 0
	var rivals: int = 0
	for pid_v in ids:
		var pid := str(pid_v)
		if pid == echo_id:
			continue
		var edge: Dictionary = get_edge(bonds, echo_id, pid)
		if edge.is_empty():
			continue
		if get_bond_type(int(edge.get("strength", 0)), _thresholds(cfg)) == "rival":
			rivals += 1
	return rivals


## Friend bonds count +1 support, rival bonds -1 support; both count +1 density. Edges are those
## from actor_id to the members of ids. Divided by cfg.bond_scale.max_bonds, then clamped.
static func support_and_density(bonds: Array, cfg: Dictionary, actor_id: String, ids: Array) -> Dictionary:
	return support_and_density_of(near(bonds, cfg, actor_id, ids), cfg)


## The same tally over edges the caller already filtered. Non-Dictionary entries are skipped.
static func support_and_density_of(edges: Array, cfg: Dictionary) -> Dictionary:
	var scale_v: Variant = cfg.get("bond_scale", {})
	var scale: Dictionary = scale_v if scale_v is Dictionary else {}
	var max_bonds: float = maxf(1.0, float(scale.get("max_bonds", DEFAULT_MAX_BONDS)))
	var thr: Dictionary = _thresholds(cfg)
	var support_sum: float = 0.0
	var density_sum: float = 0.0
	for edge_v in edges:
		if not (edge_v is Dictionary):
			continue
		var bond_type: String = get_bond_type(int((edge_v as Dictionary).get("strength", 0)), thr)
		if bond_type == "friend":
			support_sum += 1.0
			density_sum += 1.0
		elif bond_type == "rival":
			support_sum -= 1.0
			density_sum += 1.0
	return {
		"support": clampf(support_sum / max_bonds, -1.0, 1.0),
		"density": clampf(density_sum / max_bonds, 0.0, 1.0),
	}


# ---------------------------------------------------------------------------
# Resolve face: a situation id plus inputs gives an Outcome. Pure, changes nothing.
# Callers keep costs, saves, dispatch and barks. Entries that need an ordered write
# carry a `step`; a caller applies each step's emotion, then that step's pair changes.
# ---------------------------------------------------------------------------

static func new_outcome(event_key: String = "") -> Dictionary:
	return {
		"pair_changes": [],
		"emotion_deltas": [],
		"recovery_modifiers": [],
		"marks_add": [],
		"marks_remove": [],
		"incident_seeds": [],
		"health_delta": 0,
		"bark_requests": [],
		"info": {},
		"event_key": event_key,
	}


## inputs by situation:
##   contact_effects { effects }          effects = ConversationService.get_social_effects rows
##   rite_non_chosen { consequences, chosen_id, roster }
##   vow_break       { bond_delta, vow_id }  hits every edge in `bonds`
##   companion_join  { echo_id, existing_ids, debuff }
##   party_met       { echo_id, party_ids }
static func resolve(situation: String, inputs: Dictionary, bonds: Array, _cfg: Dictionary) -> Dictionary:
	match situation:
		"contact_effects":
			return _resolve_contact_effects(inputs)
		"rite_non_chosen":
			return _resolve_rite_non_chosen(inputs)
		"vow_break":
			return _resolve_vow_break(inputs, bonds)
		"companion_join":
			return _resolve_companion_join(inputs)
		"party_met":
			return _resolve_party_met(inputs)
	var unknown: Dictionary = new_outcome("")
	(unknown["info"] as Dictionary)["unknown_situation"] = situation
	return unknown


## Entries of an Outcome list whose `step` equals `step`, in list order.
static func entries_at_step(entries: Array, step: int) -> Array:
	var result: Array = []
	for e_v in entries:
		if e_v is Dictionary and int((e_v as Dictionary).get("step", 0)) == step:
			result.append(e_v)
	return result


static func _pair_change(a: String, b: String, delta: int, reason: String, event_key: String, step: int = 0) -> Dictionary:
	return { "a": a, "b": b, "delta": delta, "reason": reason, "event_key": event_key, "step": step }


static func _resolve_contact_effects(inputs: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("contact.social")
	var effects_v: Variant = inputs.get("effects", [])
	var effects: Array = effects_v if effects_v is Array else []
	var step: int = 0
	for effect_v in effects:
		var effect: Dictionary = effect_v if effect_v is Dictionary else {}
		var eid := str(effect.get("echo_id", ""))
		var mdelta := int(effect.get("morale_delta", 0))
		var bdelta := int(effect.get("bond_delta", 0))
		var btarget := str(effect.get("bond_target_id", ""))
		var reason := str(effect.get("reason", ""))
		if mdelta != 0:
			(out["emotion_deltas"] as Array).append({
				"echo_id": eid, "morale": mdelta, "fear": 0,
				"reason": "contact.social." + reason, "step": step,
			})
		if bdelta != 0 and not btarget.is_empty():
			(out["pair_changes"] as Array).append(_pair_change(eid, btarget, bdelta, reason, "contact.social", step))
		step += 1
	(out["info"] as Dictionary)["steps"] = step
	return out


## The delta is the flat per-Echo value from WeavingRiteService, whatever the pair's strength.
static func _resolve_rite_non_chosen(inputs: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("weave.non_chosen")
	var chosen_id := str(inputs.get("chosen_id", ""))
	var cons_v: Variant = inputs.get("consequences", [])
	var consequences: Array = cons_v if cons_v is Array else []
	var roster_v: Variant = inputs.get("roster", [])
	var roster: Array = roster_v if roster_v is Array else []
	var known: Dictionary = {}
	for r_v in roster:
		if r_v is Dictionary:
			known[str((r_v as Dictionary).get("id", ""))] = true
	var step: int = 0
	for c_v in consequences:
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v
		var target_id := str(c.get("echo_id", "")).strip_edges()
		if target_id.is_empty() or target_id == chosen_id or not known.has(target_id):
			continue
		var morale := int(c.get("morale_delta", 0))
		var fear := int(c.get("fear_delta", 0))
		var bond := int(c.get("bond_delta", 0))
		if morale != 0 or fear != 0:
			(out["emotion_deltas"] as Array).append({
				"echo_id": target_id, "morale": morale, "fear": fear,
				"reason": "weave.non_chosen", "step": step,
			})
		if bond != 0:
			(out["pair_changes"] as Array).append(_pair_change(chosen_id, target_id, bond, "weave.non_chosen", "weave.non_chosen", step))
		step += 1
	(out["info"] as Dictionary)["steps"] = step
	(out["info"] as Dictionary)["applied"] = step
	return out


## Hits EVERY edge in `bonds`, in bonds order, not only pairs in the party, except a met-only record. `edges_affected` lists
## each one, also an edge the clamp leaves unchanged.
static func _resolve_vow_break(inputs: Dictionary, bonds: Array) -> Dictionary:
	var out: Dictionary = new_outcome("vow.break")
	var delta := int(inputs.get("bond_delta", 0))
	var affected: Array = []
	if delta != 0:
		for edge_v in bonds:
			if not (edge_v is Dictionary):
				continue
			var edge: Dictionary = edge_v
			var a := str(edge.get("actor_a", ""))
			var b := str(edge.get("actor_b", ""))
			if a != "" and b != "" and not is_met_only(edge):
				(out["pair_changes"] as Array).append(_pair_change(a, b, delta, "vow.break", "vow.break"))
				affected.append([a, b])
	(out["info"] as Dictionary)["edges_affected"] = affected
	(out["info"] as Dictionary)["vow_id"] = str(inputs.get("vow_id", ""))
	return out


## The seed edge against every existing roster Echo, in `existing_ids` order.
static func _resolve_companion_join(inputs: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("recruit.companion_join")
	var echo_id := str(inputs.get("echo_id", ""))
	var debuff := int(inputs.get("debuff", 0))
	var ids_v: Variant = inputs.get("existing_ids", [])
	var ids: Array = ids_v if ids_v is Array else []
	for other_id in ids:
		(out["pair_changes"] as Array).append(_pair_change(echo_id, str(other_id), debuff, "companion_join", "recruit.companion_join"))
	(out["info"] as Dictionary)["debuff"] = debuff
	return out


## Record only. `party_ids` already holds echo_id (it is appended before this runs).
static func _resolve_party_met(inputs: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("sanctum.party_met")
	var echo_id := str(inputs.get("echo_id", ""))
	var ids_v: Variant = inputs.get("party_ids", [])
	var ids: Array = ids_v if ids_v is Array else []
	var pairs: Array = []
	for other_v in ids:
		var other := str(other_v)
		if other == echo_id:
			continue
		pairs.append(canonical_pair(echo_id, other))
	(out["info"] as Dictionary)["met_pairs"] = pairs
	return out


# ---------------------------------------------------------------------------
# Apply face: the only bond writer. SocialGraphService.apply_score_delta forwards here.
# ---------------------------------------------------------------------------

## Applies each change in order to the canonical pair: creates a missing record, clamps -100..100,
## skips a zero delta and a change the clamp absorbs, logs "sanctum.bond_updated". Returns `bonds`.
## A change with `once: true` and a non-empty `event_key` writes nothing when the pair already holds
## that key. The other keys are situation labels that repeat on purpose (two contact turns).
static func apply_pair_changes(bonds: Array, pair_changes: Array, cfg: Dictionary, logger: StructuredLogger = null, t: int = 0) -> Array:
	var thresholds: Dictionary = _thresholds(cfg)
	var events_cap: int = _ring_size(cfg, "events_ring_size")
	var keys_cap: int = _ring_size(cfg, "event_keys_ring_size")
	for change_v in pair_changes:
		if not (change_v is Dictionary):
			continue
		var change: Dictionary = change_v
		var delta: int = int(change.get("delta", 0))
		if delta == 0:
			continue
		var pair := canonical_pair(str(change.get("a", "")), str(change.get("b", "")))
		var canon_a: String = str(pair[0])
		var canon_b: String = str(pair[1])
		var event_key: String = str(change.get("event_key", ""))
		var once: bool = bool(change.get("once", false)) and not event_key.is_empty()

		var edge: Dictionary = get_edge(bonds, canon_a, canon_b)
		if once and event_key in (edge.get("event_keys", []) as Array):
			continue
		var strength_before: int = int(edge.get("strength", 0))
		var strength_after: int = clampi(strength_before + delta, -100, 100)
		if strength_after == strength_before:
			continue

		if edge.is_empty():
			edge = new_pair_record(canon_a, canon_b)
			bonds.append(edge)
		edge["strength"] = strength_after
		edge["last_changed_t"] = t
		var events: Array = edge.get("events", [])
		events.append({ "t": t, "delta": delta, "reason": str(change.get("reason", "")), "event_key": event_key })
		edge["events"] = _trim_ring(events, events_cap)
		if once:
			var keys: Array = edge.get("event_keys", [])
			keys.append(event_key)
			edge["event_keys"] = _trim_ring(keys, keys_cap)

		if logger != null:
			logger.info(t, "sanctum.bond_updated", "Bond edge updated", {
				"actor_a": canon_a,
				"actor_b": canon_b,
				"delta": delta,
				"strength_before": strength_before,
				"strength_after": strength_after,
				"bond_type_before": get_bond_type(strength_before, thresholds),
				"bond_type_after": get_bond_type(strength_after, thresholds),
			})
	return bonds


## Writes `met` = { source, t } on each canonical pair that has none. A missing pair gets a
## strength-0 record. The first meeting stays. Returns `bonds`.
static func record_met(bonds: Array, pairs: Array, source: String, t: int) -> Array:
	for pair_v in pairs:
		if not (pair_v is Array) or (pair_v as Array).size() < 2:
			continue
		var pair := canonical_pair(str(pair_v[0]), str(pair_v[1]))
		var edge: Dictionary = get_edge(bonds, pair[0], pair[1])
		if edge.is_empty():
			edge = new_pair_record(pair[0], pair[1])
			bonds.append(edge)
		if (edge.get("met", {}) as Dictionary).is_empty():
			edge["met"] = { "source": source, "t": t }
	return bonds


## A fresh pair record. `last_changed_t` is -1 until a strength change.
static func new_pair_record(canon_a: String, canon_b: String) -> Dictionary:
	return {
		"actor_a": canon_a, "actor_b": canon_b, "strength": 0,
		"events": [], "event_keys": [], "marks": [], "last_changed_t": -1, "met": {},
	}


## Partners of actor_id whose pair record has a `met`, in bonds order.
static func met_partners(bonds: Array, actor_id: String) -> Array:
	var result: Array = []
	for edge_v in get_bonds_for_actor(bonds, actor_id):
		var edge: Dictionary = edge_v
		if (edge.get("met", {}) as Dictionary).is_empty():
			continue
		result.append(str(edge.get("actor_b", "")) if str(edge.get("actor_a", "")) == actor_id else str(edge.get("actor_a", "")))
	return result


## A record that exists only because the pair met: strength 0, no change yet. Writers that hit
## "every edge" skip it, so a meeting alone never makes a pair a target.
static func is_met_only(edge: Dictionary) -> bool:
	return int(edge.get("strength", 0)) == 0 and (edge.get("events", []) as Array).is_empty() \
		and not (edge.get("met", {}) as Dictionary).is_empty()


static func _trim_ring(ring: Array, cap: int) -> Array:
	while ring.size() > cap:
		ring.pop_front()
	return ring


# ---------------------------------------------------------------------------
# cfg readers
# ---------------------------------------------------------------------------

static func _thresholds(cfg: Dictionary) -> Dictionary:
	var v: Variant = cfg.get("thresholds", {})
	return v if v is Dictionary else {}


## Config numbers arrive as floats. A missing or malformed list falls back to the default cuts.
static func _cuts(cfg: Dictionary) -> Array:
	var v: Variant = cfg.get("tier_cuts", null)
	if not (v is Array) or (v as Array).size() != DEFAULT_TIER_CUTS.size():
		return DEFAULT_TIER_CUTS
	return v


static func _ring_size(cfg: Dictionary, key: String) -> int:
	var v: Variant = cfg.get("limits", {})
	var limits: Dictionary = v if v is Dictionary else {}
	return clampi(int(limits.get(key, DEFAULT_RING_SIZE)), RING_SIZE_FLOOR, RING_SIZE_CAP)
