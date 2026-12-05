extends Node2D
# Spike. Loose and Ready beads of one cell at the same spot. `phase` 0..1 is the fade; the
# bench holds it at 0.5 to measure the worst case (both drawn, both translucent).

@export var size: float = 96.0
@export_enum("b1", "b2", "b3") var mode: String = "b1"
@export var phase: float = 0.5
@export var single: bool = false

@onready var _loose: Node2D = $Loose
@onready var _ready_bead: Node2D = $Ready


func _ready() -> void:
	for b in [_loose, _ready_bead]:
		b.size = size
		b.mode = mode
		b.apply()
	_loose.modulate.a = 1.0 - phase
	_ready_bead.modulate.a = phase
	_loose.visible = not single
	if single:
		_ready_bead.modulate.a = 1.0
