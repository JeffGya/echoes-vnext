class_name BoardAreaMarks
extends RefCounted
## The floor shape of marked board cells: the start and arrival marks and the Pursue exit use it.


## The four corners of a cell, in the board's own space.
static func diamond(board: TileMapLayer, cell: Vector2i) -> PackedVector2Array:
	var centre := board.map_to_local(cell)
	var half_col := (board.map_to_local(cell + Vector2i.RIGHT) - centre) * 0.5
	var half_row := (board.map_to_local(cell + Vector2i.DOWN) - centre) * 0.5
	return PackedVector2Array([
		centre - half_col - half_row, centre + half_col - half_row,
		centre + half_col + half_row, centre - half_col + half_row,
	])


static func fill(ink: CanvasItem, board: TileMapLayer, cells: Array, color: Color) -> void:
	for cell: Vector2i in cells:
		ink.draw_colored_polygon(diamond(board, cell), color)


static func cells_of(rows: Array) -> Array:
	var out: Array = []
	for row: Dictionary in rows:
		out.append(Vector2i(int(row["col"]), int(row["row"])))
	return out
