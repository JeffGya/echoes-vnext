extends Node2D
# Spike. Lays out the vertical Thread string from the preview page numbers:
# panel 0.8 size, Ready pitch bubble height + 0.1 size, Loose pitch 1.25 size.

@export var size: float = 32.0
@export_enum("b1", "b2", "b3") var mode: String = "b1"
@export var layered: bool = false
@export var tilt_degrees: float = 0.0
@export var holes_sprites: bool = false

const BUILD_WIDTH := 320.0
const BUBBLE_H := 797.0 / 740.0
const TASSEL_H := 1048.0 / 740.0

@onready var _beads: Array = $Beads.get_children()
@onready var _rope: Sprite2D = $Rope
@onready var _tassel: Sprite2D = $Tassel
@onready var _panel: ColorRect = $Panel


func _ready() -> void:
	var MF := preload("res://prototypes/thread_shader/material_factory.gd")
	var panel_h := 0.8 * size
	_panel.position = Vector2(-1.3 * size, 0.0)
	_panel.size = Vector2(2.6 * size, panel_h)
	var y := panel_h
	for bead in _beads:
		bead.size = size
		bead.mode = mode
		bead.layered = layered
		bead.holes_as_sprites = holes_sprites
		bead.tilt_degrees = tilt_degrees if bead.state == "ready" or bead.state == "empty" else 0.0
		var pitch: float = 1.25 * size if bead.state == "loose" else BUBBLE_H * size + 0.1 * size
		bead.position = Vector2(0.0, y + pitch * 0.5)
		bead.apply()
		y += pitch
	var tassel_top := y - 0.04 * size
	var tassel_h := TASSEL_H * size
	_tassel.material = MF.cotton()
	_tassel.scale = Vector2.ONE * size / BUILD_WIDTH
	_tassel.position = Vector2(0.0, tassel_top + tassel_h * 0.5)
	_tassel.z_index = 7 if layered else 0
	var rope_len := tassel_top + 0.1 * tassel_h - panel_h
	_rope.material = MF.cotton()
	_rope.scale = Vector2.ONE * size / BUILD_WIDTH
	_rope.position = Vector2(0.0, panel_h)
	_rope.region_rect = Rect2(0.0, 0.0, 67.0, rope_len * BUILD_WIDTH / size)
	_rope.z_index = 0
	_rope.offset = Vector2(-33.5, 0.0)
