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
## The one size of the reason, bonds and cost lines; the name is 3 larger and the button titles 4 (D-180).
const _TEXT_PX := 14
const _COST_DOT := " · "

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
# The stopped Echo's bonds as [phrase, full name] in the order the snapshot gives, the party's names, her name and the reason.
var _entries: Array = []
var _party_names: Array = []
var _who := ""
var _reason := ""
var _logical := 720.0

@onready var _text_area: Control = %TextArea
@onready var _name_label: Label = %NameLabel
@onready var _cause_label: Label = %CauseLabel
@onready var _bonds_label: Label = %BondsLabel
@onready var _choices: TwoChoiceButtons = %Choices
@onready var _back_title: Label = %BackTitle
@onready var _keep_title: Label = %KeepTitle
@onready var _back_cost: Label = %BackCost
@onready var _keep_cost: Label = %KeepCost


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
	_reason = reason_line(str(interrupt.get("cause", "")), str(interrupt.get("object_word", "")), str(interrupt.get("possessive_word", "")))
	_cause_label.visible = not _reason.is_empty()
	var bonds_v: Variant = interrupt.get("bonds", [])
	var bonds: Array = bonds_v if bonds_v is Array else []
	_entries = bond_entries(bonds)
	_who = who
	_party_names = preview.map(func(row: Variant) -> String: return str((row as Dictionary).get("name", "")) if row is Dictionary else "")
	var line := bonds_line(bonds)
	_bonds_label.tooltip_text = line
	_bonds_label.visible = not line.is_empty()
	_choices.setup("", "", [ABANDON, RESCUE])
	_back_title.text = rescue_label
	_keep_title.text = abandon_label
	var costs_v: Variant = interrupt.get("costs", {})
	var costs: Dictionary = costs_v if costs_v is Dictionary else {}
	var spoken := [_rescue_costs(costs.get("rescue", {})), _abandon_costs(costs.get("abandon", {}))]
	for i in 2:
		var label := _back_cost if i == 0 else _keep_cost
		label.text = _COST_DOT.join(spoken[i])
		label.visible = not spoken[i].is_empty()
	_choices.secondary_button().accessibility_name = ", ".join(PackedStringArray([rescue_label]) + spoken[0])
	_choices.primary_button().accessibility_name = ", ".join(PackedStringArray([abandon_label]) + spoken[1])
	_fit_text(_text_area.custom_minimum_size.x, _TEXT_PX)
	var who_why := " ".join(PackedStringArray([who.trim_suffix(".") + ".", _reason])).strip_edges()
	_choices.secondary_button().accessibility_description = who_why
	_choices.primary_button().accessibility_description = who_why
	_refit()
	accessibility_name = " ".join(PackedStringArray([who_why, line])).strip_edges()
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


## The reason under the name ("The ground burned her."), from the label map by data.bond_interrupt.cause; "" for an unknown cause.
static func reason_line(cause: String, object_word: String, possessive_word: String) -> String:
	if not (cause in ["damage", "fear", "both"]):
		return ""
	var text := StageWhyText.text("ui", "bond_cause_" + cause).replace("{object}", object_word).replace("{possessive}", possessive_word) \
		.replace("{subject}", "he's" if possessive_word == "his" else "she's")
	return text.left(1).to_upper() + text.substr(1)


## The costs under each button title, in words (D-180), from data.bond_interrupt.costs. A cost that does not apply is left out.
static func _rescue_costs(costs_v: Variant) -> PackedStringArray:
	var costs: Dictionary = costs_v if costs_v is Dictionary else {}
	var out := PackedStringArray()
	for currency: String in ["ase", "ekwan"]:
		if int(costs.get(currency, 0)) > 0:
			out.append("%d %s" % [int(costs[currency]), StageWhyText.text("ui", "answer_cost_" + currency)])
	if int(costs.get("tending", 0)) > 0:
		out.append(StageWhyText.text("ui", "bond_cost_rest"))
	return out


static func _abandon_costs(costs_v: Variant) -> PackedStringArray:
	var costs: Dictionary = costs_v if costs_v is Dictionary else {}
	var out := PackedStringArray()
	# The last Echo cannot stay behind: the path ends instead (D-176).
	if bool(costs.get("ends_path", false)):
		out.append(StageWhyText.text("ui", "bond_cost_path_ends"))
	elif bool(costs.get("benched", false)):
		out.append(StageWhyText.text("ui", "bond_cost_sits_out"))
	if str(costs.get("bond", "")) == "thinner":
		out.append(StageWhyText.text("ui", "bond_cost_thinner"))
	return out


## The full line with full names and every bond: the tooltip and the accessible name.
static func bonds_line(bonds: Array) -> String:
	var entries := bond_entries(bonds)
	return " ".join(_sentences(entries, entries.map(func(e: Array) -> String: return e[1]), entries.size()))


## data.bond_interrupt.bonds as [phrase, full name]. Core sorts and filters them; this only reads.
static func bond_entries(bonds: Array) -> Array:
	var out: Array = []
	for b_v in bonds:
		if b_v is Dictionary:
			out.append([str((b_v as Dictionary).get("phrase", "")), str((b_v as Dictionary).get("name", ""))])
	return out


## One sentence per phrase over the first `shown` entries. "and N more" joins the last one only when every hidden
## partner has its phrase; else the count is its own sentence, so no hidden rival reads as a friend.
static func _sentences(entries: Array, names: Array, shown: int) -> PackedStringArray:
	var groups: Array = []  # [phrase, [names]], neighbours with one phrase joined
	for i in mini(shown, entries.size()):
		if groups.is_empty() or groups.back()[0] != entries[i][0]:
			groups.append([entries[i][0], []])
		(groups.back()[1] as Array).append(str(names[i]))
	var hidden := entries.size() - mini(shown, entries.size())
	var rest := entries.slice(mini(shown, entries.size()))
	var same := hidden > 0 and not groups.is_empty() and rest.all(func(e: Array) -> bool: return e[0] == groups.back()[0])
	var out: PackedStringArray = []
	for g in groups.size():
		var list: Array = groups[g][1]
		var tail := ""
		if same and g == groups.size() - 1:
			tail = StageWhyText.text("ui", "bond_choice_close_more").replace("{n}", str(hidden))
		elif list.size() > 1:
			tail = "%s %s" % [StageWhyText.text("ui", "bond_list_and"), list.back()]
			list = list.slice(0, -1)
		var sentence := "%s %s%s" % [groups[g][0], ", ".join(PackedStringArray(list)), "" if tail.is_empty() else " " + tail]
		# A short name ("Efua S.") already ends the sentence.
		out.append(sentence if sentence.ends_with(".") else sentence + ".")
	if hidden > 0 and not same:
		out.append(StageWhyText.text("ui", "bond_choice_close_more_sentence").replace("{n}", str(hidden)) + ".")
	return out


## The first name; "Delali O." when another party member, the stopped Echo included, has the same first name.
func _short_name(full: String) -> String:
	var first := full.get_slice(" ", 0)
	if _party_names.filter(func(n: String) -> bool: return n.get_slice(" ", 0) == first).size() < 2:
		return first
	return EchoCardItem.fit_words(full, full.length() - 1, func(t: String) -> float: return t.length())


## Sets the three text lines at `px` in a column `width` wide. The reason wraps at words and the bonds take up to 2 lines,
## 1 under a wrapped reason; what is left over is "and N more". True when nothing is left out and the block fits the bar.
func _fit_text(width: float, px: int) -> bool:
	_name_label.add_theme_font_size_override("font_size", px + 3)
	_cause_label.add_theme_font_size_override("font_size", px)
	_bonds_label.add_theme_font_size_override("font_size", px)
	var name_font := _name_label.get_theme_font("font")
	var shown_name := EchoCardItem.fit_words(_who, width, func(t: String) -> float: return name_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px + 3).x)
	_name_label.text = shown_name
	_name_label.tooltip_text = _who if shown_name != _who else ""
	var names: Array = _entries.map(func(e: Array) -> String: return _short_name(e[1]))
	var reason := _wrap(_cause_label, _reason, width, px)
	var shown := _entries.size()
	var bonds := PackedStringArray()
	var height := 0.0
	for attempt in 2:
		var room := 1 if reason.size() > 1 else 2
		shown = _entries.size()
		bonds = _wrap_sentences(_bonds_label, _sentences(_entries, names, shown), width, px)
		# Under a wrapped reason the partners can give up their names for "And 3 more.", so the reason is never cut (D-34).
		while shown > (0 if room == 1 else 1) and bonds.size() > room:
			shown -= 1
			bonds = _wrap_sentences(_bonds_label, _sentences(_entries, names, shown), width, px)
		height = name_font.get_height(px + 3) + _block_height(_cause_label, reason.size(), px) + _block_height(_bonds_label, bonds.size(), px) \
			+ (int(reason.size() > 0) + int(bonds.size() > 0)) * (_name_label.get_parent() as Control).get_theme_constant("separation")
		# Below the supported size only: a wrapped reason gives its second line to the bonds.
		if attempt > 0 or reason.size() < 2 or height <= _height_limit():
			break
		reason = PackedStringArray([reason[0] + "…"])
	_cause_label.text = "\n".join(reason)
	_cause_label.tooltip_text = _reason if reason.size() > 0 and reason[reason.size() - 1].ends_with("…") else ""
	_bonds_label.text = "\n".join(bonds)
	return shown == _entries.size() and reason.size() < 2 and height <= _height_limit()


## The bar is 80 high at every size, so the text block may use all but the border.
func _height_limit() -> float:
	return ShareSize.px(presentation, "bond_bar_height", _logical, 0.111, 80.0, 80.0) - 4.0


static func _block_height(label: Label, lines: int, px: int) -> float:
	return 0.0 if lines == 0 else lines * label.get_theme_font("font").get_height(px) + (lines - 1) * label.get_theme_constant("line_spacing")


## Over one line, each sentence starts its own line where the parts fit in no more lines; else the text breaks at words.
static func _wrap_sentences(label: Label, sentences: PackedStringArray, width: float, px: int) -> PackedStringArray:
	var joined := _wrap(label, " ".join(sentences), width, px)
	if joined.size() < 2:
		return joined
	var out := PackedStringArray()
	for sentence: String in sentences:
		if _wrap(label, sentence, width, px).size() > 1:
			return joined
		if not out.is_empty() and _wrap(label, out[-1] + " " + sentence, width, px).size() == 1:
			out[-1] += " " + sentence
		else:
			out.append(sentence)
	return out if out.size() <= joined.size() else joined


## `text` broken at word bounds to `width`, so the labels need no autowrap and no first layout pass.
static func _wrap(label: Label, text: String, width: float, px: int) -> PackedStringArray:
	var out := PackedStringArray()
	if text.is_empty():
		return out
	var para := TextParagraph.new()
	para.width = width
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	para.add_string(text, label.get_theme_font("font"), px)
	for i in para.get_line_count():
		var span := para.get_line_range(i)
		out.append(text.substr(span.x, span.y - span.x).strip_edges())
	return out


## `slot` is the action row's slot between the Sanctum button and Advance, and `center_y` the row's middle, in this bar's parent space.
## The bar fills the slot's width, is 80 high and sits centred on the row. Both buttons are one size; text takes the rest.
func place(slot: Rect2, center_y: float, logical_height: float) -> void:
	# Cap 80: the bottom region is 32 Steps + 12 + 56 buttons at every size, so a taller bar would cover the Steps row.
	var bar_h := ShareSize.px(presentation, "bond_bar_height", logical_height, 0.111, 80.0, 80.0)
	var panel := get_theme_stylebox("panel").get_minimum_size()
	_logical = logical_height
	var big := int(ShareSize.px(presentation, "bond_bar_text", logical_height, 0.0194, _TEXT_PX, 17.0))
	var row_sep := float((_text_area.get_parent() as Control).get_theme_constant("separation"))
	# The larger size only when everything still fits with it.
	for px: int in [big, _TEXT_PX]:
		var button_w := ShareSize.px(presentation, "bond_bar_button_width", logical_height, 0.2667, 154.0, 264.0)
		for label: Label in [_back_title, _keep_title]:
			label.add_theme_font_size_override("font_size", px + 4)
		for label: Label in [_back_cost, _keep_cost]:
			label.add_theme_font_size_override("font_size", px)
			var content := label.get_parent().get_parent() as MarginContainer
			# A cost line too long for the share widens both buttons together.
			var need := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x \
				+ content.get_theme_constant("margin_left") + content.get_theme_constant("margin_right")
			button_w = maxf(button_w, ceilf(need))
		button_w = roundf(button_w)
		var button_h := bar_h - panel.y
		_choices.presentation = {
			"height_share": 0.0, "height_floor_px": button_h, "height_cap_px": button_h,
			"primary_width_share": 0.0, "primary_width_floor_px": button_w, "primary_width_cap_px": button_w,
			"secondary_width_share": 0.0, "secondary_width_floor_px": button_w, "secondary_width_cap_px": button_w }
		_choices.apply_layout({ "logical_size": Vector2(0.0, logical_height) })
		var text_w := slot.size.x - panel.x - row_sep - 2.0 * button_w - _choices.get_theme_constant("separation")
		_text_area.custom_minimum_size.x = maxf(96.0, text_w)
		if _fit_text(_text_area.custom_minimum_size.x, px):
			break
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
