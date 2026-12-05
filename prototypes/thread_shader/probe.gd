extends Node2D
# Spike probe for the colour match test. Three balls drawn 1:1 (scale 1, NEAREST), plus the bubble
# (outline cut). Run with x=0 y=0 filter=nearest, then compare pixels in Python.

const MF := preload("res://prototypes/thread_shader/material_factory.gd")
const NOHINT := preload("res://prototypes/thread_shader/gradient_map_b1_nohint.gdshader")
const CELLS := [["wisdom", "clean"], ["forgiveness", "compromised"], ["humility", "broken"]]

@export var mode: String = "b1"
var size: float = 0.0
var layered: bool = false


func _ready() -> void:
	for i in CELLS.size():
		var s := Sprite2D.new()
		s.centered = false
		s.texture = load("res://prototypes/thread_shader/art/ball_ready_%s.png" % CELLS[i][1])
		s.position = Vector2(10 + i * 300, 10)
		add_child(s)
		if mode == "b1h":
			var m := ShaderMaterial.new()
			m.shader = NOHINT
			var r: PackedColorArray = MF.PALETTE.ramp(CELLS[i][0], CELLS[i][1])
			m.set_shader_parameter("shadow_col", r[0])
			m.set_shader_parameter("mid_col", r[1])
			m.set_shader_parameter("high_col", r[2])
			m.set_shader_parameter("outline_col", MF.PALETTE.outline_color)
			s.material = m
		else:
			MF.apply_ball(s, mode, CELLS[i][0], CELLS[i][1])
	var b := Sprite2D.new()
	b.centered = false
	b.texture = load("res://prototypes/thread_shader/art/bubble.png")
	b.position = Vector2(10, 300)
	b.material = MF.identity()
	add_child(b)
