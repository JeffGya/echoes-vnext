class_name HealthService
extends RefCounted
## Lasting Echo health (V2-PROG-017). Pure static, no RNG, no clock: the caller passes the time in.
## The only place that reads or changes the health of a roster Echo.
## Stored on the roster Echo, and only while it means something, so a full Echo saves no health key:
##   health_lost   health points missing from max. Current health is derived, so a Step that raises max health
##                 also raises current health, and a new Echo is full.
## Stored on the Sanctum:
##   health_away   { path, lost: { echo_id: points missing when this path began } }: the party that is on a path.
##                 "Lost on this path" is measured from these values, so an old wound is not a new one.

const LOST_KEY := "health_lost"
const AWAY_KEY := "health_away"


## Effective max health. Gear (V2-ITEM-003) and house effects add here.
static func max_of(echo: Dictionary) -> int:
	var stats_v: Variant = echo.get("stats", {})
	return maxi(0, int((stats_v as Dictionary).get("max_hp", 0))) if stats_v is Dictionary else 0


## 1 to max. An Echo with no max health reads 0.
static func current_of(echo: Dictionary) -> int:
	var max_hp := max_of(echo)
	return clampi(max_hp - int(echo.get(LOST_KEY, 0)), mini(1, max_hp), max_hp)


## Points missing from max.
static func missing_of(echo: Dictionary) -> int:
	return max_of(echo) - current_of(echo)


## Lowers health, never below 1. Returns the points lost.
static func lose(echo: Dictionary, amount: int) -> int:
	return -_set_current(echo, current_of(echo) - maxi(0, amount))


## Raises health, never above max. Returns the points gained.
static func gain(echo: Dictionary, amount: int) -> int:
	return _set_current(echo, current_of(echo) + maxi(0, amount))


## Full health. Returns the points gained.
static func restore_full(echo: Dictionary) -> int:
	return _set_current(echo, max_of(echo))


static func _set_current(echo: Dictionary, value: int) -> int:
	var before := current_of(echo)
	var max_hp := max_of(echo)
	var after := clampi(value, mini(1, max_hp), max_hp)
	if after >= max_hp:
		echo.erase(LOST_KEY)
	else:
		echo[LOST_KEY] = max_hp - after
	return after - before


# ── The path ────────────────────────────────────────────────────────────────────

## The party enters the path `path_id`. A re-entry of the same path keeps the start values; a new path takes new ones.
static func depart(save_data: Dictionary, path_id: String) -> void:
	var sanctum := _sanctum(save_data)
	if sanctum.is_empty():
		return
	var old := _away(sanctum)
	var start: Dictionary = old.get("lost", {}) if str(old.get("path", "")) == path_id else {}
	var lost: Dictionary = {}
	for echo: Dictionary in _echoes(sanctum, sanctum.get("active_party_ids", [])):
		var id := str(echo.get("id", ""))
		lost[id] = int(start.get(id, missing_of(echo)))
	sanctum[AWAY_KEY] = { "path": path_id, "lost": lost }


## { echo_id: points lost on this path }, only for party Echoes that lost some.
static func path_losses(save_data: Dictionary) -> Dictionary:
	var sanctum := _sanctum(save_data)
	var start: Dictionary = _away(sanctum).get("lost", {})
	var out: Dictionary = {}
	for echo: Dictionary in _echoes(sanctum, sanctum.get("active_party_ids", [])):
		var id := str(echo.get("id", ""))
		var points := missing_of(echo) - int(start.get(id, 0))
		if points > 0:
			out[id] = points
	return out


## The party is in the Sanctum. TEMPORARY until the healing step: everyone is full at once, as before this story.
## Returns true when something changed.
static func return_home(save_data: Dictionary) -> bool:
	var sanctum := _sanctum(save_data)
	var changed := sanctum.erase(AWAY_KEY)
	for echo: Dictionary in _echoes(sanctum):
		changed = restore_full(echo) > 0 or changed
	return changed


static func _sanctum(save_data: Dictionary) -> Dictionary:
	var v: Variant = save_data.get("sanctum", {})
	return v if v is Dictionary else {}


static func _away(sanctum: Dictionary) -> Dictionary:
	var v: Variant = sanctum.get(AWAY_KEY, {})
	return v if v is Dictionary else {}


## Roster Echoes, all of them or only those in `ids`.
static func _echoes(sanctum: Dictionary, ids: Variant = null) -> Array:
	var roster_v: Variant = sanctum.get("roster", [])
	return (roster_v as Array).filter(func(e: Variant) -> bool:
		return e is Dictionary and (not (ids is Array) or (ids as Array).has(str((e as Dictionary).get("id", ""))))) if roster_v is Array else []
