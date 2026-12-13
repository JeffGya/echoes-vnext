extends RefCounted
## The bond stop on the path (V2-BOND-004 C3; D-12, D-26, D-42, D-43). Pure static, no RNG, no clock.
## Saved keys exist only while they mean something, so a path with no distress saves the same map as before:
##   explore_map.bond_rescue_gains        { "a|b": rescue gain so far on this path } (gain limit, C5), written by a rescue
##   explore_map.pending_bond_interrupt  { echo_id, cause, candidates: [{ echo_id, band, reluctant }], col, row, turn,
##                                         deferred_situation_id }
##   explore_map.bond_interrupt_cooldown  walking Advances left before a new bond stop may fire (erased at 0)
## Guard: "party:<echo_id>" in explore_map.stop_events_seen, one stop per Echo per path.

const PENDING_KEY := "pending_bond_interrupt"
const COOLDOWN_KEY := "bond_interrupt_cooldown"
const GUARD_PREFIX := "party:"
const GAINS_KEY := "bond_rescue_gains"
const DEFAULT_COOLDOWN := 3


## Runs once per Advance, after the walk and the arrival check. Returns the new pending record, or {}.
## Cost order (handoff PERFORMANCE): flag, cooldown, the O(party) distress scan; pair reads only after a distress.
## A popup that the same Advance queued moves into the record (D-42: one blocker at a time); `finish` gives it back.
static func after_walk(explore_map: Dictionary, save_data: Dictionary, config_service: ConfigService, walked: bool,
		logger: StructuredLogger, t: int) -> Dictionary:
	var bi_cfg := ConfigService.get_stage_bond_interrupt_cfg(config_service)
	if not bool(bi_cfg.get("enabled", false)):
		return {}
	if explore_map.has(COOLDOWN_KEY):
		if walked:
			var left := int(explore_map[COOLDOWN_KEY]) - 1
			if left > 0:
				explore_map[COOLDOWN_KEY] = left
			else:
				explore_map.erase(COOLDOWN_KEY)
		return {}
	var party := party_of(save_data)
	var damage: Dictionary = explore_map.get("stage_damage", {}) if explore_map.get("stage_damage", {}) is Dictionary else {}
	var cfg_data := ConfigService.get_balance_data(config_service)
	var distressed := BondService.distressed_ids(party, damage, cfg_data)
	if distressed.is_empty():
		return {}
	var seen: Dictionary = explore_map.get("stop_events_seen", {}) if explore_map.get("stop_events_seen", {}) is Dictionary else {}
	var sanctum: Dictionary = save_data.get("sanctum", {}) if save_data.get("sanctum", {}) is Dictionary else {}
	var bonds: Array = sanctum.get("bonds", []) if sanctum.get("bonds", []) is Array else []
	var bond_cfg := ConfigService.get_bond_cfg(config_service)
	# Guarded or friendless Echoes are dropped before the fold, so one of them cannot hide a bonded Echo for the whole path.
	var eligible: Array = []
	for id_v in distressed:
		var id := str(id_v)
		if not seen.has(GUARD_PREFIX + id) and _has_friend(id, party, bonds, bond_cfg):
			eligible.append(id)
	var ctx := { "party": party, "bonds": bonds, "cfg_data": cfg_data, "stage_damage": damage }
	var echo_id := BondService.strongest_distress(eligible, party, ctx, bond_cfg)
	if echo_id.is_empty():
		return {}
	var candidates: Array = []
	for row_v in BondService.pulls_for(echo_id, party, ctx, bond_cfg):
		var row: Dictionary = row_v
		candidates.append({ "echo_id": str(row["rescuer_id"]), "band": str(row["band"]), "reluctant": bool(row["reluctant"]) })
	var cause := ""
	for e_v in party:
		if str((e_v as Dictionary).get("id", "")) == echo_id:
			cause = str(BondService.distress_of(e_v, damage, cfg_data)["cause"])
	var pos: Dictionary = explore_map.get("party_pos", {}) if explore_map.get("party_pos", {}) is Dictionary else {}
	var record := {
		"echo_id": echo_id, "cause": cause, "candidates": candidates,
		"col": int(pos.get("col", 0)), "row": int(pos.get("row", 0)), "turn": int(explore_map.get("turn_count", 0)),
		"deferred_situation_id": str(explore_map.get("pending_situation_id", "")),
	}
	explore_map["pending_situation_id"] = ""
	seen[GUARD_PREFIX + echo_id] = true
	explore_map["stop_events_seen"] = seen
	explore_map[PENDING_KEY] = record
	logger.info(t, "stage.bond_interrupt.stop", "A distressed Echo holds the party", {
		"echo_id": echo_id, "cause": cause, "turn": record["turn"], "deferred_situation_id": record["deferred_situation_id"] })
	return record


## Ends the pending stop: gives back a deferred popup whose situation is still open, then starts the cooldown.
## C4 resolves through this. The tending Advance takes no step, so it does not count down (D-43).
static func finish(explore_map: Dictionary, config_service: ConfigService) -> void:
	var record: Dictionary = explore_map.get(PENDING_KEY, {}) if explore_map.get(PENDING_KEY, {}) is Dictionary else {}
	explore_map.erase(PENDING_KEY)
	var deferred := str(record.get("deferred_situation_id", ""))
	if not deferred.is_empty():
		for s_v in explore_map.get("situations", []):
			if s_v is Dictionary and str((s_v as Dictionary).get("id", "")) == deferred and not bool((s_v as Dictionary).get("resolved", false)):
				explore_map["pending_situation_id"] = deferred
	var n := clampi(int(ConfigService.get_stage_bond_interrupt_cfg(config_service).get("cooldown_advances", DEFAULT_COOLDOWN)), 1, 12)
	explore_map[COOLDOWN_KEY] = n


## Roster Echoes in active_party_ids order (the order the candidates keep).
static func party_of(save_data: Dictionary) -> Array:
	var sanctum: Dictionary = save_data.get("sanctum", {}) if save_data.get("sanctum", {}) is Dictionary else {}
	var roster: Array = sanctum.get("roster", []) if sanctum.get("roster", []) is Array else []
	var out: Array = []
	for id_v in (sanctum.get("active_party_ids", []) if sanctum.get("active_party_ids", []) is Array else []):
		for e_v in roster:
			if e_v is Dictionary and str((e_v as Dictionary).get("id", "")) == str(id_v):
				out.append(e_v)
				break
	return out


static func _has_friend(echo_id: String, party: Array, bonds: Array, bond_cfg: Dictionary) -> bool:
	for e_v in party:
		var other := str((e_v as Dictionary).get("id", ""))
		if other != echo_id and BondService.type_of(bonds, bond_cfg, echo_id, other) == "friend":
			return true
	return false
