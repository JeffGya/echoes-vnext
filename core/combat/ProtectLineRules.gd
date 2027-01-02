class_name ProtectLineRules
extends RefCounted

## PROTECT "hold the line": the one owner of the anchor choice, of the contact rule and of the start
## cells of the Echoes. A shrine rite (PURIFY_SHRINE) uses the same rules; its first anchor is the
## purifier. Pure rules on the live actors, no RNG. refresh_anchor() writes only
## combat_state[ANCHOR_KEY]; place_line() writes only the grid_pos of party Echoes, at setup.
##
## objective_params keys (from balance.json objective_modes; 0, false or absent = the rule is off):
## hold_line (one anchor stays at the object), enemies_held_per_echo (contact rule),
## anchor_starts_at_object, line_start_distance (start cells), anchor_guards_object (see turn_facts).

const ANCHOR_KEY := "protect_anchor_id"


## Writes the anchor of this moment. Called at the start of each activation.
static func refresh_anchor(ectx: EncounterContext) -> void:
	if _params(ectx).get("hold_line", false):
		ectx.combat_state[ANCHOR_KEY] = anchor_id(ectx)


## The party Echo that stays at the object, or "". The current anchor keeps the role while it can.
## Else the Echo nearest to the object, tie by id. An Echo in the refusal cycle is only chosen when
## every party Echo is in it. "" with a dead or stolen object. A Temporary Ally or a spirit is never it.
static func anchor_id(ectx: EncounterContext) -> String:
	if not _params(ectx).get("hold_line", false) or bool(ectx.combat_state.get("totem_stolen", false)):
		return ""
	var object: Dictionary = {}
	var willing: Array = []
	var refusing: Array = []
	for actor: Dictionary in ectx.actors:
		if not _is_active(actor):
			continue
		if bool(actor.get("is_structure", false)):
			if object.is_empty():
				object = actor
		elif _is_party_echo(actor):
			(refusing if actor.has("_refusal_cycle") else willing).append(actor)
	if object.is_empty():
		return ""
	# purifier_id is "" in PROTECT.
	var current: String = str(ectx.combat_state.get(ANCHOR_KEY, ectx.purifier_id))
	var best: String = ""
	var best_distance: int = 0
	for echo: Dictionary in (refusing if willing.is_empty() else willing):
		var id: String = str(echo["id"])
		if id == current:
			return id
		var distance: int = GridService.chebyshev_distance(echo["grid_pos"], object["grid_pos"])
		if best.is_empty() or distance < best_distance or (distance == best_distance and id < best):
			best = id
			best_distance = distance
	return best


## Fight start, with anchor_starts_at_object: the Echo nearest to the object (tie by id, as anchor_id
## chooses), or the purifier of a shrine rite, goes next to it. With line_start_distance > 0 each other
## party Echo that is farther away goes to that distance. Each takes the free cell of the host region
## closest to its distance, then closest to its old cell. Call it after every other actor has its cell.
static func place_line(ectx: EncounterContext) -> void:
	var params: Dictionary = ectx.objective_params
	if not bool(params.get("anchor_starts_at_object", false)) or ectx.terrain.is_empty():
		return
	var object: Dictionary = {}
	var echoes: Array = []
	for actor: Dictionary in ectx.actors:
		if bool(actor.get("is_structure", false)):
			object = actor
		elif _is_party_echo(actor) and _is_active(actor):
			echoes.append(actor)
	if object.is_empty():
		return
	var walkable: Dictionary = StageTerrain.walkable_set(ectx.terrain)
	var region: Dictionary = GridService.largest_walkable_region(walkable, ectx.terrain.get("bounds", {}))
	var away := func(cell: Dictionary) -> int: return GridService.chebyshev_distance(cell, object["grid_pos"])
	echoes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(str(a["id"]) != ectx.purifier_id), away.call(a["grid_pos"]), str(a["id"])] \
			< [int(str(b["id"]) != ectx.purifier_id), away.call(b["grid_pos"]), str(b["id"])])
	for n in range(echoes.size()):
		var distance: int = 1 if n == 0 else int(params.get("line_start_distance", 0))
		var from: Dictionary = echoes[n]["grid_pos"]
		if distance <= 0 or away.call(from) <= distance:
			continue
		var best: Array = []
		for cell: Dictionary in GridService.collect_unoccupied_cells(
				walkable, GridService.occupied_cells([ectx.actors]), region):
			var key: Array = [absi(away.call(cell) - distance),
				absi(int(cell["col"]) - int(from["col"])) + absi(int(cell["row"]) - int(from["row"])),
				int(cell["col"]), int(cell["row"])]
			if best.is_empty() or key < best:
				best = key
		if not best.is_empty():
			GridService.assign_grid_pos(echoes[n], best[2], best[3])


## The contact rule: { enemy id: id of the Echo that holds it }. An Echo holds up to
## enemies_held_per_echo of the enemies next to it. The result is a maximum matching: enemies in id
## order, each tries its Echoes in id order (augmenting paths). A Temporary Ally holds like an Echo;
## a spirit does not. The carrier of the stolen object is never held.
static func held_enemies(ectx: EncounterContext) -> Dictionary:
	var limit: int = int(_params(ectx).get("enemies_held_per_echo", 0))
	if limit <= 0:
		return {}
	var carrier: String = str(ectx.combat_state.get("totem_carrier_id", "")) \
		if bool(ectx.combat_state.get("totem_stolen", false)) else ""
	var echoes: Array = []
	var enemies: Array = []
	for actor: Dictionary in ectx.actors:
		if not _is_active(actor) or bool(actor.get("is_structure", false)) or bool(actor.get("is_spirit", false)):
			continue
		if str(actor.get("faction", "")) == "echo":
			echoes.append(actor)
		elif str(actor.get("faction", "")) == "enemy" and str(actor["id"]) != carrier:
			enemies.append(actor)
	var by_id := func(a: Dictionary, b: Dictionary) -> bool: return str(a["id"]) < str(b["id"])
	echoes.sort_custom(by_id)
	enemies.sort_custom(by_id)
	var contacts: Dictionary = {}  # enemy id -> ids of the Echoes next to it
	for enemy: Dictionary in enemies:
		contacts[str(enemy["id"])] = echoes.filter(func(echo: Dictionary) -> bool:
			return GridService.is_adjacent(enemy["grid_pos"], echo["grid_pos"])).map(
			func(echo: Dictionary) -> String: return str(echo["id"]))
	var held_by: Dictionary = {}  # Echo id -> enemy ids
	for enemy_id: String in contacts:
		_assign(enemy_id, contacts, held_by, limit, {})
	var out: Dictionary = {}
	for enemy_id: String in contacts:
		for echo_id: String in held_by:
			if (held_by[echo_id] as Array).has(enemy_id):
				out[enemy_id] = echo_id
	return out


## The facts of one activation for BehaviorArbiter, {} when no rule applies to this actor:
## held_by_echo_id = the only target of a held enemy; anchor_attacks = the anchor must attack: a living
## enemy is next to it, or next to the object when it is the last living Echo or anchor_guards_object is on.
static func turn_facts(actor: Dictionary, ectx: EncounterContext) -> Dictionary:
	var id: String = str(actor.get("id", ""))
	if str(actor.get("faction", "")) == "enemy":
		var echo_id: String = str(held_enemies(ectx).get(id, ""))
		return {} if echo_id.is_empty() else { "held_by_echo_id": echo_id }
	if not is_anchor(id, ectx.combat_state):
		return {}
	var watched: Array = [actor["grid_pos"]]
	var alone: bool = true
	for other: Dictionary in ectx.actors:
		if bool(other.get("is_structure", false)):
			watched.append(other["grid_pos"])
		elif str(other.get("faction", "")) == "echo" and str(other["id"]) != id \
				and _is_active(other) and not bool(other.get("is_spirit", false)):
			alone = false
	if not alone and not bool(_params(ectx).get("anchor_guards_object", false)):
		watched.resize(1)
	var attacks: bool = ectx.actors.any(func(other: Dictionary) -> bool:
		return str(other.get("faction", "")) == "enemy" and _is_active(other) \
			and watched.any(func(cell: Dictionary) -> bool: return GridService.is_adjacent(cell, other["grid_pos"])))
	return { "anchor_attacks": true } if attacks else {}


static func is_anchor(actor_id: String, combat_state: Dictionary) -> bool:
	return not actor_id.is_empty() and actor_id == str(combat_state.get(ANCHOR_KEY, ""))


static func _assign(enemy_id: String, contacts: Dictionary, held_by: Dictionary, limit: int, seen: Dictionary) -> bool:
	for echo_id: String in contacts[enemy_id]:
		if seen.has(echo_id):
			continue
		seen[echo_id] = true
		var held: Array = held_by.get_or_add(echo_id, [])
		if held.size() < limit:
			held.append(enemy_id)
			return true
		for i in range(held.size()):
			if _assign(held[i], contacts, held_by, limit, seen):
				held[i] = enemy_id
				return true
	return false


## True in the modes that can have an anchor. Without the rite a shrine fight has no line keys.
static func is_line_mode(mode: String) -> bool:
	return mode == EncounterResolutionModes.PROTECT or mode == EncounterResolutionModes.PURIFY_SHRINE


## The live objective_params in a line mode, {} in every other mode.
static func _params(ectx: EncounterContext) -> Dictionary:
	if not is_line_mode(ectx.resolution_mode):
		return {}
	return ectx.combat_state.get("objective_params", {})


static func _is_party_echo(actor: Dictionary) -> bool:
	return str(actor.get("faction", "")) == "echo" and not bool(actor.get("is_spirit", false)) \
		and not bool(actor.get("is_ally", false))


static func _is_active(actor: Dictionary) -> bool:
	return not bool(actor.get("is_dead", false)) and not bool(actor.get("is_ko", false)) \
		and not (actor.get("grid_pos", {}) as Dictionary).is_empty()
