## CombatPartingStrike
## Pure static: which Echoes strike an enemy that walks past them (EnemyChoiceRules). An Echo that can
## act and was next to the enemy strikes once when the enemy leaves its reach; one such hit per Echo
## and round. It does not use up the turn of the Echo.

class_name CombatPartingStrike
extends RefCounted

const STRUCK_KEY := "parting_struck"


## The hits of one walk, in the order of the walk, ties by Echo id: [{ echo, cells_walked }].
## `movement_result` = { origin, actual_traversed_cells }. Writes combat_state[STRUCK_KEY].
static func hits(enemy: Dictionary, movement_result: Dictionary, actors: Array, combat_state: Dictionary,
		round_no: int) -> Array:
	var path: Array = movement_result.get("actual_traversed_cells", [])
	if path.is_empty():
		return []
	var cells: Array = [movement_result.get("origin", {})] + path
	var echoes: Array = actors.filter(func(a: Dictionary) -> bool:
		return str(a.get("faction", "")) == "echo" and not bool(a.get("is_dead", false)) \
			and not bool(a.get("is_ko", false)) and not a.has("_refusal_cycle") \
			and not bool(a.get("is_spirit", false)))
	echoes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["id"]) < str(b["id"]))
	var struck: Dictionary = combat_state.get(STRUCK_KEY, {})
	var out: Array = []
	for step in range(path.size()):
		for echo: Dictionary in echoes:
			var id: String = str(echo["id"])
			if int(struck.get(id, -1)) == round_no:
				continue
			if GridService.is_adjacent(cells[step], echo["grid_pos"]) \
					and not GridService.is_adjacent(cells[step + 1], echo["grid_pos"]):
				struck[id] = round_no
				out.append({ "echo": echo, "cells_walked": step })
	combat_state[STRUCK_KEY] = struck
	return out


## The enemy fell after `cells_walked` steps: it stays on the last cell next to its striker.
static func stop_at(enemy: Dictionary, intent: Dictionary, cells_walked: int) -> void:
	var movement_result: Dictionary = intent.get("movement_result", {})
	var path: Array = (movement_result.get("actual_traversed_cells", []) as Array).slice(0, cells_walked)
	movement_result["actual_traversed_cells"] = path
	var cell: Dictionary = movement_result.get("origin", {}) if path.is_empty() else path.back()
	GridService.assign_grid_pos(enemy, int(cell["col"]), int(cell["row"]))
