## EnemyStrengthRules
## Pure static owner of the strength of an enemy (balance core point 7). `cfg` is
## data.combat.enemy_strength, checked by ConfigValidator.validate_enemy_strength at load.
## `birth_stats` gives the Echo growth that the enemy growth follows. No config reads, no save reads.
## The only draw is health_mul(), on its own seed path, so no other draw moves.
##
## An enemy level L is a broken number: 1 at Realm position 0 and 1. levels_per_standing levels
## are one Standing.

class_name EnemyStrengthRules
extends RefCounted


## max_hp, atk, def, speed of one enemy of `template` ("vale_brute") at level `level`.
## form 0..1 = how far a special type is from a basic enemy. scale multiplies max_hp and atk.
static func stats(cfg: Dictionary, birth_stats: Dictionary, template: String, level: float,
		form: float = 1.0, scale: float = 1.0, health_mul: float = 1.0) -> Dictionary:
	var growth: float = growth_at(cfg, birth_stats, level)
	var special: Dictionary = (cfg["types"] as Dictionary).get(template, {})
	var basic_atk: float = float(cfg["attack"]) * growth \
		* (float(cfg["attack_constant"]) + float(cfg["attack_slope"]) * growth) \
		/ (float(cfg["attack_constant"]) + float(cfg["attack_slope"]))
	var hp: float = float(cfg["health"]) * growth * lerpf(1.0, float(special.get("health_mul", 1.0)), form)
	var atk: float = basic_atk * lerpf(1.0, float(special.get("attack_mul", 1.0)), form)
	var def_v: float = float(cfg["defence"]) + float(cfg["defence_per_level"]) * (level - 1.0) \
		+ float(special.get("defence_add", 0.0)) * form
	var speed_base: float = float(cfg["speed_base"])
	var speed: float = lerpf(speed_base, float(special.get("speed_base", speed_base)), form) \
		+ (level - 1.0) / float(cfg["levels_per_speed"])
	return {
		"max_hp": maxi(1, roundi(hp * scale * health_mul)),
		"atk": maxi(1, roundi(atk * scale)),
		"def": maxi(0, roundi(def_v)),
		"speed": maxi(1, roundi(speed)),
	}


## The approved Echo growth at Standing 1 + (level - 1) / levels_per_standing.
static func growth_at(cfg: Dictionary, birth_stats: Dictionary, level: float) -> float:
	var step: float = 1.0 + float(birth_stats.get("growth_step_rate", 0.03))
	var per_standing: float = pow(step, int(birth_stats.get("growth_steps_per_standing", 4))) \
		* (1.0 + float(birth_stats.get("growth_standing_rate", 0.07)))
	return pow(per_standing, (level - 1.0) / float(cfg["levels_per_standing"]))


## Gives every EnemyForceService unit of one group its "scale", so that the group is as strong as the
## same number of basic enemies. Strength = square root of health x attack. The special enemies keep
## their full strength and the others get weaker. If the others cannot pay (none of them, or nothing
## would be left), the whole group is scaled evenly.
static func balance_group(cfg: Dictionary, units: Array) -> void:
	var strengths: Array = units.map(func(u: Dictionary) -> float: return strength(cfg, u))
	var total := 0.0
	var special_total := 0.0
	var plain := 0
	for value: float in strengths:
		total += value
		if is_equal_approx(value, 1.0):
			plain += 1
		else:
			special_total += value
	var left: float = float(units.size()) - special_total
	var plain_scale: float = left / float(plain) if plain > 0 else 0.0
	for index in range(units.size()):
		if plain_scale > 0.0:
			units[index]["scale"] = plain_scale if is_equal_approx(strengths[index], 1.0) else 1.0
		else:
			units[index]["scale"] = float(units.size()) / total


## Strength of one unit against a basic enemy of the same level.
static func strength(cfg: Dictionary, unit: Dictionary) -> float:
	var special: Dictionary = (cfg["types"] as Dictionary).get(
		str(unit.get("template_id", "")).trim_prefix("enemy."), {})
	var form: float = float(unit.get("form", 1.0))
	return sqrt(lerpf(1.0, float(special.get("health_mul", 1.0)), form)
		* lerpf(1.0, float(special.get("attack_mul", 1.0)), form))


## The health of one enemy, 1 - health_spread to 1 + health_spread, fixed by the fight and its id.
static func health_mul(cfg: Dictionary, campaign_seed: CampaignSeed, encounter_id: String, enemy_id: String) -> float:
	if campaign_seed == null:
		return 1.0
	var spread: float = float(cfg["health_spread"])
	var rng := campaign_seed.get_rng("combat.enemy_health.%s.%s" % [encounter_id, enemy_id])
	return rng.randf_range(1.0 - spread, 1.0 + spread)
