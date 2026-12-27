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

## True where there is room for the word "Health"; the small cards show the numbers only (D-24).
@export var show_word := true:
	set(v):
		show_word = v
		_write_numbers()

var _shown := 0
var _shown_max := 0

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


## The numbers on the bar. They can differ from `value` while a motion runs.
func set_numbers(shown: int, max_hp: int) -> void:
	_shown = shown
	_shown_max = max_hp
	_write_numbers()


## What the bar reads, as one line: "Health 31/97", or "31/97" on a small card. "" before the first numbers.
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
	var word := StageWhyText.text("ui", "health_bar_value") if show_word else "{x}"
	label.text = word.replace("{x}", str(_shown)) if _shown_max > 0 else ""
	max_label.text = "/%d" % _shown_max if _shown_max > 0 else ""
	accessibility_name = spoken()


## The share of the fill that is drawn, 0 to 1.
func fraction() -> float:
	return clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0


func is_low() -> bool:
	return value > 0.0 and value * 100.0 < float(get_theme_constant(&"low_percent", THEME_TYPE)) * max_value


## The colour of the fill at this health: low below the low line, middle up to half, high above.
func tint() -> Color:
	if is_low():
		return get_theme_color(&"low", THEME_TYPE)
	if value * 100.0 <= float(get_theme_constant(&"mid_percent", THEME_TYPE)) * max_value:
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
	fill.self_modulate = tint().lerp(Color.WHITE, flash)
	low_mark.visible = show_low_mark and is_low()
	accessibility_name = spoken()
