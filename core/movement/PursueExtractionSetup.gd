extends RefCounted

## Places the encounter's extraction pad once, after the quarry has spawned.
## Terrain repairs only add ground. They do not move actors or redraw terrain.
const CARDINAL_STEPS: Array[Vector2i] = [
	Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN, Vector2i.RIGHT,
]


## Returns {exit, terrain}, or {} when the board or quarry position is unavailable.
static func build(quarry_pos: Dictionary, terrain: Dictionary, bounds: Dictionary) -> Dictionary:
	var size := Vector2i(int(bounds.get("w", 0)), int(bounds.get("h", 0)))
	if not quarry_pos.has("col") or not quarry_pos.has("row"):
		return {}
	var quarry := Vector2i(int(quarry_pos["col"]), int(quarry_pos["row"]))
	if not _inside(quarry, size):
		return {}
	var walkable := StageTerrain.walkable_set(terrain)
	if not _has_ground(quarry, walkable):
		return {}

	var edge := _farthest_edge(quarry, size)
	var horizontal := edge == "top" or edge == "bottom"
	var depth_limit := size.y if horizontal else size.x
	var lane_limit := size.x if horizontal else size.y
	if depth_limit < 3 or lane_limit < 2:
		return {}

	var parents := _connection_parents(quarry, size, walkable)
	var best: Dictionary = {}
	for buffer in range(1, mini(2, depth_limit - 2) + 1):
		for lane in range(lane_limit - 1):
			var candidate := _candidate(edge, lane, buffer, size, quarry, walkable, parents)
			if candidate.is_empty():
				continue
			var pad_ground: Array[Vector2i] = candidate["ground"]
			var bridge: Array[Vector2i] = candidate["bridge"]
			var score: Array[int] = [
				pad_ground.size() + bridge.size(),
				pad_ground.size(),
				candidate["new_pad_tiles"],
				buffer,
				lane,
			]
			if best.is_empty() or _score_is_lower(score, best["score"]):
				candidate["score"] = score
				best = candidate
	if best.is_empty():
		return {}

	var pad: Array[Vector2i] = best["pad"]
	pad.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x < b.x if a.x != b.x else a.y < b.y)
	var cells: Array = []
	for cell in pad:
		cells.append({"col": cell.x, "row": cell.y})
	return {
		"exit": {"edge": edge, "cells": cells},
		"terrain": _repair_terrain(terrain, best["ground"], best["bridge"]),
	}


static func _farthest_edge(quarry: Vector2i, size: Vector2i) -> String:
	var distances := {
		"top": quarry.y,
		"bottom": size.y - 1 - quarry.y,
		"left": quarry.x,
		"right": size.x - 1 - quarry.x,
	}
	# First edge wins ties. Prefer the long direction, and top before left on a square.
	var order := ["top", "bottom", "left", "right"]
	if size.x > size.y:
		order = ["left", "right", "top", "bottom"]
	var edge: String = order[0]
	for candidate: String in order:
		if int(distances[candidate]) > int(distances[edge]):
			edge = candidate
	return edge


static func _candidate(
	edge: String, lane: int, buffer: int, size: Vector2i, quarry: Vector2i,
	walkable: Dictionary, parents: Dictionary
) -> Dictionary:
	var pad: Array[Vector2i] = []
	var footprint: Array[Vector2i] = []
	var ground: Array[Vector2i] = []
	var new_pad_tiles := 0
	# Try the board-facing row of the pad first when connections cost the same.
	for depth in range(buffer + 1, -1, -1):
		for offset in range(2):
			var cell := _edge_cell(edge, lane + offset, depth, size)
			footprint.append(cell)
			if depth >= buffer:
				pad.append(cell)
			if not _has_ground(cell, walkable):
				ground.append(cell)
				if depth >= buffer:
					new_pad_tiles += 1
	if pad.has(quarry):
		return {}

	var bridge: Array[Vector2i] = []
	if not walkable.is_empty():
		var connected := false
		for cell in footprint:
			var connection := _bridge_cells(cell, footprint, walkable, parents)
			if not connected or connection.size() < bridge.size():
				bridge = connection
				connected = true
			if bridge.is_empty():
				break
	return {"pad": pad, "ground": ground, "bridge": bridge, "new_pad_tiles": new_pad_tiles}


## Flood the board in waves of new tiles. Existing ground costs zero. Shared-side
## steps guarantee a legal combat route even through a narrow bridge.
static func _connection_parents(quarry: Vector2i, size: Vector2i, walkable: Dictionary) -> Dictionary:
	var parents: Dictionary = {}
	if walkable.is_empty():
		return parents
	var costs := {quarry: 0}
	var frontier: Array[Vector2i] = [quarry]
	var cost := 0
	while not frontier.is_empty():
		var next_frontier: Array[Vector2i] = []
		var head := 0
		while head < frontier.size():
			var cell := frontier[head]
			head += 1
			if int(costs[cell]) != cost:
				continue
			for step in CARDINAL_STEPS:
				var next := cell + step
				if not _inside(next, size):
					continue
				var ground := _has_ground(next, walkable)
				var next_cost := cost if ground else cost + 1
				if int(costs.get(next, next_cost + 1)) <= next_cost:
					continue
				costs[next] = next_cost
				parents[next] = cell
				if ground:
					frontier.append(next)
				else:
					next_frontier.append(next)
		frontier = next_frontier
		cost += 1
	return parents


static func _bridge_cells(
	target: Vector2i, footprint: Array[Vector2i], walkable: Dictionary, parents: Dictionary
) -> Array[Vector2i]:
	var bridge: Array[Vector2i] = []
	var cell := target
	while parents.has(cell):
		if not footprint.has(cell) and not _has_ground(cell, walkable):
			bridge.append(cell)
		cell = parents[cell]
	return bridge


static func _repair_terrain(
	terrain: Dictionary, ground: Array[Vector2i], bridge: Array[Vector2i]
) -> Dictionary:
	if ground.is_empty() and bridge.is_empty():
		return terrain
	var repaired := terrain.duplicate(true)
	var plateaus: Array = repaired.get("plateaus", [])
	for cell in ground:
		plateaus.append(_rect(cell, cell))
	repaired["plateaus"] = plateaus
	var bridges: Array = repaired.get("bridges", [])
	var index := 0
	while index < bridge.size():
		var start := bridge[index]
		var end := start
		if index + 1 < bridge.size():
			var step := bridge[index + 1] - start
			if absi(step.x) + absi(step.y) == 1:
				while index + 1 < bridge.size() and bridge[index + 1] - end == step:
					index += 1
					end = bridge[index]
		var span := _rect(start, end)
		span["kind"] = StageTerrain.BRIDGE_KIND_CONNECT
		bridges.append(span)
		index += 1
	repaired["bridges"] = bridges
	return repaired


static func _rect(start: Vector2i, end: Vector2i) -> Dictionary:
	return {
		"col": mini(start.x, end.x), "row": mini(start.y, end.y),
		"w": absi(start.x - end.x) + 1, "h": absi(start.y - end.y) + 1,
	}


static func _edge_cell(edge: String, lane: int, depth: int, size: Vector2i) -> Vector2i:
	match edge:
		"left": return Vector2i(depth, lane)
		"right": return Vector2i(size.x - 1 - depth, lane)
		"bottom": return Vector2i(lane, size.y - 1 - depth)
		_: return Vector2i(lane, depth)


static func _inside(cell: Vector2i, size: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < size.x and cell.y >= 0 and cell.y < size.y


static func _has_ground(cell: Vector2i, walkable: Dictionary) -> bool:
	return walkable.is_empty() or walkable.has("%d,%d" % [cell.x, cell.y])


static func _score_is_lower(score: Array[int], best: Array[int]) -> bool:
	for index in range(score.size()):
		if score[index] != best[index]:
			return score[index] < best[index]
	return false
