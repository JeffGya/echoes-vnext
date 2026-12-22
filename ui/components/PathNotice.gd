# res://ui/components/PathNotice.gd
# A short notification on the path, in the Sanctum notice look (D-169). One line of text, no button; it takes no input.
# It is placed top centre, between the Travel pack card and the directive chip, under the top HUD.
class_name PathNotice
extends PanelContainer

const _TONES: Dictionary = { "positive": &"SanctumNoticePositive", "negative": &"SanctumNoticeNegative" }

@onready var _margin: MarginContainer = %NoticeMargin
@onready var _label: Label = %NoticeLabel

var _tween: Tween
var _still := false


func _ready() -> void:
	minimum_size_changed.connect(_shrink)


## `still` shows it at once and keeps it until cut(); else it fades in, holds and fades out on `pres`'s snippet times.
func show_line(text: String, tone: String, still: bool, pres: Dictionary) -> void:
	_kill()
	theme_type_variation = _TONES.get(tone, &"SanctumNoticeNeutral")
	_label.text = text
	_still = still
	visible = true
	modulate.a = 1.0 if still else 0.0
	if still:
		return
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, StopMarkMotion.pres(pres, "snippet_fade_in_seconds", 0.4))
	_tween.tween_interval(StopMarkMotion.pres(pres, "snippet_hold_seconds", 2.1))
	_tween.tween_property(self, "modulate:a", 0.0, StopMarkMotion.pres(pres, "snippet_fade_out_seconds", 0.5))
	_tween.tween_callback(hide)


## Under `hud`, centred on the screen, never into `left` or `right`. Sizes are shares of the logical height.
func place(screen: Vector2, hud: Rect2, left: Rect2, right: Rect2) -> void:
	var gap := ShareSize.px({}, "notice_gap", screen.y, 0.0111, 6.0, 12.0)
	var centre := screen.x * 0.5
	var free_w := 2.0 * (minf(centre - left.end.x, right.position.x - centre) - gap)
	var width := minf(ShareSize.px({}, "notice_width", screen.y, 0.667, 300.0, 720.0), free_w)
	var side := int(ShareSize.px({}, "notice_side", screen.y, 0.0167, 10.0, 18.0))
	var pad := int(ShareSize.px({}, "notice_pad", screen.y, 0.0083, 4.0, 7.0))
	for edge: String in ["margin_left", "margin_right"]:
		_margin.add_theme_constant_override(edge, side)
	for edge: String in ["margin_top", "margin_bottom"]:
		_margin.add_theme_constant_override(edge, pad)
	_label.add_theme_font_size_override("font_size", int(ShareSize.px({}, "notice_text", screen.y, 0.0208, 14.0, 21.0)))
	# The label wraps at this width from the first pass, so the panel does not measure it at no width and stay tall.
	var chrome := get_theme_stylebox("panel").get_minimum_size().x + 2.0 * side
	_label.custom_minimum_size.x = width - chrome
	_label.size = Vector2(width - chrome, 0.0)
	# A wrapped label keeps the height of its old width until its cached minimum is dropped, here and in each parent.
	_label.update_minimum_size()
	_margin.update_minimum_size()
	update_minimum_size()
	position = Vector2(floorf(centre - width * 0.5), ceilf(hud.end.y + gap))
	size = Vector2(width, 0.0)


## The next action: a still line goes at once, a moving one fades out over `fade_seconds`.
func cut(fade_seconds: float) -> void:
	var was_still := _still
	_kill()
	if was_still or not visible or modulate.a <= 0.0:
		hide()
		return
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, fade_seconds)
	_tween.tween_callback(hide)


## The screen was hidden: a timed line ends, a still one waits for the next action.
func drop_moving() -> void:
	if not _still:
		clear()


func clear() -> void:
	_kill()
	hide()


func _kill() -> void:
	_still = false
	if _tween != null and _tween.is_valid():
		_tween.kill()


## A panel keeps a larger size after its text needs less.
func _shrink() -> void:
	size.y = 0.0
