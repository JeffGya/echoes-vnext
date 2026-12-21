class_name ActorStatusLine
extends HBoxContainer
## One Echo line on a Resolve card: "Name — [Status]", plus the Out pill when the Echo sat the fight out.
## The pill carries the word, so Out never relies on colour.

const EmotionPresentation := preload("res://ui/components/EmotionPresentation.gd")

@onready var _token: EchoToken = %Token
@onready var _name_label: Label = %NameLabel
@onready var _out_pill: PanelContainer = %OutPill
@onready var _out_pill_label: Label = %OutPillLabel


## `status` is the snapshot's emotional_status id; "" shows the name alone.
func set_actor(actor_name: String, status: String, out: bool) -> void:
	var status_word := EmotionPresentation.display_name(status) if status != "" else ""
	_name_label.text = "%s — [%s]" % [actor_name, status_word] if status != "" else actor_name
	_name_label.theme_type_variation = EmotionPresentation.text_theme(status) if status != "" else &""
	_out_pill.visible = out
	if out:
		_out_pill_label.text = StageWhyText.text("ui", "pill_out")
	var spoken := [actor_name, status_word, _out_pill_label.text if out else ""]
	accessibility_name = ", ".join(spoken.filter(func(part: String) -> bool: return part != ""))


func set_pill_text_px(px: int) -> void:
	_out_pill_label.add_theme_font_size_override("font_size", px)


func is_out() -> bool:
	return _out_pill.visible


## The round name token before the text, so the row lines up with the emotion rows.
func show_token(tint: Color) -> void:
	_token.set_echo(_name_label.text.get_slice(" — ", 0), tint)
	_token.visible = true


func set_token_px(px: float) -> void:
	_token.set_side_px(px)


func has_token() -> bool:
	return _token.visible
