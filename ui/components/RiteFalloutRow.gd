# res://ui/components/RiteFalloutRow.gd
# One other Echo in the rite preview: initials, name, bond level word, what could happen. Values only.
class_name RiteFalloutRow
extends PanelContainer

@onready var _initials: InitialsBox = %RowInitials
@onready var _text: BoxContainer = %RowText
@onready var _name: Label = %RowName
@onready var _tier: Label = %RowTier
@onready var _effect: Label = %RowEffect


## `row` is one row of data.fallout_preview: { name, tier_name, bond_type, effect_text }. An Echo not yet met has no tier keys (D-190).
func set_row(row: Dictionary) -> void:
	_name.text = str(row.get("name", ""))
	_initials.set_for(_name.text)
	_tier.text = str(row.get("tier_name", ""))
	_tier.add_theme_color_override("font_color", BondRow.word_colour(str(row.get("bond_type", ""))))
	_effect.text = str(row.get("effect_text", ""))


func set_fonts(name_px: int, text_px: int, side: float) -> void:
	_name.add_theme_font_size_override("font_size", name_px)
	_tier.add_theme_font_size_override("font_size", text_px)
	_effect.add_theme_font_size_override("font_size", text_px)
	_initials.fit(side, text_px)


func tier_width() -> float:
	return _text_width(_tier)


func effect_width() -> float:
	return _text_width(_effect)


## Stacked puts the two marks under the name, for a narrow box; there the effect may wrap.
func set_columns(stacked: bool, name_w: float, tier_w: float, effect_w: float) -> void:
	_text.vertical = stacked
	_name.custom_minimum_size.x = 0.0 if stacked else name_w
	_tier.custom_minimum_size.x = tier_w
	_tier.visible = tier_w > 0.0  # no row has a word: no column, and no gap for it
	_effect.custom_minimum_size.x = 0.0 if stacked else effect_w
	_effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL if stacked else Control.SIZE_FILL


static func _text_width(label: Label) -> float:
	return ceilf(label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x)


func spoken() -> String:
	return ", ".join(PackedStringArray([_name.text, _tier.text, _effect.text].filter(func(t: String) -> bool: return not t.is_empty())))
