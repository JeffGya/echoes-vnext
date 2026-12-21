# res://core/sanctum/BondConsequenceService.gd
# V2-INFRA-003 Phase 4 Slice 4: flow-level bond (BOND-002) consequence orchestration extracted
# out of FlowRuntime.gd, following the WeaveController/VowConsequenceService extraction pattern
# (see core/runtime/controllers/WeaveController.gd for the full contract writeup).
#
# CONTRACT:
#   - Typed RefCounted. Explicit typed dependencies passed at construction — no autoloads,
#     no service locator, no reaching back into FlowRuntime.
#   - Never calls SaveService directly — requests saves via flow_ctx.request_save(reason),
#     the same choke point FlowRuntime._mark_save_requested() itself calls.
#   - No UI or scene-tree reference. No flow_machine reference — this class does not (and
#     structurally cannot) transition state or rebuild a snapshot.
#
# THIS IS A SERVICE, NOT A CONTROLLER. record_deployed_party runs on stage entry (D-32);
# apply_bond_interrupt runs when the Keeper answers a path bond stop (VentureController).
# The other three methods are combat-teardown consequence hooks.
# They must run BEFORE flow_ctx.encounter_ctx is nulled (they read ectx.actors +
# echo_action_logs). Putting them on a controller would force the calling controller to call
# into this one — and controller-to-controller calls are forbidden.
#
# ONE CALL SITE since V2-INFRA-003 (defect D84): FlowRuntime._end_round(), in the dispatch that
# ends the fight. They used to run one dispatch later, split across
# _apply_victory_return_to_explore (mid-stage victory) and handle_complete_stage (stage-clearing
# victory) — after the Resolve card was already published, so the card could not report them.
# All three return a summary of what they did, which PendingResultService records on the durable
# run result.
#
# The bond rules live in BondService.resolve (situations combat_triggers, combat_aftermath and
# rival_seeds). This class reads the encounter state, applies the Outcome, saves and writes barks.
#
# _voice_service() below is the same "service calling a service, builds its own scoped
# instance" pattern VowConsequenceService uses for its own _voice_service() helper — not a
# duplicate, since NarrativeVoiceService is the one real owner of the bark-selection logic it
# calls into.

class_name BondConsequenceService
extends RefCounted

const StageBondInterruptScript := preload("res://core/realms/StageBondInterrupt.gd")

var flow_ctx: FlowContext
var config_service: ConfigService
var logger: StructuredLogger


func _init(_flow_ctx: FlowContext, _config_service: ConfigService, _logger: StructuredLogger) -> void:
	flow_ctx = _flow_ctx
	config_service = _config_service
	logger = _logger


## D-32: every pair in the saved party meets, source "deployed". A pair keeps its first meeting,
## so a re-entry with the same party writes nothing. Returns the number of new meetings.
func record_deployed_party(t: int) -> int:
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return 0
	var sanctum: Dictionary = sanctum_v
	var ids_v: Variant = sanctum.get("active_party_ids", [])
	var bonds_v: Variant = sanctum.get("bonds", [])
	var bonds: Array = bonds_v if bonds_v is Array else []
	var met: Dictionary = BondService.resolve("party_met", { "party_ids": ids_v if ids_v is Array else [] }, bonds, {})
	var new_pairs: Array = []
	for pair_v in (met["info"] as Dictionary)["met_pairs"]:
		var pair: Array = pair_v
		if not BondService.has_met(BondService.get_edge(bonds, pair[0], pair[1])):
			new_pairs.append(pair)
	if new_pairs.is_empty():
		return 0
	sanctum["bonds"] = BondService.record_met(bonds, new_pairs, BondService.MET_SOURCE_DEPLOYED, t)
	flow_ctx.request_save("bond.deployed_met")
	logger.info(t, "bond.deployed_met", "Deployed party pairs met", { "pairs": new_pairs })
	return new_pairs.size()


## The bond answer to a path bond stop: situation distress_rescue ("rescue") or distress_abandon ("abandon").
## `record` is the stop record (already removed from the map); `explore_map` is the live map, which keeps the
## per-path rescue gains. `budget` is the one bond budget of the dispatch. Emotion goes through EmotionService
## before the pair changes; the Outcome is returned for the Resolve card. `override` (a BondService.override_pick
## result) goes to the rescue situation, which records it and writes the break-away mark.
func apply_bond_interrupt(record: Dictionary, choice: String, explore_map: Dictionary, budget: Dictionary, t: int,
		override: Dictionary = {}) -> Dictionary:
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return BondService.new_outcome()
	var sanctum: Dictionary = sanctum_v
	var bonds: Array = sanctum.get("bonds", []) if sanctum.get("bonds", []) is Array else []
	var cfg := ConfigService.get_bond_cfg(config_service)
	var situation := "distress_rescue" if choice == "rescue" else "distress_abandon"
	var gains_key: String = StageBondInterruptScript.GAINS_KEY
	var out: Dictionary = BondService.resolve(situation, {
		"record": record,
		"party": StageBondInterruptScript.party_of(flow_ctx.save_data),
		"cfg_data": ConfigService.get_balance_data(config_service),
		"seed_root": int(flow_ctx.save_data.get("realms", {}).get(flow_ctx.realm_id, {}).get("seed", 0)),
		"stage_id": flow_ctx.stage_id,
		"gains": explore_map.get(gains_key, {}),
		"override": override,
	}, bonds, cfg)

	var fear_threshold := int(ConfigService.get_emotion_drift_cfg(config_service).get("fear_threshold", 80))
	var band_by_standing := ConfigService.get_maturity_expression_band_by_standing(config_service)
	for emotion_v in out["emotion_deltas"]:
		var emotion: Dictionary = emotion_v
		var echo_ref := SanctumService.find_roster_echo(flow_ctx.save_data, str(emotion["echo_id"]))
		if echo_ref.is_empty():
			continue
		if int(emotion["morale"]) != 0:
			EmotionService.apply_morale_delta(echo_ref, int(emotion["morale"]), str(emotion["reason"]), logger, t)
		if int(emotion["fear"]) != 0:
			EmotionService.apply_fear_delta(echo_ref, int(emotion["fear"]), str(emotion["reason"]), fear_threshold, logger, t,
				echo_ref.get("resilience_traits", []) as Array,
				MaturityExpressionService.get_expression_band_for_echo(echo_ref, band_by_standing))
	bonds = BondService.apply_pair_changes(bonds, out["pair_changes"], cfg, logger, t, budget)
	bonds = BondService.apply_marks(bonds, out["marks_add"])
	sanctum["bonds"] = bonds

	var gains_after: Dictionary = (out["info"] as Dictionary).get("gains_after", {})
	if not gains_after.is_empty():
		explore_map[gains_key] = gains_after
	logger.info(t, "bond.interrupt.applied", "Bond stop answer applied", {
		"situation": situation, "echo_id": str(record.get("echo_id", "")),
		"pair_changes": (out["pair_changes"] as Array).size(), "marks": (out["marks_add"] as Array).size() })
	return out


## The soft defeat of an all-benched leave (D-35): situation soft_defeat on the saved party, inside the dispatch's
## bond budget. Returns { pair_changes } for the durable result.
func apply_soft_defeat(budget: Dictionary, t: int) -> Dictionary:
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return {}
	var sanctum: Dictionary = sanctum_v
	var bonds: Array = sanctum.get("bonds", []) if sanctum.get("bonds", []) is Array else []
	var cfg := ConfigService.get_bond_cfg(config_service)
	var out: Dictionary = BondService.resolve("soft_defeat", { "party_ids": sanctum.get("active_party_ids", []) }, bonds, cfg)
	sanctum["bonds"] = BondService.apply_pair_changes(bonds, out["pair_changes"], cfg, logger, t, budget)
	flow_ctx.request_save("bond.soft_defeat")
	logger.info(t, "bond.soft_defeat.applied", "Shared-defeat trigger on every party pair", {
		"pairs": int((out["info"] as Dictionary)["pair_count"]) })
	return { "pair_changes": (out["pair_changes"] as Array).duplicate(true) }


## A deep copy of the saved pair bonds, taken before a bond call so `card_bond_changes` can compare. Read only.
func bonds_copy() -> Array:
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var bonds_v: Variant = (sanctum_v as Dictionary).get("bonds", []) if sanctum_v is Dictionary else []
	return (bonds_v as Array).duplicate(true) if bonds_v is Array else []


## The one pair that moved most since `before` (from `bonds_copy`), or {} (D-143). Read only.
func biggest_bond_change(before: Array) -> Dictionary:
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var roster_v: Variant = (sanctum_v as Dictionary).get("roster", []) if sanctum_v is Dictionary else []
	return BondCardChanges.biggest_change(before, bonds_copy(), roster_v if roster_v is Array else [],
		ConfigService.get_bond_cfg(config_service))


## The Resolve card Bonds rows (D-111) for the change since `before` (from `bonds_copy`): { rows, more }. Read only.
func card_bond_changes(before: Array) -> Dictionary:
	var now: Array = bonds_copy()
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var roster_v: Variant = (sanctum_v as Dictionary).get("roster", []) if sanctum_v is Dictionary else []
	return BondCardChanges.rows_between(before, now, roster_v if roster_v is Array else [], ConfigService.get_bond_cfg(config_service))


# BOND-002: Fires all bond score deltas after a combat encounter ends.
# Must be called BEFORE encounter_ctx is nulled (reads ectx.actors + echo_action_logs).
#
# Returns a summary of what this fight did to the party's bonds — the same facts the
# "bond.combat_triggers.applied" log line carries, plus the friend pairs that formed. D84: the
# durable run result records it, so the Resolve card can report the run that just happened.
func apply_combat_bond_triggers(t: int, outcome: String) -> Dictionary:
	if flow_ctx.encounter_ctx == null:
		return {}
	var ectx: EncounterContext = flow_ctx.encounter_ctx
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return {}
	var sanctum: Dictionary = sanctum_v
	var bonds_v: Variant = sanctum.get("bonds", [])
	var bonds: Array = bonds_v if bonds_v is Array else []
	var cfg := ConfigService.get_bond_cfg(config_service)

	var res: Dictionary = BondService.resolve("combat_triggers",
		{ "actors": ectx.actors, "outcome": outcome, "action_logs": ectx.echo_action_logs }, bonds, cfg)
	bonds = BondService.apply_pair_changes(bonds, res["pair_changes"], cfg, logger, t)
	var info: Dictionary = res["info"]

	sanctum["bonds"] = bonds
	flow_ctx.save_data["sanctum"] = sanctum
	flow_ctx.request_save("bond.combat_triggers")

	logger.info(t, "bond.combat_triggers.applied", "Combat bond triggers fired", {
		"outcome":           outcome,
		"echo_count":        info["echo_count"],
		"ko_count":          info["ko_count"],
		"near_wipe":         info["near_wipe"],
	})

	# V2-VOICE-001: bond_formed barks for each pair that became friends in this fight.
	var new_friend_ids: Array = info["new_friend_pairs"]
	var actor_by_id: Dictionary = {}
	for a_v in ectx.actors:
		if not (a_v is Dictionary) or str((a_v as Dictionary).get("faction", "")) != "echo":
			continue
		var aid := str((a_v as Dictionary).get("id", ""))
		if not actor_by_id.has(aid):
			actor_by_id[aid] = a_v
	var roster_v: Variant = (flow_ctx.save_data.get("sanctum", {}) as Dictionary).get("roster", [])
	var roster_arr: Array = roster_v if roster_v is Array else []
	for pair_v in new_friend_ids:
		var pair: Array = pair_v
		_voice_service().select_sanctum_bark_for_actor_and_write(actor_by_id[pair[0]], "sanctum.bond_formed", t, roster_arr)
		_voice_service().select_sanctum_bark_for_actor_and_write(actor_by_id[pair[1]], "sanctum.bond_formed", t, roster_arr)
		logger.debug(t, "voice.bond_formed_bark", "Bond formed bark written", {
			"actor_a": pair[0],
			"actor_b": pair[1],
		})
	if not new_friend_ids.is_empty():
		var sanctum_mut: Variant = flow_ctx.save_data.get("sanctum", {})
		if sanctum_mut is Dictionary:
			(sanctum_mut as Dictionary)["roster"] = roster_arr

	return {
		"outcome":            outcome,
		"echo_count":         info["echo_count"],
		"ko_count":           info["ko_count"],
		"near_wipe":          info["near_wipe"],
		"new_friend_pairs":   new_friend_ids,
	}


# BOND-002: Applies EmotionRecoveryService modifiers to surviving roster echoes after combat.
# Grief: bonded echo (non-neutral) was KO'd → slowed morale recovery, heightened fear recovery.
# Shared survival bonus: near-wipe victory AND bonded friend also survived → improved recovery.
# Must be called BEFORE encounter_ctx is nulled.
## Returns { grief_ids, shared_survival_ids } — which surviving echoes carry which recovery
## modifier out of this fight. D84: recorded on the durable run result.
func apply_bond_aftermath_modifiers(t: int, outcome: String) -> Dictionary:
	if flow_ctx.encounter_ctx == null:
		return {}
	var ectx: EncounterContext = flow_ctx.encounter_ctx
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return {}
	var sanctum: Dictionary = sanctum_v
	var bonds_v: Variant = sanctum.get("bonds", [])
	var bonds: Array = bonds_v if bonds_v is Array else []
	var roster_v: Variant = sanctum.get("roster", [])
	var roster: Array = roster_v if roster_v is Array else []

	var roster_ids: Array = []
	for echo_v in roster:
		if echo_v is Dictionary:
			roster_ids.append(str((echo_v as Dictionary).get("id", "")))
	var res: Dictionary = BondService.resolve("combat_aftermath",
		{ "actors": ectx.actors, "outcome": outcome, "roster_ids": roster_ids }, bonds, ConfigService.get_bond_cfg(config_service))
	var info: Dictionary = res["info"]
	if info.get("no_cfg", false):
		return {}

	var mod_by_id: Dictionary = {}
	for m_v in res["recovery_modifiers"]:
		mod_by_id[str((m_v as Dictionary)["echo_id"])] = m_v
	for echo_v in roster:
		if not (echo_v is Dictionary):
			continue
		var echo: Dictionary = echo_v
		var m: Variant = mod_by_id.get(str(echo.get("id", "")), null)
		if m is Dictionary:
			EmotionRecoveryService.compose_modifier(echo, "bond." + str(m["reason"]),
				float(m["morale_mul"]), float(m["fear_mul"]), int(m["ticks"]), logger, t)

	return { "grief_ids": info["grief_ids"], "shared_survival_ids": info["shared_survival_ids"] }


# BOND-002: Seeds rival_incidents[] for V2-SANCTUM-005 (incident system).
# For each rival-tier pair among encounter actors: appends canonical [a_id, b_id] if not present.
# Must be called BEFORE encounter_ctx is nulled.
## Returns { added, pairs } — the rival pairs this fight put on the incident queue. Already
## idempotent: a pair is appended only if it is not queued. D84: recorded on the run result.
func seed_rival_stage_incidents(t: int) -> Dictionary:
	if flow_ctx.encounter_ctx == null:
		return {}
	var ectx: EncounterContext = flow_ctx.encounter_ctx
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	if not (sanctum_v is Dictionary):
		return {}
	var sanctum: Dictionary = sanctum_v
	var bonds_v: Variant = sanctum.get("bonds", [])
	var bonds: Array = bonds_v if bonds_v is Array else []
	var incidents_v: Variant = sanctum.get("rival_incidents", [])
	var incidents: Array = incidents_v if incidents_v is Array else []

	var res: Dictionary = BondService.resolve("rival_seeds",
		{ "actors": ectx.actors, "incidents": incidents }, bonds, ConfigService.get_bond_cfg(config_service))
	var added_pairs: Array = res["incident_seeds"]
	incidents.append_array(added_pairs)
	var added := added_pairs.size()

	if added > 0:
		sanctum["rival_incidents"] = incidents
		flow_ctx.save_data["sanctum"] = sanctum
		flow_ctx.request_save("bond.rival_incidents")
		logger.info(t, "bond.rival_incidents.seeded", "Rival incident seeds written", {
			"added": added,
			"total": incidents.size(),
		})
	return { "added": added, "pairs": added_pairs }


## V2-INFRA-003 Phase 4 Slice 4: builds a fresh NarrativeVoiceService scoped to the current
## flow_ctx/config_service/logger. Same per-call construction rationale as
## VowConsequenceService._voice_service() — cheap RefCounted, always correct even if flow_ctx
## is replaced after construction. NarrativeVoiceService is the one real owner of the bark-
## selection logic; this is a service calling a service (no restriction on that, unlike
## controller-to-controller calls).
func _voice_service() -> NarrativeVoiceService:
	return NarrativeVoiceService.new(flow_ctx, config_service, logger)
