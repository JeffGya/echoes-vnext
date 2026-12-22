# res://ui/components/RiteFalloutRow.gd
# One other Echo in the rite preview: initials, name, bond level word, what could happen. Values only.
class_name RiteFalloutRow
extends PanelContainer

## Name width beside the two marks; a longer name wraps inside it.
const _NAME_WIDTH := 110.0

@onready var _initials: InitialsBox = %RowInitials
@onready var _text: BoxContainer = %RowText
@onready var _name: Label = %RowName
@onready var _tier: Label = %RowTier
@onready var _effect: Label = %RowEffect


## `row` is one row of data.fallout_preview: { name, tier_name, bond_type, effect_text }.
func set_row(row: Dictionary) -> void:
	_name.text = str(row.get("name", ""))
	_initials.set_for(_name.text)
	_tier.text = str(row.get("tier_name", ""))
	_tier.add_theme_color_override("font_color", BondRow.word_colour(str(row.get("bond_type", ""))))
	_effect.text = str(row.get("effect_text", ""))


## Stacked puts the marks under the name, for a narrow box.
func set_stacked(stacked: bool) -> void:
	_text.vertical = stacked
	_name.custom_minimum_size.x = 0.0 if stacked else _NAME_WIDTH


func spoken() -> String:
	return "%s, %s, %s" % [_name.text, _tier.text, _effect.text]
