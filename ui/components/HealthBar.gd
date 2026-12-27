class_name HealthBar
extends ProgressBar
## The one health bar (V2-PROG-017): the painted groove and fill of assets/ui/health_bar, the low mark and the number.
## Set `max_value` and `value` as on any ProgressBar, and set the number on `label`. The width comes from the parent.
## The art is 116 px high. It is laid out at that height and scaled down to the height of the bar, so its margins and
## the shader constants stay in art pixels. Colours and the two thresholds are in the theme type "HealthBar";
## `low_percent` there equals data.sanctum.health.low_share (a test holds them together).

const ART_HEIGHT := 116.0
const FILL_INSET := 18.0
const THEME_TYPE := &"HealthBar"
## The mark in a 20 by 20 box (mockup v1, HM-01): two solid marks that point down.
const _MARK := [
	[Vector2(2, 1), Vector2(10, 6), Vector2(18, 1), Vector2(18, 6), Vector2(10, 11), Vector2(2, 6)],
	[Vector2(2, 9), Vector2(10, 14), Vector2(18, 9), Vector2(18, 14), Vector2(10, 19), Vector2(2, 14)],
]

## False where the card already says why the Echo cannot fight, and in a fight layout with no badges.
@export var show_low_mark := true:
	set(v):
		show_low_mark = v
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
	low_mark.draw.connect(_draw_low_mark)
	_art.modulate.a = art_alpha
	_layout()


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


func _draw_low_mark() -> void:
	var s := low_mark.size.x / 20.0
	var fill_colour := low_mark.get_theme_color(&"font_color", &"HealthBarValue")
	var ink := low_mark.get_theme_color(&"font_outline_color", &"HealthBarValue")
	for shape: Array in _MARK:
		var points := PackedVector2Array()
		for p: Vector2 in shape:
			points.append(p * s)
		var ring := points.duplicate()
		ring.append(points[0])
		low_mark.draw_polyline(ring, ink, 2.4 * s, true)
		low_mark.draw_colored_polygon(points, fill_colour)
