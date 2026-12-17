# res://ui/components/BondsSection.gd
# The Bonds list: one BondRow per snapshot row, or the empty line. Used by the party screen and the Echo popover.
class_name BondsSection
extends VBoxContainer

const BondRowScene := preload("res://ui/components/BondRow.tscn")

@onready var _empty_label: Label = %BondsEmptyLabel
@onready var _list: VBoxContainer = %BondsList


## `entries` are the snapshot's bond rows, in the order to show. `stacked` puts each name above its bar.
func set_entries(entries: Array, stacked: bool = false) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var shown := 0
	for entry_v in entries:
		if not (entry_v is Dictionary):
			continue
		var row := BondRowScene.instantiate() as BondRow
		_list.add_child(row)
		row.set_stacked(stacked)
		row.set_entry(entry_v)
		shown += 1
	_empty_label.visible = shown == 0


func rows() -> Array[BondRow]:
	var out: Array[BondRow] = []
	for c in _list.get_children():
		if c is BondRow:
			out.append(c)
	return out


func empty_shown() -> bool:
	return _empty_label.visible
