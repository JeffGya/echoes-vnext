class_name ThreadPalette
extends Resource
# Round 2 ramps (D-23). Hex values are not frozen; edit thread_palette.tres only.

const NEUTRAL: Array[Color] = [Color(0.25, 0.25, 0.25), Color(0.5, 0.5, 0.5), Color(0.75, 0.75, 0.75)]

@export var virtues: PackedStringArray
@export var tiers: PackedStringArray
@export var ramps: Dictionary  # "virtue/tier" -> PackedColorArray [shadow, mid, high]
@export var stops: Vector3
@export var outline_cut: Vector2
@export var outline_color: Color  # D-41a: one shared border
@export var cotton: PackedColorArray  # [shadow, mid, high] for rope, tie and tassel (grey masters)
@export var glass_tint_color: Color  # D-30
@export_range(0.0, 1.0) var glass_tint_opacity: float
@export_range(0.0, 1.0) var hole_ratio: float  # D-32, share of bead width


func ramp_for(virtue: String, tier: String) -> Dictionary:
	var key := "%s/%s" % [virtue, tier]
	if not ramps.has(key):
		push_error("ThreadPalette: unknown virtue/tier '%s'" % key)
		return { "shadow": NEUTRAL[0], "mid": NEUTRAL[1], "high": NEUTRAL[2] }
	var r: PackedColorArray = ramps[key]
	return { "shadow": r[0], "mid": r[1], "high": r[2] }
