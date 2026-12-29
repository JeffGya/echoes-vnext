## CallingGrowthRules
## Pure static owner of the direction that a confirmed Calling gives to the growth of an Echo
## (balance core point 5). `cfg` is data.summoning.birth_stats.calling_growth, checked by
## ConfigValidator.validate_calling_growth at load. No RNG, no config reads, no save reads.
##
## Echo keys, written at the Calling choice: calling_fit (the compatibility tier) and
## calling_step (the step index of that moment). Without them the Echo has no direction.
##
## The effect of used skills, strain and Estranged is not built (core step C). They change the
## points or their Calling: that belongs in points() and direction_of().

class_name CallingGrowthRules
extends RefCounted

## points_from: the Steps that give points count from this Standing, or from the Calling choice.
const FROM_STANDING := "standing"
const FROM_CHOICE := "choice"


## Steps and new Standings behind an Echo: 0 at birth.
static func step_index(rank: int, level: int, steps_per_standing: int) -> int:
	return maxi(0, rank - 1) * steps_per_standing + maxi(0, level - 1)


## Direction points of an Echo at `rank` and `level`, chosen with tier `fit` at step index `chosen_at`.
static func points(cfg: Dictionary, fit: String, chosen_at: int, rank: int, level: int) -> float:
	var starts: Dictionary = cfg["start_points"]
	if not starts.has(fit):
		return 0.0
	var per_standing: int = int(cfg["steps_per_standing"])
	var index: int = step_index(rank, level, per_standing)
	var counted_from: int = chosen_at if str(cfg["points_from"]) == FROM_CHOICE \
		else step_index(int(cfg["points_from_standing"]), 1, per_standing)
	var missing: float = float(starts["preferred"]) - float(starts[fit])
	# Missing start points come back only for Steps after the choice.
	var recovered: float = minf(missing, float(cfg["recovery_per_step"]) * float(maxi(0, index - chosen_at)))
	return float(starts[fit]) + recovered + float(cfg["points_per_step"]) * float(maxi(0, index - counted_from))


## { points, rates } for DerivedStatService.compute_stats(), {} without a direction.
static func direction_of(echo: Dictionary, rank: int, level: int, cfg: Dictionary) -> Dictionary:
	var calling: String = str(echo.get("calling", ""))
	var rates: Dictionary = (cfg.get("rates", {}) as Dictionary).get(calling, {})
	if rates.is_empty() or not echo.has("calling_fit"):
		return {}
	return { "points": points(cfg, str(echo["calling_fit"]), int(echo.get("calling_step", 0)), rank, level),
		"rates": rates }
