# res://ui/components/EchoPopoverSection.gd
# One titled section of the Echo popover: a title and a content Control.
class_name EchoPopoverSection
extends VBoxContainer

@onready var _title: Label = %SectionTitle
@onready var _slot: VBoxContainer = %SectionSlot


func set_content(title: String, content: Control) -> void:
	_title.text = title
	_slot.add_child(content)


func title_text() -> String:
	return _title.text


func content() -> Control:
	return _slot.get_child(0) as Control if _slot.get_child_count() > 0 else null
