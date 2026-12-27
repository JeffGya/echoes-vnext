class_name HealthBar
extends ProgressBar
## The one health bar (V2-PROG-017): the painted groove and fill of assets/ui/health_bar, the low mark and the number.
## Set `max_value` and `value` as on any ProgressBar, and the number with `set_numbers`. The width comes from the parent.
## The art is 116 px high. It is laid out at that height and scaled down to the height of the bar, so its margins and
## the shader constants stay in art pixels. Colours and the two thresholds are in the theme type "HealthBar";
## `low_percent` there equals data.sanctum.health.low_share (a test holds them together).

const ART_HEIGHT := 116.0
const FILL_INSET := 18.0
const THEME_TYPE := &"HealthBar"
## False where the card already says why the Echo cannot fight, and in a fight layout with no badges.
@export var show_low_mark := true:
	set(v):
		show_low_mark = v
		_refresh()

## The green of a recovery wash (mockup v1).
const _WASH := Color(0.345, 0.8, 0.533)
## How far toward white the fill goes in the one pulse after a recovery.
const _PULSE_FLASH := 0.35

## data.health_presentation of the last Sanctum snapshot (balance.json data.sanctum.health.presentation). Every bar, card
## and token takes its motion times from here; the defaults in the code are the same numbers.
static var motion_pres: Dictionary = {}

var _shown := 0
var _shown_max := 0
var _motion: Tween
var _mark_tween: Tween
var _was_low := false
var _wash := 0.0

## The health the colour and the low mark read while a motion moves the fill; -1 reads `value`. A motion holds the old
## health here and clears it when the fill arrives, so a passing value never looks low (V2-PROG-017).
var look := -1.0:
	set(v):
		look = v
		_refresh()

## Brightens the fill for a hit, 0 at rest.
var flash := 0.0:
	set(v):
		flash = v
		_refresh()
## Dims the painted parts only; the number keeps its contrast.
var art_alpha := 1.0:
	set(v):
		art_alpha = v
		if _art != null:
			_art.modulate.a = v

@onready var label: Label = %HpLabel
@onready var max_label: Label = %MaxLabel
@onready var _art: Control = %Art
@onready var _channel: NinePatchRect = %Channel
@onready var fill: NinePatchRect = %Fill
@onready var low_mark: Control = %LowMark
var _material: ShaderMaterial = null


func _ready() -> void:
	# Each bar needs its own fill material. A list that duplicates a template row would share it.
	_material = fill.material.duplicate() as ShaderMaterial
	fill.material = _material
	value_changed.connect(_refresh.unbind(1))
	changed.connect(_refresh)
	resized.connect(_layout)
	theme_changed.connect(_refresh)
	_art.modulate.a = art_alpha
	_write_numbers()
	_layout()


static func seconds(key: String, fallback: float) -> float:
	return StopMarkMotion.pres(motion_pres, key, fallback)


## The real health, at once. Ends any motion.
func show_health(hp: int, max_hp: int) -> void:
	_stop_motion()
	max_value = max_hp
	value = clampi(hp, 0, max_hp)
	look = -1.0
	set_numbers(int(value), max_hp)


## Health rises from `from` to `to` after `delay`. A recovery (`washed`) also turns the fill green and lifts the bar once.
## Reduced motion shows `to` at once.
func play_rise(from: int, to: int, max_hp: int, delay: float, duration: float, washed: bool) -> void:
	if StopMarkMotion.reduced or from >= to or not is_inside_tree():
		show_health(to, max_hp)
		return
	show_health(from, max_hp)
	settle_low_mark()
	look = from
	var power := maxf(1.0, seconds("rise_ease_power", 3.0))
	_motion = create_tween().set_parallel(true)
	_motion.tween_method(func(t: float) -> void:
		value = lerpf(from, to, 1.0 - pow(1.0 - t, power))
		set_numbers(int(value), max_hp), 0.0, 1.0, duration).set_delay(delay)
	# The colour and the low mark change once, when the fill has arrived.
	_motion.tween_callback(func() -> void: look = -1.0).set_delay(delay + duration)
	if not washed:
		return
	var wash_s := seconds("wash_seconds", 0.8)
	var peak := seconds("wash_peak_alpha", 0.75)
	var pulse := seconds("rise_pulse_seconds", 0.2)
	_motion.tween_method(_set_wash, 0.0, peak, wash_s * 0.2).set_delay(delay)
	_motion.tween_method(_set_wash, peak, 0.0, wash_s * 0.8).set_delay(delay + wash_s * 0.2)
	_motion.tween_property(self, "flash", _PULSE_FLASH, pulse * 0.5).set_delay(delay + duration)
	_motion.tween_property(self, "flash", 0.0, pulse * 0.5).set_delay(delay + duration + pulse * 0.5)


func _stop_motion() -> void:
	if _motion != null:
		_motion.kill()
		_motion = null
		flash = 0.0
		_set_wash(0.0)


## How far the running motion is, in seconds; `done` when no motion runs.
func motion_elapsed(done: float) -> float:
	return _motion.get_total_elapsed_time() if _motion != null and _motion.is_valid() else done


## Moves the motion that just started on by `seconds`.
func skip_motion(seconds_in: float) -> void:
	if _motion != null and seconds_in > 0.0:
		_motion.custom_step(seconds_in)


## Ends the pop or fade of the mark: it shows what `look` and `value` say now, with no motion.
func settle_low_mark() -> void:
	if _mark_tween != null:
		_mark_tween.kill()
	low_mark.modulate.a = 1.0
	low_mark.scale = Vector2.ONE
	low_mark.visible = _was_low


func _set_wash(amount: float) -> void:
	_wash = amount
	_refresh()


## The numbers on the bar. They can differ from `value` while a motion runs.
func set_numbers(shown: int, max_hp: int) -> void:
	_shown = shown
	_shown_max = max_hp
	_write_numbers()


## What the bar reads, as one line: "31/97" (D-33: numbers only on every bar; the spoken name keeps the word). "" before the first numbers.
func text() -> String:
	return label.text + max_label.text


## The bar said in words, for a screen reader: "Health 31/97, low Health".
func spoken() -> String:
	if _shown_max <= 0:
		return ""
	var line := StageWhyText.text("ui", "health_bar").replace("{x}", str(_shown)).replace("{y}", str(_shown_max))
	return line + ", " + StageWhyText.text("ui", "health_low_spoken") if is_low() and show_low_mark else line


func _write_numbers() -> void:
	if label == null:
		return
	label.text = str(_shown) if _shown_max > 0 else ""
	max_label.text = "/%d" % _shown_max if _shown_max > 0 else ""
	accessibility_name = spoken()


## The share of the fill that is drawn, 0 to 1.
func fraction() -> float:
	return clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0


func is_low() -> bool:
	var seen := _seen()
	return seen > 0.0 and seen * 100.0 < float(get_theme_constant(&"low_percent", THEME_TYPE)) * max_value


func _seen() -> float:
	return look if look >= 0.0 else value


## The colour of the fill at this health: low below the low line, middle up to half, high above.
func tint() -> Color:
	if is_low():
		return get_theme_color(&"low", THEME_TYPE)
	if _seen() * 100.0 <= float(get_theme_constant(&"mid_percent", THEME_TYPE)) * max_value:
		return get_theme_color(&"mid", THEME_TYPE)
	return get_theme_color(&"high", THEME_TYPE)


func _layout() -> void:
	if _art == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var k := size.y / ART_HEIGHT
	_art.scale = Vector2(k, k)
	_art.size = Vector2(size.x / k, ART_HEIGHT)
	_channel.size = _art.size
	fill.position = Vector2(FILL_INSET, FILL_INSET)
	fill.size = _art.size - Vector2(FILL_INSET, FILL_INSET) * 2.0
	_material.set_shader_parameter(&"extent", fill.size)
	_refresh()


func _refresh() -> void:
	if fill == null:
		return
	# Hidden at zero: the shader widens very low health, so it would still draw paint.
	fill.visible = fraction() > 0.0
	_material.set_shader_parameter(&"fraction", fraction())
	fill.self_modulate = tint().lerp(_WASH, _wash).lerp(Color.WHITE, flash)
	_show_low_mark(show_low_mark and is_low())
	accessibility_name = spoken()


## The mark pops in when health crosses the low line and fades out when it leaves. A bar that is not on screen, and
## reduced motion, change it at once.
func _show_low_mark(low: bool) -> void:
	if low == _was_low:
		return
	_was_low = low
	if _mark_tween != null:
		_mark_tween.kill()
	low_mark.modulate.a = 1.0
	low_mark.scale = Vector2.ONE
	if StopMarkMotion.reduced or not is_visible_in_tree() or _shown_max <= 0:
		low_mark.visible = low
		return
	_mark_tween = create_tween()
	if low:
		low_mark.visible = true
		low_mark.pivot_offset = low_mark.custom_minimum_size * 0.5
		_mark_tween.tween_method(func(t: float) -> void: low_mark.scale = Vector2.ONE * StopMarkMotion.back_out(t, 1.7),
			0.0, 1.0, seconds("low_pop_seconds", 0.25))
	else:
		_mark_tween.tween_property(low_mark, "modulate:a", 0.0, seconds("low_fade_seconds", 0.2))
		_mark_tween.tween_callback(low_mark.hide)
