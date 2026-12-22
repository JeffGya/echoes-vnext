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


## `preview` is data.fallout_preview[chosen id]; `chosen_name` is data.selected_echo.name.
func set_preview(preview: Dictionary, chosen_name: String, stacked: bool) -> void:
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
		row.set_stacked(stacked)
		said.append(row.spoken())
	if _more.visible:
		said.append(_more.text)
	said.append(_note.text)
	accessibility_name = ". ".join(said)


func set_stacked(stacked: bool) -> void:
	for row: RiteFalloutRow in rows():
		row.set_stacked(stacked)


## The shown rows, without the hidden template.
func rows() -> Array:
	return _rows.get_children().filter(func(n: Node) -> bool: return n != _template and not n.is_queued_for_deletion())
