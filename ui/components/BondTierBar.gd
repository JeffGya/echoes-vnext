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
const PULSE_SECONDS := 0.6
const _PULSE_GROW := 0.45
const _PULSE_GLOW := Color(0.831, 0.686, 0.216, 1.0)
const _PULSE_OUTLINE := 6.0

## Pulses played since this bar was made: the one count a test can read.
var pulses_played := 0
var _pulse: Tween = null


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
	clear_crossing()
	for i in range(11):
		var cell := find_child(_CELL_NAMES[i], true, false) as Control
		if cell == null:
			continue
		cell.pivot_offset = cell.custom_minimum_size * 0.5
		cell.modulate = Color(1.0, 1.0, 1.0, _ACTIVE_ALPHA if i == active_idx else _DIM_ALPHA)
		cell.scale = _ACTIVE_SCALE if i == active_idx else _DEFAULT_SCALE
	if tier_name_label != null:
		tier_name_label.text = tier_name


## Compact: smaller cells and no tier word (the caller shows the word beside the name). The party screen keeps the full bar.
func set_compact(compact: bool) -> void:
	_size_cells(_COMPACT_CELL if compact else _FULL_CELL, compact)
	custom_minimum_size.y = 0.0 if compact else _FULL_MIN_HEIGHT
	tier_name_label.visible = not compact


## Full-size cells in the trimmed font: a 26 px bar about 26 px high (mockup .bt), for rows that carry the word elsewhere.
func set_trimmed() -> void:
	_size_cells(_FULL_CELL, true)


func _size_cells(cell_px: int, trimmed: bool) -> void:
	for n in _CELL_NAMES:
		var cell := find_child(n, true, false) as Label
		if cell != null:
			cell.custom_minimum_size = Vector2(cell_px, cell_px)
			cell.add_theme_font_size_override("font_size", cell_px)
			if trimmed:
				cell.add_theme_font_override("font", compact_font)
			else:
				cell.remove_theme_font_override("font")


## The bar shows no word of its own (and drops the 48 floor the word needs) when the row above it names the tiers. Full-size bar only.
func set_word_visible(shown: bool) -> void:
	tier_name_label.visible = shown
	custom_minimum_size.y = _FULL_MIN_HEIGHT if shown else 0.0


## A tier was crossed: the active step pulses once (grows, with a gold glow). Reduced motion: no tween, a static ink ring
## stays on the step instead. The ring is a shape and holds 3:1 on parchment, so the cue is not gold alone (D-64).
func mark_crossing(reduced: bool) -> void:
	var cell := _active_cell()
	if cell == null:
		return
	clear_crossing()
	if reduced:
		(cell.get_node("Ring") as Control).visible = true
		return
	pulses_played += 1
	# TODO(audio): sfx.bond.crossing (D-64) plays here once an audio hook exists.
	cell.add_theme_color_override("font_outline_color", _PULSE_GLOW)
	_pulse = create_tween()
	_pulse.tween_method(_pulse_step.bind(cell), 0.0, 1.0, PULSE_SECONDS)
	_pulse.finished.connect(clear_crossing, CONNECT_ONE_SHOT)


func clear_crossing() -> void:
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_pulse = null
	for n in _CELL_NAMES:
		var cell := find_child(n, true, false) as Control
		if cell == null:
			continue
		cell.remove_theme_color_override("font_outline_color")
		cell.remove_theme_constant_override("outline_size")
		var ring := cell.get_node_or_null("Ring") as Control
		if ring != null:
			ring.visible = false
		if cell.scale != _DEFAULT_SCALE and cell != _active_cell():
			cell.scale = _DEFAULT_SCALE
	var active := _active_cell()
	if active != null:
		active.scale = _ACTIVE_SCALE


func is_pulsing() -> bool:
	return _pulse != null and _pulse.is_valid() and _pulse.is_running()


func ring_shown() -> bool:
	var cell := _active_cell()
	return cell != null and (cell.get_node("Ring") as Control).visible


func _active_cell() -> Control:
	return find_child(_CELL_NAMES[clampi(_pending_tier + 5, 0, 10)], true, false) as Control


func _pulse_step(t: float, cell: Control) -> void:
	var k := sin(PI * t)
	cell.scale = _ACTIVE_SCALE + Vector2.ONE * (_PULSE_GROW * k)
	cell.add_theme_constant_override("outline_size", roundi(_PULSE_OUTLINE * k))
