# res://ui/components/BondChoiceBar.gd
# The answer to a bond stop (D-07, D-58 C): a parchment bar over the Advance row. It is an overlay and moves no layout.
# It reads the stage snapshot only through present(); the screen sends the action.
class_name BondChoiceBar
extends PanelContainer

signal answered(choice: String)

const RESCUE := "rescue"
const ABANDON := "abandon"
## D-51: presses are ignored this long after the bar first appears.
const GUARD_SECONDS := 0.30
## The party card counts a partner as close from this tier (D-90). The snapshot carries the count, not the cut.
const CLOSE_TIER := 2
## The arrow shape carries the direction beside the word (mockup): back points left, keep going points right. Placeholder art (D-65).
const ARROW_LEFT := preload("res://assets/ui/path_icons/icon_arrow_left.svg")
const ARROW_RIGHT := preload("res://assets/ui/path_icons/icon_arrow.svg")
const SLIDE_SECONDS := 0.22
const SLIDE_SHARE := 0.4

## Size keys in the ShareSize style. The literals are the defaults; presentation may override them.
var presentation: Dictionary = {}

var _shown := false
var _answered := false
var _focus_pending := false
var _slide := 0.0
var _base_position := Vector2.ZERO
var _enter: Tween
var _last_place: Array = []
var _placing := false

@onready var _name_label: Label = %NameLabel
@onready var _initial_label: Label = %InitialLabel
@onready var _close_label: Label = %CloseLabel
@onready var _choices: TwoChoiceButtons = %Choices


func _ready() -> void:
	_choices.guard_seconds = GUARD_SECONDS
	_choices.default_focus = &"secondary"
	# Both answers weigh the same (D-51): one parchment look for both, not the modal's primary and secondary.
	_choices.primary_button().theme_type_variation = &"BondChoiceButton"
	_choices.secondary_button().theme_type_variation = &"BondChoiceButton"
	_choices.secondary_button().icon = ARROW_LEFT
	_choices.secondary_button().icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_choices.primary_button().icon = ARROW_RIGHT
	_choices.primary_button().icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_choices.chosen.connect(_on_chosen)
	minimum_size_changed.connect(_refit)
	set_process(false)


## `interrupt` is data.bond_interrupt, `preview` is data.party_preview, the labels come from the two cta slots.
## The first call that shows the bar arms the guard; later calls only refresh the words.
func present(interrupt: Dictionary, preview: Array, rescue_label: String, abandon_label: String) -> void:
	var who := str(interrupt.get("name", ""))
	_name_label.text = who
	_initial_label.text = who.substr(0, 1).to_upper()
	var line := close_line(str(interrupt.get("echo_id", "")), who, preview)
	_close_label.text = line
	_close_label.tooltip_text = line
	_close_label.visible = not line.is_empty()
	_name_label.visible = line.is_empty()
	_choices.setup(abandon_label, rescue_label, [ABANDON, RESCUE])
	accessibility_name = who if line.is_empty() else "%s. %s" % [who, line]
	if not _shown:
		_shown = true
		_answered = false
		visible = true
		_choices.set_enabled(true)
		_choices.arm()
		_focus_pending = true
		set_process(true)
		_start_enter()
	elif _answered:
		# The answer did not clear the stop (a refusal): the Keeper can answer again.
		_answered = false
		_choices.set_enabled(true)


## A wrapped line settles after place(): fit again so the bar grows upward and its bottom keeps the gap.
func _refit() -> void:
	if _placing or _last_place.is_empty() or not _shown:
		return
	_placing = true
	place(_last_place[0], _last_place[1], _last_place[2])
	_placing = false


func dismiss() -> void:
	if not _shown:
		return
	_shown = false
	_answered = false
	_focus_pending = false
	visible = false
	finish_enter()
	set_process(false)
	var owner_node := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if owner_node != null and is_ancestor_of(owner_node):
		owner_node.release_focus()


func is_shown() -> bool:
	return _shown


func choices() -> TwoChoiceButtons:
	return _choices


## The line "<close-to words> Sena Trusted, Kweku Friendly". Only partners who stand in the party and are close; "" when none.
## The words come from the label map. The tier word is the row's tier_name.
static func close_line(echo_id: String, who: String, preview: Array) -> String:
	var in_party: Dictionary = {}
	var own_bonds: Array = []
	for row_v in preview:
		var row: Dictionary = row_v if row_v is Dictionary else {}
		in_party[str(row.get("id", ""))] = true
		if str(row.get("id", "")) == echo_id and row.get("bonds", []) is Array:
			own_bonds = row.get("bonds", [])
	var close: Array = own_bonds.filter(func(b: Variant) -> bool:
		return b is Dictionary and in_party.has(str((b as Dictionary).get("echo_id", ""))) and int((b as Dictionary).get("tier", 0)) >= CLOSE_TIER)
	if close.is_empty():
		return ""
	close.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("tier", 0)) > int(b.get("tier", 0)) if int(a.get("tier", 0)) != int(b.get("tier", 0)) else str(a.get("name", "")) < str(b.get("name", "")))
	var parts: PackedStringArray = []
	for b: Dictionary in close:
		parts.append("%s %s" % [str(b.get("name", "")), str(b.get("tier_name", ""))])
	return "%s %s" % [StageWhyText.text("ui", "bond_choice_close_to").replace("{name}", who), ", ".join(parts)]


## `row` is the action row (Sanctum button to Advance) in this bar's parent space; `chrome_top` is the top of the Echo bar frame in the same space.
## The bar covers the whole row, so nothing under it can be pressed. Its bottom keeps a gap above the Echo cards; a taller line grows it upward.
func place(row: Rect2, chrome_top: float, logical_height: float) -> void:
	var gap := ShareSize.px(presentation, "bond_bar_gap", logical_height, 0.0222, 12.0, 28.0)
	var bar_h := ShareSize.px(presentation, "bond_bar_height", logical_height, 0.09, 64.0, 112.0)
	var button_h := ShareSize.px(presentation, "bond_bar_button_height", logical_height, 0.07, 48.0, 72.0)
	var button_w := ShareSize.px(presentation, "bond_bar_button_width", logical_height, 0.25, 164.0, 260.0)
	_choices.presentation = {
		"height_share": 0.0, "height_floor_px": button_h, "height_cap_px": button_h,
		"primary_width_share": 0.0, "primary_width_floor_px": button_w, "primary_width_cap_px": button_w,
		"secondary_width_share": 0.0, "secondary_width_floor_px": button_w, "secondary_width_cap_px": button_w }
	_choices.apply_layout({ "logical_size": Vector2(0.0, logical_height) })
	var who_w := maxf(96.0, row.size.x - get_theme_stylebox("panel").get_minimum_size().x - 12.0 - (2.0 * button_w + 12.0) - 44.0 - 12.0)
	_close_label.custom_minimum_size.x = who_w
	_name_label.custom_minimum_size.x = who_w
	_last_place = [row, chrome_top, logical_height]
	custom_minimum_size = Vector2(row.size.x, bar_h)
	size = Vector2(row.size.x, bar_h)
	_base_position = Vector2(row.position.x, chrome_top - gap - size.y)
	position = _base_position + Vector2(0.0, _slide * size.y * SLIDE_SHARE)


## The bar slides up by 40 percent of its height and fades in over 0.22 s. Reduced motion: a 0.15 s fade, no slide.
func _start_enter() -> void:
	finish_enter()
	modulate.a = 0.0
	_enter = create_tween().set_parallel(true)
	if StopMarkMotion.reduced:
		_enter.tween_property(self, "modulate:a", 1.0, 0.15)
		return
	_slide = 1.0
	_enter.tween_property(self, "modulate:a", 1.0, SLIDE_SECONDS)
	_enter.tween_method(_set_slide, 1.0, 0.0, SLIDE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_slide(value: float) -> void:
	_slide = value
	position = _base_position + Vector2(0.0, _slide * size.y * SLIDE_SHARE)


func finish_enter() -> void:
	if _enter != null and _enter.is_valid():
		_enter.kill()
	modulate.a = 1.0
	_set_slide(0.0)


func _process(_delta: float) -> void:
	if not _shown or _choices.guard_active():
		return
	if _focus_pending:
		_focus_pending = false
		_choices.focus_default()
	set_process(false)


func _on_chosen(id: String) -> void:
	if _answered:
		return
	_answered = true
	_choices.set_enabled(false)
	answered.emit(id)
