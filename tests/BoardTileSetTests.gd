# res://tests/BoardTileSetTests.gd
# V2-STAGE-010 step U2: the shared board TileSet used by the stage and combat scenes.
# Suite: `board_tileset`. Filter: `tests =board_tileset`. Expected values are hand-computed from the art sizes (D-82)
# and the 128 x 64 grid tile: origin.y = 64 / 2 - 96 / 2 = 32 - 48 = -16.

class_name BoardTileSetTests
extends RefCounted

const SET_PATH := "res://ui/shared/BoardTileSet.tres"
const SANCTUM_SET := "res://assets/sanctum/tiles/tilesets/sanctum_set.tres"
const CLAY := "res://assets/sanctum/tiles/floor/sanctum_tile_floor_clay_base_128x96.png"
const FLOOR_ATLAS := "res://assets/sanctum/tiles/floor/board_tile_floor_gouache_atlas_128x96.png"
const HAZARD_ATLAS := "res://assets/sanctum/tiles/hazard/board_tile_hazard_gouache_atlas_128x96.png"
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
	runner.register_test("board_tileset/floor_probabilities_in_tileset", Callable(t, "_t_probabilities"))
	runner.register_test("board_tileset/no_repeat_flag_in_tileset", Callable(t, "_t_flag"))
	runner.register_test("board_tileset/weights_not_in_config", Callable(t, "_t_not_in_config"))
	runner.register_test("board_tileset/no_repeat_rule_breaks_clusters", Callable(t, "_t_clusters"))
	runner.register_test("board_tileset/floor_choice_deterministic_and_weighted_in_tileset", Callable(t, "_t_weighted"))
	runner.register_test("board_tileset/edit_probability_changes_choice", Callable(t, "_t_edit"))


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
		if src.texture_region_size != Vector2i(128, 96):
			return _fail("source %d region %s, want (128, 96)" % [sid, str(src.texture_region_size)])
		if src.texture.get_size() != Vector2(256, 192):
			return _fail("source %d art is %s, want (256, 192)" % [sid, str(src.texture.get_size())])
		for c in CELLS:
			if not src.has_tile(c):
				return _fail("source %d has no tile at %s" % [sid, str(c)])
		if src.get_tiles_count() != 4:
			return _fail("source %d has %d tiles, want 4" % [sid, src.get_tiles_count()])
	return {"ok": true}


# Mutation: setting one tile origin to (0, -18), the old 128 x 100 value, fails both the helper and the literal -16 check.
static func _t_origin() -> Dictionary:
	var ts := load(SET_PATH) as TileSet
	var formula := BoardHazardTiles.texture_origin(BoardHazardTiles.CELL_SIZE, ts.tile_size)
	if formula != Vector2i(0, -16):
		return _fail("helper gave %s, hand-computed (0, -16)" % str(formula))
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


# Mutation: adding const _FLOOR := "res://assets/sanctum/tiles/floor/board_tile_floor_gouache_atlas_128x96.png" to either script fails.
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


## A deep copy of the shared TileSet with the four floor probabilities and no-repeat flags replaced.
## The test copy never touches the .tres on disk.
static func tweaked_set(probabilities: Array, flags: Array) -> TileSet:
	var ts := (load(SET_PATH) as TileSet).duplicate(true) as TileSet
	var src := ts.get_source(BoardHazardTiles.FLOOR_SOURCE_ID) as TileSetAtlasSource
	for i in 4:
		var td := src.get_tile_data(CELLS[i], 0)
		td.probability = float(probabilities[i])
		td.set_custom_data(BoardHazardTiles.NO_REPEAT_LAYER, bool(flags[i]))
	return ts


# Hand-computed: the editor values are base 55, variations 15 each (D-40 numbers, now D-81).
# Mutation: change one `probability = 15.0` line in the .tres to 20.0, or the base one to 50.0, and this fails.
static func _t_probabilities() -> Dictionary:
	var ts := load(SET_PATH) as TileSet
	var src := ts.get_source(BoardHazardTiles.FLOOR_SOURCE_ID) as TileSetAtlasSource
	var want := [55.0, 15.0, 15.0, 15.0]
	for i in 4:
		var got := src.get_tile_data(CELLS[i], 0).probability
		if got != want[i]:
			return _fail("floor tile %s probability %s, want %s" % [str(CELLS[i]), str(got), str(want[i])])
	var haz := ts.get_source(BoardHazardTiles.HAZARD_SOURCE_ID) as TileSetAtlasSource
	for c in CELLS:
		if haz.get_tile_data(c, 0).probability != 1.0:
			return _fail("hazard tile %s probability must stay at the default 1.0" % str(c))
	return {"ok": true}


# Hand-computed: one custom data layer, bool (type 1), flag true on (1,0) (0,1) (1,1), false on (0,0) and on all hazard tiles.
# Mutation: delete one `custom_data_0 = true` line, or the custom_data_layer_0/type line, and this fails.
static func _t_flag() -> Dictionary:
	var ts := load(SET_PATH) as TileSet
	if ts.get_custom_data_layers_count() != 1:
		return _fail("want 1 custom data layer, got %d" % ts.get_custom_data_layers_count())
	if ts.get_custom_data_layer_name(0) != "no_repeat_neighbour" or ts.get_custom_data_layer_type(0) != TYPE_BOOL:
		return _fail("layer 0 must be bool no_repeat_neighbour")
	var floor_src := ts.get_source(BoardHazardTiles.FLOOR_SOURCE_ID) as TileSetAtlasSource
	var haz := ts.get_source(BoardHazardTiles.HAZARD_SOURCE_ID) as TileSetAtlasSource
	var want := [false, true, true, true]
	for i in 4:
		if bool(floor_src.get_tile_data(CELLS[i], 0).get_custom_data("no_repeat_neighbour")) != want[i]:
			return _fail("floor tile %s flag must be %s" % [str(CELLS[i]), str(want[i])])
		if bool(haz.get_tile_data(CELLS[i], 0).get_custom_data("no_repeat_neighbour")):
			return _fail("hazard tile %s must not carry the flag" % str(CELLS[i]))
	return {"ok": true}


# Mutation: put `"floor_variant_weights": [55, 15, 15, 15]` back into data.stages.presentation and this fails.
static func _t_not_in_config() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return _fail("could not load production balance.json")
	var pres := ConfigService.get_stage_presentation_cfg(cs)
	if pres.is_empty():
		return _fail("presentation block is missing, so the check proves nothing")
	for k in pres:
		# Narrow on purpose: U5 added `glyph_card_floor_px` (a size floor, not a tile floor). Only floor variant keys are banned.
		if str(k).contains("floor_variant"):
			return _fail("presentation still holds key %s" % str(k))
	if FileAccess.get_file_as_string("res://data/balance.json").contains("floor_variant_weights"):
		return _fail("balance.json still names floor_variant_weights")
	return {"ok": true}


## Adjacent equal non-base pairs on a cols x rows grid (right and down pairs), and cells that are not base.
static func _adjacent_same(ts: TileSet, cols: int, rows: int) -> int:
	var n := 0
	for c in cols:
		for r in rows:
			var v := BoardHazardTiles.floor_variant_at(ts, c, r)
			if v == 0:
				continue
			if c < cols - 1 and BoardHazardTiles.floor_variant_at(ts, c + 1, r) == v:
				n += 1
			if r < rows - 1 and BoardHazardTiles.floor_variant_at(ts, c, r + 1) == v:
				n += 1
	return n


# Hand-computed on 40 x 40: 39 x 40 right pairs + 40 x 39 down pairs = 3120 pairs. A raw pick is a given variation
# with p = 0.15, so a pair is equal and non-base with p = 3 x 0.15^2 = 0.0675 -> about 211 pairs (measured: 211).
# With the rule a pair can never stay: if cell A and its right (or lower) neighbour B both picked v, B has A as its
# left (upper) neighbour and is replaced by base. So the count must be exactly 0.
# Mutation: set every custom_data_0 to false (or drop the neighbour check in floor_variant_at) and the count is 211.
static func _t_clusters() -> Dictionary:
	var with_rule := _adjacent_same(load(SET_PATH) as TileSet, 40, 40)
	var without_rule := _adjacent_same(tweaked_set([55, 15, 15, 15], [false, false, false, false]), 40, 40)
	if without_rule < 150 or without_rule > 270:
		return _fail("without the rule %d pairs, want about 211 (150 to 270)" % without_rule)
	if with_rule != 0:
		return _fail("with the rule %d same non-base pairs remain, want 0 (without the rule: %d)" % [with_rule, without_rule])
	return {"ok": true}


# Hand-computed on 200 x 200 = 40000 cells. Raw shares 55 / 15 / 15 / 15 percent. A variation survives when neither the
# left nor the upper neighbour picked it: 0.15 x (1 - 0.15)^2 = 0.108375 -> 4335 cells each. The base gets the rest:
# 0.55 + 3 x 0.15 x (1 - 0.7225) = 0.674875 -> 26995. Measured: 27007 / 4293 / 4397 / 4303. Tolerance 600 cells (1.5 points).
# The base share is higher than 55 percent because of the rule.
# Mutation: replace the hash with (col + row) % total: the base share stays near 67.5 percent for some hashes, so only the share tolerance (plus or minus 600 per variation) can catch a bad hash; the determinism check cannot.
# Mutation: drop the rule and the base share is 22000, so it fails by far more than 600.
static func _t_weighted() -> Dictionary:
	var ts := load(SET_PATH) as TileSet
	for cell in [Vector2i(0, 0), Vector2i(3, 7), Vector2i(199, 41), Vector2i(-5, 12)]:
		var first := BoardHazardTiles.floor_coord_at(ts, cell.x, cell.y)
		for i in 200:
			if BoardHazardTiles.floor_coord_at(ts, cell.x, cell.y) != first:
				return _fail("cell %s changed its coord" % str(cell))
	var counts := [0, 0, 0, 0]
	for c in 200:
		for r in 200:
			counts[BoardHazardTiles.floor_variant_at(ts, c, r)] += 1
	var expected := [26995, 4335, 4335, 4335]
	for v in 4:
		if absi(int(counts[v]) - int(expected[v])) > 600:
			return _fail("variant %d has %d of 40000 cells, want about %d (+-600)" % [v, counts[v], expected[v]])
	return {"ok": true}


# Hand-computed: with all three variation probabilities 0 the total is 55, so every raw pick is base (0).
# A copy with probabilities 0 / 0 / 0 / 1 gives raw 3 everywhere and flags off keep it: every cell is (1,1).
# Mutation: read a fixed weight array in the code instead of TileData.probability and both checks fail.
static func _t_edit() -> Dictionary:
	var real := load(SET_PATH) as TileSet
	var all_base := tweaked_set([55, 0, 0, 0], [true, true, true, true])
	var all_last := tweaked_set([0, 0, 0, 1], [false, false, false, false])
	for c in 30:
		for r in 30:
			if BoardHazardTiles.floor_coord_at(all_base, c, r) != Vector2i(0, 0):
				return _fail("probability 0 on the variations must give base at (%d,%d)" % [c, r])
			if BoardHazardTiles.floor_coord_at(all_last, c, r) != Vector2i(1, 1):
				return _fail("probability only on tile (1,1) must give (1,1) at (%d,%d)" % [c, r])
	var seen := {}
	for c in 30:
		for r in 30:
			seen[BoardHazardTiles.floor_coord_at(real, c, r)] = true
	if seen.size() != 4:
		return _fail("the real tile set was changed by the copy: %d coords seen, want 4" % seen.size())
	return {"ok": true}
