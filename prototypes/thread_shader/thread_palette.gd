extends Resource
# Spike. No class_name on purpose, so the project class cache stays untouched.

@export var virtues: PackedStringArray
@export var tiers: PackedStringArray
@export var cotton: PackedColorArray
@export var ramps: Dictionary  # "virtue/tier" -> PackedColorArray [shadow, mid, highlight]
@export var stops: Vector3 = Vector3(0.12, 0.52, 0.90)
@export var outline_cut: Vector2 = Vector2(0.09, 0.15)
@export var outline_color: Color = Color("2B1608")
@export var tint_color: Color = Color8(190, 215, 225)
@export_range(0.0, 1.0) var tint_opacity: float = 0.22


func ramp(virtue: String, tier: String) -> PackedColorArray:
	return ramps["%s/%s" % [virtue, tier]]


func row_of(virtue: String, tier: String) -> int:
	return virtues.find(virtue) * tiers.size() + tiers.find(tier)


func make_palette_texture() -> ImageTexture:
	var img := Image.create(3, virtues.size() * tiers.size(), false, Image.FORMAT_RGBA8)
	for v in virtues:
		for t in tiers:
			var r := ramp(v, t)
			for i in 3:
				img.set_pixel(i, row_of(v, t), r[i])
	return ImageTexture.create_from_image(img)
