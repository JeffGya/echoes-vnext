# res://core/realms/StageBarks.gd
# Card barks: lines SPOKEN BY one Echo, shown above that Echo's own card on the path screen.
# Saved as explore_map.card_barks = [{ echo_id, line }], present only when non-empty.
# Lifetime: replaced by a producer, cleared by the next accepted Advance, kept across re-entry
# (fight, contact, reload), dropped on a return home (FlowStageExploreState.carry_journey).
# Not travel_bark: that one is a PARTY bark ({actor_name, line}) on the party token.
# A neutral static helper, so the bond stop and the Advance handler can both use it without
# depending on each other. No RNG, no turn_count.
class_name StageBarks
extends RefCounted

const KEY := "card_barks"
const DEFAULT_MAX := 3


## data.stages.card_barks.max; the literal fallback applies when the key is absent or below 1.
static func max_entries(config_service: ConfigService) -> int:
	if config_service == null:
		return DEFAULT_MAX
	var n := int(config_service.get_balance().get("data", {}).get("stages", {}).get("card_barks", {}).get("max", DEFAULT_MAX))
	return n if n >= 1 else DEFAULT_MAX


## Replaces the list. Drops an entry whose echo_id is not in the active party or whose line is
## empty, then keeps the first max entries. An empty result erases the key. Returns the count kept.
static func set_card_barks(explore_map: Dictionary, barks: Array, save_data: Dictionary, config_service: ConfigService) -> int:
	var cap := max_entries(config_service)
	var party: Array = (save_data.get("sanctum", {}) as Dictionary).get("active_party_ids", [])
	var kept: Array = []
	for b_v in barks:
		if kept.size() >= cap:
			break
		if not b_v is Dictionary:
			continue
		var id := str((b_v as Dictionary).get("echo_id", ""))
		var line := str((b_v as Dictionary).get("line", "")).strip_edges()
		if id.is_empty() or line.is_empty() or not id in party:
			continue
		kept.append({ "echo_id": id, "line": line })
	if kept.is_empty():
		explore_map.erase(KEY)
	else:
		explore_map[KEY] = kept
	return kept.size()


static func clear_card_barks(explore_map: Dictionary) -> void:
	explore_map.erase(KEY)


## The snapshot view: only echo_id and line, [] when none. The caller adds the key only when non-empty.
static func project(explore_map: Dictionary) -> Array:
	var out: Array = []
	var raw: Variant = explore_map.get(KEY, [])
	for b_v in (raw if raw is Array else []):
		if b_v is Dictionary:
			out.append({ "echo_id": str((b_v as Dictionary).get("echo_id", "")), "line": str((b_v as Dictionary).get("line", "")) })
	return out
