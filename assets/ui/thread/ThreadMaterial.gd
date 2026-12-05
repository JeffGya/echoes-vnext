class_name ThreadMaterial
extends RefCounted
# B2 (D-32): one shared ShaderMaterial, colours per node as instance uniforms. GL Compatibility.
# Fallback if a phone fails the instance-uniform path: B1, one material per virtue/tier (not built).

const _SHADER := preload("res://assets/ui/thread/gradient_map.gdshader")
const _PALETTE := preload("res://assets/ui/thread/thread_palette.tres")

static var _shared: ShaderMaterial


static func palette() -> ThreadPalette:
	return _PALETTE


static func shared() -> ShaderMaterial:
	if _shared == null:
		_shared = ShaderMaterial.new()
		_shared.shader = _SHADER
		_shared.set_shader_parameter("stops", _PALETTE.stops)
		_shared.set_shader_parameter("cut", _PALETTE.outline_cut)
		_shared.set_shader_parameter("outline_col", _PALETTE.outline_color)
	return _shared


## Sets the shared material and this virtue/tier ramp on one ball node.
static func apply(node: CanvasItem, virtue: String, tier: String) -> void:
	var r: Dictionary = _PALETTE.ramp_for(virtue, tier)
	node.material = shared()
	node.set_instance_shader_parameter("shadow_col", r["shadow"])
	node.set_instance_shader_parameter("mid_col", r["mid"])
	node.set_instance_shader_parameter("high_col", r["high"])


## Same shared material, cotton ramp, for the rope, ties and tassel masters.
static func apply_cotton(node: CanvasItem) -> void:
	node.material = shared()
	node.set_instance_shader_parameter("shadow_col", _PALETTE.cotton[0])
	node.set_instance_shader_parameter("mid_col", _PALETTE.cotton[1])
	node.set_instance_shader_parameter("high_col", _PALETTE.cotton[2])
