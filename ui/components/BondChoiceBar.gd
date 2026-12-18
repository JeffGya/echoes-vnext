# res://ui/components/BondChoiceBar.gd
# The answer to a bond stop (D-07, D-58 C, mockup v4 D-94): a parchment bar in the slot between the Sanctum button and Advance.
# It is an overlay and moves no layout. It reads the stage snapshot only through present(); the screen sends the action.
class_name BondChoiceBar
extends PanelContainer

signal answered(choice: String)

const RESCUE := "rescue"
const ABANDON := "abandon"
## D-51: presses are ignored this long after the bar first appears.
const GUARD_SECONDS := 0.30
## The party card counts a partner as close from this tier (D-90). The snapshot carries the count, not the cut.
const CLOSE_TIER := 2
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
# The close partners as [name, tier word], best first, and the hurt Echo's name: the close line is fitted from them.
var _close_entries: Array = []
## data.bond_words of the snapshot (words from BondService); the fallback count line reads the friend side.
var bond_words: Dictionary = {}
var _close_who := ""

@onready var _name_label: Label = %NameLabel
@onready var _initial_label: Label = %InitialLabel
@onready var _cause_label: Label = %CauseLabel
@onready var _close_label: RichTextLabel = %CloseLabel
@onready var _choices: TwoChoiceButtons = %Choices
@onready var _back_title: Label = %BackTitle
@onready var _keep_title: Label = %KeepTitle
@onready var _cost_coin: Control = %CostCoin
@onready var _cost_rest: Control = %CostRest
@onready var _cost_damage: Control = %CostDamage
@onready var _cost_sits_out: Control = %CostSitsOut
@onready var _cost_thinner: Control = %CostThinner


func _ready() -> void:
	_choices.guard_seconds = GUARD_SECONDS
	_choices.default_focus = &"secondary"
	# Both answers weigh the same (D-51): one parchment look for both, not the modal's primary and secondary.
	_choices.primary_button().theme_type_variation = &"BondChoiceButton"
	_choices.secondary_button().theme_type_variation = &"BondChoiceButton"
	_choices.chosen.connect(_on_chosen)
	minimum_size_changed.connect(_refit)
	set_process(false)


## `interrupt` is data.bond_interrupt, `preview` is data.party_preview, the labels come from the two cta slots.
## The first call that shows the bar arms the guard; later calls only refresh the words.
func present(interrupt: Dictionary, preview: Array, rescue_label: String, abandon_label: String) -> void:
	var who := str(interrupt.get("name", ""))
	_name_label.text = who
	_initial_label.text = who.substr(0, 2).to_upper()
	var cause := cause_line(str(interrupt.get("cause", "")), who)
	_cause_label.text = cause
	_cause_label.visible = not cause.is_empty()
	_close_entries = close_entries(str(interrupt.get("echo_id", "")), preview)
	_close_who = who
	var line := _close_plain(_close_entries.size())
	_close_label.tooltip_text = line
	_close_label.visible = not line.is_empty()
	_fit_close_line()
	_choices.setup("", "", [ABANDON, RESCUE])
	_back_title.text = rescue_label
	_keep_title.text = abandon_label
	var costs_v: Variant = interrupt.get("costs", {})
	var spoken := _fill_costs(costs_v if costs_v is Dictionary else {})
	_choices.secondary_button().accessibility_name = ", ".join(PackedStringArray([rescue_label] + spoken[0]))
	_choices.primary_button().accessibility_name = ", ".join(PackedStringArray([abandon_label] + spoken[1]))
	accessibility_name = ". ".join(PackedStringArray([who, cause, line].filter(func(t: String) -> bool: return not t.is_empty())))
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


## The cause line under the name ("Efua is hurt."), from the label map by data.bond_interrupt.cause; "" for an unknown cause.
static func cause_line(cause: String, who: String) -> String:
	if not (cause in ["damage", "fear", "both"]):
		return ""
	return StageWhyText.text("ui", "bond_cause_" + cause).replace("{name}", who)


## The small second line on each button (mockup v4, D-93 e): icons with short words or "-N", from data.bond_interrupt.costs.
## A cost that does not apply is hidden. Returns the visible words per button for the screen reader: [rescue, abandon].
func _fill_costs(costs: Dictionary) -> Array:
	var rescue_v: Variant = costs.get("rescue", {})
	var rescue: Dictionary = rescue_v if rescue_v is Dictionary else {}
	var abandon_v: Variant = costs.get("abandon", {})
	var abandon: Dictionary = abandon_v if abandon_v is Dictionary else {}
	var back: Array = []
	var keep: Array = []
	var ase := int(rescue.get("ase", 0))
	var damage := int(rescue.get("damage", 0))
	back.append(_cost(_cost_coin, ase > 0, "-%d" % ase))
	back.append(_cost(_cost_rest, int(rescue.get("tending", 0)) > 0, StageWhyText.text("ui", "bond_cost_rest")))
	back.append(_cost(_cost_damage, damage > 0, "-%d" % damage))
	keep.append(_cost(_cost_sits_out, bool(abandon.get("benched", false)), StageWhyText.text("ui", "bond_cost_sits_out")))
	keep.append(_cost(_cost_thinner, str(abandon.get("bond", "")) == "thinner", StageWhyText.text("ui", "bond_cost_thinner")))
	return [back.filter(func(t: String) -> bool: return not t.is_empty()), keep.filter(func(t: String) -> bool: return not t.is_empty())]


static func _cost(group: Control, on: bool, text: String) -> String:
	group.visible = on
	(group.get_child(1) as Label).text = text
	return text if on else ""


## The line "<close-to words> Sena Trusted, Kweku Friendly". Only partners who stand in the party and are close; "" when none.
## The words come from the label map. The tier word is the row's tier_name. This full line is the tooltip and the accessible name.
static func close_line(echo_id: String, who: String, preview: Array) -> String:
	var entries := close_entries(echo_id, preview)
	return _line(who, entries, entries.size(), false)


## The close partners as [name, tier word], best tier first, ties by name.
static func close_entries(echo_id: String, preview: Array) -> Array:
	var in_party: Dictionary = {}
	var own_bonds: Array = []
	for row_v in preview:
		var row: Dictionary = row_v if row_v is Dictionary else {}
		in_party[str(row.get("id", ""))] = true
		if str(row.get("id", "")) == echo_id and row.get("bonds", []) is Array:
			own_bonds = row.get("bonds", [])
	var close: Array = own_bonds.filter(func(b: Variant) -> bool:
		return b is Dictionary and in_party.has(str((b as Dictionary).get("echo_id", ""))) and int((b as Dictionary).get("tier", 0)) >= CLOSE_TIER)
	close.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("tier", 0)) > int(b.get("tier", 0)) if int(a.get("tier", 0)) != int(b.get("tier", 0)) else str(a.get("name", "")) < str(b.get("name", "")))
	return close.map(func(b: Dictionary) -> Array: return [str(b.get("name", "")), str(b.get("tier_name", ""))])


## The first `shown` entries, then "and N more" for the rest. `bold` marks the names for the RichTextLabel (mockup v4).
static func _line(who: String, entries: Array, shown: int, bold: bool) -> String:
	if entries.is_empty():
		return ""
	var parts: PackedStringArray = []
	for i in mini(shown, entries.size()):
		var name: String = entries[i][0]
		parts.append(("[b]%s[/b] %s" if bold else "%s %s") % [name.replace("[", "[lb]") if bold else name, entries[i][1]])
	var head := StageWhyText.text("ui", "bond_choice_close_to").replace("{name}", who)
	var tail := ", ".join(parts)
	if shown < entries.size():
		tail += " " + StageWhyText.text("ui", "bond_choice_close_more").replace("{n}", str(entries.size() - shown))
	return "%s %s" % [head.replace("[", "[lb]") if bold else head, tail]


func _close_plain(shown: int) -> String:
	return _line(_close_who, _close_entries, shown, false)


## Shows as many whole entries as fit two lines at the label's width; the rest become "and N more". Never cuts a word.
## When not even one entry fits (the narrow 960 x 540 bar), the line is the card's own "N close" tag word.
func _fit_close_line() -> void:
	var width := _close_label.custom_minimum_size.x
	var shown := _close_entries.size()
	while shown > 0 and _close_lines(_line(_close_who, _close_entries, shown, true), width) > 2:
		shown -= 1
	var want := _line(_close_who, _close_entries, shown, true) if shown > 0 \
		else _fallback_count()
	if _close_entries.is_empty():
		want = ""
	# The height is set from the same measure, not from the label's own fit: its first layout pass would see the wrong width.
	var lines := maxi(1, _close_lines(want, width))
	var font := _close_label.get_theme_font("normal_font")
	var font_size := _close_label.get_theme_font_size("normal_font_size")
	_close_label.custom_minimum_size.y = lines * font.get_height(font_size) + (lines - 1) * _close_label.get_theme_constant("line_separation")
	if _close_label.text != want:
		_close_label.text = want


## Lines the close line takes at `width`: the names in the bold face, the rest in the regular face, wrapped at word bounds as the label does.
func _fallback_count() -> String:
	var w_v: Variant = bond_words.get("friend", {})
	var w: Dictionary = w_v if w_v is Dictionary else {}
	var n := _close_entries.size()
	return "%d %s" % [n, str(w.get("one" if n == 1 else "other", ""))]


func _close_lines(bbcode: String, width: float) -> int:
	var para := TextParagraph.new()
	para.width = width
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var regular := _close_label.get_theme_font("normal_font")
	var bold := _close_label.get_theme_font("bold_font")
	var regular_size := _close_label.get_theme_font_size("normal_font_size")
	var bold_size := _close_label.get_theme_font_size("bold_font_size")
	var chunks := bbcode.split("[b]")
	for i in chunks.size():
		var pair := chunks[i].split("[/b]") if i > 0 else PackedStringArray(["", chunks[i]])
		if not pair[0].is_empty():
			para.add_string(pair[0].replace("[lb]", "["), bold, bold_size)
		if pair.size() > 1 and not pair[1].is_empty():
			para.add_string(pair[1].replace("[lb]", "["), regular, regular_size)
	return para.get_line_count()


## `slot` is the action row's slot between the Sanctum button and Advance, and `center_y` the row's middle, in this bar's parent space.
## The bar fills the slot's width and sits centred on the row (mockup v4: 644 x 80 at 720). A taller line grows it both ways.
func place(slot: Rect2, center_y: float, logical_height: float) -> void:
	# Cap 80: the bottom region is 32 Steps + 12 + 56 buttons at every size, so a taller bar would cover the Steps row.
	var bar_h := ShareSize.px(presentation, "bond_bar_height", logical_height, 0.111, 80.0, 80.0)
	var button_h := ShareSize.px(presentation, "bond_bar_button_height", logical_height, 0.078, 56.0, 72.0)
	var button_w := ShareSize.px(presentation, "bond_bar_button_width", logical_height, 0.25, 164.0, 260.0)
	_choices.presentation = {
		"height_share": 0.0, "height_floor_px": button_h, "height_cap_px": button_h,
		"primary_width_share": 0.0, "primary_width_floor_px": button_w, "primary_width_cap_px": button_w,
		"secondary_width_share": 0.0, "secondary_width_floor_px": button_w, "secondary_width_cap_px": button_w }
	_choices.apply_layout({ "logical_size": Vector2(0.0, logical_height) })
	var text_w := maxf(96.0, slot.size.x - get_theme_stylebox("panel").get_minimum_size().x - 12.0 - (2.0 * button_w + 12.0) - 36.0 - 8.0)
	_close_label.custom_minimum_size.x = text_w
	_fit_close_line()
	_last_place = [slot, center_y, logical_height]
	custom_minimum_size = Vector2(slot.size.x, bar_h)
	size = Vector2(slot.size.x, maxf(bar_h, get_combined_minimum_size().y))
	_base_position = Vector2(slot.position.x, roundf(center_y - size.y * 0.5))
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
