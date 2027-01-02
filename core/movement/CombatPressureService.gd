class_name CombatPressureService
extends RefCounted

## Pure dormant adapter from perceived combat pressure to complete movement goals.

const V = preload("res://core/movement/contracts/MovementContractValidation.gd")
const ContextContract = preload("res://core/movement/contracts/MovementContext.gd")
const PressureContract = preload("res://core/movement/contracts/CombatPressureSnapshot.gd")
const GoalContract = preload("res://core/movement/contracts/MovementGoal.gd")
const ActionPlan = preload("res://core/movement/contracts/MovementActionPlan.gd")

const EscapeAuthority = preload("res://core/movement/PursueEscapeService.gd")
const ReachAuthority = preload("res://core/movement/CombatActivationService.gd")

const BUCKET_DIRECT := "direct"
const BUCKET_TACTICAL := "tactical"
const BUCKET_SAFETY := "safety"
const LOW := 0.25
const NORMAL := 0.50
const HIGH := 0.75
const CRITICAL := 1.00

## V2-COMBAT-002 Slice 4, Unit D — spatial-mode tuning.
##
## Slice 6 Phase 6A seamed these to `data.combat.movement.pressure`. They remain
## the DEFAULTS: `build_goals` takes the config block as an OPTIONAL trailing
## argument, and every key falls back to the constant below when the block (or
## the individual key) is absent or non-numeric. An absent config block is
## therefore exactly today's behaviour, never a crash and never a silent zero.
##
## Mover health at or below this ratio is a local collapse: a board fall-back
## (`withdraw`) candidate is emitted into the SAFETY bucket ALONGSIDE the ordinary
## safety engage, at HIGH urgency versus the engage's NORMAL. It therefore
## OUTRANKS the engage in that bucket's shortlist rather than replacing it — the
## engage candidate is still built, still validated, and still wins the bucket if
## the withdraw candidate is dropped (e.g. an empty derived region). Mirrors the
## 0.5 band already used for objective health.
const COLLAPSE_HEALTH := 0.5
## Chebyshev radius searched for board fall-back ground. Bounds the derived
## region without needing a count cap (a count cap would not be mirror-covariant).
const FALLBACK_RADIUS := 3
## Outer Chebyshev radius for derived interception lanes.
const INTERCEPT_LANE_RADIUS := 3
## Inner Chebyshev band for derived interception lanes. This is what stands the
## lane OFF the protected actor: band 1 is the close screen (`_screen_or_authored`),
## so the lane starts at 2. Named here because Slice 6 seams it; it was previously
## an unnamed literal at the `_lane_or_authored` call site.
const INTERCEPT_LANE_INNER_BAND := 2
## RECOVER, PROTECT, GUIDE_SPIRIT: a hostile within this Chebyshev distance of the relic,
## object or spirit is the party's CRITICAL engage target.
const OBJECTIVE_ENGAGE_RADIUS := 2

## Key names under `data.combat.movement.pressure`.
const CFG_COLLAPSE_HEALTH := "collapse_health"
const CFG_FALLBACK_RADIUS := "fallback_radius"
const CFG_INTERCEPT_LANE_INNER_BAND := "intercept_lane_inner_band"
const CFG_INTERCEPT_LANE_RADIUS := "intercept_lane_radius"
const CFG_OBJECTIVE_ENGAGE_RADIUS := "objective_engage_radius"
## Not `pressure` keys: LiveMovementContextService copies them from the objective_params of PROTECT and of a shrine rite.
const CFG_HOLD_LINE := "hold_line"
## The mover is an enemy that walks past the Echoes to the object (EnemyChoiceRules).
const CFG_WALK_PAST := "walk_past"
## The party walks to the object: its fighters take the cells that close a way to it.
const CFG_WALK_GATE := "walk_gate"
const CFG_CHASE_CARRIER := "chase_carrier"
const CFG_ENEMY_STRIKES_OBJECT := "enemy_strikes_object"
## Not a balance key: LiveMovementContextService sets it from combat_state["last_stand"].
const CFG_LAST_STAND := "last_stand"


## `pressure_cfg` is the OPTIONAL `data.combat.movement.pressure` block. Omitting
## it (or passing `{}`) selects the frozen constants above, so every existing
## caller is unaffected.
## Set in `pressure_cfg` by the live context when data.actor.protect_ally_offered is false.
const CFG_PROTECT_ALLY_OFF := "protect_ally_off"
## The goal role that only the walk up behind the front has.
const MOVE_UP_ROLE := "vanguard"


static func build_goals(
	context: Dictionary, pressure_cfg: Dictionary = {}, extraction_cells: Variant = null,
	escort_radius: int = -1
) -> Dictionary:
	var context_result: Dictionary = ContextContract.validate(context)
	if not bool(context_result["valid"]):
		return _failure(
			"invalid_context.%s" % str(context_result["reason"]),
			"context.%s" % str(context_result["field"])
		)
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	var pressure_result: Dictionary = PressureContract.validate(pressure)
	if not bool(pressure_result["valid"]):
		return _failure(
			"invalid_pressure.%s" % str(pressure_result["reason"]),
			"objective_pressure.%s" % str(pressure_result["field"])
		)
	var source_result: Dictionary = _validate_input_sources(pressure["pressure_sources"] as Array)
	if not bool(source_result["valid"]):
		return source_result
	var role_result: Dictionary = _validate_factual_role(context, pressure)
	if not bool(role_result["valid"]):
		return role_result
	if str(pressure["mover_alignment"]) == "objective" and not _is_authored_objective_mover(pressure):
		return {"valid": true, "goals": [], "bound_goal_ids": [], "may_wait": false, "reason": "", "field": ""}

	var candidates: Array = []
	var mode: String = str(pressure["mode"])
	# Filled by the first _open_cells call, so one goal build walks the board at most once.
	var open_cache: Dictionary = {}
	var leash: Dictionary = _leash(context, pressure, escort_radius, open_cache, pressure_cfg)
	match mode:
		"combat", "endure":
			_add_ordinary_combat(candidates, context, pressure, "baseline")
		"purify_shrine":
			_add_purify(candidates, context, pressure, pressure_cfg, leash, open_cache)
		"recover":
			_add_recover(candidates, context, pressure, pressure_cfg, leash, open_cache)
		"protect":
			_add_protect(candidates, context, pressure, pressure_cfg, leash, open_cache)
		"pursue":
			_add_pursue(candidates, context, pressure, extraction_cells)
		"guide_spirit":
			_add_guide(candidates, context, pressure, pressure_cfg, leash, open_cache)

	if bool(pressure_cfg.get(CFG_PROTECT_ALLY_OFF, false)):
		_guard_in_place_of_protect(candidates)

	# The anchor of PROTECT or of a shrine rite (their only leashed mover) and an enemy that strikes the
	# object do not fall back.
	if not mode in ["protect", "purify_shrine"] or (leash.is_empty() and not _strikes_object(context, pressure, pressure_cfg)):
		_add_board_fallback(candidates, context, pressure, pressure_cfg)

	var may_wait: bool = leash.is_empty() and str(pressure["factual_role"]) != "spirit"
	if may_wait:
		_give_way(candidates, context, pressure)

	var validation_result: Dictionary = _validate_candidates(candidates, context["origin"] as Dictionary)
	if not bool(validation_result["valid"]):
		return validation_result
	# PRODUCER-SIDE GOAL-ID UNIQUENESS.
	#
	# `goal_id` is "goal.<mode>.<purpose>.<role>.c<col>r<row>" — five segments, all
	# of them contract-load-bearing (MovementGoal/MovementOption both assert exactly
	# five). It therefore carries NO identity for the actor a goal concerns, so two
	# buckets can independently select goals that differ in target, region and plan
	# yet collide on id: `_add_ordinary_combat` gives every hostile the role
	# `baseline`, and two hostiles whose adjacency regions share a first cell (the
	# anchor) produce the same string.
	#
	# BehaviorArbiter rejects the WHOLE board on `duplicate_goal_id`, so a collision
	# used to cost the mover all three goals rather than one. Falling through to the
	# next-best candidate in the colliding bucket keeps 2-3 usable goals instead.
	#
	# Determinism: the bucket sequence is fixed and `_candidate_before` (unchanged)
	# remains the sole ordering authority inside a bucket, so the same state and seed
	# always skip and select the same candidates.
	var shortlisted: Array = []
	var shortlisted_ids: Dictionary = {}
	for bucket: String in [BUCKET_DIRECT, BUCKET_TACTICAL, BUCKET_SAFETY]:
		var bucket_candidates: Array = candidates.filter(
			func(item: Variant) -> bool: return str((item as Dictionary)["bucket"]) == bucket
		)
		bucket_candidates.sort_custom(Callable(CombatPressureService, "_candidate_before"))
		for candidate_value: Variant in bucket_candidates:
			var candidate_goal: Dictionary = (candidate_value as Dictionary)["goal"] as Dictionary
			var candidate_id: String = str(candidate_goal["goal_id"])
			if shortlisted_ids.has(candidate_id):
				continue
			shortlisted_ids[candidate_id] = true
			shortlisted.append(candidate_goal)
			break
	shortlisted.sort_custom(Callable(CombatPressureService, "_final_goal_before"))
	# A leashed mover must end each of these moves inside the goal region: no other route shape.
	var bound_goal_ids: Array = []
	if not leash.is_empty():
		for goal_value: Variant in shortlisted:
			if str((goal_value as Dictionary)["purpose"]) in ["engage", "intercept"]:
				bound_goal_ids.append(str((goal_value as Dictionary)["goal_id"]))
	return {"valid": true, "goals": shortlisted.duplicate(true), "bound_goal_ids": bound_goal_ids,
		"may_wait": may_wait,
		"reason": "", "field": ""}


## For a mover whose own goals give no way forward: the goals to try, in this order, until one gives
## an option. First an engage toward each other hostile with an open way, nearest by walking distance,
## tie by id. Last the move up behind the front fighter. `tried` = the goals of build_goals.
## Only for a mover with `may_wait`: a leashed mover keeps its duty cell, a spirit its own way.
## `within` >= 0: only the hostiles that the mover can stand next to in that many steps, and no move up.
static func build_waiting_goals(context: Dictionary, tried: Array, within: int = -1) -> Array:
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	var tried_ids: Array = []
	for goal: Variant in tried:
		if str((goal as Dictionary)["purpose"]) == "engage":
			tried_ids.append_array((goal as Dictionary)["relevant_actors"] as Array)
	var open: Dictionary = _open_cells(context, {})
	var ranked: Array = []
	for hostile_value: Variant in _hostiles(context):
		var hostile: Dictionary = hostile_value as Dictionary
		var region: Array = _adjacent_region(context, hostile["position"] as Dictionary, true)
		var steps: Array = region.map(func(cell: Variant) -> int:
			return int(open.get(V.canonical_cell_key(cell as Dictionary), -1))).filter(func(n: int) -> bool: return n >= 0)
		if not steps.is_empty() and not tried_ids.has(str(hostile["id"])) and (within < 0 or int(steps.min()) <= within):
			ranked.append([steps.min(), str(hostile["id"]), region])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or a[0] == b[0] and a[1] < b[1])
	var candidates: Array = []
	for entry: Array in ranked:
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "engage", "baseline", entry[2], HIGH, [entry[1]])
	var queue: Array = _queue_region(context) if within < 0 else []
	if not queue.is_empty():
		var nearest: Array = _hostiles(context).map(func(hostile: Variant) -> Array:
			return [_chebyshev(queue[0], (hostile as Dictionary)["position"] as Dictionary), str((hostile as Dictionary)["id"])])
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "engage", "baseline", queue, HIGH, [nearest.min()[1]])
	if not bool(_validate_candidates(candidates, context["origin"] as Dictionary)["valid"]):
		return []
	return candidates.map(func(candidate: Dictionary) -> Dictionary: return candidate["goal"])


## A mover that can attack and closes the only way of a friend behind it: its engage region becomes the
## cells one step away from which it can attack the same hostile, so the friend can take its cell. The next
## round the friend has a way, so the mover has no reason to go back.
static func _give_way(candidates: Array, context: Dictionary, pressure: Dictionary) -> void:
	var origin: Dictionary = context["origin"] as Dictionary
	var here: Array = candidates.filter(func(candidate: Dictionary) -> bool:
		return str(candidate["goal"]["purpose"]) == "engage" and (candidate["goal"]["destination_region"] as Array).has(origin))
	if here.is_empty():
		return
	var ground: Dictionary = (context["authoritative_walkable"] as Dictionary).duplicate()
	for key: Variant in context["occupancy"] as Dictionary:
		ground.erase(key)
	var bounds: Dictionary = context["bounds"] as Dictionary
	var hostiles: Array = _hostiles(context)
	var closed_in: bool = (context["perceived_actors"] as Array).any(func(friend: Variant) -> bool:
		var cell: Dictionary = (friend as Dictionary)["position"] as Dictionary
		if str((context["relationships"] as Dictionary).get(str((friend as Dictionary)["id"]), "")) != "friendly" \
				or not _is_living_actor(friend as Dictionary) or bool((friend as Dictionary)["is_structure"]) \
				or bool((friend as Dictionary)["is_spirit"]) or not _is_adjacent(cell, origin) \
				or _threat_distance(cell, hostiles) <= 1:
			return false
		var free: Dictionary = ground.duplicate()
		free[V.canonical_cell_key(cell)] = true
		var reach: Dictionary = {}
		_flood([cell], free, bounds, reach)
		if reach.keys().any(func(key: String) -> bool:
				return _threat_distance(V.parse_canonical_cell_key(key), hostiles) <= 1):
			return false
		free[V.canonical_cell_key(origin)] = true
		return StageTerrain.is_legal_edge(cell, origin, free, bounds))
	if not closed_in:
		return
	ground[V.canonical_cell_key(origin)] = true
	var steps: Array = StageTerrain.legal_neighbors(origin, ground, bounds)
	for candidate: Dictionary in here:
		var goal: Dictionary = candidate["goal"] as Dictionary
		var region: Array = (goal["destination_region"] as Array).filter(func(cell: Variant) -> bool: return steps.has(cell))
		if not region.is_empty():
			goal["destination_region"] = region
			goal["goal_id"] = _goal_id(pressure, "engage", str(goal["goal_id"]).get_slice(".", 3), region)


## True when an option of one of these goals ends where the mover can attack the target of the goal.
static func attacks_now(goals: Array, options: Array) -> bool:
	return goals.any(func(goal: Dictionary) -> bool:
		return str(goal["planned_primary"]["type"]) == "melee_attack" and options.any(func(option: Dictionary) -> bool:
			return str(option["goal_id"]) == str(goal["goal_id"]) \
				and (goal["destination_region"] as Array).has(option["destination"])))


## Ids of the engage and pursue goals to drop: the mover can attack a hostile in this activation, and
## these lead to a hostile that it cannot attack yet. A goal of duty stays: the objective itself, and a
## hostile next to the objective while no hostile that the mover can attack is next to it.
static func far_engage_goal_ids(context: Dictionary, goals: Array, options: Array) -> Array:
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	var anchor: Dictionary = _duty_anchor(context, pressure)
	var at_anchor := func(goal: Dictionary) -> bool:
		var target: Dictionary = _actor_by_id(context, str(goal["planned_primary"]["target_id"]))
		return not anchor.is_empty() and _is_adjacent(target["position"] as Dictionary, anchor)
	var near: Array = []
	var far: Array = []
	for goal: Dictionary in goals:
		if str(goal["planned_primary"]["type"]) == "melee_attack":
			(near if attacks_now([goal], options) else far).append(goal)
	if near.is_empty():
		return []
	var on_duty: bool = near.any(at_anchor)
	return far.filter(func(goal: Dictionary) -> bool:
		return str(goal["purpose"]) == "engage" \
			and str(goal["planned_primary"]["target_id"]) != str(pressure["objective_id"]) \
			and str(goal["planned_primary"]["target_id"]) != str(pressure["spirit_id"]) \
			and (on_duty or not at_anchor.call(goal))
	).map(func(goal: Dictionary) -> String: return str(goal["goal_id"]))


## The options of `goals`, in goal order, after a near goal takes the place of the goals in `far_ids`. A goal
## id names a cell and not an enemy, so the near goal can have the id of a far goal. The options of the far
## goals leave first: an option that plans another enemy than its goal makes the arbiter refuse the board.
static func options_with_near(goals: Array, options: Array, far_ids: Array, near_options: Array) -> Array:
	var pool: Array = options.filter(func(option: Dictionary) -> bool:
		return not far_ids.has(str(option["goal_id"]))) + near_options
	var out: Array = []
	for goal: Dictionary in goals:
		out.append_array(pool.filter(func(option: Dictionary) -> bool:
			return str(option["goal_id"]) == str(goal["goal_id"])))
	return out


## The cell that a party mover defends, or {}: a stolen or destroyed objective is not defended.
static func _duty_anchor(context: Dictionary, pressure: Dictionary) -> Dictionary:
	if str(pressure["mover_alignment"]) != "party" or bool(pressure["totem_stolen"]):
		return {}
	var objective: Dictionary = _actor_by_id(context, str(
		pressure["spirit_id"] if str(pressure["mode"]) == "guide_spirit" else pressure["objective_id"]))
	if objective.is_empty():
		return pressure["objective_position"] as Dictionary
	return objective["position"] as Dictionary if _is_living_actor(objective) else {}


## The nearest cells to the enemies that the mover can walk to with each step nearer. A living fighter
## counts as ground for the distance, but not for the walk: the mover goes up to the fighter in its way and
## never takes a detour. A detour step loses distance, and the next round takes it back.
static func _queue_region(context: Dictionary) -> Array:
	var field: Dictionary = _front_steps(context)
	var ground: Dictionary = field["ground"]
	var steps: Dictionary = field["steps"]
	var bounds: Dictionary = context["bounds"] as Dictionary
	var origin: Dictionary = context["origin"] as Dictionary
	for key: Variant in context["occupancy"] as Dictionary:
		ground.erase(key)
	ground[V.canonical_cell_key(origin)] = true
	var best: Array = []
	var layer: Dictionary = {V.canonical_cell_key(origin): origin}
	while not layer.is_empty():
		var nearer: Dictionary = {}
		for key: String in layer:
			for next: Variant in StageTerrain.legal_neighbors(layer[key] as Dictionary, ground, bounds):
				var next_key: String = V.canonical_cell_key(next as Dictionary)
				if steps.has(next_key) and steps.has(key) and int(steps[next_key]) < int(steps[key]):
					nearer[next_key] = next
		if not nearer.is_empty():
			best = nearer.values()
		layer = nearer
	return _canonical_cells(best)


## The walking distance from each cell to the nearest cell next to an enemy, as if no fighter stood
## in the way (a structure does). "ground" = the walkable cells without the structures.
static func _front_steps(context: Dictionary) -> Dictionary:
	var ground: Dictionary = (context["authoritative_walkable"] as Dictionary).duplicate()
	for actor: Variant in context["perceived_actors"] as Array:
		if bool((actor as Dictionary)["is_structure"]):
			ground.erase(V.canonical_cell_key((actor as Dictionary)["position"] as Dictionary))
	var bounds: Dictionary = context["bounds"] as Dictionary
	var fronts: Dictionary = {}
	for hostile: Variant in _hostiles(context):
		var center: Dictionary = (hostile as Dictionary)["position"] as Dictionary
		for col: int in range(int(center["col"]) - 1, int(center["col"]) + 2):
			for row: int in range(int(center["row"]) - 1, int(center["row"]) + 2):
				var cell: Dictionary = {"col": col, "row": row}
				if cell != center and ground.has(V.canonical_cell_key(cell)):
					fronts[V.canonical_cell_key(cell)] = cell
	var steps: Dictionary = {}
	_flood(fronts.values(), ground, bounds, steps)
	return {"ground": ground, "steps": steps}


## Move up behind the front: the goal to the free cell nearest to an enemy, for a mover whose own
## side or other fighters close every way to a cell next to an enemy. {} when a way is open (also when
## the mover can strike now: its own cell is then next to an enemy), or when
## no free cell within `max_steps` is nearer than the mover's own. "Nearer" is measured over the
## ground only, so a mover never walks to and fro. Ties: fewer steps, then the cell key. It does not
## end next to a spirit that is being led.
static func move_up_goal(context: Dictionary, max_steps: int) -> Dictionary:
	var hostiles: Array = _hostiles(context)
	if hostiles.is_empty() or max_steps < 1:
		return {}
	var open: Dictionary = _open_cells(context, {})
	if hostiles.any(func(hostile: Variant) -> bool:
			return _reaches(_adjacent_region(context, (hostile as Dictionary)["position"] as Dictionary, true), open)):
		return {}
	var field: Dictionary = _front_steps(context)
	var steps: Dictionary = field["steps"]
	var origin: Dictionary = context["origin"] as Dictionary
	var origin_key: String = V.canonical_cell_key(origin)
	if not steps.has(origin_key):
		return {}
	var free: Dictionary = (field["ground"] as Dictionary).duplicate()
	for key: Variant in context["occupancy"] as Dictionary:
		free.erase(key)
	free[origin_key] = true
	var pressure: Dictionary = context["objective_pressure"] as Dictionary
	var led: Dictionary = {}
	if bool(pressure["escort_started"]) and str(pressure["factual_role"]) != "spirit":
		led = _actor_by_id(context, str(pressure["spirit_id"]))
	var bounds: Dictionary = context["bounds"] as Dictionary
	var walked: Dictionary = {origin_key: 0}
	var layer: Array = [origin]
	var best: Array = [int(steps[origin_key]), 0, "", {}]
	for walk: int in range(1, max_steps + 1):
		var next_layer: Array = []
		for cell: Variant in layer:
			for next: Variant in StageTerrain.legal_neighbors(cell as Dictionary, free, bounds):
				var key: String = V.canonical_cell_key(next as Dictionary)
				if walked.has(key):
					continue
				walked[key] = walk
				next_layer.append(next)
				if not steps.has(key) or (not led.is_empty() \
						and _is_adjacent(next as Dictionary, led["position"] as Dictionary)):
					continue
				var entry: Array = [int(steps[key]), walk, key, next]
				if entry[0] < best[0] or entry[0] == best[0] and not (best[3] as Dictionary).is_empty() \
						and (entry[1] < best[1] or entry[1] == best[1] and key < str(best[2])):
					best = entry
		layer = next_layer
	if (best[3] as Dictionary).is_empty():
		return {}
	var nearest: Array = hostiles.map(func(hostile: Variant) -> Array:
		return [_chebyshev(best[3], (hostile as Dictionary)["position"] as Dictionary), str((hostile as Dictionary)["id"])])
	var candidates: Array = []
	_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "engage", MOVE_UP_ROLE, [best[3]], HIGH, [nearest.min()[1]])
	if candidates.is_empty() or not bool(_validate_candidates(candidates, origin)["valid"]):
		return {}
	return candidates[0]["goal"]


## {"anchor", "radius"}: the cells a party mover must stay in to keep its duty, or {}.
## RECOVER keeper (see _keeps_relic), PROTECT and shrine rite anchor (role "holder" while the line is held): the
## cells next to the relic or object. GUIDE_SPIRIT escort, once started: the
## escort_radius of the spirit, for the only living Echo (not the spirit) inside it.
static func _leash(
	context: Dictionary, pressure: Dictionary, escort_radius: int, open_cache: Dictionary,
	pressure_cfg: Dictionary = {}
) -> Dictionary:
	if str(pressure["mover_alignment"]) != "party":
		return {}
	if str(pressure["mode"]) in ["recover", "protect", "purify_shrine"]:
		var relic: Dictionary = pressure["objective_position"] as Dictionary
		var keeps: bool = _keeps_relic(context, pressure) if str(pressure["mode"]) == "recover" \
			else _holds_line(pressure, pressure_cfg) and str(pressure["factual_role"]) == "holder"
		if relic.is_empty() or not keeps:
			return {}
		# No open way to the relic: the mover has no duty cell to keep, so it fights its way.
		if not _is_adjacent(context["origin"] as Dictionary, relic) \
				and not _reaches(pressure["destination_region"] as Array, _open_cells(context, open_cache)):
			return {}
		return {"anchor": relic, "radius": 1}
	if str(pressure["mode"]) != "guide_spirit" or str(pressure["guide_mode"]) != "escort" \
			or str(pressure["factual_role"]) == "spirit" or not bool(pressure["escort_started"]) \
			or escort_radius < 0:
		return {}
	var spirit: Dictionary = _actor_by_id(context, str(pressure["spirit_id"]))
	if not _is_living_actor(spirit):
		return {}
	var anchor: Dictionary = spirit["position"] as Dictionary
	if _chebyshev(context["origin"] as Dictionary, anchor) > escort_radius:
		return {}
	var relationships: Dictionary = context["relationships"] as Dictionary
	for actor_value: Variant in context["perceived_actors"] as Array:
		var other: Dictionary = actor_value as Dictionary
		if str(other["id"]) != str(context["mover_id"]) \
				and str(relationships.get(str(other["id"]), "")) == "friendly" \
				and _is_living_actor(other) and not bool(other["is_structure"]) \
				and not bool(other["is_spirit"]) \
				and _chebyshev(other["position"] as Dictionary, anchor) <= escort_radius:
			return {}
	return {"anchor": anchor, "radius": escort_radius}


## The cells the mover can walk to now, each with its number of steps: an occupied cell is closed.
## `cache` holds the result; it is never empty after a call, because the origin is always open.
static func _open_cells(context: Dictionary, cache: Dictionary) -> Dictionary:
	if not cache.is_empty():
		return cache
	var ground: Dictionary = (context["authoritative_walkable"] as Dictionary).duplicate()
	for key: Variant in context["occupancy"] as Dictionary:
		ground.erase(key)
	var origin: Dictionary = context["origin"] as Dictionary
	ground[V.canonical_cell_key(origin)] = true
	_flood([origin], ground, context["bounds"] as Dictionary, cache)
	return cache


## Fills `steps` with the walking distance from the nearest cell of `sources` over `ground`.
static func _flood(sources: Array, ground: Dictionary, bounds: Dictionary, steps: Dictionary) -> void:
	for cell: Variant in sources:
		steps[V.canonical_cell_key(cell as Dictionary)] = 0
	var layer: Array = sources
	var distance: int = 0
	while not layer.is_empty():
		distance += 1
		var next_layer: Array = []
		for cell: Variant in layer:
			for next: Variant in StageTerrain.legal_neighbors(cell as Dictionary, ground, bounds):
				var key: String = V.canonical_cell_key(next as Dictionary)
				if not steps.has(key):
					steps[key] = distance
					next_layer.append(next)
		layer = next_layer


static func _reaches(region: Array, open: Dictionary) -> bool:
	return region.any(func(cell: Variant) -> bool: return open.has(V.canonical_cell_key(cell as Dictionary)))


## True for the holder, and for the only living Echo next to the relic: if it leaves, the count
## goes back to 0.
static func _keeps_relic(context: Dictionary, pressure: Dictionary) -> bool:
	if str(pressure["factual_role"]) == "holder":
		return true
	var relic: Dictionary = pressure["objective_position"] as Dictionary
	if relic.is_empty() or not _is_adjacent(context["origin"] as Dictionary, relic):
		return false
	return not (context["perceived_actors"] as Array).any(func(other: Variant) -> bool:
		return str((other as Dictionary)["id"]) != str(context["mover_id"]) \
			and str((context["relationships"] as Dictionary).get(str((other as Dictionary)["id"]), "")) == "friendly" \
			and _is_living_actor(other as Dictionary) and not bool((other as Dictionary)["is_structure"]) \
			and _is_adjacent((other as Dictionary)["position"] as Dictionary, relic))


static func _leashed(region: Array, leash: Dictionary) -> Array:
	if leash.is_empty():
		return region
	return region.filter(func(cell: Variant) -> bool:
		return _chebyshev(cell as Dictionary, leash["anchor"] as Dictionary) <= int(leash["radius"]))


## True when the mover can attack a hostile from its own cell. It then gets no engage toward a far
## hostile: with both goals the better score can change each round, and the mover walks to and fro.
static func _can_strike_now(context: Dictionary, hostiles: Array) -> bool:
	return hostiles.any(func(hostile: Variant) -> bool: return ReachAuthority.in_reach(
		context["origin"] as Dictionary, (hostile as Dictionary)["position"] as Dictionary, "melee_attack"))


static func _add_ordinary_combat(
	candidates: Array, context: Dictionary, pressure: Dictionary, goal_role: String
) -> void:
	var hostiles: Array = _hostiles(context)
	var strikes: bool = _can_strike_now(context, hostiles)
	for hostile_value: Variant in hostiles:
		var hostile: Dictionary = hostile_value as Dictionary
		if ReachAuthority.in_reach(
			context["origin"] as Dictionary, hostile["position"] as Dictionary, "melee_attack"
		):
			# Already able to strike: the region keeps the mover's own cell, so staying
			# and attacking is a candidate rather than only the cells around the target.
			var adjacent_region: Array = _adjacent_region(context, hostile["position"] as Dictionary, true)
			_add_goal(
				candidates, BUCKET_DIRECT, context, pressure, "engage", goal_role,
				adjacent_region, NORMAL, [str(hostile["id"])]
			)
			continue
		# A non-adjacent hostile gets ONE goal. This used to emit an `advance`
		# (TACTICAL/HIGH, plans actor.move) AND an `engage` (SAFETY/NORMAL, plans
		# melee_attack) over the SAME region and SAME path, differing only in what they
		# do on arrival. `_final_goal_before` orders the shortlist by urgency DESCENDING,
		# so the action-less advance always won: a mover that closed to melee range could
		# not attack, because attacking was never the declared action. Measured live, 80%
		# of enemy activations produced no action at all (7 swings across 35 enemy-rounds),
		# contradicting docs/movement-model.md §8.1 ("normal movement may be followed by
		# one legal action") and §22.4 ("move then attack resolves in order").
		#
		# `engage` takes the TACTICAL slot rather than staying in SAFETY, because
		# _add_board_fallback emits `withdraw` into SAFETY at HIGH under collapse and only
		# one goal per bucket survives. Left in SAFETY it would be EVICTED, leaving a
		# wounded mover with "run away" as its only goal — the regression
		# movement/pressure/config_collapse_health_seam and
		# movement/spatial/withdraw_distinct_from_advance exist to catch. In TACTICAL both
		# survive and the arbiter weighs retreat against engaging, which is what those
		# tests actually assert.
		#
		# TACTICAL is free wherever this runs: in combat/endure it held only the advance
		# duplicate being removed, and _add_purify's fallthrough to _add_ordinary_combat
		# RETURNS immediately. The `engage baseline` goals in the other objective modes
		# come from _add_truthful_engage (BUCKET_SAFETY), not from here, so those modes
		# are untouched.
		if strikes:
			continue
		var region: Array = _adjacent_region(context, hostile["position"] as Dictionary, true)
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "engage", goal_role, region, HIGH, [str(hostile["id"])])


static func _add_purify(
	candidates: Array, context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary = {},
	leash: Dictionary = {}, open_cache: Dictionary = {}
) -> void:
	# Shrine rite: the anchor stays at the shrine, the other Echoes go to the enemies, the enemies go to
	# the shrine at every level of its health.
	if bool(pressure["objective_known"]) and _holds_line(pressure, pressure_cfg):
		if not leash.is_empty():
			_add_line_anchor(candidates, context, pressure, leash, open_cache)
		elif str(pressure["mover_alignment"]) == "party":
			_add_line_fighter(candidates, context, pressure, pressure_cfg, open_cache)
		else:
			_add_object_attacker(candidates, context, pressure, pressure_cfg, "breaker")
			if not bool(pressure_cfg.get(CFG_WALK_PAST, false)):
				_add_truthful_engage(candidates, context, pressure)
		return
	if not bool(pressure["objective_known"]):
		_add_goal(candidates, BUCKET_DIRECT, context, pressure, "read", "baseline", pressure["search_region"] as Array, LOW, [])
		_add_truthful_engage(candidates, context, pressure)
		return
	var health: float = float(pressure["objective_health_ratio"])
	# A negative ratio means the objective carries no health fact. There is nothing to
	# anchor on, so the mode degrades to ordinary combat.
	if health < 0.0:
		_add_ordinary_combat(candidates, context, pressure, "baseline")
		return
	# `health < 0.5` used to gate the WHOLE branch below. A 200-hp shrine losing 5 a
	# round reaches that at round 20; these encounters end around round 5, so no part
	# of the mode's identity had ever run in a live fight. The PURIFIER is now anchored
	# at every level of shrine health, and health scales its urgency instead
	# (`_shrine_urgency`): a healthy shrine is a lower call than a failing one, not no
	# call at all.
	#
	# The other three roles stay behind the threshold, and that is a MEASURED limit,
	# not an oversight. Purifying wins nothing — PURIFY_SHRINE is won by
	# `all_enemies_defeated` (CombatState.check_end_condition) — so anchoring the
	# protector, the blocker and the hostile breaker from round 1 puts four of five
	# Echoes on guard duty and stalls the only win the mode has: measured over 20
	# seeded encounters it took victories from 20/20 to 17/20 (one shrine destroyed,
	# two unresolved at 30 rounds). See docs/stories/v2-combat-003/handoff.md §18.
	var shrine_failing: bool = health < 0.5
	var alignment: String = str(pressure["mover_alignment"])
	var role: String = str(pressure["factual_role"])
	if role == "purifier":
		# Reach, never adjacency: `actor.purify_shrine` is in ACTION_RANGES, so a later
		# story that raises its value moves this branch with it (handoff §17).
		var in_reach: bool = ReachAuthority.in_reach(
			context["origin"] as Dictionary,
			pressure["objective_position"] as Dictionary,
			"actor.purify_shrine"
		)
		if in_reach:
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "hold", "purifier", [context["origin"]], _shrine_urgency(CRITICAL, shrine_failing), [str(pressure["objective_id"])])
		else:
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "advance", "purifier", pressure["destination_region"] as Array, _shrine_urgency(CRITICAL, shrine_failing), [str(pressure["objective_id"])])
	elif not shrine_failing:
		_add_ordinary_combat(candidates, context, pressure, "baseline")
		return
	elif alignment == "party":
		_add_goal(candidates, BUCKET_DIRECT, context, pressure, "protect", "protector", pressure["destination_region"] as Array, HIGH, [str(pressure["objective_id"])])
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "intercept", "blocker", pressure["approach_region"] as Array, HIGH, [str(pressure["objective_id"])])
	elif alignment == "hostile":
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "advance", "breaker", pressure["approach_region"] as Array, HIGH, [str(pressure["objective_id"])])
		_add_objective_engage(candidates, BUCKET_DIRECT, context, pressure, "breaker", NORMAL)
	_add_truthful_engage(candidates, context, pressure)


## One urgency band lower while the shrine is above the failing threshold, the full
## band once it is below. The four urgency constants are 0.25 apart, so one
## subtraction is the step; LOW is the floor.
static func _shrine_urgency(base: float, shrine_failing: bool) -> float:
	return base if shrine_failing else maxf(LOW, base - LOW)


static func _add_recover(
	candidates: Array, context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary = {},
	leash: Dictionary = {}, open_cache: Dictionary = {}
) -> void:
	var alignment: String = str(pressure["mover_alignment"])
	var role: String = str(pressure["factual_role"])
	# One Echo stays at the relic; the others stop the enemies.
	if alignment == "party" and _holds_line(pressure, pressure_cfg) and not _keeps_relic(context, pressure):
		_add_line_fighter(candidates, context, pressure, pressure_cfg, open_cache)
		return
	if alignment == "party" and _keeps_relic(context, pressure):
		if _is_adjacent(context["origin"] as Dictionary, pressure["objective_position"] as Dictionary):
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "hold", "holder", [context["origin"]], CRITICAL, [str(pressure["objective_id"])])
		else:
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "advance", "holder", pressure["destination_region"] as Array, CRITICAL, [str(pressure["objective_id"])])
	elif alignment == "party":
		_add_goal(candidates, BUCKET_DIRECT, context, pressure, "advance", "runner", pressure["destination_region"] as Array, CRITICAL, [str(pressure["objective_id"])])
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "intercept", "screener", pressure["approach_region"] as Array, HIGH, [str(pressure["objective_id"])])
	elif alignment == "hostile":
		var holder: Dictionary = _actor_by_id(context, str(pressure["holder_id"]))
		if _is_living_actor(holder):
			var holder_region: Array = _adjacent_region(context, holder["position"] as Dictionary, false)
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "advance", "breaker", holder_region, CRITICAL, [str(holder["id"])])
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "intercept", "blocker", pressure["approach_region"] as Array, HIGH, [str(pressure["objective_id"])])
	_add_defence_engage(candidates, context, pressure, pressure_cfg, leash, open_cache)


static func _add_protect(
	candidates: Array, context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary = {},
	leash: Dictionary = {}, open_cache: Dictionary = {}
) -> void:
	var alignment: String = str(pressure["mover_alignment"])
	var role: String = str(pressure["factual_role"])
	if alignment == "hostile" and role == "carrier" and bool(pressure["totem_stolen"]):
		_add_ordinary_combat(candidates, context, pressure, "baseline")
		return
	if not leash.is_empty():
		_add_line_anchor(candidates, context, pressure, leash, open_cache)
		return
	if alignment == "party" and _holds_line(pressure, pressure_cfg):
		_add_line_fighter(candidates, context, pressure, pressure_cfg, open_cache)
		return
	if alignment == "party" and role == "holder" and not _holds_line(pressure, pressure_cfg):
		_add_goal(candidates, BUCKET_DIRECT, context, pressure, "hold", "holder", [context["origin"]], CRITICAL, [str(pressure["objective_id"])])
	elif alignment == "party" and bool(pressure["totem_stolen"]):
		var carrier: Dictionary = _actor_by_id(context, str(pressure["carrier_id"]))
		var carrier_cutoff: Array = pressure["approach_region"] as Array
		var chase: bool = bool(pressure_cfg.get(CFG_CHASE_CARRIER, false)) and _is_living_actor(carrier)
		if _is_living_actor(carrier):
			var carrier_region: Array = _adjacent_region(context, carrier["position"] as Dictionary, true)
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "pursue", "hunter", carrier_region, CRITICAL, [str(carrier["id"])])
			# §13.4 "focus or cut off the enemy carrier" — the fleeing carrier is an
			# escaper, so its cutoff is projected from its own traversable escape
			# graph rather than from the objective-approach lane (which points the
			# wrong way once custody has already been taken).
			carrier_cutoff = _region_or(
				_cutoff_region(context, carrier["position"] as Dictionary),
				pressure["approach_region"] as Array
			)
		if not chase:  # the planned action of a cut-off is a guard, never an attack
			_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "cut_off", "blocker", carrier_cutoff, HIGH, [str(pressure["carrier_id"])])
	elif alignment == "party":
		_add_goal(candidates, BUCKET_DIRECT, context, pressure, "protect", "protector", _screen_or_authored(context, pressure, pressure["objective_position"] as Dictionary), HIGH, [str(pressure["objective_id"])])
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "intercept", "blocker", _lane_or_authored(context, pressure, pressure["objective_position"] as Dictionary, pressure_cfg), HIGH, [str(pressure["objective_id"])])
	elif alignment == "hostile":
		_add_object_attacker(candidates, context, pressure, pressure_cfg, "custody_threat")
		if bool(pressure_cfg.get(CFG_WALK_PAST, false)):
			return
	_add_defence_engage(candidates, context, pressure, pressure_cfg, {}, open_cache)


## An Echo of the line that is not the anchor: engage goals only, no protect or intercept.
static func _add_line_fighter(
	candidates: Array, context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary, open_cache: Dictionary
) -> void:
	_add_defence_engage(candidates, context, pressure, pressure_cfg, {}, open_cache)
	if candidates.is_empty():
		_add_goal(candidates, BUCKET_DIRECT, context, pressure, "hold", "baseline", [context["origin"]], HIGH, [str(pressure["objective_id"])])


## An enemy that goes to the object of PROTECT or of a shrine rite and attacks it.
static func _add_object_attacker(
	candidates: Array, context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary, advance_role: String
) -> void:
	if _strikes_object(context, pressure, pressure_cfg):
		# It is there: "advance" would only walk it round the object. The attack takes its urgency.
		_add_objective_engage(candidates, BUCKET_DIRECT, context, pressure, "breaker", CRITICAL, true)
		return
	_add_goal(candidates, BUCKET_DIRECT, context, pressure, "advance", advance_role, pressure["destination_region"] as Array, CRITICAL, [str(pressure["objective_id"])])
	_add_objective_engage(candidates, BUCKET_TACTICAL, context, pressure, "breaker", NORMAL)


## With enemy_strikes_object: an enemy next to the object, but not the carrier.
static func _strikes_object(context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary) -> bool:
	var objective: Dictionary = pressure["objective_position"] as Dictionary
	return bool(pressure_cfg.get(CFG_ENEMY_STRIKES_OBJECT, false)) \
		and str(pressure["mover_alignment"]) == "hostile" and str(pressure["factual_role"]) != "carrier" \
		and not objective.is_empty() and _is_adjacent(context["origin"] as Dictionary, objective)


static func _holds_line(pressure: Dictionary, pressure_cfg: Dictionary) -> bool:
	return bool(pressure_cfg.get(CFG_HOLD_LINE, false)) and not bool(pressure["totem_stolen"])


## The anchor uses only the cells next to the object: it attacks from one, else it holds or
## returns. An enemy that it cannot reach from such a cell gets no goal.
static func _add_line_anchor(
	candidates: Array, context: Dictionary, pressure: Dictionary, leash: Dictionary, open_cache: Dictionary
) -> void:
	var open: Dictionary = _open_cells(context, open_cache)
	for hostile_value: Variant in _hostiles(context):
		var hostile: Dictionary = hostile_value as Dictionary
		var region: Array = _leashed(_adjacent_region(context, hostile["position"] as Dictionary, true), leash)
		if _reaches(region, open):
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "engage", "holder", region, CRITICAL, [str(hostile["id"])])
	if _is_adjacent(context["origin"] as Dictionary, leash["anchor"] as Dictionary):
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "hold", "holder", [context["origin"]], HIGH, [str(pressure["objective_id"])])
	else:
		_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "advance", "holder", pressure["destination_region"] as Array, HIGH, [str(pressure["objective_id"])])


static func _add_pursue(
	candidates: Array, context: Dictionary, pressure: Dictionary, extraction_cells: Variant
) -> void:
	var alignment: String = str(pressure["mover_alignment"])
	var role: String = str(pressure["factual_role"])
	if role == "quarry":
		_add_goal(candidates, BUCKET_DIRECT, context, pressure, "withdraw", "quarry", pressure["destination_region"] as Array, CRITICAL, [])
		return
	if alignment == "party":
		var quarry: Dictionary = _actor_by_id(context, str(pressure["quarry_id"]))
		var engaged_elsewhere: Array = []
		if _is_living_actor(quarry) and bool(quarry["is_quarry"]):
			var quarry_region: Array = _adjacent_region(context, quarry["position"] as Dictionary, true)
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "pursue", "hunter", quarry_region, CRITICAL, [str(quarry["id"])])
			engaged_elsewhere.append(str(quarry["id"]))
		# §13.6 — "cutoff projection from the quarry's traversable escape graph
		# rather than geometric direction". Cutoff TARGETING is the one place where
		# the escape graph outranks authored regions: an authored containment region
		# describes desirable ground, but only the quarry's real traversable corridor
		# describes ground that actually cuts the quarry off. When a corridor exists
		# it is therefore PRIMARY. Authored containment terrain remains the fallback
		# for when no corridor can be projected (quarry gone, unreachable, or fully
		# contained), and the geometric approach lane remains the last resort.
		#
		# This overrides ONLY cutoff targeting. Escape timing, containment timing and
		# quarry capacity/economy are untouched, and every other mode's authored
		# regions still win.
		var corridor: Array = []
		if _is_living_actor(quarry) and bool(quarry["is_quarry"]):
			corridor = _cutoff_region(context, quarry["position"] as Dictionary, extraction_cells)
		if not corridor.is_empty():
			_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "cut_off", "blocker", corridor, HIGH, [str(pressure["quarry_id"])])
		elif not (pressure["fallback_region"] as Array).is_empty():
			_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "cut_off", "blocker", pressure["fallback_region"] as Array, HIGH, [str(pressure["quarry_id"])])
		elif not (pressure["approach_region"] as Array).is_empty():
			_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "intercept", "blocker", pressure["approach_region"] as Array, HIGH, [str(pressure["quarry_id"])])
		_add_truthful_engage(candidates, context, pressure, engaged_elsewhere)


static func _add_guide(
	candidates: Array, context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary = {},
	leash: Dictionary = {}, open_cache: Dictionary = {}
) -> void:
	var alignment: String = str(pressure["mover_alignment"])
	var role: String = str(pressure["factual_role"])
	var spirit: Dictionary = _actor_by_id(context, str(pressure["spirit_id"]))
	var spirit_is_active: bool = (
		_is_living_actor(spirit)
		and bool(spirit.get("is_spirit", false))
	)
	if role == "spirit" and not bool(pressure["spirit_joins_battle"]):
		if spirit_is_active:
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "advance", "spirit", pressure["destination_region"] as Array, CRITICAL, [str(pressure["objective_id"])])
		return
	if role == "spirit" and bool(pressure["spirit_joins_battle"]):
		if spirit_is_active:
			# The region is the escort destination while the escort gate is open, else [] and
			# no goal is added (LiveMovementContextService._joined_escort_region).
			if str(pressure["guide_mode"]) == "escort" and alignment == "party":
				_add_goal(candidates, BUCKET_DIRECT, context, pressure, "advance", "spirit", pressure["destination_region"] as Array, CRITICAL, [str(pressure["objective_id"])])
			_add_ordinary_combat(candidates, context, pressure, "spirit")
		return
	if alignment == "party":
		if spirit_is_active:
			var purpose: String = "escort" if str(pressure["guide_mode"]) == "escort" else "protect"
			# §13.7 — the spirit is a MOVING anchor, so a derived screen/rear-guard is
			# taken around the spirit's live position when no authored region exists.
			var spirit_position: Dictionary = spirit["position"] as Dictionary
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, purpose, "protector", _screen_or_authored(context, pressure, spirit_position), HIGH, [str(pressure["spirit_id"])])
			_add_goal(candidates, BUCKET_TACTICAL, context, pressure, "intercept", "rear_guard", _leashed(_lane_or_authored(context, pressure, spirit_position, pressure_cfg), leash), HIGH, [str(pressure["spirit_id"])])
		_add_defence_engage(candidates, context, pressure, pressure_cfg, leash, open_cache)
	elif alignment == "hostile":
		if spirit_is_active:
			_add_goal(candidates, BUCKET_DIRECT, context, pressure, "advance", "escort_threat", pressure["destination_region"] as Array, CRITICAL, [str(pressure["spirit_id"])])
			_add_actor_engage(candidates, BUCKET_TACTICAL, context, pressure, "breaker", NORMAL, str(pressure["spirit_id"]))
		_add_truthful_engage(candidates, context, pressure, [str(pressure["spirit_id"])])
	else:
		_add_truthful_engage(candidates, context, pressure)


# ---------------------------------------------------------------------------
# V2-COMBAT-002 Slice 4, Unit D — SPATIAL REALISATION (pure, dormant)
#
# Every helper below is a pure function of the supplied context/pressure facts:
# no RNG, no OS time, no mutation, no live state. They publish REGIONS ONLY —
# none of them decides win/loss, custody transfer, or objective progress. Those
# remain owned by the round-end objective layer (and, for custody, Unit C).
#
# Authority rule (uniform across this unit): a region supplied by the objective
# authority is always preferred. These helpers only derive a spatially real
# region where the authority is SILENT (empty region) and the goal would
# otherwise be dropped or approximated by geometric direction.
#
# Mirror-safety: every predicate below is expressed in Chebyshev distance or in
# reachability over the walkable set. Both are invariant under horizontal /
# vertical mirroring and transposition, so derived MEMBERSHIP is mirror-
# covariant. Region ORDER is not a claim of this unit: `_add_goal` re-sorts every
# region through `V.canonical_position_array`. Region size is bounded by a value
# predicate (a radius), never by a count cap — a count cap would break mirror
# covariance by tie-breaking on raw coordinates.
# ---------------------------------------------------------------------------


## Board fall-back under local collapse (§13.4 "move toward fallback terrain when
## current custody is failing", §13.5 "controlled fallback ... when the line
## breaks"). Uses the EXISTING `withdraw` purpose — this is a tactical board
## fall-back, NOT withdrawal from the encounter (that stays RetreatService).
##
## Dormant gate: only a collapsing mover falls back, so a healthy board is
## completely unaffected. Objective-aligned movers (quarry / non-joining spirit)
## are excluded outright so PURSUE quarry timing and economy stay untouched.
static func _add_board_fallback(
	candidates: Array, context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary = {}
) -> void:
	if str(pressure["mover_alignment"]) == "objective" or bool(pressure_cfg.get(CFG_LAST_STAND, false)):
		return
	var mover: Dictionary = _actor_by_id(context, str(context["mover_id"]))
	if not _is_living_actor(mover):
		return
	if float(mover.get("health_ratio", 1.0)) > _collapse_health(pressure_cfg):
		return
	# FIX 6 — the `withdraw` goal deliberately does NOT borrow
	# `pressure["fallback_region"]`, even though that key names "fallback".
	# `fallback_region` is MODE-SPECIFIC authored terrain, and in PURSUE it is the
	# CONTAINMENT region: the net the hunters push the QUARRY into. Reusing it here
	# would send a wounded pursuer to retreat into exactly the ground it is trying
	# to trap its target on — precisely backwards, and a pure naming collision
	# rather than a shared meaning. The board fall-back has its own purpose-built
	# derivation (`_board_fallback_region`: reachable ground strictly farther from
	# the nearest hostile than the mover's current cell), which is correct in every
	# mode because it is defined against threat distance, not against an objective.
	var region: Array = _board_fallback_region(context, pressure_cfg)
	if region.is_empty():
		return
	# Safety bucket at HIGH: under collapse, falling back outranks the ordinary
	# NORMAL-urgency engage inside that bucket (both are emitted; see
	# COLLAPSE_HEALTH).
	_add_goal(candidates, BUCKET_SAFETY, context, pressure, "withdraw", "baseline", region, HIGH, [])


## Reachable ground that is strictly SAFER than the mover's current cell.
##
## A cell qualifies when it is reachable from the origin within FALLBACK_RADIUS
## over the authoritative walkable set (honouring the diagonal rule via
## MovementPathService) AND its distance to the nearest perceived hostile is
## strictly greater than the origin's. "Strictly greater" is what makes this a
## real fall-back rather than a lateral shuffle, and it is what keeps the region
## disjoint from the `advance` regions (which close on hostiles).
static func _board_fallback_region(context: Dictionary, pressure_cfg: Dictionary = {}) -> Array:
	var hostiles: Array = _hostiles(context)
	if hostiles.is_empty():
		return []
	var origin: Dictionary = context["origin"] as Dictionary
	var origin_threat: int = _threat_distance(origin, hostiles)
	var region: Dictionary = MovementPathService.reachable_cost_region(
		origin,
		_fallback_radius(pressure_cfg),
		context["authoritative_walkable"] as Dictionary,
		{},
		context["bounds"] as Dictionary,
		{}
	)
	if not bool(region.get("reachable", false)):
		return []
	var cells: Array = []
	for key_value: Variant in (region["costs"] as Dictionary):
		var cell: Dictionary = V.parse_canonical_cell_key(str(key_value))
		if cell.is_empty() or cell == origin:
			continue
		if _threat_distance(cell, hostiles) > origin_threat:
			cells.append(cell)
	# FIX 7 — canonicalise ORDER at the source. Membership here is already
	# mirror-covariant, but the raw order is Dictionary iteration order. Any direct
	# consumer that takes `region[0]` would otherwise inherit an arbitrary bias.
	return _canonical_cells(cells)


## Interposition cells: ground that physically stands between a perceived hostile
## and the protected actor (§13.4 "occupy intercept cells", §13.7 "front screen").
##
## `min_distance`/`max_distance` are Chebyshev bands measured from the PROTECTED
## actor, which is what separates a close screen (band 1) from an interception
## lane further out (band 2..N). A cell is on the lane when it sits on a Chebyshev
## geodesic between the hostile and the protected actor:
##     dist(hostile, cell) + dist(cell, protected) == dist(hostile, protected)
static func _interposition_region(
	context: Dictionary,
	protected_position: Dictionary,
	min_distance: int,
	max_distance: int
) -> Array:
	if protected_position.is_empty():
		return []
	var hostiles: Array = _hostiles(context)
	if hostiles.is_empty():
		return []
	var cells: Array = []
	for hostile_value: Variant in hostiles:
		var hostile: Dictionary = hostile_value as Dictionary
		var hostile_position: Dictionary = hostile["position"] as Dictionary
		var span: int = _chebyshev(hostile_position, protected_position)
		if span < min_distance + 1:
			continue
		for col_delta: int in range(-max_distance, max_distance + 1):
			for row_delta: int in range(-max_distance, max_distance + 1):
				var cell := {
					"col": int(protected_position["col"]) + col_delta,
					"row": int(protected_position["row"]) + row_delta,
				}
				# FIX 4 — this producer builds cells by ARITHMETIC, so unlike
				# `_board_fallback_region` (reachable_cost_region) and
				# `_cutoff_region` (escape graph) it inherits no board guard. A
				# protected actor near an edge would otherwise emit negative /
				# off-board columns and rows, and solid terrain, into the region.
				if not _in_bounds_walkable(context, cell):
					continue
				var to_protected: int = _chebyshev(cell, protected_position)
				if to_protected < min_distance or to_protected > max_distance:
					continue
				if cell == hostile_position:
					continue
				if _chebyshev(hostile_position, cell) + to_protected != span:
					continue
				if not cells.has(cell):
					cells.append(cell)
	return _canonical_cells(cells)


## Interception cells projected from an escaper's traversable escape graph
## (§13.6 "cutoff projection from the quarry's traversable escape graph rather
## than geometric direction").
##
## The mover itself is the candidate interceptor, so it is passed as the sole
## pursuer: PursueEscapeService then keeps only corridor cells this mover can
## actually reach no later than the escaper. Perceived structures are passed as
## blockers so the corridor bends around them exactly as traversal would.
##
## `context["bounds"]` is ALREADY the canonical { "w", "h" } movement-domain
## shape that PursueEscapeService documents, so it is forwarded unchanged — no
## board_cols/board_rows adaptation is required at this seam.
static func _cutoff_region(
	context: Dictionary, escaper_position: Dictionary, extraction_cells: Variant = null
) -> Array:
	if escaper_position.is_empty():
		return []
	# FIX 7 — PursueEscapeService orders the corridor by quarry cost and then by RAW
	# (col,row). Membership is mirror-covariant, but that second key is not: a
	# mirrored board yields the mirror SET in a different ORDER. Re-sort to the
	# canonical cell key here so no consumer taking `region[0]` inherits a
	# west-then-north bias. (The cost ordering is PursueEscapeService's own
	# contract and is untouched there — this canonicalises only what this adapter
	# publishes.)
	return _canonical_cells(EscapeAuthority.cutoff_cells(
		escaper_position,
		context["bounds"] as Dictionary,
		context["authoritative_walkable"] as Dictionary,
		[context["origin"] as Dictionary],
		_structure_blockers(context),
		extraction_cells
	))


## Authored destination region, else a derived close screen around the protected
## actor. Derivation is gated on a KNOWN objective: the pressure contract forbids
## regions while the objective is unknown, so the adapter must stay silent too.
static func _screen_or_authored(
	context: Dictionary, pressure: Dictionary, protected_position: Dictionary
) -> Array:
	var authored: Array = pressure["destination_region"] as Array
	if not authored.is_empty() or not bool(pressure["objective_known"]):
		return authored
	return _interposition_region(context, protected_position, 1, 1)


## Authored approach region, else a derived interception lane standing off the
## protected actor. Same known-objective gate as `_screen_or_authored`.
static func _lane_or_authored(
	context: Dictionary,
	pressure: Dictionary,
	protected_position: Dictionary,
	pressure_cfg: Dictionary = {}
) -> Array:
	var authored: Array = pressure["approach_region"] as Array
	if not authored.is_empty() or not bool(pressure["objective_known"]):
		return authored
	var outer: int = _intercept_lane_radius(pressure_cfg)
	return _interposition_region(
		context, protected_position, _intercept_lane_inner_band(pressure_cfg, outer), outer
	)


# ---------------------------------------------------------------------------
# V2-COMBAT-002 Slice 6 Phase 6A — CONFIG RESOLVERS (`data.combat.movement.pressure`)
#
# Each resolver is total: it returns the frozen constant whenever the block is
# absent, the key is absent, or the value is not numeric. No resolver can return
# a value that silently empties a derived region, so a missing or malformed
# config block degrades to today's behaviour rather than to zero.
# ---------------------------------------------------------------------------


## Numeric-or-default read. Bool is excluded deliberately: GDScript would happily
## coerce `true` to 1, which is a config typo, not a radius.
static func _cfg_number(cfg: Dictionary, key: String, fallback: float) -> float:
	var value: Variant = cfg.get(key, null)
	if value is int or value is float:
		return float(value)
	return fallback


## Health ratio, clamped to the meaningful [0, 1] band. 0 is legitimate (it
## disables the board fall-back entirely, which is a real tuning choice), so this
## one is NOT floored above zero.
static func _collapse_health(cfg: Dictionary) -> float:
	return clampf(_cfg_number(cfg, CFG_COLLAPSE_HEALTH, COLLAPSE_HEALTH), 0.0, 1.0)


## Search radius for safer ground. Floored at 1: radius 0 would make
## `reachable_cost_region` return the origin alone, which `_board_fallback_region`
## then discards, silently producing an empty region and no fall-back at all.
static func _fallback_radius(cfg: Dictionary) -> int:
	return maxi(1, int(_cfg_number(cfg, CFG_FALLBACK_RADIUS, float(FALLBACK_RADIUS))))


## Outer lane band. Floored at 1 for the same reason as `_fallback_radius`.
static func _intercept_lane_radius(cfg: Dictionary) -> int:
	return maxi(1, int(_cfg_number(cfg, CFG_INTERCEPT_LANE_RADIUS, float(INTERCEPT_LANE_RADIUS))))


static func _objective_engage_radius(cfg: Dictionary) -> int:
	return maxi(0, int(_cfg_number(cfg, CFG_OBJECTIVE_ENGAGE_RADIUS, float(OBJECTIVE_ENGAGE_RADIUS))))


## Inner lane band, clamped to [1, outer]. Band 0 would admit the protected
## actor's own cell into its own defensive lane; an inner band above the outer
## band would make every membership test fail and empty the region.
static func _intercept_lane_inner_band(cfg: Dictionary, outer: int) -> int:
	var inner: int = int(
		_cfg_number(cfg, CFG_INTERCEPT_LANE_INNER_BAND, float(INTERCEPT_LANE_INNER_BAND))
	)
	return clampi(inner, 1, outer)


static func _structure_blockers(context: Dictionary) -> Array:
	var blockers: Array = []
	for actor_value: Variant in context["perceived_actors"] as Array:
		var actor: Dictionary = actor_value as Dictionary
		if bool(actor["is_structure"]) and not bool(actor["is_dead"]):
			blockers.append((actor["position"] as Dictionary).duplicate(true))
	blockers.sort_custom(func(a: Variant, b: Variant) -> bool:
		return V.canonical_cell_key(a as Dictionary) < V.canonical_cell_key(b as Dictionary)
	)
	return blockers


## In-bounds + walkable guard for DERIVED region producers (FIX 4).
##
## `_board_fallback_region` and `_cutoff_region` get this for free from
## `reachable_cost_region` / the escape graph. `_interposition_region` constructs
## cells arithmetically and must apply it explicitly.
static func _in_bounds_walkable(context: Dictionary, cell: Dictionary) -> bool:
	var bounds: Dictionary = context["bounds"] as Dictionary
	var width: int = int(bounds.get("w", 0))
	var height: int = int(bounds.get("h", 0))
	var col: int = int(cell["col"])
	var row: int = int(cell["row"])
	if col < 0 or row < 0 or col >= width or row >= height:
		return false
	return StageTerrain.is_walkable(cell, context["authoritative_walkable"] as Dictionary)


## Canonical (col, row) ordering for every DERIVED region this unit publishes, so
## region ORDER never carries a directional bias (FIX 7).
##
## Uses `V.canonical_position_array` — the SAME comparator the goal contract
## validates against (`require_canonical_position_array`). It compares col and row
## NUMERICALLY, so it stays correct past column 9, where a lexical "col,row" string
## sort would place "10,0" before "2,0".
static func _canonical_cells(cells: Array) -> Array:
	return V.canonical_position_array(cells)


static func _threat_distance(cell: Dictionary, hostiles: Array) -> int:
	var nearest: int = -1
	for hostile_value: Variant in hostiles:
		var hostile: Dictionary = hostile_value as Dictionary
		var distance: int = _chebyshev(cell, hostile["position"] as Dictionary)
		if nearest < 0 or distance < nearest:
			nearest = distance
	return nearest


static func _chebyshev(a: Dictionary, b: Dictionary) -> int:
	return maxi(
		absi(int(a["col"]) - int(b["col"])),
		absi(int(a["row"]) - int(b["row"]))
	)


static func _region_or(preferred: Array, alternative: Array) -> Array:
	return preferred if not preferred.is_empty() else alternative


static func _add_truthful_engage(
	candidates: Array, context: Dictionary, pressure: Dictionary, excluded_actor_ids: Array = [],
	leash: Dictionary = {}, open: Variant = null
) -> void:
	var hostiles: Array = _hostiles(context)
	var strikes: bool = _can_strike_now(context, hostiles)
	for hostile_value: Variant in hostiles:
		var hostile: Dictionary = hostile_value as Dictionary
		if excluded_actor_ids.has(str(hostile["id"])) or strikes and not _can_strike_now(context, [hostile]):
			continue
		var region: Array = _leashed(_adjacent_region(context, hostile["position"] as Dictionary, true), leash)
		if open is Dictionary and not _reaches(region, open as Dictionary):
			continue
		_add_goal(candidates, BUCKET_SAFETY, context, pressure, "engage", "baseline", region, NORMAL, [str(hostile["id"])])


## The engage goals of a mover in a defence mode. A party mover also gets one DIRECT,
## CRITICAL engage against a hostile near the objective. That hostile gets no baseline engage:
## two goals with the same mechanics make `_validate_candidates` reject the whole board.
## A bucket keeps one goal, so only the first near candidate in bucket order is emitted.
## A party mover gets no engage toward a hostile with no open way to it: that goal gives no option,
## but it would take the one place in its bucket. When NO hostile has an open way, all the engage
## goals stay, because MovementOptionService can still walk the mover closer.
## A mover that can attack now leaves for one hostile only: one next to the objective, while no
## hostile that it can attack is next to the objective (see _can_strike_now).
## A leashed mover (see _leash) keeps its own duty goal in DIRECT: its near engage goes to
## TACTICAL, and it attacks only from a cell inside the leash.
static func _add_defence_engage(
	candidates: Array, context: Dictionary, pressure: Dictionary, pressure_cfg: Dictionary,
	leash: Dictionary = {}, open_cache: Dictionary = {}
) -> void:
	var near_bucket: String = BUCKET_DIRECT if leash.is_empty() else BUCKET_TACTICAL
	var near: Array = []
	var open: Variant = null
	if str(pressure["mover_alignment"]) == "party":
		var cells: Dictionary = _open_cells(context, open_cache)
		if _hostiles(context).any(func(hostile: Variant) -> bool:
			return _reaches(_adjacent_region(context, (hostile as Dictionary)["position"] as Dictionary, true), cells)):
			open = cells
	if str(pressure["mover_alignment"]) == "party":
		var anchor: Dictionary = _duty_anchor(context, pressure)
		if not anchor.is_empty():
			var radius: int = _objective_engage_radius(pressure_cfg)
			var hostiles: Array = _hostiles(context)
			var strikes: bool = _can_strike_now(context, hostiles)
			var at_anchor: Array = hostiles.filter(func(hostile: Variant) -> bool:
				return _is_adjacent((hostile as Dictionary)["position"] as Dictionary, anchor))
			var on_duty: bool = _can_strike_now(context, at_anchor)
			for hostile_value: Variant in hostiles:
				var hostile: Dictionary = hostile_value as Dictionary
				if _chebyshev(hostile["position"] as Dictionary, anchor) > radius:
					continue
				if strikes and not _can_strike_now(context, [hostile]) and (on_duty or not at_anchor.has(hostile)):
					continue
				var region: Array = _leashed(
					_adjacent_region(context, hostile["position"] as Dictionary, true), leash)
				if bool(pressure_cfg.get(CFG_WALK_GATE, false)) and leash.is_empty():
					region = _gap_region(context, region, hostile, anchor,
						open as Dictionary if open is Dictionary else {})
				if open is Dictionary and not _reaches(region, open as Dictionary):
					continue
				_add_goal(near, near_bucket, context, pressure, "engage", "breaker", region, CRITICAL, [str(hostile["id"])])
	var taken: Array = []
	if not near.is_empty():
		near.sort_custom(Callable(CombatPressureService, "_candidate_before"))
		var chosen: Dictionary = near[0] as Dictionary
		chosen["near_objective"] = true
		candidates.append(chosen)
		taken = (chosen["goal"] as Dictionary)["relevant_actors"] as Array
	_add_truthful_engage(candidates, context, pressure, taken, leash, open)


## Of the cells next to a hostile: those nearer to the object than the hostile that also touch a wall,
## the edge or another fighter (they close a way); else those nearer to the object; else all of them.
## Only cells the mover can reach count.
static func _gap_region(context: Dictionary, region: Array, hostile: Dictionary, object: Dictionary,
		open: Dictionary) -> Array:
	var position: Dictionary = hostile["position"] as Dictionary
	var walkable: Dictionary = context["authoritative_walkable"] as Dictionary
	var taken: Dictionary = {}
	for other: Variant in context["perceived_actors"] as Array:
		var actor: Dictionary = other as Dictionary
		if _is_living_actor(actor) and str(actor["id"]) != str(context["mover_id"]) \
				and str(actor["id"]) != str(hostile["id"]):
			taken[V.canonical_cell_key(actor["position"] as Dictionary)] = true
	var nearer: Array = region.filter(func(cell: Variant) -> bool:
		return _chebyshev(cell as Dictionary, object) < _chebyshev(position, object) \
			and (open.is_empty() or open.has(V.canonical_cell_key(cell as Dictionary))))
	var closing: Array = nearer.filter(func(cell: Variant) -> bool:
		for dc: int in range(-1, 2):
			for dr: int in range(-1, 2):
				var beside := {"col": int(cell["col"]) + dc, "row": int(cell["row"]) + dr}
				var key: String = V.canonical_cell_key(beside)
				if (dc != 0 or dr != 0) and (not walkable.has(key) or taken.has(key)):
					return true
		return false)
	if not closing.is_empty():
		return closing
	return nearer if not nearer.is_empty() else region


static func _add_objective_engage(
	candidates: Array,
	bucket: String,
	context: Dictionary,
	pressure: Dictionary,
	goal_role: String,
	urgency: float,
	from_origin: bool = false
) -> void:
	var objective: Dictionary = _actor_by_id(context, str(pressure["objective_id"]))
	if objective.is_empty():
		return
	var relationship: String = str((context["relationships"] as Dictionary).get(str(objective["id"]), ""))
	if relationship != "hostile" or bool(objective["is_dead"]) or bool(objective["is_ko"]):
		return
	var region: Array = [context["origin"]] if from_origin \
		else _adjacent_region(context, objective["position"] as Dictionary, true)
	_add_goal(candidates, bucket, context, pressure, "engage", goal_role, region, urgency, [str(objective["id"])])


static func _add_actor_engage(
	candidates: Array,
	bucket: String,
	context: Dictionary,
	pressure: Dictionary,
	goal_role: String,
	urgency: float,
	actor_id: String
) -> void:
	var actor: Dictionary = _actor_by_id(context, actor_id)
	if not _is_living_actor(actor):
		return
	if str((context["relationships"] as Dictionary).get(actor_id, "")) != "hostile":
		return
	var region: Array = _adjacent_region(context, actor["position"] as Dictionary, true)
	_add_goal(candidates, bucket, context, pressure, "engage", goal_role, region, urgency, [actor_id])


static func _add_goal(
	candidates: Array,
	bucket: String,
	context: Dictionary,
	pressure: Dictionary,
	purpose: String,
	goal_role: String,
	region_input: Array,
	urgency: float,
	relevant_input: Array
) -> void:
	var relevant: Array = V.canonical_string_array(relevant_input.filter(func(value: Variant) -> bool: return not str(value).is_empty()))
	var primary: Dictionary = _primary_plan(context, pressure, purpose, relevant)
	if primary.is_empty():
		return
	var region: Array = _truthful_region(context, region_input, _origin_belongs_in_region(context, purpose, primary))
	if region.is_empty():
		return
	var fallback: Dictionary = {} if str(primary["type"]) == "actor.idle" else ActionPlan.build("actor.idle")
	var goal_id: String = _goal_id(pressure, purpose, goal_role, region)
	var sources: Array = _goal_sources(pressure, goal_role, relevant, purpose)
	var goal: Dictionary = GoalContract.build(
		goal_id,
		purpose,
		region,
		urgency,
		_objective_progress(pressure),
		relevant,
		sources,
		primary,
		fallback
	)
	candidates.append({"bucket": bucket, "goal": goal})


## A goal that plans protect_ally plans a guard instead. Its cells and its id stay the same, so the
## mover still walks to its ally, or stays beside it.
static func _guard_in_place_of_protect(candidates: Array) -> void:
	for candidate: Dictionary in candidates:
		var goal: Dictionary = candidate["goal"] as Dictionary
		if str((goal["planned_primary"] as Dictionary)["type"]) == "protect_ally":
			goal["planned_primary"] = ActionPlan.build("actor.guard")


static func _goal_id(pressure: Dictionary, purpose: String, goal_role: String, region: Array) -> String:
	var first: Dictionary = region[0] as Dictionary
	return "goal.%s.%s.%s.c%dr%d" % [str(pressure["mode"]), purpose, goal_role, int(first["col"]), int(first["row"])]


static func _primary_plan(
	context: Dictionary, pressure: Dictionary, purpose: String, relevant: Array
) -> Dictionary:
	var target_id: String = str(relevant[0]) if not relevant.is_empty() else ""
	match purpose:
		"advance":
			# Truthfulness, not role, is the guard: name the objective only when it is
			# what this goal actually advances toward. No shrine-health gate — see
			# BehaviorArbiter.gd's purify override comment for why that gate never fired.
			if str(pressure["factual_role"]) == "purifier" \
					and not target_id.is_empty() \
					and target_id == str(pressure["objective_id"]):
				return ActionPlan.build("actor.purify_shrine", target_id)
			return ActionPlan.build("actor.move", target_id)
		"engage", "pursue":
			return ActionPlan.build("melee_attack", target_id)
		"intercept", "hold", "cut_off":
			return ActionPlan.build("actor.guard")
		"protect":
			var target: Dictionary = _actor_by_id(context, target_id)
			if target.is_empty() or bool(target.get("is_structure", false)):
				return ActionPlan.build("actor.guard")
			return ActionPlan.build("protect_ally", target_id)
		"reposition", "regroup", "withdraw":
			return ActionPlan.build("actor.move", target_id)
		"read":
			return ActionPlan.build("actor.idle")
		"escort":
			return ActionPlan.build("protect_ally", target_id)
	return {}


## May the mover's own cell stay in this goal's destination region?
##
## `hold` always: the objective cell IS the destination. Every other stay-capable
## purpose plans a range-bound action against a named target, so the origin qualifies
## only when that target is already within the action's reach — the range question
## (`ReachAuthority.in_reach`), never an adjacency test. A target whose position is not
## perceived cannot be answered for, so it does not qualify.
static func _origin_belongs_in_region(
	context: Dictionary, purpose: String, primary: Dictionary
) -> bool:
	if purpose == "hold":
		return true
	if not GoalContract.STAY_CAPABLE_PURPOSES.has(purpose):
		return false
	var target_id: String = str(primary["target_id"])
	if target_id.is_empty():
		return false
	var target: Dictionary = _actor_by_id(context, target_id)
	if target.is_empty():
		return false
	return ReachAuthority.in_reach(
		context["origin"] as Dictionary, target["position"] as Dictionary, str(primary["type"])
	)


static func _truthful_region(context: Dictionary, input_region: Array, allow_origin: bool) -> Array:
	var result: Array = []
	var origin: Dictionary = context["origin"] as Dictionary
	var perceived: Dictionary = context["perceived_planning_cells"] as Dictionary
	var walkable: Dictionary = context["authoritative_walkable"] as Dictionary
	var occupancy: Dictionary = context["occupancy"] as Dictionary
	for cell_value: Variant in V.canonical_position_array(input_region):
		if not cell_value is Dictionary:
			continue
		var cell: Dictionary = cell_value as Dictionary
		if not bool(V.validate_position(cell, "region")["valid"]):
			continue
		var key: String = V.canonical_cell_key(cell)
		if not bool(perceived.get(key, false)) or not bool(walkable.get(key, false)):
			continue
		if cell == origin:
			if allow_origin:
				result.append(cell.duplicate(true))
			continue
		if occupancy.has(key):
			continue
		result.append(cell.duplicate(true))
	return V.canonical_position_array(result)


static func _adjacent_region(context: Dictionary, center: Dictionary, allow_origin: bool) -> Array:
	var cells: Array = []
	for col_delta: int in range(-1, 2):
		for row_delta: int in range(-1, 2):
			if col_delta == 0 and row_delta == 0:
				continue
			cells.append({"col": int(center["col"]) + col_delta, "row": int(center["row"]) + row_delta})
	return _truthful_region(context, cells, allow_origin)


static func _hostiles(context: Dictionary) -> Array:
	var result: Array = []
	var actors: Array = (context["perceived_actors"] as Array).duplicate(true)
	actors.sort_custom(func(a: Variant, b: Variant) -> bool: return str((a as Dictionary)["id"]) < str((b as Dictionary)["id"]))
	for actor_value: Variant in actors:
		var actor: Dictionary = actor_value as Dictionary
		if str((context["relationships"] as Dictionary).get(str(actor["id"]), "")) == "hostile" and _is_living_actor(actor) and not bool(actor["is_structure"]):
			result.append(actor)
	return result


static func _is_authored_objective_mover(pressure: Dictionary) -> bool:
	var mode: String = str(pressure["mode"])
	var role: String = str(pressure["factual_role"])
	if mode == "pursue" and role == "quarry":
		return true
	if mode == "guide_spirit" and role == "spirit" and not bool(pressure["spirit_joins_battle"]):
		return true
	return false


static func _actor_by_id(context: Dictionary, actor_id: String) -> Dictionary:
	for actor_value: Variant in context["perceived_actors"] as Array:
		var actor: Dictionary = actor_value as Dictionary
		if str(actor["id"]) == actor_id:
			return actor
	return {}


static func _is_living_actor(actor: Dictionary) -> bool:
	return not actor.is_empty() and not bool(actor["is_dead"]) and not bool(actor["is_ko"])


static func _is_adjacent(a: Dictionary, b: Dictionary) -> bool:
	return max(abs(int(a["col"]) - int(b["col"])), abs(int(a["row"]) - int(b["row"]))) == 1


static func _objective_progress(pressure: Dictionary) -> float:
	var required: int = int(pressure["progress_required"])
	if required <= 0:
		return 0.0
	return clampf(float(pressure["progress_current"]) / float(required), 0.0, 1.0)


static func _goal_sources(pressure: Dictionary, goal_role: String, relevant: Array,
		purpose: String) -> Array:
	var sources: Array = (pressure["pressure_sources"] as Array).duplicate()
	sources.append("mode.%s" % str(pressure["mode"]))
	sources.append("role.%s" % goal_role)
	for actor_value: Variant in relevant:
		sources.append("actor.%s" % str(actor_value))
	if _goal_relates_to_objective(pressure, goal_role, relevant, purpose):
		sources.append("objective.%s" % str(pressure["objective_id"]))
	if not bool(pressure["objective_known"]):
		sources.append("state.objective_unknown")
	elif float(pressure["objective_health_ratio"]) >= 0.0 and float(pressure["objective_health_ratio"]) < 0.5:
		sources.append("state.objective_low")
	if bool(pressure["totem_stolen"]):
		sources.append("state.totem_stolen")
	if bool(pressure["escort_started"]):
		sources.append("state.escort_started")
	if str(pressure["mode"]) == "guide_spirit":
		sources.append("state.spirit_joined" if bool(pressure["spirit_joins_battle"]) else "state.spirit_nonjoining")
	return V.canonical_string_array(sources)


static func _goal_relates_to_objective(pressure: Dictionary, goal_role: String,
		relevant: Array, purpose: String) -> bool:
	var objective_id: String = str(pressure["objective_id"])
	if objective_id.is_empty():
		return false
	if relevant.has(objective_id):
		return true
	var mode: String = str(pressure["mode"])
	var role: String = str(goal_role)
	if role in [
		"purifier",
		"protector",
		"holder",
		"runner",
		"breaker",
		"custody_threat",
		"spirit",
	]:
		return true
	if purpose in ["protect", "escort"] and mode in [
		"purify_shrine",
		"recover",
		"protect",
		"guide_spirit",
	]:
		return true
	if purpose in ["advance", "hold", "intercept"] and role in [
		"blocker",
		"screener",
	]:
		return mode in ["purify_shrine", "recover", "protect"]
	return false


static func _validate_input_sources(sources: Array) -> Dictionary:
	for source_value: Variant in sources:
		var source: String = str(source_value)
		if not _valid_source(source):
			return _failure("invalid_pressure_source", "objective_pressure.pressure_sources")
	return _ok()


static func _valid_source(source: String) -> bool:
	for prefix: String in ["mode.", "role.", "actor.", "objective.", "state."]:
		if source.begins_with(prefix) and source.length() > prefix.length():
			return V.is_semantic_token(source)
	return false


static func _validate_factual_role(context: Dictionary, pressure: Dictionary) -> Dictionary:
	var mover_id: String = str(context["mover_id"])
	var matches: Array = []
	for role: String in ["purifier", "holder", "carrier", "quarry", "spirit"]:
		if str(pressure["%s_id" % role]) == mover_id:
			matches.append(role)
	var factual_role: String = str(pressure["factual_role"])
	if matches.is_empty():
		if factual_role != "baseline":
			return _failure("factual_role_mover_mismatch", "objective_pressure.factual_role")
	else:
		if matches.size() != 1 or factual_role != str(matches[0]):
			return _failure("contradictory_factual_roles", "objective_pressure.factual_role")
	var mover: Dictionary = _actor_by_id(context, mover_id)
	if mover.is_empty():
		return _failure("mover_fact_missing", "context.perceived_actors")
	if factual_role == "quarry" and not bool(mover["is_quarry"]):
		return _failure("quarry_fact_mismatch", "context.perceived_actors")
	if factual_role == "spirit" and not bool(mover["is_spirit"]):
		return _failure("spirit_fact_mismatch", "context.perceived_actors")
	return _ok()


static func _validate_candidates(candidates: Array, mover_origin: Dictionary) -> Dictionary:
	var mechanics: Dictionary = {}
	for index: int in range(candidates.size()):
		var candidate: Dictionary = candidates[index] as Dictionary
		var goal: Dictionary = candidate["goal"] as Dictionary
		var result: Dictionary = GoalContract.validate(goal, mover_origin)
		if not bool(result["valid"]):
			return _failure(
				"invalid_goal.%s" % str(result["reason"]),
				"goals.%d.%s" % [index, str(result["field"])]
			)
		for source_value: Variant in goal["pressure_sources"] as Array:
			if not _valid_source(str(source_value)):
				return _failure("invalid_goal_pressure_source", "goals.%d.pressure_sources" % index)
		var mechanics_key: String = str([
			goal["purpose"], goal["destination_region"], goal["planned_primary"], goal["declared_fallback"],
		])
		if mechanics.has(mechanics_key) and mechanics[mechanics_key] != goal:
			return _failure("contradictory_duplicate_mechanics", "goals.%d" % index)
		mechanics[mechanics_key] = goal
	return _ok()


static func _candidate_before(a: Variant, b: Variant) -> bool:
	var ga: Dictionary = (a as Dictionary)["goal"] as Dictionary
	var gb: Dictionary = (b as Dictionary)["goal"] as Dictionary
	if float(ga["urgency"]) != float(gb["urgency"]):
		return float(ga["urgency"]) > float(gb["urgency"])
	# At equal urgency the near-objective engage wins, so a CRITICAL advance cannot hide it.
	var near_a: bool = bool((a as Dictionary).get("near_objective", false))
	if near_a != bool((b as Dictionary).get("near_objective", false)):
		return near_a
	if float(ga["objective_progress"]) != float(gb["objective_progress"]):
		return float(ga["objective_progress"]) > float(gb["objective_progress"])
	var purpose_a: int = GoalContract.PURPOSES.find(str(ga["purpose"]))
	var purpose_b: int = GoalContract.PURPOSES.find(str(gb["purpose"]))
	if purpose_a != purpose_b:
		return purpose_a < purpose_b
	var relevant_a: String = str(ga["relevant_actors"])
	var relevant_b: String = str(gb["relevant_actors"])
	if relevant_a != relevant_b:
		return relevant_a < relevant_b
	var region_order: int = _compare_regions(
		ga["destination_region"] as Array,
		gb["destination_region"] as Array
	)
	if region_order != 0:
		return region_order < 0
	return str(ga["goal_id"]) < str(gb["goal_id"])


static func _final_goal_before(a: Variant, b: Variant) -> bool:
	var ga: Dictionary = a as Dictionary
	var gb: Dictionary = b as Dictionary
	if float(ga["urgency"]) != float(gb["urgency"]):
		return float(ga["urgency"]) > float(gb["urgency"])
	return str(ga["goal_id"]) < str(gb["goal_id"])


static func _compare_regions(a: Array, b: Array) -> int:
	var shared_size: int = mini(a.size(), b.size())
	for index: int in range(shared_size):
		var position_a: Dictionary = a[index] as Dictionary
		var position_b: Dictionary = b[index] as Dictionary
		if int(position_a["col"]) != int(position_b["col"]):
			return -1 if int(position_a["col"]) < int(position_b["col"]) else 1
		if int(position_a["row"]) != int(position_b["row"]):
			return -1 if int(position_a["row"]) < int(position_b["row"]) else 1
	if a.size() == b.size():
		return 0
	return -1 if a.size() < b.size() else 1


static func _ok() -> Dictionary:
	return {"valid": true, "goals": [], "reason": "", "field": ""}


static func _failure(reason: String, field: String) -> Dictionary:
	return {"valid": false, "goals": [], "reason": reason, "field": field}
