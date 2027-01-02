class_name CombatStartMarks
extends Node2D
## The faint floor marks of a fight: both start edges, the waymarker posts and the warning of the
## next arrival. Presentation only: it draws what data.start_marks holds. A post is only a picture.

## Art for the waymarker post. A scene wins over a texture; with both empty a simple shape is drawn.
@export var post_scene: PackedScene
@export var post_texture: Texture2D

const ArrivalScript := preload("res://ui/screens/combat/CombatArrivalMark.gd")
const _PARTY_FILL := Color(0.96, 0.94, 0.91, 0.14)
const _PARTY_WEAR := Color(0.95, 0.89, 0.75, 0.28)
const _ENEMY_FILL := Color(0.09, 0.07, 0.11, 0.24)
const _ENEMY_TRACK := Color(0.16, 0.12, 0.08, 0.32)
const _WOOD := Color("#7c563a")
const _WOOD_DARK := Color("#452f26")
const _FADE_SECONDS := 0.6

var _board: TileMapLayer
var _party_cells: Array = []
var _enemy_cells: Array = []
var _post_cells: Array = []
var _arrivals: Dictionary = {}  # Vector2i -> CombatArrivalMark
var _party := Node2D.new()
var _enemy := Node2D.new()
var _posts := Node2D.new()
var _fades: Dictionary = {}  # Node2D -> Tween


func _ready() -> void:
	_party.draw.connect(_draw_party)
	_enemy.draw.connect(_draw_enemy)
	add_child(_party)
	add_child(_enemy)
	add_child(_posts)


func clear() -> void:
	for layer: Node2D in [_party, _enemy, _posts]:
		_stop_fade(layer)
		layer.hide()
	_party_cells = []
	_enemy_cells = []
	_post_cells = []
	for mark: Node2D in _arrivals.values():
		mark.queue_free()
	_arrivals = {}


func present(board: TileMapLayer, marks: Dictionary) -> void:
	_board = board
	var party: Array = BoardAreaMarks.cells_of(marks.get("party", []))
	var enemy: Array = []
	var posts: Array = []
	for area: Dictionary in marks.get("enemy", []):
		enemy.append_array(BoardAreaMarks.cells_of(area.get("cells", [])))
		posts.append_array(BoardAreaMarks.cells_of([area["post"]] if area.has("post") else []))
	if party.is_empty():
		_fade_out(_party, _party_cells)
	elif party != _party_cells:
		_show(_party)
	_party_cells = party
	if enemy.is_empty():
		_fade_out(_enemy, _enemy_cells)
		_fade_out(_posts, _post_cells)
	elif enemy != _enemy_cells:
		_show(_enemy)
	if not posts.is_empty() and posts != _post_cells:
		_place_posts(posts)
		_show(_posts)
	_enemy_cells = enemy
	_post_cells = posts
	_present_arrivals(BoardAreaMarks.cells_of(marks.get("arrival", [])), str(marks.get("style", "")))


func party_cells() -> Array:
	return _party_cells


func enemy_cells() -> Array:
	return _enemy_cells


func arrival_cells() -> Array:
	return _arrivals.keys()


func _show(layer: Node2D) -> void:
	_stop_fade(layer)
	layer.modulate.a = 1.0
	layer.show()
	layer.queue_redraw()


func _stop_fade(layer: Node2D) -> void:
	var tween: Tween = _fades.get(layer)
	if tween != null and tween.is_valid():
		tween.kill()
	_fades.erase(layer)


func _fade_out(layer: Node2D, shown: Array) -> void:
	if shown.is_empty():
		return
	_stop_fade(layer)
	if StopMarkMotion.reduced:
		layer.hide()
		return
	var tween := layer.create_tween()
	tween.tween_property(layer, "modulate:a", 0.0, _FADE_SECONDS)
	tween.tween_callback(layer.hide)
	_fades[layer] = tween


func _present_arrivals(cells: Array, style: String) -> void:
	for cell: Vector2i in _arrivals.keys():
		if not cells.has(cell):
			(_arrivals[cell] as Node2D).call("blow_apart")
			_arrivals.erase(cell)
	for cell: Vector2i in cells:
		if _arrivals.has(cell):
			continue
		var mark: Node2D = ArrivalScript.new()
		add_child(mark)
		mark.call("setup", _board, cell, style)
		_arrivals[cell] = mark


func _draw_party() -> void:
	BoardAreaMarks.fill(_party, _board, _party_cells, _PARTY_FILL)
	# Worn ground: two soft scuffs per cell, placed by the cell itself so that they never move.
	for cell: Vector2i in _party_cells:
		for i in range(2):
			var at := _spot(cell, i)
			_party.draw_colored_polygon(PackedVector2Array([
				at + Vector2(-10, 0), at + Vector2(-2, -2.5), at + Vector2(9, 0), at + Vector2(1, 2.5),
			]), _PARTY_WEAR)


func _draw_enemy() -> void:
	BoardAreaMarks.fill(_enemy, _board, _enemy_cells, _ENEMY_FILL)
	# Tracks: two pairs of small wedges per cell, pointing at the party's side.
	for cell: Vector2i in _enemy_cells:
		for i in range(2):
			var at := _spot(cell, i)
			_enemy.draw_colored_polygon(PackedVector2Array([
				at + Vector2(-8, 2), at + Vector2(1, -2), at + Vector2(0, 4),
			]), _ENEMY_TRACK)


func _spot(cell: Vector2i, i: int) -> Vector2:
	var mix: int = absi(cell.x * 73 + cell.y * 151 + i * 397)
	return _board.map_to_local(cell) + Vector2(mix % 41 - 20, (mix / 41) % 17 - 8)


func _place_posts(cells: Array) -> void:
	for child in _posts.get_children():
		_posts.remove_child(child)
		child.queue_free()
	for cell: Vector2i in cells:
		var post := _new_post()
		post.position = _board.map_to_local(cell)
		_posts.add_child(post)


## The picture's foot stands on the cell centre, whatever its size is.
func _new_post() -> Node2D:
	if post_scene != null:
		return post_scene.instantiate() as Node2D
	if post_texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = post_texture
		sprite.centered = false
		sprite.offset = Vector2(-post_texture.get_width() * 0.5, -post_texture.get_height())
		return sprite
	var shape := Node2D.new()
	shape.draw.connect(func() -> void:
		shape.draw_colored_polygon(PackedVector2Array([
			Vector2(-5, 2), Vector2(-3, -54), Vector2(4, -54), Vector2(6, 2)]), _WOOD)
		shape.draw_colored_polygon(PackedVector2Array([
			Vector2(-18, -50), Vector2(18, -56), Vector2(18, -46), Vector2(-18, -40)]), _WOOD_DARK))
	return shape
