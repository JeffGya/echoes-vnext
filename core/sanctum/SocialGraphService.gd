# res://core/sanctum/SocialGraphService.gd
# BOND-001: Pure-static social graph logic. The read-only math moved to BondService (V2-BOND-004 A1).
# No state, no Node inheritance, no RNG, no OS time.
# All functions receive data in and return data out.
# apply_score_delta forwards to BondService, the only bond writer.

class_name SocialGraphService
extends RefCounted

# ---------------------------------------------------------------------------
# Read-only math lives in BondService; these forward so existing callers keep working.
# V2-BOND-004 A7 deletes this file once every caller has moved.
# ---------------------------------------------------------------------------
const TIER_NAMES: Array = BondService.TIER_NAMES


static func _canonical_pair(a: String, b: String) -> Array:
	return BondService.canonical_pair(a, b)


static func get_edge(bonds: Array, actor_a: String, actor_b: String) -> Dictionary:
	return BondService.get_edge(bonds, actor_a, actor_b)


static func get_tier(strength: int) -> int:
	return BondService.get_tier(strength)


static func get_tier_name(tier: int) -> String:
	return BondService.get_tier_name(tier)


static func get_bond_type(strength: int, thresholds: Dictionary) -> String:
	return BondService.get_bond_type(strength, thresholds)


static func get_bonds_for_actor(bonds: Array, actor_id: String) -> Array:
	return BondService.get_bonds_for_actor(bonds, actor_id)


## Returns rival bond pairs where both actors are in party_ids.
## Each element is [actor_a_id, actor_b_id].
static func get_rival_pairs_in_party(bonds: Array, party_ids: Array, thresholds: Dictionary) -> Array:
	return BondService.pairs_in_party(bonds, party_ids, thresholds, "rival")


## Returns friend bond pairs where both actors are in party_ids.
## Each element is [actor_a_id, actor_b_id].
static func get_friend_pairs_in_party(bonds: Array, party_ids: Array, thresholds: Dictionary) -> Array:
	return BondService.pairs_in_party(bonds, party_ids, thresholds, "friend")


## Forwards to BondService.apply_pair_changes (clamp -100..100, creates the edge, logs
## "sanctum.bond_updated"). Returns the mutated bonds array.
static func apply_score_delta(
	bonds: Array,
	actor_a: String,
	actor_b: String,
	delta: int,
	thresholds: Dictionary,
	logger: StructuredLogger,
	t: int
) -> Array:
	return BondService.apply_pair_changes(bonds, [{ "a": actor_a, "b": actor_b, "delta": delta }],
		{ "thresholds": thresholds }, logger, t)


## Returns true if arch_a and arch_b form a rival archetype pair (directional-agnostic).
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

