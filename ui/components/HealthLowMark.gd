class_name HealthLowMark
extends Control
## The low-Health mark (V2-PROG-017, mockup v1, HM-01): two solid marks that point down. A code-drawn placeholder.
## It takes the colours of the number on the bar (theme type "HealthBarValue").

## The mark in a 20 by 20 box.
const _MARK := [
	[Vector2(2, 1), Vector2(10, 6), Vector2(18, 1), Vector2(18, 6), Vector2(10, 11), Vector2(2, 6)],
	[Vector2(2, 9), Vector2(10, 14), Vector2(18, 9), Vector2(18, 14), Vector2(10, 19), Vector2(2, 14)],
]


func _draw() -> void:
	var s := size.x / 20.0
	var fill_colour := get_theme_color(&"font_color", &"HealthBarValue")
	var ink := get_theme_color(&"font_outline_color", &"HealthBarValue")
	for shape: Array in _MARK:
		var points := PackedVector2Array()
		for p: Vector2 in shape:
			points.append(p * s)
		var ring := points.duplicate()
		ring.append(points[0])
		draw_polyline(ring, ink, 2.4 * s, true)
		draw_colored_polygon(points, fill_colour)
