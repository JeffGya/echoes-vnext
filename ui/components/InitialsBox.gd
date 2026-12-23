# res://ui/components/InitialsBox.gd
# The dark square with an Echo's two initials. Structure is in InitialsBox.tscn.
class_name InitialsBox
extends ColorRect

@onready var _label: Label = %InitialsBoxLabel


func set_for(echo_name: String) -> void:
	_label.text = echo_name.substr(0, 2).to_upper()


func fit(side: float, font_px: int) -> void:
	custom_minimum_size = Vector2(side, side)
	_label.add_theme_font_size_override("font_size", font_px)


func initials() -> String:
	return _label.text
