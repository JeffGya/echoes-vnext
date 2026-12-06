extends Node2D
# Two string holes, drawn in code as D-30 says. Values come from the parent bead.

@export var radius: float = 35.2
@export var squash: float = 0.45
@export var hole_color: Color = Color("120A04")
@export var top_y: float = -163.68
@export var bottom_y: float = 161.3
@export var x: float = -0.22


func _draw() -> void:
	for y in [top_y, bottom_y]:
		draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, squash))
		draw_circle(Vector2.ZERO, radius, hole_color, true)
