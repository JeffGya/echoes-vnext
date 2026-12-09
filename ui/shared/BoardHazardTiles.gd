class_name BoardHazardTiles
extends RefCounted
## Atlas coordinates and tile geometry for the board floor and hazard atlases.
## Both atlases hold 2x2 cells of CELL_SIZE. The atlas files are named by the TileSet source, never here (D-45).

const CELL_SIZE := Vector2i(128, 100)
const FLOOR_SOURCE_ID := 0
const HAZARD_SOURCE_ID := 1
const BINDING_TIGHT_COORD := Vector2i(1, 1)

const _FLOOR_COORDS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const _HAZARD_COORDS := {
	"unstable": Vector2i(0, 0),
	"binding": Vector2i(1, 0),
	"burning": Vector2i(0, 1),
}


## Atlas cell of a known hazard type. Vector2i(-1, -1) for an unknown type.
static func hazard_coord(type: String) -> Vector2i:
	return _HAZARD_COORDS.get(type, Vector2i(-1, -1))


## Atlas cell of a known hazard as the board shows it. A triggered binding hazard is the tightened cell (D-35, D-39).
static func known_coord(type: String, triggered: bool) -> Vector2i:
	if type == "binding" and triggered:
		return BINDING_TIGHT_COORD
	return hazard_coord(type)


## Board cell key "col,row" to atlas cell, for the entries of snapshot data.known_hazards. Unknown types are left out.
static func known_cells(known_hazards: Array) -> Dictionary:
	var out := {}
	for e in known_hazards:
		if not (e is Dictionary):
			continue
		var coord := known_coord(str(e.get("type", "")), bool(e.get("triggered", false)))
		if coord != Vector2i(-1, -1):
			out["%d,%d" % [int(e.get("col", 0)), int(e.get("row", 0))]] = coord
	return out


## Atlas cell of a floor variant: 0 is the base tile, 1 to 3 are the variations.
static func floor_coord(variant: int) -> Vector2i:
	return _FLOOR_COORDS[clampi(variant, 0, _FLOOR_COORDS.size() - 1)]


## Custom data layer name on the TileSet. A floor tile that has it true is replaced by the base tile when its left
## or upper neighbour got the same raw pick.
const NO_REPEAT_LAYER := "no_repeat_neighbour"


## Atlas cell of the floor tile a board cell shows. Weights are TileData.probability of the four floor tiles and the
## no-repeat flag is their custom data, so both are edited in the TileSet editor (D-81). Pure function of
## (tile_set, col, row): no RNG object, no seed stream (D-36). A null set or a missing tile gives the base cell.
static func floor_coord_at(tile_set: TileSet, col: int, row: int) -> Vector2i:
	return floor_coord(floor_variant_at(tile_set, col, row))


## Floor variant index of a cell: 0 is the base tile, 1 to 3 are the variations.
static func floor_variant_at(tile_set: TileSet, col: int, row: int) -> int:
	var src := tile_set.get_source(FLOOR_SOURCE_ID) as TileSetAtlasSource if tile_set != null and tile_set.has_source(FLOOR_SOURCE_ID) else null
	if src == null:
		return 0
	var weights: Array[float] = []
	var no_repeat: Array[bool] = []
	var has_flag := tile_set.has_custom_data_layer_by_name(NO_REPEAT_LAYER)
	for coord in _FLOOR_COORDS:
		var td := src.get_tile_data(coord, 0) if src.has_tile(coord) else null
		if td == null:
			return 0
		weights.append(maxf(td.probability, 0.0))
		no_repeat.append(has_flag and bool(td.get_custom_data(NO_REPEAT_LAYER)))
	var raw := _raw_variant(weights, col, row)
	if raw > 0 and no_repeat[raw] and (_raw_variant(weights, col - 1, row) == raw or _raw_variant(weights, col, row - 1) == raw):
		return 0
	return raw


## Weighted pick by a fixed integer hash of (col, row). Weights are relative; a total of 0 gives 0.
static func _raw_variant(weights: Array[float], col: int, row: int) -> int:
	var total := 0.0
	for w in weights:
		total += w
	if total <= 0.0:
		return 0
	var h := (col * 73856093) ^ (row * 19349663)
	h &= 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	h ^= h >> 16
	var pick := fmod(float(h), total)
	for i in weights.size():
		pick -= weights[i]
		if pick < 0.0:
			return i
	return 0


## texture_origin that puts the top vertex of an art cell on the top vertex of the grid diamond (D-38).
## Godot draws a tile at centre - cell/2 - origin, so origin.y = grid_tile.y/2 - cell.y/2.
static func texture_origin(cell_size: Vector2i, grid_tile_size: Vector2i) -> Vector2i:
	return Vector2i(0, grid_tile_size.y / 2 - cell_size.y / 2)
