class_name TopLeftVignette
extends TextureRect
## A soft dark corner behind outlined text at the top left of a board screen. Shared by the path screen and the combat turn order.
## Size is a share of the logical screen height with a floor and a cap (ShareSize). `<token>_strength` scales the alpha (1.0 when the key is missing).


func fit(pres: Dictionary, token: String, logical_height: float, width_spec: Vector3, height_spec: Vector3) -> void:
	offset_left = 0.0
	offset_top = 0.0
	offset_right = ShareSize.px(pres, token + "_w", logical_height, width_spec.x, width_spec.y, width_spec.z)
	offset_bottom = ShareSize.px(pres, token + "_h", logical_height, height_spec.x, height_spec.y, height_spec.z)
	var strength: Variant = pres.get(token + "_strength", 1.0)
	self_modulate.a = clampf(float(strength) if strength is int or strength is float else 1.0, 0.0, 1.0)
