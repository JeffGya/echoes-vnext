class_name BoardHazardCue
extends RefCounted
## Pure timing and curve helpers for the hazard beats of the stage board (V2-STAGE-010 U4). No nodes, no scene access.
## `cfg` is snapshot data.presentation. A missing key reads DEFAULTS, which repeat data/balance.json.

const DEFAULTS := {
	"hazard_hold_noticed_seconds": 0.4,
	"hazard_hold_cap_seconds": 0.8,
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
	"hazard_push_stop_seconds": 0.1,
	"hazard_push_slide_seconds": 0.14,
	"hazard_push_settle_seconds": 0.1,
	"hazard_push_telegraph_seconds": 0.1,
	"hazard_token_hitstop_seconds": 0.06,
	"hazard_token_flash_seconds": 0.2,
	"hazard_token_flash_strength": 0.85,
	"hazard_shake_unstable_strength": 1.0,
	"hazard_shake_unstable_seconds": 0.32,
	"hazard_shake_unstable_cycles": 2.5,
	"hazard_shake_unstable_decay": 5.0,
	"hazard_shake_binding_strength": 0.6,
	"hazard_shake_binding_seconds": 0.28,
	"hazard_shake_binding_cycles": 2.0,
	"hazard_shake_binding_decay": 6.0,
	"hazard_shake_burning_strength": 0.8,
	"hazard_shake_burning_seconds": 0.4,
	"hazard_shake_burning_cycles": 3.18,
	"hazard_shake_burning_decay": 6.0,
	"readiness_shake_strength": 0.5,
	"readiness_shake_seconds": 0.22,
	"readiness_shake_cycles": 2.5,
	"readiness_shake_decay": 5.0,
	"hazard_push_camera_linger_seconds": 0.3,
	"hazard_push_camera_catchup_seconds": 0.3,
	"hazard_token_label_flip_alpha": 0.3,
	"hazard_approach_min_seconds": 0.3,
	"hazard_reveal_lead_share": 0.5,
	"hazard_reveal_min_seconds": 0.15,
	"hazard_binding_tighten_delay_seconds": 0.1,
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


## Pause-fatigue guard (D-120): the noticed holds of one Advance add up to at most `cap`. Over the cap, every hold shrinks by
## cap / sum. Entry beats have no hold, so they are never in `holds`.
static func cap_holds(holds: Array, cap: float) -> Array:
	var sum := 0.0
	for h in holds:
		sum += float(h)
	if sum <= cap or sum <= 0.0:
		return holds
	return holds.map(func(h: Variant) -> float: return float(h) * cap / sum)


## True when the beat set of this turn has not played yet. hazard_beats persist until the next Advance (D-19).
static func should_play(turn_count: int, last_played_turn: int) -> bool:
	return turn_count != last_played_turn


static func swap_seconds(mode: String, cfg: Dictionary) -> float:
	return num(cfg, "hazard_swap_noticed_seconds" if mode == "noticed" else "hazard_swap_missed_seconds")


## Seconds from the release to the start of the swap: a noticed tile swaps while the party holds; a missed one at once.
static func swap_delay(mode: String, cfg: Dictionary) -> float:
	return num(cfg, "hazard_noticed_swap_delay_seconds") if mode == "noticed" else 0.0


## Length of the effect of one beat, from the release to the last change. `lead` is the reveal before the party enters (missed only).
static func total_seconds(type: String, mode: String, tighten: bool, cfg: Dictionary, lead: float = 0.0) -> float:
	var missed := mode == "missed"
	var arrive := lead if missed else 0.0
	var end := arrive if missed and lead > 0.0 else swap_delay(mode, cfg) + swap_seconds(mode, cfg)
	if missed and type != "binding":
		end = maxf(end, arrive + num(cfg, "hazard_cue_seconds") - (_cue_in(type, cfg) if lead > 0.0 else 0.0))
	if tighten:
		end = maxf(end, _tighten_start(mode, lead, cfg) + num(cfg, "hazard_binding_tighten_seconds"))
	return end


## Step time of every walk segment. `entering[i]` marks a segment that enters a missed hazard cell: it takes at least the approach
## minimum, so the player sees the party step toward the tile. The push segment (the last one when `push`) is not walked: 0.
static func segment_seconds(base: float, entering: Array, push: bool, cfg: Dictionary) -> Array[float]:
	var out: Array[float] = []
	for i in entering.size():
		if push and i == entering.size() - 1:
			out.append(0.0)
		else:
			out.append(maxf(base, num(cfg, "hazard_approach_min_seconds")) if entering[i] else base)
	return out


## Seconds before the party enters the cell at which the reveal starts: the last share of the approach segment, never under the
## minimum and never longer than the segment.
static func reveal_lead(approach: float, cfg: Dictionary) -> float:
	return minf(maxf(approach * num(cfg, "hazard_reveal_lead_share"), num(cfg, "hazard_reveal_min_seconds")), approach)


## Wait before the token impact of a binding hazard, so the tile is tight when the shake starts: the tighten delay and the
## tighten, less the hit-stop that comes first inside the impact.
static func binding_shake_wait(cfg: Dictionary) -> float:
	return maxf(num(cfg, "hazard_binding_tighten_delay_seconds") + num(cfg, "hazard_binding_tighten_seconds") - num(cfg, "hazard_token_hitstop_seconds"), 0.0)


static func _cue_in(type: String, cfg: Dictionary) -> float:
	return num(cfg, "hazard_unstable_in_seconds" if type == "unstable" else "hazard_burning_in_seconds")


## Cue clock for a reveal: the build-up of the cue fills the reveal (`q` < `lead`), so it is full when the party enters; after
## that the cue runs as it always did.
static func _cue_time(q: float, lead: float, t_in: float) -> float:
	if lead <= 0.0:
		return q
	return q * t_in / lead if q < lead else t_in + (q - lead)


## Seconds from the release until the tightened frame starts: the party enters at `lead`, the frame follows after the delay.
static func _tighten_start(mode: String, lead: float, cfg: Dictionary) -> float:
	if mode != "missed":
		return 0.0
	return lead + num(cfg, "hazard_binding_tighten_delay_seconds")


static func _ease_out(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)


## The picture `q` seconds after the release. Keys: old (alpha of the old tile), unstable, burn_a, burn_b (alpha of the
## cue overlays), unstable_scale, tight (alpha of the tightened frame). `tighten` is a binding hazard that ends tightened.
## `lead` is the reveal of a missed beat: the old tile fades out over it (full hazard when the party enters) and the cue builds
## up in it. A missed binding tightens `hazard_binding_tighten_delay_seconds` after the party enters; a noticed one from q = 0.
## Cues play for a missed beat only. A binding hazard has no overlay: its cue is the crossfade to the tightened frame.
static func frame(type: String, mode: String, tighten: bool, q: float, cfg: Dictionary, lead: float = 0.0) -> Dictionary:
	var out := { "old": 1.0, "unstable": 0.0, "burn_a": 0.0, "burn_b": 0.0, "unstable_scale": 1.0, "tight": 0.0 }
	var delay := swap_delay(mode, cfg)
	var swap := swap_seconds(mode, cfg)
	var reveal := mode == "missed" and lead > 0.0
	out["old"] = 1.0 - clampf(q / lead, 0.0, 1.0) if reveal else 1.0 - clampf((q - delay) / swap, 0.0, 1.0)
	if tighten:
		out["tight"] = _ease_out((q - _tighten_start(mode, lead, cfg)) / num(cfg, "hazard_binding_tighten_seconds"))
	if mode != "missed" or type == "binding":
		return out
	var t_in := _cue_in(type, cfg)
	var cue_q := _cue_time(q, lead if reveal else 0.0, t_in)
	var d := num(cfg, "hazard_cue_seconds")
	if cue_q < 0.0 or cue_q > d:
		return out
	if type == "unstable":
		var hold := num(cfg, "hazard_unstable_hold_until_seconds")
		var e := _ease_out(cue_q / t_in)
		out["unstable"] = e if cue_q < t_in else (1.0 if cue_q < hold else clampf(1.0 - (cue_q - hold) / (d - hold), 0.0, 1.0))
		var from := num(cfg, "hazard_unstable_scale_from")
		out["unstable_scale"] = from + (1.0 - from) * e if cue_q < t_in else 1.0
	elif type == "burning":
		var hold := num(cfg, "hazard_burning_hold_until_seconds")
		var env := cue_q / t_in if cue_q < t_in else (1.0 if cue_q < hold else clampf(1.0 - (cue_q - hold) / (d - hold), 0.0, 1.0))
		var pulse := num(cfg, "hazard_burning_pulse_base") + num(cfg, "hazard_burning_pulse_depth") * sin(cue_q * num(cfg, "hazard_burning_pulse_rate"))
		if int(floor(cue_q / num(cfg, "hazard_burning_slot_seconds"))) % 2 == 0:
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


# ─── Party token reaction (V2-STAGE-010 U4b) ─────────────────────────────────

static func _cell_key(c: Dictionary) -> String:
	return "%d,%d" % [int(c.get("col", 0)), int(c.get("row", 0))]


## What the token does in one walk, read from the path tail (D-26, D-31). The slip cell is the LAST cell of the path.
## Keys: push (bool), from, to (Vector2i hazard and slip cell), step (tween step after the push), impact ("" or the hazard
## type of the last cell: binding or burning), impact_step. A path that ends on the hazard cell has no push.
## `hazard_note` is travel_why.hazard_note: the impact plays only when the hazard fired. Core writes "held" when a binding
## hazard is entered and "burned" when a burn lands; a burn the ledger already spent writes no note (trigger_entry).
static func token_plan(path: Array, known: Array, hazard_note: String) -> Dictionary:
	var types := {}
	for k in known:
		if k is Dictionary:
			types[_cell_key(k)] = str((k as Dictionary).get("type", ""))
	var plan := { "push": false, "impact": "" }
	var n := path.size()
	if n == 0 or not (path[n - 1] is Dictionary):
		return plan
	var last: Dictionary = path[n - 1]
	if n >= 2 and path[n - 2] is Dictionary:
		var hz: Dictionary = path[n - 2]
		var from := Vector2i(int(hz.get("col", 0)), int(hz.get("row", 0)))
		var to := Vector2i(int(last.get("col", 0)), int(last.get("row", 0)))
		var d := to - from
		if types.get(_cell_key(hz), "") == "unstable" and maxi(absi(d.x), absi(d.y)) == 1:
			plan.merge({ "push": true, "from": from, "to": to, "step": n }, true)
	var t := str(types.get(_cell_key(last), ""))
	if (t == "binding" and hazard_note == "held") or (t == "burning" and hazard_note == "burned"):
		plan.merge({ "impact": t, "impact_step": n }, true)
	return plan


## The step that enters a hazard cell that was already KNOWN before this Advance, so it has no beat. Only the cell where the
## walk ends (or the push hazard before the slip) counts, and only when core wrote a hazard note: core fires a known hazard
## again on every entry (`trigger_entry` never reads `triggered`), and writes no note when nothing fired (a burn already spent).
## `skip` holds cell keys that have a beat this Advance. Returns [] or [{step, key, type}]; step is the tween step of the entry.
static func known_approach(path: Array, known: Array, hazard_note: String, skip: Dictionary) -> Array:
	if path.is_empty() or hazard_note == "":
		return []
	var idx := path.size() - (2 if token_plan(path, known, hazard_note)["push"] else 1)
	if idx < 0 or not (path[idx] is Dictionary):
		return []
	var key := _cell_key(path[idx])
	for k in known:
		var type := str((k as Dictionary).get("type", "")) if k is Dictionary else ""
		if type != "" and _cell_key(k) == key and not skip.has(key) and _note_fits(type, hazard_note):
			return [{ "step": idx + 1, "key": key, "type": type }]
	return []


## Core writes "held" for binding and unstable (no slip), "slipped" for an unstable slip, "burned" for a burn that fired.
static func _note_fits(type: String, note: String) -> bool:
	return note == "burned" if type == "burning" else (note == "held" or (type == "unstable" and note == "slipped"))


## True when a beat on `cell` carries trapped: the slip lands on an ambush (D-88).
static func is_trapped(beats: Array, cell: Vector2i) -> bool:
	for b in beats:
		if b is Dictionary and _cell_key(b) == "%d,%d" % [cell.x, cell.y] and bool((b as Dictionary).get("trapped", false)):
			return true
	return false


## The pause on the hazard cell before the push. A trap adds the telegraph.
static func push_stop_seconds(trapped: bool, cfg: Dictionary) -> float:
	return num(cfg, "hazard_push_stop_seconds") + (num(cfg, "hazard_push_telegraph_seconds") if trapped else 0.0)


static func push_total_seconds(trapped: bool, cfg: Dictionary) -> float:
	return push_stop_seconds(trapped, cfg) + num(cfg, "hazard_push_slide_seconds") + num(cfg, "hazard_push_settle_seconds")


## Seconds the camera adds after the settle: the rest of the linger (it counts from the end of the slide), then the catch-up.
static func camera_extra_seconds(cfg: Dictionary) -> float:
	return maxf(num(cfg, "hazard_push_camera_linger_seconds") - num(cfg, "hazard_push_settle_seconds"), 0.0) + num(cfg, "hazard_push_camera_catchup_seconds")


## The camera focus fraction (0 hazard cell, 1 slip cell) `q` seconds after the push lands: it waits out the rest of the linger,
## then eases out over the catch-up. One curve, so it can run beside a beat hold.
static func camera_t(q: float, cfg: Dictionary) -> float:
	var rest := maxf(num(cfg, "hazard_push_camera_linger_seconds") - num(cfg, "hazard_push_settle_seconds"), 0.0)
	return _ease_out((q - rest) / maxf(num(cfg, "hazard_push_camera_catchup_seconds"), 0.001))


## The token label turns dark ink while the flash is strong, so it stays readable on the cream blend.
static func label_dark(flash: float, cfg: Dictionary) -> bool:
	return flash > num(cfg, "hazard_token_label_flip_alpha")


## Hit-stop, then the flash. The camera shake runs on after it: the walk does not wait for the shake.
static func impact_seconds(cfg: Dictionary) -> float:
	return num(cfg, "hazard_token_hitstop_seconds") + num(cfg, "hazard_token_flash_seconds")


## Alpha of the light overlay on the token. Burning only: full strength through the hit-stop, then it falls over the flash.
static func flash_alpha(type: String, q: float, cfg: Dictionary) -> float:
	if type != "burning":
		return 0.0
	var stop := num(cfg, "hazard_token_hitstop_seconds")
	var dur := maxf(num(cfg, "hazard_token_flash_seconds"), 0.001)
	return num(cfg, "hazard_token_flash_strength") * (1.0 - clampf((q - stop) / dur, 0.0, 1.0))


## The camera shake of one kind (unstable, binding, burning, readiness): the `motion` of BoardCameraController.shake() and
## its strength. A hazard shake waits out the hit-stop; the readiness shake has no hit.
static func shake_motion(kind: String, cfg: Dictionary) -> Dictionary:
	var p := "readiness_shake_" if kind == "readiness" else "hazard_shake_%s_" % kind
	return {
		"seconds": num(cfg, p + "seconds"), "cycles": num(cfg, p + "cycles"), "decay": num(cfg, p + "decay"),
		"delay": 0.0 if kind == "readiness" else num(cfg, "hazard_token_hitstop_seconds"),
	}


static func shake_strength(kind: String, cfg: Dictionary) -> float:
	return num(cfg, "readiness_shake_strength" if kind == "readiness" else "hazard_shake_%s_strength" % kind)
