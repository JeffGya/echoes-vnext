## StartAreaRules
## Pure static owner of the start edges of a fight, of the cell of the object and of the areas that
## later enemies come from. `cfg` is balance.json data.combat.start_areas.
## The party edge is the low-column side, the enemy edge the high-column side.
## No RNG, no config reads, no save reads: the same terrain gives the same cells.

class_name StartAreaRules
extends RefCounted

const WEST := "west"
const EAST := "east"
const NORTH := "north"
const SOUTH := "south"


## Both sides along opposite edges. Writes grid_pos of every actor and returns
## { ok, party: [cells], enemy: [{ side, cells, post }] }. ok false = this board has no room.
## rules: depth_party, depth_enemy, gap (front lines apart).
static func plan_edges(echoes: Array, enemies: Array, region: Dictionary, cfg: Dictionary,
		place_cfg: Dictionary, rules: Dictionary) -> Dictionary:
	var cells: Array = _cells_of(region)
	if cells.is_empty():
		return { "ok": false }
	var low: int = _min_of(cells, "col")
	var high: int = _max_of(cells, "col")
	# Every party column stays below this limit, every enemy column above limit + gap - 1.
	var limit: int = floori((low + high - int(rules["gap"])) / 2.0)
	var party: Array = edge_cells(region, WEST, int(rules["depth_party"]), int(cfg["edge_wobble"])) \
		.filter(func(c: Dictionary) -> bool: return int(c["col"]) <= limit)
	var enemy: Array = edge_cells(region, EAST, int(rules["depth_enemy"]), int(cfg["edge_wobble"])) \
		.filter(func(c: Dictionary) -> bool: return int(c["col"]) >= low + high - limit)
	if party.size() < echoes.size() or enemy.size() < enemies.size():
		return { "ok": false }
	_line_up(echoes, party, place_cfg, int(rules["depth_party"]), 1)
	_line_up(enemies, enemy, place_cfg, int(rules["depth_enemy"]), -1)
	return { "ok": true, "party": party,
		"enemy": [{ "side": EAST, "cells": enemy, "post": post_cell(enemy, EAST) }] }


## ENDURE: the party in the middle of the board, no enemy on it yet. Returns the enemy areas, up to
## `max_areas` edge stretches that are far enough from the party and from each other. Small boards
## cannot keep arrival_min_distance: the party first stands closer together, then the distance goes
## down step by step to endure_distance_min. `distance` is the one used.
static func plan_middle(echoes: Array, region: Dictionary, cfg: Dictionary, max_areas: int,
		depth: int) -> Dictionary:
	var cells: Array = _cells_of(region)
	if cells.size() < echoes.size():
		return { "ok": false }
	var centre := { "col": (_min_of(cells, "col") + _max_of(cells, "col")) / 2,
		"row": (_min_of(cells, "row") + _max_of(cells, "row")) / 2 }
	cells.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _key(a, centre) < _key(b, centre))
	var far: int = int(cfg["arrival_min_distance"])
	# [cells between two Echoes, distance of the areas]
	var steps: Array = [[2, far]]
	for distance in range(far, int(cfg["endure_distance_min"]) - 1, -1):
		steps.append([1, distance])
	for step: Array in steps:
		# Every second cell first, so that the party does not stand in one block.
		var taken: Array = []
		for gap in range(int(step[0]), 0, -1):
			for cell: Dictionary in cells:
				if taken.size() < echoes.size() and _away(cell, taken) >= gap:
					taken.append(cell)
		var areas: Array = []
		for side: String in [EAST, NORTH, SOUTH, WEST]:
			if areas.size() >= max_areas:
				break
			var stretch: Array = _stretch(region, side, depth, cfg, taken, areas, int(step[1]))
			if stretch.size() >= int(cfg["min_area_cells"]):
				areas.append({ "side": side, "cells": stretch, "post": post_cell(stretch, side) })
		if areas.is_empty():
			continue
		for i in range(echoes.size()):
			GridService.assign_grid_pos(echoes[i], taken[i]["col"], taken[i]["row"])
		return { "ok": true, "party": [], "enemy": areas, "distance": int(step[1]) }
	return { "ok": false }


## The cell of the shrine, relic or Charge: `object_share` of the way from the party front to the
## enemy front, at most `object_max_from_party` from the party front, at least `arrival_min_distance`
## from every enemy and 2 from every Echo. {} when the board has no such cell.
static func object_cell(echoes: Array, enemies: Array, walkable: Dictionary, region: Dictionary,
		bounds: Dictionary, cfg: Dictionary) -> Dictionary:
	if echoes.is_empty() or enemies.is_empty():
		return {}
	var party_front: int = _max_of(echoes.map(_pos), "col")
	var enemy_front: int = _min_of(enemies.map(_pos), "col")
	var reach: int = int(cfg["object_max_from_party"])
	var target: int = party_front + mini(reach, roundi(float(cfg["object_share"]) * (enemy_front - party_front)))
	var occupied: Dictionary = GridService.occupied_cells([echoes, enemies])
	var candidates: Array = GridService.collect_unoccupied_cells(walkable, occupied, region).filter(
		func(c: Dictionary) -> bool:
			return int(c["col"]) - party_front <= reach and _away(c, echoes.map(_pos)) >= 2 \
				and _away(c, enemies.map(_pos)) >= int(cfg["arrival_min_distance"]))
	if candidates.is_empty():
		return {}
	return GridService.place_on_terrain(candidates, float(target), (int(bounds.get("h", 12)) - 1) * 0.5,
		GridService.PLACE_METRIC_AXIS, { "walkable": walkable, "occupied": occupied })


## GUIDE_SPIRIT: the spirit starts with the party, on the free cell nearest to the middle of the party
## and not in front of it. {} when the board has none.
static func spirit_cell(echoes: Array, enemies: Array, walkable: Dictionary, region: Dictionary) -> Dictionary:
	if echoes.is_empty():
		return {}
	var spots: Array = echoes.map(_pos)
	var front: int = _max_of(spots, "col")
	var middle := { "col": (_min_of(spots, "col") + front) / 2,
		"row": (_min_of(spots, "row") + _max_of(spots, "row")) / 2 }
	var best: Array = []
	for cell: Dictionary in GridService.collect_unoccupied_cells(
			walkable, GridService.occupied_cells([echoes, enemies]), region):
		if int(cell["col"]) > front:
			continue
		var key: Array = _key(cell, middle)
		if best.is_empty() or key < best[0]:
			best = [key, cell]
	return {} if best.is_empty() else (best[1] as Dictionary).duplicate()


## The enemy areas of an object fight: every cell at least `arrival_min_distance` from the object,
## and up to `count` areas. The second one is a north or south edge, apart from the first.
static func object_areas(enemy_areas: Array, region: Dictionary, object: Dictionary, party: Array,
		cfg: Dictionary, count: int, depth: int) -> Array:
	var far: int = int(cfg["arrival_min_distance"])
	var first: Dictionary = (enemy_areas[0] as Dictionary).duplicate(true)
	first["cells"] = (first["cells"] as Array).filter(func(c: Dictionary) -> bool: return _gap(c, object) >= far)
	first["post"] = post_cell(first["cells"], str(first["side"]))
	var areas: Array = [first]
	if count < 2:
		return areas
	var best: Dictionary = {}
	for side: String in [NORTH, SOUTH]:
		var stretch: Array = _stretch(region, side, depth, cfg, party + [object], areas,
			int(cfg["arrival_min_distance"]))
		if stretch.size() >= int(cfg["min_area_cells"]) and stretch.size() > (best.get("cells", []) as Array).size():
			best = { "side": side, "cells": stretch }
	if not best.is_empty():
		best["post"] = post_cell(best["cells"], str(best["side"]))
		areas.append(best)
	return areas


## One area for each side, from the cells the actors already stand on (PURSUE and GUIDE_SPIRIT keep
## their own placement).
static func around(actors: Array, region: Dictionary) -> Array:
	var spots: Array = actors.map(_pos)
	if spots.is_empty():
		return []
	var low: int = _min_of(spots, "col")
	var high: int = _max_of(spots, "col")
	return _cells_of(region).filter(func(c: Dictionary) -> bool:
		return int(c["col"]) >= low and int(c["col"]) <= high and _away(c, spots) <= 1)


## The cells of `count` arrivals. Enemies go to the areas in turn, from area `first`. A cell is at
## least `arrival_min_distance` from every cell of `keep_away`; with no such cell the farthest one is
## taken. Returns [{ col, row, area }], fewer than `count` only when the areas are full.
static func arrival_cells(areas: Array, keep_away: Array, occupied: Dictionary, count: int, first: int,
		cfg: Dictionary) -> Array:
	var far: int = int(cfg["arrival_min_distance"])
	var out: Array = []
	if areas.is_empty():
		return out
	for i in range(count):
		var at: int = (first + i) % areas.size()
		var best: Array = []
		for cell: Dictionary in areas[at]["cells"]:
			if occupied.has("%d,%d" % [cell["col"], cell["row"]]) or _away(cell, out) < 1:
				continue
			# Far enough first, then apart from the other arrivals, then far from the Echoes.
			var key: Array = [mini(_away(cell, keep_away), far), mini(_away(cell, out), 3),
				mini(_away(cell, keep_away), 99), -int(cell["col"]), -int(cell["row"])]
			if best.is_empty() or key > best[0]:
				best = [key, cell]
		if not best.is_empty():
			out.append({ "col": best[1]["col"], "row": best[1]["row"], "area": at })
	return out


## `cell` when it is free, else the nearest free cell of the region (tie: column, row). {} when full.
static func nearest_free(cell: Dictionary, region: Dictionary, occupied: Dictionary) -> Dictionary:
	var best: Array = []
	for other: Dictionary in _cells_of(region):
		if occupied.has("%d,%d" % [other["col"], other["row"]]):
			continue
		var key: Array = _key(other, cell)
		if best.is_empty() or key < best[0]:
			best = [key, other]
	return {} if best.is_empty() else (best[1] as Dictionary).duplicate()


## The cells of one edge of the region, `depth` deep. `wobble` is how far a notch may reach inward.
static func edge_cells(region: Dictionary, side: String, depth: int, wobble: int) -> Array:
	var cells: Array = _cells_of(region)
	if cells.is_empty():
		return []
	var along: String = "row" if side == WEST or side == EAST else "col"
	var inward: String = "col" if along == "row" else "row"
	var sign: int = 1 if side == WEST or side == NORTH else -1
	var line: Dictionary = {}
	var outer: int = 1 << 30
	for c: Dictionary in cells:
		var value: int = sign * int(c[inward])
		line[c[along]] = mini(int(line.get(c[along], 1 << 30)), value)
		outer = mini(outer, value)
	return cells.filter(func(c: Dictionary) -> bool:
		var value: int = sign * int(c[inward])
		return value - int(line[c[along]]) < depth and value - outer < depth + wobble)


## The cell of the post of an area: on the outer line, in the middle of it. {} for an empty area.
static func post_cell(cells: Array, side: String) -> Dictionary:
	if cells.is_empty():
		return {}
	var inward: String = "col" if side == WEST or side == EAST else "row"
	var along: String = "row" if inward == "col" else "col"
	var outer: int = _min_of(cells, inward) if side == WEST or side == NORTH else _max_of(cells, inward)
	var line: Array = cells.filter(func(c: Dictionary) -> bool: return int(c[inward]) == outer)
	line.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a[along]) < int(b[along]))
	return (line[line.size() / 2] as Dictionary).duplicate()


## An edge stretch at least `arrival_min_distance` from `keep_away` and `area_apart` from `areas`.
static func _stretch(region: Dictionary, side: String, depth: int, cfg: Dictionary, keep_away: Array,
		areas: Array, distance: int) -> Array:
	return edge_cells(region, side, depth, int(cfg["edge_wobble"])).filter(func(c: Dictionary) -> bool:
		return _away(c, keep_away) >= distance \
			and areas.all(func(a: Dictionary) -> bool: return _away(c, a["cells"]) >= int(cfg["area_apart"])))


## Spreads the actors over the whole edge. The highest placement score stands in front; the others
## stand up to depth - 1 columns behind. `forward` is +1 for the party, -1 for the enemies.
static func _line_up(actors: Array, area: Array, place_cfg: Dictionary, depth: int, forward: int) -> void:
	var ordered: Array = actors.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = GridService._placement_score(a, place_cfg)
		var sb: int = GridService._placement_score(b, place_cfg)
		return sa > sb if sa != sb else str(a.get("id", "")) < str(b.get("id", "")))
	var rows: Array = []
	var front: Dictionary = {}
	for c: Dictionary in area:
		var row: int = int(c["row"])
		if not front.has(row):
			rows.append(row)
			front[row] = int(c["col"])
		front[row] = maxi(int(front[row]) * forward, int(c["col"]) * forward) * forward
	rows.sort()
	var free: Array = area.duplicate()
	var count: int = ordered.size()
	for i in range(count):
		# Even steps across the edge; the front actors go to both ends of it.
		var slot: int = i / 2 if i % 2 == 0 else count - 1 - i / 2
		var row: int = rows[mini(rows.size() - 1, int((slot + 0.5) * rows.size() / count))]
		var want := { "col": int(front[row]) - forward * (i * depth / count), "row": row }
		var best: int = 0
		for n in range(1, free.size()):
			if _key(free[n], want) < _key(free[best], want):
				best = n
		GridService.assign_grid_pos(ordered[i], free[best]["col"], free[best]["row"])
		free.remove_at(best)


## Order of cells around `target`: distance, row distance, column, row.
static func _key(cell: Dictionary, target: Dictionary) -> Array:
	return [_gap(cell, target), absi(int(cell["row"]) - int(target["row"])),
		int(cell["col"]), int(cell["row"])]


static func _cells_of(region: Dictionary) -> Array:
	var keys: Array = region.keys()
	var out: Array = []
	for k: String in keys:
		var parts: PackedStringArray = k.split(",")
		out.append({ "col": int(parts[0]), "row": int(parts[1]) })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [a["col"], a["row"]] < [b["col"], b["row"]])
	return out


static func _pos(actor: Dictionary) -> Dictionary:
	return actor["grid_pos"]


static func _gap(a: Dictionary, b: Dictionary) -> int:
	return GridService.chebyshev_distance(a, b)


## Distance to the nearest of `cells`; a large number with none.
static func _away(cell: Dictionary, cells: Array) -> int:
	var best: int = 1 << 20
	for other: Dictionary in cells:
		best = mini(best, _gap(cell, other))
	return best


static func _min_of(cells: Array, key: String) -> int:
	var best: int = 1 << 30
	for c: Dictionary in cells:
		best = mini(best, int(c[key]))
	return best


static func _max_of(cells: Array, key: String) -> int:
	var best: int = -(1 << 30)
	for c: Dictionary in cells:
		best = maxi(best, int(c[key]))
	return best
