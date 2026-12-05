extends Node2D
# Spike. A column of N Ready beads (virtue and tier cycle), no rope. Code-built: bench only.

const BEAD := preload("res://prototypes/thread_shader/bead.tscn")
const VIRTUES := ["courage", "wisdom", "leadership", "acceptance", "humility", "forgiveness",
	"truth", "generosity", "compassion", "empathy"]
const TIERS := ["clean", "compromised", "broken"]

@export var size: float = 32.0
@export_enum("b1", "b2", "b3") var mode: String = "b1"
@export var layered: bool = false
@export var holes_sprites: bool = false
@export var count: int = 30


func _ready() -> void:
	for i in count:
		var b := BEAD.instantiate()
		b.state = "ready"
		b.virtue = VIRTUES[i % 10]
		b.tier = TIERS[(i / 10) % 3]
		b.size = size
		b.mode = mode
		b.layered = layered
		b.holes_as_sprites = holes_sprites
		b.position = Vector2(0.0, (i + 0.5) * size * 1.14)
		add_child(b)
