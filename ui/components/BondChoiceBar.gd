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
const SLIDE_SECONDS := 0.22
const SLIDE_SHARE := 0.4
const _FIRST_NAMES := 3

## Size keys in the ShareSize style. The literals are the defaults; presentation may override them.
var presentation: Dictionary = {}

var _shown := false
var _answered := false
var _focus_pending := false
var _slide := 0.0
var _base_position := Vector2.ZERO
var _enter: Tween
var _fade: Tween
var _last_place: Array = []
var _placing := false
# The stopped Echo's bonds as [name, tier word] in the order the snapshot gives, and her name: the line is fitted from them.
var _entries: Array = []
# The stopped Echo's own bond_levels ([{ tier_name, count }]): the fallback when not even one entry fits.
var _own_levels: Array = []
var _who := ""
var _cause := ""

@onready var _name_label: Label = %NameLabel
@onready var _initial_label: Label = %InitialLabel
@onready var _cause_label: Label = %CauseLabel
@onready var _bonds_label: RichTextLabel = %BondsLabel
@onready var _choices: TwoChoiceButtons = %Choices
@onready var _back_title: Label = %BackTitle
@onready var _keep_title: Label = %KeepTitle
@onready var _cost_coin: Control = %CostCoin
@onready var _cost_ekwan: Label = %CostEkwanLabel
@onready var _back_cost_row: Control = %BackCostRow
@onready var _back_content: MarginContainer = %BackCostRow.get_parent().get_parent()
@onready var _keep_cost_row: Control = %KeepCostRow
@onready var _keep_content: MarginContainer = %KeepCostRow.get_parent().get_parent()
@onready var _cost_rest: Control = %CostRest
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
	_cause = str(interrupt.get("cause", ""))
	_cause_label.visible = not cause.is_empty()
	_entries = bond_entries(interrupt.get("bonds", []) if interrupt.get("bonds", []) is Array else [])
	_who = who
	_own_levels = _own_bond_levels(str(interrupt.get("echo_id", "")), preview)
	var line := _line(who, _entries, _entries.size(), false)
	_bonds_label.tooltip_text = line
	_bonds_label.visible = not line.is_empty()
	_fit_line()
	_choices.setup("", "", [ABANDON, RESCUE])
	_back_title.text = rescue_label
	_keep_title.text = abandon_label
	var costs_v: Variant = interrupt.get("costs", {})
	var spoken := _fill_costs(costs_v if costs_v is Dictionary else {})
	_choices.secondary_button().accessibility_name = ", ".join(PackedStringArray([rescue_label] + spoken[0]))
	_choices.primary_button().accessibility_name = ", ".join(PackedStringArray([abandon_label] + spoken[1]))
	var who_why := " ".join(PackedStringArray([who + ".", cause])).strip_edges()
	_choices.secondary_button().accessibility_description = who_why
	_choices.primary_button().accessibility_description = who_why
	_refit()
	accessibility_name = ". ".join(PackedStringArray([who, cause, line].filter(func(t: String) -> bool: return not t.is_empty())))
	if not _shown:
		finish_fade()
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


## The answer was given: the bar is gone for input and focus at once, and fades from view over `seconds`.
func fade_out(seconds: float) -> void:
	if not _shown:
		return
	dismiss()
	_choices.set_enabled(false)
	visible = true
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 0.0, seconds)
	_fade.tween_callback(finish_fade)


## Ends a running fade-out: the bar is hidden.
func finish_fade() -> void:
	if _fade == null:
		return
	_fade.kill()
	_fade = null
	visible = false
	modulate.a = 1.0


func is_shown() -> bool:
	return _shown


func choices() -> TwoChoiceButtons:
	return _choices


## The cause line under the name ("The ground burned Efua."), from the label map by data.bond_interrupt.cause; "" for an unknown cause.
static func cause_line(cause: String, who: String) -> String:
	if not (cause in ["damage", "fear", "both"]):
		return ""
	# A shortened name ends in a full stop ("Emmanuel A."), so a template that ends on the name must not add a second one.
	return StageWhyText.text("ui", "bond_cause_" + cause).replace("{name}.", who.trim_suffix(".") + ".").replace("{name}", who)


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
	_cost(_cost_coin, ase > 0, "-%d" % ase)
	# The coin icon is silent, so the spoken cost names the currency (D-162).
	back.append("-%d Ase" % ase if ase > 0 else "")
	var ekwan := int(rescue.get("ekwan", 0))
	_cost_ekwan.visible = ekwan > 0
	_cost_ekwan.text = "-%d %s" % [ekwan, StageWhyText.text("ui", "answer_cost_ekwan")]
	back.append(_cost_ekwan.text if ekwan > 0 else "")
	back.append(_cost(_cost_rest, int(rescue.get("tending", 0)) > 0, StageWhyText.text("ui", "bond_cost_rest")))
	keep.append(_cost(_cost_sits_out, bool(abandon.get("benched", false)), StageWhyText.text("ui", "bond_cost_sits_out")))
	keep.append(_cost(_cost_thinner, str(abandon.get("bond", "")) == "thinner", StageWhyText.text("ui", "bond_cost_thinner")))
	return [back.filter(func(t: String) -> bool: return not t.is_empty()), keep.filter(func(t: String) -> bool: return not t.is_empty())]


static func _cost(group: Control, on: bool, text: String) -> String:
	group.visible = on
	(group.get_child(1) as Label).text = text
	return text if on else ""


## The full line "Efua's bonds: Sena Trusted, Kofi Tense", the tooltip and the accessible name. "" when the stop has no bonds.
## The lead-in is from the label map; the tier word is the row's tier_name, in the order the snapshot gives.
static func bonds_line(who: String, bonds: Array) -> String:
	var entries := bond_entries(bonds)
	return _line(who, entries, entries.size(), false)


## data.bond_interrupt.bonds as [name, tier word]. Core sorts and filters them; this only reads.
static func bond_entries(bonds: Array) -> Array:
	var out: Array = []
	for b_v in bonds:
		if b_v is Dictionary:
			out.append([str((b_v as Dictionary).get("name", "")), str((b_v as Dictionary).get("tier_name", ""))])
	return out


## The `bond_levels` of the party row that is the stopped Echo.
static func _own_bond_levels(echo_id: String, preview: Array) -> Array:
	for row_v in preview:
		if row_v is Dictionary and str((row_v as Dictionary).get("id", "")) == echo_id:
			var levels: Variant = (row_v as Dictionary).get("bond_levels", [])
			return levels if levels is Array else []
	return []


## The first `shown` entries, then "and N more" for the rest. `bold` marks the names for the RichTextLabel (mockup v4).
static func _line(who: String, entries: Array, shown: int, bold: bool) -> String:
	if entries.is_empty():
		return ""
	var parts: PackedStringArray = []
	for i in mini(shown, entries.size()):
		var name: String = entries[i][0]
		parts.append(("[b]%s[/b] %s" if bold else "%s %s") % [name.replace("[", "[lb]") if bold else name, entries[i][1]])
	var head := StageWhyText.text("ui", "bond_choice_bonds_of").replace("{name}", who)
	var tail := ", ".join(parts)
	if shown < entries.size():
		tail += " " + StageWhyText.text("ui", "bond_choice_close_more").replace("{n}", str(entries.size() - shown))
	return "%s %s" % [head.replace("[", "[lb]") if bold else head, tail]


## Puts the most whole entries into two lines at the label's width; the rest become "and N more". Never cuts a word.
## Between forms with the same count the longest wins: full names; partners as "Emmanuel A."; the stopped Echo too.
## First names alone only when no other form holds one entry, and the level counts only when first names do not either.
func _fit_line() -> void:
	_fit_head()
	var width := _bonds_label.custom_minimum_size.x
	var want := ""
	var best := 0
	for form in range(_FIRST_NAMES + 1):
		if form == _FIRST_NAMES and best > 0:
			break
		for shown in range(_entries.size(), best, -1):
			var candidate := _formed_line(shown, form)
			if _line_count(candidate, width) <= 2:
				best = shown
				want = candidate
				break
	if best == 0 and not _entries.is_empty():
		want = _fallback_counts(width)
		if want.is_empty():
			want = _formed_line(1, _FIRST_NAMES)
	# The height is set from the same measure, not from the label's own fit: its first layout pass would see the wrong width.
	var lines := maxi(1, _line_count(want, width))
	var font := _bonds_label.get_theme_font("normal_font")
	var font_size := _bonds_label.get_theme_font_size("normal_font_size")
	_bonds_label.custom_minimum_size.y = lines * font.get_height(font_size) + (lines - 1) * _bonds_label.get_theme_constant("line_separation")
	if _bonds_label.text != want:
		_bonds_label.text = want


## The bold line with `shown` entries, names shortened to `form`: 0 full, 1 partners, 2 partners and stopped Echo, 3 first names.
func _formed_line(shown: int, form: int) -> String:
	var partners: Array = _entries.map(func(e: Array) -> Array: return [_short_name(e[0], form), e[1]])
	return _line(_who if form < 2 else _short_name(_who, form), partners, shown, true)


## The card's rule (EchoCardItem.fit_words) measured in letters: one letter short of full gives "Emmanuel A.", no room "Emmanuel".
static func _short_name(full: String, form: int) -> String:
	if form == 0:
		return full
	var room := 0 if form == _FIRST_NAMES else full.length() - 1
	return EchoCardItem.fit_words(full, room, func(t: String) -> float: return t.length())


## The name line and the cause line never end in an ellipsis: a name too wide for the text column shortens by whole word
## ("Emmanuel A. is burned and shaken."), as the card does. The full text stays in the tooltips and the accessible name.
func _fit_head() -> void:
	var room := _bonds_label.custom_minimum_size.x
	var name_font := _name_label.get_theme_font("font")
	var name_px := _name_label.get_theme_font_size("font_size")
	var shown_name := EchoCardItem.fit_words(_who, room, func(t: String) -> float: return name_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x)
	_name_label.text = shown_name
	_name_label.tooltip_text = _who if shown_name != _who else ""
	var full := cause_line(_cause, _who)
	var font := _cause_label.get_theme_font("font")
	var px := _cause_label.get_theme_font_size("font_size")
	var shown := full
	if not full.is_empty():
		var short := EchoCardItem.fit_words(_who, room, func(t: String) -> float: return font.get_string_size(cause_line(_cause, t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		shown = cause_line(_cause, short)
	_cause_label.text = shown
	_cause_label.tooltip_text = full if shown != full else ""


## "2 Trusted, 1 Tense": the most whole level groups that fit one line, then "and N more" for the bonds not shown.
## The first group always shows, and wraps at a word when one line is too narrow. "" when the Echo has no groups.
func _fallback_counts(width: float) -> String:
	for shown in range(_own_levels.size(), 0, -1):
		var text := EchoCardItem.levels_line(_own_levels.slice(0, shown))
		var hidden := 0
		for group: Dictionary in _own_levels.slice(shown):
			hidden += int(group.get("count", 0))
		if hidden > 0:
			text += " " + StageWhyText.text("ui", "bond_choice_close_more").replace("{n}", str(hidden))
		if shown == 1 or _line_count(text, width) == 1:
			return text
	return ""


## Lines the bonds line takes at `width`: the names in the bold face, the rest in the regular face, wrapped at word bounds as the label does.
func _line_count(bbcode: String, width: float) -> int:
	var para := TextParagraph.new()
	para.width = width
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var regular := _bonds_label.get_theme_font("normal_font")
	var bold := _bonds_label.get_theme_font("bold_font")
	var regular_size := _bonds_label.get_theme_font_size("normal_font_size")
	var bold_size := _bonds_label.get_theme_font_size("bold_font_size")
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
	var button_w := ShareSize.px(presentation, "bond_bar_button_width", logical_height, 0.215, 154.0, 240.0)
	# Each button grows when its cost row and margins need more than the share width.
	var back_w := maxf(button_w, ceilf(_back_cost_row.get_combined_minimum_size().x) + _back_content.get_theme_constant("margin_left") + _back_content.get_theme_constant("margin_right"))
	var keep_w := maxf(button_w, ceilf(_keep_cost_row.get_combined_minimum_size().x) + _keep_content.get_theme_constant("margin_left") + _keep_content.get_theme_constant("margin_right"))
	_choices.presentation = {
		"height_share": 0.0, "height_floor_px": button_h, "height_cap_px": button_h,
		"primary_width_share": 0.0, "primary_width_floor_px": keep_w, "primary_width_cap_px": keep_w,
		"secondary_width_share": 0.0, "secondary_width_floor_px": back_w, "secondary_width_cap_px": back_w }
	_choices.apply_layout({ "logical_size": Vector2(0.0, logical_height) })
	var text_w := maxf(96.0, slot.size.x - get_theme_stylebox("panel").get_minimum_size().x - 12.0 - (keep_w + back_w + 12.0) - 36.0 - 8.0)
	_bonds_label.custom_minimum_size.x = text_w
	_fit_line()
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
