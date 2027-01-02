# res://core/actors/behaviors/StopShortContextService.gd
# Wiring between live combat and StopShortService; see decisions.md #108.
# With data.actor.stop_short.enabled false, `screen` returns at once and `finish` only erases the streak key.

class_name StopShortContextService

const ReachAuthority = preload("res://core/movement/CombatActivationService.gd")
const Executor = preload("res://core/movement/MovementExecutor.gd")

const STREAK_KEY: String = "_stop_short_streak"


## True when this mover should get prefix-cell side data: an Echo, with `stop_short` and its
## `cell_search` switch both on in `stop_short_cfg` (the override-aware block).
static func cell_search_on(actor: Dictionary, stop_short_cfg: Dictionary) -> bool:
	return str(actor.get("actor_type", "")) == "echo" \
		and bool(stop_short_cfg.get("enabled", false)) \
		and bool((stop_short_cfg.get("cell_search", {}) as Dictionary).get("enabled", false))


## False when a gate that does not depend on the stop cell already vetoes every cell of this goal.
static func cell_search_goal_open(actor: Dictionary, goal: Dictionary, stop_short_cfg: Dictionary) -> bool:
	return not (stop_short_cfg.get("excluded_purposes", []) as Array).has(str(goal.get("purpose", ""))) \
		and float(goal.get("urgency", 0.0)) < float(stop_short_cfg.get("urgency_ceiling", 1.0)) \
		and not bool(actor.get(STREAK_KEY, false))


## Replaces (or inserts) each goal's `conservative` option in `context["movement_options"]` with the
## prefix cell that has the strongest legal stop, using the same `_build_ctx` and `evaluate` as `screen`.
## A goal with no legal prefix keeps its options. Returns at once when no side data was prepared.
static func apply_cell_search(context: Dictionary, logger: StructuredLogger, t: int) -> void:
	var entries: Dictionary = context.get("movement_stop_prefixes", {}) as Dictionary
	if entries.is_empty():
		return
	var data: Dictionary = (context.get("cfg", {}) as Dictionary).get("data", {}) as Dictionary
	var cfg: Dictionary = with_judgment_scale(
		(data.get("actor", {}) as Dictionary).get("stop_short", {}) as Dictionary,
		(data.get("combat", {}) as Dictionary).get("movement", {}) as Dictionary)
	var actor: Dictionary = context["actor"] as Dictionary
	var movement_context: Dictionary = context["movement_context"] as Dictionary
	var relationships: Dictionary = movement_context.get("relationships", {}) as Dictionary
	var capacity: int = int((context["movement_profile"] as Dictionary)["capacity"])
	var options: Array = (context["movement_options"] as Array).duplicate()
	for goal_v: Variant in context["movement_goals"] as Array:
		var goal: Dictionary = goal_v as Dictionary
		var goal_id: String = str(goal["goal_id"])
		if not entries.has(goal_id):
			continue
		var entry: Dictionary = entries[goal_id] as Dictionary
		var tried: Array = []
		var legal: Array = []
		for skip_v: Variant in entry["skipped"] as Array:
			var skip: Dictionary = skip_v as Dictionary
			tried.append({"k": int(skip["k"]), "destination": skip["destination"], "result": str(skip["reason"])})
		for prefix_v: Variant in entry["prefixes"] as Array:
			var prefix: Dictionary = prefix_v as Dictionary
			var option: Dictionary = prefix["option"] as Dictionary
			var candidate: Dictionary = {
				"_movement_route": true,
				"_movement_goal": goal,
				"_movement_goal_id": goal_id,
				"_movement_option": option,
				"_movement_option_id": str(option["option_id"]),
				"_movement_path": option["path"],
			}
			var ctx: Dictionary = _build_ctx(
				candidate, option["destination"] as Dictionary, actor, context["all_actors"] as Array,
				relationships, context, options, capacity, movement_context)
			var result: Dictionary = StopShortService.evaluate(ctx, cfg)
			var is_legal: bool = bool(result["stop"])
			tried.append({
				"k": int(prefix["k"]), "destination": (option["destination"] as Dictionary).duplicate(true),
				"result": "legal" if is_legal else str(result["veto"]),
			})
			if is_legal:
				legal.append({"k": int(prefix["k"]), "option": option, "strength": float(result["strength"])})
		tried.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["k"]) < int(b["k"]))
		var chosen: Dictionary = _best_legal(legal)
		if not chosen.is_empty():
			options = _with_conservative(options, goal_id, chosen["option"] as Dictionary)
		logger.info(t, "movement.stop_short_cell_search", "Stop-short cell search", {
			"actor_id": str(actor.get("id", "")), "goal_id": goal_id, "window": int(entry["window"]),
			"tried": tried, "chosen_k": int(chosen.get("k", 0)),
			"option_id": _conservative_id(options, goal_id),
		})
	context["movement_options"] = options


## Highest strength, then objective progress, then lowest exposure, then `option_id`. {} when empty.
static func _best_legal(legal: Array) -> Dictionary:
	var best: Dictionary = {}
	for entry_v: Variant in legal:
		var entry: Dictionary = entry_v as Dictionary
		if best.is_empty() or _legal_before(entry, best):
			best = entry
	return best


static func _legal_before(a: Dictionary, b: Dictionary) -> bool:
	if float(a["strength"]) != float(b["strength"]):
		return float(a["strength"]) > float(b["strength"])
	var a_opt: Dictionary = a["option"] as Dictionary
	var b_opt: Dictionary = b["option"] as Dictionary
	if float(a_opt["objective_progress"]) != float(b_opt["objective_progress"]):
		return float(a_opt["objective_progress"]) > float(b_opt["objective_progress"])
	if float(a_opt["exposure"]) != float(b_opt["exposure"]):
		return float(a_opt["exposure"]) < float(b_opt["exposure"])
	return str(a_opt["option_id"]) < str(b_opt["option_id"])


static func _is_conservative_of(option: Dictionary, goal_id: String) -> bool:
	return str(option.get("goal_id", "")) == goal_id \
		and MovementOptionService._style_from_option_id(str(option.get("option_id", ""))) == "conservative"


static func _conservative_id(options: Array, goal_id: String) -> String:
	for option_v: Variant in options:
		if _is_conservative_of(option_v as Dictionary, goal_id):
			return str((option_v as Dictionary)["option_id"])
	return ""


## `options` without the goal's `conservative` option, plus `chosen` at its canonical place:
## inside the goal's block, ordered by style rank and then `option_id`.
static func _with_conservative(options: Array, goal_id: String, chosen: Dictionary) -> Array:
	var rest: Array = []
	for option_v: Variant in options:
		if not _is_conservative_of(option_v as Dictionary, goal_id):
			rest.append(option_v)
	var rank: int = MovementOptionService.STYLE_ORDER.find("conservative")
	var at: int = rest.size()
	var block_end: int = -1
	for i: int in range(rest.size()):
		var other: Dictionary = rest[i] as Dictionary
		if str(other["goal_id"]) != goal_id:
			continue
		block_end = i + 1
		var other_rank: int = MovementOptionService.STYLE_ORDER.find(
			MovementOptionService._style_from_option_id(str(other["option_id"])))
		if at == rest.size() and (other_rank > rank or (
				other_rank == rank and str(other["option_id"]) > str(chosen["option_id"]))):
			at = i
	if block_end >= 0 and at == rest.size():
		at = block_end
	rest.insert(at, chosen.duplicate(true))
	return rest


## Vetoes every `conservative` route candidate of an Echo that has no legal cause and benefit,
## and tags the rest with `_stop_short`. Mutates `candidates`. Returns one { goal_id, option_id, reason } per veto.
## Non-Echo actors keep every route shape.
static func screen(
	candidates: Array,
	actor: Dictionary,
	all_actors: Array,
	context: Dictionary,
	movement_context: Dictionary,
	options: Array,
	capacity: int,
	style_of: Callable,
	cfg: Dictionary
) -> Array:
	var vetoes: Array = []
	if not bool(cfg.get("enabled", false)) or str(actor.get("actor_type", "")) != "echo":
		return vetoes
	var relationships: Dictionary = movement_context.get("relationships", {}) as Dictionary
	var kept: Array = []
	for candidate_v: Variant in candidates:
		var candidate: Dictionary = candidate_v as Dictionary
		if not _is_stop_short_candidate(candidate, style_of):
			kept.append(candidate)
			continue
		var stop_cell: Dictionary = (candidate["_movement_path"] as Array).back() as Dictionary
		var ctx: Dictionary = _build_ctx(
			candidate, stop_cell, actor, all_actors, relationships, context, options, capacity, movement_context)
		var result: Dictionary = StopShortService.evaluate(ctx, cfg)
		if bool(result["stop"]):
			candidate["_stop_short"] = result
			kept.append(candidate)
		else:
			vetoes.append({
				"goal_id": str(candidate.get("_movement_goal_id", "")),
				"option_id": str(candidate.get("_movement_option_id", "")),
				"reason": str(result["veto"]),
				"nearest_hostile": _nearest_dist(ctx),
				"failed_benefits": _failed_benefits(ctx, cfg) if str(result["veto"]) == StopShortService.VETO_NO_BENEFIT else [],
			})
	candidates.clear()
	candidates.append_array(kept)
	return vetoes


## The stop-short block plus the shared blocks of the movement config: `directive_judgment` and the
## emotional status table `band_lean`.
static func with_judgment_scale(stop_short_cfg: Dictionary, movement_cfg: Dictionary) -> Dictionary:
	var out: Dictionary = stop_short_cfg.duplicate()
	out["directive_judgment"] = movement_cfg.get("directive_judgment", {})
	out["band_lean"] = EmotionStatusLean.table_of(movement_cfg)
	return out


## `actor_cfg` with `stop_short.enabled` forced by a dev override ("on"/"off"); other values return it as is.
## Never mutates `actor_cfg`: the caller's dict is a per-run cache.
static func with_override(actor_cfg: Dictionary, override: String) -> Dictionary:
	if override != "on" and override != "off":
		return actor_cfg
	var block: Dictionary = (actor_cfg.get("stop_short", {}) as Dictionary).duplicate()
	block["enabled"] = override == "on"
	var out: Dictionary = actor_cfg.duplicate()
	out["stop_short"] = block
	return out


## One-line text for the `stopshort` debug status. `ectx` may be null (no encounter yet).
static func status_line(actor_cfg: Dictionary, dev_override: String, ectx: EncounterContext) -> String:
	var shipped: bool = bool((actor_cfg.get("stop_short", {}) as Dictionary).get("enabled", false))
	var running: String = "no encounter"
	if ectx != null:
		running = "balance.json" if ectx.stop_short_override.is_empty() else ectx.stop_short_override
	return "stopshort: override = %s | balance.json enabled = %s | this encounter = %s" % [
		"none" if dev_override.is_empty() else dev_override, str(shipped), running]


## Adds the candidate's stop-short bias to its `_score_bias` record and returns it; 0.0 for any other candidate.
static func record_bias(candidate: Dictionary) -> float:
	var stop: Dictionary = candidate.get("_stop_short", {}) as Dictionary
	if stop.is_empty():
		return 0.0
	var bias: Dictionary = candidate.get("_score_bias", {}) as Dictionary
	bias[StopShortService.bias_key(str(stop["cause_id"]))] = float(stop["bias"])
	candidate["_score_bias"] = bias
	return float(stop["bias"])


static func trace_tag(candidate: Dictionary) -> Dictionary:
	var stop: Dictionary = candidate.get("_stop_short", {}) as Dictionary
	if stop.is_empty():
		return {}
	return {
		"cause_id": str(stop["cause_id"]),
		"benefit_id": str(stop["benefit_id"]),
		"source": str(stop["cause_source"]),
		"code": str(stop["cause_code"]),
	}


static func carry(
	intent: Dictionary, selection: Dictionary, actor: Dictionary, logger: StructuredLogger, t: int
) -> void:
	var actor_id: String = str(actor.get("id", ""))
	for veto_v: Variant in selection.get("_stop_short_vetoes", []) as Array:
		var veto: Dictionary = veto_v as Dictionary
		logger.info(t, "movement.stop_short_vetoed", "Stop-short vetoed", {
			"actor_id": actor_id, "goal_id": veto["goal_id"],
			"option_id": veto["option_id"], "reason": veto["reason"],
			"nearest_hostile": veto["nearest_hostile"], "failed_benefits": veto["failed_benefits"],
		})
	var stop: Dictionary = selection.get("_stop_short", {}) as Dictionary
	if stop.is_empty():
		return
	intent["_stop_short"] = stop
	logger.info(t, "movement.stop_short_selected", "Stop-short selected", {
		"actor_id": actor_id, "cause_id": stop["cause_id"], "benefit_id": stop["benefit_id"],
		"cause_code": stop["cause_code"],
	})


## Ends the streak. Every turn that is not a stop-short step must call this, also turns that never reach `finish`.
static func clear_streak(actor: Dictionary) -> void:
	actor.erase(STREAK_KEY)


## After activation: consumes `intent["_stop_short"]`, sets the streak flag, logs an interrupted
## benefit, and sets `_stop_short_report` (only for a stop-short step).
static func finish(
	actor: Dictionary,
	intent: Dictionary,
	result: Dictionary,
	asm: ActorStateMachine,
	logger: StructuredLogger,
	t: int
) -> void:
	var stop: Dictionary = intent.get("_stop_short", {}) as Dictionary
	if stop.is_empty():
		clear_streak(actor)
		return
	intent.erase("_stop_short")
	var plan: Dictionary = stop["benefit_plan"] as Dictionary
	var resolved: Dictionary = result.get("resolved_action", {}) as Dictionary
	var performed: bool = str(resolved.get("type", "")) == str(plan["action_type"]) \
		and str(resolved.get("target_id", "")) == str(plan["target_id"])
	actor[STREAK_KEY] = true
	if not performed:
		logger.info(t, "movement.stop_short_interrupted", "Stop-short benefit no longer valid", {
			"actor_id": str(actor.get("id", "")), "benefit_id": stop["benefit_id"],
			"resolved": str(resolved.get("type", "")),
		})
	intent["_stop_short_report"] = {
		"benefit": str(stop["benefit_id"]),
		"performed": performed,
		"stop_cell": (result.get("final_destination", {}) as Dictionary).duplicate(true),
		"subject_actor_id": str(plan["target_id"]),
		"trace": DecisionTrace.sanitize(asm.get_last_decision_trace()),
	}


static func _nearest_dist(ctx: Dictionary) -> int:
	var best: int = -1
	for h_v: Variant in ctx["hostiles"] as Array:
		var d: int = int((h_v as Dictionary)["dist"])
		if best < 0 or d < best:
			best = d
	return best


## For a `no_benefit` veto: each benefit that has a cause but whose predicate is false.
static func _failed_benefits(ctx: Dictionary, cfg: Dictionary) -> Array:
	var failed: Array = []
	for benefit_id: String in StopShortService.BENEFITS:
		if not StopShortService.best_cause(benefit_id, ctx, cfg).is_empty() \
				and StopShortService.benefit_plan(benefit_id, ctx, cfg).is_empty():
			failed.append(benefit_id)
	return failed


static func _is_stop_short_candidate(candidate: Dictionary, style_of: Callable) -> bool:
	if not bool(candidate.get("_movement_route", false)):
		return false
	if (candidate.get("_movement_path", []) as Array).is_empty():
		return false
	return str(style_of.call(
		str(candidate.get("_movement_option_id", "")), str(candidate.get("_movement_goal_id", ""))
	)) == "conservative"


static func _build_ctx(
	candidate: Dictionary,
	stop_cell: Dictionary,
	actor: Dictionary,
	all_actors: Array,
	relationships: Dictionary,
	context: Dictionary,
	options: Array,
	capacity: int,
	movement_context: Dictionary
) -> Dictionary:
	var goal: Dictionary = candidate.get("_movement_goal", {}) as Dictionary
	var option: Dictionary = candidate.get("_movement_option", {}) as Dictionary
	var hostiles: Array = []
	var in_reach: bool = false
	for other_v: Variant in all_actors:
		var other: Dictionary = other_v as Dictionary
		if str(relationships.get(str(other.get("id", "")), "")) != "hostile":
			continue
		if bool(other.get("is_dead", false)) or bool(other.get("is_structure", false)):
			continue
		var pos: Dictionary = other.get("grid_pos", {}) as Dictionary
		if pos.is_empty():
			continue
		hostiles.append({
			"id": str(other.get("id", "")),
			"dist": GridService.chebyshev_distance(stop_cell, pos),
			"marked": not str(other.get("marked_by", "")).is_empty(),
		})
		if ReachAuthority.in_reach(stop_cell, pos, "melee_attack"):
			in_reach = true
	var threat: Variant = context.get("threat_cells")
	var ctx: Dictionary = {
		"stop_threatened": not (threat is Dictionary) \
			or (threat as Dictionary).has("%d,%d" % [int(stop_cell["col"]), int(stop_cell["row"])]),
		"actor_type": str(actor.get("actor_type", "")),
		"purpose": str(goal.get("purpose", "")),
		"urgency": float(goal.get("urgency", 0.0)),
		"fear": int(actor.get("fear", 0)),
		"fear_base": int(actor.get("fear_base", 0)),
		"morale": int(actor.get("morale", 50)),
		"calling_family": str(context.get("calling_family", "")),
		"dominant_vector": str(actor.get("dominant_vector", "")),
		"judgment": float(context.get("judgment", 0.3)),
		"capacity": capacity,
		"def": int((actor.get("stats", {}) as Dictionary).get("def", 0)),
		"guard_state": bool(actor.get("guard_state", false)),
		"stop_in_hostile_reach": in_reach,
		"previous_stop_short": bool(actor.get(STREAK_KEY, false)),
		"stop_cell_hostile_control": _last_edge_controlled(candidate, movement_context),
		"cohesion_stop": float(option.get("cohesion", 0.0)),
		"cohesion_full": _cohesion_full(str(candidate.get("_movement_goal_id", "")), options, context),
		"hostiles": hostiles,
	}
	var directive: Dictionary = context.get("directive", {}) as Dictionary
	if directive.has("exposure_tolerance"):
		ctx["directive_tolerance"] = float(directive["exposure_tolerance"])
	return ctx


## True when a hostile controller touches the final edge of the route, by the executor's own rule.
## The option field `hostile_control_sources` unions every edge, so it cannot answer this.
static func _last_edge_controlled(candidate: Dictionary, movement_context: Dictionary) -> bool:
	var path: Array = candidate.get("_movement_path", []) as Array
	if path.is_empty():
		return false
	var from_cell: Dictionary = movement_context.get("origin", {}) as Dictionary
	if path.size() > 1:
		from_cell = path[path.size() - 2] as Dictionary
	return not Executor._edge_hostile_sources(
		Executor._active_hostiles(movement_context), from_cell, path.back() as Dictionary).is_empty()


## With cell search on, the true full route is the primary path; otherwise the longest other option.
static func _cohesion_full(goal_id: String, options: Array, context: Dictionary) -> float:
	var entry: Variant = (context.get("movement_stop_prefixes", {}) as Dictionary).get(goal_id)
	if entry is Dictionary:
		return float((entry as Dictionary)["primary_cohesion"])
	return _full_route_cohesion(goal_id, options)


static func _full_route_cohesion(goal_id: String, options: Array) -> float:
	var best_len: int = -1
	var cohesion: float = 0.0
	for option_v: Variant in options:
		var option: Dictionary = option_v as Dictionary
		if str(option.get("goal_id", "")) != goal_id:
			continue
		if str(option.get("option_id", "")).contains(".conservative"):
			continue
		var length: int = (option.get("path", []) as Array).size()
		if length > best_len:
			best_len = length
			cohesion = float(option.get("cohesion", 0.0))
	return cohesion
