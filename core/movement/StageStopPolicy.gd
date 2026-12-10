extends RefCounted
## Stage stop kinds and the journey "why" (V2-DIRECTIVE-002 design 3a, 8). Pure and static, no RNG.
## The seven player kinds live here, not in MovementResult.STOP_REASONS (shared with combat).
## spotted_ahead and paused_to_read both ride the result reason "interrupted".

const ExposureScript := preload("res://core/movement/StageExposureMap.gd")

const KINDS: Array = ["arrived_at", "capacity_spent", "interrupted", "spotted_ahead", "paused_to_read", "no_route", "held_up"]
const CAUSES: Array = ["echo", "terrain", "objective", "situation", "party", "directive"]
const PURPOSES: Array = ["advance", "reposition", "read"]
const ROUTES: Array = ["direct", "skirted"]
const REASON_CLASSES: Array = ["calling", "temperament", "fear", "morale", "steadied"]
const HAZARD_NOTES: Array = ["noticed", "missed", "slipped", "held", "burned"]
const HAZARD_LOGS: Array = ["missed_triggered", "missed_binding", "missed_burning", "noticed_avoided"]
const WHY_SLOTS: Array = ["cause", "purpose_family", "route_character", "stop_kind", "named_echo_name", "echo_reason_class", "hazard_note"]


## Read-only peek at the situations on cells the last fog lift added. They are still unrevealed:
## the post-walk sweep reveals them, so the walk never targets a find it just saw.
## Returns "spotted_ahead", "paused_to_read" or "". `reveal_kinds` switches each kind on (D-52 F2).
## Objective and combat finds are never noise and never a "paused_to_read".
static func classify_reveals(explore_map: Dictionary, new_cell_keys: Array, category_map: Dictionary,
		weights: Dictionary, reveal_kinds: Array, stop_cfg: Dictionary, width: float) -> String:
	if new_cell_keys.is_empty():
		return ""
	var fresh: Dictionary = {}
	for k in new_cell_keys:
		fresh[str(k)] = true
	var noise_width := _num(stop_cfg, "noise_width_min")
	var noise_weight := _num(stop_cfg, "noise_weight_max")
	var pause := false
	for s_v in _arr(explore_map.get("situations", [])):
		var s: Dictionary = s_v if s_v is Dictionary else {}
		if bool(s.get("revealed", false)) or bool(s.get("resolved", false)) or bool(s.get("passed", false)):
			continue
		var pos_v: Variant = s.get("pos", {})
		var pos: Dictionary = pos_v if pos_v is Dictionary else {}
		if not fresh.has("%d,%d" % [int(pos.get("col", 0)), int(pos.get("row", 0))]):
			continue
		var category := "objective" if bool(s.get("is_objective", false)) else str(category_map.get(str(s.get("type", "")), "intel"))
		if category == "objective" or category == ExposureScript.HOSTILE_CATEGORY:
			if reveal_kinds.has("spotted_ahead"):
				return "spotted_ahead"
			continue
		if reveal_kinds.has("paused_to_read") and not (width >= noise_width and float(weights.get(category, 1.0)) < noise_weight):
			pause = true
	return "paused_to_read" if pause else ""


## True when entering a cell of this exposure makes the party stop first (numbers.md section 7).
static func exposure_pause(exposure: float, tolerance: float, stop_willingness: float, pause_trigger: float) -> bool:
	return pause_trigger > 0.0 and exposure * (1.0 - clampf(tolerance, 0.0, 1.0)) * stop_willingness >= pause_trigger


## True when entering a cell of this known-hazard exposure makes the party stop first. Same formula as
## exposure_pause; only the trigger differs (`data.stages.hazards.stop.pause_trigger`).
static func hazard_stop(hazard_exposure: float, tolerance: float, stop_willingness: float, trigger: float) -> bool:
	return exposure_pause(hazard_exposure, tolerance, stop_willingness, trigger)


## Player stop kind for the end of a walk. `revealed_kind` (from classify_reveals or exposure_pause)
## wins. Reaching the target situation is "arrived_at" even though the result reason is "interrupted".
static func kind_for(reason: String, revealed_kind: String, at_target: bool) -> String:
	if revealed_kind != "":
		return revealed_kind
	match reason:
		"reached_destination":
			return "arrived_at"
		"interrupted":
			return "arrived_at" if at_target else "interrupted"
		"capacity_spent", "commitment_spent":
			return "capacity_spent"
		"no_route":
			return "no_route"
	return ""


## Allowed slots only; every value a String from its allowed set (the name is free text). No id, no number.
static func sanitise_why(why: Dictionary) -> Dictionary:
	var allowed := {"cause": CAUSES, "purpose_family": PURPOSES, "route_character": ROUTES, "stop_kind": KINDS, "echo_reason_class": REASON_CLASSES, "hazard_note": HAZARD_NOTES}
	var out: Dictionary = {}
	for slot in WHY_SLOTS:
		var v: Variant = why.get(slot, "")
		var text: String = v if v is String else ""
		out[slot] = text if slot == "named_echo_name" or (allowed[slot] as Array).has(text) else ""
	return out


## Hazard log token of one Advance (D-101, D-102, D-107, D-108), derived from the projected snapshot rows. Never stored.
## A missed beat wins, latest first; a burning beat counts only when the effect note is `burned` and a damage row sits on its cell.
## Else `noticed_avoided` when `avoided_beat` finds a beat. A noticed hazard that was entered, or where the party stopped on a ring cell, gives no token.
static func hazard_log(beats: Array, path: Array, note: String, damage: Array) -> String:
	for i in range(beats.size() - 1, -1, -1):
		var b: Dictionary = beats[i]
		if b.get("mode", "") != "missed":
			continue
		match b.get("type", ""):
			"unstable":
				return "missed_triggered"
			"binding":
				return "missed_binding"
			"burning":
				if note == "burned" and damage.any(func(d: Dictionary) -> bool: return d["col"] == b["col"] and d["row"] == b["row"]):
					return "missed_burning"
	return "noticed_avoided" if not avoided_beat(beats, path).is_empty() else ""


## The last noticed beat whose hazard the party PASSED (D-107, D-108), or {}. Core builds the log token and the `hazard_log_echo_id` key from it.
## Passed: the hazard cell is not on `path`; `k` is the first path index, from `max(step_index - 1, 0)`, within Chebyshev 1 of it
## (the D-18 ring); and some cell with index > k lies OUTSIDE that ring. A party that stops on any ring cell gets no token.
## `path` is destinations only, so step n is `path[n - 1]`. A beat at step 0 starts from the origin, which `path` does not hold.
static func avoided_beat(beats: Array, path: Array) -> Dictionary:
	for bi in range(beats.size() - 1, -1, -1):
		var b: Variant = beats[bi]
		if not (b is Dictionary) or (b as Dictionary).get("mode", "") != "noticed":
			continue
		var col := int((b as Dictionary).get("col", 0))
		var row := int((b as Dictionary).get("row", 0))
		var first := maxi(int((b as Dictionary).get("step_index", 0)) - 1, 0)
		var k := -1
		var entered := false
		var left_ring := false
		for i in path.size():
			var c: Variant = path[i]
			if not (c is Dictionary):
				continue
			var dc := int((c as Dictionary).get("col", -999)) - col
			var dr := int((c as Dictionary).get("row", -999)) - row
			entered = entered or (dc == 0 and dr == 0)
			var in_ring := maxi(absi(dc), absi(dr)) <= 1
			if k < 0 and i >= first and in_ring:
				k = i
			elif k >= 0 and not in_ring:
				left_ring = true
		if not entered and left_ring:
			return b
	return {}


## Saved `last_stop` shape check: only `kind`, `col`, `row`, `echo_id`, with a known kind or "".
## `echo_id` is internal (the UI finds the Echo card with it) and is never shown.
static func valid_stop(stop: Variant) -> bool:
	if not stop is Dictionary:
		return false
	for key in stop:
		if not ["kind", "col", "row", "echo_id"].has(key):
			return false
	var kind: Variant = stop.get("kind", "")
	var echo_id: Variant = stop.get("echo_id", "")
	if not kind is String or not (kind == "" or KINDS.has(kind)) or not echo_id is String:
		return false
	for key in ["col", "row"]:
		var v: Variant = stop.get(key, 0)
		if not (v is int or v is float):
			return false
	return true


static func _arr(v: Variant) -> Array:
	return v if v is Array else []


static func _num(d: Dictionary, key: String) -> float:
	var v: Variant = d.get(key, 0.0)
	return float(v) if v is int or v is float else 0.0
