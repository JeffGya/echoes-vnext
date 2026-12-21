# res://ui/components/LeftBehindLines.gd
# The left-behind lines of one Echo, as the snapshot sends them: finished text, at most two, in order.
class_name LeftBehindLines
extends VBoxContainer

## Text size as a share of the logical screen height (ShareSize). The values are set in LeftBehindLines.tscn.
@export var share := 0.0
@export var floor_px := 0.0
@export var cap_px := 0.0


func _ready() -> void:
	get_viewport().size_changed.connect(_apply_size)
	_apply_size()


## `lines` is `left_behind_lines`: [{ dir, text }]. An empty list hides the block.
func set_lines(lines: Array) -> void:
	for i in get_child_count():
		var label := get_child(i) as Label
		label.text = str((lines[i] as Dictionary).get("text", "")) if i < lines.size() else ""
		label.visible = not label.text.is_empty()
	visible = not lines.is_empty()
	if is_inside_tree():
		_apply_size()


func shown_lines() -> Array:
	var out: Array = []
	for c in get_children():
		if visible and (c as Label).visible:
			out.append((c as Label).text)
	return out


func _apply_size() -> void:
	var px := int(ShareSize.px({}, "left_behind_line", get_viewport_rect().size.y, share, floor_px, cap_px))
	for c in get_children():
		(c as Label).add_theme_font_size_override("font_size", px)
