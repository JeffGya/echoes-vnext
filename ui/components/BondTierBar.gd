# res://ui/components/BondTierBar.gd
# BOND-001: Visual tier bar showing the 11-step bond strength scale.
# Structure is fully authored in BondTierBar.tscn.
# This script only updates visibility (modulate) and the tier name label.
#
# Cell names (left to right): Cell_N5 .. Cell_0 .. Cell_P5
# Tier int range: -5 .. 0 .. +5
# Default state: tier 0, centre cell active. The tier word is never kept here: the caller passes the row's tier_name.

extends Control

## The cell font with its line trimmed: a 20 px diamond makes a 32 px line, the compact cell is 20 (mockup .bt.sm).
@export var compact_font: Font

@onready var tier_name_label: Label = %TierNameLabel
var _pending_tier: int = 0
var _pending_name: String = ""

const _CELL_NAMES: Array = [
	"Cell_N5", "Cell_N4", "Cell_N3", "Cell_N2", "Cell_N1",
	"Cell_0",
	"Cell_P1", "Cell_P2", "Cell_P3", "Cell_P4", "Cell_P5",
]

const _DIM_ALPHA: float = 0.28
const _ACTIVE_ALPHA: float = 1.0
const _ACTIVE_SCALE: Vector2 = Vector2(1.1, 1.1)
const _DEFAULT_SCALE: Vector2 = Vector2.ONE
const _FULL_CELL := 26
const _COMPACT_CELL := 20
const _FULL_MIN_HEIGHT := 48.0


func _ready() -> void:
	set_tier(_pending_tier, _pending_name)


## Sets the active tier and updates all cell modulate values + the tier name label.
## tier must be in range -5..+5. `tier_name` is the word from the bond row (BondService.get_tier_name).
func set_tier(tier: int, tier_name: String = "") -> void:
	_pending_tier = tier
	_pending_name = tier_name
	if not is_node_ready():
		return
	var active_idx: int = clampi(tier + 5, 0, 10)
	for i in range(11):
		var cell := find_child(_CELL_NAMES[i], true, false) as Control
		if cell == null:
			continue
		cell.modulate = Color(1.0, 1.0, 1.0, _ACTIVE_ALPHA if i == active_idx else _DIM_ALPHA)
		cell.scale = _ACTIVE_SCALE if i == active_idx else _DEFAULT_SCALE
	if tier_name_label != null:
		tier_name_label.text = tier_name


## Compact: smaller cells and no tier word (the caller shows the word beside the name). The party screen keeps the full bar.
func set_compact(compact: bool) -> void:
	var cell_px := _COMPACT_CELL if compact else _FULL_CELL
	for n in _CELL_NAMES:
		var cell := find_child(n, true, false) as Label
		if cell != null:
			cell.custom_minimum_size = Vector2(cell_px, cell_px)
			cell.add_theme_font_size_override("font_size", cell_px)
			if compact:
				cell.add_theme_font_override("font", compact_font)
			else:
				cell.remove_theme_font_override("font")
	custom_minimum_size.y = 0.0 if compact else _FULL_MIN_HEIGHT
	tier_name_label.visible = not compact
