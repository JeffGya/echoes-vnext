class_name HealthService
extends RefCounted
## Lasting Echo health (V2-PROG-017). Pure static, no clock: the caller passes the time in.
## The one draw is `stop_rolls`, on its own seed stream.
## The only place that reads or changes the health of a roster Echo.
## Stored on the roster Echo, and only while it means something, so a full Echo saves no health key:
##   health_lost   health points missing from max. Current health is derived, so a Step that raises max health
##                 also raises current health, and a new Echo is full.
##   health_carry  the part of a point that healing still owes. Without it a floor on every update would cost
##                 low-health Echoes most of their healing.
##   fallen        true from a fall in a fight until the Sanctum (D-03): the Echo is Out, on the next paths too.
## Stored on the Sanctum:
##   health_away   { path, lost: { echo_id: points missing when this path began } }: the party that is on a path.
##                 "Lost on this path" is measured from these values, so an old wound is not a new one.
##   health_clock_unix  the time up to which healing is paid. One clock for the open and the closed game, moved by
##                 every payment, so no second counts twice.

const LOST_KEY := "health_lost"
const CARRY_KEY := "health_carry"
const FALLEN_KEY := "fallen"
const AWAY_KEY := "health_away"
const CLOCK_KEY := "health_clock_unix"
## A stop roll is 0 to this minus 1.
const STOP_ROLL_SIZE := 10000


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


## The share of max below which an Echo counts as low: the red bar and the top of the health stop. `cfg` is data.sanctum.health.
static func low_share(cfg: Dictionary) -> float:
	return clampf(float(cfg.get("low_share", 0.35)), 0.0, 1.0)


## True below the low share, and never for 0 health: a fallen fighter has her own look.
static func is_low(health: int, max_hp: int, cfg: Dictionary) -> bool:
	return health > 0 and health * 100 < roundi(low_share(cfg) * 100.0) * max_hp


## The health fields of one roster Echo in a snapshot: hp, max_hp, and only when true health_low and out_reason "fell".
static func view(echo: Dictionary, cfg: Dictionary) -> Dictionary:
	var out := { "hp": current_of(echo), "max_hp": max_of(echo) }
	if is_low(out["hp"], out["max_hp"], cfg):
		out["health_low"] = true
	if is_fallen(echo):
		out["out_reason"] = "fell"
	return out


## Lowers health, never below 1. Returns the points lost.
static func lose(echo: Dictionary, amount: int) -> int:
	return -_set_current(echo, current_of(echo) - maxi(0, amount))


## Raises health, never above max. Returns the points gained.
static func gain(echo: Dictionary, amount: int) -> int:
	return _set_current(echo, current_of(echo) + maxi(0, amount))


## Full health. Returns the points gained.
static func restore_full(echo: Dictionary) -> int:
	return _set_current(echo, max_of(echo))


## After a change of max health: the Echo keeps the share old_current / old_max, rounded half up.
## Full stays full, a hurt Echo stays hurt, and nobody drops to 0.
static func keep_share(echo: Dictionary, old_current: int, old_max: int) -> void:
	var max_hp := max_of(echo)
	if old_current >= old_max:
		restore_full(echo)
		return
	echo[LOST_KEY] = max_hp - clampi((2 * old_current * max_hp + old_max) / (2 * old_max), mini(1, max_hp), maxi(1, max_hp - 1))


static func _set_current(echo: Dictionary, value: int) -> int:
	var before := current_of(echo)
	var max_hp := max_of(echo)
	var after := clampi(value, mini(1, max_hp), max_hp)
	if after >= max_hp:
		echo.erase(LOST_KEY)
		echo.erase(CARRY_KEY)
	else:
		echo[LOST_KEY] = max_hp - after
	return after - before


# ── Fights ──────────────────────────────────────────────────────────────────────

## The health of the fight's Echoes goes to the roster. An actor that is no roster Echo (enemy, ally, spirit, shrine) is
## skipped. A dead Echo gets the fall instead.
static func write_fight(save_data: Dictionary, actors: Array, cfg: Dictionary) -> void:
	var by_id: Dictionary = {}
	for actor_v: Variant in actors:
		if actor_v is Dictionary and str((actor_v as Dictionary).get("faction", "")) == "echo":
			by_id[str((actor_v as Dictionary).get("id", ""))] = actor_v
	for echo: Dictionary in _echoes(_sanctum(save_data)):
		var actor: Dictionary = by_id.get(str(echo.get("id", "")), {})
		if actor.is_empty():
			continue
		if bool(actor.get("is_dead", false)):
			apply_fall(echo, cfg)
		else:
			_set_current(echo, int(actor.get("current_hp", 0)))


## What a fall in a fight costs (D-03). The one place that permadeath (V2-INFRA-005) replaces.
## Who is Out is read from StageBondInterrupt.out_ids, which adds the Echoes that stay behind.
static func apply_fall(echo: Dictionary, cfg: Dictionary) -> void:
	echo[FALLEN_KEY] = true
	_set_current(echo, int(floor(float(max_of(echo)) * float(cfg.get("fallen_share", 0.0)))))


static func is_fallen(echo: Dictionary) -> bool:
	return bool(echo.get(FALLEN_KEY, false))


# ── The path ────────────────────────────────────────────────────────────────────

## The party enters the path `path_id`. The healing up to now is paid first; then the party stops healing (D-05).
## A re-entry of the same path keeps the start values; a new path takes new ones.
static func depart(save_data: Dictionary, path_id: String, cfg: Dictionary, now_unix: int) -> void:
	var sanctum := _sanctum(save_data)
	if sanctum.is_empty():
		return
	heal_elapsed(save_data, cfg, now_unix)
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


## { echo_id: roll } for the health stop (D-15): one roll per Echo in `losses` on this path. It has its own seed stream, so
## a reload and every later Advance read the same number and no other draw moves.
static func stop_rolls(losses: Dictionary, realm_seed: int, stage_id: String) -> Dictionary:
	var rolls: Dictionary = {}
	for id: String in losses:
		rolls[id] = CampaignSeed.get_rng_from(realm_seed, "bond.health_stop.%s.%s" % [stage_id, id]).randi_range(0, STOP_ROLL_SIZE - 1)
	return rolls


## The party is in the Sanctum: the others are paid up to now, then the party heals with them again. Nobody is fallen now.
## Returns true when something changed that a save must keep.
static func return_home(save_data: Dictionary, cfg: Dictionary, now_unix: int) -> bool:
	var changed := not heal_elapsed(save_data, cfg, now_unix).is_empty()
	changed = _sanctum(save_data).erase(AWAY_KEY) or changed
	for echo: Dictionary in _echoes(_sanctum(save_data)):
		changed = echo.erase(FALLEN_KEY) or changed
	return changed


## Debug only (`health` commands): sets health to `percent` of max, at least 1 point. On a path, points taken away count
## as a new loss, so the health stop can fire on the next step. It never makes an Echo fall.
static func debug_set_share(save_data: Dictionary, echo: Dictionary, percent: int) -> void:
	var sanctum := _sanctum(save_data)
	var id := str(echo.get("id", ""))
	var lost: Dictionary = _away(sanctum).get("lost", {})
	var before := current_of(echo)
	var path_loss := maxi(0, missing_of(echo) - int(lost.get(id, 0)))
	var target := maxi(1, roundi(max_of(echo) * clampi(percent, 1, 100) / 100.0))
	restore_full(echo)
	lose(echo, max_of(echo) - target)
	if lost.has(id) and current_of(echo) < before:
		lost[id] = missing_of(echo) - (path_loss + before - current_of(echo))


# ── Healing ─────────────────────────────────────────────────────────────────────

## The only healing over time (D-04, D-05). Pays the time since the clock and moves the clock to `now_unix`.
## Open game: every Echo that is not away. Closed game (`offline`): everyone, on the Ase curve; the start value of a
## path that still goes on (an open result card) moves with the healing.
## `cfg` is ConfigService.get_health_cfg. `rate_mul` is the seam for house condition and institutions (V2-SANCTUM-004,
## V2-ECONOMY-002). Returns [{ echo_id, gained, became_full }] for the Echoes that gained health.
## A `now_unix` of 0 or less means the caller has no time: nothing happens. A clock in the future only resets.
static func heal_elapsed(save_data: Dictionary, cfg: Dictionary, now_unix: int, offline: bool = false, rate_mul: float = 1.0) -> Array:
	var rows: Array = []
	var sanctum := _sanctum(save_data)
	if sanctum.is_empty() or now_unix <= 0:
		return rows
	var seconds := maxi(0, now_unix - int(sanctum.get(CLOCK_KEY, now_unix)))
	sanctum[CLOCK_KEY] = now_unix
	var share := (closed_share(seconds, cfg) if offline else open_share(seconds, cfg)) * maxf(0.0, rate_mul)
	if share <= 0.0:
		return rows
	var away: Dictionary = _away(sanctum).get("lost", {})
	for echo: Dictionary in _echoes(sanctum):
		var id := str(echo.get("id", ""))
		if (away.has(id) and not offline) or missing_of(echo) == 0:
			continue
		var owed := float(max_of(echo)) * share + float(echo.get(CARRY_KEY, 0.0))
		var points := int(floor(owed + 0.000001))
		echo[CARRY_KEY] = maxf(0.0, owed - float(points))
		var gained := gain(echo, points)
		if away.has(id):  # the path goes on from the healed value, so a new loss counts in full
			away[id] = maxi(0, int(away[id]) - gained)
		if gained > 0:
			rows.append({ "echo_id": id, "gained": gained, "became_full": missing_of(echo) == 0 })
	return rows


## Share of max health healed by `seconds` with the game open. One payment covers at most open_cap_seconds.
static func open_share(seconds: int, cfg: Dictionary) -> float:
	return float(mini(seconds, int(cfg.get("open_cap_seconds", 0)))) * float(cfg.get("open_share_per_min", 0.0)) / 60.0


## Share of max health healed by `seconds` with the game closed: the Ase curve (EconomyAccrualService), without its floor to
## whole points. The rate starts at offline_start_factor of the open rate and falls in a straight line to 0 at the cap.
static func closed_share(seconds: int, cfg: Dictionary) -> float:
	var cap := float(cfg.get("offline_cap_seconds", 0.0))
	if cap <= 0.0:
		return 0.0
	var e := minf(float(seconds), cap)
	return float(cfg.get("open_share_per_min", 0.0)) / 60.0 * float(cfg.get("offline_start_factor", 0.0)) * (e - e * e / (2.0 * cap))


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
