# res://ui/components/BondsSection.gd
# The Bonds list: one BondRow per snapshot row, or the empty line. Used by the party screen and the Echo popover.
class_name BondsSection
extends VBoxContainer

const BondRowScene := preload("res://ui/components/BondRow.tscn")

@onready var _empty_label: Label = %BondsEmptyLabel
@onready var _list: VBoxContainer = %BondsList


## `entries` are the snapshot's bond rows, in the order to show. `compact` is the popover's layout: dividers, the tier word beside the name.
func set_entries(entries: Array, compact: bool = false) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var shown := 0
	for entry_v in entries:
		if not (entry_v is Dictionary):
			continue
		var row := BondRowScene.instantiate() as BondRow
		_list.add_child(row)
		row.set_compact(compact)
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
