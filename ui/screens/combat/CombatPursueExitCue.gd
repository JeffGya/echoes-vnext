extends PanelContainer
## Paints the exit on the board and keeps the exit label readable as the camera moves.

const _SHADOW := Color(0.15, 0.12, 0.11, 0.92)
const _GOLD := Color("#e9ca82")
const _NEAR_GOLD := Color("#ffe39d")
const _EDGE_DIRECTIONS := {
	"top": Vector2i.UP,
	"bottom": Vector2i.DOWN,
	"left": Vector2i.LEFT,
	"right": Vector2i.RIGHT,
}

@export var board: TileMapLayer
@export var floor_ink: Node2D
@export var controls: Array[Control]

@onready var _label: Label = $ExitLabel
@onready var _normal_style: StyleBoxFlat = get_theme_stylebox("panel")
var _near_style: StyleBoxFlat
var _tiles: Array[Vector2] = []
var _threshold: PackedVector2Array
var _along: Vector2
var _across: Vector2
var _outer_corner: Vector2
var _center: Vector2
var _near := false
var _insets := Vector4.ZERO


func _ready() -> void:
	_near_style = _normal_style.duplicate()
	_near_style.border_color = Color("#d4af61")
	floor_ink.draw.connect(_draw_floor)
	clear()


func clear() -> void:
	_tiles.clear()
	_threshold.clear()
	floor_ink.hide()
	hide()
	set_process(false)


func set_safe_insets(insets: Vector4) -> void:
	_insets = insets


func present(exit_pad: Dictionary, distance: int) -> void:
	var edge := str(exit_pad.get("edge", ""))
	var cells: Array = exit_pad.get("cells", [])
	if distance < 0 or not _EDGE_DIRECTIONS.has(edge) or cells.size() != 4:
		clear()
		return

	_tiles.clear()
	_threshold.clear()
	var outward: Vector2i = _EDGE_DIRECTIONS[edge]
	var sideways := Vector2i(absi(outward.y), absi(outward.x))
	var origin := board.map_to_local(Vector2i.ZERO)
	_along = board.map_to_local(outward) - origin
	_across = board.map_to_local(sideways) - origin
	var entry_line := INF
	var outer_line := -INF
	var outer_side := INF
	_center = Vector2.ZERO
	for cell: Dictionary in cells:
		var grid := Vector2i(int(cell["col"]), int(cell["row"]))
		var tile := board.map_to_local(grid)
		_tiles.append(tile)
		_center += tile
		var line := Vector2(grid).dot(Vector2(outward))
		var side := Vector2(grid).dot(Vector2(sideways))
		if line < entry_line:
			_threshold.clear()
			entry_line = line
		if line == entry_line:
			var entrance := tile - _along * 0.5
			_threshold.append(entrance - _across * 0.5)
			_threshold.append(entrance + _across * 0.5)
		if line > outer_line or (line == outer_line and side < outer_side):
			outer_line = line
			outer_side = side
			_outer_corner = tile + (_along - _across) * 0.5

	_center /= _tiles.size()
	_near = distance == 1
	floor_ink.show()
	floor_ink.queue_redraw()
	_update_label()
	set_process(true)


func _draw_floor() -> void:
	var fill := Color(1.0, 0.82, 0.41, 0.32 if _near else 0.24)
	var along := _along * 0.5
	var across := _across * 0.5
	for tile: Vector2 in _tiles:
		floor_ink.draw_colored_polygon(PackedVector2Array([
			tile - along - across, tile + along - across,
			tile + along + across, tile - along + across,
		]), fill)
	if not _threshold.is_empty():
		floor_ink.draw_multiline(_threshold, _SHADOW, 10.0, true)
		floor_ink.draw_multiline(_threshold, _NEAR_GOLD if _near else _GOLD, 5.0, true)


func _process(_delta: float) -> void:
	if board.is_visible_in_tree():
		_update_label()


func _update_label() -> void:
	var viewport := get_viewport_rect()
	# Reserve the top HUD and the EchoBar along the bottom.
	var safe := Rect2(
		viewport.position + Vector2(18.0 + _insets.x, 160.0 + _insets.y),
		viewport.size - Vector2(36.0 + _insets.x + _insets.z, 265.0 + _insets.y + _insets.w)
	)
	var to_screen := board.get_global_transform_with_canvas()
	var outer_point := to_screen * _outer_corner
	var half_along := to_screen.basis_xform(_along) * 0.5
	var half_across := to_screen.basis_xform(_across) * 0.5
	var extent := (half_along + half_across).abs().max((half_along - half_across).abs())
	var tile_area := viewport.grow_individual(extent.x, extent.y, extent.x, extent.y)
	var nearest := INF
	var anchor := outer_point
	for tile: Vector2 in _tiles:
		var point := to_screen * tile
		if not tile_area.has_point(point):
			continue
		var corner := point + half_along - half_across
		var gap := corner.distance_squared_to(outer_point)
		if gap < nearest:
			nearest = gap
			anchor = corner

	var caption := "Exit"
	if nearest == INF:
		var direction := to_screen * _center - safe.get_center()
		var edge := minf(
			safe.size.x * 0.5 / maxf(absf(direction.x), 1.0),
			safe.size.y * 0.5 / maxf(absf(direction.y), 1.0)
		)
		anchor = safe.get_center() + direction * edge
		caption = _direction_mark(direction) + "  Exit"
	else:
		anchor += half_along.normalized() * 22.0 + Vector2(0.0, -14.0)
		if _near:
			caption = "Exit  ·  Quarry 1 tile away"

	if _label.text != caption:
		_label.text = caption
		add_theme_stylebox_override("panel", _near_style if _near and nearest != INF else _normal_style)
		size = get_combined_minimum_size()
	var max_position := safe.position.max(safe.end - size)
	var target := (anchor - size * 0.5).clamp(safe.position, max_position)
	for control: Control in controls:
		if not control.is_visible_in_tree():
			continue
		var reserved := control.get_global_rect().grow(8.0)
		if Rect2(target, size).intersects(reserved):
			var left := reserved.position.x - size.x
			var right := reserved.end.x
			target.x = left if right > max_position.x or (left >= safe.position.x and anchor.x < reserved.get_center().x) else right
	position = target.clamp(safe.position, max_position)
	show()


func _direction_mark(direction: Vector2) -> String:
	if absf(direction.y) > absf(direction.x) * 1.6:
		return "↓" if direction.y > 0.0 else "↑"
	if absf(direction.x) > absf(direction.y) * 2.5:
		return "→" if direction.x > 0.0 else "←"
	if direction.x > 0.0:
		return "↘" if direction.y > 0.0 else "↗"
	return "↙" if direction.y > 0.0 else "↖"
