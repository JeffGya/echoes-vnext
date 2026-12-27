# res://core/realms/StageExploreTurnService.gd
# V2-INFRA-003 Phase 5 Slice E: the stage.advance_turn PROCEDURE BODY, split out of
# core/realms/ActiveStageService.gd (see that file's header for the Slice A contract
# and location reasoning, which this file inherits unchanged).
#
# CONTRACT (identical to ActiveStageService's):
#   - Typed RefCounted. Explicit typed dependencies passed at construction — no autoloads,
#     no service locator, no reaching back into FlowRuntime.
#   - Never calls SaveService directly — requests saves via flow_ctx.request_save(reason).
#   - No UI or scene-tree reference. No flow_machine reference — this class does not (and
#     structurally cannot) transition state or rebuild a snapshot.
#   - Same constructor signature (flow_ctx, config_service, logger) as every sibling service
#     in this extraction family, so a caller swaps one factory line for another.
#
# LOCATION — core/realms/, for exactly the reason Slice A gave: every domain class this body
# operates on (StageExploreModel, StageTerrain, SituationModel) lives here, and core/realms/
# already holds FlowContext-aware services (RealmService, ContactConversationService,
# ActiveStageService).
#
# WHY advance_turn IS ALONE HERE. The three procedure bodies Slice D parked on
# ActiveStageService do not form one group. advance_turn is the MOVEMENT/FOG/TURN
# body: it reads the directive, walks the party, lifts fog, sweeps discovery and queues an
# engagement popup. engage_situation and resolve_situation_choice are the SITUATION bodies:
# they mutate one situation, apply emotion deltas, and return the same "resolved" verdict
# shape through one VentureController code path. Keeping all three together would have left a
# ~810-line file — the guard this slice exists to clear. They are split on that seam, not on a
# line count: this file shares nothing with SituationEngagementService except the constructor.
#
# WHAT IT REACHES ACROSS THE FILE BOUNDARY FOR. The map/geometry helpers stay on
# ActiveStageService (they have callers beyond this body and are its own domain):
# stage_integer_cell / explore_walkable / lift_fog_at_cell / situation_blocks_step are static
# and called as ActiveStageService.<name>(). find_explore_target is an INSTANCE method
# (it reads flow_ctx.realm_id through stage_movement_salt and config_service through the
# category/slack getters), so this body builds ONE ActiveStageService up front and
# reuses it — a new instance per loop iteration would be waste in a loop that is already a
# known performance hazard. Nothing is duplicated and no lookalike API is substituted
# (AGENTS.md #19).
#
# DETERMINISM. Nothing here draws RNG directly. The escape-roll pair is unchanged: the
# turn_count INCREMENT lives in this function (after target selection, before any movement)
# and the READ lives in VentureController.handle_return_home(). Their relative order is
# untouched by this split. See the advance_turn() docstring below.

class_name StageExploreTurnService
extends RefCounted

const FlowStageExploreStateScript      := preload("res://core/state/flow/states/venture/FlowStageExploreState.gd")
const MovementPathServiceScript        := preload("res://core/movement/MovementPathService.gd")
const StagePartyMovementAdapterScript  := preload("res://core/movement/StagePartyMovementAdapter.gd")
const StageExposureMapScript           := preload("res://core/movement/StageExposureMap.gd")
const StagePartyStanceScript           := preload("res://core/movement/StagePartyStance.gd")
const StageStopPolicyScript            := preload("res://core/movement/StageStopPolicy.gd")
const StageHazardServiceScript         := preload("res://core/realms/StageHazardService.gd")
const StageBondInterruptScript         := preload("res://core/realms/StageBondInterrupt.gd")
const StageBarksScript                 := preload("res://core/realms/StageBarks.gd")

var flow_ctx: FlowContext
var config_service: ConfigService
var logger: StructuredLogger
# The one MovementResult of the latest advance_turn. {} when no leg produced an intent.
# Internal: not in the snapshot, not in the save.
var last_result: Dictionary = {}


func _init(_flow_ctx: FlowContext, _config_service: ConfigService, _logger: StructuredLogger) -> void:
	flow_ctx = _flow_ctx
	config_service = _config_service
	logger = _logger


# ═══════════════════════════════════════════════════════════════════════════
# V2-INFRA-003 Phase 5 Slice D — the long procedural bodies of the four biggest
# venture actions.
#
# WHY THEY ARE HERE AND NOT ON VentureController. A controller routes an action, applies
# domain calls and returns a FlowActionOutcome; it does not hold long procedural bodies
# (the slice brief's hard size requirement, and the reason Slice A built this service
# "specifically so the heavy explore-turn work has a home"). Each function below is the
# pre-extraction handler body MINUS its snapshot/transition tail; it returns a plain verdict
# that VentureController translates into a FlowActionOutcome. Nothing here holds
# flow_machine, so none of them can publish a snapshot or transition by itself.
#
# Saves are requested with flow_ctx.request_save(reason) at the ORIGINAL point in the body,
# never deferred onto the outcome — _apply_action_outcome() applies save_reasons AFTER the
# transition, which would reorder the "|"-joined save_request_reason string.
# ═══════════════════════════════════════════════════════════════════════════#
# V2-INFRA-003 Phase 5 Slice E — SPLIT, NOT MOVED. This body was extracted verbatim from
# core/realms/ActiveStageService.gd, which had grown to 1,461 lines (Slice D moved
# VentureController's heavy procedure bodies there to meet the controller's size budget, and
# the size problem simply moved with them). No behaviour changed in this slice: the split is
# by the seams the Slice D banner ABOVE already describes, which is why that banner is
# reproduced verbatim in both files the bodies split into — it is the contract for each of
# them, not a note about a file. See core/realms/ActiveStageService.gd's header for
# the full inventory of what left it and where each piece went.


## Builds a fresh NarrativeVoiceService, mirroring FlowRuntime._voice_service(). Per-call
## construction (cheap RefCounted, always correct if flow_ctx is replaced).
func _voice_service() -> NarrativeVoiceService:
	return NarrativeVoiceService.new(flow_ctx, config_service, logger)


## One stance per Advance. Echoes are the saved party views; bonds are the real save bonds (D-26).
func _build_stance(directive: Dictionary, echoes: Array = [], stance_cfg: Dictionary = {}) -> Dictionary:
	return StagePartyStanceScript.build(
		echoes if not echoes.is_empty() else read_party_echoes(), directive,
		stance_cfg if not stance_cfg.is_empty() else ConfigService.get_party_stance_cfg(config_service))


## The current party as `read_echo` dicts (shared by the Advance stance and the return-home escape bend).
func read_party_echoes() -> Array:
	var cfg_data: Dictionary = {}
	if config_service != null:
		var data_v: Variant = config_service.get_balance().get("data", {})
		cfg_data = data_v if data_v is Dictionary else {}
	return StagePartyStanceScript.read_party(flow_ctx.save_data, cfg_data)


func get_last_result() -> Dictionary:
	return last_result


## The body of FlowRuntime._handle_stage_advance_turn(), moved verbatim minus its four
## snapshot tails. Returns a status the caller maps to an outcome:
##   "no_stage"      — no active stage           → rebuild + refresh
##   "not_exploring" — party not exploring       → BARE refresh (no rebuild) — the one path
##                     that needs FlowActionOutcome.refresh_outcome()
##   "bond_pending"  — a bond stop waits         → BARE refresh, nothing written
##   "no_target"     — nothing left to explore   → rebuild + refresh
##   "advanced"      — a turn was consumed       → rebuild + refresh
##
## DETERMINISM: `explore_map["turn_count"] += 1` below is the INCREMENT half of the escape-roll
## pair. The READ half is in VentureController.handle_return_home()
## ("stage.escape.%s.%d" % [stage_id, turn_count]). Their relative order is unchanged by this
## extraction — the increment still happens only inside this function, after target selection
## and before any movement.
##
## `directive_service` is a parameter rather than a constructor dependency so the directive is
## resolved at exactly the pre-extraction point: AFTER the no-stage and not-exploring guards.
func advance_turn(directive_service: DirectiveService, t: int) -> String:
	last_result = {}
	var stage := RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		logger.debug(t, "stage.advance.no_stage", "advance_turn: no active stage", {})
		return "no_stage"

	var map_v: Variant = stage.get("explore_map", {})
	var explore_map: Dictionary = map_v if map_v is Dictionary else {}

	if str(explore_map.get("party_state", "")) != StageExploreModel.STATE_EXPLORING:
		logger.debug(t, "stage.advance.not_exploring", "advance_turn: party not in exploring state", {
			"party_state": explore_map.get("party_state", "")
		})
		return "not_exploring"

	# D-42: dispatch does not enforce a disabled slot, so the handler refuses before any write or bond read.
	if explore_map.has(StageBondInterruptScript.PENDING_KEY):
		logger.debug(t, "stage.advance.bond_pending", "advance_turn: a bond stop waits for an answer", {})
		return "bond_pending"

	# A card bark lasts until the next accepted Advance; a refused one (above) keeps it.
	StageBarksScript.clear_card_barks(explore_map)
	explore_map["hazard_beats"] = []
	explore_map["hazard_damage"] = []

	# V2-STAGE-004-P2: resolve directive once for this turn
	var directive := directive_service.get_active_directive()
	# V2-STAGE-004 Phase 2.5: reveal_radius replaces passive_reveal_radius as the primary fog lever.
	# Both directives always reveal (radius is the differentiator — Scout wide, Seek narrow).
	var reveal_radius := int(directive.get("reveal_radius", directive.get("passive_reveal_radius", 2)))

	# V2-STAGE-004-P2: build walkable set once (supports both terrain maps and legacy saves)
	var walkable := ActiveStageService.explore_walkable(explore_map)
	# JSON-decoded save coordinates are floats; canonicalize only at this live
	# boundary so shared path validation continues to require integer cells.
	explore_map["party_pos"] = ActiveStageService.stage_integer_cell(explore_map.get("party_pos", {}))

	# V2-STAGE-004 Phase 2.5: load durable explored_cells set (fog state).
	var explored_cells_v: Variant = explore_map.get("explored_cells", {})
	var explored_cells: Dictionary = explored_cells_v if explored_cells_v is Dictionary else {}

	# V2-STAGE-004 Phase 2.5 (Finding 2): entry-fog seed delegated to the shared static helper.
	# Idempotent (empty-guard inside); no-op when already seeded by _reset_session_state.
	# Passing precise_intel_bias from the resolved directive keeps intel quality consistent.
	var _adv_precise_bias := int(directive.get("precise_intel_bias", 0))
	var _adv_realm_seed   := int(flow_ctx.save_data.get("realms", {}).get(flow_ctx.realm_id, {}).get("seed", 0))
	FlowStageExploreStateScript.seed_entry_fog_if_needed(
		explore_map, walkable, reveal_radius, _adv_precise_bias, _adv_realm_seed,
		flow_ctx.stage_id, logger, t
	)
	# Re-read explored_cells after the seed (may have been populated by the helper above).
	var _ec_post_v: Variant = explore_map.get("explored_cells", {})
	explored_cells = _ec_post_v if _ec_post_v is Dictionary else {}

	# V2-COMBAT-002 Slice 6C: target selection is now routed through the stage
	# party adapter. It uses shared MovementPathService reachability, continuity
	# heading, and a stable stage-identity salt.
	# V2-INFRA-003 Phase 5 Slice E: find_explore_target() is an instance method that stayed on
	# ActiveStageService (see this file's header). Built ONCE here and reused by the
	# movement loop below — the constructor only assigns three fields and writes nothing.
	var _session := ActiveStageService.new(flow_ctx, config_service, logger)
	var stance_cfg := ConfigService.get_party_stance_cfg(config_service)
	var echoes := read_party_echoes()
	var stance := _build_stance(directive, echoes, stance_cfg)
	var bend: Dictionary = stance["category_bend"]
	# One reachable region from the start cell: the first pick, the naming and the first in-loop pick share it.
	var start_region := ActiveStageService.stage_reachable_costs(explore_map["party_pos"], walkable)
	var target := _session.find_explore_target(explore_map, directive, walkable, explored_cells, stage, bend, start_region)

	if target.is_empty():
		# A retreat-passed fight only becomes due on a later turn. With no other target the counter
		# would never move, so the party spends this turn parked.
		if ActiveStageService.has_retreat_pass_waiting(explore_map):
			explore_map["turn_count"] = int(explore_map.get("turn_count", 0)) + 1
			stage["explore_map"] = explore_map
			RealmService.write_stage_back(flow_ctx, stage)
			flow_ctx.request_save("stage.advance_turn.parked")
		# All walkable cells explored and no discovered unresolved situations — nothing left.
		logger.debug(t, "stage.advance.no_target", "advance_turn: no target found (all explored, all resolved)", {})
		return "no_target"

	# Who decided the first plan. Read-only dry runs, so it runs before any write below.
	var counterfactual := StageCounterfactualService.new(flow_ctx, config_service, logger)
	var why: Dictionary = counterfactual.name_deciders(directive, t, start_region)
	var first_is_frontier := bool(target.get("is_frontier", false))

	# One explore-turn consumed per Advance call
	explore_map["turn_count"] = int(explore_map.get("turn_count", 0)) + 1

	var target_pos_v: Variant = target.get("pos", { "col": 0, "row": 0 })
	var target_pos: Dictionary = ActiveStageService.stage_integer_cell(target_pos_v)
	var is_frontier := bool(target.get("is_frontier", false))
	var target_sit_id := str(target.get("id", ""))
	var target_tier := int(target.get("_movement_tier", StagePartyMovementAdapterScript.TIER_FRONTIER))

	# Capture pre-advance party position as the first entry in the traveled path.
	var _pre_move: Dictionary = ActiveStageService.stage_integer_cell(explore_map.get("party_pos", {}))
	explore_map["party_pos"] = _pre_move.duplicate()
	var _origin_cell: Dictionary = {
		"col": int(_pre_move.get("col", 0)),
		"row": int(_pre_move.get("row", 0)),
	}

	# V2-STAGE-004 Phase 2.5 / P5: ALWAYS-ON fog lift, now applied PER STEP inside the
	# loop (replaces the old post-loop batch). Lift the starting cell first so the
	# zero-step case still reveals the entry vicinity (idempotent when already explored).
	# Both directives lift fog; reveal_radius is the lever (Scout wide, Seek narrow).
	ActiveStageService.lift_fog_at_cell(_pre_move, reveal_radius, walkable, explored_cells)
	var hazard_cfg := ConfigService.get_stage_hazards_cfg(config_service)
	var look_cfg: Dictionary = hazard_cfg.duplicate()
	look_cfg["stop_short"] = (ConfigService.get_balance_data(config_service).get("actor", {}) as Dictionary).get("stop_short", {})
	var look_party := StageHazardServiceScript.build_party(echoes, SanctumService.get_party_actors_static(flow_ctx.save_data))
	var directive_look := {"stop_willingness": float((stance["dials"] as Dictionary)["stop_willingness"])}
	var stage_index := int(stage.get("index", RealmService.stage_index_from_id(flow_ctx.stage_id)))
	# Step 0: the origin look, at the current distance.
	StageHazardServiceScript.reveal_step(explore_map, reveal_radius, _pre_move, 0, look_party, directive_look, look_cfg, _adv_realm_seed, stage_index)

	var stepped: Array = []
	var steps := 0
	var effective_steps := int(stance["effective_steps"])
	var commitment_depth := int(stance["commitment_depth"])
	# The tending Advance after a rescue (D-43): no step, so the bond cooldown does not count it; turn_count rose above.
	if StageBondInterruptScript.take_tending(explore_map):
		commitment_depth = 0
	var profile := StagePartyMovementAdapterScript.build_profile(directive, effective_steps)
	# Price map: hostile, known hazard and bridge exposure, max-merged. Fixed for the Advance.
	var exposure_cfg_v: Variant = stance_cfg.get("exposure", {})
	var exposure_cfg: Dictionary = exposure_cfg_v if exposure_cfg_v is Dictionary else {}
	var category_map := ConfigService.get_situation_category_cfg(config_service)
	var tolerance := float((stance["dials"] as Dictionary)["exposure_tolerance"])
	var hostile_exposure := StageExposureMapScript.build(explore_map, category_map, exposure_cfg)
	var exposure := StageExposureMapScript.price_map(explore_map, category_map, exposure_cfg, hazard_cfg)
	var pause_exposure := hostile_exposure
	var pause_exposure_target := ""
	var terrain_costs := StageExposureMapScript.to_terrain_costs(exposure, tolerance, int(StageExposureMapScript.cfg_num(exposure_cfg, "price_scale")))
	# Stop knobs (design 3a). A Directive with no profile has no stop_willingness and lists no
	# stop kinds: no find stops it.
	var stop_cfg_v: Variant = stance_cfg.get("stop", {})
	var stop_cfg: Dictionary = stop_cfg_v if stop_cfg_v is Dictionary else {}
	var profiles_v: Variant = stance_cfg.get("directive_profile", {})
	var profile_v: Variant = (profiles_v as Dictionary).get(str(directive.get("id", "")), {}) if profiles_v is Dictionary else {}
	var stop_profile: Dictionary = profile_v if profile_v is Dictionary else {}
	var reveal_kinds_v: Variant = stop_profile.get("reveal_stop_kinds", [])
	var reveal_kinds: Array = reveal_kinds_v if reveal_kinds_v is Array else []
	var weights_v: Variant = directive.get("target_preference", {})
	var weights: Dictionary = weights_v if weights_v is Dictionary else {}
	var stop_willingness := float((stance["dials"] as Dictionary)["stop_willingness"])
	var width_sum := 0.0
	for e in echoes:
		width_sum += float((e as Dictionary).get("width", 0.0))
	var party_width := width_sum / maxf(echoes.size(), 1)
	var reveal_kind := ""
	var at_target := false
	var first_detour_refused := false
	var route_character := ""
	var first_goal: Dictionary = {}
	var first_intent: Dictionary = {}
	var first_target_id := ""
	var final_reason := ""
	var _heading_origin_v: Variant = explore_map.get("last_traveled_origin", {})
	var _heading_origin: Dictionary = _heading_origin_v if _heading_origin_v is Dictionary else {}
	var combat_hazard_cfg: Variant = (((ConfigService.get_balance_data(config_service).get("combat", {}) as Dictionary).get("movement", {}) as Dictionary).get("hazards", {}))
	var hazard_fx := {
		"hazard_cfg": hazard_cfg, "move_cfg": combat_hazard_cfg, "walkable": walkable,
		"bounds": {"w": int(explore_map.get("width", 0)), "h": int(explore_map.get("height", 0))},
		"ledger": MovementHazardService.new_ledger(), "save_data": flow_ctx.save_data,
		"bands": ConfigService.get_maturity_expression_band_by_standing(config_service), "logger": logger, "t": t,
		"realm_seed": _adv_realm_seed, "stage_index": stage_index, "turn": int(explore_map.get("turn_count", 0)),
		"explored": explored_cells,
		# D-90 gate: no ambush in the prologue, nor in stage index 0 of the player's first real realm (run_index 0).
		"ambush_allowed": StageHazardServiceScript.ambush_allowed(flow_ctx.realm_id, int(RealmService.get_active(flow_ctx).get("run_index", 0)), stage_index),
	}
	var hazard_note := ""
	var slip_cell: Dictionary = {}
	while steps < commitment_depth:
		var here: Dictionary = ActiveStageService.stage_integer_cell(explore_map.get("party_pos", {}))
		explore_map["party_pos"] = here.duplicate()
		explore_map["last_traveled_origin"] = _heading_origin.duplicate(true)
		target = _session.find_explore_target(explore_map, directive, walkable, explored_cells, stage, bend,
			start_region if steps == 0 else {})
		if target.is_empty():
			break
		target_pos_v = target.get("pos", { "col": 0, "row": 0 })
		target_pos = ActiveStageService.stage_integer_cell(target_pos_v)
		is_frontier = bool(target.get("is_frontier", false))
		target_sit_id = str(target.get("id", ""))
		target_tier = int(target.get("_movement_tier", StagePartyMovementAdapterScript.TIER_FRONTIER))
		if first_intent.is_empty():
			first_target_id = target_sit_id
		if int(here.get("col", 0)) == int(target_pos.get("col", 0)) \
				and int(here.get("row", 0)) == int(target_pos.get("row", 0)):
			break

		var is_first_leg := first_intent.is_empty()
		var goal := first_goal
		if is_first_leg:
			goal = StagePartyMovementAdapterScript.build_goal(explore_map, target, target_tier, walkable)
		var route := MovementPathServiceScript.shortest_path(here, target_pos, walkable, terrain_costs, {}, {})
		if not terrain_costs.is_empty() and bool(route.get("reachable", false)):
			var plain := MovementPathServiceScript.shortest_path(here, target_pos, walkable, {}, {}, {})
			if not StageExposureMapScript.detour_within_slack(
					(route.get("path", []) as Array).size(), (plain.get("path", []) as Array).size(),
					ConfigService.get_movement_slack_cfg(config_service)):
				route = plain
				if is_first_leg:
					first_detour_refused = true
			elif is_first_leg and not is_frontier:
				route_character = "skirted" if route.get("path", []) != plain.get("path", []) else "direct"
		if not bool(route.get("reachable", false)):
			if is_first_leg:
				first_goal = goal
				first_intent = StagePartyMovementAdapterScript.build_intent(profile, goal, [], here)
			final_reason = "no_route"
			break

		var route_path_v: Variant = route.get("path", [])
		var route_path: Array = route_path_v if route_path_v is Array else []
		if route_path.is_empty():
			break

		if is_first_leg:
			first_goal = goal
			first_intent = StagePartyMovementAdapterScript.build_intent(profile, goal, route_path, here)
			if first_intent.is_empty():
				break

		var nxt_v: Variant = route_path[0]
		var nxt: Dictionary = nxt_v if nxt_v is Dictionary else {}
		if nxt.is_empty():
			break
		if int(nxt.get("col", 0)) == int(here.get("col", 0)) \
				and int(nxt.get("row", 0)) == int(here.get("row", 0)):
			break
		var step_reaches_target := int(nxt.get("col", 0)) == int(target_pos.get("col", 0)) \
			and int(nxt.get("row", 0)) == int(target_pos.get("row", 0))
		nxt = ActiveStageService.stage_integer_cell(nxt)
		# Pause before a highly exposed cell. Never on the first step (an Advance always moves). The
		# hostile the party walks to is not a source: only exposure the party did not choose pauses.
		if pause_exposure_target != target_sit_id:
			pause_exposure_target = target_sit_id
			pause_exposure = StageExposureMapScript.build(explore_map, category_map, exposure_cfg, target_sit_id)
		if steps > 0 and StageStopPolicyScript.exposure_pause(
				float(pause_exposure.get("%d,%d" % [int(nxt["col"]), int(nxt["row"])], 0.0)), tolerance,
				stop_willingness, StageExposureMapScript.cfg_num(exposure_cfg, "pause_trigger")):
			reveal_kind = "paused_to_read"
			final_reason = "interrupted"
			break
		# Held up before a known hazard (D-18): once per hazard, never on the first step, no Directive gate.
		var hazard_value := float(StageExposureMapScript.hazard_exposure(explore_map, hazard_cfg).get("%d,%d" % [int(nxt["col"]), int(nxt["row"])], 0.0))
		if steps > 0 and hazard_value > 0.0:
			var guard_key := "terrain:" + StageHazardServiceScript.stop_source_id(explore_map.get("known_hazards", []), hazard_cfg, int(nxt["col"]), int(nxt["row"]))
			var seen_v: Variant = explore_map.get("stop_events_seen", {})
			var seen: Dictionary = seen_v if seen_v is Dictionary else {}
			var hazard_stop_cfg_v: Variant = hazard_cfg.get("stop", {})
			var hazard_stop_cfg: Dictionary = hazard_stop_cfg_v if hazard_stop_cfg_v is Dictionary else {}
			if guard_key != "terrain:" and not seen.has(guard_key) and StageStopPolicyScript.hazard_stop(
					hazard_value, tolerance, stop_willingness, StageExposureMapScript.cfg_num(hazard_stop_cfg, "pause_trigger")):
				seen[guard_key] = true
				explore_map["stop_events_seen"] = seen
				reveal_kind = "held_up"
				final_reason = "interrupted"
				break
		_heading_origin = {
			"col": int(here.get("col", 0)),
			"row": int(here.get("row", 0)),
		}
		explore_map["party_pos"] = nxt.duplicate()
		stepped.append(nxt.duplicate())
		steps += 1
		# Lift fog around every newly entered cell (per-step so the next adapter
		# frontier replan sees the updated explored set).
		var added_keys := ActiveStageService.lift_fog_at_cell(nxt, reveal_radius, walkable, explored_cells)
		# Before the look, so a hazard nobody saw is a missed one.
		var hit := StageHazardServiceScript.trigger_entry(explore_map, nxt, _heading_origin, steps, hazard_fx)
		hazard_fx["ledger"] = hit["ledger"]
		if str(hit["note"]) != "":
			hazard_note = str(hit["note"])
		if StageHazardServiceScript.reveal_step(explore_map, reveal_radius, nxt, steps, look_party, directive_look, look_cfg, _adv_realm_seed, stage_index) > 0:
			exposure = StageExposureMapScript.price_map(explore_map, category_map, exposure_cfg, hazard_cfg)
			terrain_costs = StageExposureMapScript.to_terrain_costs(exposure, tolerance, int(StageExposureMapScript.cfg_num(exposure_cfg, "price_scale")))
		if bool(hit["stop"]):
			slip_cell = hit["slip"]
			if not slip_cell.is_empty():
				explore_map["party_pos"] = slip_cell.duplicate()
				# D-76: the slip cell fires its own hazard once; "no_slip" stops a second slip.
				hazard_fx["no_slip"] = true
				var chained := StageHazardServiceScript.trigger_entry(explore_map, slip_cell, nxt, steps, hazard_fx)
				hazard_fx["ledger"] = chained["ledger"]
				if str(chained["note"]) != "":
					hazard_note = str(chained["note"])
				# Review fix: the party now stands on the slip cell, so lift fog and look from there too.
				ActiveStageService.lift_fog_at_cell(slip_cell, reveal_radius, walkable, explored_cells)
				if StageHazardServiceScript.reveal_step(explore_map, reveal_radius, slip_cell, steps, look_party, directive_look, look_cfg, _adv_realm_seed, stage_index) > 0:
					exposure = StageExposureMapScript.price_map(explore_map, category_map, exposure_cfg, hazard_cfg)
					terrain_costs = StageExposureMapScript.to_terrain_costs(exposure, tolerance, int(StageExposureMapScript.cfg_num(exposure_cfg, "price_scale")))
				# After the slip-cell fog lift, so the gate sees what the sweep below will reveal. The arrival check engages it.
				if bool(hit.get("trap", false)):
					StageHazardServiceScript.spring_trap(explore_map, str(hit["hazard_id"]), slip_cell, hazard_fx)
			reveal_kind = "held_up"
			final_reason = "interrupted"
			break
		var step_blocks := ActiveStageService.situation_blocks_step(explore_map, nxt, target_sit_id)
		var stop_reason := "capacity_spent" if commitment_depth >= effective_steps else "commitment_spent"
		if step_blocks:
			stop_reason = "interrupted"
		elif step_reaches_target:
			stop_reason = "reached_destination"
		final_reason = stop_reason
		# V2-STAGE-004-P5 (mid-path stop): walking the party ONTO an unresolved, un-passed
		# situation (revealed OR hidden — reveal-on-arrival) ends the advance there so the
		# normal engagement popup fires. Passed nodes are walked through (no prompt) unless
		# this is exactly the node deliberately re-targeted via Tier-4 (target_sit_id match).
		# The post-loop reveal sweep + arrival check set pending_situation_id.
		if step_blocks:
			at_target = not target_sit_id.is_empty() and nxt == target_pos
			break
		# A stop kind ends the Advance (D-46); unspent steps are lost. The sweep below still reveals the find.
		reveal_kind = StageStopPolicyScript.classify_reveals(explore_map, added_keys, category_map, weights, reveal_kinds, stop_cfg, party_width)
		if reveal_kind != "":
			final_reason = "interrupted"
			break

	why = counterfactual.confirm_walk(why, {
		"target_id": first_target_id, "path": stepped, "stop_kind": final_reason,
		"effective_steps": effective_steps, "commitment_depth": commitment_depth,
	}, t)

	var pause_cap := int(StageExposureMapScript.cfg_num(stop_cfg, "pause_cap_per_advance"))
	assert(pause_cap <= 0 or (1 if reveal_kind == "paused_to_read" else 0) <= pause_cap)

	if not first_intent.is_empty() and not final_reason.is_empty():
		var fallback: Dictionary = first_goal.get("declared_fallback", {}) as Dictionary if final_reason == "no_route" else {}
		last_result = StagePartyMovementAdapterScript.build_result(
			_origin_cell, stepped, final_reason, [], first_intent, first_goal, fallback
		)

	# V2-STAGE-004-P2 / V2-COMBAT-002 slice 5: stash the path walked this turn for the UI
	# chained-tween animation.
	# Shape: Array of { col, row } — DESTINATIONS ONLY, one entry per cell actually entered.
	# The path EXCLUDES the origin, matching the movement contracts' path-excludes-origin
	# rule (MovementContractValidation.require_path_excludes_origin). The pre-advance cell
	# rides alongside in `last_traveled_origin` so the UI keeps its ghost-trail anchor.
	# Zero steps ⇒ empty path, and origin == the (unchanged) current party cell.
	# Presentation-only; does not affect determinism. Cleared by next advance or session reset.
	explore_map["last_traveled_origin"] = _origin_cell
	if stepped.is_empty():
		explore_map["last_traveled_path"] = []
	else:
		var _path: Array = []
		for _sp in stepped:
			var _sp_d: Dictionary = _sp if _sp is Dictionary else {}
			_path.append({ "col": int(_sp_d.get("col", 0)), "row": int(_sp_d.get("row", 0)) })
		if not slip_cell.is_empty():
			_path.append(slip_cell.duplicate())
		explore_map["last_traveled_path"] = _path

	var party_pos: Dictionary = ActiveStageService.stage_integer_cell(explore_map.get("party_pos", {}))
	explore_map["party_pos"] = party_pos.duplicate()

	# V2-STAGE-004 Phase 2.5 / P5: fog was lifted PER STEP during the movement loop above
	# (ALWAYS-ON for both directives; reveal_radius is the lever). explored_cells is mutated
	# in place; persist it back so the discovery sweep below and the snapshot see every
	# newly explored cell (including all chained-frontier cells).
	explore_map["explored_cells"] = explored_cells

	# V2-STAGE-004 P5 (playtest fix): capture which OBJECTIVE situations were already revealed
	# BEFORE the discovery sweep, so we can detect a newly-revealed objective this advance and
	# fire Anansi's "objective_revealed" snippet at that narrative moment (event b).
	var _pre_reveal_obj_ids: Dictionary = {}
	var _pre_sits_v: Variant = explore_map.get("situations", [])
	var _pre_sits: Array = _pre_sits_v if _pre_sits_v is Array else []
	for _prs_v in _pre_sits:
		var _prs: Dictionary = _prs_v if _prs_v is Dictionary else {}
		if bool(_prs.get("is_objective", false)) and bool(_prs.get("revealed", false)):
			_pre_reveal_obj_ids[str(_prs.get("id", ""))] = true

	# Tile-based discovery sweep: reveal every unresolved situation whose cell is now in
	# explored_cells. This is a superset of the old radius check — any situation whose tile
	# was fog-lifted during movement (within reveal_radius of any stepped cell) is guaranteed
	# revealed. Invariant: tile in explored_cells ⟺ situation on it is revealed.
	FlowStageExploreStateScript._reveal_explored_situations_static(explore_map, explored_cells, _adv_precise_bias, _adv_realm_seed, flow_ctx.stage_id, logger, t)

	# Detect a newly-revealed objective (was hidden before the sweep, revealed after).
	var _objective_revealed := false
	var _post_sits_v: Variant = explore_map.get("situations", [])
	var _post_sits: Array = _post_sits_v if _post_sits_v is Array else []
	for _pos_v in _post_sits:
		var _pos: Dictionary = _pos_v if _pos_v is Dictionary else {}
		if bool(_pos.get("is_objective", false)) and bool(_pos.get("revealed", false)) \
				and not _pre_reveal_obj_ids.has(str(_pos.get("id", ""))):
			_objective_revealed = true
			break

	# V2-STAGE-004 Phase 2.5: arrival/engage check — check whether the final party cell
	# holds a discovered, unresolved, non-frontier situation (includes situations discovered
	# en route during this advance via the fog-lift pass above).
	var _party_key: String = "%d,%d" % [int(party_pos.get("col", 0)), int(party_pos.get("row", 0))]
	var _arrived_sit_id := ""
	var _arrived_real_sit := false

	# Check if any discovered+unresolved situation is at party's final position.
	# V2-STAGE-004 Phase 2.5 (pass-fix): only trigger engagement for a passed node when it
	# is the current deliberate target (Tier-4 re-offer).  Walking PAST a passed node en route
	# to the frontier must NOT re-prompt — that is the key fix for the "return to same node" bug.
	var sits_check_v: Variant = explore_map.get("situations", [])
	var sits_check: Array = sits_check_v if sits_check_v is Array else []
	for _acs_v in sits_check:
		var _acs: Dictionary = _acs_v if _acs_v is Dictionary else {}
		if bool(_acs.get("resolved", false)):
			continue
		if not bool(_acs.get("revealed", false)):
			continue
		# Skip passed nodes unless this is exactly the node we deliberately re-targeted
		# (Tier-4 re-offer puts the objective's id into target_sit_id before this check).
		var _acs_id := str(_acs.get("id", ""))
		if bool(_acs.get("passed", false)) and _acs_id != target_sit_id:
			continue
		var _acp_v: Variant = _acs.get("pos", { "col": 0, "row": 0 })
		var _acp: Dictionary = _acp_v if _acp_v is Dictionary else { "col": 0, "row": 0 }
		var _ack: String = "%d,%d" % [int(_acp.get("col", 0)), int(_acp.get("row", 0))]
		if _ack == _party_key:
			_arrived_sit_id   = _acs_id
			_arrived_real_sit = true
			break

	var arrived := _arrived_real_sit \
		or (not is_frontier \
			and int(party_pos.get("col", 0)) == int(target_pos.get("col", 0)) \
			and int(party_pos.get("row", 0)) == int(target_pos.get("row", 0)) \
			and not target_sit_id.is_empty())

	if _arrived_real_sit:
		# Parked on a discovered+unresolved real situation — queue engagement popup.
		explore_map["last_situation_id"]   = _arrived_sit_id
		explore_map["pending_situation_id"] = _arrived_sit_id
		explore_map["in_transit"]           = false
		explore_map["target_situation_id"]  = ""
	elif arrived and not target_sit_id.is_empty():
		# Reached the targeted real situation by position (dist==0 case).
		explore_map["last_situation_id"]   = target_sit_id
		explore_map["pending_situation_id"] = target_sit_id
		explore_map["in_transit"]           = false
		explore_map["target_situation_id"]  = ""
	else:
		# IN-TRANSIT toward frontier or mid-way to a real situation; no engagement popup.
		explore_map["in_transit"]          = true
		explore_map["target_situation_id"] = target_sit_id if not is_frontier else ""

	# After the arrival check, so a popup or ambush queued by this Advance waits inside the bond stop (D-42).
	var bond_stop := StageBondInterruptScript.after_walk(explore_map, flow_ctx.save_data, config_service, not stepped.is_empty(), logger, t,
		_adv_realm_seed, flow_ctx.stage_id)

	# V2-STAGE-004 Phase 5: travel-beat selection (bark or Anansi snippet).
	# Fires only when the party actually travelled this turn (stepped ≥1 tile).
	# Transient — same lifecycle as last_traveled_path: overwritten every advance,
	# cleared on session reset (not carried forward by _reset_session_state's rebuild).
	explore_map["travel_bark"]    = {}
	explore_map["travel_snippet"] = ""
	if not stepped.is_empty():
		_voice_service().select_travel_beat(explore_map, t, logger, SanctumService.get_active_party_echoes(flow_ctx.save_data))

	# V2-STAGE-004 P5 (playtest fix): Anansi event (b) — an objective situation was revealed
	# during this advance. Fires a snippet at that moment (overwrites the empty travel_snippet;
	# gated by data.stages.anansi_snippet_events). Independent of the echo-bark cadence above.
	if _objective_revealed:
		_voice_service().fire_anansi_snippet(explore_map, "objective_revealed", t)

	var stop_kind := StageStopPolicyScript.kind_for(final_reason, reveal_kind, at_target)
	if stop_kind.is_empty() and arrived:
		stop_kind = "arrived_at"
	var cause := str(why.get("cause", ""))
	# Naming is first-plan only (D-46), so only a first-leg refusal may name terrain (D-52 F5).
	if cause != "echo" and first_detour_refused:
		cause = "terrain"
	if reveal_kind == "held_up":
		cause = "terrain"
	var named_id := str(why.get("decisive_contributor_id", "")) if cause == "echo" else ""
	if not bond_stop.is_empty():
		stop_kind = "held_up"
		cause = "party"
		named_id = str(bond_stop["echo_id"])
	explore_map["last_effective_steps"] = int(stance["effective_steps"])
	explore_map["last_commitment_depth"] = commitment_depth
	explore_map["last_stop"] = { "kind": stop_kind, "col": int(party_pos["col"]), "row": int(party_pos["row"]), "echo_id": named_id }
	explore_map["travel_why"] = StageStopPolicyScript.sanitise_why({
		"cause": cause,
		"purpose_family": "read" if first_is_frontier else str(first_goal.get("purpose", "advance")),
		"route_character": "" if first_is_frontier else ("direct" if route_character.is_empty() else route_character),
		"stop_kind": stop_kind,
		"named_echo_name": _echo_name(named_id),
		"echo_reason_class": str(why.get("reason_class", "")) if cause == "echo" else "",
	})
	if hazard_note != "":
		(explore_map["travel_why"] as Dictionary)["hazard_note"] = hazard_note

	stage["explore_map"] = explore_map
	RealmService.write_stage_back(flow_ctx, stage)
	flow_ctx.request_save("stage.advance_turn")

	logger.info(t, "stage.advance_turn", "Party advanced", {
		"stage_id":           flow_ctx.stage_id,
		"target_id":          target_sit_id,
		"is_frontier":        is_frontier,
		"arrived":            arrived,
		"steps_taken":        steps,
		"stop_kind":          stop_kind,
		"turn_count":         int(explore_map.get("turn_count", 0)),
		"explored_count":     explored_cells.size(),
	})
	return "advanced"


func _echo_name(echo_id: String) -> String:
	if echo_id.is_empty():
		return ""
	for a in SanctumService.get_party_actors_static(flow_ctx.save_data):
		if str(a.get("id", "")) == echo_id:
			return str(a.get("name", ""))
	return ""
