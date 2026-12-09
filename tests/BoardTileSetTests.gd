# res://tests/BoardTileSetTests.gd
# V2-STAGE-010 step U2: the shared board TileSet used by the stage and combat scenes.
# Suite: `board_tileset`. Filter: `tests =board_tileset`. Expected values are hand-computed from the art sizes (D-38)
# and the 128 x 64 grid tile: origin.y = 64 / 2 - 100 / 2 = 32 - 50 = -18.

class_name BoardTileSetTests
extends RefCounted

const SET_PATH := "res://ui/shared/BoardTileSet.tres"
const SANCTUM_SET := "res://assets/sanctum/tiles/tilesets/sanctum_set.tres"
const CLAY := "res://assets/sanctum/tiles/floor/sanctum_tile_floor_clay_base_128x96.png"
const FLOOR_ATLAS := "res://assets/sanctum/tiles/floor/board_tile_floor_gouache_atlas_128x100.png"
const HAZARD_ATLAS := "res://assets/sanctum/tiles/hazard/board_tile_hazard_gouache_atlas_128x100.png"
const STAGE_SCENE := "res://ui/screens/venture/StageExploreScreen.tscn"
const COMBAT_SCENE := "res://ui/screens/combat/CombatBoardScreen.tscn"
const STAGE_SCRIPT := "res://ui/screens/venture/StageExploreScreen.gd"
const COMBAT_SCRIPT := "res://ui/screens/combat/CombatBoardScreen.gd"
const CELLS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]


static func register(runner: CoreTestRunner) -> void:
	var t := BoardTileSetTests
	runner.register_test("board_tileset/both_scenes_load_same_resource", Callable(t, "_t_same_resource"))
	runner.register_test("board_tileset/sources_and_region_match_art", Callable(t, "_t_sources"))
	runner.register_test("board_tileset/origin_matches_helper_formula", Callable(t, "_t_origin"))
	runner.register_test("board_tileset/sanctum_set_keeps_clay_atlas", Callable(t, "_t_sanctum"))
	runner.register_test("board_tileset/map_to_local_equal_in_both_scenes", Callable(t, "_t_map_to_local"))
	runner.register_test("board_tileset/local_to_map_equal_off_edges", Callable(t, "_t_local_to_map"))
	runner.register_test("board_tileset/screen_scripts_hold_no_atlas_path", Callable(t, "_t_no_path"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


## Every TileMapLayer under a freshly instantiated scene (not in the tree, so no _ready runs).
static func _layers(scene_path: String) -> Array:
	var root := (load(scene_path) as PackedScene).instantiate()
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is TileMapLayer:
			out.append(n)
		stack.append_array(n.get_children())
	return [root, out]


# Mutation: pointing one scene layer back at a local sub-resource TileSet gives it an empty resource_path and fails.
# Mutation: deleting FogLayer's tile_set line in the stage scene leaves null and fails.
static func _t_same_resource() -> Dictionary:
	var shared := load(SET_PATH) as TileSet
	if shared == null:
		return _fail("cannot load %s" % SET_PATH)
	for path in [STAGE_SCENE, COMBAT_SCENE]:
		var pair := _layers(path)
		var layers: Array = pair[1]
		var want := 3 if path == STAGE_SCENE else 2  # stage: Board, BridgeLayer, FogLayer. combat: Board, BridgeLayer.
		var bad := ""
		if layers.size() != want:
			bad = "%s has %d TileMapLayer nodes, want %d" % [path, layers.size(), want]
		for l in layers:
			if (l as TileMapLayer).tile_set != shared:
				bad = "%s layer %s does not use %s" % [path, str((l as TileMapLayer).name), SET_PATH]
		(pair[0] as Node).free()
		if bad != "":
			return _fail(bad)
	return {"ok": true}


# Mutation: setting texture_region_size to (128, 96) in the .tres fails the region check.
# Mutation: swapping the two atlas textures in the .tres fails the source 0 / source 1 path check.
static func _t_sources() -> Dictionary:
	var ts := load(SET_PATH) as TileSet
	if ts.get_source_count() != 2:
		return _fail("want 2 sources, got %d" % ts.get_source_count())
	if ts.tile_size != Vector2i(128, 64):
		return _fail("grid tile must be 128 x 64, got %s" % str(ts.tile_size))
	var want := {BoardHazardTiles.FLOOR_SOURCE_ID: FLOOR_ATLAS, BoardHazardTiles.HAZARD_SOURCE_ID: HAZARD_ATLAS}
	for sid in want:
		var src := ts.get_source(sid) as TileSetAtlasSource
		if src == null:
			return _fail("source %d is missing or not an atlas" % sid)
		if src.texture.resource_path != want[sid]:
			return _fail("source %d uses %s, want %s" % [sid, src.texture.resource_path, want[sid]])
		if src.texture_region_size != Vector2i(128, 100):
			return _fail("source %d region %s, want (128, 100)" % [sid, str(src.texture_region_size)])
		if src.texture.get_size() != Vector2(256, 200):
			return _fail("source %d art is %s, want (256, 200)" % [sid, str(src.texture.get_size())])
		for c in CELLS:
			if not src.has_tile(c):
				return _fail("source %d has no tile at %s" % [sid, str(c)])
		if src.get_tiles_count() != 4:
			return _fail("source %d has %d tiles, want 4" % [sid, src.get_tiles_count()])
	return {"ok": true}


# Mutation: setting one tile origin to (0, -16), the old clay value, fails both the helper and the literal -18 check.
static func _t_origin() -> Dictionary:
	var ts := load(SET_PATH) as TileSet
	var formula := BoardHazardTiles.texture_origin(BoardHazardTiles.CELL_SIZE, ts.tile_size)
	if formula != Vector2i(0, -18):
		return _fail("helper gave %s, hand-computed (0, -18)" % str(formula))
	for sid in [BoardHazardTiles.FLOOR_SOURCE_ID, BoardHazardTiles.HAZARD_SOURCE_ID]:
		var src := ts.get_source(sid) as TileSetAtlasSource
		for c in CELLS:
			var o := src.get_tile_data(c, 0).texture_origin
			if o != formula:
				return _fail("source %d tile %s origin %s, want %s" % [sid, str(c), str(o), str(formula)])
	return {"ok": true}


# Mutation: pointing sanctum_set.tres at the gouache floor atlas fails the path and the 96 high region.
static func _t_sanctum() -> Dictionary:
	var ts := load(SANCTUM_SET) as TileSet
	if ts == null:
		return _fail("cannot load %s" % SANCTUM_SET)
	var src := ts.get_source(0) as TileSetAtlasSource
	if src == null or src.texture.resource_path != CLAY:
		return _fail("sanctum_set source 0 must use the clay atlas")
	if src.texture_region_size != Vector2i(128, 96):
		return _fail("sanctum_set region must stay (128, 96), got %s" % str(src.texture_region_size))
	if not FileAccess.file_exists(CLAY):
		return _fail("clay atlas file was deleted (D-44)")
	return {"ok": true}


## Cell centre of a diamond-right 128 x 64 grid, from the values measured in the old scenes:
## (0,0) -> (64,32), (1,0) -> (128,0), (0,1) -> (128,64). x = 64 * (col + row) + 64, y = 32 * (row - col) + 32.
static func _hand(c: Vector2i) -> Vector2:
	return Vector2(64.0 * (c.x + c.y) + 64.0, 32.0 * (c.y - c.x) + 32.0)


# Mutation: setting tile_layout to 0 (stacked) in the .tres moves (1, 0) to (192, 32) and fails the hand formula.
# Mutation: giving one scene its own TileSet with another tile_size makes the two boards disagree.
static func _t_map_to_local() -> Dictionary:
	var cells := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(3, 2), Vector2i(-2, 5), Vector2i(9, 9)]
	var by_scene: Array = []
	for path in [STAGE_SCENE, COMBAT_SCENE]:
		var pair := _layers(path)
		var rows: Array = []
		for l in pair[1]:
			for c in cells:
				rows.append([str((l as TileMapLayer).name), c, (l as TileMapLayer).map_to_local(c)])
		(pair[0] as Node).free()
		by_scene.append(rows)
	for i in by_scene[0].size():
		var s: Array = by_scene[0][i]
		if s[2] != _hand(s[1]):
			return _fail("stage %s %s at %s, want %s" % [s[0], str(s[1]), str(s[2]), str(_hand(s[1]))])
	for i in by_scene[1].size():
		var k: Array = by_scene[1][i]
		if k[2] != _hand(k[1]):
			return _fail("combat %s %s at %s, want %s" % [k[0], str(k[1]), str(k[2]), str(_hand(k[1]))])
	return {"ok": true}


# Pointer picking. Points are 0.37 / 0.21 off a 7 x 5 lattice; the picked cell must match in both scenes and
# map_to_local of the centre must come back to its own cell. Exact diamond-edge ties are not tested: the old combat set
# (tile_offset_axis 1) and the old stage set (axis 0) broke those ties differently, and the shared set has one axis.
# Mutation: tile_offset_axis only moves ties, so the true mutation is tile_size.y 64 -> 32, which changes picked cells.
static func _t_local_to_map() -> Dictionary:
	var stage := _layers(STAGE_SCENE)
	var combat := _layers(COMBAT_SCENE)
	var a: TileMapLayer = (stage[1] as Array)[0]
	var b: TileMapLayer = (combat[1] as Array)[0]
	var bad := ""
	for x in range(-400, 800, 7):
		for y in range(-300, 600, 5):
			var p := Vector2(x + 0.37, y + 0.21)
			if a.local_to_map(p) != b.local_to_map(p):
				bad = "point %s picks %s on stage and %s in combat" % [str(p), str(a.local_to_map(p)), str(b.local_to_map(p))]
				break
		if bad != "":
			break
	for c in [Vector2i(0, 0), Vector2i(3, 2), Vector2i(-2, 5)]:
		if bad == "" and (a.local_to_map(_hand(c)) != c or b.local_to_map(_hand(c)) != c):
			bad = "centre of %s does not pick itself" % str(c)
	(stage[0] as Node).free()
	(combat[0] as Node).free()
	return _fail(bad) if bad != "" else {"ok": true}


# Mutation: adding const _FLOOR := "res://assets/sanctum/tiles/floor/board_tile_floor_gouache_atlas_128x100.png" to either script fails.
static func _t_no_path() -> Dictionary:
	for path in [STAGE_SCRIPT, COMBAT_SCRIPT]:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			return _fail("cannot read %s" % path)
		var text := f.get_as_text()
		for needle in ["board_tile_", "sanctum_tile_floor", "tiles/floor/", "tiles/hazard/"]:
			if text.contains(needle):
				return _fail("%s holds the atlas path fragment '%s' (D-45)" % [path, needle])
	return {"ok": true}
