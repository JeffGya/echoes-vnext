class_name StopGlyphs
extends RefCounted
## The seven stop kinds and their glyph textures. A kind outside the set gives null (no glyph).

## Focus ring of the two controls that can hold a stop mark. The theme has no colour for it.
const FOCUS_RING := Color("#F5F1E7")
const KINDS: Array[String] = ["arrived_at", "capacity_spent", "interrupted", "spotted_ahead", "paused_to_read", "no_route", "held_up"]


static func texture(kind: String) -> Texture2D:
	return load("res://assets/ui/stage_stop_glyphs/stop_%s.png" % kind) as Texture2D if KINDS.has(kind) else null


## Glyph side in px: round(share x logical height), clamped to the floor and the cap. `token` is "glyph_card" or "glyph_why";
## the keys are in data.stages.presentation. The literals are the PROPOSED DEFAULTS and only apply when a key is missing.
static func size_px(pres: Dictionary, token: String, logical_height: float) -> float:
	var card := token == "glyph_card"
	var share := _num(pres, token + "_share", 0.03 if card else 0.04)
	var low := _num(pres, token + "_floor_px", 24.0 if card else 28.0)
	var high := _num(pres, token + "_cap_px", 26.0 if card else 40.0)
	return clampf(roundf(share * logical_height), low, maxf(low, high))


static func _num(p: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = p.get(key, fallback)
	return float(v) if v is int or v is float else fallback
