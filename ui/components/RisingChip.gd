# res://ui/components/RisingChip.gd
# A small parchment chip that rises once and fades (mockup v4 floatChip): the coin cost of a rescue and the "Fear" tag.
# In reduced motion it is placed still and stays until stop(). It never takes input.

class_name RisingChip
extends PanelContainer

@onready var _icon: TextureRect = %ChipIcon
@onready var _arrow: Control = %ChipArrow
@onready var _label: Label = %ChipLabel

var _tween: Tween
var _from := Vector2.ZERO
var _p: Dictionary = {}
var _rise := 0.0


## Words and sizes. Returns the chip's size, so the caller can place it.
func fill(text: String, show_icon: bool, show_arrow: bool, p: Dictionary, logical_height: float) -> Vector2:
	stop()
	_p = p
	var icon := ShareSize.px(p, "bond_answer_chip_icon", logical_height, 0.025, 15.0, 26.0)
	_icon.visible = show_icon
	_icon.custom_minimum_size = Vector2(icon, icon)
	_arrow.visible = show_arrow
	_arrow.custom_minimum_size = Vector2(icon, icon)
	(_arrow.get_child(0) as Control).pivot_offset = Vector2(icon, icon) * 0.5
	_label.text = text
	_label.accessibility_name = ""
	_label.add_theme_font_size_override("font_size", int(ShareSize.px(p, "bond_answer_chip_text", logical_height, 0.0208, 14.0, 20.0)))
	reset_size()
	_rise = ShareSize.px(p, "bond_answer_rise", logical_height, 0.0611, 33.0, 66.0)
	size = get_combined_minimum_size()
	return size


## What a screen reader says instead of the shown text. Only the label carries it, so it is spoken once.
func set_spoken(spoken: String) -> void:
	_label.accessibility_name = "" if spoken == _label.text else spoken


func place_still(at: Vector2) -> void:
	position = at
	modulate.a = 1.0
	visible = true


## Starts at `at` (top-left, parent space) and rises.
func rise(at: Vector2) -> void:
	_from = at
	place_still(at)
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_method(_step, 0.0, 1.0, StopMarkMotion.pres(_p, "bond_answer_chip_seconds", 1.8))
	_tween.tween_callback(stop)


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false
	modulate.a = 0.0


## `t` is the share of the chip's time. Ease-out, then the mockup's keyframes: two middle heights, fade in, fade out.
func _step(t: float) -> void:
	var q := sin(t * PI * 0.5)
	var k1 := StopMarkMotion.pres(_p, "bond_answer_fade_in_share", 0.2)
	var k2 := StopMarkMotion.pres(_p, "bond_answer_fade_out_from_share", 0.7)
	var y1 := StopMarkMotion.pres(_p, "bond_answer_rise_first_share", 0.1818)
	var y2 := StopMarkMotion.pres(_p, "bond_answer_rise_second_share", 0.6818)
	var up: float
	if q < k1:
		up = lerpf(0.0, y1, q / k1)
		modulate.a = q / k1
	elif q < k2:
		up = lerpf(y1, y2, (q - k1) / (k2 - k1))
		modulate.a = 1.0
	else:
		up = lerpf(y2, 1.0, (q - k2) / (1.0 - k2))
		modulate.a = 1.0 - (q - k2) / (1.0 - k2)
	position = _from - Vector2(0.0, up * _rise)
