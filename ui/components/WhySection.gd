# res://ui/components/WhySection.gd
# The journey entry of the last Advance (D-32), as one section of the Echo popover. Title with the stop glyph, at most six rows.
# RealmShell builds it for the card that holds the stop glyph, or with one line for an Out card; the popover itself knows nothing about stops.
class_name WhySection
extends VBoxContainer

@onready var _glyph: TextureRect = %HeaderGlyph
@onready var _title: Label = %TitleLabel
@onready var _rows: Array[Label] = [%RowCause, %RowPurpose, %RowRoute, %RowHazard, %RowLog, %RowSlowing, %RowEcho]


## Fills the section from a snapshot `travel_why`.
func fill(why: Dictionary) -> void:
	var content := StageWhyText.compose(why)
	_glyph.texture = StopGlyphs.texture(str(why.get("stop_kind", "")))
	_glyph.visible = _glyph.texture != null
	_title.text = str(content["title"])
	_title.visible = not _title.text.is_empty()
	var lines: Array = content["rows"]
	for i in _rows.size():
		_rows[i].text = str(lines[i]) if i < lines.size() else ""
		_rows[i].visible = i < lines.size()


## One line in the title style, with no glyph and no rows: why an Out card does not walk or fight.
func set_line(text: String, wrap_px: float) -> void:
	_glyph.visible = false
	(%Rows as Control).visible = false
	_title.text = text
	_title.custom_minimum_size.x = wrap_px
	_title.size.x = wrap_px


func set_glyph_px(px: float) -> void:
	_glyph.custom_minimum_size = Vector2(px, px)


## The labels wrap at this width, so the first layout pass already has the final height.
## The size is written too: a wrapped Label measures its height at its current width, and the container sets it only later.
func set_wrap_width(px: float) -> void:
	var title_w := maxf(0.0, px - _glyph.custom_minimum_size.x - (%Header as Control).get_theme_constant("separation"))
	_title.custom_minimum_size.x = title_w
	_title.size.x = title_w
	for row in _rows:
		row.custom_minimum_size.x = px
		row.size.x = px
