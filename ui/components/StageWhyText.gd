class_name StageWhyText
extends RefCounted
## Wording for the stage stop mark and the why card. All text lives in data/ui/stage_why_text.json.
## A missing key gives "". It never gives a token, an id or a number.

const _PATH := "res://data/ui/stage_why_text.json"
const _ROWS: Array[Array] = [
	["cause", "cause"],
	["purpose", "purpose_family"],
	["route", "route_character"],
]

## Log tokens that have approved text. A token that is not listed shows no row.
const _LOG_WIRED: Array[String] = ["noticed_avoided", "missed_triggered", "missed_binding", "missed_burning"]

static var _data: Dictionary = {}


static func text(group: String, token: String) -> String:
	if _data.is_empty():
		var file := FileAccess.open(_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if parsed is Dictionary else { "_": true }
	var g: Variant = _data.get(group, {})
	var v: Variant = (g as Dictionary).get(token, "") if g is Dictionary and not token.begins_with("_") else ""
	return v if v is String else ""


## One line from a list value, chosen by a stable hash of `key`. The same key always gives the same line.
## It uses no RNG and no save data. A String value gives itself.
static func pick(group: String, token: String, key: String) -> String:
	text(group, token)
	var g: Variant = _data.get(group, {})
	var v: Variant = (g as Dictionary).get(token, "") if g is Dictionary and not token.begins_with("_") else ""
	if v is Array and not (v as Array).is_empty():
		var a := v as Array
		return str(a[posmod(key.hash(), a.size())])
	return v if v is String else ""


## `why` with an unstable hold told apart from a binding hold: core writes the note "held" for both, and only the cell where the
## walk ends tells them apart (the slip has no side cell). `path` is data.traveled_path, `known` is data.known_hazards.
static func with_ground_note(why: Dictionary, path: Array, known: Array) -> Dictionary:
	if str(why.get("hazard_note", "")) != "held" or path.is_empty() or not (path[path.size() - 1] is Dictionary):
		return why
	var last: Dictionary = path[path.size() - 1]
	for k in known:
		if k is Dictionary and int(k.get("col", -1)) == int(last.get("col", -2)) and int(k.get("row", -1)) == int(last.get("row", -2)):
			if str(k.get("type", "")) == "unstable":
				var out := why.duplicate()
				out["hazard_note"] = "unstable_held"
				return out
	return why


## `why` plus facts read from the beats of this Advance (D-102): `noticing_name` (the Echo of the last noticed beat, a UI-only row),
## `avoided_name` (the Echo whose id core wrote in `why.hazard_log_echo_id`, D-109; the UI runs no avoided rule of its own),
## `beat_noticed`, `beat_missed`. Names come from party_preview by id. A name that cannot be found stays "". The id is never kept.
static func with_beats(why: Dictionary, beats: Array, preview: Array) -> Dictionary:
	var out := why.duplicate()
	var noticing := ""
	var has_noticed := false
	var has_missed := false
	for b in beats:
		if not (b is Dictionary):
			continue
		var mode := str(b.get("mode", ""))
		has_missed = has_missed or mode == "missed"
		if mode != "noticed":
			continue
		has_noticed = true
		noticing = _echo_name(preview, str(b.get("echo_id", "")))
	out["noticing_name"] = noticing
	out["avoided_name"] = _echo_name(preview, str(why.get("hazard_log_echo_id", "")))
	out["beat_noticed"] = has_noticed
	out["beat_missed"] = has_missed
	return out


static func _echo_name(preview: Array, echo_id: String) -> String:
	for p in preview:
		if echo_id != "" and p is Dictionary and str(p.get("id", "")) == echo_id:
			return str(p.get("name", ""))
	return ""


## True when `why` holds something to show: a non-empty text or a true flag. The derived keys of with_beats do not count.
static func has_entry(why: Dictionary) -> bool:
	for k in why:
		if str(k) in ["noticing_name", "avoided_name", "beat_noticed", "beat_missed", "hazard_log_echo_id"]:
			continue
		var v: Variant = why[k]
		if (v is bool and v) or (v is String and v != ""):
			return true
	return false


static func _flag(why: Dictionary, key: String) -> bool:
	var v: Variant = why.get(key, false)
	return v is bool and v


## The log row text, or "" for no row: an unknown token, an unwired token, or a line whose {name} has no Echo.
static func log_line(why: Dictionary) -> String:
	var token := str(why.get("hazard_log", ""))
	if not _LOG_WIRED.has(token):
		return ""
	var line := text("log", token)
	if line.contains("{name}"):
		var who := str(why.get("avoided_name", ""))
		return line.replace("{name}", who) if not who.is_empty() else ""
	return line


## The why card content: { title, rows }. Empty rows are left out. The order is: cause, purpose, route, ground, log, slowing,
## echo. At most six rows show, because the slowing row never shows beside the ground row. Row rules (a test holds each):
## 1. An effect note (hazard_note) wins. The derived noticed/missed row shows only when the note is empty (D-102).
## 2. With both a missed and a noticed beat, the missed row shows DECIDED (Jeff, D-105).
## 3. The derived row never shows beside a log row: the log row says the same fact.
## 4. The slowing row never shows beside an effect row (the builder never sends both; the card does not rely on it).
## 5. The unstable-hold line hides the log row only for `missed_triggered` (D-111, narrowed by D-112): "It holds." and "The ground
##    gave way under them." disagree. Other tokens stay: a passed hazard (`noticed_avoided`) is true beside "It holds." The hide sits
##    right after the log text is read, so rules 3 and 1 see an empty log row.
static func compose(why: Dictionary) -> Dictionary:
	var rows: Array[String] = []
	for pair in _ROWS:
		var line := text(pair[0], str(why.get(pair[1], "")))
		if not line.is_empty():
			rows.append(line)
	var echo_name := str(why.get("named_echo_name", ""))
	var ground := text("hazard", str(why.get("hazard_note", "")))
	if ground.contains("{name}"):
		ground = ground.replace("{name}", echo_name) if not echo_name.is_empty() else ""
	var log_text := log_line(why)
	if str(why.get("hazard_note", "")) == "unstable_held" and str(why.get("hazard_log", "")) == "missed_triggered":
		log_text = ""
	if ground.is_empty() and str(why.get("hazard_note", "")).is_empty() and log_text.is_empty():
		if _flag(why, "beat_missed"):
			ground = text("hazard", "missed")
		elif _flag(why, "beat_noticed") and not str(why.get("noticing_name", "")).is_empty():
			ground = text("hazard", "noticed").replace("{name}", str(why.get("noticing_name", "")))
	var effect_shown := not ground.is_empty() and not str(why.get("hazard_note", "")).is_empty()
	if not ground.is_empty():
		rows.append(ground)
	if not log_text.is_empty():
		rows.append(log_text)
	if _flag(why, "known_slowing") and not effect_shown:
		rows.append(text("known", "slowing"))
	var echo_line := text("echo_reason", str(why.get("echo_reason_class", "")))
	if echo_line.is_empty() and not echo_name.is_empty():
		echo_line = text("ui", "echo_named")
	if not echo_name.is_empty() and not echo_line.is_empty():
		rows.append(echo_line.replace("{name}", echo_name))
	return { "title": text("stop", str(why.get("stop_kind", ""))), "rows": rows }
