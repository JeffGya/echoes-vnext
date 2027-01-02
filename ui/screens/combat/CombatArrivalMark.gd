extends Node2D
## One cell where an enemy comes at the end of this round: warm light with dust. "courage" dust
## turns, "wisdom" dust rises. The shapes are drawn once; only their transforms move.

const _LIGHT := Color(0.97, 0.83, 0.54, 0.34)
const _DUST := Color(0.96, 0.90, 0.78, 0.75)
const _TURN_SPEED := 2.2
const _RISE_SECONDS := 1.6
const _BLOW_SECONDS := 0.45

var _dust := Node2D.new()
var _spin := Node2D.new()
var _rises := false
var _time := 0.0


func setup(board: TileMapLayer, cell: Vector2i, style: String) -> void:
	var centre := board.map_to_local(cell)
	var shape := BoardAreaMarks.diamond(board, cell)
	var light := Node2D.new()
	light.draw.connect(func() -> void: light.draw_colored_polygon(shape, _LIGHT))
	add_child(light)
	_rises = style == "wisdom"
	_dust.position = centre
	add_child(_dust)
	if _rises:
		_dust.add_child(_spin)
		_spin.draw.connect(func() -> void:
			for i in range(6):
				var at := Vector2.from_angle(i * 2.1) * Vector2(24, 11)
				_spin.draw_circle(at + Vector2(0, -i * 2.0), 2.6, _DUST))
	else:
		# The squash keeps the turn in the plane of the ground.
		_dust.scale = Vector2(1.0, 0.5)
		_dust.add_child(_spin)
		_spin.draw.connect(func() -> void:
			for i in range(3):
				_spin.draw_arc(Vector2.ZERO, 22.0, i * TAU / 3.0, i * TAU / 3.0 + 1.4, 10, _DUST, 3.0, true))
	set_process(not StopMarkMotion.reduced)


func _process(delta: float) -> void:
	_time += delta
	if _rises:
		var step := fmod(_time / _RISE_SECONDS, 1.0)
		_spin.position.y = -18.0 * step
		_spin.modulate.a = 1.0 - step
	else:
		_spin.rotation = _time * _TURN_SPEED


## The enemy is here: the dust flies out and the mark goes.
func blow_apart() -> void:
	if StopMarkMotion.reduced:
		queue_free()
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_dust, "scale", _dust.scale * 1.8, _BLOW_SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, _BLOW_SECONDS)
	tween.chain().tween_callback(queue_free)
