# res://tests/StageHazardTilesTests.gd
# V2-STAGE-010 step U1: board floor and hazard atlases, tile origin, floor variant hash.
# Suite: `hazard_tiles`. Filter: `tests =hazard_tiles`. Expected values are hand-computed from the art sizes
# (D-82): each source scaled once so the diamond is 128 x 64 (side vertex on row 32). Floor slabs fill 96 rows, hazard slabs
# 92 rows, grid tile 128 x 64.

class_name StageHazardTilesTests
extends RefCounted

const FLOOR_ATLAS := "res://assets/sanctum/tiles/floor/board_tile_floor_gouache_atlas_128x96.png"
const HAZARD_ATLAS := "res://assets/sanctum/tiles/hazard/board_tile_hazard_gouache_atlas_128x96.png"
const ARCH := "res://assets/ui/stage_stop_glyphs/stop_held_up.png"
const HELPER := "res://ui/shared/BoardHazardTiles.gd"
const GRID_TILE := Vector2i(128, 64)
# Last opaque row of the centre column per cell, in cell order (0,0) (1,0) (0,1) (1,1). Hand-computed: floor slab 796 source
# rows x 0.12075 = 96.1, kept to 96 rows -> 95; variation 2 696 x 0.13793 = 96 -> 95; hazard slab 704 x 0.13115 = 92.3 -> 91
# (the 93rd row is 33 percent covered and below the 0.5 alpha line).
const FLOOR_LAST_ROW := [95, 95, 95, 95]
const HAZARD_LAST_ROW := [91, 91, 91, 91]


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardTilesTests
	runner.register_test("hazard_tiles/atlas_size_equals_art", Callable(t, "_t_atlas_size"))
	runner.register_test("hazard_tiles/one_cell_per_type_plus_tightened", Callable(t, "_t_cells"))
	runner.register_test("hazard_tiles/origin_anchors_top_face", Callable(t, "_t_origin"))
	runner.register_test("hazard_tiles/floor_variant_hash_deterministic_and_weighted", Callable(t, "_t_floor_hash"))
	runner.register_test("hazard_tiles/null_or_incomplete_set_gives_base", Callable(t, "_t_base_fallback"))
	runner.register_test("hazard_tiles/diamond_is_exact_2_to_1", Callable(t, "_t_diamond"))
	runner.register_test("hazard_tiles/diamond_edges_follow_2_to_1_line", Callable(t, "_t_diamond_edges"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


static func _img(path: String) -> Image:
	var tex := load(path) as Texture2D
	return tex.get_image() if tex != null else null


## Rows of the first and last opaque pixel (alpha > 0.5) of column x inside cell (cx, cy). [-1, -1] if none.
static func _span(img: Image, cx: int, cy: int, x: int) -> Vector2i:
	var cell := BoardHazardTiles.CELL_SIZE
	var first := -1
	var last := -1
	for y in cell.y:
		if img.get_pixel(cx * cell.x + x, cy * cell.y + y).a > 0.5:
			if first < 0:
				first = y
			last = y
	return Vector2i(first, last)


## First and last opaque column (alpha > 0.5) of row y inside cell (cx, cy). [-1, -1] if none.
static func _row_span(img: Image, cx: int, cy: int, y: int) -> Vector2i:
	var cell := BoardHazardTiles.CELL_SIZE
	var first := -1
	var last := -1
	for x in cell.x:
		if img.get_pixel(cx * cell.x + x, cy * cell.y + y).a > 0.5:
			if first < 0:
				first = x
			last = x
	return Vector2i(first, last)


# Mutation: setting CELL_SIZE.y to 100 makes the expected atlas 256 x 200, not the 256 x 192 on disk.
# Mutation: a floor variation 2 cell stretched to 100 rows moves its last opaque row from 95 to 99 and fails FLOOR_LAST_ROW.
# Mutation: a hazard slab scaled to 100 rows moves the last opaque row from 91 to 99 and fails HAZARD_LAST_ROW.
static func _t_atlas_size() -> Dictionary:
	var cell := BoardHazardTiles.CELL_SIZE
	if cell != Vector2i(128, 96):
		return _fail("cell must be 128 x 96, got %s" % str(cell))
	var want := Vector2i(cell.x * 2, cell.y * 2)  # 2 x 2 cells = 256 x 192
	var set := [[FLOOR_ATLAS, FLOOR_LAST_ROW], [HAZARD_ATLAS, HAZARD_LAST_ROW]]
	for entry in set:
		var img := _img(entry[0])
		if img == null:
			return _fail("cannot load %s" % entry[0])
		if img.get_size() != want:
			return _fail("%s is %s, want %s" % [entry[0], str(img.get_size()), str(want)])
		for n in 4:
			var c := Vector2i(n % 2, n / 2)
			if _span(img, c.x, c.y, 0).x < 0 or _span(img, c.x, c.y, cell.x - 1).x < 0:
				return _fail("%s cell %s: art does not reach both side columns (width is not 128)" % [entry[0], str(c)])
			var last: int = _span(img, c.x, c.y, cell.x / 2).y
			if last != int(entry[1][n]):
				return _fail("%s cell %s: last opaque row %d, want %d" % [entry[0], str(c), last, int(entry[1][n])])
	var arch := _img(ARCH)
	if arch == null or arch.get_size() != Vector2i(256, 256) or not arch.detect_alpha():
		return _fail("arch must be 256 x 256 with alpha, the size of the six live stop glyphs")
	return {"ok": true}


# Mutation: swapping two hazard coords in _HAZARD_COORDS fails the pinned table. Copying the binding cell into the
# tightened cell makes the two cells equal and fails the "differs" check.
static func _t_cells() -> Dictionary:
	var want := {
		"unstable": Vector2i(0, 0),
		"binding": Vector2i(1, 0),
		"burning": Vector2i(0, 1),
	}
	for type in want:
		if BoardHazardTiles.hazard_coord(type) != want[type]:
			return _fail("%s is at %s, want %s" % [type, str(BoardHazardTiles.hazard_coord(type)), str(want[type])])
	if BoardHazardTiles.BINDING_TIGHT_COORD != Vector2i(1, 1):
		return _fail("tightened binding must be at (1, 1)")
	if BoardHazardTiles.hazard_coord("fire") != Vector2i(-1, -1):
		return _fail("an unknown type must give (-1, -1)")
	var floor_want := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for v in 4:
		if BoardHazardTiles.floor_coord(v) != floor_want[v]:
			return _fail("floor variant %d is at %s" % [v, str(BoardHazardTiles.floor_coord(v))])
	for path in [FLOOR_ATLAS, HAZARD_ATLAS]:
		var img := _img(path)
		if img == null:
			return _fail("cannot load %s" % path)
		var cell := BoardHazardTiles.CELL_SIZE
		for a in 4:
			for b in range(a + 1, 4):
				var ra := Rect2i(Vector2i(a % 2, a / 2) * cell, cell)
				var rb := Rect2i(Vector2i(b % 2, b / 2) * cell, cell)
				if img.get_region(ra).get_data() == img.get_region(rb).get_data():
					return _fail("%s: cells %d and %d are the same art" % [path, a, b])
	return {"ok": true}


# Hand-computed: grid diamond top vertex is 64 / 2 = 32 above the cell centre. Godot draws a tile at
# centre - cell / 2 - origin, so the top row of a 96-high cell lands at -48 - origin.y; origin.y = -16 gives -32.
# The old 128 x 100 cell had origin (0, -18): 32 - 50; the formula must still give that for a 100-high cell.
# Mutation: origin (0, -18) for the 96-high cell puts the top row at -30 and fails. A cell whose art starts one row down
# (first opaque row 1 in the centre column) fails the top-row check.
static func _t_origin() -> Dictionary:
	var cell := BoardHazardTiles.CELL_SIZE
	var origin := BoardHazardTiles.texture_origin(cell, GRID_TILE)
	if origin != Vector2i(0, -16):
		return _fail("origin is %s, want (0, -16)" % str(origin))
	if BoardHazardTiles.texture_origin(Vector2i(128, 100), GRID_TILE) != Vector2i(0, -18):
		return _fail("the formula must reproduce the old 128 x 100 origin (0, -18)")
	var drawn_top := -cell.y / 2 - origin.y
	if drawn_top != -GRID_TILE.y / 2:
		return _fail("top row lands at %d, want %d" % [drawn_top, -GRID_TILE.y / 2])
	for path in [FLOOR_ATLAS, HAZARD_ATLAS]:
		var img := _img(path)
		if img == null:
			return _fail("cannot load %s" % path)
		for n in 4:
			var top: int = _span(img, n % 2, n / 2, cell.x / 2).x
			if top != 0:
				return _fail("%s cell %d: top vertex at row %d, want 0" % [path, n, top])
	return {"ok": true}


# Hand-computed with the no-repeat flags off (the raw hash): weights 55 / 15 / 15 / 15 on a 200 x 200 grid = 40000 cells
# -> 22000 / 6000 / 6000 / 6000. Tolerance 1.5 points = 600 cells. A set with weights 1 / 0 / 0 / 0 always gives 0 and
# 0 / 0 / 0 / 1 always gives 3.
# Mutation: replacing the hash with randi() % total fails the repeat check and the source grep; replacing it with
# (col + row) % total keeps the shares but makes diagonal stripes, so about 96 percent of cells match the right
# neighbour (not 37) and the neighbour check fails.
static func _t_floor_hash() -> Dictionary:
	var ts := BoardTileSetTests.tweaked_set([55, 15, 15, 15], [false, false, false, false])
	for cell in [Vector2i(0, 0), Vector2i(3, 7), Vector2i(199, 41), Vector2i(-5, 12)]:
		var first := BoardHazardTiles.floor_variant_at(ts, cell.x, cell.y)
		for i in 1000:
			if BoardHazardTiles.floor_variant_at(ts, cell.x, cell.y) != first:
				return _fail("cell %s changed its variant" % str(cell))
	var counts := [0, 0, 0, 0]
	var same_right := 0
	for col in 200:
		for row in 200:
			var v := BoardHazardTiles.floor_variant_at(ts, col, row)
			counts[v] += 1
			if v == BoardHazardTiles.floor_variant_at(ts, col + 1, row):
				same_right += 1
	# Independent cells match a right neighbour with p = 0.55^2 + 3 * 0.15^2 = 0.37 -> 14800 of 40000 (+-1500).
	if absi(same_right - 14800) > 1500:
		return _fail("%d of 40000 cells match the right neighbour, want about 14800 (+-1500): the hash makes stripes" % same_right)
	var expected := [22000, 6000, 6000, 6000]
	for v in 4:
		if absi(int(counts[v]) - int(expected[v])) > 600:
			return _fail("variant %d has %d of 40000 cells, want about %d (+-600)" % [v, counts[v], expected[v]])
	var only_base := BoardTileSetTests.tweaked_set([1, 0, 0, 0], [false, false, false, false])
	var only_last := BoardTileSetTests.tweaked_set([0, 0, 0, 1], [false, false, false, false])
	var none := BoardTileSetTests.tweaked_set([0, 0, 0, 0], [false, false, false, false])
	for col in 50:
		for row in 50:
			if BoardHazardTiles.floor_variant_at(only_base, col, row) != 0 or BoardHazardTiles.floor_variant_at(only_last, col, row) != 3:
				return _fail("a single non-zero weight must always win")
			if BoardHazardTiles.floor_variant_at(none, col, row) != 0:
				return _fail("all weights 0 must give variant 0")
	var src := FileAccess.get_file_as_string(HELPER)
	for banned in ["RandomNumberGenerator", "randi(", "randf(", "randomize(", "hash(", ".atlas", "res://assets"]:
		if src.contains(banned):
			return _fail("BoardHazardTiles.gd must not contain %s" % banned)
	return {"ok": true}


# Mutation: remove the null guard in floor_variant_at and the null call crashes; remove the has_tile guard and a
# set with a missing floor tile reads null tile data.
static func _t_base_fallback() -> Dictionary:
	if BoardHazardTiles.floor_coord_at(null, 3, 4) != Vector2i(0, 0):
		return _fail("a null TileSet must give the base cell")
	if BoardHazardTiles.floor_coord_at(TileSet.new(), 3, 4) != Vector2i(0, 0):
		return _fail("a TileSet without a floor source must give the base cell")
	var ts := (load(BoardTileSetTests.SET_PATH) as TileSet).duplicate(true) as TileSet
	(ts.get_source(BoardHazardTiles.FLOOR_SOURCE_ID) as TileSetAtlasSource).remove_tile(Vector2i(1, 1))
	for c in 20:
		if BoardHazardTiles.floor_coord_at(ts, c, 2) != Vector2i(0, 0):
			return _fail("a TileSet missing a floor tile must give the base cell")
	return {"ok": true}


# Hand-computed: the grid diamond is 128 x 64, so its side vertices sit on row 64 / 2 = 32 of the cell and its top vertex
# on row 0. Every cell of both atlases must have its left edge reach column 0 and its right edge reach column 127 first on
# row 32. The front vertex of the top face cannot be read from the silhouette (the wall hangs below it), so the bottom
# edge is checked instead: it runs on the same 2:1 slope, so the last opaque row of the centre column is 32 rows below
# the last opaque row of column 0. Tolerance 1 row, the anti-aliased edge.
# Mutation: stretching a hazard cell from 93 to 100 rows moves its side vertex from row 32 to row 35 (probed) and fails.
static func _t_diamond() -> Dictionary:
	var cell := BoardHazardTiles.CELL_SIZE
	for path in [FLOOR_ATLAS, HAZARD_ATLAS]:
		var img := _img(path)
		if img == null:
			return _fail("cannot load %s" % path)
		for n in 4:
			var cx := n % 2
			var cy := n / 2
			var where := "%s cell %s" % [path.get_file(), str(Vector2i(cx, cy))]
			if _span(img, cx, cy, cell.x / 2).x != 0:
				return _fail("%s: top vertex is not on row 0" % where)
			var side_left := -1
			var side_right := -1
			for y in cell.y:
				var span := _row_span(img, cx, cy, y)
				if span.x == 0 and side_left < 0:
					side_left = y
				if span.y == cell.x - 1 and side_right < 0:
					side_right = y
			if side_left != 32 or side_right != 32:
				return _fail("%s: side vertices on rows %d and %d, want 32 and 32" % [where, side_left, side_right])
			var drop := _span(img, cx, cy, cell.x / 2).y - _span(img, cx, cy, 0).y
			if absi(drop - 32) > 1:
				return _fail("%s: bottom edge drops %d rows from the side to the centre, want 32 (+-1)" % [where, drop])
	return {"ok": true}


# I chose this check over an overlap count between two neighbour tiles. The wall of a tile lies under its neighbour's top
# face by design, so the silhouettes of two neighbours always share pixels, and only colour tells face from wall.
# Hand-computed: the top vertex is at column 64 on row 0. The upper-left edge is x = 64 - 2 * row and the upper-right edge
# is x = 63 + 2 * row, for rows 0 to 32. Tolerance 1 column. Measured worst error on all 8 cells: 1.
# Mutation: stretching a hazard cell from 93 to 100 rows (probed by a nearest-neighbour stretch) moves its side vertex to
# row 35 and 18 of the 33 rows leave the +-1 band, so it fails.
static func _t_diamond_edges() -> Dictionary:
	var cell := BoardHazardTiles.CELL_SIZE
	for path in [FLOOR_ATLAS, HAZARD_ATLAS]:
		var img := _img(path)
		if img == null:
			return _fail("cannot load %s" % path)
		for n in 4:
			for y in 33:
				var span := _row_span(img, n % 2, n / 2, y)
				if absi(span.x - (64 - 2 * y)) > 1 or absi(span.y - (63 + 2 * y)) > 1:
					return _fail("%s cell %d row %d: edges at %d and %d, want %d and %d (+-1)" % [path.get_file(), n, y, span.x, span.y, 64 - 2 * y, 63 + 2 * y])
	return {"ok": true}
