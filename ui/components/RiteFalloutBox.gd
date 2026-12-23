# res://ui/components/RiteFalloutBox.gd
# The rite preview: who could be unsettled if the chosen Echo begins (D-58, D-162). Every word comes from the snapshot.
class_name RiteFalloutBox
extends PanelContainer

@onready var _title: Label = %FalloutTitle
@onready var _title_note: Label = %FalloutTitleNote
@onready var _initials: InitialsBox = %ChosenInitials
@onready var _chosen: Label = %ChosenName
@onready var _heading: Label = %FalloutHeading
@onready var _rows: VBoxContainer = %FalloutRows
@onready var _template: RiteFalloutRow = %RowTemplate
@onready var _more: Label = %FalloutMore
@onready var _note: Label = %FalloutNote

# Width the column loses before a row's text: scroll bar, box padding, row padding.
const _CHROME := 48.0
const _GAP := 10.0

var _height := 720.0
var _column := 360.0


## `preview` is data.fallout_preview[chosen id]; `chosen_name` is data.selected_echo.name.
func set_preview(preview: Dictionary, chosen_name: String) -> void:
	_title.text = str(preview.get("title", ""))
	_title_note.text = str(preview.get("title_note", ""))
	_chosen.text = chosen_name
	_initials.set_for(chosen_name)
	_heading.text = str(preview.get("heading", ""))
	_more.text = str(preview.get("more_text", ""))
	_more.visible = not _more.text.is_empty()
	_note.text = str(preview.get("note", ""))
	for old: RiteFalloutRow in rows():
		_rows.remove_child(old)
		old.queue_free()
	var said: Array[String] = ["%s %s" % [_title.text, _title_note.text], chosen_name, _heading.text]
	var list_v: Variant = preview.get("rows", [])
	for row_v: Variant in (list_v if list_v is Array else []):
		if not (row_v is Dictionary):
			continue
		var row := _template.duplicate() as RiteFalloutRow
		_rows.add_child(row)
		row.visible = true
		row.set_row(row_v)
		said.append(row.spoken())
	if _more.visible:
		said.append(_more.text)
	said.append(_note.text)
	accessibility_name = ". ".join(said)
	_apply_sizes()


## Sizes follow the logical height; the rows stack when the column cannot hold name, word and effect on one line.
func fit(logical_height: float, column_width: float) -> void:
	_height = logical_height
	_column = column_width
	_apply_sizes()


func _apply_sizes() -> void:
	var name_px := int(ShareSize.px({}, "rite_name", _height, 0.0222, 14.0, 24.0))
	var text_px := int(ShareSize.px({}, "rite_text", _height, 0.0194, 14.0, 21.0))
	var side := ShareSize.px({}, "rite_initials", _height, 0.0444, 28.0, 48.0)
	var name_w := ShareSize.px({}, "rite_name_width", _height, 0.153, 96.0, 165.0)
	for label: Label in [_title, _title_note, _heading, _more, _note]:
		label.add_theme_font_size_override("font_size", text_px)
	_chosen.add_theme_font_size_override("font_size", name_px)
	_initials.fit(side, text_px)
	# One width per column for all rows, from their own words, so each column starts at the same x.
	var tier_w := 0.0
	var effect_w := 0.0
	for row: RiteFalloutRow in rows():
		row.set_fonts(name_px, text_px, side)
		tier_w = maxf(tier_w, row.tier_width())
		effect_w = maxf(effect_w, row.effect_width())
	var stacked := _column - _CHROME - side - 8.0 < name_w + tier_w + effect_w + 2.0 * _GAP
	for row: RiteFalloutRow in rows():
		row.set_columns(stacked, name_w, tier_w, effect_w)


## The shown rows, without the hidden template.
func rows() -> Array:
	return _rows.get_children().filter(func(n: Node) -> bool: return n != _template and not n.is_queued_for_deletion())
