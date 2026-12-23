class_name EchoToken
extends PanelContainer
## The round name token on a Resolve Echo row: the first letter of the name on a tinted circle.

## Rows are filled before they enter the tree, so the label is read by path, not @onready.


func set_echo(echo_name: String, tint: Color) -> void:
	(get_node("TokenLabel") as Label).text = echo_name.left(1).to_upper() if not echo_name.is_empty() else "?"
	self_modulate = tint


## Side in px, a share of the logical height with floor and cap (the caller picks the numbers).
func set_side_px(px: float) -> void:
	custom_minimum_size = Vector2(px, px)
