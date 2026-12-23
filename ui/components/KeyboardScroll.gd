# res://ui/components/KeyboardScroll.gd
# A ScrollContainer that takes keyboard focus only while there is something to scroll (D-162).
# Arrows and Page Up / Page Down scroll it. At an end the key is left alone, so focus can move on.
# A finger drag must reach it from any content that is not a button.
class_name KeyboardScroll
extends ScrollContainer

signal scrollable_changed

const _LINE_SHARE := 0.2
const _PAGE_SHARE := 0.9


func _ready() -> void:
	get_v_scroll_bar().changed.connect(_refresh)
	focus_entered.connect(_show_ring.bind(true))
	focus_exited.connect(_show_ring.bind(false))
	_refresh()
	get_tree().node_added.connect(_on_node_added)
	for child in find_children("*", "Control", true, false):
		_let_drag_through(child)


func _on_node_added(node: Node) -> void:
	if is_ancestor_of(node):
		_let_drag_through(node)


## A STOP control keeps the drag from the scroll area. PASS keeps its tooltip and its own input.
func _let_drag_through(node: Node) -> void:
	var control := node as Control
	if control != null and control.mouse_filter == Control.MOUSE_FILTER_STOP and not (control is BaseButton or control is ScrollBar):
		control.mouse_filter = Control.MOUSE_FILTER_PASS


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_refresh()


## A bar that no layout has set yet reads max 100, page 0: that is not "more below".
func can_scroll() -> bool:
	var bar := get_v_scroll_bar()
	return bar.page > 0.0 and bar.max_value - bar.page > 0.5


## The engine ring also showed with no focus on this area, so it is on only while the area has focus.
func _show_ring(on: bool) -> void:
	draw_focus_border = on
	queue_redraw()


func _refresh() -> void:
	var want := Control.FOCUS_ALL if can_scroll() else Control.FOCUS_NONE
	if focus_mode != want:
		focus_mode = want
		scrollable_changed.emit()


## Keys bubble up from a focused child: those move the focus as usual.
func _gui_input(event: InputEvent) -> void:
	if not has_focus():
		return
	var page := get_v_scroll_bar().page
	var step := 0.0
	if event.is_action_pressed("ui_down", true):
		step = page * _LINE_SHARE
	elif event.is_action_pressed("ui_up", true):
		step = -page * _LINE_SHARE
	elif event.is_action_pressed("ui_page_down", true):
		step = page * _PAGE_SHARE
	elif event.is_action_pressed("ui_page_up", true):
		step = -page * _PAGE_SHARE
	if step == 0.0:
		return
	var before := scroll_vertical
	scroll_vertical = before + roundi(step)
	if scroll_vertical != before:
		accept_event()
