# res://ui/components/ButtonPairIcon.gd
# A child of a Button: draws the icon beside the word, so icon and word are centred together (D-162).
# The Button keeps a blank placeholder icon of the same size, so it keeps the icon's room and its own size.
# A Button centres its word in the room right of its icon; the slack on the left is where this icon goes.
class_name ButtonPairIcon
extends TextureRect

@onready var _button := get_parent() as Button


func _ready() -> void:
	_button.draw.connect(follow)
	follow()


## Shows while the button holds an icon, immediately left of the word, in the button's icon colour.
func follow() -> void:
	visible = _button.icon != null
	if not visible:
		return
	var width := float(_button.get_theme_constant("icon_max_width"))
	var sep := float(_button.get_theme_constant("h_separation"))
	var word := _button.get_theme_font("font").get_string_size(_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _button.get_theme_font_size("font_size")).x
	size = Vector2(width, width)
	position = Vector2(floorf((_button.size.x - width - sep - word) * 0.5), floorf((_button.size.y - width) * 0.5))
	self_modulate = _button.get_theme_color("icon_disabled_color" if _button.disabled else "icon_normal_color")
