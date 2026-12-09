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


## Floor variant of a cell. Same (col, row) and weights always give the same result.
## Integer hash only: no RNG object, no seed stream (D-36). Weights are relative; an empty or non-positive set gives 0.
static func floor_variant(col: int, row: int, weights: Array) -> int:
	var total := 0
	for w in weights:
		total += maxi(int(w), 0)
	if total <= 0:
		return 0
	var h := (col * 73856093) ^ (row * 19349663)
	h &= 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x45D9F3B) & 0xFFFFFFFF
	h ^= h >> 16
	var pick := h % total
	for i in weights.size():
		pick -= maxi(int(weights[i]), 0)
		if pick < 0:
			return i
	return 0


## texture_origin that puts the top vertex of an art cell on the top vertex of the grid diamond (D-38).
## Godot draws a tile at centre - cell/2 - origin, so origin.y = grid_tile.y/2 - cell.y/2.
static func texture_origin(cell_size: Vector2i, grid_tile_size: Vector2i) -> Vector2i:
	return Vector2i(0, grid_tile_size.y / 2 - cell_size.y / 2)
