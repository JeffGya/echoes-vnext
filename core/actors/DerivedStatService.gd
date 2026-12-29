# res://core/actors/DerivedStatService.gd
# Pure static utility — computes the 6 base combat stats from traits, rank, and level.
#
# Contract:
# - No RNG, no OS time, no side effects.
# - Called by EchoFactory at birth (rank=1, level=1).
# - Called by progression handlers (PROG-003+) on level-up and rank-up.
# - EchoActor.from_echo() does NOT call this — it reads echo.stats as saved.
#
# Growth (balance core point 4). birth = the value from the traits alone.
#   max_hp, atk, def = birth x (step^growth_steps_per_standing x standing)^(rank-1) x step^(level-1)
#       with step = 1 + growth_step_rate, standing = 1 + growth_standing_rate. Rounded once, at the end.
#   int = birth + (rank-1)*int_per_rank + (all Steps)*int_per_level
#   agi, cha, speed = birth + (rank-1)*per_rank + (level-1)*per_level
# A Calling direction (CallingGrowthRules) then multiplies max_hp, atk and def by (1 + rate)^points
# and adds rate x points to agi, int, cha and speed (point 5).
# At birth (rank=1, level=1) every growth term is neutral.
#
# stat_cfg keys live under data.summoning.birth_stats in balance.json.
# All keys fall back to safe defaults — {} never crashes.

class_name DerivedStatService
extends RefCounted

## Computes the 6 base combat stats from traits, rank, level, and config.
##
## traits   — { "courage": int, "wisdom": int, "faith": int }
## rank     — int (1–10); must be >= 1
## level    — int (>= 1)
## stat_cfg — birth_stats config dict from balance.json (data.summoning.birth_stats)
## direction — CallingGrowthRules.direction_of(), {} = none
## traits are the birth traits: growth never follows a later trait change.
##
## Returns: { "max_hp": int, "atk": int, "def": int, "agi": int, "int": int, "cha": int, "speed": int }
static func compute_stats(
	traits:   Dictionary,
	rank:     int,
	level:    int,
	stat_cfg: Dictionary,
	direction: Dictionary = {}
) -> Dictionary:
	var courage: int = int(traits.get("courage", 0))
	var wisdom:  int = int(traits.get("wisdom",  0))
	var faith:   int = int(traits.get("faith",   0))

	# (rank-1) and (level-1) are 0 at birth — no delta added, backward compat preserved.
	var rank_bonus:  int = max(0, rank  - 1)
	var level_bonus: int = max(0, level - 1)

	var step: float = 1.0 + float(stat_cfg.get("growth_step_rate", 0.03))
	var per_standing: int = int(stat_cfg.get("growth_steps_per_standing", 4))
	var growth: float = pow(pow(step, per_standing) * (1.0 + float(stat_cfg.get("growth_standing_rate", 0.07))),
		float(rank_bonus)) * pow(step, float(level_bonus))
	var rates: Dictionary = direction.get("rates", {})
	var points: float = float(direction.get("points", 0.0))

	# ---- max_hp ----
	var max_hp: int = int(round(
		(float(stat_cfg.get("hp_base", 100))
		+ float(stat_cfg.get("hp_courage_mul", 0.25)) * float(courage)
		+ float(stat_cfg.get("hp_faith_mul", 0.15)) * float(faith))
		* growth * pow(1.0 + float(rates.get("max_hp", 0.0)), points)
	))
	max_hp = maxi(max_hp, int(stat_cfg.get("hp_min", 15)))

	# ---- atk ----
	var atk: int = maxi(1, int(round(
		(float(stat_cfg.get("atk_base", 4))
		+ float(stat_cfg.get("atk_courage_mul", 0.12)) * float(courage)
		+ float(stat_cfg.get("atk_faith_mul", 0.05)) * float(faith))
		* growth * pow(1.0 + float(rates.get("atk", 0.0)), points)
	)))

	# ---- def ----
	var def_v: int = maxi(0, int(round(
		(float(stat_cfg.get("def_base", 2))
		+ float(stat_cfg.get("def_wisdom_mul", 0.12)) * float(wisdom)
		+ float(stat_cfg.get("def_faith_mul", 0.08)) * float(faith))
		* growth * pow(1.0 + float(rates.get("def", 0.0)), points)
	)))

	# ---- agi ----
	var agi_base:        float = float(stat_cfg.get("agi_base",        2))
	var agi_wisdom_mul:  float = float(stat_cfg.get("agi_wisdom_mul",  0.08))
	var agi_courage_mul: float = float(stat_cfg.get("agi_courage_mul", 0.08))
	var agi_per_rank:    float = float(stat_cfg.get("agi_per_rank",    1))
	var agi_per_level:   float = float(stat_cfg.get("agi_per_level",   0))

	var agi: int = int(round(
		agi_base
		+ agi_wisdom_mul  * float(wisdom)
		+ agi_courage_mul * float(courage)
		+ agi_per_rank    * float(rank_bonus)
		+ agi_per_level   * float(level_bonus)
		+ float(rates.get("agi", 0.0)) * points
	))
	if agi < 0:
		agi = 0

	# ---- int ----
	var int_base:        float = float(stat_cfg.get("int_base",        4))
	var int_wisdom_mul:  float = float(stat_cfg.get("int_wisdom_mul",  0.22))
	var int_courage_mul: float = float(stat_cfg.get("int_courage_mul", 0.04))
	var int_per_rank:    float = float(stat_cfg.get("int_per_rank",    1))
	var int_per_level:   float = float(stat_cfg.get("int_per_level",   1))

	var intel: int = int(round(
		int_base
		+ int_wisdom_mul  * float(wisdom)
		+ int_courage_mul * float(courage)
		+ int_per_rank    * float(rank_bonus)
		+ int_per_level   * float(rank_bonus * per_standing + level_bonus)
		+ float(rates.get("int", 0.0)) * points
	))
	if intel < 0:
		intel = 0

	# ---- cha ----
	var cha_base:       float = float(stat_cfg.get("cha_base",        1))
	var cha_faith_mul:  float = float(stat_cfg.get("cha_faith_mul",   0.08))
	var cha_wisdom_mul: float = float(stat_cfg.get("cha_wisdom_mul",  0.08))
	var cha_per_rank:   float = float(stat_cfg.get("cha_per_rank",    1))
	var cha_per_level:  float = float(stat_cfg.get("cha_per_level",   0))

	var cha: int = int(round(
		cha_base
		+ cha_faith_mul  * float(faith)
		+ cha_wisdom_mul * float(wisdom)
		+ cha_per_rank   * float(rank_bonus)
		+ cha_per_level  * float(level_bonus)
		+ float(rates.get("cha", 0.0)) * points
	))
	if cha < 0:
		cha = 0

	# ---- speed ----
	var speed_base:        float = float(stat_cfg.get("speed_base",        2))
	var speed_courage_mul: float = float(stat_cfg.get("speed_courage_mul", 0.06))
	var speed_wisdom_mul:  float = float(stat_cfg.get("speed_wisdom_mul",  0.04))
	var speed_per_rank:    float = float(stat_cfg.get("speed_per_rank",    0))
	var speed_per_level:   float = float(stat_cfg.get("speed_per_level",   0))

	var speed: int = int(round(
		speed_base
		+ speed_courage_mul * float(courage)
		+ speed_wisdom_mul  * float(wisdom)
		+ speed_per_rank    * float(rank_bonus)
		+ speed_per_level   * float(level_bonus)
		+ float(rates.get("speed", 0.0)) * points
	))
	if speed < 1:
		speed = 1

	return {
		"max_hp": max_hp,
		"atk":    atk,
		"def":    def_v,
		"agi":    agi,
		"int":    intel,
		"cha":    cha,
		"speed":  speed,
	}
