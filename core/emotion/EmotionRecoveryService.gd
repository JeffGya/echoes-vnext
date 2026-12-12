# EmotionRecoveryService — V2-SANCTUM-001
# Time-based fear/morale recovery for roster echoes.
# Mirrors EconomyAccrualService pattern: pure static RefCounted, no RNG, no OS time, no UI deps.
#
# Recovery math (per echo):
#   morale_rate = cfg.morale_recovery_per_min / 60.0 * morale_multiplier
#   fear_rate   = cfg.fear_recovery_per_min   / 60.0 * fear_multiplier
#   effective   = _apply_decay(elapsed_seconds, offline_cap_seconds)
#     - elapsed ≤ cap/2 → full rate; elapsed > cap/2 → extra seconds count at 50%
#   morale_delta = roundi(morale_rate * effective)  → clamps at morale_base (ceiling)
#   fear_delta   = roundi(fear_rate   * effective)  → clamps at 0 (floor)
#   # SANCTUM-FEAR-BASE: swap 0 → echo["emotion"]["fear_base"] when that lands
#
# Modifier slot (D-23, D-68): recovery_modifiers.sources holds one entry per source key
#   { morale_mul, fear_mul, ticks }. The applied multiplier is the product of all entries in
#   sorted key order, clamped to data.emotion.recovery.compose [multiplier_floor, multiplier_cap]
#   when read. Each entry loses 1 tick per apply and is deleted at 0. The three top-level fields
#   are a cached, unclamped aggregate (ticks_remaining = largest entry ticks). A slot without
#   `sources` (old save, or a test seed) reads as one "legacy" entry.

class_name EmotionRecoveryService

extends RefCounted

const SOURCE_LEGACY := "legacy"


## Applies time-based fear/morale recovery to all roster echoes.
## Reads the composed recovery_modifiers sources; each entry loses one tick per call.
## Returns Array of { echo_id, morale_delta, fear_delta } — positive values indicate improvement.
## V2-PROG-010: cfg_data (full balance data block) optional — enables rank-based fear recovery bonus.
static func apply_recovery_from_elapsed(
	roster:          Array,
	elapsed_seconds: int,
	cfg:             Dictionary,
	fear_threshold:  int,
	logger:          StructuredLogger,
	t:               int,
	cfg_data:        Dictionary = {}
) -> Array:
	var results: Array = []
	if elapsed_seconds <= 0 or roster.is_empty():
		return results

	var cap_seconds  := int(cfg.get("offline_cap_seconds",     28800))
	var morale_per_min := float(cfg.get("morale_recovery_per_min", 1.0))
	var fear_per_min   := float(cfg.get("fear_recovery_per_min",   0.5))

	var effective := _apply_decay(elapsed_seconds, cap_seconds)
	var bounds := compose_bounds(cfg)

	for echo_v in roster:
		if not (echo_v is Dictionary):
			continue
		var echo: Dictionary = echo_v

		var emo_v: Variant = echo.get("emotion", {})
		if not (emo_v is Dictionary):
			continue
		var emo: Dictionary = emo_v

		var rm_v: Variant = echo.get("recovery_modifiers", {})
		var rm: Dictionary = rm_v if rm_v is Dictionary else {}
		var sources := _sources(rm)
		var agg := _aggregate(sources)
		var morale_mul := clampf(float(agg["morale_multiplier"]), bounds[0], bounds[1])
		var fear_mul   := clampf(float(agg["fear_multiplier"]),   bounds[0], bounds[1])

		var morale_rate := morale_per_min / 60.0 * morale_mul
		var fear_rate   := fear_per_min   / 60.0 * fear_mul

		var morale_current := int(emo.get("morale_current", 50))
		var morale_base    := int(emo.get("morale_base",    50))
		var fear_current   := int(emo.get("fear_current",   0))

		var morale_applied := 0
		var fear_applied   := 0

		# Morale recovers toward morale_base (ceiling)
		if morale_rate > 0.0 and morale_current < morale_base:
			var raw_delta := roundi(morale_rate * float(effective))
			if raw_delta > 0:
				var clamped := mini(morale_current + raw_delta, morale_base) - morale_current
				if clamped > 0:
					EmotionService.apply_morale_delta(echo, clamped, "recovery.settle", logger, t)
					morale_applied = clamped

		# Fear recovers toward 0 (floor)
		# SANCTUM-FEAR-BASE: swap 0 → echo["emotion"]["fear_base"] when that lands
		# V2-PROG-010: rank-based fear recovery bonus for mid-to-high rank echoes.
		var rank_fear_bonus: int = MaturityExpressionService.compute_sanctum_fear_recovery_bonus(echo, cfg_data) \
			if not cfg_data.is_empty() else 0
		if fear_rate > 0.0 and fear_current > 0:
			var raw_delta := roundi(fear_rate * float(effective)) + rank_fear_bonus
			if raw_delta > 0:
				var clamped := fear_current - maxi(fear_current - raw_delta, 0)
				if clamped > 0:
					EmotionService.apply_fear_delta(echo, -clamped, "recovery.settle", fear_threshold, logger, t)
					fear_applied = clamped

		# An entry with 0 ticks never expires, as the single slot behaved before D-23.
		if not sources.is_empty():
			var keys: Array = sources.keys()
			keys.sort()
			for key_v in keys:
				var entry: Dictionary = sources[key_v]
				var ticks := int(entry.get("ticks", 0))
				if ticks <= 0:
					continue
				entry["ticks"] = ticks - 1
				if ticks - 1 <= 0:
					sources.erase(key_v)
					logger.info(t, "emotion.recovery.modifier.expired", "Recovery modifier expired", {
						"echo_id": str(echo.get("id", "")),
						"source":  str(key_v),
					})
			rm["sources"] = sources
			_store_aggregate(rm)

		if morale_applied != 0 or fear_applied != 0:
			results.append({
				"echo_id":      str(echo.get("id", "")),
				"morale_delta": morale_applied,
				"fear_delta":   fear_applied,
			})

	return results


## Raw overwrite of the whole slot: every other source is dropped. Test oracles only (D-68);
## production writers use compose_modifier() or compound_modifier().
static func set_modifier(
	echo:       Dictionary,
	morale_mul: float,
	fear_mul:   float,
	ticks:      int,
	logger:     StructuredLogger,
	t:          int
) -> void:
	var rm := _slot(echo)
	rm["sources"] = { SOURCE_LEGACY: _entry(morale_mul, fear_mul, ticks) }
	_store_aggregate(rm)
	logger.info(t, "emotion.recovery.modifier.set", "Recovery modifier set", {
		"echo_id":           str(echo.get("id", "")),
		"morale_multiplier": morale_mul,
		"fear_multiplier":   fear_mul,
		"ticks_remaining":   ticks,
	})


## Writes this source's own entry and leaves every other source as it is. A second write from
## the same source replaces the first (values and ticks).
static func compose_modifier(
	echo:       Dictionary,
	source:     String,
	morale_mul: float,
	fear_mul:   float,
	ticks:      int,
	logger:     StructuredLogger,
	t:          int
) -> void:
	var rm := _slot(echo)
	var sources := _sources(rm)
	sources[source] = _entry(morale_mul, fear_mul, ticks)
	_commit(echo, rm, sources, source, logger, t)


## Institution writer (D-68 c): the entry multiplies its OWN previous value and resets its own
## ticks, so an occupant still compounds on each settle. The stored value is clamped to the
## compose bounds so it cannot grow without limit.
static func compound_modifier(
	echo:       Dictionary,
	source:     String,
	morale_mul: float,
	fear_mul:   float,
	ticks:      int,
	recovery_cfg: Dictionary,
	logger:     StructuredLogger,
	t:          int
) -> void:
	var bounds := compose_bounds(recovery_cfg)
	var rm := _slot(echo)
	var sources := _sources(rm)
	var prev: Dictionary = sources.get(source, {}) as Dictionary
	sources[source] = _entry(
		clampf(float(prev.get("morale_mul", 1.0)) * morale_mul, bounds[0], bounds[1]),
		clampf(float(prev.get("fear_mul",   1.0)) * fear_mul,   bounds[0], bounds[1]),
		ticks)
	_commit(echo, rm, sources, source, logger, t)


## [floor, cap] from data.emotion.recovery.compose. Defaults mirror data/balance.json.
static func compose_bounds(recovery_cfg: Dictionary) -> Array:
	var c_v: Variant = recovery_cfg.get("compose", {})
	var c: Dictionary = c_v if c_v is Dictionary else {}
	return [float(c.get("multiplier_floor", 0.25)), float(c.get("multiplier_cap", 2.25))]


## Unclamped product over the sources in sorted key order; ticks is the largest entry's.
static func _aggregate(sources: Dictionary) -> Dictionary:
	var keys: Array = sources.keys()
	keys.sort()
	var m := 1.0
	var f := 1.0
	var ticks := 0
	for key_v in keys:
		var e: Dictionary = sources[key_v]
		m *= float(e.get("morale_mul", 1.0))
		f *= float(e.get("fear_mul", 1.0))
		ticks = maxi(ticks, int(e.get("ticks", 0)))
	return { "morale_multiplier": m, "fear_multiplier": f, "ticks_remaining": ticks }


## The live sources dict of `rm`. A slot without `sources` is read as one legacy entry, built
## from the cached fields; an expired or neutral legacy slot gives no entry.
static func _sources(rm: Dictionary) -> Dictionary:
	var s_v: Variant = rm.get("sources", null)
	if s_v is Dictionary:
		return s_v
	var out: Dictionary = {}
	var m := float(rm.get("morale_multiplier", 1.0))
	var f := float(rm.get("fear_multiplier", 1.0))
	var ticks := int(rm.get("ticks_remaining", 0))
	if ticks > 0 or m != 1.0 or f != 1.0:
		out[SOURCE_LEGACY] = _entry(m, f, ticks)
	return out


static func _slot(echo: Dictionary) -> Dictionary:
	if not echo.has("recovery_modifiers") or typeof(echo["recovery_modifiers"]) != TYPE_DICTIONARY:
		echo["recovery_modifiers"] = {}
	return echo["recovery_modifiers"]


static func _entry(morale_mul: float, fear_mul: float, ticks: int) -> Dictionary:
	return { "morale_mul": morale_mul, "fear_mul": fear_mul, "ticks": maxi(ticks, 0) }


static func _store_aggregate(rm: Dictionary) -> void:
	var agg := _aggregate(rm["sources"])
	rm["morale_multiplier"] = agg["morale_multiplier"]
	rm["fear_multiplier"]   = agg["fear_multiplier"]
	rm["ticks_remaining"]   = agg["ticks_remaining"]


static func _commit(echo: Dictionary, rm: Dictionary, sources: Dictionary, source: String, logger: StructuredLogger, t: int) -> void:
	rm["sources"] = sources
	_store_aggregate(rm)
	var e: Dictionary = sources[source]
	logger.info(t, "emotion.recovery.modifier.composed", "Recovery modifier composed", {
		"echo_id":           str(echo.get("id", "")),
		"source":            source,
		"morale_mul":        e["morale_mul"],
		"fear_mul":          e["fear_mul"],
		"ticks":             e["ticks"],
		"morale_multiplier": rm["morale_multiplier"],
		"fear_multiplier":   rm["fear_multiplier"],
	})


# Two-step decay model (mirrors Ase offline accrual):
#   elapsed ≤ cap/2  → effective = elapsed      (full rate)
#   elapsed > cap/2  → extra seconds at 50%     (diminishing return)
static func _apply_decay(elapsed_seconds: int, cap_seconds: int) -> int:
	if cap_seconds <= 0:
		return elapsed_seconds
	var half_cap := cap_seconds / 2
	if elapsed_seconds <= half_cap:
		return elapsed_seconds
	var over := elapsed_seconds - half_cap
	return half_cap + over / 2
