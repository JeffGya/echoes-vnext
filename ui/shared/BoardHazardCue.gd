class_name BoardHazardCue
extends RefCounted
## Pure timing and curve helpers for the hazard beats of the stage board (V2-STAGE-010 U4). No nodes, no scene access.
## `cfg` is snapshot data.presentation. A missing key reads DEFAULTS, which repeat data/balance.json.

const DEFAULTS := {
	"hazard_hold_noticed_seconds": 0.4,
	"hazard_noticed_swap_delay_seconds": 0.1,
	"hazard_swap_noticed_seconds": 0.2,
	"hazard_swap_missed_seconds": 0.08,
	"hazard_cue_seconds": 0.82,
	"hazard_unstable_in_seconds": 0.15,
	"hazard_unstable_hold_until_seconds": 0.4,
	"hazard_unstable_scale_from": 0.88,
	"hazard_burning_slot_seconds": 0.082,
	"hazard_burning_in_seconds": 0.08,
	"hazard_burning_hold_until_seconds": 0.5,
	"hazard_burning_plain_alpha": 0.7,
	"hazard_burning_pulse_base": 0.85,
	"hazard_burning_pulse_depth": 0.15,
	"hazard_burning_pulse_rate": 60.0,
	"hazard_binding_tighten_seconds": 0.18,
}


static func num(cfg: Dictionary, key: String) -> float:
	var v: Variant = cfg.get(key, DEFAULTS[key])
	return float(v) if v is int or v is float else float(DEFAULTS[key])


## The tween step a beat is released at: its step_index, kept inside the walk (0 = tween start).
static func release_step(step_index: int, seg_count: int) -> int:
	return clampi(step_index, 0, maxi(seg_count, 1))


## Pause of the walk at one step: one noticed hold when any noticed beat is released there, else 0.
static func hold_seconds(beats_at_step: Array, cfg: Dictionary) -> float:
	for b in beats_at_step:
		if str((b as Dictionary).get("mode", "")) == "noticed":
			return num(cfg, "hazard_hold_noticed_seconds")
	return 0.0


## True when the beat set of this turn has not played yet. hazard_beats persist until the next Advance (D-19).
static func should_play(turn_count: int, last_played_turn: int) -> bool:
	return turn_count != last_played_turn


static func swap_seconds(mode: String, cfg: Dictionary) -> float:
	return num(cfg, "hazard_swap_noticed_seconds" if mode == "noticed" else "hazard_swap_missed_seconds")


## Seconds from the release to the start of the swap: a noticed tile swaps while the party holds; a missed one at once.
static func swap_delay(mode: String, cfg: Dictionary) -> float:
	return num(cfg, "hazard_noticed_swap_delay_seconds") if mode == "noticed" else 0.0


## Length of the effect of one beat, from the release to the last change.
static func total_seconds(type: String, mode: String, tighten: bool, cfg: Dictionary) -> float:
	var swap_end := swap_delay(mode, cfg) + swap_seconds(mode, cfg)
	var end := swap_end
	if mode == "missed" and type != "binding":
		end = maxf(end, num(cfg, "hazard_cue_seconds"))
	if tighten:
		end = maxf(end, num(cfg, "hazard_binding_tighten_seconds"))
	return end


static func _ease_out(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)


## The picture `q` seconds after the release. Keys: old (alpha of the old tile), unstable, burn_a, burn_b (alpha of the
## cue overlays), unstable_scale, tight (alpha of the tightened frame). `tighten` is a binding hazard that ends tightened; it crossfades from q = 0, with the cue.
## Cues play for a missed beat only. A binding hazard has no overlay: its cue is the crossfade to the tightened frame.
static func frame(type: String, mode: String, tighten: bool, q: float, cfg: Dictionary) -> Dictionary:
	var out := { "old": 1.0, "unstable": 0.0, "burn_a": 0.0, "burn_b": 0.0, "unstable_scale": 1.0, "tight": 0.0 }
	var delay := swap_delay(mode, cfg)
	var swap := swap_seconds(mode, cfg)
	out["old"] = 1.0 - clampf((q - delay) / swap, 0.0, 1.0)
	if tighten:
		out["tight"] = _ease_out(q / num(cfg, "hazard_binding_tighten_seconds"))
	if mode != "missed":
		return out
	var d := num(cfg, "hazard_cue_seconds")
	if q < 0.0 or q > d:
		return out
	if type == "unstable":
		var t_in := num(cfg, "hazard_unstable_in_seconds")
		var hold := num(cfg, "hazard_unstable_hold_until_seconds")
		var e := _ease_out(q / t_in)
		out["unstable"] = e if q < t_in else (1.0 if q < hold else clampf(1.0 - (q - hold) / (d - hold), 0.0, 1.0))
		var from := num(cfg, "hazard_unstable_scale_from")
		out["unstable_scale"] = from + (1.0 - from) * e if q < t_in else 1.0
	elif type == "burning":
		var t_in := num(cfg, "hazard_burning_in_seconds")
		var hold := num(cfg, "hazard_burning_hold_until_seconds")
		var env := q / t_in if q < t_in else (1.0 if q < hold else clampf(1.0 - (q - hold) / (d - hold), 0.0, 1.0))
		var pulse := num(cfg, "hazard_burning_pulse_base") + num(cfg, "hazard_burning_pulse_depth") * sin(q * num(cfg, "hazard_burning_pulse_rate"))
		if int(floor(q / num(cfg, "hazard_burning_slot_seconds"))) % 2 == 0:
			out["burn_a"] = env * pulse
		else:
			out["burn_b"] = env * pulse * num(cfg, "hazard_burning_plain_alpha")
	return out


## Atlas region of one cell of a 2x2 atlas of BoardHazardTiles.CELL_SIZE.
static func region(coord: Vector2i) -> Rect2:
	return Rect2(Vector2(coord * BoardHazardTiles.CELL_SIZE), Vector2(BoardHazardTiles.CELL_SIZE))


## Top face of an atlas cell: the rows of the grid diamond, as high as the grid tile (64). The brick walls below it stay
## out, so a fading overlay never draws over the south neighbours.
static func face_region(coord: Vector2i, grid_tile_size: Vector2i) -> Rect2:
	var r := region(coord)
	r.size.y = grid_tile_size.y
	return r


## Position of a centred top-face sprite inside the art cell node: the face centre sits above the cell centre.
static func face_offset(grid_tile_size: Vector2i) -> Vector2:
	return Vector2(0.0, (grid_tile_size.y - BoardHazardTiles.CELL_SIZE.y) / 2.0)


## Centre of the art cell of a board cell, in board-local pixels. Godot draws a tile at centre - cell/2 - texture_origin
## (D-82), so a centred Sprite2D at centre - texture_origin covers the tile exactly.
static func art_centre(cell_centre: Vector2, grid_tile_size: Vector2i) -> Vector2:
	return cell_centre - Vector2(BoardHazardTiles.texture_origin(BoardHazardTiles.CELL_SIZE, grid_tile_size))
