# res://core/realms/ActiveStageService.gd
# V2-INFRA-003 Phase 5 Slice A: the stage-explore SESSION domain extracted out of
# FlowRuntime.gd, following the BondConsequenceService / VowConsequenceService /
# EmotionConsequenceService extraction pattern (see
# core/runtime/controllers/WeaveController.gd for the full contract writeup).
#
# CONTRACT:
#   - Typed RefCounted. Explicit typed dependencies passed at construction — no autoloads,
#     no service locator, no reaching back into FlowRuntime.
#   - Never calls SaveService directly — requests saves via flow_ctx.request_save(reason),
#     the same choke point FlowRuntime._mark_save_requested() itself calls.
#   - No UI or scene-tree reference. No flow_machine reference — this class does not (and
#     structurally cannot) transition state or rebuild a snapshot.
#
# THIS IS A SERVICE, NOT A CONTROLLER, and it is extracted BEFORE any stage-explore
# controller exists — services first, per core/AGENTS.md "Extract shared services BEFORE the
# controllers that need them".
#
# LOCATION — CORRECTION vs the story brief. The brief proposed
# core/state/flow/states/venture/ActiveStageService.gd. That directory holds flow
# STATES only (FlowStageExploreState, FlowStageState, FlowStageMapState, FlowEncounterState);
# a service is not a flow state. core/AGENTS.md says a new service goes in "the appropriate
# core/ subdirectory", and the extraction rules say a service that wraps a domain class is
# "placed beside that class". Every domain class this file operates on — StageExploreModel,
# StageTerrain, SituationModel, ObjectiveModel — lives in core/realms/, and core/realms/
# already contains a FlowContext-aware service (RealmService.gd), so the FlowContext
# dependency is not a reason to keep it under core/state/. Hence core/realms/.
#
# Moved verbatim (behaviour unchanged) from FlowRuntime.gd:
#   _stage_integer_cell            → stage_integer_cell            (static — pure)
#   _explore_walkable              → explore_walkable             (static — pure)
#   _lift_fog_at_cell              → lift_fog_at_cell             (static — pure)
#   _situation_blocks_step         → situation_blocks_step        (static — pure)
#   _stage_party_heading           → stage_party_heading          (static — pure)
#   _stage_reachable_costs         → stage_reachable_costs        (static — pure)
#   _stage_movement_salt           → stage_movement_salt          (reads flow_ctx.realm_id)
#   _find_explore_target           → find_explore_target
#   _count_revealed_situations     → count_revealed_situations    (static + flow_ctx param)
#   _mark_stage_objective_completed → mark_stage_objective_completed
#   _resolve_combat_situation_and_objective + the situation-resolution body of
#     _apply_victory_return_to_explore  → resolve_combat_situation_and_objective (see below)
#
# CONFIG GETTERS — corrected from the story brief, which listed
# _stage_situation_category_map and _stage_movement_slack_config as methods to move here.
# Both are plain "read a named subtree of balance.json" reads, so per the established
# config-getter rule they moved to ConfigService instead (get_situation_category_cfg,
# get_movement_slack_cfg), beside get_bond_thresholds_cfg and friends. Same for
# _get_balance_rewards_cfg (→ ConfigService.get_rewards_cfg), which additionally has a caller
# on the Phase 6 encounter-retreat path and therefore has no single domain owner at all.
#
# DETERMINISM. Nothing here draws RNG directly. The one determinism-relevant value it
# produces is stage_movement_salt(), which is fed to
# StagePartyMovementAdapter.select_frontier() as its tie-break salt. Its format string
# ("%s:%s" % [realm_id, stage.index-or-stage_id]) is reproduced character for character.
#
# THE COLLAPSED RESOLVE FUNCTION — resolve_combat_situation_and_objective().
# FlowRuntime carried TWO near-identical implementations of "mark the last-engaged situation
# resolved, bump objectives_found, set stage.objectives[idx].completed":
#   (A) _resolve_combat_situation_and_objective(), called from _end_round() before
#       build_final_snapshot(); and
#   (B) an inline block inside _apply_victory_return_to_explore() (the non-final-objective
#       victory path).
# They had DRIFTED. Every difference is now an explicit named parameter — no winner was
# silently picked, and both call sites keep their exact present behaviour. The precedent is
# the retreat path's deliberate omission of bond triggers, which became a parameter rather
# than an accident of call order.
#
#   skip_if_already_resolved  — true on both: an already-resolved situation is a no-op, so
#                               objectives_found is not bumped twice. (B) passed false until
#                               register D37 was fixed; the parameter stays because it is what
#                               makes the two paths auditably the same.
#   commit_only_when_modified — true on both: write-back / request_save / log happen only when
#                               a matching, not-yet-resolved situation was actually mutated.
#                               (B) passed false until register D38 was fixed, which is why an
#                               unmatched last_situation_id still committed and logged.
#   log_type / log_message    — (A) "stage.combat_resolved" / "Combat situation resolved on
#                               victory (pre-snapshot)". (B) "stage.combat_resolved.nonfinal"
#                               / "Non-final objective resolved on victory".
#   log_objective_index       — (A) true: log payload carries objective_index. (B) false.
#
# NOT a difference, contrary to the story brief: BOTH implementations set
# `revealed = true` alongside `resolved = true`. There is no revealed/not-revealed drift
# between them, so no parameter expresses one.
#
# The save reason ("stage.combat_resolved") was already identical on both paths and is not
# parameterised.
#
# (A) previously took a `flow_ctx_arg: FlowContext` parameter but requested its save through
# FlowRuntime._mark_save_requested(), which writes to FlowRuntime's OWN flow_ctx member — so a
# flow_ctx_arg different from the member would have mutated one context and saved another. Its
# single call site (FlowRuntime._end_round) passed the member itself, so the two were always
# the same object. Resolved by dropping the parameter entirely: this service holds one
# flow_ctx, used for both the mutation and the save request.
#
# DEFECT 1 (register D37) and DEFECT 2 (register D38) were both on the (B) path and are both
# FIXED: that call site now passes true for both flags.
#
# V2-INFRA-003 Phase 5 Slice E — SPLIT. Slice D parked three long procedure bodies and two
# flow.resolve producers here, taking this file to 1,461 lines, past the ~1,000-line guard.
# Slice E moved them out; nothing else changed. WHAT LEFT AND WHERE IT WENT:
#   advance_turn                     → core/realms/StageExploreTurnService.gd
#   engage_situation                 → core/realms/SituationEngagementService.gd
#   resolve_situation_choice         → core/realms/SituationEngagementService.gd
#   _voice_service (private factory)   → StageExploreTurnService (its only caller)
#   _contact_conversation_service      → SituationEngagementService (its only caller)
#   build_scout_return_snapshot      → core/state/flow/states/venture/VentureResolveSnapshotBuilder.gd
#   build_situation_resolve_snapshot → core/state/flow/states/venture/VentureResolveSnapshotBuilder.gd
# Every note above this line describes code that STAYED. The notes that belonged to the moved
# code — the Slice D "why these bodies are not on VentureController" banner, the escape-roll
# determinism pair, producer C's ResolveSnapshotBuilder-purity reasoning, the EchoActor
# emotion-flattening defect — travelled with it, and each new file's header says where it came
# from. This file now owns exactly two things: the pure map/geometry + save-read helpers, and
# the collapsed resolve_combat_situation_and_objective() documented above.
#
# StageExploreTurnService still calls the static helpers here (and constructs this service once
# for find_explore_target). That is a call across a file boundary, not a shim: no function was
# left behind delegating to its new home.
#
# ────────────────────────────────────────────────────────────────────────────
# RENAMED — Half A review correction C4. WAS StageExploreSessionService.
# (get_stage_base_reward, named below, was later deleted as dead code; the argument is history.)
# ────────────────────────────────────────────────────────────────────────────
# The name stopped being true at Slice E. "Session" described the three long procedure bodies
# that ran a stage-explore session — advance_turn, engage_situation, resolve_situation_choice —
# and all three left in that slice. What stayed was named after work that is no longer here,
# which is the same defect the review found in two controller headers: a file that describes a
# structure that does not exist.
#
# RENAME, NOT SPLIT — and the twelve are ONE group, not two. The obvious split is "six pure
# geometry statics" against "save reads plus objective writes", and it is a false seam:
#   - find_explore_target is geometry, but it is an instance method that needs config_service
#     and logger, so it does not belong on the pure side;
#   - get_stage_base_reward would land beside mark_stage_objective_completed, which is exactly
#     the pairing the review objected to ("a rewards reader sitting beside fog-lifting") merely
#     relocated, not resolved.
# What actually binds all twelve is the DATA, not the phase: every one of them reads or writes
# the ACTIVE STAGE RECORD — save_data.realms[realm_id].stages[stage_idx] — or a subtree passed
# down out of it. explore_map (walkable grid, fog, party heading, reachable costs, situations),
# objectives, and the reward those objectives define are four parts of ONE record, and
# get_stage_base_reward belongs beside lift_fog_at_cell for the same reason
# count_revealed_situations does: both walk the same path into the same dict, and neither has
# any other owner. That is a coherent remit and the new name states it.
#
# WHY THE "StageExplore" PREFIX WAS DROPPED, not just the "Session" noun. Two of this file's
# callers are not the explore loop at all: resolve_combat_situation_and_objective is called
# from the combat end-of-round path, and get_stage_base_reward from the encounter-retreat
# payout. Keeping a StageExplore* name would have kept a second false claim — narrower than
# the first, but the same kind. The suggested StageExploreQueryService was rejected for a
# third: three of the twelve WRITE (lift_fog_at_cell mutates the dict it is handed;
# mark_stage_objective_completed and resolve_combat_situation_and_objective write save_data
# and request saves), so "Query" would have been a fresh untruth in place of a stale one.
#
# Rename only — every body, signature, parameter and log string is byte-identical, and all 63
# references across core/ were repointed in the same change. No alias, no forwarder, no
# preload left pointing at the old path.

class_name ActiveStageService
extends RefCounted

const StageTerrainScript               := preload("res://core/realms/StageTerrain.gd")
const MovementPathServiceScript        := preload("res://core/movement/MovementPathService.gd")
const StagePartyMovementAdapterScript  := preload("res://core/movement/StagePartyMovementAdapter.gd")

var flow_ctx: FlowContext
var config_service: ConfigService
var logger: StructuredLogger


func _init(_flow_ctx: FlowContext, _config_service: ConfigService, _logger: StructuredLogger) -> void:
	flow_ctx = _flow_ctx
	config_service = _config_service
	logger = _logger


# ────────────────────────────────────────────────────────────────────────────
# Pure map/geometry helpers (no flow_ctx, no config, no save writes)
# ────────────────────────────────────────────────────────────────────────────

static func stage_integer_cell(value: Variant, fallback: Dictionary = {"col": 0, "row": 0}) -> Dictionary:
	var raw: Dictionary = value if value is Dictionary else fallback
	return {
		"col": int(raw.get("col", fallback.get("col", 0))),
		"row": int(raw.get("row", fallback.get("row", 0))),
	}


# Build the walkable set for an explore_map.
# Returns the StageTerrain-derived set when terrain is present.
# Falls back to a full width×height rectangle for legacy/empty saves so BFS
# and step movement work uniformly on all maps.
static func explore_walkable(explore_map: Dictionary) -> Dictionary:
	var terrain_v: Variant = explore_map.get("terrain", {})
	var terrain: Dictionary = terrain_v if terrain_v is Dictionary else {}
	var walkable: Dictionary = StageTerrainScript.walkable_set(terrain)
	if not walkable.is_empty():
		return walkable
	# Legacy or empty terrain — fill a full rectangle so movement costs turns
	var w := int(explore_map.get("width",  30))
	var h := int(explore_map.get("height", 30))
	var full: Dictionary = {}
	for c in range(w):
		for r in range(h):
			full["%d,%d" % [c, r]] = true
	return full


# V2-STAGE-004-P5: Lift fog around a single cell — add every walkable cell within
# `radius` (Chebyshev) of `cell` to `explored_cells` (mutated in place). Pure/deterministic.
# Called per movement step so frontier chaining's adapter replan sees the freshly
# explored cells. Same rule as the former post-loop batch (union of per-cell lifts).
## Returns the keys this lift added (not explored before), for the stop peek.
static func lift_fog_at_cell(cell: Dictionary, radius: int, walkable: Dictionary, explored_cells: Dictionary) -> Array:
	var added: Array = []
	var fog_cells := StageTerrainScript.cells_within_radius(cell, radius, walkable)
	for fc_v in fog_cells:
		var fc: Dictionary = fc_v if fc_v is Dictionary else {}
		var key := "%d,%d" % [int(fc.get("col", 0)), int(fc.get("row", 0))]
		if not explored_cells.has(key):
			added.append(key)
		explored_cells[key] = true
	return added


# V2-STAGE-004-P5: mid-path stop predicate. Returns true when `cell` holds a situation the
# party must engage on contact — unresolved and (not passed, OR the deliberately re-targeted
# Tier-4 objective whose id == target_sit_id). Does NOT require revealed: stepping onto a
# hidden situation reveals it (reveal-on-arrival), mirroring the arrival-at-target path.
# Passed non-target nodes return false (walked through, no re-prompt) — preserving the
# stage.ignore_situation invariant that a passed node never re-prompts.
static func situation_blocks_step(explore_map: Dictionary, cell: Dictionary, target_sit_id: String) -> bool:
	var sits_v: Variant = explore_map.get("situations", [])
	var sits: Array = sits_v if sits_v is Array else []
	var cell_key: String = "%d,%d" % [int(cell.get("col", 0)), int(cell.get("row", 0))]
	for s_v in sits:
		var s: Dictionary = s_v if s_v is Dictionary else {}
		if bool(s.get("resolved", false)):
			continue
		if bool(s.get("passed", false)) and str(s.get("id", "")) != target_sit_id:
			continue
		var pos_v: Variant = s.get("pos", { "col": 0, "row": 0 })
		var pos: Dictionary = pos_v if pos_v is Dictionary else { "col": 0, "row": 0 }
		if ("%d,%d" % [int(pos.get("col", 0)), int(pos.get("row", 0))]) == cell_key:
			return true
	return false


# V2-COMBAT-002 Slice 6C: heading for adapter frontier choice.
static func stage_party_heading(explore_map: Dictionary) -> Dictionary:
	var origin_v: Variant = explore_map.get("last_traveled_origin", {})
	var origin: Dictionary = origin_v if origin_v is Dictionary else {}
	if origin.is_empty():
		return {}
	var party_v: Variant = explore_map.get("party_pos", {})
	var party: Dictionary = party_v if party_v is Dictionary else {}
	if party.is_empty():
		return {}
	var dc := int(party.get("col", 0)) - int(origin.get("col", 0))
	var dr := int(party.get("row", 0)) - int(origin.get("row", 0))
	if dc == 0 and dr == 0:
		return {}
	return { "col": dc, "row": dr }


static func stage_reachable_costs(party_pos: Dictionary, walkable: Dictionary) -> Dictionary:
	if walkable.is_empty():
		return {}
	var region := MovementPathServiceScript.reachable_cost_region(
		party_pos, maxi(walkable.size(), 1), walkable, {}, {}, {}
	)
	if not bool(region.get("reachable", false)):
		return {}
	var costs_v: Variant = region.get("costs", {})
	return costs_v if costs_v is Dictionary else {}


# ────────────────────────────────────────────────────────────────────────────
# Save-data reads (static — a pure .get() walk, no construction, no writes)
# ────────────────────────────────────────────────────────────────────────────

# V2-ECONOMY-001: Count how many situations in the current stage have been revealed.
static func count_revealed_situations(flow_ctx_arg: FlowContext) -> int:
	if flow_ctx_arg.realm_id.is_empty() or flow_ctx_arg.stage_id.is_empty():
		return 0
	var _stage_idx := int(flow_ctx_arg.stage_id.replace("stage.", ""))
	var _realm_v: Variant = flow_ctx_arg.save_data.get("realms", {}).get(flow_ctx_arg.realm_id, {})
	var _realm: Dictionary = _realm_v if _realm_v is Dictionary else {}
	var _stages_v: Variant = _realm.get("stages", [])
	var _stages: Array = _stages_v if _stages_v is Array else []
	if _stage_idx >= _stages.size() or not _stages[_stage_idx] is Dictionary:
		return 0
	var _stage: Dictionary = _stages[_stage_idx]
	var _emap_v: Variant = _stage.get("explore_map", {})
	var _emap: Dictionary = _emap_v if _emap_v is Dictionary else {}
	var _sits_v: Variant = _emap.get("situations", [])
	var _sits: Array = _sits_v if _sits_v is Array else []
	var count := 0
	for s in _sits:
		if s is Dictionary and bool((s as Dictionary).get("revealed", false)):
			count += 1
	return count


# The realm scale and replay factor of the active realm (D-63, D-54), for the payers that do not
# hold the realm model: the defeat consolation and the retreat and return-home partials.
static func get_payout_factors(flow_ctx_arg: FlowContext, config_service_arg: ConfigService,
		logger: StructuredLogger = null, t: int = 0) -> Dictionary:
	var reward_cfg := ConfigService.get_rewards_cfg(config_service_arg)
	var run_count := int(RealmService.get_active(flow_ctx_arg).get("run_count", 0))
	return {
		"realm_scale": RewardCalc.realm_scale(
			RealmService.played_position(flow_ctx_arg.realm_id, flow_ctx_arg.save_data), reward_cfg, logger, t),
		"replay_factor": RewardCalc.replay_factor(run_count, reward_cfg, logger, t,
			RealmService.replay_mode(RealmService.get_active(flow_ctx_arg)),
			ConfigService.get_replay_harder_factor(config_service_arg)),
	}


# The scale that sets the finds cap. It follows the place of the Realm in `realm_order`, not the position
# played: Jeffrey has not approved more finds with the position.
static func get_finds_scale(flow_ctx_arg: FlowContext, config_service_arg: ConfigService) -> float:
	var list_place := ConfigService.get_realm_order(config_service_arg).find(flow_ctx_arg.realm_id)
	return RewardCalc.realm_scale(list_place + 1, ConfigService.get_rewards_cfg(config_service_arg))


# "Overcome of total" for the current stage; the boss stub is excluded by config. Read only.
static func get_objective_counts(flow_ctx_arg: FlowContext, config_service_arg: ConfigService) -> Dictionary:
	return RewardCalc.objective_counts(_current_stage_objectives(flow_ctx_arg),
		ConfigService.get_rewards_cfg(config_service_arg))


static func _current_stage_objectives(flow_ctx_arg: FlowContext) -> Array:
	var _stage_idx := int(flow_ctx_arg.stage_id.replace("stage.", ""))
	var _realm_v: Variant = flow_ctx_arg.save_data.get("realms", {}).get(flow_ctx_arg.realm_id, {})
	var _realm: Dictionary = _realm_v if _realm_v is Dictionary else {}
	var _stages_v: Variant = _realm.get("stages", [])
	var _stages: Array = _stages_v if _stages_v is Array else []
	if _stage_idx >= 0 and _stage_idx < _stages.size() and _stages[_stage_idx] is Dictionary:
		var _objs_v: Variant = (_stages[_stage_idx] as Dictionary).get("objectives", [])
		return _objs_v if _objs_v is Array else []
	return []


## Display names of the party Echoes that died in the active stage's EARLIER fights, in order of
## death. Old saves have no field and read empty. Names only: no ids reach the player.
static func stage_lost_echo_names(flow_ctx_arg: FlowContext) -> Array:
	var stored_v: Variant = RealmService.selected_stage(flow_ctx_arg).get("lost_echo_names", [])
	return (stored_v as Array).duplicate() if stored_v is Array else []


## Ids of the party Echoes that died in the active stage's EARLIER fights, in order of death. Names can repeat (two
## Echoes may share a name), ids cannot, so the pickup chooser reads these. A lazy field: old stages read empty.
static func stage_lost_echo_ids(flow_ctx_arg: FlowContext) -> Array:
	var stored_v: Variant = RealmService.selected_stage(flow_ctx_arg).get("lost_echo_ids", [])
	return (stored_v as Array).duplicate() if stored_v is Array else []


## The stored ids plus the dead party Echoes of `actors` (same filter as `RewardCalc.echo_tally`), unique.
static func lost_echo_ids_with(flow_ctx_arg: FlowContext, actors: Array) -> Array:
	var ids := stage_lost_echo_ids(flow_ctx_arg)
	for a_v in actors:
		if not (a_v is Dictionary):
			continue
		var a: Dictionary = a_v
		if str(a.get("faction", "")) != "echo" or bool(a.get("is_ally", false)) or bool(a.get("is_spirit", false)):
			continue
		var id := str(a.get("id", ""))
		if bool(a.get("is_dead", false)) and not id.is_empty() and not ids.has(id):
			ids.append(id)
	return ids


## The ONE answer to "which Echoes died in this stage": the stored names plus the dead party Echoes
## of `actors` (the fight just played), unique, in order of death. The Thread flag (D-50) and the
## stipend row (D-81) both read it. The permadeath story (D-66) changes only this function.
static func lost_echo_names_with(flow_ctx_arg: FlowContext, actors: Array) -> Array:
	var names := stage_lost_echo_names(flow_ctx_arg)
	for n_v in RewardCalc.echo_tally(actors)["lost"]:
		if not names.has(n_v):
			names.append(n_v)
	return names


## Writes this fight's dead party Echoes onto the stage record. Call once, where a fight ends:
## a snapshot builder must not write (snapshot_purity), and the next fight rebuilds a dead Echo.
func record_fight_deaths(t: int) -> void:
	var ectx: EncounterContext = flow_ctx.encounter_ctx
	if ectx == null:
		return
	var stage := RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		return
	var names := lost_echo_names_with(flow_ctx, ectx.actors)
	var ids := lost_echo_ids_with(flow_ctx, ectx.actors)
	if names.size() == stage_lost_echo_names(flow_ctx).size() and ids.size() == stage_lost_echo_ids(flow_ctx).size():
		return
	stage["lost_echo_names"] = names
	stage["lost_echo_ids"] = ids
	flow_ctx.request_save("stage.echo_lost")
	logger.info(t, "stage.echo_lost", "Party Echoes died in this fight", {
		"stage_id": flow_ctx.stage_id, "lost_count": names.size(),
	})


# V2-INFRA-003 Phase 8 (defect D77): claim the ONE defeat consolation of the situation that
# produced the encounter now ending.
#
# The 25% defeat consolation is intended design (Jeff, 2026-08-24) and the situation must stay
# UNRESOLVED after a defeat so the fight is still retryable. Both together made the payout
# farmable without limit: lose, get paid, retry, lose, get paid. The stamp below separates the
# two — the fight stays retryable, the payout does not repeat.
#
# Returns true exactly once per situation, and writes `consolation_paid: true` onto that
# situation. Returns true (without a stamp) when there is no situation to stamp — an encounter
# driven outside the stage-explore flow, e.g. a test harness or a debug spawn. That is not a
# farming hole: repeating the payout requires re-entering the same situation, and there is no
# situation to re-enter.
#
# Callers must persist: this mutates save data through the same RealmService.write_stage_back() call the
# rest of the stage-explore writes use.
static func claim_situation_defeat_consolation(flow_ctx_arg: FlowContext) -> bool:
	if flow_ctx_arg.realm_id.is_empty() or flow_ctx_arg.stage_id.is_empty():
		return true
	var _stage := RealmService.selected_stage(flow_ctx_arg)
	if _stage.is_empty():
		return true
	var _emap_v: Variant = _stage.get("explore_map", {})
	var _emap: Dictionary = _emap_v if _emap_v is Dictionary else {}
	var _sit_id := str(_emap.get("last_situation_id", ""))
	if _sit_id.is_empty():
		return true
	var _sits_v: Variant = _emap.get("situations", [])
	var _sits: Array = _sits_v if _sits_v is Array else []
	for _i in range(_sits.size()):
		var _s_v: Variant = _sits[_i]
		if not (_s_v is Dictionary):
			continue
		var _s: Dictionary = _s_v
		if str(_s.get("id", "")) != _sit_id:
			continue
		if bool(_s.get("consolation_paid", false)):
			return false
		_s["consolation_paid"] = true
		_sits[_i] = _s
		_emap["situations"] = _sits
		_stage["explore_map"] = _emap
		RealmService.write_stage_back(flow_ctx_arg, _stage)
		return true
	# last_situation_id names a situation that is no longer in the list — nothing to stamp.
	return true


## D-115: a won fight that is not an objective adds ONE `fight` row to the packs. The row id is the
## exactly-once stamp: a repeated final snapshot, a retry or a reload adds nothing. An objective fight
## (`active_encounter_objective_index` >= 0) adds none; its objective weight is its pay. Returns true
## when a row was written. Callers request the save.
static func record_fight_earnings(flow_ctx_arg: FlowContext, claimant: bool, t: int) -> bool:
	if flow_ctx_arg.active_encounter_objective_index >= 0:
		return false
	var stage := RealmService.selected_stage(flow_ctx_arg)
	if stage.is_empty():
		return false
	var sit_id := last_situation_id(stage)
	var wrote := EarningsService.record_fight(stage, sit_id, claimant,
		ConfigService.get_rewards_cfg(flow_ctx_arg.config_service), flow_ctx_arg.logger, t)
	if wrote and flow_ctx_arg.logger != null:
		flow_ctx_arg.logger.info(t, "economy.earnings.fight", "Won fight added to the packs", {
			"stage_id": flow_ctx_arg.stage_id, "situation_id": sit_id, "claimant": claimant })
	return wrote


## The seam for found items. `finds` = [{ find_id, type_id, kind, grade, quantity }] in find order. `find_id`
## is a non-empty String, stable for the find: the row id `item:<situation_id>:<find_id>` is the exactly-once
## stamp, so a repeat with the same finds in any order writes nothing. A find that `InventoryService.check_entry`
## would reject (or without a `find_id`) is refused: it takes no slot and is never gathered. The pack takes the
## first finds that fit the free pack room (`take_in_order`); a find beyond the room is not gathered and not lost.
## Free room = pack capacity minus held pieces minus the open item rows of the WHOLE save (every Realm and stage,
## `EarningsService.open_item_rows_in_save`). No RNG.
## Returns { taken, left, refused }: `taken`, `left` = lists of `find_id`; `refused` = [{ find_id, reason_key }].
## A `find_id` that appears a second time in one call is refused with `duplicate_find` (the first copy stands).
## Finds cap (D-51): one call per event. Valid finds that already have a row use the cap first, wherever they
## stand in the list; a fresh find that would bring rows plus accepted fresh finds past `FindsRules.cap_for_scale`
## (realm scale of the active Realm) is refused with `over_cap` and logged. So a repeat in any order writes
## nothing. No cap key (test configs) means no cap.
## `take` false: nothing is written and every fresh valid find is `left` (a frozen chooser, D-39).
## `cap_override` (debug only, `PickupEventService` debug options): replaces the realm cap; NO_OVERRIDE keeps it.
## Requests the save when it writes a row.
static func record_found_items(flow_ctx_arg: FlowContext, situation_id: String, finds: Array, t: int,
		take: bool = true, cap_override: int = FindsRules.NO_OVERRIDE) -> Dictionary:
	var out := { "taken": [], "left": [], "refused": [] }
	var stage := RealmService.selected_stage(flow_ctx_arg)
	if stage.is_empty() or situation_id.is_empty():
		return out
	var cfg := ConfigService.get_inventory_cfg(flow_ctx_arg.config_service)
	var cap := cap_override if cap_override != FindsRules.NO_OVERRIDE else FindsRules.cap_for_scale(cfg,
		get_finds_scale(flow_ctx_arg, flow_ctx_arg.config_service))
	var checks: Array = []
	var rowed := {}
	for f_v in finds:
		var fid: String = str((f_v as Dictionary).get("find_id", "")) \
			if f_v is Dictionary and (f_v as Dictionary).get("find_id", null) is String else ""
		var bad := InventoryService.check_entry(cfg, f_v) if f_v is Dictionary else "bad_entry"
		if fid.is_empty():
			bad = "bad_entry"
		checks.append([f_v, fid, bad])
		if bad == "" and EarningsService.has_row(stage, EarningsService.item_id(situation_id, fid)):
			rowed[fid] = true
	var accepted := rowed.size()
	var over := 0
	var fresh: Array = []
	var by_id := {}
	for c in checks:
		var fid: String = c[1]
		var bad: String = c[2]
		if bad == "" and by_id.has(fid):
			bad = "duplicate_find"
		if bad == "" and not rowed.has(fid) and cap != FindsRules.NO_CAP and accepted >= cap:
			bad = "over_cap"
			over += 1
		if bad != "":
			(out["refused"] as Array).append({ "find_id": fid, "reason_key": bad })
		elif not rowed.has(fid):
			accepted += 1
			by_id[fid] = c[0]
			fresh.append({ "find_id": fid })
	if fresh.is_empty() and (out["refused"] as Array).is_empty():
		return out
	var free := InventoryService.pack_free(flow_ctx_arg.save_data, cfg,
		EarningsService.open_item_rows_in_save(flow_ctx_arg.save_data))
	var pick := InventoryService.take_in_order(fresh, free if take else 0)
	for fid_v in pick["taken"]:
		if EarningsService.record_item(stage, situation_id, str(fid_v), by_id[fid_v]):
			(out["taken"] as Array).append(fid_v)
	out["left"] = pick["left"]
	if not (out["taken"] as Array).is_empty():
		flow_ctx_arg.request_save("economy.earnings.items")
	if flow_ctx_arg.logger != null and over > 0:
		flow_ctx_arg.logger.warn(t, "economy.earnings.over_cap", "Finds past the cap refused", {
			"stage_id": flow_ctx_arg.stage_id, "situation_id": situation_id, "cap": cap, "refused": over })
	if flow_ctx_arg.logger != null:
		flow_ctx_arg.logger.info(t, "economy.earnings.items", "Found items added to the packs", {
			"stage_id": flow_ctx_arg.stage_id, "situation_id": situation_id,
			"taken": (out["taken"] as Array).size(), "left": (out["left"] as Array).size(),
			"refused": (out["refused"] as Array).size(), "free": free })
	return out


## The fight row of the situation being fought, or {} when there is none. Read only: a rebuilt final card
## shows the same row as the first build, because it reads the row and not the act of writing it.
static func fight_row(flow_ctx_arg: FlowContext, claimant: bool) -> Dictionary:
	if flow_ctx_arg.active_encounter_objective_index >= 0:
		return {}
	var stage := RealmService.selected_stage(flow_ctx_arg)
	if stage.is_empty():
		return {}
	return EarningsService.row_of(stage, EarningsService.fight_id(last_situation_id(stage), claimant))


## The situation the party engaged last (`explore_map.last_situation_id`), or "". Read only.
static func last_situation_id(stage: Dictionary) -> String:
	var emap_v: Variant = stage.get("explore_map", {})
	return str((emap_v as Dictionary).get("last_situation_id", "")) if emap_v is Dictionary else ""


## D-115: a defeat loses every unsettled row of the active stage's packs (rows kept on defeat stay).
## A completed objective with no row gets its row first, so the safety net cannot add it back later.
## Item rows are lost with their entry marked `defeat`, and every held piece leaves `inventory.pack` with a
## `held_fates` record (D-20), and the path's one-discard mark is cleared. Runs on every defeat. It is
## idempotent: a lost row is not unsettled and the pack is empty, so a repeat marks and removes nothing.
## Returns how many rows were lost (item rows included). The caller requests the save.
## Item report: when any item row or held piece is lost, `encounter_ctx.packs_lost` also holds `items`, a list of
## `EarningsService.report_row` rows (reason `defeat`, no id; item rows first in row order, then held pieces in
## pack order; `source` "gathered"/"held"). If no Ase or Ekwan was lost, `packs_lost` is created with
## `lost_ase` 0 and `lost_ekwan` 0. A defeat with no item keeps `{ lost_ase, lost_ekwan }` exactly.
static func lose_unsettled_packs(flow_ctx_arg: FlowContext, t: int) -> int:
	var stage := RealmService.selected_stage(flow_ctx_arg)
	if stage.is_empty():
		return 0
	EarningsService.ensure_objective_rows(stage, ConfigService.get_rewards_cfg(flow_ctx_arg.config_service),
		flow_ctx_arg.logger, t)
	# Amounts are read before the marks and use the same scale as the leave panel's gathered line.
	var losable := EarningsService.losable(EarningsService.rows_of(stage))
	var sums := EarningsService.sums(losable)
	var fx := get_payout_factors(flow_ctx_arg, flow_ctx_arg.config_service, flow_ctx_arg.logger, t)
	var k: float = float(fx["realm_scale"]) * float(fx["replay_factor"])
	var lost_ase := RewardCalc.round_payout(float(sums["scaled_ase"]) * k)
	var lost_ekwan := RewardCalc.round_payout(float(sums["scaled_ekwan"]) * k)
	var lost_items := 0
	var inv_cfg := ConfigService.get_inventory_cfg(flow_ctx_arg.config_service)
	var item_report: Array = []
	for r_v in losable:
		if EarningsService.is_item_row(r_v):
			for e_v in ((r_v as Dictionary)["items"] as Array):
				if e_v is Dictionary:
					(e_v as Dictionary)["fate"] = "lost"
					(e_v as Dictionary)["reason_key"] = "defeat"
					item_report.append(EarningsService.report_row(e_v as Dictionary, "defeat", "gathered", -1,
						InventoryService.name_of(inv_cfg, str((e_v as Dictionary).get("type_id", "")))))
					lost_items += 1
	var lost := EarningsService.mark_lost(stage)
	InventoryRules.clear_path_marks(stage)
	var held: Array = InventoryService.held_pieces(flow_ctx_arg.save_data)
	var removed := InventoryService.remove_held(flow_ctx_arg.save_data, held.map(func(p): return p["id"]))
	for p_v in removed:
		var p: Dictionary = p_v
		EarningsService.put_held_fate(stage, EarningsService.held_record(p, "defeat", "lost", "defeat"))
		item_report.append(EarningsService.report_row(p, "defeat", "held",
			InventoryService.mark_index_of(inv_cfg, str(p["id"])), InventoryService.name_of(inv_cfg, str(p["type_id"]))))
	if flow_ctx_arg.encounter_ctx != null:
		var packs_lost: Dictionary = {}
		if lost > 0 and (lost_ase > 0 or lost_ekwan > 0):
			packs_lost = { "lost_ase": lost_ase, "lost_ekwan": lost_ekwan }
		# `items` appears only when an item was lost; an item-free defeat keeps the exact old shape.
		if not item_report.is_empty():
			packs_lost["lost_ase"] = lost_ase
			packs_lost["lost_ekwan"] = lost_ekwan
			packs_lost["items"] = item_report
		if not packs_lost.is_empty():
			flow_ctx_arg.encounter_ctx.packs_lost = packs_lost
	if (lost > 0 or not removed.is_empty()) and flow_ctx_arg.logger != null:
		var data := { "stage_id": flow_ctx_arg.stage_id, "rows": lost, "ase": lost_ase, "ekwan": lost_ekwan }
		if lost_items > 0:
			data["items"] = lost_items
		if not removed.is_empty():
			data["held"] = removed.size()
		flow_ctx_arg.logger.info(t, "economy.earnings.lost", "Defeat lost the packs", data)
	return lost


# ────────────────────────────────────────────────────────────────────────────
# Target selection
# ────────────────────────────────────────────────────────────────────────────

func stage_movement_salt(stage: Dictionary) -> String:
	return "%s:%s" % [str(flow_ctx.realm_id), str(stage.get("index", flow_ctx.stage_id))]


# V2-COMBAT-002 Slice 6C: Four-tier fog-of-war target selection routed through
# StagePartyMovementAdapter. The live stage loop no longer depends on
# StageTerrain.nearest_unexplored / next_step ordering.
#
# Priority:
#   Tier 1/2 — one weighted pool (D-28): every DISCOVERED unresolved, unpassed situation,
#             objective or not, scored by directive target_preference inside the adapter's
#             bounded slack. The objective scores target_preference["objective"]. Tag is
#             TIER_OBJECTIVE when the pick is an objective, else TIER_WEIGHTED.
#   Tier 3 — FRONTIER: adapter-selected walkable cell not yet in explored_cells.
#             Returns synthetic { "id": "", "pos": <cell>, "is_frontier": true }.
#   Tier 4 — FRONTIER EXHAUSTED (select_frontier returned {}, i.e. no reachable frontier):
#             Re-offer the nearest unresolved OBJECTIVE including passed ones — so the stage
#             remains completable when all optional nodes were skipped. A fight carrying
#             `retreat_pass_turn` (a chosen retreat from a normal fight, D-109, or a standoff on any
#             fight, D-116) is re-offered here only on a later turn.
#             Other passed non-objective nodes are NEVER re-offered (player dismissed them on purpose).
#             If nothing qualifies, returns {} (nothing left; party parks).
#
# No directive ID may be named here. All behaviour comes from reading directive fields.
#
# `retreat_pass_turn` fights are re-offered in Tier 4 only on a later turn than the retreat or standoff.
# stage.ignore_situation sets no such field.
func find_explore_target(
	explore_map: Dictionary,
	directive: Dictionary,
	walkable: Dictionary,
	explored_cells: Dictionary,
	stage: Dictionary,
	bend: Dictionary = {},
	region_costs: Dictionary = {}
) -> Dictionary:
	var sits_v: Variant = explore_map.get("situations", [])
	var situations: Array = sits_v if sits_v is Array else []
	var party_pos_v: Variant = explore_map.get("party_pos", { "col": 0, "row": 0 })
	var party_pos: Dictionary = party_pos_v if party_pos_v is Dictionary else { "col": 0, "row": 0 }
	# `region_costs`: stage_reachable_costs(party_pos, walkable), shared by a caller that picks many times from one cell.
	var dist_from_party: Dictionary = region_costs if not region_costs.is_empty() else stage_reachable_costs(party_pos, walkable)
	var category_map := ConfigService.get_situation_category_cfg(config_service)
	var slack_config := ConfigService.get_movement_slack_cfg(config_service)

	var target_pref_v: Variant = directive.get("target_preference", {})
	var target_pref: Dictionary = target_pref_v if target_pref_v is Dictionary else {}

	var pool_candidates: Array = []
	for sit_v in situations:
		var sit: Dictionary = sit_v if sit_v is Dictionary else {}
		if bool(sit.get("resolved", false)):
			continue
		if not bool(sit.get("revealed", false)):
			continue  # undiscovered — fog; not targetable
		if bool(sit.get("passed", false)):
			continue  # player skipped it; objectives and retreat-passed fights return in Tier 4
		pool_candidates.append(sit)
	var best_sit := StagePartyMovementAdapterScript.select_objective_target(
		pool_candidates, dist_from_party, target_pref, category_map, slack_config, bend
	)
	if not best_sit.is_empty():
		best_sit["_movement_tier"] = (
			StagePartyMovementAdapterScript.TIER_OBJECTIVE if bool(best_sit.get("is_objective", false))
			else StagePartyMovementAdapterScript.TIER_WEIGHTED
		)
		best_sit["is_frontier"] = false
		return best_sit

	# ---- Tier 3: frontier — adapter-selected unexplored cell ----
	var frontier_candidates: Array = []
	for key_value: Variant in walkable.keys():
		var key := str(key_value)
		if explored_cells.has(key):
			continue
		var parts := key.split(",", false)
		if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
			continue
		frontier_candidates.append({ "col": int(parts[0]), "row": int(parts[1]) })
	var frontier_cell := StagePartyMovementAdapterScript.select_frontier(
		frontier_candidates,
		party_pos,
		stage_party_heading(explore_map),
		walkable,
		stage_movement_salt(stage),
		dist_from_party
	)
	if not frontier_cell.is_empty():
		return {
			"id": "",
			"pos": frontier_cell,
			"is_frontier": true,
			"_movement_tier": StagePartyMovementAdapterScript.TIER_FRONTIER,
		}

	# ---- Tier 4: frontier exhausted — re-offer nearest unresolved OBJECTIVE (including passed) ----
	# The whole reachable map is explored. If the player had previously passed an objective,
	# the stage cannot be completed until they engage it — re-offer it here so the stage stays
	# completable. Only retreat-passed fights (when due) return besides objectives.
	var tier4_candidates: Array = []
	for sit_v in situations:
		var sit: Dictionary = sit_v if sit_v is Dictionary else {}
		if bool(sit.get("resolved", false)):
			continue
		if sit.has("retreat_pass_turn"):
			if not _retreat_passed_due(sit, explore_map):
				continue  # a retreated or stood-off fight waits for a later turn
		elif not bool(sit.get("is_objective", false)):
			continue  # ignored non-objective nodes stay skipped
		if not bool(sit.get("revealed", false)):
			continue  # still fog — cannot target
		tier4_candidates.append(sit)
	var best_obj4_sit := StagePartyMovementAdapterScript.select_objective_target(
		tier4_candidates, dist_from_party, {}, category_map, slack_config
	)
	if not best_obj4_sit.is_empty():
		best_obj4_sit["_movement_tier"] = StagePartyMovementAdapterScript.TIER_PASSED_FIGHT
		best_obj4_sit["is_frontier"] = false
		return best_obj4_sit

	# Nothing left — whole map explored and nothing actionable remains (or all situations resolved).
	return {}


# ────────────────────────────────────────────────────────────────────────────
# Objective / situation resolution (mutates save_data, requests a save)
# ────────────────────────────────────────────────────────────────────────────

static func _retreat_passed_due(sit: Dictionary, explore_map: Dictionary) -> bool:
	return sit.has("retreat_pass_turn") \
		and int(explore_map.get("turn_count", 0)) > int(sit["retreat_pass_turn"])


## True when an unresolved, revealed fight passed by a retreat is waiting for a later turn.
## advance_turn uses it to let the turn counter move while the party has no other target.
static func has_retreat_pass_waiting(explore_map: Dictionary) -> bool:
	var sits_v: Variant = explore_map.get("situations", [])
	for sit_v in (sits_v if sits_v is Array else []):
		var sit: Dictionary = sit_v if sit_v is Dictionary else {}
		if bool(sit.get("resolved", false)) or not bool(sit.get("revealed", false)):
			continue
		if sit.has("retreat_pass_turn") and not _retreat_passed_due(sit, explore_map):
			return true
	return false


## D-109: the roll key of the next combat retreat, built from saved numbers only. Counts the attempt on
## the stage record before the roll; the caller must request a save in the same dispatch.
static func next_retreat_roll_key(flow_ctx_arg: FlowContext, encounter_id: String) -> String:
	var stage := RealmService.selected_stage(flow_ctx_arg)
	var map_v: Variant = stage.get("explore_map", {})
	var turn := int((map_v as Dictionary).get("turn_count", 0)) if map_v is Dictionary else 0
	var attempt := int(stage.get("retreat_attempts", 0))
	if not stage.is_empty():
		stage["retreat_attempts"] = attempt + 1
		RealmService.write_stage_back(flow_ctx_arg, stage)
	var run_count := int(RealmService.get_active(flow_ctx_arg).get("run_count", 0))
	return "encounter.retreat.%s.%d.%d.%d" % [encounter_id, run_count, turn, attempt]


## D-106: a successful combat retreat costs one turn and returns the party to the path.
## A normal fight is marked passed, as stage.ignore_situation does, and gets `retreat_pass_turn` so Tier 4
## of find_explore_target offers it again on a later turn (ignore_situation sets no marker: never again).
## An objective fight (objective_index >= 0) stays open: FlowStageExploreState offers it again on entry.
## Caller reads objective_index before the encounter state exits. Returns { situation_id, can_reenter, returns }.
## `standoff` (a stalemate, D-116): objective and normal fights alike get `passed` and `retreat_pass_turn`,
## so neither returns at once, and the situation's saved `standoff_count` rises. Returns it too.
static func apply_retreat_return(flow_ctx_arg: FlowContext, objective_index: int, t: int,
		standoff: bool = false) -> Dictionary:
	var out := { "situation_id": "", "can_reenter": false, "returns": false }
	var stage := RealmService.selected_stage(flow_ctx_arg)
	var map_v: Variant = stage.get("explore_map", {})
	if not (map_v is Dictionary) or (map_v as Dictionary).is_empty():
		return out
	var explore_map: Dictionary = map_v
	explore_map["turn_count"] = int(explore_map.get("turn_count", 0)) + 1
	var sit_id := str(explore_map.get("last_situation_id", ""))
	var sits_v: Variant = explore_map.get("situations", [])
	for s_v in (sits_v if sits_v is Array else []):
		if not (s_v is Dictionary) or str((s_v as Dictionary).get("id", "")) != sit_id or sit_id.is_empty():
			continue
		out["situation_id"] = sit_id
		if objective_index >= 0 and not standoff:
			explore_map["retreat_reoffer_id"] = sit_id
			out["can_reenter"] = true
		else:
			(s_v as Dictionary)["passed"] = true
			(s_v as Dictionary)["retreat_pass_turn"] = int(explore_map["turn_count"])
		# `returns`: find_explore_target can offer this fight again (Tier 4). A resolved situation
		# (the hostile Claimant, resolved before the fight) never returns.
		out["returns"] = out["can_reenter"] or (not bool((s_v as Dictionary).get("resolved", false))
			and bool((s_v as Dictionary).get("revealed", false)) and (s_v as Dictionary).has("retreat_pass_turn"))
		if standoff:
			out["standoff_count"] = int((s_v as Dictionary).get("standoff_count", 0)) + 1
			(s_v as Dictionary)["standoff_count"] = out["standoff_count"]
		break
	stage["explore_map"] = explore_map
	RealmService.write_stage_back(flow_ctx_arg, stage)
	if flow_ctx_arg.logger != null:
		flow_ctx_arg.logger.debug(t, "stage.retreat_return", "Retreat costs a turn; party goes back to the path", {
			"stage_id": flow_ctx_arg.stage_id, "situation_id": sit_id,
			"can_reenter": out["can_reenter"], "turn_count": int(explore_map["turn_count"]),
		})
	return out


# V2-STAGE-002: Mark stage.objectives[objective_index].completed = true in save_data.
# Called after a good charge contact; combat victory marks it in resolve_combat_situation_and_objective.
func mark_stage_objective_completed(objective_index: int, t: int) -> void:
	if objective_index < 0:
		return
	var stage := RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		return
	var objs_v: Variant = stage.get("objectives", [])
	if not (objs_v is Array):
		return
	var objs: Array = objs_v
	if objective_index < objs.size() and objs[objective_index] is Dictionary:
		objs[objective_index]["completed"] = true
		stage["objectives"] = objs
		EarningsService.record_objective(stage, objective_index, ConfigService.get_rewards_cfg(config_service), logger, t)
		RealmService.write_stage_back(flow_ctx, stage)
		flow_ctx.request_save("stage.objective.completed")
		logger.debug(t, "stage.objective.completed", "Stage objective marked completed", {
			"stage_id":        flow_ctx.stage_id,
			"objective_index": objective_index,
		})


# V2-STAGE-002: On combat victory, mark the situation resolved AND the objective completed
# in one operation. Called from _end_round() before build_final_snapshot() so that:
# (a) objectives_remaining is accurate in the resolve snapshot, and
# (b) if the player returns to stage_explore, the situation is already resolved and will
#     not be re-targeted by advance_turn.
# Also called from FlowRuntime._apply_victory_return_to_explore() (the non-final-objective
# victory path), which used to carry its own drifted copy of this body — see the file header
# for every difference and the parameter that expresses it.
func resolve_combat_situation_and_objective(
	t: int,
	skip_if_already_resolved: bool,
	commit_only_when_modified: bool,
	log_type: String,
	log_message: String,
	log_objective_index: bool
) -> void:
	if flow_ctx.stage_id.is_empty():
		return
	var stage := RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		return
	var map_v: Variant = stage.get("explore_map", {})
	var vmap: Dictionary = map_v if map_v is Dictionary else {}
	var vsit_id := str(vmap.get("last_situation_id", ""))
	if vsit_id.is_empty():
		return
	var vsits_v: Variant = vmap.get("situations", [])
	# A non-Array situations list yields an empty scan, and commit_only_when_modified then
	# returns without touching anything.
	var vsits: Array = vsits_v if vsits_v is Array else []

	var modified := false
	var matched_objective_index := -1

	for _vi in range(vsits.size()):
		var _vsv: Variant = vsits[_vi]
		if not (_vsv is Dictionary):
			continue
		if str((_vsv as Dictionary).get("id", "")) != vsit_id:
			continue
		var _vs: Dictionary = _vsv
		if skip_if_already_resolved and bool(_vs.get("resolved", false)):
			break  # Already resolved (e.g. _handle_complete_stage ran first) — no-op
		_vs["resolved"] = true
		_vs["revealed"]  = true
		vsits[_vi] = _vs
		if bool(_vs.get("is_objective", false)):
			vmap["objectives_found"] = int(vmap.get("objectives_found", 0)) + 1
			# Mark the objective completed
			var _vobj_idx := int(_vs.get("objective_index", -1))
			if _vobj_idx >= 0:
				var _vstage_objs_v: Variant = stage.get("objectives", [])
				if _vstage_objs_v is Array:
					var _vstage_objs: Array = _vstage_objs_v
					if _vobj_idx < _vstage_objs.size() and _vstage_objs[_vobj_idx] is Dictionary:
						_vstage_objs[_vobj_idx]["completed"] = true
						EarningsService.record_objective(stage, _vobj_idx, ConfigService.get_rewards_cfg(config_service), logger, t)
					stage["objectives"] = _vstage_objs
		modified = true
		matched_objective_index = int(_vs.get("objective_index", -1))
		break

	if commit_only_when_modified and not modified:
		return

	vmap["situations"] = vsits
	stage["explore_map"] = vmap
	RealmService.write_stage_back(flow_ctx, stage)
	flow_ctx.request_save("stage.combat_resolved")
	var log_data: Dictionary = {
		"stage_id":     flow_ctx.stage_id,
		"situation_id": vsit_id,
	}
	if log_objective_index:
		log_data["objective_index"] = matched_objective_index
	logger.info(t, log_type, log_message, log_data)
