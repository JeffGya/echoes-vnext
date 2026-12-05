extends Node2D
# Spike. 10 virtues (columns) x 6 states (rows). Builds beads in code because 60 hand-placed
# instances in a .tscn add nothing to the test: a deviation from ui/AGENTS.md, spike only.

const BEAD := preload("res://prototypes/thread_shader/bead.tscn")
const ROWS := [
	["ready", "clean"], ["ready", "compromised"], ["ready", "broken"],
	["loose", "clean"], ["undone", "clean"], ["empty", "clean"],
]
const VIRTUES := ["courage", "wisdom", "leadership", "acceptance", "humility", "forgiveness",
	"truth", "generosity", "compassion", "empathy"]

@export var size: float = 32.0
@export_enum("b1", "b2", "b3") var mode: String = "b1"
@export var layered: bool = false
@export var holes_sprites: bool = false
@export var tilt_degrees: float = 0.0
@export var pitch_x: float = 1.1
@export var pitch_y: float = 1.14


func _ready() -> void:
	for r in ROWS.size():
		for c in VIRTUES.size():
			var b := BEAD.instantiate()
			b.state = ROWS[r][0]
			b.tier = ROWS[r][1]
			b.virtue = VIRTUES[c]
			b.size = size
			b.mode = mode
			b.layered = layered
			b.holes_as_sprites = holes_sprites
			b.tilt_degrees = tilt_degrees
			b.position = Vector2((c + 0.5) * size * pitch_x, (r + 0.5) * size * pitch_y)
			add_child(b)
