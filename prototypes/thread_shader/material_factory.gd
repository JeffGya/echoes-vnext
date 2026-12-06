extends RefCounted
# Spike. Builds the ball materials for the three strategies. Code, not .tres: see report.

const B1 := preload("res://prototypes/thread_shader/gradient_map_b1.gdshader")
const B2 := preload("res://prototypes/thread_shader/gradient_map_b2.gdshader")
const B3 := preload("res://prototypes/thread_shader/gradient_map_b3.gdshader")
const PALETTE := preload("res://prototypes/thread_shader/thread_palette_round2.tres")

static var _b1: Dictionary = {}
static var _b2: ShaderMaterial
static var _b3: ShaderMaterial
static var _identity: ShaderMaterial
static var _cotton: ShaderMaterial
static var _tex: ImageTexture


static func _common(m: ShaderMaterial) -> ShaderMaterial:
	m.set_shader_parameter("stops", PALETTE.stops)
	m.set_shader_parameter("cut", PALETTE.outline_cut)
	m.set_shader_parameter("outline_col", PALETTE.outline_color)
	return m


static func ball_b1(virtue: String, tier: String) -> ShaderMaterial:
	var key := "%s/%s" % [virtue, tier]
	if not _b1.has(key):
		var m := _common(ShaderMaterial.new())
		m.shader = B1
		var r := PALETTE.ramp(virtue, tier)
		m.set_shader_parameter("shadow_col", r[0])
		m.set_shader_parameter("mid_col", r[1])
		m.set_shader_parameter("high_col", r[2])
		_b1[key] = m
	return _b1[key]


static func ball_b2() -> ShaderMaterial:
	if _b2 == null:
		_b2 = _common(ShaderMaterial.new())
		_b2.shader = B2
	return _b2


static func ball_b3() -> ShaderMaterial:
	if _b3 == null:
		_b3 = _common(ShaderMaterial.new())
		_b3.shader = B3
		_tex = PALETTE.make_palette_texture()
		_b3.set_shader_parameter("palette", _tex)
		_b3.set_shader_parameter("rows", float(PALETTE.virtues.size() * PALETTE.tiers.size()))
	return _b3


static func identity() -> ShaderMaterial:
	if _identity == null:
		_identity = _common(ShaderMaterial.new())
		_identity.shader = B1
		_identity.set_shader_parameter("identity", true)
	return _identity


static func cotton() -> ShaderMaterial:
	if _cotton == null:
		_cotton = _common(ShaderMaterial.new())
		_cotton.shader = B1
		_cotton.set_shader_parameter("shadow_col", PALETTE.cotton[0])
		_cotton.set_shader_parameter("mid_col", PALETTE.cotton[1])
		_cotton.set_shader_parameter("high_col", PALETTE.cotton[2])
	return _cotton


## Applies the colours of one virtue x tier to a ball sprite with the chosen mode.
static func apply_ball(sprite: Sprite2D, mode: String, virtue: String, tier: String) -> void:
	match mode:
		"b1":
			sprite.material = ball_b1(virtue, tier)
			sprite.self_modulate = Color.WHITE
		"b2":
			sprite.material = ball_b2()
			var r := PALETTE.ramp(virtue, tier)
			sprite.set_instance_shader_parameter("shadow_col", r[0])
			sprite.set_instance_shader_parameter("mid_col", r[1])
			sprite.set_instance_shader_parameter("high_col", r[2])
			sprite.self_modulate = Color.WHITE
		"b3":
			sprite.material = ball_b3()
			sprite.self_modulate = Color(PALETTE.row_of(virtue, tier) / 255.0, 1.0, 1.0, 1.0)
