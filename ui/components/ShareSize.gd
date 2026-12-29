class_name ShareSize
extends RefCounted
## A size in px as a share of the logical screen height, with a floor and a cap: round(share x height) clamped.
## The presentation keys `<token>_share`, `<token>_floor_px` and `<token>_cap_px` override the literals, which apply when a key is missing.

## balance.json data.ui.share_sizes, set by AppRoot. Not in any snapshot, so no recorded hash holds it.
static var ui_pres: Dictionary = {}


static func px(pres: Dictionary, token: String, logical_height: float, share: float, floor_px: float, cap_px: float) -> float:
	var low := _num(pres, token + "_floor_px", floor_px)
	var high := _num(pres, token + "_cap_px", cap_px)
	return clampf(roundf(_num(pres, token + "_share", share) * logical_height), low, maxf(low, high))


static func _num(p: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = p.get(key, fallback)
	return float(v) if v is int or v is float else fallback
