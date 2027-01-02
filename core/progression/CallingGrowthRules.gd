## CallingGrowthRules
## Pure static owner of the direction that a confirmed Calling gives to the growth of an Echo
## (balance core point 5). `cfg` is data.summoning.birth_stats.calling_growth, checked by
## ConfigValidator.validate_calling_growth at load. No RNG, no config reads, no save reads.
##
## Echo keys, written at the Calling choice: calling_fit (the compatibility tier) and
## calling_step (the step index of that moment).
##
## The effect of used skills, strain and Estranged is not built (core step C). They change the
## points or their Calling: that belongs in points() and direction_of().

class_name CallingGrowthRules
extends RefCounted

## Steps and new Standings behind an Echo: 0 at birth.
static func step_index(rank: int, level: int, steps_per_standing: int) -> int:
	return maxi(0, rank - 1) * steps_per_standing + maxi(0, level - 1)


## Direction points of an Echo at `rank` and `level`, chosen with tier `fit` at step index `chosen_at`.
## The start points come in full at the choice. Only Steps after the choice give points, and only they
## give back the start points that a poorer fit misses (Jeff 2026-12-29).
static func points(cfg: Dictionary, fit: String, chosen_at: int, rank: int, level: int) -> float:
	var starts: Dictionary = cfg["start_points"]
	if not starts.has(fit):
		return 0.0
	var since: int = maxi(0, step_index(rank, level, int(cfg["steps_per_standing"])) - chosen_at)
	var missing: float = float(starts["preferred"]) - float(starts[fit])
	var recovered: float = minf(missing, float(cfg["recovery_per_step"]) * float(since))
	return float(starts[fit]) + recovered + float(cfg["points_per_step"]) * float(since)


## { points, rates } for DerivedStatService.compute_stats(), {} without a Calling. An Echo whose Calling
## has no record of its choice counts as chosen at assumed_choice_standing with assumed_fit.
static func direction_of(echo: Dictionary, rank: int, level: int, cfg: Dictionary) -> Dictionary:
	var calling: String = str(echo.get("calling", ""))
	var rates: Dictionary = (cfg.get("rates", {}) as Dictionary).get(calling, {})
	if rates.is_empty():
		return {}
	var chosen_at: int = int(echo["calling_step"]) if echo.has("calling_step") \
		else step_index(int(cfg["assumed_choice_standing"]), 1, int(cfg["steps_per_standing"]))
	return { "points": points(cfg, str(echo.get("calling_fit", cfg["assumed_fit"])), chosen_at, rank, level),
		"rates": rates }
