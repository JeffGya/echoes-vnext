extends Node2D
# Spike. 100 sprites of ONE texture in a 10x10 grid. `mode` picks what differs per sprite:
# plain (nothing) | nomat (no material) | mod (self_modulate) | b1 (30 materials) | b2 (instance uniform) | b3 (shared + row in self_modulate)
# | b1sorted (30 materials, sprites sorted by material) | mixed (alternate material A / default)

const MF := preload("res://prototypes/thread_shader/material_factory.gd")
@export var mode: String = "plain"
var size: float = 0.0
var layered: bool = false


func _ready() -> void:
	var tex: Texture2D = load("res://prototypes/thread_shader/art/ball_ready_clean.png")
	for i in 100:
		var s := Sprite2D.new()
		s.texture = tex
		s.scale = Vector2.ONE * 0.12
		s.position = Vector2((i % 10) * 36.0, (i / 10) * 34.0)
		var v: String = MF.PALETTE.virtues[i % 10]
		var t: String = MF.PALETTE.tiers[(i / 10) % 3]
		match mode:
			"plain":
				s.material = MF.ball_b1("wisdom", "clean")
			"nomat":
				pass
			"mod":
				s.material = MF.ball_b1("wisdom", "clean")
				s.self_modulate = Color(1, 1, 1, 1.0 - (i % 7) * 0.05)
			"b1":
				MF.apply_ball(s, "b1", v, t)
			"b2":
				MF.apply_ball(s, "b2", v, t)
			"b1sorted":
				MF.apply_ball(s, "b1", MF.PALETTE.virtues[i / 10], "clean")
			"b2sorted":
				MF.apply_ball(s, "b2", MF.PALETTE.virtues[i / 10], "clean")
			"alt", "altz":
				s.texture = load("res://prototypes/thread_shader/art/ball_ready_%s.png" % ["clean", "broken"][i % 2])
				s.material = MF.ball_b1("wisdom", "clean")
				if mode == "altz":
					s.z_index = i % 2
			"b3":
				MF.apply_ball(s, "b3", v, t)
			"mixed":
				if i % 2 == 0:
					s.material = MF.ball_b1("wisdom", "clean")
		add_child(s)
