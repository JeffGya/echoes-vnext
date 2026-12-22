# res://ui/components/BondRow.gd
# One bond row: the partner's name tag and, when the row carries its word, the left-behind chip; the tier bar sits under them.
# Used by the party screen, the Resolve card (BondChangeRow) and the Echo popover (compact). Values only; structure is in BondRow.tscn.
class_name BondRow
extends BoxContainer

const _TAG_MIN_WIDTH := 112.0
const _COMPACT_TAG_MIN_WIDTH := 76.0
const _COMPACT_SEPARATION := 4
# Tier word colours (D-158): strained, neutral, warm. The word also carries the meaning, so hue is only a cue.
const _WORD_STRAINED := Color(0.533333, 0.262745, 0.188235, 1.0)
const _WORD_NEUTRAL := Color(0.407843, 0.325490, 0.215686, 1.0)
const _WORD_WARM := Color(0.254902, 0.372549, 0.184314, 1.0)

const _TAG_FRIEND := Color(0.090196, 0.501961, 0.196078, 1.0)
const _TAG_RIVAL := Color(0.65, 0.12, 0.1, 1.0)
const _TAG_NEITHER := Color(0.38, 0.38, 0.38, 1.0)

var _compact := false

@onready var _tag: Panel = %BondNameTag
@onready var _name_label: Label = %BondEchoNameLabel
@onready var _left_behind: LeftBehindChip = %LeftBehindChip
@onready var _bar: Control = %BondTierBar
@onready var _divider: ColorRect = %Divider
@onready var _compact_word: Label = %CompactTierLabel
@onready var _change_words: Control = %ChangeWords
@onready var _change_from: Label = %ChangeFromLabel
@onready var _change_to: Label = %ChangeToLabel


## Tier word colour for a row's `bond_type` (from BondService): friend warm, rival strained, anything else neutral.
static func word_colour(bond_type: String) -> Color:
	match bond_type:
		"friend":
			return _WORD_WARM
		"rival":
			return _WORD_STRAINED
	return _WORD_NEUTRAL


## Name tag colour for a row's `bond_type`; same three states as word_colour.
static func tag_colour(bond_type: String) -> Color:
	match bond_type:
		"friend":
			return _TAG_FRIEND
		"rival":
			return _TAG_RIVAL
	return _TAG_NEITHER


## `entry` is one bond row of the snapshot: { name, tier, tier_name, bond_type, left_behind_word?, tier_from_name? }.
## `tier_from_name` (a changed pair on Resolve) swaps the bar's word for "from -> to", the target word bold; from equal to target shows the word alone.
func set_entry(entry: Dictionary) -> void:
	_name_label.text = str(entry.get("name", ""))
	_left_behind.set_word(str(entry.get("left_behind_word", "")))
	_fit_tag()
	var tier := int(entry.get("tier", 0))
	var bond_type := str(entry.get("bond_type", ""))
	var base := _tag.get_theme_stylebox("panel") as StyleBoxFlat
	if base != null:
		var style := base.duplicate() as StyleBoxFlat
		style.bg_color = tag_colour(bond_type)
		_tag.add_theme_stylebox_override("panel", style)
	_bar.call("set_tier", tier, str(entry.get("tier_name", "")))
	_compact_word.text = tier_name()
	_compact_word.add_theme_color_override("font_color", word_colour(bond_type))
	var change := entry.has("tier_from_name")
	_change_words.visible = change
	if change:
		_bar.call("set_trimmed")
		_bar.call("set_word_visible", false)
		_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var from_word := str(entry["tier_from_name"])
		_change_from.visible = from_word != "" and from_word != tier_name()
		_change_from.text = "%s \u2192" % from_word
		_change_to.text = tier_name()
		_change_from.add_theme_color_override("font_color", word_colour(bond_type))
		_change_to.add_theme_color_override("font_color", word_colour(bond_type))
	var spoken: Array[String] = [name_text(), tier_name()]
	if _left_behind.visible:
		spoken.append(_left_behind.word())
	accessibility_name = ", ".join(spoken)


## Compact (the Echo popover, mockup v4): a divider on top, the name tag and the tier word on one line, a smaller bar under them.
## Call it before set_entry. The party screen and the Resolve card keep the full row.
func set_compact(compact: bool) -> void:
	_compact = compact
	_divider.visible = compact
	_compact_word.visible = compact
	_bar.call("set_compact", compact)
	if compact:
		add_theme_constant_override("separation", _COMPACT_SEPARATION)
	else:
		remove_theme_constant_override("separation")
	_fit_tag()


## The tag is a plain Panel, so it does not grow with its label: a long name widens it here (8 each side).
func _fit_tag() -> void:
	var floor_px := _COMPACT_TAG_MIN_WIDTH if _compact else _TAG_MIN_WIDTH
	_tag.custom_minimum_size.x = maxf(floor_px, _name_label.get_minimum_size().x + 16.0)


func name_text() -> String:
	return _name_label.text


func tier_name() -> String:
	return str((_bar.get("tier_name_label") as Label).text)


func left_behind_shown() -> bool:
	return _left_behind.visible


func change_from_text() -> String:
	return _change_from.text if _change_from.visible else ""


func change_to_text() -> String:
	return _change_to.text if _change_words.visible else ""


func tier_bar() -> Control:
	return _bar
