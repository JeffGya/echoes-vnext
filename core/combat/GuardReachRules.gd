## GuardReachRules
## Pure static: the cells that an enemy can walk next to and strike in its next turn. An Echo guards
## only on one of them. The walk is the real one: walkable ground, other actors in the way, and the
## movement capacity of the enemy.

class_name GuardReachRules
extends RefCounted


## { "col,row": true }. `mover` is the Echo that asks: its own cell does not block an enemy, because
## it may leave it. `capacity_cfg` is data.combat.movement.capacity.
static func threat_cells(mover: Dictionary, actors: Array, terrain: Dictionary, capacity_cfg: Dictionary) -> Dictionary:
	var walkable: Dictionary = StageTerrain.walkable_set(terrain)
	var bounds: Dictionary = terrain.get("bounds", {})
	var out: Dictionary = {}
	for enemy: Dictionary in actors:
		if str(enemy.get("faction", "")) != "enemy" or bool(enemy.get("is_dead", false)):
			continue
		var closed: Dictionary = {}
		for other: Dictionary in actors:
			if not bool(other.get("is_dead", false)) and str(other.get("id", "")) != str(enemy.get("id", "")) \
					and str(other.get("id", "")) != str(mover.get("id", "")):
				closed[_key(other["grid_pos"])] = true
		var steps: int = int(MovementProfileService.derive_profile(enemy, capacity_cfg, {}).get("capacity", 0))
		var layer: Array = [enemy["grid_pos"]]
		var seen: Dictionary = { _key(enemy["grid_pos"]): true }
		for step in range(steps + 1):
			var next_layer: Array = []
			for cell: Dictionary in layer:
				for dc in range(-1, 2):
					for dr in range(-1, 2):
						if dc != 0 or dr != 0:
							out["%d,%d" % [int(cell["col"]) + dc, int(cell["row"]) + dr]] = true
				if step == steps:
					continue
				for next: Dictionary in StageTerrain.legal_neighbors(cell, walkable, bounds):
					var key: String = _key(next)
					if not seen.has(key) and not closed.has(key):
						seen[key] = true
						next_layer.append(next)
			layer = next_layer
	return out


static func _key(cell: Dictionary) -> String:
	return "%d,%d" % [int(cell["col"]), int(cell["row"])]
