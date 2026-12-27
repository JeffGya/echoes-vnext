# res://ui/components/EchoPopover.gd
# A general Echo popover: a header (name, status, health) and any number of titled sections.
# It knows nothing about what a section holds. RealmShell fills it and places it. It is an overlay: it moves no layout.
class_name EchoPopover
extends Control

signal closed

const SectionScene := preload("res://ui/components/EchoPopoverSection.tscn")
const _TAIL_INSET := 16.0

@onready var _frame: PanelContainer = %Frame
@onready var _name: Label = %NameLabel
@onready var _status: Label = %StatusLabel
@onready var _initials: Label = %InitialsLabel
@onready var _hp_bar: HealthBar = %HpBar
@onready var _hp_label: Label = _hp_bar.label
@onready var _scroll: KeyboardScroll = %Scroll
@onready var _sections: VBoxContainer = %Sections
@onready var _close: Button = %CloseButton
@onready var _tail: Control = %Tail

var open_seconds := 0.15
var close_seconds := 0.1
var _tween: Tween
var _closing := false
var _last_place: Array = []
var _settling := false


func _ready() -> void:
	_close.pressed.connect(close)
	_scroll.scrollable_changed.connect(_link_focus)
	_link_focus()


## Tab and Down reach the list only while it can scroll; else focus stays on the close button.
func _link_focus() -> void:
	var to := _close.get_path_to(_scroll) if _scroll.can_scroll() else NodePath(".")
	_close.focus_next = to
	_close.focus_previous = to
	_close.focus_neighbor_bottom = to


## Starts a fresh content: the header from `header` ({ name, hp, max_hp, status, initials }) and no sections.
## `initials` is optional; the first two letters of the name stand in for it.
func begin(header: Dictionary, close_name: String = "") -> void:
	clear_sections()
	var name_str := str(header.get("name", ""))
	_name.text = name_str
	_initials.text = str(header.get("initials", name_str.substr(0, 2).to_upper()))
	_status.text = str(header.get("status", ""))
	_status.visible = not _status.text.is_empty()
	var has_hp := header.has("hp") and header.has("max_hp")
	_hp_bar.visible = has_hp
	if has_hp:
		var max_hp := maxi(1, int(header["max_hp"]))
		_hp_bar.max_value = max_hp
		_hp_bar.value = clampi(int(header["hp"]), 0, max_hp)
		_hp_label.text = "HP %d/%d" % [int(header["hp"]), max_hp]
	_close.accessibility_name = close_name


## Adds a section below the last one. The popover owns it from now on.
func add_section(title: String, content: Control) -> EchoPopoverSection:
	var section := SectionScene.instantiate() as EchoPopoverSection
	_sections.add_child(section)
	section.set_content(title, content)
	return section


func clear_sections() -> void:
	for c in _sections.get_children():
		_sections.remove_child(c)
		c.queue_free()


func section_titles() -> Array[String]:
	var out: Array[String] = []
	for c in _sections.get_children():
		if c is EchoPopoverSection and not c.is_queued_for_deletion():
			out.append((c as EchoPopoverSection).title_text())
	return out


func section_content(index: int) -> Control:
	var live: Array[Node] = _sections.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	return (live[index] as EchoPopoverSection).content() if index < live.size() else null


func header_name() -> String:
	return _name.text


func hp_text() -> String:
	return _hp_label.text if _hp_bar.visible else ""


func close_button() -> Button:
	return _close


## The width a section gets inside a popover of `width`.
func content_width(width: float) -> float:
	return width - _frame.get_theme_stylebox("panel").get_minimum_size().x


func frame_rect() -> Rect2:
	return _frame.get_global_rect()


## Whole popover with its tail, in the space of the layer.
func shown_rect() -> Rect2:
	return Rect2(global_position, size)


## Sets the width and puts the popover above `anchor`, inside `bounds`. The sections scroll when the room above the anchor is too small.
func place_above(anchor: Rect2, bounds: Rect2, width: float, gap: float, tail_h: float) -> void:
	_last_place = [anchor, bounds, width, gap, tail_h]
	_place(anchor, bounds, width, gap, tail_h)
	if not _settling and is_inside_tree():
		_settle_once()


## Container minimums update one frame late, so the first measure can be stale. Place again after one frame.
func _settle_once() -> void:
	_settling = true
	await get_tree().process_frame
	_settling = false
	if not _last_place.is_empty() and is_inside_tree():
		_place(_last_place[0], _last_place[1], _last_place[2], _last_place[3], _last_place[4])


func _place(anchor: Rect2, bounds: Rect2, width: float, gap: float, tail_h: float) -> void:
	_frame.custom_minimum_size.x = width
	_scroll.custom_minimum_size.y = 0.0
	_frame.size = Vector2(width, 0.0)
	var frame_min := _frame.get_combined_minimum_size()
	var content_h := _sections.get_combined_minimum_size().y
	var room := anchor.position.y - gap - tail_h - bounds.position.y
	var scroll_h := clampf(content_h, 0.0, maxf(0.0, room - frame_min.y))
	_scroll.custom_minimum_size.y = scroll_h
	var frame_w := maxf(width, frame_min.x)
	var frame_h := frame_min.y + scroll_h
	_frame.position = Vector2.ZERO
	_frame.size = Vector2(frame_w, frame_h)
	var x := clampf(anchor.get_center().x - frame_w * 0.5, bounds.position.x, maxf(bounds.position.x, bounds.end.x - frame_w))
	var y := anchor.position.y - gap - tail_h - frame_h
	size = Vector2(frame_w, frame_h + tail_h)
	global_position = Vector2(x, y)
	var tail_w := roundf(tail_h * 16.0 / 9.0)
	_tail.size = Vector2(tail_w, tail_h)
	_tail.position = Vector2(clampf(anchor.get_center().x - x - tail_w * 0.5, _TAIL_INSET, maxf(_TAIL_INSET, frame_w - tail_w - _TAIL_INSET)), frame_h - 1.0)


func tail_rect() -> Rect2:
	return _tail.get_global_rect()


## True from the open call to the close call, also while it fades out.
func is_open() -> bool:
	return visible and not _closing


func open() -> void:
	var fresh := not is_open()
	if not fresh:
		return
	_kill_tween()
	modulate.a = 0.0
	visible = true
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, open_seconds)
	_close.grab_focus()


func close() -> void:
	if not is_open():
		return
	_kill_tween()
	_closing = true
	closed.emit()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, close_seconds)
	_tween.tween_callback(_finish_close)


## Ends the fade at once.
func hide_now() -> void:
	_kill_tween()
	_closing = false
	visible = false


func _finish_close() -> void:
	visible = false
	_closing = false


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_closing = false
