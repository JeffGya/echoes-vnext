# res://core/combat/CombatRoundSpawnService.gd
# V2-INFRA-003 Phase 6 Slice 6B: the two MID-ROUND OBJECTIVE SPAWN phases, extracted verbatim
# out of core/runtime/FlowRuntime.gd::_end_round (the RECOVER block that sat at :2782–:2960 and
# the ENDURE block that sat at :2962–:3110).
#
# CONTRACT (identical to CombatRoundEmotionService, the sibling built from the same function in
# slice 6A):
#   - Typed RefCounted. Explicit typed dependencies passed at construction — no autoloads,
#     no service locator, no reaching back into FlowRuntime.
#   - Never calls SaveService directly. Both bodies request NO save at all, which is the
#     pre-extraction behaviour and must stay that way: FlowRuntime._mark_save_requested()
#     joins reasons with "|", so a save queued here would glue its reason onto the next
#     dispatch's string.
#   - No UI or scene-tree reference. No flow_machine reference — this class does not (and
#     structurally cannot) transition state or rebuild a snapshot.
#   - Same constructor signature (flow_ctx, config_service, logger) as every sibling service.
#
# LOCATION — core/combat/, beside CombatRoundEmotionService and ShrineService, the other two
# per-round combat consequence helpers _end_round calls. These phases are combat-round
# consequences of the encounter's resolution mode; they are not actor construction (that is
# EnemyActor, which they call) and not placement policy (that is GridService, which they call).
#
# WHAT IT TOUCHES — the complete read/write set, verified line by line rather than assumed:
#
#   READS
#     ectx.resolution_mode                     mode gate for both phases
#     ectx.actors                              is_dead, is_structure, faction, id, name,
#                                              grid_pos, speed, stats.agi
#     ectx.terrain                             via StageTerrain.walkable_set()
#     ectx.combat_state["round_counter"]        re-read locally by BOTH phases (_rec_round /
#                                              _round_no) even though _end_round already has
#                                              it in `round` — preserved verbatim
#     ectx.combat_state["objective_params"]     reinforce_* (RECOVER, PROTECT) / arrivals /
#                                              relief_rounds / duration_turns / phase_fear_relief /
#                                              wave_group / contest_pauses_hold /
#                                              contest_rounds_per_point / arrival_* /
#                                              enemy_level / strong_units / the shrine rite keys
#     ectx.combat_state["hold_counter"]
#     ectx.combat_state["recover_holder_id"]
#     ectx.combat_state["recover_reinforce_count"]
#     ectx.combat_state["initiative_order"]
#     ectx.combat_state["endure_next"] / ["waves_spawned"] / ["total_waves"]
#     flow_ctx.config_service                   get_balance() (grid dims, legacy path) and
#                                              get_actors() (enemy templates + spawn groups).
#                                              NOTE this is flow_ctx.config_service, NOT this
#                                              service's own config_service field, and it is
#                                              null-guarded at every use — both preserved
#                                              exactly, because the two can in principle differ.
#
#   WRITES
#     ectx.actors                              APPENDED (never reordered, never removed)
#     ectx.combat_state["hold_counter"] / ["hold_contest_rounds"] / ["hold_contested"]
#     ectx.combat_state["recover_holder_id"]
#     ectx.combat_state["recover_reinforce_count"]
#     ectx.combat_state["initiative_order"]     appended to the END only
#     ectx.combat_state["endure_next"]          next entry of objective_params.arrivals
#     ectx.combat_state["waves_spawned"]
#     ectx.combat_state["all_waves_spawned"]
#     objective_params arrivals / relief_rounds / duration_turns (ENDURE early clear only)
#     living party Echo "fear" (ENDURE phase relief)
#     grid_pos on the newly built actors, via GridService.assign_grid_pos()
#     five logger lines (combat.recover.hold, combat.recover.holder_assigned,
#     combat.recover.reinforce, combat.wave.spawned)
#
#   NOT TOUCHED, contrary to what a quick read of the block might suggest: save data (never
#   read, never written), ectx.round_bark_events (the trap slice 6A hit — these two phases
#   fire no bark and construct no NarrativeVoiceService), ectx.last_round_results,
#   flow_ctx.save_data, and flow_ctx.flow_machine. flow_ctx is used for exactly one thing:
#   reaching flow_ctx.config_service.
#
#   INDIRECT CALLS, all verified pure: EnemyActor.from_definition() ("No RNG, no OS time.
#   Purely deterministic field mapping." — it calls DerivedStatService.compute_stats and
#   returns a fresh dict), GridService.assign_grid_pos() (writes only the passed actor's
#   grid_pos), GridService.get_board_cols/rows(), StageTerrain.walkable_set(), and
#   GridService.is_adjacent(). None reads or writes save data; none draws RNG.
#
# DETERMINISM. Nothing here draws RNG — placement is an integer score over a total order of
# walkable cells (col desc, row asc, col asc); the no-terrain path is a fixed range scan. No
# dispatch is added or removed (the retreat roll's seed path embeds the tick), and the
# round-counter increment stays in _end_round, untouched (the theft roll's seed path embeds
# the round counter).
#
# ORDERING IS LOAD-BEARING and unchanged. New actors are appended to ectx.actors and to the
# END of combat_state.initiative_order, never re-sorted — the "readiness computed once"
# invariant (V2-COMBAT-001). Actor ids are formatted from the round number and the per-spawn
# index ("recover_reinf_%d_%d" / "wave_%d_%d"); initiative derives a per-actor seed from the
# actor id, so both the id strings and the append order are reproduced byte-for-byte here.
# The order of the three phases and their neighbours:
# emotion tick → RECOVER → reinforcement → ENDURE → GUIDE_SPIRIT.
#
# ONE DELIBERATE NON-VERBATIM CHANGE, and only one. The `{ "birth_stats": ..., "enemy_types": ... }`
# assembly both phases wrote out longhand — carrying the comment "matching FlowEncounterState.enter()
# shape" — now reads ConfigService.get_enemy_actor_cfg(), the single owner introduced by this
# slice. Copying that assembly into a new file would have made four copies of it (AGENTS.md #19).
# The getter returns the same two keys and returns {} for a null ConfigService, which is what
# the `if flow_ctx.config_service != null` guard produced before.

class_name CombatRoundSpawnService
extends RefCounted

# _best_arrival_index, distance_first. A cell nearer than asked ranks after every cell farther away, and
# one step of distance outweighs the spread cost of a whole wave.
const NEARER_RANK := 1000
const DISTANCE_WEIGHT := 1000

var flow_ctx: FlowContext
var config_service: ConfigService
var logger: StructuredLogger


func _init(_flow_ctx: FlowContext, _config_service: ConfigService, _logger: StructuredLogger) -> void:
	flow_ctx = _flow_ctx
	config_service = _config_service
	logger = _logger


## RECOVER phase, run once per round from _end_round AFTER the in-combat emotion tick and
## BEFORE apply_reinforcement_round(). Two sub-steps in a fixed order: hold-counter update,
## then holder designation (again when the holder is dead). Every other mode returns immediately.
##
## Hold counter: no Echo next to the relic resets it. A contested relic (at least one Echo and
## one enemy next to it, enemies >= Echoes; structures and spirits do not count) slows it:
## contest_rounds_per_point contested rounds add one point, 0 = none. These rounds need not follow
## each other; only the reset clears them.
##
## `round` is passed in rather than re-read so that the two log lines below carry the exact
## value _end_round logged in combat.round_end for the same round.
func apply_recover_round(ectx: EncounterContext, round: int, t: int) -> void:
	if ectx.resolution_mode != EncounterResolutionModes.RECOVER:
		return
	var combat_state: Dictionary = ectx.combat_state

	# V2-STAGE-004 P3a — RECOVER: update hold_counter based on echo adjacency to the relic.
	# Locate the relic: first living is_structure actor.
	var _relic: Dictionary = {}
	for _ra in ectx.actors:
		if _ra is Dictionary and bool(_ra.get("is_structure", false)) \
				and not bool(_ra.get("is_dead", false)):
			_relic = _ra
			break
	if not _relic.is_empty():
		var _relic_pos: Dictionary = _relic.get("grid_pos", {})
		var _contact: Dictionary = objective_contact(ectx.actors, _relic_pos)
		var _any_adjacent: bool = int(_contact["echoes"]) > 0
		var _contested: bool = is_contested(_contact) \
			and bool(combat_state.get("objective_params", {}).get("contest_pauses_hold", false))
		if not _any_adjacent:
			combat_state["hold_counter"] = 0
			combat_state["hold_contest_rounds"] = 0
		else:
			add_hold_round(combat_state, _contested,
				int(combat_state.get("objective_params", {}).get("contest_rounds_per_point", 0)))
		combat_state["hold_contested"] = _contested
		logger.debug(t, "combat.recover.hold", "RECOVER hold_counter updated", {
			"round":        round,
			"hold_counter": int(combat_state.get("hold_counter", 0)),
			"adjacent":     _any_adjacent,
			"contested":    _contested,
			"hold_contest_rounds": int(combat_state.get("hold_contest_rounds", 0)),
		})

	# V2-STAGE-004 Distinctiveness §4-D: designate the holder (deterministic pick).
	# Among living echoes: highest speed; tiebreak highest stats.agi; tiebreak lowest id.
	var _holder_now: Dictionary = EncounterContext.find_actor_by_id(
		ectx.actors, str(combat_state.get("recover_holder_id", "")))
	if _holder_now.is_empty() or bool(_holder_now.get("is_dead", false)):
		var _holder_best: Dictionary = {}
		for _hd_a in ectx.actors:
			if not (_hd_a is Dictionary): continue
			if bool(_hd_a.get("is_dead", false)): continue
			if str(_hd_a.get("faction", "")) != "echo": continue
			if _holder_best.is_empty():
				_holder_best = _hd_a
			else:
				var _hd_spd: int  = int(_hd_a.get("speed", 0))
				var _hb_spd: int  = int(_holder_best.get("speed", 0))
				if _hd_spd > _hb_spd:
					_holder_best = _hd_a
				elif _hd_spd == _hb_spd:
					var _hd_agi: int = int(_hd_a.get("stats", {}).get("agi", 0))
					var _hb_agi: int = int(_holder_best.get("stats", {}).get("agi", 0))
					if _hd_agi > _hb_agi:
						_holder_best = _hd_a
					elif _hd_agi == _hb_agi:
						# Tiebreak: lowest id string (lexicographic).
						if str(_hd_a.get("id", "")) < str(_holder_best.get("id", "")):
							_holder_best = _hd_a
		if not _holder_best.is_empty():
			combat_state["recover_holder_id"] = str(_holder_best.get("id", ""))
			logger.info(t, "combat.recover.holder_assigned", "RECOVER holder designated", {
				"round":     round,
				"holder_id": str(combat_state.get("recover_holder_id", "")),
				"holder_name": str(_holder_best.get("name", "")),
			})



## The living Echoes and enemies next to a RECOVER relic or a shrine: { echoes, enemies }. Structures and
## spirits do not count. party_only leaves a Temporary Ally out.
static func objective_contact(actors: Array, cell: Dictionary, party_only: bool = false) -> Dictionary:
	var out := { "echoes": 0, "enemies": 0 }
	for actor in actors:
		if not (actor is Dictionary) or bool(actor.get("is_dead", false)) \
				or bool(actor.get("is_structure", false)) or bool(actor.get("is_spirit", false)) \
				or not GridService.is_adjacent(actor.get("grid_pos", {}), cell):
			continue
		match str(actor.get("faction", "")):
			"echo":
				if not (party_only and bool(actor.get("is_ally", false))):
					out["echoes"] += 1
			"enemy": out["enemies"] += 1
	return out


## At least one Echo and at least as many enemies are next to the objective.
static func is_contested(contact: Dictionary) -> bool:
	return int(contact["echoes"]) > 0 and int(contact["enemies"]) >= int(contact["echoes"])


## Adds one held round to hold_counter. A contested round is slow: rounds_per_point of them add one
## point, 0 = none.
static func add_hold_round(combat_state: Dictionary, contested: bool, rounds_per_point: int) -> void:
	if contested:
		if rounds_per_point <= 0:
			return
		var slowed: int = int(combat_state.get("hold_contest_rounds", 0)) + 1
		combat_state["hold_contest_rounds"] = slowed % rounds_per_point
		if slowed < rounds_per_point:
			return
	combat_state["hold_counter"] = int(combat_state.get("hold_counter", 0)) + 1


## RECOVER and PROTECT: the interval reinforcement spawn, run directly after
## apply_recover_round(). The PROTECT arrivals use the same params, counter and actor ids.
## The trigger is reinforcement_due(), which arrivals_next_round() also reads.
func apply_reinforcement_round(ectx: EncounterContext, t: int) -> void:
	if not _has_reinforcements(ectx.resolution_mode):
		return
	var combat_state: Dictionary = ectx.combat_state
	var _rec_obj2: Dictionary = combat_state.get("objective_params", {})
	var _reinf_size: int       = int(_rec_obj2.get("reinforce_size", 1))
	var _reinf_group: String   = str(_rec_obj2.get("reinforce_group", "group.vale_patrol_sm"))
	var _rec_round: int        = int(combat_state.get("round_counter", 0))
	var _rec_reinf_count: int  = int(combat_state.get("recover_reinforce_count", 0))
	if reinforcement_due(ObjectiveClock.at(combat_state, _rec_round), _rec_obj2, _rec_reinf_count):
		# actor_cfg matching FlowEncounterState.enter() shape — now via the single owner,
		# ConfigService.get_enemy_actor_cfg(). Same two keys; {} when config_service is null.
		var _ri_actor_cfg: Dictionary = _enemy_actor_cfg(ectx)
		var _ri_actors_json: Dictionary = {}
		if flow_ctx.config_service != null:
			_ri_actors_json = flow_ctx.config_service.get_actors()
		var _ri_actors_data: Dictionary = _ri_actors_json.get("data", {})
		var _ri_enemies_dict: Dictionary = _ri_actors_data.get("enemies", {})
		var _ri_groups_dict: Dictionary  = _ri_actors_data.get("groups", {})
		var _ri_group_def: Dictionary    = _ri_groups_dict.get(_reinf_group, {})
		var _ri_spawns: Array = _ri_group_def.get("spawns", []) if not _ri_group_def.is_empty() else []
		var _ri_new_actors: Array = []
		var _ri_built: int = 0
		var _ri_tmpl_idx: int = 0
		while _ri_built < _reinf_size and not _ri_spawns.is_empty():
			var _ri_sp: Dictionary = _ri_spawns[_ri_tmpl_idx % _ri_spawns.size()]
			_ri_tmpl_idx += 1
			if not (_ri_sp is Dictionary): continue
			var _ri_template_id: String = str(_ri_sp.get("template_id", ""))
			var _ri_tmpl: Dictionary = _ri_enemies_dict.get(_ri_template_id, {})
			if _ri_tmpl.is_empty(): continue
			var _ri_type_key: String = _ri_template_id
			if _ri_type_key.begins_with("enemy."):
				_ri_type_key = _ri_type_key.substr(6)
			var _ri_defn: Dictionary = {
				"id":      "recover_reinf_%d_%d" % [_rec_round, _ri_built],
				"name":   str(_ri_tmpl.get("name", _ri_template_id)),
				"type":   _ri_type_key,
				"level":  roundi(float(_rec_obj2.get("enemy_level", 1))),
				"strength_level": float(_rec_obj2.get("enemy_level", 1)),
				"by_strength": true,
				"faction": "enemy",
			}
			_ri_new_actors.append(EnemyActor.from_definition(_ri_defn, t, _ri_actor_cfg))
			_ri_built += 1
		# Deterministic placement. Only the actors that got a cell come back — see
		# _place_enemy_spawns().
		var _ri_placed: Array = _place_enemy_spawns(ectx, _ri_new_actors)
		# Append to ectx.actors + END of initiative_order (never re-sort).
		var _ri_init_order: Array = combat_state.get("initiative_order", [])
		for _ri_na in _ri_placed:
			ectx.actors.append(_ri_na)
			_ri_init_order.append({ "id": str(_ri_na.get("id", "")), "name": str(_ri_na.get("name", "")) })
		combat_state["initiative_order"] = _ri_init_order
		combat_state["recover_reinforce_count"] = _rec_reinf_count + _ri_placed.size()
		logger.info(t, "combat.recover.reinforce", "Reinforcement spawned", {
			"round":              _rec_round,
			"count":              _ri_placed.size(),
			"reinforce_group":    _reinf_group,
			"total_reinforced":   int(combat_state.get("recover_reinforce_count", 0)),
		})


## ENDURE phase, run once per round from _end_round after apply_reinforcement_round(). Every other
## mode returns at once. Order: early-clear shift, phase fear relief, then the arrivals that are due.
##
## The schedule is objective_params "arrivals" and "relief_rounds" (endure_schedule(), written once
## by EncounterSetupService). An early clear moves the rest of it, and duration_turns, earlier.
func apply_endure_wave_spawn(ectx: EncounterContext, t: int) -> void:
	if ectx.resolution_mode != EncounterResolutionModes.ENDURE:
		return
	var combat_state: Dictionary = ectx.combat_state
	var params: Dictionary = combat_state.get("objective_params", {})
	var arrivals: Array = params.get("arrivals", [])
	if arrivals.is_empty():
		return
	var round_no: int = int(combat_state.get("round_counter", 0))
	var next: int = int(combat_state.get("endure_next", 0))
	_shift_after_early_clear(ectx.actors, params, round_no, next)
	_apply_phase_relief(ectx.actors, params, round_no, t)

	var count: int = 0
	var units: Array = []
	while next < arrivals.size() and int(arrivals[next]["round"]) <= round_no:
		var arrival: Dictionary = arrivals[next]
		count += int(arrival["count"])
		units.append_array(endure_units(params, arrival))
		if int(arrival["half"]) == 0:
			combat_state["waves_spawned"] = int(arrival["attack"]) + 1
		next += 1
	combat_state["endure_next"] = next
	combat_state["all_waves_spawned"] = not arrivals.slice(next).any(
		func(a: Dictionary) -> bool: return int(a["count"]) > 0)
	if count <= 0:
		return

	var placed: Array = spawn_endure_arrival(ectx, params, round_no, count, t, units)
	_append_to_initiative(combat_state, placed)
	logger.info(t, "combat.wave.spawned", "ENDURE wave spawned", {
		"round":             round_no,
		"count":             placed.size(),
		"wave_group":        str(params.get("wave_group", "")),
		"waves_spawned":     int(combat_state.get("waves_spawned", 0)),
		"total_waves":       int(combat_state.get("total_waves", 0)),
		"all_waves_spawned": bool(combat_state.get("all_waves_spawned", false)),
	})


## Append the ids to the END of initiative_order. Never re-sort: readiness is computed once.
static func _append_to_initiative(combat_state: Dictionary, placed: Array) -> void:
	var order: Array = combat_state.get("initiative_order", [])
	for actor in placed:
		order.append({ "id": str(actor.get("id", "")), "name": str(actor.get("name", "")) })
	combat_state["initiative_order"] = order


## PURIFY_SHRINE rite: the wave that is due at the end of this round. Every other fight returns at once.
## The schedule is objective_params "arrivals" (shrine_schedule(), written once by EncounterSetupService).
## A kill never moves it. all_waves_spawned opens the kill-all win (CombatState.check_end_condition).
func apply_shrine_wave_spawn(ectx: EncounterContext, t: int) -> void:
	if not ShrineService.rite_enabled(ectx.resolution_mode, ectx.combat_state.get("objective_params", {})):
		return
	var combat_state: Dictionary = ectx.combat_state
	var params: Dictionary = combat_state["objective_params"]
	var round_no: int = int(combat_state.get("round_counter", 0))
	for arrival: Dictionary in params.get("arrivals", []):
		if int(arrival["round"]) != ObjectiveClock.at(combat_state, round_no):
			continue
		var last: bool = bool(arrival["last"])
		var placed: Array = spawn_endure_arrival(ectx, params, round_no, int(arrival["count"]), t,
			params.get("strong_units", []) if last else [])
		_append_to_initiative(combat_state, placed)
		combat_state["waves_spawned"] = int(combat_state.get("waves_spawned", 0)) + 1
		if last:
			combat_state["all_waves_spawned"] = true
		logger.info(t, "combat.wave.spawned", "Shrine wave spawned", {
			"round":     round_no,
			"count":     placed.size(),
			"last_wave": last,
		})


## The waves of a shrine rite: [{ round, count, last }]. Normal waves come at the end of every
## wave_interval rounds before the rite length (hold_rounds), the last wave last_wave_delay rounds after it.
static func shrine_schedule(params: Dictionary, normal: int, last: int) -> Array:
	var rite_rounds: int = int(params["hold_rounds"])
	var interval: int = int(params["wave_interval"])
	var out: Array = []
	for round_no in range(interval, rite_rounds, interval):
		out.append({ "round": round_no, "count": normal, "last": false })
	out.append({ "round": rite_rounds + int(params["last_wave_delay"]), "count": last, "last": true })
	return out


## Builds count enemies from wave_group (the group repeats), places them, appends them to
## ectx.actors and returns the placed ones. EncounterSetupService calls it with round 0.
## A non-empty units[n] (an EnemyForceService unit) replaces the group member n.
func spawn_endure_arrival(ectx: EncounterContext, params: Dictionary, round_no: int,
		count: int, t: int, units: Array = []) -> Array:
	var actor_cfg: Dictionary = _enemy_actor_cfg(ectx)
	var actors_json: Dictionary = {}
	if flow_ctx.config_service != null:
		actors_json = flow_ctx.config_service.get_actors()
	var data: Dictionary = actors_json.get("data", {})
	var enemies: Dictionary = data.get("enemies", {})
	var group: Dictionary = data.get("groups", {}).get(
		str(params.get("wave_group", "group.vale_patrol_sm")), {})
	var spawns: Array = group.get("spawns", [])
	var new_actors: Array = []
	var index: int = 0
	while new_actors.size() < count and not spawns.is_empty():
		var spawn: Variant = spawns[index % spawns.size()]
		index += 1
		# A group with no usable template ends the loop instead of spinning.
		if index > (count + 1) * spawns.size():
			break
		if not (spawn is Dictionary):
			continue
		var template_id: String = str(spawn.get("template_id", ""))
		var template: Dictionary = enemies.get(template_id, {})
		if template.is_empty():
			continue
		var id: String = "wave_%d_%d" % [round_no, new_actors.size()]
		var unit: Dictionary = units[new_actors.size()] if new_actors.size() < units.size() else {}
		if not unit.is_empty():
			var strong: Dictionary = EnemyForceService.build_actor(unit, id, enemies,
				str(params.get("strong_base_template", "")), t, actor_cfg)
			if not strong.is_empty():
				new_actors.append(strong)
				continue
		new_actors.append(EnemyActor.from_definition({
			"id":      id,
			"name":    str(template.get("name", template_id)),
			"type":    template_id.trim_prefix("enemy."),
			"level":   roundi(float(params.get("enemy_level", 1))),
			"strength_level": float(params.get("enemy_level", 1)),
			"by_strength": true,
			"faction": "enemy",
		}, t, actor_cfg))
	var placed: Array = _place_enemy_spawns(ectx, new_actors)
	ectx.actors.append_array(placed)
	return placed


## The enemy actor config with what the health draw of this fight needs.
func _enemy_actor_cfg(ectx: EncounterContext) -> Dictionary:
	var cfg: Dictionary = ConfigService.get_enemy_actor_cfg(flow_ctx.config_service)
	cfg["campaign_seed"] = flow_ctx.campaign_seed
	cfg["encounter_id"] = ectx.encounter_id
	return cfg


## The composed units of one ENDURE arrival: `count` entries, {} = the plain group member.
## objective_params.strong_units holds the last attack only, strong units first, so they come in its
## first half; the second half holds the plain enemies.
static func endure_units(params: Dictionary, arrival: Dictionary) -> Array:
	var count: int = int(arrival["count"])
	var out: Array = []
	if int(arrival["attack"]) == int(params.get("attack_count", 3)) - 1:
		var units: Array = params.get("strong_units", [])
		var start: int = int(params.get("attack_size", 0)) - count if int(arrival["half"]) == 1 else 0
		out = units.slice(start, start + count)
	while out.size() < count:
		out.append({})
	return out


## When no enemy lives and the next arrival starts a new attack, one quiet round passes and the
## attack comes at the end of it. The later arrivals, the reliefs and the end move with it. A clear
## between the two halves of one attack changes nothing.
static func _shift_after_early_clear(actors: Array, params: Dictionary, round_no: int, next: int) -> void:
	var arrivals: Array = params.get("arrivals", [])
	if next >= arrivals.size() or int(arrivals[next]["half"]) != 0:
		return
	for actor in actors:
		if str(actor.get("faction", "")) == "enemy" and not bool(actor.get("is_dead", false)):
			return
	var shift: int = int(arrivals[next]["round"]) - (round_no + 1)
	if shift <= 0:
		return
	for i in range(next, arrivals.size()):
		arrivals[i]["round"] = int(arrivals[i]["round"]) - shift
	var reliefs: Array = params.get("relief_rounds", [])
	for i in range(reliefs.size()):
		if int(reliefs[i]) > round_no:
			reliefs[i] = maxi(round_no, int(reliefs[i]) - shift)
	params["duration_turns"] = int(params.get("duration_turns", 0)) - shift


## End of a survive phase: each living party Echo loses up to phase_fear_relief fear, through the
## recovery taper. A Temporary Ally and a joined spirit are not party Echoes.
func _apply_phase_relief(actors: Array, params: Dictionary, round_no: int, t: int) -> void:
	if not (params.get("relief_rounds", []) as Array).has(round_no):
		return
	var emotion_cfg: Dictionary = {}
	if flow_ctx.config_service != null:
		emotion_cfg = flow_ctx.config_service.get_balance().get("data", {}) \
			.get("combat", {}).get("emotion", {})
	# The sum of the post-clamp change, not the nominal value: the taper and the floor differ per Echo.
	var applied: int = 0
	var relieved: int = 0
	for actor in actors:
		if str(actor.get("faction", "")) != "echo" or bool(actor.get("is_dead", false)) \
				or bool(actor.get("is_spirit", false)) or bool(actor.get("is_ally", false)):
			continue
		var relief: int = LeadershipEmotionService.apply_fear_relief(
			actor, int(params.get("phase_fear_relief", 0)), emotion_cfg)
		var before: int = int(actor.get("fear", 0))
		actor["fear"] = maxi(0, before - relief)
		if before > int(actor["fear"]):
			applied += before - int(actor["fear"])
			relieved += 1
	if applied > 0:
		logger.debug(t, "combat.wave.relief", "ENDURE phase ended — fear reduction", {
			"round":         round_no,
			"echoes":        relieved,
			"fear_relieved": applied,
		})


## Enemies in each ENDURE attack. party = the party Echoes at the fight start.
static func endure_attack_size(params: Dictionary, party: int) -> int:
	return maxi(0, floori(float(params.get("enemies_per_echo", 1.0)) * party
		+ float(params.get("enemies_base", 1.0)) + 0.5))


## Rounds of the whole ENDURE fight before an early clear.
static func endure_total_rounds(params: Dictionary) -> int:
	return int(params.get("attack_count", 3)) \
		* (int(params.get("attack_rounds", 2)) + int(params.get("survive_rounds", 2)))


## The ENDURE timetable. Each attack is followed by one survive phase. Attack n starts in round s;
## its enemies arrive in two halves, at the end of rounds s-1 and s (round 0 = the fight start).
## Returns { "arrivals": [{ round, attack, half, count }], "relief_rounds": [int] }. A relief comes
## at the end of each survive phase but the last, which ends the fight.
static func endure_schedule(params: Dictionary, attack_size: int) -> Dictionary:
	var attacks: int = int(params.get("attack_count", 3))
	var span: int = int(params.get("attack_rounds", 2)) + int(params.get("survive_rounds", 2))
	var first_half: int = ceili(attack_size / 2.0)
	var arrivals: Array = []
	var reliefs: Array = []
	for n in range(attacks):
		var start: int = n * span + 1
		arrivals.append({ "round": start - 1, "attack": n, "half": 0, "count": first_half })
		arrivals.append({ "round": start, "attack": n, "half": 1, "count": attack_size - first_half })
		if n < attacks - 1:
			reliefs.append((n + 1) * span)
	return { "arrivals": arrivals, "relief_rounds": reliefs }


## The phase that round_no belongs to: { "kind": "attack"|"survive", "index": 1.., "rounds_left": n },
## rounds_left including round_no. {} without a schedule.
static func endure_phase(params: Dictionary, round_no: int) -> Dictionary:
	var starts: Array = []
	for arrival in params.get("arrivals", []):
		if int(arrival["half"]) == 0:
			starts.append(int(arrival["round"]) + 1)
	if starts.is_empty():
		return {}
	var index: int = 0
	while index + 1 < starts.size() and int(starts[index + 1]) <= round_no:
		index += 1
	var attack_end: int = int(starts[index]) + int(params.get("attack_rounds", 2))
	if round_no < attack_end:
		return { "kind": "attack", "index": index + 1, "rounds_left": attack_end - round_no }
	var last: int = int(starts[index + 1]) - 1 if index + 1 < starts.size() \
		else int(params.get("duration_turns", 0))
	return { "kind": "survive", "index": index + 1, "rounds_left": maxi(0, last - round_no + 1) }


## True when a RECOVER or PROTECT reinforcement arrives at the end of round_no.
static func reinforcement_due(round_no: int, params: Dictionary, spawned: int) -> bool:
	var interval: int = int(params.get("reinforce_interval", 2))
	return round_no > 0 and interval > 0 and round_no % interval == 0 \
		and int(params.get("reinforce_size", 1)) > 0 \
		and spawned < int(params.get("reinforce_max_total", 4))


static func has_arrivals(mode: String, params: Dictionary) -> bool:
	return mode == EncounterResolutionModes.ENDURE \
		or _has_reinforcements(mode) and int(params.get("reinforce_size", 1)) > 0 \
		or ShrineService.rite_enabled(mode, params)


static func _has_reinforcements(mode: String) -> bool:
	return mode == EncounterResolutionModes.RECOVER or mode == EncounterResolutionModes.PROTECT


## True while a later round can still bring enemies. Pure read.
static func more_arrivals(mode: String, params: Dictionary, combat_state: Dictionary) -> bool:
	if mode == EncounterResolutionModes.ENDURE or ShrineService.rite_enabled(mode, params):
		return not bool(combat_state.get("all_waves_spawned", false))
	return _has_reinforcements(mode) and int(params.get("reinforce_size", 1)) > 0 \
		and int(combat_state.get("recover_reinforce_count", 0)) < int(params.get("reinforce_max_total", 4))


## True when new enemies arrive at the end of the round after combat_state.round_counter.
## Pure read. While a round is in progress, its own arrival is not yet in the reinforcement
## count, so the count is advanced first.
static func arrivals_next_round(mode: String, params: Dictionary, combat_state: Dictionary) -> bool:
	var round_no: int = int(combat_state.get("round_counter", 0))
	var spawned: int = int(combat_state.get("recover_reinforce_count", 0))
	if str(combat_state.get("round_phase", "")) == "in_round" and _has_reinforcements(mode) \
			and reinforcement_due(ObjectiveClock.at(combat_state, round_no), params, spawned):
		spawned += int(params.get("reinforce_size", 1))
	return arrival_count(mode, params, combat_state, round_no + 1, spawned) > 0


## The number of enemies that arrive at the end of fight round `round_no`. `spawned` = the
## reinforcements so far (RECOVER, PROTECT).
static func arrival_count(mode: String, params: Dictionary, combat_state: Dictionary, round_no: int,
		spawned: int) -> int:
	if mode == EncounterResolutionModes.ENDURE or ShrineService.rite_enabled(mode, params):
		var due: int = round_no if mode == EncounterResolutionModes.ENDURE \
			else ObjectiveClock.at(combat_state, round_no)
		var count: int = 0
		for arrival: Dictionary in params.get("arrivals", []):
			if int(arrival["round"]) == due:
				count += int(arrival["count"])
		return count
	if not _has_reinforcements(mode) or int(params.get("reinforce_size", 1)) <= 0:
		return 0
	return int(params.get("reinforce_size", 1)) \
		if reinforcement_due(ObjectiveClock.at(combat_state, round_no), params, spawned) else 0


## Shrine rite: the last wave arrives at the end of the round after round_counter. Pure read.
static func last_wave_next_round(params: Dictionary, combat_state: Dictionary) -> bool:
	var due: int = ObjectiveClock.at(combat_state, int(combat_state.get("round_counter", 0)) + 1)
	return (params.get("arrivals", []) as Array).any(func(a: Dictionary) -> bool:
		return bool(a["last"]) and int(a["round"]) == due)


## Run at the end of each round and at fight start: chooses the cells of the arrivals of the next
## round and keeps them in combat_state.arrival_cells ({} with none), so that the player sees them.
func announce_arrivals(ectx: EncounterContext) -> void:
	var state: Dictionary = ectx.combat_state
	var params: Dictionary = state.get("objective_params", {})
	var round_no: int = int(state.get("round_counter", 0)) + 1
	var count: int = arrival_count(ectx.resolution_mode, params, state, round_no,
		int(state.get("recover_reinforce_count", 0)))
	var cells: Array = []
	if count > 0:
		cells = _area_cells(ectx, count, ectx.actors)
		# ENDURE on a board without areas: show where the older placement rule would put them now.
		if cells.is_empty() and ectx.resolution_mode == EncounterResolutionModes.ENDURE:
			cells = _preview_cells(ectx, count)
	state["arrival_cells"] = { "round": round_no, "cells": cells } if not cells.is_empty() else {}


## The cells the placement without areas gives `count` enemies on the board as it is. Writes nothing.
func _preview_cells(ectx: EncounterContext, count: int) -> Array:
	var stand_ins: Array = []
	for i in range(count):
		stand_ins.append({})
	var out: Array = []
	for stand_in: Dictionary in _place_enemy_spawns(ectx, stand_ins, false):
		out.append((stand_in["grid_pos"] as Dictionary).duplicate())
	return out


## The announced cells for the arrival of this round, [] when nothing was announced for it.
func _announced_cells(ectx: EncounterContext) -> Array:
	var announced: Dictionary = ectx.combat_state.get("arrival_cells", {})
	return announced.get("cells", []) \
		if int(announced.get("round", -1)) == int(ectx.combat_state.get("round_counter", 0)) else []


## Cells in the enemy areas of this fight, [] on a board without areas.
func _area_cells(ectx: EncounterContext, count: int, standing: Array) -> Array:
	var areas: Array = ectx.start_areas.get("enemy", [])
	var cfg: Dictionary = _start_areas_cfg()
	if areas.is_empty() or cfg.is_empty():
		return []
	var keep_away: Array = []
	var occupied: Dictionary = {}
	for actor: Dictionary in standing:
		if bool(actor.get("is_dead", false)):
			continue
		var pos: Dictionary = actor["grid_pos"]
		occupied["%d,%d" % [pos["col"], pos["row"]]] = true
		if bool(actor.get("is_structure", false)) or str(actor.get("faction", "")) == "echo":
			keep_away.append(pos)
	return StartAreaRules.arrival_cells(areas, keep_away, occupied, count,
		int(ectx.combat_state.get("arrival_seq", 0)), cfg)


func _start_areas_cfg() -> Dictionary:
	if flow_ctx.config_service == null:
		return {}
	return flow_ctx.config_service.get_balance().get("data", {}).get("combat", {}).get("start_areas", {})


## Gives the new actors the announced cells (or new ones) of the enemy areas. A cell that is taken
## now gives the nearest free cell.
func _place_in_areas(ectx: EncounterContext, new_actors: Array, region: Dictionary) -> Array:
	var cells: Array = _announced_cells(ectx)
	var areas: Array = ectx.start_areas.get("enemy", [])
	if cells.size() < new_actors.size() and not areas.is_empty():
		cells = _area_cells(ectx, new_actors.size(), ectx.actors)
	var occupied: Dictionary = GridService.occupied_cells(
		[ectx.actors.filter(func(a: Dictionary) -> bool: return not bool(a.get("is_dead", false)))])
	var placed: Array = []
	for i in range(new_actors.size()):
		var want: Dictionary = cells[i] if i < cells.size() \
			else (areas[0]["post"] if not areas.is_empty() else cells.back())
		var cell: Dictionary = StartAreaRules.nearest_free(want, region, occupied)
		if cell.is_empty():
			break
		occupied["%d,%d" % [cell["col"], cell["row"]]] = true
		GridService.assign_grid_pos(new_actors[i], cell["col"], cell["row"])
		placed.append(new_actors[i])
	# The next arrival starts at the next area.
	if ectx.combat_state.is_empty():
		ectx.start_areas["used"] = placed.size()
	else:
		ectx.combat_state["arrival_seq"] = int(ectx.combat_state.get("arrival_seq", 0)) + placed.size()
	return placed


## The one placement routine all enemy arrivals use. Hands free cells to the new actors and
## returns ONLY the actors that received a cell.
##
## With objective_params.arrival_distance > 0 each actor takes the cell closest to that
## Chebyshev distance from the anchor (see _arrival_anchor()). A cell nearer than
## arrival_spread_distance to an earlier pick of the same spawn costs arrival_spread_penalty
## cells, so a wave comes from several sides. Ties go to the first cell in the candidate order.
## Integer maths only; no RNG.
##
## The candidate order is determinism-critical: walkable cells descending by column (highest
## column = enemy side), row ascending, column ascending. The legacy (no terrain) branch walks
## the board in that same order directly. With arrival_distance 0 or absent, actors take cells
## in that order. Do not reorder either one.
##
## This does NOT route through GridService.place_on_terrain(). That helper picks ONE cell ranked
## by distance to a target column and its occupancy helper counts dead actors as occupying their
## cell; this routine hands out N cells ranked enemy-side-first and treats a dead actor's cell as
## free. Forcing the two together would move every wave spawn cell.
##
## Candidates are restricted to the host region (GridService.largest_walkable_region), so a
## spawn never lands on a moated island it cannot leave.
##
## D09: an actor that gets no cell is not returned, so the caller never appends it to
## ectx.actors. Appending it would leave EnemyActor's default grid_pos {0,0} — an echo-side cell
## that a living actor may already stand on. A spawn that cannot be placed is dropped; the next
## interval tries again on a board that may have opened up.
##
## The distance comes before the spread (_best_arrival_index, distance_first). ENDURE alone weighs the
## two together: its arrivals gather around the moving party, not around an object.
##
func _place_enemy_spawns(ectx: EncounterContext, new_actors: Array, use_announced: bool = true) -> Array:
	var standing: Array = ectx.actors
	var walkable: Dictionary = StageTerrain.walkable_set(ectx.terrain) \
		if not ectx.terrain.is_empty() else {}
	var occupied: Dictionary = {}
	for oa in standing:
		if oa is Dictionary and not bool(oa.get("is_dead", false)):
			var op: Dictionary = oa.get("grid_pos", {})
			if not op.is_empty():
				occupied["%d,%d" % [int(op.get("col", 0)), int(op.get("row", 0))]] = true

	# Host-region filter (V2-COMBAT-003 defect fix). Without this, a candidate can land on a
	# moated island: unreachable ground that nothing can walk off. GridService.largest_walkable_region
	# is the one host-region authority — EncounterSetupService.gd:392 uses the same call for
	# initial placement. The `not host_region.is_empty()` fallback below is defensive. It does not
	# fire in practice: StageTerrain._is_walkable_in_bounds skips the bounds test when bounds are
	# empty, so a region with no bounds still comes back non-empty. The `walkable.is_empty()` guard
	# above already excludes the only case that could return an empty region. The no-terrain legacy
	# path is protected by that guard, not by this fallback.
	var host_region: Dictionary = {}
	if not walkable.is_empty():
		var bounds: Dictionary = ectx.terrain.get("bounds", {})
		host_region = GridService.largest_walkable_region(walkable, bounds)
	if not host_region.is_empty() and (not (ectx.start_areas.get("enemy", []) as Array).is_empty() \
			or use_announced and not _announced_cells(ectx).is_empty()):
		return _place_in_areas(ectx, new_actors, host_region)

	var candidate_keys: Array = []
	if not walkable.is_empty():
		for k in walkable:
			if occupied.has(k):
				continue
			if not host_region.is_empty() and not host_region.has(k):
				continue
			candidate_keys.append(k)
		candidate_keys.sort_custom(func(a: String, b: String) -> bool:
			var _ap := a.split(","); var _bp := b.split(",")
			var _ac: int = int(_ap[0]); var _bc: int = int(_bp[0])
			if _ac != _bc: return _ac > _bc  # highest col first (enemy side)
			var _ar: int = int(_ap[1]); var _br: int = int(_bp[1])
			if _ar != _br: return _ar < _br   # row asc tiebreak
			return _ac < _bc                  # col asc final tiebreak
		)
	else:
		# Legacy path (no terrain): rightmost columns, descending col then ascending row.
		var bal_leg: Dictionary = {}
		if flow_ctx.config_service != null:
			bal_leg = flow_ctx.config_service.get_balance()
		var grid_leg: Dictionary = bal_leg.get("data", {}).get("grid", {})
		var cols: int = GridService.get_board_cols(grid_leg)
		var rows: int = GridService.get_board_rows(grid_leg)
		for c in range(cols - 1, -1, -1):
			for r in range(rows):
				var leg_k: String = "%d,%d" % [c, r]
				if not occupied.has(leg_k):
					candidate_keys.append(leg_k)

	# combat_state is empty at encounter setup (the round 0 ENDURE arrival).
	var params: Dictionary = ectx.combat_state.get("objective_params", ectx.objective_params)
	var distance: int = int(params.get("arrival_distance", 0))
	var anchor: Dictionary = _arrival_anchor(standing) if distance > 0 else {}
	var spread: int = int(params.get("arrival_spread_distance", 0))
	var penalty: int = int(params.get("arrival_spread_penalty", 0))

	var placed: Array = []
	var picks: Array[Vector2i] = []
	var distance_first: bool = ectx.resolution_mode != EncounterResolutionModes.ENDURE
	for na in new_actors:
		if candidate_keys.is_empty():
			break
		var chosen: int = 0 if anchor.is_empty() \
			else _best_arrival_index(candidate_keys, anchor, distance, picks, spread, penalty, distance_first)
		var parts := str(candidate_keys[chosen]).split(",")
		var cell := Vector2i(int(parts[0]), int(parts[1]))
		candidate_keys.remove_at(chosen)
		picks.append(cell)
		GridService.assign_grid_pos(na, cell.x, cell.y)
		placed.append(na)
	return placed


## The point arrivals gather around: the structure, or with no structure the centre of the
## living Echoes. Returned as a coordinate sum and a count, so the centre stays exact in
## integers. {} when there is neither.
static func _arrival_anchor(actors: Array) -> Dictionary:
	var sum := Vector2i.ZERO
	var count: int = 0
	for actor in actors:
		if not (actor is Dictionary):
			continue
		var pos: Dictionary = actor.get("grid_pos", {})
		var cell := Vector2i(int(pos.get("col", 0)), int(pos.get("row", 0)))
		if bool(actor.get("is_structure", false)):
			return { "sum": cell, "count": 1 }
		if str(actor.get("faction", "")) == "echo" and not bool(actor.get("is_dead", false)):
			sum += cell
			count += 1
	return { "sum": sum, "count": count } if count > 0 else {}


## Lowest score wins; the strict comparison keeps the earliest candidate on a tie. Every term
## is scaled by the anchor count.
## distance_first: the exact distance, then the nearest one above it, then the nearest one below it.
## The spread then only chooses between cells at the same distance.
static func _best_arrival_index(candidate_keys: Array, anchor: Dictionary, distance: int,
		picks: Array[Vector2i], spread: int, penalty: int, distance_first: bool = false) -> int:
	var sum: Vector2i = anchor["sum"]
	var count: int = int(anchor["count"])
	var best: int = 0
	var best_score: int = -1
	for i in range(candidate_keys.size()):
		var parts := str(candidate_keys[i]).split(",")
		var cell := Vector2i(int(parts[0]), int(parts[1]))
		var offset: Vector2i = (cell * count - sum).abs()
		var off: int = maxi(offset.x, offset.y) - distance * count
		var score: int = absi(off)
		if distance_first:
			score = (off if off >= 0 else NEARER_RANK - off) * DISTANCE_WEIGHT
		for pick: Vector2i in picks:
			var gap: Vector2i = (cell - pick).abs()
			if maxi(gap.x, gap.y) < spread:
				score += penalty * count
		if best_score < 0 or score < best_score:
			best_score = score
			best = i
	return best
