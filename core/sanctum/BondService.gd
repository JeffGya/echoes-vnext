# res://core/sanctum/BondService.gd
# V2-BOND-004: the bond system. Pure static, no state, no save call. The one random draw is the rescue
# split (D-34): a seeded stream from its own CampaignSeed path, rebuilt from the inputs on each call.
# Ask: read-only questions about the bonds array. Resolve: situation to Outcome. Apply: the only writer.
# `cfg` is the dictionary from ConfigService.get_bond_cfg(). A cfg that lacks a key
# falls back to today's literal, so a caller may pass { "thresholds": {...} } alone.

class_name BondService
extends RefCounted

const TIER_NAMES: Array = [
	"Nemesis", "Rival", "Resentful", "Tense", "Wary", "Indifferent",
	"Familiar", "Friendly", "Trusted", "Bonded", "Kindred",
]
## The bonds line of the bond stop, by the index of TIER_NAMES; Indifferent has none. APPROVED (Jeff 2026-12-23, D-175).
const TIER_PHRASES: Array = [
	"Nemesis of", "Rival of", "Resentful of", "Tense with", "Wary of", "",
	"Familiar with", "Friendly with", "Trusted by", "Bonded with", "Kindred with",
]

## Tier cuts for tiers +1..+5. Negative tiers mirror them: tier -k holds strength > -cuts[k].
const DEFAULT_TIER_CUTS: Array = [10, 30, 50, 70, 90]
const DEFAULT_RIVAL_MAX: int = -30
const DEFAULT_FRIEND_MIN: int = 30
const DEFAULT_MAX_BONDS: float = 4.0
const DEFAULT_RING_SIZE: int = 12
const PULL_WEIGHTS: Dictionary = { "bond": 0.45, "lean": 0.20, "emotion": 0.15, "judgment": 0.20 }
const PULL_WEAK_BELOW: float = 0.40
const PULL_WEAK_RANGE: Array = [0.25, 0.55]
const PULL_STRONG_FROM: float = 0.70
const PULL_STRONG_RANGE: Array = [0.55, 0.90]
const PULL_BAND_GAP: float = 0.10
const PULL_OVERRIDE_MAX: int = 1
const PULL_RELUCTANT_BELOW: int = 15
const PULL_EDGE_EPSILON: float = 0.000001
const RING_SIZE_FLOOR: int = 8
const RING_SIZE_CAP: int = 16

const StagePartyStanceScript := preload("res://core/movement/StagePartyStance.gd")

const MET_SOURCE_DEPLOYED: String = "deployed"
## A `met` written before records carried a source.
const MET_SOURCE_LEGACY: String = "legacy"
## Event keys the player sees happen. A pair with one of these in `events` shows on the party
## screen before it meets (D-22).
const VISIBLE_EVENT_KEYS: Array = ["weave.non_chosen", "bond.rescue", "bond.rescue_forced", "bond.abandon", "bond.override"]

## Path rescue and abandon numbers (p1-numbers groups 4 and 5), read from data.sanctum.bond_situations.
## Each row is [default] or [default, floor, cap]; floor and cap exist only where p1 gives a range.
const SITUATION_DEFAULTS: Dictionary = {
	"rescue": {
		"friend_gain": [8, 2, 15], "neutral_gain": [3, 0, 8], "gain_limit_per_pair_per_path": [16, 8, 30],
		"rescued_morale": [6], "rescued_fear": [-8], "witness_friend_morale": [3], "witness_friend_fear": [-2],
	},
	"forced_rescue": { "bond_drop": [-3, -8, 0], "morale_drop": [-3], "split_drop": [-2, -6, 0] },
	"abandon": {
		"friend": [-10], "neutral": [-2], "rival": [0], "abandoned_morale": [-10], "abandoned_fear": [10],
		"witness_friend_morale": [-5], "witness_friend_fear": [4], "witness_other_morale": [-1], "witness_other_fear": [1],
	},
	"override": { "fear_medium": [4, 0, 12], "fear_strong": [8, 0, 16], "obeyer_drop_medium": [-2, -6, 0], "obeyer_drop_strong": [-4, -8, 0] },
}
## Split chance (p1 group 5): A = 0.7 A_bond + 0.3 (1 - E), A_bond = (15 - strength) / 75, p = clamp((A - 0.25) / 0.5, 0, 1).
const SPLIT_BOND_WEIGHT: float = 0.7
const SPLIT_STRENGTH_ZERO: float = 15.0
const SPLIT_STRENGTH_SPAN: float = 75.0
const SPLIT_P_OFFSET: float = 0.25
const SPLIT_P_SPAN: float = 0.5
## `left_behind:<echo_id>` on the pair of the stayer and the abandoned Echo. The id names the ABANDONED Echo.
const MARK_LEFT_BEHIND_PREFIX: String = "left_behind:"
## `break_away:<echo_id>` on the pair of the overriding Echo and the rescued Echo. The id names the Echo who acted,
## because a pair mark has no direction. BOND-003 will read it; nothing here removes an Echo from the party (D-03).
const MARK_BREAK_AWAY_PREFIX: String = "break_away:"
## Pull bands that may act against Keep going (D-09), in rank order.
const OVERRIDE_BAND_RANK: Dictionary = { "medium": 1, "strong": 2 }


# ---------------------------------------------------------------------------
# Primitives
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


## "friend" or "rival" for a bond type from get_bond_type; "" for neutral (a mid-range bond is on neither side).
static func side_of(bond_type: String) -> String:
	return bond_type if bond_type == "friend" or bond_type == "rival" else ""


## Words for the "Left behind" display. APPROVED (Jeff 2026-12-22, D-155). {them} is the abandoned Echo.
## `more` carries the meaning of `bond_choice_close_more` in data/ui/stage_why_text.json; core may not read ui data.
const LEFT_BEHIND_WORDS: Dictionary = {
	"chip": "Left behind",
	"was": "The party went on without {them}.",
	"left": "The party went on without %s.",
	"and": " and ",
	"more": "and %d more",
}
## The most names one `left` line shows before "and N more".
const LEFT_BEHIND_MAX_NAMES: int = 4


## A copy of LEFT_BEHIND_WORDS: { chip, was, left, and, more }.
static func left_behind_words() -> Dictionary:
	return LEFT_BEHIND_WORDS.duplicate(true)


## Words for the rite preview. APPROVED (Jeff 2026-12-22, D-166). `strain` and `unsettled` are keyed by the effect id.
const RITE_FALLOUT_WORDS: Dictionary = {
	"title": "Bonds at risk",
	"title_note": "(if you begin)",
	"heading": "Not chosen",
	"strain": "Will grow apart",
	"unsettled": "Will be uneasy",
	"note": "How much depends on the rite.",
}


## A copy of RITE_FALLOUT_WORDS plus `more` ("and %d more").
static func rite_fallout_words() -> Dictionary:
	return RITE_FALLOUT_WORDS.merged({ "more": LEFT_BEHIND_WORDS["more"] })


## Why a pair's change was held back on the Resolve card (D-111). APPROVED (Jeff 2026-12-22, D-155).
const REASON_WORDS: Dictionary = {
	"cap_up": "That is all one fight can change.",
	"cap_down": "That is all one fight can change.",
	"floor": "This fight can't push them further apart.",
}


## { friend: n, rival: n } over entries_for rows (by their bond_type); a key only when n > 0.
static func side_counts(rows: Array) -> Dictionary:
	var out: Dictionary = {}
	for r_v in rows:
		if r_v is Dictionary:
			var side := side_of(str((r_v as Dictionary).get("bond_type", "")))
			if not side.is_empty():
				out[side] = int(out.get(side, 0)) + 1
	return out


## Rows ordered by absolute strength, strongest first; equal strength keeps the input order.
static func strongest_first(rows: Array) -> Array:
	var keyed: Array = []
	for i in rows.size():
		keyed.append([absi(int((rows[i] as Dictionary).get("strength", 0))), i])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]) if a[0] == b[0] else int(a[0]) > int(b[0]))
	return keyed.map(func(k: Array) -> Variant: return rows[int(k[1])])


static func get_tier_phrase(tier: int) -> String:
	return TIER_PHRASES[clampi(tier + 5, 0, 10)]


## Rows ordered by signed strength, best bond first; equal strength keeps the input order.
static func best_first(rows: Array) -> Array:
	var keyed: Array = []
	for i in rows.size():
		keyed.append([int((rows[i] as Dictionary).get("strength", 0)), i])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]) if a[0] == b[0] else int(a[0]) > int(b[0]))
	return keyed.map(func(k: Array) -> Variant: return rows[int(k[1])])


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


## True if arch_a and arch_b form a rival archetype pair, in either order.
static func is_rival_archetype_pair(arch_a: String, arch_b: String, rival_pairs: Array) -> bool:
	for pair_v in rival_pairs:
		if not (pair_v is Array) or (pair_v as Array).size() < 2:
			continue
		var p: Array = pair_v
		var pa := str(p[0])
		var pb := str(p[1])
		if (pa == arch_a and pb == arch_b) or (pa == arch_b and pb == arch_a):
			return true
	return false


## The same rows side_counts counts, by level: [{ tier_name, count }]. Friend levels first, then rival levels;
## inside a side the level farthest from tier 0 first.
static func level_counts(rows: Array) -> Array:
	var out: Array = []
	for side: String in ["friend", "rival"]:
		var by_tier: Dictionary = {}
		for r_v in rows:
			if r_v is Dictionary and side_of(str((r_v as Dictionary).get("bond_type", ""))) == side:
				var tier := int((r_v as Dictionary).get("tier", 0))
				by_tier[tier] = int(by_tier.get(tier, 0)) + 1
		var tiers: Array = by_tier.keys()
		tiers.sort_custom(func(a: int, b: int) -> bool: return absi(a) > absi(b))
		for tier: int in tiers:
			out.append({ "tier_name": get_tier_name(tier), "count": by_tier[tier] })
	return out


## Rows for one Echo against the given partners, sorted by tier ascending.
## Row: { echo_id, name, tier, tier_name, strength, bond_type, left_behind?, left_behind_word? }.
## The two left_behind keys exist only when the pair carries a left-behind mark, in either direction.
static func entries_for(actor_id: String, partner_ids: Array, roster: Array, bonds: Array, cfg: Dictionary) -> Array:
	if actor_id.is_empty() or partner_ids.is_empty():
		return []
	var name_by_id: Dictionary = _name_by_id(roster)

	var entries: Array = []
	for partner_id_v in partner_ids:
		var partner_id: String = str(partner_id_v)
		var v: Dictionary = view(bonds, cfg, actor_id, partner_id)
		var row: Dictionary = {
			"echo_id": partner_id,
			"name": _display_name(name_by_id, partner_id),
			"tier": v["tier"],
			"tier_name": v["tier_name"],
			"strength": v["strength"],
			"bond_type": v["type"],
		}
		if _has_left_behind(get_edge(bonds, actor_id, partner_id)):
			row["left_behind"] = true
			row["left_behind_word"] = str(LEFT_BEHIND_WORDS["chip"])
		entries.append(row)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("tier", 0)) < int(b.get("tier", 0))
	)
	return entries


## The `bonds` rows of one party preview card, the same on the path, the stage map and the stage screen. [] when none.
static func shown_rows(actor_id: String, roster: Array, bonds: Array, cfg: Dictionary) -> Array:
	return entries_for(actor_id, shown_partners(bonds, actor_id), roster, bonds, cfg)


static func _name_by_id(roster: Array) -> Dictionary:
	var name_by_id: Dictionary = {}
	for r_v in roster:
		if r_v is Dictionary:
			name_by_id[str((r_v as Dictionary).get("id", ""))] = str((r_v as Dictionary).get("name", ""))
	return name_by_id


## "his" or "her", by the rule of `them_word`.
static func their_word(echo_id: String, roster: Array) -> String:
	return "his" if them_word(echo_id, roster) == "him" else "her"


## "him" or "her" for one Echo of `roster`; "her" when the Echo is not in it.
static func them_word(echo_id: String, roster: Array) -> String:
	for e_v in roster:
		if e_v is Dictionary and str((e_v as Dictionary).get("id", "")) == echo_id and ConversationService.uses_he(str((e_v as Dictionary).get("gender", ""))):
			return "him"
	return "her"


## A missing or blank roster name reads "Unknown Echo" (player-facing; Jeff approves the copy, D-108).
static func _display_name(name_by_id: Dictionary, echo_id: String) -> String:
	var n := str(name_by_id.get(echo_id, "")).strip_edges()
	return n if not n.is_empty() else "Unknown Echo"


static func _has_left_behind(edge: Dictionary) -> bool:
	var marks_v: Variant = edge.get("marks", [])
	for m_v in (marks_v if marks_v is Array else []):
		if str(m_v).begins_with(MARK_LEFT_BEHIND_PREFIX):
			return true
	return false


## Lines for the Base tab and the Overview tab: [{ dir: "left"|"was", text }], `left` first.
## `left`: one line naming every partner this Echo left behind, most recent first, at most LEFT_BEHIND_MAX_NAMES names,
## then "and N more". `was`: one line, no names, when this Echo is the abandoned one in any pair.
## Order by the mark number (`mark_seq`), newest first; equal numbers keep the order of `bonds`.
static func left_behind_lines(bonds: Array, echo_id: String, roster: Array) -> Array:
	var name_by_id: Dictionary = _name_by_id(roster)
	var own_mark: String = left_behind_mark(echo_id)
	var left: Array = []
	var was := false
	for i in range(bonds.size()):
		if not (bonds[i] is Dictionary):
			continue
		var edge: Dictionary = bonds[i]
		var a := str(edge.get("actor_a", ""))
		var b := str(edge.get("actor_b", ""))
		if a != echo_id and b != echo_id:
			continue
		var partner := b if a == echo_id else a
		var marks_v: Variant = edge.get("marks", [])
		var marks: Array = marks_v if marks_v is Array else []
		if own_mark in marks:
			was = true
		var partner_mark: String = left_behind_mark(partner)
		if partner_mark in marks:
			var seqs_v: Variant = edge.get("mark_seq", {})
			var seqs: Dictionary = seqs_v if seqs_v is Dictionary else {}
			left.append({ "name": _display_name(name_by_id, partner), "seq": int(seqs[partner_mark]), "i": i })
	left.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["i"]) < int(y["i"]) if int(x["seq"]) == int(y["seq"]) else int(x["seq"]) > int(y["seq"])
	)
	var out: Array = []
	if not left.is_empty():
		var shown: Array = []
		for k in range(mini(left.size(), LEFT_BEHIND_MAX_NAMES)):
			shown.append(str(left[k]["name"]))
		var names: String
		if left.size() > LEFT_BEHIND_MAX_NAMES:
			names = ", ".join(shown) + " " + str(LEFT_BEHIND_WORDS["more"]) % (left.size() - LEFT_BEHIND_MAX_NAMES)
		elif shown.size() == 1:
			names = shown[0]
		else:
			names = ", ".join(shown.slice(0, shown.size() - 1)) + str(LEFT_BEHIND_WORDS["and"]) + str(shown[shown.size() - 1])
		out.append({ "dir": "left", "text": str(LEFT_BEHIND_WORDS["left"]) % names })
	if was:
		out.append({ "dir": "was", "text": str(LEFT_BEHIND_WORDS["was"]).replace("{them}", them_word(echo_id, roster)) })
	return out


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


## The pull of one party Echo toward a distressed Echo (D-24, D-46). Pure: reads, never writes, draws nothing.
## `ctx` is { party: roster Echoes, bonds: save bonds, cfg_data: the balance `data` block }; `cfg` is the bond cfg.
## pull = w.bond x bond + w.lean x lean + w.emotion x emotion + w.judgment x judgment, each term 0..1:
##   bond      strength / 100 for a friend pair; 0 for a rival or neutral pair.
##   lean      (rescue_willingness + 1) / 2, the willingness clamped to -1..1; the StagePartyStance lean table, no second reader.
##   emotion   (band lean + 1) / 2, the band lean StagePartyStance reads.
##   judgment  Judgment read with no bonds at all, so the bond is counted once (D-24).
## `reluctant`: pair strength under `reluctant_strength_below` (D-45), or the rescuer's own fear at its refusal level.
## A rescuer who is not in `ctx.party` reads pull 0.0, band weak, reluctant.
## Returns { pull, band: "weak"|"medium"|"strong", reluctant, parts: { bond, lean, emotion, judgment }, strength, rescuer_id, rescued_id }.
static func pull_of(rescuer_id: String, rescued_id: String, ctx: Dictionary, cfg: Dictionary) -> Dictionary:
	var party_v: Variant = ctx.get("party", [])
	for echo_v in (party_v if party_v is Array else []):
		if echo_v is Dictionary and str((echo_v as Dictionary).get("id", "")) == rescuer_id:
			return _pull_from_echo(echo_v, rescued_id, ctx, cfg)
	return {
		"pull": 0.0, "band": "weak", "reluctant": true,
		"parts": { "bond": 0.0, "lean": 0.0, "emotion": 0.0, "judgment": 0.0 },
		"strength": 0, "rescuer_id": rescuer_id, "rescued_id": rescued_id,
	}


## The pull of each OTHER Echo in `party` toward `rescued_id`, in party order. Reads only the pairs that hold the rescued Echo.
static func pulls_for(rescued_id: String, party: Array, ctx: Dictionary, cfg: Dictionary) -> Array:
	var rows: Array = []
	for echo_v in party:
		if echo_v is Dictionary and str((echo_v as Dictionary).get("id", "")) != rescued_id:
			rows.append(_pull_from_echo(echo_v, rescued_id, ctx, cfg))
	return rows


## The weighted sum of four 0..1 terms { bond, lean, emotion, judgment }. The weights come from `cfg.pull.weights`.
static func pull_from_parts(parts: Dictionary, cfg: Dictionary) -> float:
	var weights: Dictionary = _pull_cfg(cfg)["weights"]
	var pull: float = 0.0
	for key: String in PULL_WEIGHTS.keys():
		pull += float(weights[key]) * clampf(float(parts.get(key, 0.0)), 0.0, 1.0)
	return pull


## The strength of a level that is nearest 0: the first one a bond reaches on its way there. Level 0 is 0.
static func tier_entry_strength(tier: int, cfg: Dictionary) -> int:
	if tier == 0:
		return 0
	return signi(tier) * int(_cuts(cfg)[clampi(absi(tier), 1, 5) - 1])


## The lowest friend strength whose bond term alone reaches the override band, so the friend is willing whatever
## the lean, emotion and Judgment terms read. Read by the debug command `bond set ... close`.
static func sure_override_strength(cfg: Dictionary) -> int:
	var edges: Dictionary = _pull_cfg(cfg)
	var weight: float = float((edges["weights"] as Dictionary)["bond"])
	if weight <= 0.0:
		return 100
	var needed: int = int(ceil(float(edges["weak"]) / weight * 100.0 - PULL_EDGE_EPSILON))
	return clampi(maxi(needed, int(_thresholds(cfg).get("friend_min", DEFAULT_FRIEND_MIN))), 0, 100)


## Band of a pull value. The weak edge is exclusive and the strong edge is inclusive.
static func pull_band(pull: float, cfg: Dictionary) -> String:
	var edges: Dictionary = _pull_cfg(cfg)
	if pull >= float(edges["strong"]) - PULL_EDGE_EPSILON:
		return "strong"
	if pull < float(edges["weak"]) - PULL_EDGE_EPSILON:
		return "weak"
	return "medium"


## The one Echo (id) a bond stop speaks for when several are distressed in one Advance (D-12).
## Order: the lower health share, then fear at the refusal level over low health alone, then the lowest id.
## "" when no id in `distressed_ids` is in `party`.
static func strongest_distress(distressed_ids: Array, party: Array, ctx: Dictionary, _cfg: Dictionary) -> String:
	var cfg_data_v: Variant = ctx.get("cfg_data", {})
	var cfg_data: Dictionary = cfg_data_v if cfg_data_v is Dictionary else {}
	var best_id: String = ""
	var best_share: float = 1.0
	var best_fear: bool = false
	for echo_v in party:
		if not (echo_v is Dictionary) or not (str((echo_v as Dictionary).get("id", "")) in distressed_ids):
			continue
		var read: Dictionary = distress_of(echo_v, {}, cfg_data)
		var id: String = str(read["echo_id"])
		var share: float = float(read["health_share"])
		var by_fear: bool = int(read["fear"]) >= int(read["threshold"])
		var better: bool = best_id.is_empty()
		if not better:
			if absf(share - best_share) > PULL_EDGE_EPSILON:
				better = share < best_share
			elif by_fear != best_fear:
				better = by_fear
			else:
				better = id < best_id
		if better:
			best_id = id
			best_share = share
			best_fear = by_fear
	return best_id


static func _pull_from_echo(echo: Dictionary, rescued_id: String, ctx: Dictionary, cfg: Dictionary) -> Dictionary:
	var cfg_data_v: Variant = ctx.get("cfg_data", {})
	var cfg_data: Dictionary = cfg_data_v if cfg_data_v is Dictionary else {}
	var bonds_v: Variant = ctx.get("bonds", [])
	var bonds: Array = bonds_v if bonds_v is Array else []
	var rescuer_id: String = str(echo.get("id", ""))
	var pull_cfg: Dictionary = _pull_cfg(cfg)
	var pair: Dictionary = view(bonds, cfg, rescuer_id, rescued_id)
	var strength: int = int(pair["strength"])
	var stance_v: Variant = (cfg_data.get("stages", {}) as Dictionary).get("party_stance", {}) if cfg_data.get("stages", {}) is Dictionary else {}
	var stance_cfg: Dictionary = stance_v if stance_v is Dictionary else {}
	var read: Dictionary = StagePartyStanceScript.read_echo(EchoActor.from_echo(echo), [], {}, cfg_data)
	var willingness: float = clampf(StagePartyStanceScript.echo_lean(read, "rescue_willingness", stance_cfg), -1.0, 1.0)
	var parts: Dictionary = {
		"bond": clampf(float(strength) / 100.0, 0.0, 1.0) if str(pair["type"]) == "friend" else 0.0,
		"lean": (willingness + 1.0) / 2.0,
		"emotion": (clampf(float(read.get("lean", 0.0)), -1.0, 1.0) + 1.0) / 2.0,
		"judgment": clampf(float(read.get("width", 0.0)), 0.0, 1.0),
	}
	var pull: float = pull_from_parts(parts, cfg)
	var fear_read: Dictionary = distress_of(echo, {}, cfg_data)
	var own_fear: bool = int(fear_read["fear"]) >= int(fear_read["threshold"])
	return {
		"pull": pull,
		"band": pull_band(pull, cfg),
		"reluctant": strength < int(pull_cfg["reluctant_below"]) or own_fear,
		"parts": parts,
		"strength": strength,
		"rescuer_id": rescuer_id,
		"rescued_id": rescued_id,
	}


## Distress on the path: fear at the refusal level (V2-BOND-004 D-01), or low health (V2-PROG-017 D-15).
## `echo` is a roster Echo, `path_losses` is HealthService.path_losses, `cfg_data` is the balance `data` block (not the bond cfg).
## `rolls` is { echo_id: 0..9999 }, the one health roll of this path; an Echo without one stops at her line only.
## Band and threshold come from the same calls as combat (`last_echo_standing` is false on the path). Pure: no pairs, RNG or writes.
## Returns { in_distress, cause: "fear"|"damage"|"both"|"", echo_id, fear, threshold, health_share }. "damage" is low health.
static func distress_of(echo: Dictionary, path_losses: Dictionary, cfg_data: Dictionary, rolls: Dictionary = {}) -> Dictionary:
	var expr_v: Variant = cfg_data.get("maturity_expression", {})
	var expr_cfg: Dictionary = expr_v if expr_v is Dictionary else {}
	var band: String = MaturityExpressionService.get_expression_band(int(echo.get("rank", 1)), expr_cfg.get("band_by_standing", {}))
	var calling: Dictionary = MaturityExpressionService.get_calling_behavior(echo, expr_cfg.get("calling_behavior", {}))
	var traits_v: Variant = echo.get("resilience_traits", [])
	var threshold: int = MaturityExpressionService.refusal_threshold(band, calling, traits_v if traits_v is Array else [], false, cfg_data)
	var emotion_v: Variant = echo.get("emotion", {})
	var fear: int = int((emotion_v as Dictionary).get("fear_current", 0)) if emotion_v is Dictionary else 0
	var echo_id: String = str(echo.get("id", ""))
	var max_hp: int = HealthService.max_of(echo)
	var by_fear: bool = fear >= threshold
	var by_health: bool = int(path_losses.get(echo_id, 0)) > 0 and _health_stops(echo, int(rolls.get(echo_id, HealthService.STOP_ROLL_SIZE)), cfg_data)
	return {
		"in_distress": by_fear or by_health,
		"cause": "both" if by_fear and by_health else ("fear" if by_fear else ("damage" if by_health else "")),
		"echo_id": echo_id,
		"fear": fear,
		"threshold": threshold,
		"health_share": float(HealthService.current_of(echo)) / float(max_hp) if max_hp > 0 else 1.0,
	}


## The health, in whole percent of max, at which this Echo always stops the party (D-15). A higher line stops sooner.
## base + identity (the confirmed calling, else the dominant vector) + temperament (archetype) + feeling (status), from
## `floor` to the low-health share. Fear and morale count once, through the status.
static func health_line(echo: Dictionary, cfg_data: Dictionary) -> int:
	var cfg: Dictionary = _health_stop_cfg(cfg_data)
	var by_calling: Dictionary = cfg.get("by_calling", {})
	var calling: String = str(echo.get("calling", ""))
	var identity: float = float(by_calling[calling]) if by_calling.has(calling) \
		else float((cfg.get("by_vector", {}) as Dictionary).get(str(echo.get("dominant_vector", "")), 0))
	var bias: String = PersonalityArchetype.combat_bias(str(echo.get("archetype_birth", "")))
	var temperament: float = float((cfg.get("by_temperament", {}) as Dictionary).get(bias, 0))
	var emotion_v: Variant = echo.get("emotion", {})
	var combat_v: Variant = cfg_data.get("combat", {})
	var movement: Dictionary = (combat_v as Dictionary).get("movement", {}) if combat_v is Dictionary else {}
	var lean: float = EmotionStatusLean.lean(EmotionStatusLean.status_of_emotion(emotion_v if emotion_v is Dictionary else {}),
		EmotionStatusLean.table_of(movement))
	var feeling: float = float(cfg.get("afraid_points", 0)) * EmotionStatusLean.afraid(lean) \
		- float(cfg.get("bold_points", 0)) * EmotionStatusLean.bold(lean)
	var line: int = roundi(float(cfg.get("base", 25)) + identity + temperament + feeling)
	return clampi(line, int(cfg.get("floor", 12)), _low_percent(cfg_data))


## At the line or below: true. At the low-health share or above: false. Between them the chance is
## ((low - health) / (low - line))^chance_exponent against `roll`. Whole numbers only, so the edges are exact.
static func _health_stops(echo: Dictionary, roll: int, cfg_data: Dictionary) -> bool:
	var max_hp: int = HealthService.max_of(echo)
	var health: int = HealthService.current_of(echo) * 100
	var low: int = _low_percent(cfg_data)
	if max_hp <= 0 or health >= low * max_hp:
		return false
	var line: int = health_line(echo, cfg_data)
	if health <= line * max_hp:
		return true
	var below: int = low * max_hp - health
	var span: int = (low - line) * max_hp
	var left: int = roll
	var right: int = HealthService.STOP_ROLL_SIZE
	for _i in clampi(int(_health_stop_cfg(cfg_data).get("chance_exponent", 2)), 1, 3):
		left *= span
		right *= below
	return left < right


## data.sanctum.health.low_share as a whole percent: the red bar and the top of the health stop are one number.
static func _low_percent(cfg_data: Dictionary) -> int:
	return roundi(HealthService.low_share((cfg_data.get("sanctum", {}) as Dictionary).get("health", {})) * 100.0)


static func _health_stop_cfg(cfg_data: Dictionary) -> Dictionary:
	var bi_v: Variant = (cfg_data.get("stages", {}) as Dictionary).get("bond_interrupt", {})
	var h_v: Variant = (bi_v as Dictionary).get("health", {}) if bi_v is Dictionary else {}
	return h_v if h_v is Dictionary else {}


## Ids of the distressed Echoes in `party` order. One call per Echo, O(party). A party of fewer than two Echoes returns []:
## nobody is there to answer.
static func distressed_ids(party: Array, path_losses: Dictionary, cfg_data: Dictionary, rolls: Dictionary = {}) -> Array:
	var ids: Array = []
	if party.size() < 2:
		return ids
	for echo_v in party:
		if echo_v is Dictionary and bool(distress_of(echo_v, path_losses, cfg_data, rolls)["in_distress"]):
			ids.append(str((echo_v as Dictionary).get("id", "")))
	return ids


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
##   party_met       { party_ids, echo_id }  echo_id empty: every pair in party_ids
##   combat_triggers  { actors, outcome, action_logs }  actors = encounter actors; only faction "echo" counts
##   combat_aftermath { actors, outcome, roster_ids }
##   rival_seeds      { actors, incidents }
##   distress_rescue  { record, party, cfg_data, seed_root, stage_id, gains, override? }  record = explore_map.pending_bond_interrupt;
##                    override = an override_pick result when an Echo acted against Keep going
##   distress_abandon { record, party }
##   soft_defeat      { party_ids }  every pair takes triggers.stage_defeat_shared (D-35)
static func resolve(situation: String, inputs: Dictionary, bonds: Array, cfg: Dictionary) -> Dictionary:
	match situation:
		"distress_rescue":
			return _resolve_distress_rescue(inputs, bonds, cfg)
		"distress_abandon":
			return _resolve_distress_abandon(inputs, bonds, cfg)
		"soft_defeat":
			return _resolve_soft_defeat(inputs, cfg)
		"combat_triggers":
			return _resolve_combat_triggers(inputs, bonds, cfg)
		"combat_aftermath":
			return _resolve_combat_aftermath(inputs, bonds, cfg)
		"rival_seeds":
			return _resolve_rival_seeds(inputs, bonds, cfg)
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


## Record only. info.met_pairs: canonical pairs in party order. With echo_id, only its pairs.
static func _resolve_party_met(inputs: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("sanctum.party_met")
	var echo_id := str(inputs.get("echo_id", ""))
	var ids_v: Variant = inputs.get("party_ids", [])
	var ids: Array = ids_v if ids_v is Array else []
	var pairs: Array = []
	for i in range(ids.size()):
		var a := str(ids[i])
		if not echo_id.is_empty():
			if a != echo_id:
				pairs.append(canonical_pair(echo_id, a))
			continue
		for j in range(i + 1, ids.size()):
			var b := str(ids[j])
			if a != b:
				pairs.append(canonical_pair(a, b))
	(out["info"] as Dictionary)["met_pairs"] = pairs
	return out


## Echo-faction actors in encounter order, and their ids split by `is_dead`.
static func _combat_echoes(inputs: Dictionary) -> Dictionary:
	var actors_v: Variant = inputs.get("actors", [])
	var actors: Array = actors_v if actors_v is Array else []
	var echoes: Array = []
	var ko_ids: Array = []
	var alive_ids: Array = []
	for a_v in actors:
		if not (a_v is Dictionary):
			continue
		var a: Dictionary = a_v
		if str(a.get("faction", "")) != "echo":
			continue
		echoes.append(a)
		if a.get("is_dead", false):
			ko_ids.append(str(a.get("id", "")))
		else:
			alive_ids.append(str(a.get("id", "")))
	return { "echoes": echoes, "ko_ids": ko_ids, "alive_ids": alive_ids }


static func _guard_count(logs: Dictionary, id: String) -> int:
	return int(logs.get(id, {}).get("guard_count", 0))


## The friend pairs among `echoes` (by actor order) that have an edge, as "a|b" canonical keys.
static func _friend_pair_keys(bonds: Array, thresholds: Dictionary, echoes: Array) -> Dictionary:
	var keys: Dictionary = {}
	for i in range(echoes.size()):
		for j in range(i + 1, echoes.size()):
			var a_id := str((echoes[i] as Dictionary).get("id", ""))
			var b_id := str((echoes[j] as Dictionary).get("id", ""))
			var edge: Dictionary = get_edge(bonds, a_id, b_id)
			if not edge.is_empty() and get_bond_type(int(edge.get("strength", 0)), thresholds) == "friend":
				keys["|".join(canonical_pair(a_id, b_id))] = true
	return keys


## In-pass order: protect and sacrifice read the type AFTER the earlier changes of the same pair,
## so each change also moves a working copy. KNOWN DEFECT: bond_char pins it.
## info.new_friend_pairs lists [a_id, b_id] in actor order for pairs that became friends.
static func _resolve_combat_triggers(inputs: Dictionary, bonds: Array, cfg: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("combat.triggers")
	var trig_v: Variant = cfg.get("triggers", {})
	var trig: Dictionary = trig_v if trig_v is Dictionary else {}
	var rivals_v: Variant = cfg.get("rival_archetypes", [])
	var rival_pairs: Array = rivals_v if rivals_v is Array else []
	var thresholds: Dictionary = _thresholds(cfg)
	var logs_v: Variant = inputs.get("action_logs", {})
	var logs: Dictionary = logs_v if logs_v is Dictionary else {}
	var split: Dictionary = _combat_echoes(inputs)
	var echoes: Array = split["echoes"]
	var ko_ids: Array = split["ko_ids"]
	var is_victory: bool = str(inputs.get("outcome", "")) == "win"
	var near_wipe: bool = is_victory and not ko_ids.is_empty()
	var work: Array = bonds.duplicate(true)
	var budget: Dictionary = {}
	var pre_friends: Dictionary = _friend_pair_keys(work, thresholds, echoes)

	for i in range(echoes.size()):
		for j in range(i + 1, echoes.size()):
			var a: Dictionary = echoes[i]
			var b: Dictionary = echoes[j]
			var a_id := str(a.get("id", ""))
			var b_id := str(b.get("id", ""))
			var is_incompat := is_rival_archetype_pair(str(a.get("archetype_birth", "")), str(b.get("archetype_birth", "")), rival_pairs)
			var a_ko := a_id in ko_ids
			var b_ko := b_id in ko_ids
			var a_guards := _guard_count(logs, a_id)
			var b_guards := _guard_count(logs, b_id)

			_trigger(out, work, budget, cfg, a_id, b_id, int(trig.get("shared_combat_proximity", 1)), "shared_combat_proximity")
			if is_victory:
				_trigger(out, work, budget, cfg, a_id, b_id, int(trig.get("shared_stage_win", 3)), "shared_stage_win")
			else:
				_trigger(out, work, budget, cfg, a_id, b_id, int(trig.get("stage_defeat_shared", -3)), "stage_defeat_shared")
			if is_incompat:
				_trigger(out, work, budget, cfg, a_id, b_id, int(trig.get("archetype_incompatible_shared_stage", -5)), "archetype_incompatible_shared_stage")
			if is_incompat and (a_ko or b_ko) and a_guards == 0 and b_guards == 0:
				_trigger(out, work, budget, cfg, a_id, b_id, int(trig.get("ko_incompatible_no_protect", -10)), "ko_incompatible_no_protect")
			if (a_guards > 0 or b_guards > 0) and type_of(work, cfg, a_id, b_id) == "friend":
				_trigger(out, work, budget, cfg, a_id, b_id, int(trig.get("protect_action_for_ally", 8)), "protect_action_for_ally")
			if (a_ko or b_ko) and not (a_ko and b_ko):
				var edge_sac: Dictionary = get_edge(work, a_id, b_id)
				if not edge_sac.is_empty() and get_bond_type(int(edge_sac.get("strength", 0)), thresholds) != "neutral":
					_trigger(out, work, budget, cfg, a_id, b_id, int(trig.get("witnessed_ally_sacrifice", 12)), "witnessed_ally_sacrifice")
			if near_wipe and not a_ko and not b_ko:
				_trigger(out, work, budget, cfg, a_id, b_id, int(trig.get("near_wipe_survival_together", 10)), "near_wipe_survival_together")

	var new_friend_pairs: Array = []
	var post_friends: Dictionary = _friend_pair_keys(work, thresholds, echoes)
	for i in range(echoes.size()):
		for j in range(i + 1, echoes.size()):
			var a_id := str((echoes[i] as Dictionary).get("id", ""))
			var b_id := str((echoes[j] as Dictionary).get("id", ""))
			var key := "|".join(canonical_pair(a_id, b_id))
			if post_friends.has(key) and not pre_friends.has(key):
				new_friend_pairs.append([a_id, b_id])

	var info: Dictionary = out["info"]
	info["echo_count"] = echoes.size()
	info["ko_count"] = ko_ids.size()
	info["near_wipe"] = near_wipe
	info["new_friend_pairs"] = new_friend_pairs
	return out


## `work` takes the same limits as the final apply, so the type reads in the pass see the applied strength.
static func _trigger(out: Dictionary, work: Array, budget: Dictionary, cfg: Dictionary, a: String, b: String, delta: int, reason: String) -> void:
	if delta == 0:
		return
	var change: Dictionary = _pair_change(a, b, delta, reason, "combat.triggers")
	(out["pair_changes"] as Array).append(change)
	apply_pair_changes(work, [change], cfg, null, 0, budget)


## Surviving roster Echoes only, in roster_ids order. Grief: a non-neutral partner (rival too) was KO'd.
## Shared survival: near-wipe victory, no grief, and a friend partner survived. info.no_cfg when the
## recovery table is empty.
static func _resolve_combat_aftermath(inputs: Dictionary, bonds: Array, cfg: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("combat.aftermath")
	var rec_v: Variant = cfg.get("recovery", {})
	var rec: Dictionary = rec_v if rec_v is Dictionary else {}
	if rec.is_empty():
		(out["info"] as Dictionary)["no_cfg"] = true
		return out
	var thresholds: Dictionary = _thresholds(cfg)
	var split: Dictionary = _combat_echoes(inputs)
	var ko_ids: Array = split["ko_ids"]
	var alive_ids: Array = split["alive_ids"]
	var near_wipe: bool = str(inputs.get("outcome", "")) == "win" and not ko_ids.is_empty()
	var roster_v: Variant = inputs.get("roster_ids", [])
	var roster_ids: Array = roster_v if roster_v is Array else []
	var grief_ids: Array = []
	var shared_ids: Array = []

	for id_v in roster_ids:
		var echo_id := str(id_v)
		if not (echo_id in alive_ids):
			continue
		var bonded_ko := false
		for ko_id in ko_ids:
			var edge: Dictionary = get_edge(bonds, echo_id, ko_id)
			if not edge.is_empty() and get_bond_type(int(edge.get("strength", 0)), thresholds) != "neutral":
				bonded_ko = true
				break
		if bonded_ko:
			(out["recovery_modifiers"] as Array).append({ "echo_id": echo_id, "reason": "grief",
				"morale_mul": float(rec.get("grief_morale_mul", 0.5)), "fear_mul": float(rec.get("grief_fear_mul", 1.5)),
				"ticks": int(rec.get("grief_ticks", 3)) })
			grief_ids.append(echo_id)
		elif near_wipe:
			var friend_survived := false
			for surv_id in alive_ids:
				if surv_id == echo_id:
					continue
				var edge: Dictionary = get_edge(bonds, echo_id, surv_id)
				if not edge.is_empty() and get_bond_type(int(edge.get("strength", 0)), thresholds) == "friend":
					friend_survived = true
					break
			if friend_survived:
				(out["recovery_modifiers"] as Array).append({ "echo_id": echo_id, "reason": "shared_survival",
					"morale_mul": float(rec.get("shared_survival_morale_mul", 1.5)), "fear_mul": float(rec.get("shared_survival_fear_mul", 0.7)),
					"ticks": int(rec.get("shared_survival_ticks", 2)) })
				shared_ids.append(echo_id)

	(out["info"] as Dictionary)["grief_ids"] = grief_ids
	(out["info"] as Dictionary)["shared_survival_ids"] = shared_ids
	return out


## Rival-type pairs among the echo actors, canonical, that `incidents` does not hold yet. A pair seen
## twice in one pass is seeded once.
static func _resolve_rival_seeds(inputs: Dictionary, bonds: Array, cfg: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("combat.rival_seeds")
	var thresholds: Dictionary = _thresholds(cfg)
	var echoes: Array = _combat_echoes(inputs)["echoes"]
	var inc_v: Variant = inputs.get("incidents", [])
	var known: Array = (inc_v as Array).duplicate() if inc_v is Array else []
	var seeds: Array = out["incident_seeds"]
	for i in range(echoes.size()):
		for j in range(i + 1, echoes.size()):
			var a_id := str((echoes[i] as Dictionary).get("id", ""))
			var b_id := str((echoes[j] as Dictionary).get("id", ""))
			var edge: Dictionary = get_edge(bonds, a_id, b_id)
			if edge.is_empty() or get_bond_type(int(edge.get("strength", 0)), thresholds) != "rival":
				continue
			var pair := canonical_pair(a_id, b_id)
			var seeded := false
			for inc_entry in known:
				if inc_entry is Array and (inc_entry as Array).size() >= 2 \
						and str(inc_entry[0]) == pair[0] and str(inc_entry[1]) == pair[1]:
					seeded = true
					break
			if not seeded:
				known.append(pair)
				seeds.append(pair)
	return out


## The Keeper chose Go back (D-04, D-21, D-34, D-45). Each candidate of the stop record still in `party` is a rescuer:
##   willing (record flag not reluctant): friend +friend_gain, else +neutral_gain (a rival 0), cut to what is left of
##     gain_limit_per_pair_per_path in `gains` ({ "a|b": gain so far on this path }).
##   forced (reluctant): bond_drop toward the rescued Echo, morale_drop, and with chance p a split_drop toward
##     each willing rescuer. The draw reads only this rescuer's own seed path.
##   on an override (inputs.override, D-78) a reluctant candidate is "obeyed": the Keeper forced nobody, so no drop or split.
## The rescued Echo gets rescued_morale / rescued_fear; each friend of the rescued Echo gets the witness pair.
## Types and strengths are read before any change. info.gains_after is the new `gains` map.
static func _resolve_distress_rescue(inputs: Dictionary, bonds: Array, cfg: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("bond.rescue")
	var rec: Dictionary = inputs.get("record", {}) if inputs.get("record", {}) is Dictionary else {}
	var rescued_id := str(rec.get("echo_id", ""))
	var rescue: Dictionary = situation_numbers(cfg, "rescue")
	var forced: Dictionary = situation_numbers(cfg, "forced_rescue")
	var party: Array = inputs.get("party", []) if inputs.get("party", []) is Array else []
	var ctx := { "party": party, "bonds": bonds, "cfg_data": inputs.get("cfg_data", {}) }
	var gains: Dictionary = (inputs.get("gains", {}) as Dictionary).duplicate() if inputs.get("gains", {}) is Dictionary else {}
	var thresholds: Dictionary = _thresholds(cfg)
	var ov: Dictionary = inputs.get("override", {}) if inputs.get("override", {}) is Dictionary else {}
	var rows: Array = []
	var wanting: Array = []
	for c_v in [] if bool(rec.get("no_helper", false)) else _candidates_in_party(rec, party):
		var c: Dictionary = c_v
		var id := str(c["echo_id"])
		var pull: Dictionary = pull_of(id, rescued_id, ctx, cfg)
		var strength := int(pull["strength"])
		var row := { "echo_id": id, "type": get_bond_type(strength, thresholds), "strength": strength,
			"reluctant": bool(c.get("reluctant", false)), "result": "willing", "gain": 0, "gain_limited": false, "p": 0.0, "split": false }
		if row["reluctant"] and not ov.is_empty():
			row["result"] = "obeyed"
		elif row["reluctant"]:
			row["result"] = "forced"
			row["gain"] = int(forced["bond_drop"])
			row["p"] = split_chance(strength, float((pull["parts"] as Dictionary)["emotion"]))
			(out["pair_changes"] as Array).append(_pair_change(id, rescued_id, int(forced["bond_drop"]), "rescue_forced", "bond.rescue_forced"))
			(out["emotion_deltas"] as Array).append({ "echo_id": id, "morale": int(forced["morale_drop"]), "fear": 0, "reason": "bond.rescue_forced", "step": 0 })
		else:
			var base: int = int(rescue["friend_gain"]) if row["type"] == "friend" else (int(rescue["neutral_gain"]) if row["type"] == "neutral" else 0)
			var key := "|".join(canonical_pair(id, rescued_id))
			var used := int(gains.get(key, 0))
			var gain := clampi(base, 0, maxi(0, int(rescue["gain_limit_per_pair_per_path"]) - used))
			row["gain"] = gain
			row["gain_limited"] = gain < base
			if gain > 0:
				gains[key] = used + gain
				(out["pair_changes"] as Array).append(_pair_change(id, rescued_id, gain, "rescue", "bond.rescue"))
			wanting.append(id)
		rows.append(row)
	# Draws come after the loop: a split reaches every willing rescuer, also one later in party order.
	var split_pairs: Array = []
	for row_v in rows:
		var row: Dictionary = row_v
		if row["result"] != "forced":
			continue
		var path := split_seed_path(str(inputs.get("stage_id", "")), int(rec.get("turn", 0)), str(row["echo_id"]), rescued_id)
		row["split"] = split_roll(float(row["p"]), int(inputs.get("seed_root", 0)), path)
		if row["split"]:
			for w in wanting:
				(out["pair_changes"] as Array).append(_pair_change(str(row["echo_id"]), str(w), int(forced["split_drop"]), "rescue_split", "bond.rescue_forced"))
				split_pairs.append([str(row["echo_id"]), str(w)])
	(out["emotion_deltas"] as Array).append({ "echo_id": rescued_id, "morale": int(rescue["rescued_morale"]),
		"fear": int(rescue["rescued_fear"]), "reason": "bond.rescue.rescued", "step": 0 })
	var witnesses: Array = []
	for row_v in rows:
		if (row_v as Dictionary)["type"] == "friend":
			witnesses.append(str((row_v as Dictionary)["echo_id"]))
			(out["emotion_deltas"] as Array).append({ "echo_id": str((row_v as Dictionary)["echo_id"]), "morale": int(rescue["witness_friend_morale"]),
				"fear": int(rescue["witness_friend_fear"]), "reason": "bond.rescue.witness", "step": 0 })
	var info: Dictionary = out["info"]
	info["situation"] = "distress_rescue"
	info["rescued_id"] = rescued_id
	info["rescuers"] = rows
	info["split_pairs"] = split_pairs
	info["witness_friend_ids"] = witnesses
	info["gains_after"] = gains
	# The rescue relief recovery modifier is not built (D-69: fear_mul is recovery speed), flag or not.
	info["relief_enabled"] = bool(_situation_block(cfg, "relief").get("enabled", false))
	if not ov.is_empty():
		info["override"] = ov.duplicate()
		if bool(ov.get("break_away", false)):
			(out["marks_add"] as Array).append({ "a": str(ov["echo_id"]), "b": rescued_id, "mark": break_away_mark(str(ov["echo_id"])) })
		_add_override_price(out, rec, party, bonds, cfg, ov)
	return out


## The override price (D-79), after the rescue changes so it shares their budget. B: the overrider's fear rises.
## A: each obeying Echo drops its bond toward the overrider. Obeying = a record candidate in `party`, not the
## overrider, with record band weak. A candidate with no pair record toward the overrider has no bond to drop.
static func _add_override_price(out: Dictionary, rec: Dictionary, party: Array, bonds: Array, cfg: Dictionary, ov: Dictionary) -> void:
	var price: Dictionary = situation_numbers(cfg, "override")
	var size := "strong" if str(ov.get("band", "")) == "strong" else "medium"
	var o_id := str(ov.get("echo_id", ""))
	var fear := int(price["fear_" + size])
	var drop := int(price["obeyer_drop_" + size])
	(out["emotion_deltas"] as Array).append({ "echo_id": o_id, "morale": 0, "fear": fear, "reason": "bond.override", "step": 0 })
	var obeyers: Array = []
	for c_v in _candidates_in_party(rec, party):
		var g_id := str((c_v as Dictionary).get("echo_id", ""))
		if g_id == o_id or str((c_v as Dictionary).get("band", "")) != "weak" or get_edge(bonds, g_id, o_id).is_empty():
			continue
		(out["pair_changes"] as Array).append(_pair_change(g_id, o_id, drop, "override", "bond.override"))
		obeyers.append({ "echo_id": g_id, "delta": drop })
	var info_ov: Dictionary = (out["info"] as Dictionary)["override"]
	info_ov["fear_delta"] = fear
	info_ov["obeyers"] = obeyers


## The Keeper chose Keep going (D-26, D-31). For each candidate still in `party`: the pair with the abandoned Echo moves by
## the abandon value for its type (read before any change), gets the directed left-behind mark, and the candidate takes the
## friend or other witness pair. The abandoned Echo takes abandoned_morale / abandoned_fear.
static func _resolve_distress_abandon(inputs: Dictionary, bonds: Array, cfg: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("bond.abandon")
	var rec: Dictionary = inputs.get("record", {}) if inputs.get("record", {}) is Dictionary else {}
	var abandoned_id := str(rec.get("echo_id", ""))
	var ab: Dictionary = situation_numbers(cfg, "abandon")
	var party: Array = inputs.get("party", []) if inputs.get("party", []) is Array else []
	var rows: Array = []
	var marked: Array = []
	for c_v in _candidates_in_party(rec, party):
		var id := str((c_v as Dictionary)["echo_id"])
		var pair: Dictionary = view(bonds, cfg, id, abandoned_id)
		var type := str(pair["type"])
		var delta := int(ab[type])
		if delta != 0:
			(out["pair_changes"] as Array).append(_pair_change(id, abandoned_id, delta, "abandon_" + type, "bond.abandon"))
		(out["marks_add"] as Array).append({ "a": id, "b": abandoned_id, "mark": left_behind_mark(abandoned_id) })
		marked.append(canonical_pair(id, abandoned_id))
		var side := "friend" if type == "friend" else "other"
		(out["emotion_deltas"] as Array).append({ "echo_id": id, "morale": int(ab["witness_%s_morale" % side]),
			"fear": int(ab["witness_%s_fear" % side]), "reason": "bond.abandon.witness", "step": 0 })
		rows.append({ "echo_id": id, "type": type, "strength": int(pair["strength"]), "delta": delta })
	(out["emotion_deltas"] as Array).append({ "echo_id": abandoned_id, "morale": int(ab["abandoned_morale"]),
		"fear": int(ab["abandoned_fear"]), "reason": "bond.abandon.abandoned", "step": 0 })
	var info: Dictionary = out["info"]
	info["situation"] = "distress_abandon"
	info["abandoned_id"] = abandoned_id
	info["others"] = rows
	info["marks_added"] = marked
	return out


## Every party Echo was benched and the party left (D-27, D-35): the shared-defeat trigger on every pair of `party_ids`.
static func _resolve_soft_defeat(inputs: Dictionary, cfg: Dictionary) -> Dictionary:
	var out: Dictionary = new_outcome("bond.soft_defeat")
	var trig: Dictionary = cfg.get("triggers", {}) if cfg.get("triggers", {}) is Dictionary else {}
	var delta := int(trig.get("stage_defeat_shared", -3))
	var ids: Array = inputs.get("party_ids", []) if inputs.get("party_ids", []) is Array else []
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			if delta != 0:
				(out["pair_changes"] as Array).append(_pair_change(str(ids[i]), str(ids[j]), delta, "stage_defeat_shared", "bond.soft_defeat"))
	(out["info"] as Dictionary)["situation"] = "soft_defeat"
	(out["info"] as Dictionary)["pair_count"] = (out["pair_changes"] as Array).size()
	return out


## The Echo that acts against Keep going (D-09, D-46), or {}. Threshold only, no draw.
## Nobody does when the record has `no_helper`. Qualifies: a stop record candidate in `party`, not reluctant, band medium or strong
## (stop-time values), with fewer than `pull.override_max` overrides in `used` ({ echo_id: count on this path }).
## Order: strong before medium, then the higher pair strength now, then the lower id.
## Returns { echo_id, band, break_away } where break_away is true for the strong band.
static func override_pick(rec: Dictionary, party: Array, bonds: Array, cfg: Dictionary, used: Dictionary) -> Dictionary:
	var max_n: int = int(_pull_cfg(cfg)["override_max"])
	var rescued_id := str(rec.get("echo_id", ""))
	var best: Dictionary = {}
	var best_key: Array = []
	for c_v in _candidates_in_party(rec, party):
		var c: Dictionary = c_v
		var id := str(c.get("echo_id", ""))
		var band := str(c.get("band", ""))
		if bool(rec.get("no_helper", false)) or bool(c.get("reluctant", true)) or not OVERRIDE_BAND_RANK.has(band) or int(used.get(id, 0)) >= max_n:
			continue
		var key: Array = [int(OVERRIDE_BAND_RANK[band]), int(view(bonds, cfg, id, rescued_id)["strength"])]
		if best.is_empty() or key[0] > best_key[0] or (key[0] == best_key[0] and (key[1] > best_key[1] or (key[1] == best_key[1] and id < str(best["echo_id"])))):
			best = { "echo_id": id, "band": band, "break_away": band == "strong" }
			best_key = key
	return best


static func break_away_mark(echo_id: String) -> String:
	return MARK_BREAK_AWAY_PREFIX + echo_id


static func left_behind_mark(echo_id: String) -> String:
	return MARK_LEFT_BEHIND_PREFIX + echo_id


## Stop record candidates whose Echo is in `party`, in record order.
static func _candidates_in_party(rec: Dictionary, party: Array) -> Array:
	var ids: Dictionary = {}
	for e_v in party:
		if e_v is Dictionary:
			ids[str((e_v as Dictionary).get("id", ""))] = true
	var out: Array = []
	for c_v in (rec.get("candidates", []) if rec.get("candidates", []) is Array else []):
		if c_v is Dictionary and ids.has(str((c_v as Dictionary).get("echo_id", ""))):
			out.append(c_v)
	return out


## The chance that a forced rescue splits the party (p1 group 5). `emotion_term` is the pull's emotion term, 0..1.
static func split_chance(strength: int, emotion_term: float) -> float:
	var a_bond: float = (SPLIT_STRENGTH_ZERO - float(strength)) / SPLIT_STRENGTH_SPAN
	var a: float = SPLIT_BOND_WEIGHT * a_bond + (1.0 - SPLIT_BOND_WEIGHT) * (1.0 - clampf(emotion_term, 0.0, 1.0))
	return clampf((a - SPLIT_P_OFFSET) / SPLIT_P_SPAN, 0.0, 1.0)


## One stream per forced rescuer per stop. Read by no other system.
static func split_seed_path(stage_id: String, turn: int, rescuer_id: String, rescued_id: String) -> String:
	return "bond.rescue_split.%s.%d.%s.%s" % [stage_id, turn, rescuer_id, rescued_id]


## p 0 never splits and p 1 always splits, with no draw. Otherwise one randf() on the path's own stream.
static func split_roll(p: float, seed_root: int, path: String) -> bool:
	if p <= 0.0:
		return false
	if p >= 1.0:
		return true
	return CampaignSeed.get_rng_from(seed_root, path).randf() < p


# ---------------------------------------------------------------------------
# Apply face: the only bond writer.
# ---------------------------------------------------------------------------

## Applies each change in order to the canonical pair: creates a missing record, clamps -100..100,
## skips a zero delta and a change the clamp absorbs, logs "sanctum.bond_updated". Returns `bonds`.
## A change with `once: true` and a non-empty `event_key` writes nothing when the pair already holds
## that key. The other keys are situation labels that repeat on purpose (two contact turns).
##
## Limits (D-25, D-44), from cfg.limits. A missing key turns that limit off.
## A change is AUTOMATIC when its `event_key` is non-empty and not in `exempt_events`.
## An empty key is a raw write (test setup, tools) and is never limited.
##   per_dispatch_cap C: `budget` holds the requested sum R per pair. A change may move the pair by
##     clamp(R + delta, -C, C) - clamp(R, -C, C), so the applied net is the requested net clamped to
##     [-C, C], in any order. Example: +30 then -10 applies +25 then -5 (net +20).
##   automatic_floor F: a negative automatic change stops at F. A pair at or below F does not
##     go lower and is not raised.
## A limited change appends an event with the applied `delta` and `clamped: {reason, requested,
## applied}` (reason "floor" when the floor binds, else "cap"), also when it applies 0, and logs
## "sanctum.bond_limited". One dispatch shares one `budget`; null gives a fresh budget for this call.
static func apply_pair_changes(bonds: Array, pair_changes: Array, cfg: Dictionary, logger: StructuredLogger = null, t: int = 0, budget: Variant = null) -> Array:
	var thresholds: Dictionary = _thresholds(cfg)
	var events_cap: int = _ring_size(cfg, "events_ring_size")
	var keys_cap: int = _ring_size(cfg, "event_keys_ring_size")
	var limits_v: Variant = cfg.get("limits", {})
	var limits: Dictionary = limits_v if limits_v is Dictionary else {}
	var has_floor: bool = limits.has("automatic_floor")
	var floor_v: int = int(limits.get("automatic_floor", -100))
	var cap: int = int(limits.get("per_dispatch_cap", 0))
	var exempt_v: Variant = limits.get("exempt_events", [])
	var exempt: Array = exempt_v if exempt_v is Array else []
	var sums: Dictionary = budget if budget is Dictionary else {}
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

		var clamped: Dictionary = {}
		if not event_key.is_empty() and not (event_key in exempt) and (has_floor or cap > 0):
			var applied: int = delta
			var clamp_reason: String = ""
			if cap > 0:
				var sum_key: String = canon_a + "|" + canon_b
				var r_before: int = int(sums.get(sum_key, 0))
				sums[sum_key] = r_before + delta
				applied = clampi(r_before + delta, -cap, cap) - clampi(r_before, -cap, cap)
				if applied != delta:
					clamp_reason = "cap"
			if has_floor and applied < 0 and strength_before + applied < floor_v:
				applied = mini(0, floor_v - strength_before)
				clamp_reason = "floor"
			if not clamp_reason.is_empty():
				clamped = { "reason": clamp_reason, "requested": delta, "applied": applied }
				delta = applied

		var strength_after: int = clampi(strength_before + delta, -100, 100)
		if strength_after == strength_before and clamped.is_empty():
			continue

		if edge.is_empty():
			edge = new_pair_record(canon_a, canon_b)
			bonds.append(edge)
		edge["strength"] = strength_after
		if strength_after != strength_before:
			edge["last_changed_t"] = t
		var events: Array = edge.get("events", [])
		var event: Dictionary = { "t": t, "delta": delta, "reason": str(change.get("reason", "")), "event_key": event_key }
		if not clamped.is_empty():
			event["clamped"] = clamped
		events.append(event)
		edge["events"] = _trim_ring(events, events_cap)
		if once:
			var keys: Array = edge.get("event_keys", [])
			keys.append(event_key)
			edge["event_keys"] = _trim_ring(keys, keys_cap)

		if logger != null and not clamped.is_empty():
			logger.info(t, "sanctum.bond_limited", "Bond change limited", {
				"actor_a": canon_a,
				"actor_b": canon_b,
				"event_key": event_key,
				"reason": clamped["reason"],
				"requested": clamped["requested"],
				"applied": clamped["applied"],
				"strength_before": strength_before,
			})
		if logger != null and strength_after != strength_before:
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


## Adds each { a, b, mark } once to its canonical pair; a missing pair gets a strength-0 record. Nothing here
## removes a mark: a mark stays until a repair clears it (D-31). A new mark gets its number `mark_seq[mark]` once:
## one more than the highest number in `bonds`, the same for every mark of one call. It is saved, so it keeps its order
## across a restart (the sim tick starts at 0 on every boot). It only orders names, most recent first. Returns `bonds`.
static func apply_marks(bonds: Array, marks_add: Array) -> Array:
	var seq := _last_mark_seq(bonds) + 1
	for m_v in marks_add:
		if not (m_v is Dictionary):
			continue
		var m: Dictionary = m_v
		var pair := canonical_pair(str(m.get("a", "")), str(m.get("b", "")))
		var edge: Dictionary = get_edge(bonds, pair[0], pair[1])
		if edge.is_empty():
			edge = new_pair_record(pair[0], pair[1])
			bonds.append(edge)
		var marks: Array = edge.get("marks", []) if edge.get("marks", []) is Array else []
		var mark := str(m.get("mark", ""))
		if not (mark in marks):
			marks.append(mark)
			var seqs_v: Variant = edge.get("mark_seq", {})
			var seqs: Dictionary = seqs_v if seqs_v is Dictionary else {}
			seqs[mark] = seq
			edge["mark_seq"] = seqs
		edge["marks"] = marks
	return bonds


static func _last_mark_seq(bonds: Array) -> int:
	var last := 0
	for edge_v in bonds:
		var seqs_v: Variant = (edge_v as Dictionary).get("mark_seq", {}) if edge_v is Dictionary else {}
		for n in (seqs_v as Dictionary).values() if seqs_v is Dictionary else []:
			last = maxi(last, int(n))
	return last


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
		if not has_met(edge):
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
	return _partners_where(bonds, actor_id, false)


## Partners the party screen shows: met, changed by an event in VISIBLE_EVENT_KEYS, or carrying a left-behind mark. In bonds order.
static func shown_partners(bonds: Array, actor_id: String) -> Array:
	return _partners_where(bonds, actor_id, true)


static func _partners_where(bonds: Array, actor_id: String, or_visible_event: bool) -> Array:
	var result: Array = []
	for edge_v in get_bonds_for_actor(bonds, actor_id):
		var edge: Dictionary = edge_v
		if not has_met(edge) and not (or_visible_event and (_has_visible_event(edge) or _has_left_behind(edge))):
			continue
		result.append(str(edge.get("actor_b", "")) if str(edge.get("actor_a", "")) == actor_id else str(edge.get("actor_a", "")))
	return result


static func _has_visible_event(edge: Dictionary) -> bool:
	var events_v: Variant = edge.get("events", [])
	for ev_v in (events_v if events_v is Array else []):
		if ev_v is Dictionary and str((ev_v as Dictionary).get("event_key", "")) in VISIBLE_EVENT_KEYS:
			return true
	return false


static func has_met(edge: Dictionary) -> bool:
	return not met_source(edge).is_empty()


## "" when the pair has not met. A `met` with no source reads as MET_SOURCE_LEGACY; saves are not rewritten.
static func met_source(edge: Dictionary) -> String:
	var met_v: Variant = edge.get("met", {})
	if met_v is Dictionary:
		if (met_v as Dictionary).is_empty():
			return ""
		var src := str((met_v as Dictionary).get("source", ""))
		return src if not src.is_empty() else MET_SOURCE_LEGACY
	return MET_SOURCE_LEGACY if met_v else ""


## A record that exists only because the pair met: strength 0, no change yet. Writers that hit
## "every edge" skip it, so a meeting alone never makes a pair a target.
static func is_met_only(edge: Dictionary) -> bool:
	return int(edge.get("strength", 0)) == 0 and (edge.get("events", []) as Array).is_empty() \
		and has_met(edge)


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


## One block of data.sanctum.bond_situations ("rescue", "forced_rescue", "abandon", "override") as ints: a missing key reads its
## default, a key with a p1 range is clamped to it.
static func situation_numbers(cfg: Dictionary, block: String) -> Dictionary:
	var raw: Dictionary = _situation_block(cfg, block)
	var spec: Dictionary = SITUATION_DEFAULTS.get(block, {})
	var out: Dictionary = {}
	for key: String in spec:
		var row: Array = spec[key]
		var v := int(raw.get(key, row[0]))
		out[key] = clampi(v, int(row[1]), int(row[2])) if row.size() == 3 else v
	return out


static func _situation_block(cfg: Dictionary, block: String) -> Dictionary:
	var s_v: Variant = cfg.get("situations", {})
	var b_v: Variant = (s_v as Dictionary).get(block, {}) if s_v is Dictionary else {}
	return b_v if b_v is Dictionary else {}


## data.sanctum.bond_pull with floors and caps. A missing key reads today's default. Weights are used as given
## (clamped 0..1 each); the shipped file sums them to 1.0 and a test holds that.
## Returns { weights: {bond, lean, emotion, judgment}, weak, strong, override_max, reluctant_below }.
static func _pull_cfg(cfg: Dictionary) -> Dictionary:
	var v: Variant = cfg.get("pull", {})
	var raw: Dictionary = v if v is Dictionary else {}
	var w_v: Variant = raw.get("weights", {})
	var w_raw: Dictionary = w_v if w_v is Dictionary else {}
	var weights: Dictionary = {}
	for key: String in PULL_WEIGHTS.keys():
		weights[key] = clampf(float(w_raw.get(key, PULL_WEIGHTS[key])), 0.0, 1.0)
	var weak: float = clampf(float(raw.get("band_weak_below", PULL_WEAK_BELOW)), float(PULL_WEAK_RANGE[0]), float(PULL_WEAK_RANGE[1]))
	var strong: float = clampf(float(raw.get("band_strong_from", PULL_STRONG_FROM)), float(PULL_STRONG_RANGE[0]), float(PULL_STRONG_RANGE[1]))
	return {
		"weights": weights,
		"weak": weak,
		"strong": maxf(strong, weak + PULL_BAND_GAP),
		"override_max": clampi(int(raw.get("override_max_per_echo", PULL_OVERRIDE_MAX)), 0, 3),
		"reluctant_below": clampi(int(raw.get("reluctant_strength_below", PULL_RELUCTANT_BELOW)), -30, 30),
	}
