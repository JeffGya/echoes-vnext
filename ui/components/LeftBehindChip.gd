# res://ui/components/LeftBehindChip.gd
# The left-behind chip of a bond row. The word comes from the snapshot row; the scene holds none (D-101).
class_name LeftBehindChip
extends PanelContainer


## An empty word hides the chip. Works before the node is in the tree: the drawer fills a row, then adds it.
func set_word(chip_word: String) -> void:
	(get_node("LeftBehindLabel") as Label).text = chip_word
	visible = not chip_word.is_empty()


func word() -> String:
	return (get_node("LeftBehindLabel") as Label).text
