# res://ui/components/FloatingNumber.gd
# A short loss number with two motions. `play`: it pops out of a path card top in a ballistic arc (D-114, D-117), theme
# StageDamageNumber, tunables from the snapshot; reduced motion is the caller's job. `play_token_hit`: it leaves a fight
# token along the hit (D-38), theme CombatDamageNumber, tunables from `token_pres`; it handles reduced motion itself.

class_name FloatingNumber
extends Label

const MINUS := "\u2212"
const _THEME: Theme = preload("res://assets/theme/LivingTreeSystem.tres")

## balance.json data.ui.combat_damage_number, set by AppRoot. Not in any snapshot, so no recorded hash holds it.
static var token_pres: Dictionary = {}

var _place: Callable
var _dir := Vector2.UP
var _still := false

var _tween: Tween
var _from := Vector2.ZERO
var _side := 1.0
var _vel := Vector2.ZERO
var _gravity := 0.0
var _p: Dictionary = {}
var _lean := 1.0
var _peak := 1.1


## Font side in px: a share of the logical height with a floor and a cap.
static func font_px(p: Dictionary, logical_height: float) -> float:
	var low := StopMarkMotion.pres(p, "damage_number_font_floor_px", 24.0)
	var high := maxf(low, StopMarkMotion.pres(p, "damage_number_font_cap_px", 32.0))
	return clampf(roundf(StopMarkMotion.pres(p, "damage_number_font_share", 0.045) * logical_height), low, high)


## Outline width in px: a share of the font side, with a floor and a cap.
static func outline_px(p: Dictionary, font: float) -> float:
	var low := StopMarkMotion.pres(p, "damage_number_outline_floor_px", 2.0)
	var high := maxf(low, StopMarkMotion.pres(p, "damage_number_outline_cap_px", 5.0))
	return clampf(roundf(StopMarkMotion.pres(p, "damage_number_outline_font_share", 0.15) * font), low, high)


## One shot's draws, taken from the bytes of a hash of `key` (the burn row's fields). No clock, no random numbers: the same key
## always gives the same shot. Each draw maps its byte into a config range; missing keys give a neutral shot.
## The delay jitter is capped at 0.8 x the stagger, so the order of the cards holds.
## Peak height = font x (arc_up x up)^2 / (2 x arc_gravity x gravity); the side never changes.
static func shot(p: Dictionary, key: String) -> Dictionary:
	var b := key.sha256_buffer()
	var d := func(i: int, lo_key: String, hi_key: String) -> float:
		return lerpf(StopMarkMotion.pres(p, lo_key, 1.0), StopMarkMotion.pres(p, hi_key, 1.0), float(b[i]) / 255.0)
	return {
		"vx": d.call(0, "damage_number_var_vx_min", "damage_number_var_vx_max"),
		"up": d.call(1, "damage_number_var_up_min", "damage_number_var_up_max"),
		"gravity": d.call(2, "damage_number_var_gravity_min", "damage_number_var_gravity_max"),
		"lean": d.call(3, "damage_number_var_lean_min", "damage_number_var_lean_max"),
		"pop_peak": d.call(4, "damage_number_var_pop_peak_min", "damage_number_var_pop_peak_max"),
		"start_x": (float(b[5]) / 127.5 - 1.0) * StopMarkMotion.pres(p, "damage_number_var_start_x_share", 0.0),
		"delay": minf(float(b[6]) / 255.0 * StopMarkMotion.pres(p, "damage_number_var_delay_max_seconds", 0.0),
			0.8 * StopMarkMotion.pres(p, "damage_number_stagger_seconds", 0.06)),
	}


## Loss only: a true minus sign and the amount.
static func loss_text(amount: int) -> String:
	return MINUS + str(absi(amount))


## Starts the number after `delay` seconds. `origin` is the centre of its bottom edge, in the parent's space.
## `side` is +1 (shoots right) or -1 (left); the caller derives it from the card's place. `key` seeds the shot (see `shot`);
## `card_width` scales the start offset along the card top.
func play(amount: int, origin: Vector2, delay: float, p: Dictionary, logical_height: float, side: float = 1.0,
		key: String = "", card_width: float = 0.0) -> void:
	stop()
	_p = p
	_side = side
	var font := font_px(p, logical_height)
	add_theme_font_size_override("font_size", int(font))
	add_theme_constant_override("outline_size", int(outline_px(p, font)))
	text = loss_text(amount)
	reset_size()
	pivot_offset = size * 0.5
	var sh := shot(p, key)
	_vel = Vector2(font * StopMarkMotion.pres(p, "damage_number_arc_vx_font_multiple", 3.65) * float(sh["vx"]),
		-font * StopMarkMotion.pres(p, "damage_number_arc_up_font_multiple", 8.1) * float(sh["up"]))
	_gravity = font * StopMarkMotion.pres(p, "damage_number_arc_gravity_font_multiple", 20.0) * float(sh["gravity"])
	_lean = float(sh["lean"])
	_peak = StopMarkMotion.pres(p, "damage_number_pop_scale_peak", 1.1) * float(sh["pop_peak"])
	_from = origin + Vector2(float(sh["start_x"]) * card_width, 0.0) - Vector2(size.x * 0.5, size.y)
	position = _from
	scale = Vector2.ONE * StopMarkMotion.pres(p, "damage_number_pop_scale_from", 0.55)
	rotation = 0.0
	modulate.a = 0.0
	visible = true
	var gone := StopMarkMotion.pres(p, "damage_number_gone_seconds", 1.1)
	_tween = create_tween()
	_tween.tween_method(_step, 0.0, gone, gone).set_delay(delay + float(sh["delay"]))
	_tween.tween_callback(stop)


static func token_value(key: String, fallback: float) -> float:
	return StopMarkMotion.pres(token_pres, key, fallback)


## Font side in px at a board zoom: the theme size (made for zoom 1) times the zoom, with a floor and a cap.
static func token_font_px(base: float, zoom: float) -> float:
	var low := token_value("font_floor_px", 14.0)
	return clampf(roundf(base * zoom), low, maxf(low, token_value("font_cap_px", 32.0)))


## `dir` points from the attacker to the hit token, or straight up. `place` gives the token's screen transform now
## (origin = token centre, scale = board zoom), so the number stays on the board when the camera moves.
func play_token_hit(amount: int, dir: Vector2, place: Callable) -> void:
	stop()
	theme_type_variation = &"CombatDamageNumber"
	_dir = dir
	_place = place
	_still = StopMarkMotion.reduced
	text = loss_text(amount)
	rotation = 0.0
	scale = Vector2.ONE
	visible = true
	_token_step(0.0)
	var gone := token_value("gone_seconds", 1.5)
	_tween = create_tween()
	_tween.tween_method(_token_step, 0.0, gone, gone)
	_tween.tween_callback(stop)


## `a` is the seconds since contact (mockup combat-shared-actions, healthFeedback).
func _token_step(a: float) -> void:
	var xf: Transform2D = _place.call()
	# Read the theme itself: get_theme_*() on this node returns the override set below.
	var base := float(_THEME.get_font_size(&"font_size", &"CombatDamageNumber"))
	var font := token_font_px(base, xf.get_scale().x)
	var k := font / base
	add_theme_font_size_override("font_size", int(font))
	add_theme_constant_override("outline_size", int(roundf(_THEME.get_constant(&"outline_size", &"CombatDamageNumber") * k)))
	reset_size()
	var offset := Vector2(0.0, token_value("start_y_px", -4.0))
	var fade_start := token_value("fade_out_start_seconds", 1.1)
	modulate.a = 1.0
	if not _still:
		var m := clampf(a / maxf(0.001, token_value("move_seconds", 1.0)), 0.0, 1.0)
		var e := m * m * (3.0 - 2.0 * m)
		offset += _dir * Vector2(token_value("travel_x_px", 40.0), token_value("travel_y_px", 25.0)) * e
		offset.y -= token_value("rise_px", 10.0) * m
		modulate.a = clampf(a / maxf(0.001, token_value("fade_in_seconds", 0.08)), 0.0, 1.0) \
			* (1.0 - clampf((a - fade_start) / maxf(0.001, token_value("gone_seconds", 1.5) - fade_start), 0.0, 1.0))
	var at := xf.origin + offset * k - Vector2(size.x * 0.5, get_theme_font("font").get_ascent(int(font)))
	# A token on screen never loses its number over the top edge.
	position = Vector2(at.x, maxf(at.y, 0.0) if xf.origin.y >= 0.0 else at.y)


## Cuts the motion and hides the number.
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false
	modulate.a = 0.0
	scale = Vector2.ONE
	rotation = 0.0


## `a` is the seconds since the number started.
func _step(a: float) -> void:
	var fade_in := maxf(0.001, StopMarkMotion.pres(_p, "damage_number_fade_in_seconds", 0.05))
	var out_start := StopMarkMotion.pres(_p, "damage_number_fade_out_start_seconds", 0.75)
	var gone := StopMarkMotion.pres(_p, "damage_number_gone_seconds", 1.1)
	modulate.a = clampf(a / fade_in, 0.0, 1.0) * (1.0 - clampf((a - out_start) / maxf(0.001, gone - out_start), 0.0, 1.0))
	var from := StopMarkMotion.pres(_p, "damage_number_pop_scale_from", 0.55)
	var pop := StopMarkMotion.back_out(clampf(a / maxf(0.001, StopMarkMotion.pres(_p, "damage_number_pop_seconds", 0.15)), 0.0, 1.0),
		StopMarkMotion.pres(_p, "damage_number_pop_overshoot", 2.2))
	scale = Vector2.ONE * (from + (_peak - from) * pop)
	position = _from + Vector2(_side * _vel.x * a, _vel.y * a + 0.5 * _gravity * a * a)
	rotation_degrees = _side * minf(a, StopMarkMotion.pres(_p, "damage_number_arc_lean_cap_seconds", 0.7)) \
		* StopMarkMotion.pres(_p, "damage_number_arc_lean_degrees", 30.0) * _lean
