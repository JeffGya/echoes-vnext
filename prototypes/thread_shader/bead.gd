extends Node2D
# Spike bead. Values only: the node tree lives in bead.tscn. Built at 320 px bubble width;
# `size` scales the whole bead to the display width.

const MF := preload("res://prototypes/thread_shader/material_factory.gd")
const BALLS := {
	"ready": {
		"clean": preload("res://prototypes/thread_shader/art/ball_ready_clean.png"),
		"compromised": preload("res://prototypes/thread_shader/art/ball_ready_compromised.png"),
		"broken": preload("res://prototypes/thread_shader/art/ball_ready_broken.png"),
	},
	"loose": {
		"clean": preload("res://prototypes/thread_shader/art/ball_loose_clean.png"),
		"compromised": preload("res://prototypes/thread_shader/art/ball_loose_compromised.png"),
		"broken": preload("res://prototypes/thread_shader/art/ball_loose_broken.png"),
	},
	"undone": {
		"clean": preload("res://prototypes/thread_shader/art/ball_undone_clean.png"),
		"compromised": preload("res://prototypes/thread_shader/art/ball_undone_compromised.png"),
		"broken": preload("res://prototypes/thread_shader/art/ball_undone_broken.png"),
	},
}
const BUILD_WIDTH := 320.0
const READY_BALL_POS := Vector2(-0.43, -1.73)
const TIE_GAP := 22.4

@export_enum("ready", "loose", "undone", "empty") var state: String = "ready"
@export var virtue: String = "wisdom"
@export_enum("clean", "compromised", "broken") var tier: String = "clean"
@export_enum("b1", "b2", "b3") var mode: String = "b1"
@export var size: float = 96.0
@export var tilt_degrees: float = 0.0
@export var layered: bool = false
@export var holes_as_sprites: bool = false
@export var tint_opacity_override: float = -1.0

@onready var _ball: Sprite2D = $Ball
@onready var _shell: Node2D = $Shell
@onready var _tint: Sprite2D = $Shell/Tint
@onready var _outline: Sprite2D = $Shell/Outline
@onready var _glass: Sprite2D = $Shell/Glass
@onready var _holes: Node2D = $Shell/Holes
@onready var _rope_top: Sprite2D = $Shell/RopeTop
@onready var _rope_bot: Sprite2D = $Shell/RopeBottom
@onready var _ties: Node2D = $Ties


func _ready() -> void:
	apply()


func apply() -> void:
	scale = Vector2.ONE * size / BUILD_WIDTH
	var pal: Resource = MF.PALETTE
	_tint.modulate = Color(pal.tint_color, pal.tint_opacity if tint_opacity_override < 0.0 else tint_opacity_override)
	_outline.material = MF.identity()
	_glass.material = MF.identity()
	_rope_top.material = MF.cotton()
	_rope_bot.material = MF.cotton()
	for tie in _ties.get_children():
		tie.material = MF.cotton()
	_shell.rotation_degrees = tilt_degrees
	_holes.visible = not holes_as_sprites
	$Shell/HoleTopSprite.visible = holes_as_sprites
	$Shell/HoleBottomSprite.visible = holes_as_sprites
	var has_ball := state != "empty"
	_ball.visible = has_ball
	_shell.visible = state == "ready" or state == "empty"
	_ties.visible = state == "loose" or state == "undone"
	if has_ball:
		_ball.texture = BALLS[state][tier]
		_ball.position = READY_BALL_POS if state == "ready" else Vector2.ZERO
		MF.apply_ball(_ball, mode, virtue, tier)
	if _ties.visible:
		var half: float = _ball.texture.get_height() * 0.5 + TIE_GAP
		_ties.get_child(0).position.y = -half
		_ties.get_child(1).position.y = half
	_apply_layers()


func _apply_layers() -> void:
	var z := {_ties: 0, _ball: 1, _tint: 2, _outline: 3, _glass: 4, _holes: 5, $Shell/HoleTopSprite: 5, $Shell/HoleBottomSprite: 5, _rope_top: 6, _rope_bot: 6}
	for node in z:
		node.z_index = z[node] if layered else 0
