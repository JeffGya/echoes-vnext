# res://ui/screens/venture/PartyTokenLayer.gd
# Single-token Node2D drawn via _draw() with smooth lerp animation.
# Visual style and animation pattern match CombatTokenLayer / CombatTokenPresentationState.
#
# This layer is a child of BoardRoot, so it draws in board space and moves cell by cell while the
# camera follows it. In preview BoardRoot is scaled to fit; set_token_scale keeps the token at its
# screen size there. The traveled-path trail lives in GhostFootprintLayer.

extends Node2D

const CombatTokenPresentationStateScript := preload("res://ui/screens/combat/CombatTokenPresentationState.gd")

const ACTOR_ID      := "party"
const TOKEN_RADIUS  := 18.0
const TOKEN_COLOR   := Color(0.20, 0.45, 0.90)   # echo-faction blue — matches combat echo tokens
const SHADOW_COLOR  := Color(0.0, 0.0, 0.0, 0.38)
const OUTLINE_COLOR := Color(0.0, 0.0, 0.0, 0.65)
const LABEL_COLOR   := Color.WHITE
const _THEME        := preload("res://assets/theme/LivingTreeSystem.tres")
const MOVE_DURATION := 0.45
const FONT_SIZE     := 13
# Warm cream. It is far lighter than the blue body, so the flash reads without hue (deuteranopia safe).
const FLASH_COLOR   := Color(1.0, 0.86, 0.55)

var _pstate = CombatTokenPresentationStateScript.new()
var _token_scale := 1.0
var _flash := 0.0
var _label_dark := false
# D-11: a bond stop waits for the Keeper. A gold ring round the token: it breathes, or stays still and full in reduced motion.
const WAIT_COLOR := Color(0.831, 0.686, 0.216)
const WAIT_SECONDS := 1.6
var _waiting := false
var _wait_t := 0.0


## Hazard reaction: the alpha of the light overlay. The token never moves for a hit; the camera shakes instead (D-119).
func set_flash(flash: float, label_dark: bool = false) -> void:
	_flash = flash
	_label_dark = label_dark
	queue_redraw()


func set_waiting(on: bool) -> void:
	_waiting = on
	_wait_t = 0.0
	queue_redraw()


## The flat ground shadow under the token, in token space: mockup v4 draws a 40 x 16 ellipse 20 below the centre of a 50 token.
static func shadow_rect() -> Rect2:
	var d := TOKEN_RADIUS * 2.0
	return Rect2(Vector2(-0.4 * d, 0.4 * d - 0.16 * d), Vector2(0.8 * d, 0.32 * d))


## Multiplies the drawn size of the token. 1.0 in explore; 1 / BoardRoot scale in preview.
func set_token_scale(value: float) -> void:
	_token_scale = value
	queue_redraw()


## Where the token is drawn now, in this layer's space.
func display_position() -> Vector2:
	return _pstate.get_display_position(ACTOR_ID, Vector2.ZERO)


## Instantly place the token without animation (used on screen entry / preview mode).
func init_position(draw_pos: Vector2) -> void:
	_flash = 0.0
	_label_dark = false
	_pstate.reset()
	var token: Array[Dictionary] = [{
		"actor_id":      ACTOR_ID,
		"draw_pos":      draw_pos,
		"grid_pos":      { "col": 0, "row": 0 },
		"move_duration": 0.001,
	}]
	_pstate.apply_snapshot(token, {}, 0.0)
	queue_redraw()


## Animate the token from its current display position to draw_pos.
func set_party_position(draw_pos: Vector2, duration: float = MOVE_DURATION) -> void:
	var token: Array[Dictionary] = [{
		"actor_id":      ACTOR_ID,
		"draw_pos":      draw_pos,
		"grid_pos":      { "col": 0, "row": 0 },
		"move_duration": duration,
	}]
	_pstate.apply_snapshot(token, {}, 0.0)
	queue_redraw()


func _process(delta: float) -> void:
	if _waiting and not StopMarkMotion.reduced:
		_wait_t += delta
		queue_redraw()
	if _pstate.advance(delta):
		queue_redraw()


func _draw() -> void:
	var pos: Vector2 = display_position()
	draw_set_transform(pos, 0.0, Vector2(_token_scale, _token_scale))
	var shadow := shadow_rect()
	draw_ellipse(shadow.get_center(), shadow.size.x * 0.5, shadow.size.y * 0.5, SHADOW_COLOR)
	# Body
	draw_circle(Vector2.ZERO, TOKEN_RADIUS, TOKEN_COLOR)
	if _flash > 0.0:
		draw_circle(Vector2.ZERO, TOKEN_RADIUS, Color(FLASH_COLOR, _flash))
	# Outline
	draw_arc(Vector2.ZERO, TOKEN_RADIUS, 0.0, TAU, 32, OUTLINE_COLOR, 2.0, true)
	if _waiting:
		var level := 1.0 if StopMarkMotion.reduced else lerpf(0.45, 1.0, (sin(_wait_t * TAU / WAIT_SECONDS) + 1.0) * 0.5)
		draw_arc(Vector2.ZERO, TOKEN_RADIUS + 7.0, 0.0, TAU, 48, Color(WAIT_COLOR, level), 3.0, true)
	# Label
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-TOKEN_RADIUS, FONT_SIZE * 0.35),
		"P",
		HORIZONTAL_ALIGNMENT_CENTER,
		TOKEN_RADIUS * 2.0,
		FONT_SIZE,
		_THEME.get_color("ink", "ItemGlyphs") if _label_dark else LABEL_COLOR
	)
