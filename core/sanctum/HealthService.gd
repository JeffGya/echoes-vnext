class_name HealthService
extends RefCounted
## Lasting Echo health (V2-PROG-017). Pure static, no RNG, no clock: the caller passes the time in.
## The only place that reads or changes the health of a roster Echo.
## Stored on the roster Echo, and only while it means something, so a full Echo saves no health key:
##   health_lost   health points missing from max. Current health is derived, so a Step that raises max health
##                 also raises current health, and a new Echo is full.

const LOST_KEY := "health_lost"


## Effective max health. Gear (V2-ITEM-003) and house effects add here.
static func max_of(echo: Dictionary) -> int:
	var stats_v: Variant = echo.get("stats", {})
	return maxi(0, int((stats_v as Dictionary).get("max_hp", 0))) if stats_v is Dictionary else 0


## 1 to max. An Echo with no max health reads 0.
static func current_of(echo: Dictionary) -> int:
	var max_hp := max_of(echo)
	return clampi(max_hp - int(echo.get(LOST_KEY, 0)), mini(1, max_hp), max_hp)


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
