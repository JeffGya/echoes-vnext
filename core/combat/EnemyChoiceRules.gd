## EnemyChoiceRules
## What an enemy does about the object of a shrine rite or PROTECT: "stay" = an Echo that stops it is
## fought; "walk_past" = it goes on to the object. Each enemy chooses when it first stands next to an
## Echo or within notice_distance of the object, and again when that Echo has fallen.
## objective_params.enemy_choice = { weights: { choice: weight }, notice_distance, detour_max }; absent
## = every enemy stays. The draw has its own stream "combat.enemy_choice.<encounter>.<enemy>.<n>".

class_name EnemyChoiceRules
extends RefCounted

const STAY := "stay"
const WALK_PAST := "walk_past"


## Called at the start of each activation. Writes only _object_choice, _choice_echo and _choice_count
## of enemies.
static func refresh(ectx: EncounterContext, campaign_seed: CampaignSeed) -> void:
	var cfg: Dictionary = _cfg(ectx)
	var object: Dictionary = _object(ectx)
	if cfg.is_empty() or object.is_empty() or campaign_seed == null:
		return
	for enemy: Dictionary in ectx.actors:
		if str(enemy.get("faction", "")) != "enemy" or bool(enemy.get("is_dead", false)):
			continue
		var chosen_against: String = str(enemy.get("_choice_echo", ""))
		if enemy.has("_object_choice") and (chosen_against.is_empty() \
				or not bool(EncounterContext.find_actor_by_id(ectx.actors, chosen_against).get("is_dead", false))):
			continue
		var echo: String = _adjacent_echo(ectx, enemy)
		if echo.is_empty() and GridService.chebyshev_distance(enemy["grid_pos"], object["grid_pos"]) \
				> int(cfg["notice_distance"]):
			continue
		var count: int = int(enemy.get("_choice_count", 0))
		var rng: RandomNumberGenerator = campaign_seed.get_rng(
			"combat.enemy_choice.%s.%s.%d" % [ectx.encounter_id, str(enemy["id"]), count])
		enemy["_object_choice"] = pick(cfg["weights"], rng)
		enemy["_choice_echo"] = echo
		enemy["_choice_count"] = count + 1


## One weighted draw over the table, in the order of its sorted keys.
static func pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var keys: Array = weights.keys()
	keys.sort()
	var total: int = 0
	for key: String in keys:
		total += int(weights[key])
	var roll: int = rng.randi_range(0, maxi(0, total - 1))
	for key: String in keys:
		roll -= int(weights[key])
		if roll < 0:
			return key
	return STAY


## True when this enemy goes on to the object past the Echoes. False when it stays, and when the Echoes
## block it: no way to the object, or a way around them that is more than detour_max steps longer.
static func walks_past(actor: Dictionary, ectx: EncounterContext) -> bool:
	if str(actor.get("_object_choice", "")) != WALK_PAST:
		return false
	var cfg: Dictionary = _cfg(ectx)
	var object: Dictionary = _object(ectx)
	if cfg.is_empty() or object.is_empty():
		return false
	var walkable: Dictionary = StageTerrain.walkable_set(ectx.terrain)
	if walkable.is_empty() or GridService.is_adjacent(actor["grid_pos"], object["grid_pos"]):
		return true
	var bounds: Dictionary = ectx.terrain.get("bounds", {})
	var closed: Dictionary = {}
	var echoes: Dictionary = {}
	for other: Dictionary in ectx.actors:
		if bool(other.get("is_dead", false)) or str(other["id"]) == str(actor["id"]):
			continue
		if bool(other.get("is_structure", false)):
			closed[_key(other["grid_pos"])] = true
		elif str(other.get("faction", "")) == "echo":
			echoes[_key(other["grid_pos"])] = true
	var straight: int = _steps(actor["grid_pos"], object["grid_pos"], walkable, bounds, closed)
	var around: int = _steps(actor["grid_pos"], object["grid_pos"], walkable, bounds, closed.merged(echoes))
	return around >= 0 and around - straight <= int(cfg["detour_max"])


## Walking steps from `from` to a cell next to `to`, -1 with no way.
static func _steps(from: Dictionary, to: Dictionary, walkable: Dictionary, bounds: Dictionary,
		closed: Dictionary) -> int:
	var seen: Dictionary = { _key(from): true }
	var layer: Array = [from]
	var steps: int = 0
	while not layer.is_empty():
		var next_layer: Array = []
		for cell: Dictionary in layer:
			if GridService.is_adjacent(cell, to):
				return steps
			for next: Dictionary in StageTerrain.legal_neighbors(cell, walkable, bounds):
				var key: String = _key(next)
				if not seen.has(key) and not closed.has(key):
					seen[key] = true
					next_layer.append(next)
		layer = next_layer
		steps += 1
	return -1


static func _adjacent_echo(ectx: EncounterContext, enemy: Dictionary) -> String:
	var ids: Array = []
	for actor: Dictionary in ectx.actors:
		if str(actor.get("faction", "")) == "echo" and not bool(actor.get("is_dead", false)) \
				and GridService.is_adjacent(actor["grid_pos"], enemy["grid_pos"]):
			ids.append(str(actor["id"]))
	ids.sort()
	return "" if ids.is_empty() else str(ids[0])


static func _object(ectx: EncounterContext) -> Dictionary:
	for actor: Dictionary in ectx.actors:
		if bool(actor.get("is_structure", false)) and not bool(actor.get("is_dead", false)):
			return actor
	return {}


static func _cfg(ectx: EncounterContext) -> Dictionary:
	return ectx.combat_state.get("objective_params", {}).get("enemy_choice", {})


static func _key(cell: Dictionary) -> String:
	return "%d,%d" % [int(cell["col"]), int(cell["row"])]
