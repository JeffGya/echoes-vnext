# res://tests/StageHazardUITests.gd
# V2-STAGE-010 step U3: the stage board draws known hazards and floor variants. Suite: `hazard_ui`.
# Fixture: 8 x 3 board, plateau A cols 0-2, plateau B cols 5-7, bridge cells (3,1) and (4,1).
# Atlas cells (BoardHazardTiles): unstable (0,0), binding (1,0), burning (0,1), tightened binding (1,1).

class_name StageHazardUITests
extends RefCounted

const StageScene := preload("res://ui/screens/venture/StageExploreScreen.tscn")
const UNSTABLE := Vector2i(0, 0)
const BINDING := Vector2i(1, 0)
const BURNING := Vector2i(0, 1)
const TIGHT := Vector2i(1, 1)


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardUITests
	runner.register_test("hazard_ui/known_drawn", Callable(t, "_t_known_drawn"))
	runner.register_test("hazard_ui/hidden_not_drawn", Callable(t, "_t_hidden_not_drawn"))
	runner.register_test("hazard_ui/subset_of_explored", Callable(t, "_t_subset_of_explored"))
	runner.register_test("hazard_ui/bridge_layer_skip", Callable(t, "_t_bridge_skip"))
	runner.register_test("hazard_ui/binding_triggered_shows_tightened_tile", Callable(t, "_t_binding_triggered"))
	runner.register_test("hazard_ui/triggered_change_repaints", Callable(t, "_t_repaint"))
	runner.register_test("hazard_ui/floor_variant_from_helper_deterministic", Callable(t, "_t_floor_variant"))
	runner.register_test("hazard_ui/preview_paints_base_floor_only", Callable(t, "_t_preview_base"))


static func _fail(m: Array, error: String) -> Dictionary:
	m[0].free()
	return { "ok": false, "error": error }


static func _data(known: Array) -> Dictionary:
	var explored := {}
	for c in range(8):
		for r in range(3):
			if not (c == 7 and r == 2):
				explored["%d,%d" % [c, r]] = true
	return {
		"map_width": 8, "map_height": 3, "party_pos": { "col": 0, "row": 0 }, "step_budget": 5, "effective_steps": 5,
		"party_preview": [], "situations": [], "explored_cells": explored, "known_hazards": known,
		"terrain": { "bounds": { "w": 8, "h": 3 }, "islands": [],
			"plateaus": [{ "col": 0, "row": 0, "w": 3, "h": 3 }, { "col": 5, "row": 0, "w": 3, "h": 3 }],
			"bridges": [{ "col": 3, "row": 1, "w": 2, "h": 1, "kind": StageTerrain.BRIDGE_KIND_CONNECT }] },
	}


static func _mount_with(data: Dictionary, tile_set: TileSet = null, snap_type: String = "flow.stage_explore") -> Array:
	var m := StageStopUITests._mount(StageScene)
	if tile_set != null:
		_board(m).tile_set = tile_set
	(m[1] as StageExploreScreen).set_snapshot({ "type": snap_type, "data": data, "actions": {} })
	return m


static func _board(m: Array) -> TileMapLayer:
	return (m[1] as StageExploreScreen).get("_board") as TileMapLayer


static func _entry(type: String, c: int, r: int, triggered: bool = false) -> Dictionary:
	return { "type": type, "col": c, "row": r, "triggered": triggered }


# Mutation: skip the hazard branch in _paint_board_cell and every cell below reads as floor, not the hazard atlas.
static func _t_known_drawn() -> Dictionary:
	var m := _mount_with(_data([_entry("unstable", 1, 0), _entry("binding", 1, 1), _entry("burning", 6, 2)]))
	var b := _board(m)
	var want := { Vector2i(1, 0): UNSTABLE, Vector2i(1, 1): BINDING, Vector2i(6, 2): BURNING }
	for cell in want:
		if b.get_cell_source_id(cell) != 1 or b.get_cell_atlas_coords(cell) != want[cell]:
			return _fail(m, "cell %s: source %d coord %s, want source 1 coord %s" % [
				cell, b.get_cell_source_id(cell), b.get_cell_atlas_coords(cell), want[cell]])
	m[0].free()
	return { "ok": true }


# Hidden hazards are not in the snapshot, so cell (2,2) is an ordinary path cell: floor source 0.
# Mutation: paint a hazard tile from any source other than data.known_hazards and (2,2) leaves source 0.
static func _t_hidden_not_drawn() -> Dictionary:
	var data := _data([_entry("unstable", 1, 0)])
	data["hidden_hazards"] = [_entry("burning", 2, 2)]
	var m := _mount_with(data)
	var b := _board(m)
	var ok: bool = b.get_cell_source_id(Vector2i(2, 2)) == 0 and b.get_cell_source_id(Vector2i(1, 0)) == 1
	var hazard_cells := 0
	for c in range(8):
		for r in range(3):
			if b.get_cell_source_id(Vector2i(c, r)) == 1:
				hazard_cells += 1
	m[0].free()
	return { "ok": ok and hazard_cells == 1, "error": "exactly one hazard cell (1,0) expected, got %d" % hazard_cells }


# Every drawn hazard cell is an explored cell. The fixture leaves (7,2) unexplored; only listed hazards are drawn,
# so (7,2) stays floor and the drawn count equals the list (2).
# Mutation: draw hazards over the whole board (not the list) and the hazard count rises above 2.
static func _t_subset_of_explored() -> Dictionary:
	var data := _data([_entry("unstable", 1, 0), _entry("burning", 6, 2)])
	var m := _mount_with(data)
	var b := _board(m)
	var explored: Dictionary = data["explored_cells"]
	var drawn := 0
	for c in range(8):
		for r in range(3):
			if b.get_cell_source_id(Vector2i(c, r)) == 1:
				drawn += 1
				if not explored.has("%d,%d" % [c, r]):
					return _fail(m, "hazard drawn on an unexplored cell (%d,%d)" % [c, r])
	m[0].free()
	return { "ok": drawn == 2, "error": "want 2 hazard cells, got %d" % drawn }


# Bridge cells are (3,1) and (4,1). A hazard on (3,1) removes the bridge cell there; (4,1) keeps its bridge cell.
# Mutation: drop `not hazard_cells.has(key)` in the bridge branch and (3,1) keeps a bridge cell.
static func _t_bridge_skip() -> Dictionary:
	var m := _mount_with(_data([_entry("burning", 3, 1)]))
	var bridge := (m[1] as StageExploreScreen).get("_bridge_layer") as TileMapLayer
	var ok: bool = bridge.get_cell_source_id(Vector2i(3, 1)) == -1 and bridge.get_cell_source_id(Vector2i(4, 1)) != -1 \
		and _board(m).get_cell_source_id(Vector2i(3, 1)) == 1
	m[0].free()
	return { "ok": ok, "error": "(3,1) must hold a hazard tile and no bridge cell; (4,1) keeps its bridge cell" }


# Binding triggered true is the tightened cell (1,1); false is the relaxed cell (1,0). Unstable and burning keep
# their cells with triggered true. Mutation: ignore `triggered` and the first check reads (1,0).
static func _t_binding_triggered() -> Dictionary:
	var m := _mount_with(_data([_entry("binding", 1, 0, true), _entry("binding", 1, 1, false),
		_entry("unstable", 2, 0, true), _entry("burning", 2, 1, true)]))
	var b := _board(m)
	var want := { Vector2i(1, 0): TIGHT, Vector2i(1, 1): BINDING, Vector2i(2, 0): UNSTABLE, Vector2i(2, 1): BURNING }
	for cell in want:
		if b.get_cell_source_id(cell) != 1 or b.get_cell_atlas_coords(cell) != want[cell]:
			return _fail(m, "cell %s coord %s, want %s" % [cell, b.get_cell_atlas_coords(cell), want[cell]])
	m[0].free()
	return { "ok": true }


# Same map, only `triggered` changes: the paint key must change and the cell must repaint.
# Mutation: leave the hazard set out of paint_key and the second snapshot keeps (1,0).
static func _t_repaint() -> Dictionary:
	var m := _mount_with(_data([_entry("binding", 1, 0, false)]))
	var screen := m[1] as StageExploreScreen
	if _board(m).get_cell_atlas_coords(Vector2i(1, 0)) != BINDING:
		return _fail(m, "relaxed binding cell expected first")
	screen.set_snapshot({ "type": "flow.stage_explore", "data": _data([_entry("binding", 1, 0, true)]), "actions": {} })
	var ok: bool = _board(m).get_cell_atlas_coords(Vector2i(1, 0)) == TIGHT
	m[0].free()
	return { "ok": ok, "error": "a change of triggered must repaint the cell as tightened" }


# A tile set copy with probabilities 0 / 0 / 0 / 1 and flags off gives variant 3, atlas cell (1,1) (_FLOOR_COORDS[3]),
# to every cell. The shared tile set: each cell equals the helper result on that tile set, and more than one coord appears.
# Mutation: paint a fixed coord and the copy check reads (0,0); read another TileSet than _board.tile_set and it fails.
static func _t_floor_variant() -> Dictionary:
	var last := BoardTileSetTests.tweaked_set([0, 0, 0, 1], [false, false, false, false])
	var m := _mount_with(_data([]), last)
	var b := _board(m)
	for c in [0, 1, 6, 7]:
		if b.get_cell_atlas_coords(Vector2i(c, 0)) != Vector2i(1, 1) or b.get_cell_source_id(Vector2i(c, 0)) != 0:
			return _fail(m, "probabilities 0,0,0,1 must give floor coord (1,1) at col %d" % c)
	m[0].free()
	m = _mount_with(_data([]))
	b = _board(m)
	var seen := {}
	for c in range(8):
		for r in range(3):
			var cell := Vector2i(c, r)
			if not StageTerrain.walkable_set(_data([])["terrain"]).has("%d,%d" % [c, r]):
				continue
			var want := BoardHazardTiles.floor_coord_at(b.tile_set, c, r)
			if b.get_cell_atlas_coords(cell) != want:
				return _fail(m, "cell %s coord %s, helper says %s" % [cell, b.get_cell_atlas_coords(cell), want])
			seen[want] = true
	m[0].free()
	return { "ok": seen.size() > 1, "error": "the shared tile set must give more than one floor coord over 18 cells" }


# Preview mode keeps the plain base floor: every cell is (0,0), even where explore mode picks a variation.
# Mutation: pass base_only as false in _fill_board and some preview cells read a variation.
static func _t_preview_base() -> Dictionary:
	var m := _mount_with(_data([]), null, "flow.stage")
	var b := _board(m)
	var n := 0
	for c in range(8):
		for r in range(3):
			if b.get_cell_source_id(Vector2i(c, r)) == -1:
				continue
			n += 1
			if b.get_cell_atlas_coords(Vector2i(c, r)) != Vector2i(0, 0):
				return _fail(m, "preview cell (%d,%d) is %s, want (0,0)" % [c, r, b.get_cell_atlas_coords(Vector2i(c, r))])
	m[0].free()
	return { "ok": n > 10, "error": "preview painted only %d cells, the check proves nothing" % n }
