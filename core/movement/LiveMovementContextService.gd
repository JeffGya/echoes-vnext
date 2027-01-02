# res://core/movement/LiveMovementContextService.gd
# V2-INFRA-003 Phase 6 Slice 6G: the LIVE movement helper family, moved VERBATIM out of
# core/runtime/FlowRuntime.gd (the contiguous block that sat at :1180-:2092, 913 lines).
#
# WHAT THIS IS. Everything that turns the live encounter (EncounterContext + combat_state +
# the data.combat.movement config subtree) into the inputs the already-existing pure movement
# services demand, and then applies the one result they are not allowed to apply themselves.
# It is the ADAPTER between live combat state and the DORMANT-by-design pure layer:
#
#   live ectx/combat_state ──> [this file] ──> MovementContext / MovementProfile /
#                                             CombatPressureSnapshot / MovementIntent /
#                                             MovementOption
#                                                  │
#                              MovementOptionService, MovementPathService,
#                              CombatPressureService, MovementProfileService,
#                              PursueEscapeService, CombatActivationService  (all pure)
#                                                  │
#   actor dict writes  <── [this file] ──────────────┘   (+ LiveHazardOutcomeService)
#
# WHY HERE, IN core/movement/. Every function here exists solely to feed or drain
# that pure layer, and each pure service's own header states it "never reads live state" /
# "never touches actor or combat state". Somebody has to, and until this slice that somebody
# was FlowRuntime. This file is the named owner of that job, filed beside the services it
# adapts — the same reasoning that put LiveHazardOutcomeService here in slice 6C, which called
# itself "the write half of CombatActivationService's read-only contract". This file is the
# READ half plus the movement write, and LiveHazardOutcomeService remains its collaborator
# rather than being folded in (its header guarantees a narrower remit; nothing changed there).
#
# CONTRACT (same as the Phase 6 sibling services):
#   - Typed RefCounted. Explicit typed dependencies at construction — no autoloads, no service
#     locator, no reaching back into FlowRuntime.
#   - NO flow_machine. This class cannot transition state or rebuild a snapshot.
#   - Never calls SaveService and never sets flow_ctx.save_request. The pre-extraction block
#     requested no save, and must not start: FlowRuntime._mark_save_requested() joins reasons
#     with "|", so a save queued here would glue its reason onto the next dispatch's string.
#   - Calls no controller. Calls only pure movement/grid/shrine services.
#   - STATELESS between calls: every input is a parameter or read through flow_ctx. There is no
#     memo, no cache, no accumulated field, so a per-call construction by FlowRuntime is exact.
#
# CONSTRUCTOR DEPENDENCIES — deliberately TWO, not the usual three. config_service is NOT
# taken: the block never reads it. `bdata` (balance["data"]) is handed in by the caller at
# both preparation entry points, which is how the pre-extraction code worked and is what keeps
# this file honest about being an adapter rather than a config reader.
#
# WHAT IT TOUCHES — the complete read/write set, verified line by line:
#   READS   flow_ctx.encounter_ctx.actors (positions, purify-shrine search, relationships),
#           flow_ctx.encounter_ctx.resolution_mode, flow_ctx.encounter_ctx.purifier_id,
#           flow_ctx.save_data["stage_context"]["encounter_approach"]["known_hazards"]
#           (read-only), plus the ectx / combat_state / bdata passed in.
#   WRITES  ONLY through apply_live_activation and apply_live_purify_shrine, and only to actor
#           dicts: the mover's grid_pos (GridService.assign_grid_pos), the mover's
#           action_type / target_id / movement_result on the intent dict, hp/KO/death via
#           LiveHazardOutcomeService, the shrine's purify stacks via ShrineService, and morale
#           on the purifier plus its living echo allies.
#   NOT TOUCHED  save data (read-only), combat_state, flow_ctx.save_request, any snapshot.
#
# DETERMINISM. No RNG anywhere in this file and no OS time; `t` is always injected. Two
# deliberate ordering guards: _movement_occupancy keeps the lexicographically smallest id on
# a stacked cell, and _movement_destination_before is the salted-FNV-1a tie-break for the
# equal-cost adjacent cells a legacy actor.move intent can be redirected onto.
# _movement_actor_facts sorts by id.
#
# NAMING. Five methods are public because FlowRuntime (and tools/ + tests) call them across
# the class boundary: prepare_live_movement_context, apply_live_activation,
# apply_live_purify_shrine, prepare_guide_spirit_activation_context and
# movement_rect_walkable. Every other name is BYTE-IDENTICAL to its FlowRuntime original,
# underscore prefix included, so the bodies read as the same code they were.
#
# NO SHIM WAS LEFT ON FlowRuntime (AGENTS.md #20). All production call sites and all
# by-name reflection call sites in tools/PursueTimingProbe.gd and
# tests/CombatRoundtripIntegrationTests.gd were rewritten in the same change.

class_name LiveMovementContextService
extends RefCounted

const MovementContextScript            := preload("res://core/movement/contracts/MovementContext.gd")
const MovementActorFactScript          := preload("res://core/movement/contracts/MovementPerceivedActorFact.gd")
const MovementHazardFactScript         := preload("res://core/movement/contracts/MovementKnownHazardFact.gd")
const CombatPressureSnapshotScript     := preload("res://core/movement/contracts/CombatPressureSnapshot.gd")
const MovementProfileServiceScript     := preload("res://core/movement/MovementProfileService.gd")
const CombatPressureServiceScript      := preload("res://core/movement/CombatPressureService.gd")
const MovementOptionServiceScript      := preload("res://core/movement/MovementOptionService.gd")
const MovementPathServiceScript        := preload("res://core/movement/MovementPathService.gd")
const MovementIntentScript             := preload("res://core/movement/contracts/MovementIntent.gd")
const MovementActionPlanScript         := preload("res://core/movement/contracts/MovementActionPlan.gd")
const LeadershipEmotionServiceScript   := preload("res://core/combat/LeadershipEmotionService.gd")
const CombatActivationServiceScript    := preload("res://core/movement/CombatActivationService.gd")
const StagePartyMovementAdapterScript  := preload("res://core/movement/StagePartyMovementAdapter.gd")

var flow_ctx: FlowContext
var logger: StructuredLogger


func _init(flow_ctx_ref: FlowContext, logger_ref: StructuredLogger) -> void:
	flow_ctx = flow_ctx_ref
	logger = logger_ref


## Moves an Echo's capacity by its emotional status, softened by this activation's composure.
func _with_state_steps(profile: Dictionary, actor: Dictionary, movement_cfg: Dictionary, bdata: Dictionary, composure: float) -> Dictionary:
	var felt: Variant = movement_cfg.get("felt_state", {})
	var steps: Variant = (felt as Dictionary).get("steps", {}) if felt is Dictionary else {}
	if not steps is Dictionary or not bool((steps as Dictionary).get("enabled", false)):
		return profile
	if not EmotionStatusLean.is_echo(actor):
		return profile
	for key: String in ["penalty_at", "bonus_at", "penalty_steps", "bonus_steps"]:
		if not (steps as Dictionary).has(key):
			return profile
	var table: Dictionary = EmotionStatusLean.table_of(movement_cfg)
	if table.is_empty():
		return profile
	var dampen: float = BehaviorArbiter.composure_dampen(bdata.get("maturity_expression", {}) as Dictionary)
	var lean: float = EmotionStatusLean.soften(EmotionStatusLean.lean(EmotionStatusLean.status_of(actor), table), composure, dampen)
	var delta: int = 0
	if lean <= -float((steps as Dictionary)["penalty_at"]):
		delta = -int((steps as Dictionary)["penalty_steps"])
	elif lean >= float((steps as Dictionary)["bonus_at"]):
		delta = int((steps as Dictionary)["bonus_steps"])
	return MovementProfileServiceScript.apply_state_steps(profile, delta, movement_cfg.get("capacity", {}) as Dictionary)


func prepare_live_movement_context(
	actor: Dictionary,
	ectx: EncounterContext,
	combat_state: Dictionary,
	movement_board_cfg: Dictionary,
	bdata: Dictionary,
	t: int,
	composure: float
) -> Dictionary:
	if bool(actor.get("is_structure", false)):
		return {"valid": false, "reason": "structure_no_live_movement"}
	var movement_cfg: Dictionary = bdata.get("combat", {}).get("movement", {}) as Dictionary
	var capacity_cfg: Dictionary = movement_cfg.get("capacity", {}) as Dictionary
	var hazard_cfg: Dictionary = movement_cfg.get("hazards", {}) as Dictionary
	var pressure_cfg: Dictionary = movement_cfg.get("pressure", {}) as Dictionary
	if hazard_cfg.is_empty():
		return {"valid": false, "reason": "missing_hazard_config"}
	# V2-INFRA-003 pass 8: Whole-band displacement immunity travels on the hazard
	# ledger — MovementContext and MovementProfile both validate an EXACT field set,
	# so neither can carry it. MovementExecutor reads it back out.
	var displacement_immune: bool = _movement_displacement_immunity(
		actor, ectx.actors, bdata.get("maturity_expression", {}) as Dictionary)
	var bounds: Dictionary = {
		"w": int(movement_board_cfg.get("board_cols", 10)),
		"h": int(movement_board_cfg.get("board_rows", 10)),
	}
	var walkable: Dictionary = movement_board_cfg.get("walkable", {}) as Dictionary
	if walkable.is_empty():
		walkable = movement_rect_walkable(bounds)
	var occupancy: Dictionary = _movement_occupancy(ectx.actors)
	# V2-COMBAT-002 Slice 6E: the mover always owns its own origin cell. Without this,
	# a stacked pair hands the losing mover an occupancy map that names someone else at
	# its origin, BehaviorArbiter._validate_movement_inputs fails `mover_occupancy_mismatch`,
	# and the ENTIRE board is discarded for that activation. No-op when nothing is stacked.
	var mover_origin: Dictionary = actor.get("grid_pos", {}) as Dictionary
	if not mover_origin.is_empty():
		occupancy[_movement_cell_key_runtime(mover_origin)] = str(actor.get("id", ""))
	var perceived: Array = _movement_actor_facts(ectx.actors)
	var relationships: Dictionary = _movement_relationships(actor, perceived)
	var pressure: Dictionary = _movement_pressure_snapshot(actor, ectx, combat_state, bounds, walkable)
	if ProtectLineRules.is_line_mode(ectx.resolution_mode):
		pressure_cfg = _protect_pressure_cfg(pressure_cfg, combat_state.get("objective_params", {}) as Dictionary)
	if str(actor.get("faction", "")) == "enemy" and EnemyChoiceRules.walks_past(actor, ectx):
		pressure_cfg = pressure_cfg.duplicate()
		pressure_cfg[CombatPressureServiceScript.CFG_WALK_PAST] = true
	if bool(combat_state.get("last_stand", false)):
		pressure_cfg = pressure_cfg.duplicate()
		pressure_cfg[CombatPressureServiceScript.CFG_LAST_STAND] = true
	if not bool((bdata.get("actor", {}) as Dictionary).get("protect_ally_offered", true)):
		pressure_cfg = pressure_cfg.duplicate()
		pressure_cfg[CombatPressureServiceScript.CFG_PROTECT_ALLY_OFF] = true
	var known_hazards: Array = _live_combat_known_hazards()
	var movement_context: Dictionary = MovementContextScript.build(
		str(actor.get("id", "")),
		"combat.%s.%s.%d" % [str(ectx.encounter_id), str(actor.get("id", "")), t],
		actor.get("grid_pos", {}) as Dictionary,
		bounds,
		walkable,
		walkable,
		occupancy,
		perceived,
		relationships,
		{},
		known_hazards,
		pressure,
		[]
	)
	var is_quarry := bool(actor.get("is_quarry", false))
	# The quarry's routes use terrain for diagonal support and occupancy for
	# destinations. Cost every terrain edge the quarry may legally take.
	var control_walkable := walkable if is_quarry else _movement_planning_walkable(movement_context)
	# V2-COMBAT-002 Slice 6E: take BOTH halves of the control build. The live path used
	# to call hostile_edge_costs(), which discards `edge_sources` — so every published
	# option claimed `hostile_control_sources: []` regardless of the truth. This story
	# owes V2-COMBAT-003 normalized hostile-control and hazard summaries; handing it
	# hardcoded emptiness would make its "willingness to accept risk" seam unbuildable.
	var control_build: Dictionary = MovementOptionServiceScript._build_control(movement_context, control_walkable)
	var edge_costs: Dictionary = control_build["edge_costs"] as Dictionary
	var edge_sources: Dictionary = control_build["edge_sources"] as Dictionary
	var profile: Dictionary = MovementProfileServiceScript.derive_profile(actor, capacity_cfg, {})
	profile = _with_state_steps(profile, actor, movement_cfg, bdata, composure)
	var goals_result: Dictionary = CombatPressureServiceScript.build_goals(
		movement_context, pressure_cfg, ectx.pursue_exit.get("cells", []),
		int((combat_state.get("objective_params", {}) as Dictionary).get("escort_radius", 2)))
	if not bool(goals_result.get("valid", false)):
		return {
			"valid": true,
			"selection_enabled": false,
			"movement_cfg": movement_cfg,
			"movement_context": movement_context,
			"profile": profile,
			"goals": [],
			"options": [],
			"edge_costs": edge_costs,
			"hazard_ctx": {
				"triggered": {"unstable": false, "binding": false, "burning": false},
				"config": hazard_cfg,
				"immune_to_displacement": displacement_immune,
			},
		}
	var goals: Array = goals_result.get("goals", []) as Array
	var options: Array = []
	var stop_search: Variant = _stop_search_request(actor, ectx, bdata)
	if not is_quarry:
		options = _movement_live_options(movement_context, profile, goals, t, stop_search,
			goals_result.get("bound_goal_ids", []) as Array)
		var far_ids: Array = CombatPressureServiceScript.far_engage_goal_ids(movement_context, goals, options)
		if not far_ids.is_empty():
			options = options.filter(func(option: Dictionary) -> bool: return not far_ids.has(str(option["goal_id"])))
			if stop_search is Dictionary:
				for goal_id: String in far_ids:
					(stop_search["entries"] as Dictionary).erase(goal_id)
		# Only a retreat, or no option: another enemy, or the place behind the front fighter.
		if bool(goals_result.get("may_wait", false)) and options.all(func(option: Dictionary) -> bool:
				return str(option["purpose"]) == "withdraw"):
			for waiting: Dictionary in CombatPressureServiceScript.build_waiting_goals(movement_context, goals):
				var trial: Variant = _trial_stop_search(stop_search)
				var extra: Array = _movement_live_options(movement_context, profile, [waiting], t, trial)
				if extra.is_empty():
					continue
				_take_stop_entries(stop_search, goals.filter(func(goal: Dictionary) -> bool: return str(goal["purpose"]) != "withdraw")
					.map(func(goal: Dictionary) -> String: return str(goal["goal_id"])), trial)
				goals = goals.filter(func(goal: Dictionary) -> bool: return str(goal["purpose"]) == "withdraw")
				goals.append(waiting)
				goals.sort_custom(Callable(CombatPressureServiceScript, "_final_goal_before"))
				options = options + extra if goals[0] != waiting else extra + options
				break
		elif bool(goals_result.get("may_wait", false)) \
				and not CombatPressureServiceScript.attacks_now(goals, options):
			# Each bucket holds one enemy, so an enemy that the mover can attack in this activation can be missing.
			# It takes the place of the enemies that the mover cannot attack yet.
			for near: Dictionary in CombatPressureServiceScript.build_waiting_goals(movement_context, goals, int(profile["capacity"])):
				var trial: Variant = _trial_stop_search(stop_search)
				var near_options: Array = _movement_live_options(movement_context, profile, [near], t, trial)
				far_ids = CombatPressureServiceScript.far_engage_goal_ids(
					movement_context, goals + [near], options + near_options)
				var kept: Array = goals.filter(func(goal: Dictionary) -> bool: return not far_ids.has(str(goal["goal_id"])))
				if far_ids.is_empty() or kept.any(func(goal: Dictionary) -> bool: return goal["goal_id"] == near["goal_id"]):
					continue
				goals = kept + [near]
				goals.sort_custom(Callable(CombatPressureServiceScript, "_final_goal_before"))
				options = CombatPressureServiceScript.options_with_near(goals, options, far_ids, near_options)
				_take_stop_entries(stop_search, far_ids, trial)
				break
	# Move up behind the front (data.actor.move_up). BehaviorArbiter decides who takes the walk.
	if not is_quarry and bool((bdata.get("actor", {}) as Dictionary).get("move_up", false)) \
			and bool(goals_result.get("may_wait", false)):
		var move_up: Dictionary = CombatPressureServiceScript.move_up_goal(movement_context, int(profile["capacity"]))
		if not move_up.is_empty():
			var walk: Array = _movement_live_options(movement_context, profile, [move_up], t).filter(
				func(option: Dictionary) -> bool: return option["destination"] == (move_up["destination_region"] as Array)[0])
			if not walk.is_empty():
				goals = goals + [move_up]
				goals.sort_custom(Callable(CombatPressureServiceScript, "_final_goal_before"))
				var at: int = options.size()
				for index: int in range(goals.find(move_up) + 1, goals.size()):
					var first: Array = options.filter(func(option: Dictionary) -> bool:
						return option["goal_id"] == (goals[index] as Dictionary)["goal_id"])
					if not first.is_empty():
						at = options.find(first[0])
						break
				options = options.slice(0, at) + walk + options.slice(at)
	# V2-COMBAT-002 Slice 6E: gate the movement-aware layer on GOALS, not options.
	# An empty option set only means no destination region was routable this activation
	# (boxed in by allies, objective behind a wall, capacity 0 after truncation). The
	# arbiter handles that case natively: `_generate_candidates` always emits an
	# unconditional `actor.idle`, so at least one STATIONARY candidate is always ranked
	# and a valid zero-length intent is produced. Gating on options threw the whole
	# board away and fell back to legacy nearest-enemy `select_intent` for the actor.
	var prepared: Dictionary = {
		"valid": true,
		# The PURSUE quarry is the ONE case where empty options are deliberate rather than
		# incidental: option generation is skipped entirely because
		# FleeBehaviorModule owns quarry movement. Gating purely on goals therefore sent
		# the quarry down the movement-aware path with nothing to select, so it produced a
		# target-less `actor.move`, the legacy bridge could not rescue it, and the quarry
		# stopped fleeing altogether. Keep it on its flee module.
		"selection_enabled": not goals.is_empty() and not is_quarry,
		"movement_cfg": movement_cfg,
		"movement_context": movement_context,
		"profile": profile,
		"goals": goals,
		"options": options,
		"edge_costs": edge_costs,
		"hazard_ctx": {
			"triggered": {"unstable": false, "binding": false, "burning": false},
			"config": hazard_cfg,
			"immune_to_displacement": displacement_immune,
		},
	}
	if stop_search is Dictionary and not (stop_search["entries"] as Dictionary).is_empty():
		prepared["stop_prefixes"] = stop_search["entries"]
	return prepared


## The pressure config with the line values of the fight laid over it (PROTECT, shrine rite).
static func _protect_pressure_cfg(pressure_cfg: Dictionary, params: Dictionary) -> Dictionary:
	var out: Dictionary = pressure_cfg.duplicate()
	if int(params.get("engage_radius", 0)) > 0:
		out[CombatPressureServiceScript.CFG_OBJECTIVE_ENGAGE_RADIUS] = int(params["engage_radius"])
	for key: String in [CombatPressureServiceScript.CFG_HOLD_LINE, CombatPressureServiceScript.CFG_CHASE_CARRIER,
			CombatPressureServiceScript.CFG_ENEMY_STRIKES_OBJECT, CombatPressureServiceScript.CFG_WALK_GATE]:
		if bool(params.get(key, false)):
			out[key] = true
	return out


## V2-INFRA-003 pass 8: does Whole-band leadership make this mover immune to the
## Unstable hazard's forced displacement? position_lock protects its own owner and
## nobody else; anchor_presence protects living echo allies inside its radius.
## LeadershipEmotionService owns the band test, the trait table and the Presence-graded
## radius, exactly as it does for the fear and morale traits.
func _movement_displacement_immunity(
	actor: Dictionary, actors: Array, expr_cfg: Dictionary
) -> bool:
	if expr_cfg.is_empty():
		return false
	var actor_id: String = str(actor.get("id", ""))
	if LeadershipEmotionServiceScript.is_whole_leader(actor, expr_cfg) \
			and "position_lock" in (actor.get("leadership_traits", []) as Array) \
			and bool(LeadershipEmotionServiceScript.get_trait_effect(
				"position_lock", expr_cfg).get("immune_to_displacement", false)):
		return true
	for leader_v: Variant in actors:
		if not (leader_v is Dictionary):
			continue
		var leader: Dictionary = leader_v
		if str(leader.get("id", "")) == actor_id:
			continue
		if not LeadershipEmotionServiceScript.is_whole_leader(leader, expr_cfg):
			continue
		if not ("anchor_presence" in (leader.get("leadership_traits", []) as Array)):
			continue
		if not bool(LeadershipEmotionServiceScript.get_trait_effect(
				"anchor_presence", expr_cfg).get("immune_to_displacement", false)):
			continue
		var radius: int = LeadershipEmotionServiceScript.get_trait_radius(
			leader, "anchor_presence", expr_cfg)
		for ally_v: Variant in LeadershipEmotionServiceScript.get_nearby_living_echo_allies(
			leader, actors, radius
		):
			if str((ally_v as Dictionary).get("id", "")) == actor_id:
				return true
	return false


## Every route-shape candidate the shared planner can build for this turn's goals.
##
## The full `generate_options()` pipeline is called per goal, NOT a live-only
## reimplementation of it: the route-shape a mover takes is what `BehaviorArbiter`'s
## style-alignment term differentiates on, so a live path that publishes one shape can
## only ever express one style no matter what the Echo's identity says.
##
## Goal regions arrive already filtered to plannable cells by
## `CombatPressureService._truthful_region` (walkable, unoccupied, perceived), which is
## what lets `generate_options`' stricter `destination_not_plannable` precheck pass on a
## live board at all.
##
## A rejected goal is LOGGED, never dropped in silence — silent option starvation is
## exactly what hid the Slice 6E `option_id` defect for a whole PR.
func _movement_live_options(
	movement_context: Dictionary,
	profile: Dictionary,
	goals: Array,
	t: int,
	stop_search: Variant = null,
	bound_goal_ids: Array = []
) -> Array:
	var options: Array = []
	for goal_value: Variant in goals:
		if not (goal_value is Dictionary):
			continue
		var goal: Dictionary = goal_value
		var bound: bool = bound_goal_ids.has(str(goal.get("goal_id", "")))
		var side_data: Variant = null
		if not bound and stop_search is Dictionary and StopShortContextService.cell_search_goal_open(
				stop_search["actor"] as Dictionary, goal, stop_search["stop_short"] as Dictionary):
			var search_cfg: Dictionary = (stop_search["stop_short"] as Dictionary)["cell_search"] as Dictionary
			side_data = {
				"cost_margin": int(search_cfg.get("cost_margin", 1)),
				"max_candidates": int(search_cfg.get("max_candidates", 4)),
			}
		var generated: Dictionary = MovementOptionServiceScript.generate_options(
			movement_context, profile, goal, side_data)
		if side_data is Dictionary and bool(generated.get("valid", false)) \
				and (side_data as Dictionary).has("prefixes"):
			(stop_search["entries"] as Dictionary)[str(goal["goal_id"])] = {
				"primary_cohesion": (side_data as Dictionary)["primary_cohesion"],
				"window": int(profile["capacity"]) - maxi(1, int((side_data as Dictionary)["cost_margin"])),
				"prefixes": (side_data as Dictionary)["prefixes"],
				"skipped": (side_data as Dictionary)["skipped"],
			}
		var generated_options: Array = generated.get("options", []) as Array
		var generated_valid: bool = bool(generated.get("valid", false))
		if not generated_valid or generated_options.is_empty():
			var reason: String = str(generated.get("reason", ""))
			var field: String = str(generated.get("field", ""))
			if generated_valid and reason.is_empty():
				# generate_options() doesn't distinguish WHY the primary route search came back
				# empty here — could be no route at all, a capacity-truncated path, or a route
				# with zero objective progress (MovementOptionService._build_primary()). Label
				# generically rather than overclaim "unreachable" for cases where a route
				# exists but isn't usable/productive this turn.
				reason = "no_viable_option"
				field = "goal"
			logger.info(t, "movement.options_rejected", "Goal produced no movement options", {
				"mover_id": str(movement_context.get("mover_id", "")),
				"goal_id": str(goal.get("goal_id", "")),
				"reason": reason,
				"field": field,
			})
			continue
		for option_value: Variant in generated_options:
			# A bound goal (CombatPressureService._leash) admits no end cell outside its region.
			if bound and not (goal["destination_region"] as Array).has((option_value as Dictionary)["destination"]):
				continue
			options.append((option_value as Dictionary).duplicate(true))
	_log_perception_narrowing(movement_context, t)
	return options


## A goal that is only tried writes its side data here. A goal id names a cell and not an enemy, so a tried goal
## can have the id of another goal, and its side data must not take that goal's place before it is accepted.
static func _trial_stop_search(stop_search: Variant) -> Variant:
	if not stop_search is Dictionary:
		return null
	var trial: Dictionary = (stop_search as Dictionary).duplicate()
	trial["entries"] = {}
	return trial


## A tried goal is accepted: the side data of the goals in `dropped_ids` leaves, then the trial's data enters.
static func _take_stop_entries(stop_search: Variant, dropped_ids: Array, trial: Variant) -> void:
	if not stop_search is Dictionary:
		return
	var entries: Dictionary = (stop_search as Dictionary)["entries"] as Dictionary
	for goal_id: Variant in dropped_ids:
		entries.erase(str(goal_id))
	entries.merge((trial as Dictionary)["entries"] as Dictionary, true)


## Request for prefix-cell side data, or null. Only an Echo, with the effective stop-short flag
## (including the debug override) and `cell_search` both on, gets one; `entries` is filled per goal.
func _stop_search_request(actor: Dictionary, ectx: EncounterContext, bdata: Dictionary) -> Variant:
	var cfg: Dictionary = StopShortContextService.with_override(
		bdata.get("actor", {}) as Dictionary, ectx.stop_short_override).get("stop_short", {}) as Dictionary
	if not StopShortContextService.cell_search_on(actor, cfg):
		return null
	return {"actor": actor, "stop_short": cfg, "entries": {}}


## `perceived_planning_cells` is a DORMANT contract field: every live call site today
## passes the same dictionary for it and `authoritative_walkable`
## (`prepare_live_movement_context` and `prepare_guide_spirit_activation_context`, both in
## this file), so no live board can narrow the graph yet. `MovementOptionService._planning_
## walkable()` intersects the two regardless, and a future perception system will make them
## differ for real. Logged here, once per activation, so that day fails loud, not silent.
func _log_perception_narrowing(movement_context: Dictionary, t: int) -> void:
	var authoritative: Dictionary = movement_context.get("authoritative_walkable", {}) as Dictionary
	var perceived: Dictionary = movement_context.get("perceived_planning_cells", {}) as Dictionary
	var keys: Array = authoritative.keys()
	keys.sort()
	for key_value: Variant in keys:
		var key: String = str(key_value)
		if bool(authoritative[key]) and not bool(perceived.get(key, false)):
			logger.info(t, "movement.options_rejected",
				"Perceived planning graph narrower than authoritative walkable", {
					"mover_id": str(movement_context.get("mover_id", "")),
					"goal_id": "",
					"reason": "perception_narrowed_planning_graph",
					"field": "perceived_planning_cells",
				})
			return


func _movement_planning_walkable(movement_context: Dictionary) -> Dictionary:
	var result: Dictionary = (movement_context.get("authoritative_walkable", {}) as Dictionary).duplicate(true)
	var origin: Dictionary = movement_context.get("origin", {}) as Dictionary
	var origin_key: String = _movement_cell_key_runtime(origin)
	var occupancy: Dictionary = movement_context.get("occupancy", {}) as Dictionary
	for occupied_key_value: Variant in occupancy.keys():
		var occupied_key: String = str(occupied_key_value)
		if occupied_key != origin_key:
			result.erase(occupied_key)
	return result


func _movement_cell_key_runtime(cell: Dictionary) -> String:
	if cell.is_empty():
		return ""
	return "%d,%d" % [int(cell.get("col", 0)), int(cell.get("row", 0))]


## Compass-de-aligned, replay-stable tie-break for the equal-cost adjacent cells a
## LEGACY `actor.move` intent can be redirected onto. Salted FNV-1a (the 6A stage
## de-aligner), keyed by the mover so attackers spread instead of all preferring the
## top-left cell; numeric col/row is the final total-order fallback on the (rare) hash
## tie. Pure — replay-exact.
##
## The movement-aware path no longer uses this: its destinations come from
## `MovementOptionService`, whose own tie-break (`_primary_route_less` -> `_cell_less`)
## is plain lexicographic. Route-shape variety, not the salt, is what spreads movers
## there.
func _movement_destination_before(salt: String, a: Dictionary, b: Dictionary) -> bool:
	var ha: int = StagePartyMovementAdapterScript.salted_cell_hash(salt, _movement_cell_key_runtime(a))
	var hb: int = StagePartyMovementAdapterScript.salted_cell_hash(salt, _movement_cell_key_runtime(b))
	if ha != hb:
		return ha < hb
	if int(a.get("col", 0)) != int(b.get("col", 0)):
		return int(a.get("col", 0)) < int(b.get("col", 0))
	return int(a.get("row", 0)) < int(b.get("row", 0))


func apply_live_activation(
	actor: Dictionary,
	intent: Dictionary,
	prepared: Dictionary,
	asm: ActorStateMachine,
	ctx: Dictionary,
	t: int
) -> Dictionary:
	_prepare_legacy_move_intent_for_activation(actor, intent, prepared)
	if not bool(prepared.get("valid", false)) or not intent.has("planned_action"):
		StopShortContextService.clear_streak(actor)
		asm.update_passive_state_from_activation(intent, ctx, t, false, logger)
		return {}
	var movement_context: Dictionary = prepared["movement_context"] as Dictionary
	var profile: Dictionary = prepared["profile"] as Dictionary
	var hazard_ctx: Dictionary = prepared["hazard_ctx"] as Dictionary
	var goal: Dictionary = _movement_goal_by_id(
		prepared.get("goals", []) as Array, str(intent.get("goal_id", "")))
	var action_ctx: Dictionary = {
		"purpose": str(intent.get("movement_purpose", goal.get("purpose", "advance"))),
		"goal_id": str(intent.get("goal_id", "")),
		"option_id": str(intent.get("option_id", "")),
		"positions": _movement_actor_positions(flow_ctx.encounter_ctx.actors),
		"ranges": CombatActivationServiceScript.ACTION_RANGES,
		"default_range": CombatActivationServiceScript.DEFAULT_ACTION_RANGE,
		"objective_progress": float(goal.get("objective_progress", 0.0)),
		"mover_hp": int(actor.get("current_hp", 0)),
		"mover_ko_only": false,
	}
	var stop_short: Dictionary = intent.get("_stop_short", {}) as Dictionary
	if not stop_short.is_empty():
		var benefit: Dictionary = stop_short["benefit_plan"] as Dictionary
		action_ctx["stop_short_benefit"] = MovementActionPlanScript.build(
			str(benefit["action_type"]), str(benefit["target_id"]))
		var stop_path: Array = intent.get("path", []) as Array
		if not stop_path.is_empty():
			action_ctx["stop_short_cell"] = (stop_path.back() as Dictionary).duplicate(true)
	var result: Dictionary = CombatActivationServiceScript.activate(
		movement_context, intent, profile, hazard_ctx, action_ctx)
	var final_cell: Dictionary = result.get("final_destination", actor.get("grid_pos", {})) as Dictionary
	var actual: Array = result.get("actual_traversed_cells", []) as Array
	if not actual.is_empty():
		var from_pos: Dictionary = actor.get("grid_pos", {}).duplicate(true)
		GridService.assign_grid_pos(actor, int(final_cell.get("col", 0)), int(final_cell.get("row", 0)))
		# goal_id/option_id say WHY the mover went there. Without them a route that
		# reaches the right cell for the wrong reason is indistinguishable from a correct one.
		logger.info(t, "actor.moved", "Actor moved", {
			"actor_id": actor.get("id", ""),
			"from_pos": from_pos,
			"to_pos": actor.get("grid_pos", {}),
			"path": actual.duplicate(true),
			"stop_reason": str(result.get("stop_reason", "")),
			"goal_id": str(result.get("goal_id", "")),
			"option_id": str(result.get("option_id", "")),
		})
	var resolved_action: Dictionary = result.get("resolved_action", {}) as Dictionary
	if resolved_action.is_empty():
		intent["action_type"] = "actor.idle"
		intent["target_id"] = ""
	else:
		intent["action_type"] = str(resolved_action.get("type", "actor.idle"))
		intent["target_id"] = str(resolved_action.get("target_id", ""))
	# activate() resolves actor.idle as a fallback even after the mover traversed
	# cells. Relabel using the traversal signal already passed to
	# update_passive_state_from_activation below, not a second derived one.
	if str(intent["action_type"]) == "actor.idle" and not actual.is_empty():
		intent["action_type"] = "actor.move"
	# Movement/forced hazard damage resolves before the external primary action.
	# Burning is deliberately deferred until that action has completed below.
	LiveHazardOutcomeService.apply(actor, result, t, int(ctx.get("round", t)), logger, false)
	if bool(actor.get("is_dead", false)):
		intent["action_type"] = "actor.idle"
		intent["target_id"] = ""
	intent["movement_result"] = result
	StopShortContextService.finish(actor, intent, result, asm, logger, t)
	asm.update_passive_state_from_activation(intent, ctx, t, not actual.is_empty(), logger)
	return result


## Applies the shrine effect only after CombatActivationService has legally resolved
## the action at the final cell. Intent selection itself remains side-effect free.
func apply_live_purify_shrine(
	actor: Dictionary,
	target_id: String,
	ctx: Dictionary,
	t: int
) -> void:
	var shrine_cfg: Dictionary = ctx.get("cfg", {}).get("data", {}).get("combat", {}).get("shrine", {})
	var shrine_ref: Dictionary = {}
	for actor_value: Variant in flow_ctx.encounter_ctx.actors:
		if actor_value is Dictionary:
			var candidate: Dictionary = actor_value
			if not bool(candidate.get("is_structure", false)) or bool(candidate.get("is_dead", false)):
				continue
			# Empty target_id: the purify candidate is authored without one, so locate
			# the live shrine directly (mirrors the pre-cutover ActorStateMachine path).
			if target_id.is_empty() or str(candidate.get("id", "")) == target_id:
				shrine_ref = candidate
				break
	if shrine_ref.is_empty():
		return
	ShrineService.apply_purify_stack(shrine_ref, actor, shrine_cfg)
	logger.info(t, "actor.purified_shrine", "Purify applied to shrine", {
		"actor_id": str(actor.get("id", "")),
		"shrine_id": str(shrine_ref.get("id", "")),
		"stacks_count": (shrine_ref.get("purify_stacks", []) as Array).size(),
		"cooldown_set": int(actor.get("purify_cooldown", 0)),
	})
	var emotion_cfg: Dictionary = ctx.get("cfg", {}).get("data", {}).get("combat", {}).get("emotion", {})
	var shrine_morale: int = int(emotion_cfg.get("morale_on_shrine_purify", 5))
	var shrine_ripple: int = int(emotion_cfg.get("morale_ripple_shrine_purify", 2))
	actor["morale"] = mini(100, int(actor.get("morale", 50)) + shrine_morale)
	for actor_value: Variant in flow_ctx.encounter_ctx.actors:
		if not (actor_value is Dictionary):
			continue
		var ally: Dictionary = actor_value
		if str(ally.get("id", "")) != str(actor.get("id", "")) \
				and str(ally.get("faction", "")) == "echo" \
				and not bool(ally.get("is_dead", false)):
			ally["morale"] = mini(100, int(ally.get("morale", 50)) + shrine_ripple)


## Select a reachable extraction cell with the same inputs used by the executor.
## Setup orders the cells by column, then row, so equal costs keep the first cell.
func pursue_target(prepared: Dictionary, exit_area: Dictionary) -> Dictionary:
	var cells: Array = exit_area.get("cells", [])
	if cells.is_empty() or not bool(prepared.get("valid", false)):
		return {}
	var best: Dictionary = {}
	var best_cost := -1
	for cell: Dictionary in cells:
		var route := _pursue_route(prepared, cell)
		if route["reachable"] and (best_cost < 0 or int(route["cost"]) < best_cost):
			best = cell
			best_cost = int(route["cost"])
	return best


func _pursue_route(prepared: Dictionary, target: Dictionary) -> Dictionary:
	var context: Dictionary = prepared["movement_context"]
	return MovementPathServiceScript.shortest_path(
		context["origin"], target, context["authoritative_walkable"], context["terrain_costs"],
		context["bounds"], prepared["edge_costs"], context["occupancy"])


func _prepare_legacy_move_intent_for_activation(
	actor: Dictionary,
	intent: Dictionary,
	prepared: Dictionary
) -> void:
	if not bool(prepared.get("valid", false)):
		return
	if intent.has("planned_action"):
		return
	if str(intent.get("action_type", "")) != "actor.move":
		return
	var target_pos: Dictionary = intent.get("target_pos", {}) as Dictionary
	if target_pos.is_empty():
		return
	var movement_context: Dictionary = prepared["movement_context"] as Dictionary
	var origin: Dictionary = movement_context.get("origin", actor.get("grid_pos", {})) as Dictionary
	var is_quarry := bool(actor.get("is_quarry", false))
	var route := _pursue_route(prepared, target_pos) if is_quarry \
		else _legacy_move_route(prepared, movement_context, origin, target_pos)
	if route.is_empty():
		return
	var path: Array = route.get("path", []) as Array if bool(route.get("reachable", false)) else []
	var profile: Dictionary = prepared["profile"] as Dictionary
	var capacity: int = int(profile.get("capacity", 0))
	# Commitment is a COST budget the executor charges the hostile-control surcharge
	# against — not a step count. Use the surcharged route cost so a step into a
	# hostile-adjacent cell (cost 2) is actually funded; empty path keeps commitment 0.
	var commitment: int = 0 if path.is_empty() else mini(capacity, int(route.get("cost", path.size())))
	var plan: Dictionary = MovementActionPlanScript.build("actor.move", str(intent.get("target_id", "")))
	var fallback: Dictionary = MovementActionPlanScript.build("actor.idle", "")
	var movement_intent: Dictionary = MovementIntentScript.build(
		str(movement_context.get("mover_id", actor.get("id", ""))),
		str(movement_context.get("activation_id", "live.activation")),
		"goal.live.quarry_flee" if is_quarry else "goal.live.move",
		"option.live.quarry_flee" if is_quarry else "option.live.move",
		path,
		capacity,
		commitment,
		plan,
		fallback,
		["mode.%s" % str(flow_ctx.encounter_ctx.resolution_mode)]
	)
	var validation: Dictionary = MovementIntentScript.validate(movement_intent, origin)
	if not bool(validation.get("valid", false)):
		return
	for key_value: Variant in movement_intent.keys():
		intent[key_value] = movement_intent[key_value]
	intent["movement_purpose"] = "withdraw" if is_quarry else "advance"


func _legacy_move_route(
	prepared: Dictionary, movement_context: Dictionary, origin: Dictionary, target_pos: Dictionary
) -> Dictionary:
	var walkable: Dictionary = _movement_planning_walkable(movement_context)
	var edge_costs: Dictionary = prepared.get("edge_costs", {}) as Dictionary
	var bounds: Dictionary = movement_context.get("bounds", {}) as Dictionary
	var destination: Dictionary = target_pos
	if not bool(walkable.get(_movement_cell_key_runtime(destination), false)):
		destination = _movement_nearest_reachable_adjacent(
			origin,
			target_pos,
			walkable,
			movement_context.get("terrain_costs", {}) as Dictionary,
			bounds,
			edge_costs,
			str(movement_context.get("mover_id", ""))
		)
		if destination.is_empty():
			return {}
	return MovementPathServiceScript.shortest_path(
		origin,
		destination,
		walkable,
		movement_context.get("terrain_costs", {}) as Dictionary,
		bounds,
		edge_costs
	)


func _movement_nearest_reachable_adjacent(
	origin: Dictionary,
	center: Dictionary,
	walkable: Dictionary,
	terrain_costs: Dictionary,
	bounds: Dictionary,
	edge_costs: Dictionary = {},
	salt: String = ""
) -> Dictionary:
	var best: Dictionary = {}
	var best_cost: int = 999999
	for dc in range(-1, 2):
		for dr in range(-1, 2):
			if dc == 0 and dr == 0:
				continue
			var candidate: Dictionary = {
				"col": int(center.get("col", 0)) + dc,
				"row": int(center.get("row", 0)) + dr,
			}
			if not bool(walkable.get(_movement_cell_key_runtime(candidate), false)):
				continue
			var route: Dictionary = MovementPathServiceScript.shortest_path(
				origin,
				candidate,
				walkable,
				terrain_costs,
				bounds,
				edge_costs
			)
			if not bool(route.get("reachable", false)):
				continue
			var cost: int = int(route.get("cost", 0))
			if cost < best_cost or (cost == best_cost and _movement_destination_before(salt, candidate, best)):
				best = candidate
				best_cost = cost
	return best


func prepare_guide_spirit_activation_context(
	spirit: Dictionary,
	ectx: EncounterContext,
	combat_state: Dictionary,
	bdata: Dictionary,
	t: int
) -> Dictionary:
	var movement_cfg: Dictionary = bdata.get("combat", {}).get("movement", {}) as Dictionary
	var capacity_cfg: Dictionary = movement_cfg.get("capacity", {}) as Dictionary
	var hazard_cfg: Dictionary = movement_cfg.get("hazards", {}) as Dictionary
	if hazard_cfg.is_empty():
		return {"valid": false, "reason": "missing_hazard_config"}
	var grid_cfg: Dictionary = bdata.get("grid", {}) as Dictionary
	var bounds: Dictionary = {
		"w": GridService.get_board_cols(grid_cfg),
		"h": GridService.get_board_rows(grid_cfg),
	}
	var walkable: Dictionary = {}
	if not ectx.terrain.is_empty():
		walkable = StageTerrain.walkable_set(ectx.terrain)
		var terrain_bounds: Dictionary = ectx.terrain.get("bounds", {}) as Dictionary
		if terrain_bounds.has("w"):
			bounds["w"] = int(terrain_bounds["w"])
		if terrain_bounds.has("h"):
			bounds["h"] = int(terrain_bounds["h"])
	if walkable.is_empty():
		walkable = movement_rect_walkable(bounds)
	var perceived: Array = _movement_actor_facts(ectx.actors)
	var known_hazards: Array = _live_combat_known_hazards()
	var context: Dictionary = MovementContextScript.build(
		str(spirit.get("id", "")),
		"guide.%s.%s.%d" % [str(ectx.encounter_id), str(spirit.get("id", "")), t],
		spirit.get("grid_pos", {}) as Dictionary,
		bounds,
		walkable,
		walkable,
		_movement_occupancy(ectx.actors),
		perceived,
		_movement_relationships(spirit, perceived),
		{},
		known_hazards,
		_movement_pressure_snapshot(spirit, ectx, combat_state, bounds, walkable),
		[]
	)
	return {
		"valid": true,
		"context": context,
		"capacity_cfg": capacity_cfg,
		"hazard_ctx": {
			"triggered": {"unstable": false, "binding": false, "burning": false},
			"config": hazard_cfg,
		},
	}


## The approach stores only information the party learned before engagement. It is
## the only hazard source in a live fight. The fixed board set in MovementHazardFixtures
## stays off until V2-COMBAT-004 can draw hazards. A source that COMBAT-004 adds with a
## higher priority replaces an approach fact at the same identity.
func _live_combat_known_hazards() -> Array:
	var stage_context: Dictionary = flow_ctx.save_data.get("stage_context", {}) as Dictionary
	var approach: Dictionary = stage_context.get("encounter_approach", {}) as Dictionary
	var approach_hazards: Array = approach.get("known_hazards", []) as Array
	var winners_by_identity: Dictionary = {}
	for hazard_value: Variant in approach_hazards:
		_merge_live_combat_hazard(winners_by_identity, hazard_value, 0)

	var identities: Array = winners_by_identity.keys()
	identities.sort()
	var winners_by_id: Dictionary = {}
	for identity_value: Variant in identities:
		var candidate: Dictionary = winners_by_identity[identity_value] as Dictionary
		var hazard: Dictionary = candidate["hazard"] as Dictionary
		var hazard_id: String = str(hazard.get("id", ""))
		if not winners_by_id.has(hazard_id) \
				or int(candidate["source_priority"]) >= int((winners_by_id[hazard_id] as Dictionary)["source_priority"]):
			winners_by_id[hazard_id] = candidate

	var result: Array = []
	for identity_value: Variant in identities:
		var candidate: Dictionary = winners_by_identity[identity_value] as Dictionary
		var hazard: Dictionary = candidate["hazard"] as Dictionary
		var chosen: Dictionary = winners_by_id[str(hazard.get("id", ""))] as Dictionary
		if candidate == chosen:
			result.append(hazard.duplicate(true))
	return result


func _merge_live_combat_hazard(winners_by_identity: Dictionary, value: Variant, source_priority: int) -> void:
	if not (value is Dictionary):
		return
	var hazard: Dictionary = value as Dictionary
	var validation: Dictionary = MovementHazardFactScript.validate(hazard)
	if not bool(validation.get("valid", false)):
		return
	var hazard_type: String = str(hazard.get("hazard_type", ""))
	if not hazard_type in ["unstable", "binding", "burning"]:
		return
	var position: Dictionary = hazard["position"] as Dictionary
	var identity: String = "%d,%d:%s" % [
		int(position.get("col", 0)), int(position.get("row", 0)), hazard_type,
	]
	winners_by_identity[identity] = {
		"hazard": hazard.duplicate(true),
		"source_priority": source_priority,
	}


func movement_rect_walkable(bounds: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for col in range(int(bounds.get("w", 0))):
		for row in range(int(bounds.get("h", 0))):
			result["%d,%d" % [col, row]] = true
	return result


func _movement_occupancy(actors: Array) -> Dictionary:
	var result: Dictionary = {}
	for actor_value: Variant in actors:
		if not (actor_value is Dictionary):
			continue
		var actor: Dictionary = actor_value
		if bool(actor.get("is_dead", false)):
			continue
		var pos: Dictionary = actor.get("grid_pos", {}) as Dictionary
		if pos.is_empty():
			continue
		var cell_key: String = "%d,%d" % [int(pos.get("col", 0)), int(pos.get("row", 0))]
		var actor_id: String = str(actor.get("id", ""))
		# V2-COMBAT-002 Slice 6E: deterministic stacking guard. Two live actors on one
		# cell is latent (never observed in 3,585 activations) but not impossible, and a
		# raw last-writer-wins map makes the recorded occupant depend on `ectx.actors`
		# order. Keep the lexicographically smallest id so the same board always yields
		# the same occupancy — the mover's own origin is re-asserted by the caller.
		if result.has(cell_key) and str(result[cell_key]) <= actor_id:
			continue
		result[cell_key] = actor_id
	return result


func _movement_actor_facts(actors: Array) -> Array:
	var facts: Array = []
	for actor_value: Variant in actors:
		if not (actor_value is Dictionary):
			continue
		var actor: Dictionary = actor_value
		var hp_ratio: float = ActorService.health_ratio(actor)
		var is_dead: bool = bool(actor.get("is_dead", false))
		var is_ko: bool = bool(actor.get("is_ko", false)) or (int(actor.get("current_hp", 1)) <= 0 and not is_dead)
		var is_structure: bool = bool(actor.get("is_structure", false))
		var controlling: bool = bool(actor.get("controlling_state", true)) \
			and not is_dead and not is_ko and not is_structure
		facts.append(MovementActorFactScript.build(
			str(actor.get("id", "")),
			actor.get("grid_pos", {}) as Dictionary,
			"structure" if is_structure else str(actor.get("actor_type", "echo")),
			is_dead,
			is_ko,
			is_structure,
			bool(actor.get("is_spirit", false)),
			bool(actor.get("is_quarry", false)),
			controlling,
			hp_ratio
		))
	facts.sort_custom(func(left: Variant, right: Variant) -> bool:
		return str((left as Dictionary)["id"]) < str((right as Dictionary)["id"])
	)
	return facts


func _movement_relationships(mover: Dictionary, facts: Array) -> Dictionary:
	var result: Dictionary = {}
	var mover_faction: String = str(mover.get("faction", ""))
	for fact_value: Variant in facts:
		var fact: Dictionary = fact_value
		var actor_id: String = str(fact["id"])
		var actor_ref: Dictionary = EncounterContext.find_actor_by_id(flow_ctx.encounter_ctx.actors, actor_id)
		var faction: String = str(actor_ref.get("faction", ""))
		var relationship: String = "neutral"
		if actor_id == str(mover.get("id", "")) or faction == mover_faction:
			relationship = "friendly"
		elif mover_faction == "enemy" or faction == "enemy":
			relationship = "hostile"
		result[actor_id] = relationship
	return result


func _movement_actor_positions(actors: Array) -> Dictionary:
	var result: Dictionary = {}
	for actor_value: Variant in actors:
		if actor_value is Dictionary:
			var actor: Dictionary = actor_value
			result[str(actor.get("id", ""))] = (actor.get("grid_pos", {}) as Dictionary).duplicate(true)
	return result


func _movement_goal_by_id(goals: Array, goal_id: String) -> Dictionary:
	for goal_value: Variant in goals:
		var goal: Dictionary = goal_value
		if str(goal.get("goal_id", "")) == goal_id:
			return goal
	return {}


func _movement_pressure_snapshot(
	actor: Dictionary,
	ectx: EncounterContext,
	combat_state: Dictionary,
	bounds: Dictionary,
	walkable: Dictionary
) -> Dictionary:
	var mode: String = str(ectx.resolution_mode)
	var objective: Dictionary = _movement_objective_actor(ectx, combat_state)
	var objective_known: bool = not objective.is_empty()
	var objective_id: String = str(objective.get("id", ""))
	var objective_pos: Dictionary = objective.get("grid_pos", {}) if objective_known else {}
	var destination_region: Array = []
	var approach_region: Array = []
	var fallback_region: Array = []
	var search_region: Array = _movement_all_cells(walkable)
	if objective_known:
		destination_region = _movement_adjacent_cells(objective_pos, bounds, walkable)
		approach_region = destination_region.duplicate(true)
		fallback_region = destination_region.duplicate(true)
	if mode == EncounterResolutionModes.PURSUE and bool(actor.get("is_quarry", false)):
		destination_region = ectx.pursue_exit.get("cells", [])
	# A joined escort spirit walks on its own turn: to the destination cell, under the same gate
	# as the round-end escort step. A closed gate leaves it no destination.
	if mode == EncounterResolutionModes.GUIDE_SPIRIT and bool(actor.get("is_spirit", false)) \
			and str(combat_state.get("guide_mode", "")) == "escort" \
			and bool(combat_state.get("spirit_joins_battle", false)):
		destination_region = _joined_escort_region(actor, ectx.actors, combat_state)
		# An Echo on the destination steps aside at the round end (decision #59), so the
		# spirit walks to a cell next to it.
		if not destination_region.is_empty() and CombatRoundGuideSpiritService.destination_holder(
				ectx, destination_region[0] as Dictionary) != "":
			destination_region = _movement_adjacent_cells(destination_region[0] as Dictionary, bounds, walkable)
	var guide_mode: String = str(combat_state.get("guide_mode", "")) if mode == EncounterResolutionModes.GUIDE_SPIRIT else ""
	var faction: String = str(actor.get("faction", ""))
	var alignment: String = "objective" if bool(actor.get("is_structure", false)) else ("hostile" if faction == "enemy" else "party")
	var factual_role: String = _movement_factual_role(actor, combat_state)
	var progress_current: int = 0
	var progress_required: int = 0
	match mode:
		EncounterResolutionModes.RECOVER, EncounterResolutionModes.PURIFY_SHRINE:
			progress_current = int(combat_state.get("hold_counter", 0))
			progress_required = int((combat_state.get("objective_params", {}) as Dictionary).get("hold_rounds", 0))
		EncounterResolutionModes.PROTECT:
			progress_current = int(combat_state.get("protect_counter", 0))
			progress_required = int((combat_state.get("objective_params", {}) as Dictionary).get("duration_turns", 0))
		EncounterResolutionModes.PURSUE:
			progress_current = int(combat_state.get("contain_counter", 0))
			progress_required = int((combat_state.get("objective_params", {}) as Dictionary).get("contain_rounds", 0))
		EncounterResolutionModes.GUIDE_SPIRIT:
			progress_current = int(combat_state.get("guide_protect_counter", 0))
			progress_required = int((combat_state.get("objective_params", {}) as Dictionary).get("duration_turns", 0))
		EncounterResolutionModes.ENDURE:
			progress_current = int(combat_state.get("round_counter", 0))
			progress_required = int((combat_state.get("objective_params", {}) as Dictionary).get("duration_turns", 0))
	# -1.0 is the "no objective is perceived" sentinel and stays distinct from every
	# ratio the reader can return, including its own absent-data 1.0.
	var objective_health: float = -1.0
	if objective_known:
		objective_health = ActorService.health_ratio(objective)
	return CombatPressureSnapshotScript.build(
		mode,
		guide_mode,
		alignment,
		factual_role,
		objective_known,
		objective_id,
		objective_pos,
		destination_region,
		approach_region,
		fallback_region,
		search_region,
		_movement_purifier_id(ectx, combat_state),
		_movement_holder_id(ectx, combat_state),
		str(combat_state.get("totem_carrier_id", "")),
		str(objective_id) if mode == EncounterResolutionModes.PURSUE else "",
		str(combat_state.get("spirit_id", "")),
		objective_health,
		progress_current,
		progress_required,
		bool(combat_state.get("escort_started", false)),
		bool(combat_state.get("spirit_joins_battle", false)),
		bool(combat_state.get("totem_stolen", false)),
		["mode.%s" % mode]
	)


## The destination cell while the escort is started, not yet complete, and a living Echo (not a
## spirit) is within escort_radius of the spirit. [] otherwise.
func _joined_escort_region(spirit: Dictionary, actors: Array, combat_state: Dictionary) -> Array:
	var destination: Dictionary = {
		"col": int(combat_state.get("destination_col", -1)),
		"row": int(combat_state.get("destination_row", -1)),
	}
	if not bool(combat_state.get("escort_started", false)) \
			or bool(combat_state.get("destination_reached", false)) \
			or int(destination["col"]) < 0 or int(destination["row"]) < 0:
		return []
	var radius: int = int((combat_state.get("objective_params", {}) as Dictionary).get("escort_radius", 2))
	for actor in actors:
		if str(actor.get("faction", "")) == "echo" and not bool(actor.get("is_dead", false)) \
				and not bool(actor.get("is_spirit", false)) \
				and GridService.chebyshev_distance(actor.get("grid_pos", {}), spirit.get("grid_pos", {})) <= radius:
			return [destination]
	return []


func _movement_objective_actor(ectx: EncounterContext, combat_state: Dictionary) -> Dictionary:
	match str(ectx.resolution_mode):
		EncounterResolutionModes.PURSUE:
			for actor_value: Variant in ectx.actors:
				if actor_value is Dictionary and bool((actor_value as Dictionary).get("is_quarry", false)):
					return actor_value
		EncounterResolutionModes.GUIDE_SPIRIT:
			return EncounterContext.find_actor_by_id(ectx.actors, str(combat_state.get("spirit_id", "")))
		EncounterResolutionModes.PURIFY_SHRINE, EncounterResolutionModes.RECOVER, EncounterResolutionModes.PROTECT:
			for actor_value: Variant in ectx.actors:
				# V2-COMBAT-002 Slice 6E: mirror the `shrine_alive` liveness check in
				# _resolve_next_actor. A destroyed structure was still published as the
				# movement objective, so pressure carried objective_known=true with an
				# objective_health of 0.0 — below every 0.5 urgency threshold — and movers
				# kept advancing on a corpse instead of reading "no objective".
				if actor_value is Dictionary \
						and bool((actor_value as Dictionary).get("is_structure", false)) \
						and not bool((actor_value as Dictionary).get("is_dead", false)):
					return actor_value
	return {}


## The purifier role moves its Echo to the shrine. In a rite the anchor does that, so nobody has the role.
func _movement_purifier_id(ectx: EncounterContext, combat_state: Dictionary) -> String:
	return "" if ShrineService.rite_enabled(ectx.resolution_mode, combat_state.get("objective_params", {})) \
		else str(ectx.purifier_id)


## The Echo with the duty to stay at the objective: the RECOVER holder, or the anchor of PROTECT and of a
## shrine rite.
func _movement_holder_id(ectx: EncounterContext, combat_state: Dictionary) -> String:
	return str(combat_state.get(ProtectLineRules.ANCHOR_KEY \
		if ProtectLineRules.is_line_mode(ectx.resolution_mode) else "recover_holder_id", ""))


func _movement_factual_role(actor: Dictionary, combat_state: Dictionary) -> String:
	var actor_id: String = str(actor.get("id", ""))
	if actor_id == _movement_holder_id(flow_ctx.encounter_ctx, combat_state):
		return "holder"
	if actor_id == str(combat_state.get("totem_carrier_id", "")):
		return "carrier"
	if bool(actor.get("is_quarry", false)):
		return "quarry"
	if bool(actor.get("is_spirit", false)):
		return "spirit"
	if actor_id == _movement_purifier_id(flow_ctx.encounter_ctx, combat_state):
		return "purifier"
	return "baseline"


func _movement_adjacent_cells(center: Dictionary, bounds: Dictionary, walkable: Dictionary) -> Array:
	var cells: Array = []
	for dc in range(-1, 2):
		for dr in range(-1, 2):
			if dc == 0 and dr == 0:
				continue
			var cell: Dictionary = {"col": int(center.get("col", 0)) + dc, "row": int(center.get("row", 0)) + dr}
			var key: String = "%d,%d" % [int(cell["col"]), int(cell["row"])]
			if int(cell["col"]) >= 0 and int(cell["row"]) >= 0 \
					and int(cell["col"]) < int(bounds.get("w", 0)) \
					and int(cell["row"]) < int(bounds.get("h", 0)) \
					and bool(walkable.get(key, false)):
				cells.append(cell)
	cells.sort_custom(func(left: Variant, right: Variant) -> bool:
		var a: Dictionary = left
		var b: Dictionary = right
		if int(a["col"]) != int(b["col"]):
			return int(a["col"]) < int(b["col"])
		return int(a["row"]) < int(b["row"])
	)
	return cells


func _movement_all_cells(walkable: Dictionary) -> Array:
	var cells: Array = []
	var keys: Array = walkable.keys()
	keys.sort()
	for key_value: Variant in keys:
		var parts: PackedStringArray = str(key_value).split(",")
		if parts.size() == 2:
			cells.append({"col": int(parts[0]), "row": int(parts[1])})
	return cells
