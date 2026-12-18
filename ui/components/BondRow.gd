# res://ui/components/BondRow.gd
# One bond row: the partner's name tag, a "Left behind" chip when the row says so, and the tier bar.
# Used by the party screen (side by side) and the Echo popover (stacked). Values only; structure is in BondRow.tscn.
class_name BondRow
extends BoxContainer

const _STACKED_TAG_SIZE := Vector2(112, 28)

@onready var _tag: Panel = %BondNameTag
@onready var _name_label: Label = %BondEchoNameLabel
@onready var _left_behind: PanelContainer = %LeftBehindChip
@onready var _bar: Control = %BondTierBar


## `entry` is one bond row of the snapshot: { name, tier, left_behind? }.
func set_entry(entry: Dictionary) -> void:
	_name_label.text = str(entry.get("name", ""))
	_fit_stacked_tag()
	_left_behind.visible = bool(entry.get("left_behind", false))
	var tier := int(entry.get("tier", 0))
	var base := _tag.get_theme_stylebox("panel") as StyleBoxFlat
	if base != null:
		var style := base.duplicate() as StyleBoxFlat
		if tier >= 2:
			style.bg_color = Color(0.1, 0.55, 0.22, 1.0)
		elif tier <= -2:
			style.bg_color = Color(0.65, 0.12, 0.1, 1.0)
		else:
			style.bg_color = Color(0.38, 0.38, 0.38, 1.0)
		_tag.add_theme_stylebox_override("panel", style)
	_bar.call("set_tier", tier)


## Stacked: name above the bar, for a narrow host. Side by side: the party screen's layout.
func set_stacked(stacked: bool) -> void:
	vertical = stacked
	_tag.custom_minimum_size = _STACKED_TAG_SIZE if stacked else Vector2.ZERO
	_tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if stacked else Control.SIZE_EXPAND_FILL
	_fit_stacked_tag()


## The stacked tag is a plain Panel, so it does not grow with its label: a long name widens it here (8 each side).
func _fit_stacked_tag() -> void:
	if vertical:
		_tag.custom_minimum_size.x = maxf(_STACKED_TAG_SIZE.x, _name_label.get_minimum_size().x + 16.0)


func name_text() -> String:
	return _name_label.text


func tier_name() -> String:
	return str((_bar.get("tier_name_label") as Label).text)


func left_behind_shown() -> bool:
	return _left_behind.visible
