# res://ui/components/FocusReturn.gd
# The one rule for focus that the screen gives back (after a close, a walk, an answer): after a mouse or a finger it shows no
# focus style; after a key or a gamepad it shows. Whoever sees an input reports it to note(), also before it consumes it.
class_name FocusReturn
extends RefCounted

static var _pointer := false


## The first key or gamepad press after a pointer also shows a focus that is hidden, before the press does its own work.
static func note(event: InputEvent, focus_owner: Control) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_pointer = true
	elif event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton \
			or event is InputEventJoypadMotion or event is InputEventAction):
		if _pointer and focus_owner != null and not focus_owner.has_focus(true):
			focus_owner.grab_focus()
		_pointer = false


static func reset() -> void:
	_pointer = false


static func give(control: Control) -> void:
	control.grab_focus(_pointer)
