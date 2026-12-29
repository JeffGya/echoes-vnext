## RealmGrowthRules
## Pure static owner of the Realm growth arithmetic: enemy level, enemy count and the objective values
## for a Realm position (1 to 10, "your nth Realm") and the stage share t (0 = first stage, 1 = last).
## `cfg` is balance.json data.combat.realm_growth, checked by ConfigValidator.validate_realm_growth at load.
## The caller keeps position 0 (opening Realm, keeper intro, no Realm) and an absent block away from here.
## No RNG, no config reads, no save reads.

class_name RealmGrowthRules
extends RefCounted


static func stage_share(stage_index: int, stage_count: int) -> float:
	if stage_count <= 1:
		return 0.0
	return clampf(float(stage_index) / float(stage_count - 1), 0.0, 1.0)


## The level of every enemy in the fight, with each term: { level, base, stage, replay }. A broken
## number; it follows the Realm only, never the party.
static func enemy_level(cfg: Dictionary, position: int, t: float, run_count: int) -> Dictionary:
	var base: float = 1.0 + float(cfg["level_per_position"]) * float(position - 1)
	if position >= int(cfg["level_bonus_position"]):
		base += float(cfg["level_bonus"])
	var stage: float = float(cfg["stage_level_gain"]) * t
	var replay := clampi(run_count, 0, int(cfg["replay_level_max"]))
	return { "level": base + stage + replay, "base": base, "stage": stage, "replay": replay }


## Enemies at the fight start, before the ambush share. `spawn_cfg` is data.combat.enemy_spawn_config.
## `party` = the player's own Echoes in the fight (no ally, spirit or structure). With
## cfg.party_enemy_ratio the count follows it: party times a percentage times the weight of the fight,
## rounded half up, 1 to `max`. Without that block the count comes from spawn_cfg and the mid and late
## stage bonus.
static func enemy_count(cfg: Dictionary, spawn_cfg: Dictionary, position: int, t: float, party: int,
		weight: float = 1.0) -> int:
	if cfg.has("party_enemy_ratio"):
		return clampi(roundi(exact_count(cfg, position, t, party, weight)), 1, int(cfg["party_enemy_ratio"]["max"]))
	var count := int(spawn_cfg.get("base_count_by_completion_index", {}).get(
		str(mini(position, 2)), spawn_cfg.get("default_base_count", 1)))
	if t >= float(cfg["count_mid_share"]):
		count += int(spawn_cfg.get("mid_count_bonus", 1))
	if t >= float(cfg["count_late_share"]):
		count += int(spawn_cfg.get("late_count_bonus", 1))
	return mini(count, int(spawn_cfg.get("max_count", 4)))


## The enemy count before rounding, at most `max`. Needs cfg.party_enemy_ratio.
static func exact_count(cfg: Dictionary, position: int, t: float, party: int, weight: float) -> float:
	var ratio: Dictionary = cfg["party_enemy_ratio"]
	var pct: int = int(ratio["base_pct"]) + roundi(float(ratio["stage_pct"]) * t) \
		+ int(ratio["position_pct"]) * (position - 1)
	return minf(float(ratio["max"]), float(party * pct) * weight / 100.0)


## Factor on health and attack of every enemy, so that the rounded count keeps the strength of the
## exact one. 1.0 without cfg.party_enemy_ratio.
static func number_factor(cfg: Dictionary, position: int, t: float, party: int, weight: float) -> float:
	if not cfg.has("party_enemy_ratio"):
		return 1.0
	var ratio: Dictionary = cfg["party_enemy_ratio"]
	var exact := exact_count(cfg, position, t, party, weight)
	return clampf(exact / float(clampi(roundi(exact), 1, int(ratio["max"]))),
		float(ratio["factor_min"]), float(ratio["factor_max"]))


## The objective_params that grow with the Realm, to lay over the objective_modes values.
## {} for a mode without growth. A key that is missing here keeps its objective_modes value.
static func objective_params(cfg: Dictionary, mode_key: String, position: int, t: float) -> Dictionary:
	var i := position - 1
	var steps: int = (i + roundi(t)) / 2
	var o: Dictionary = cfg["objectives"]
	var out: Dictionary = {}
	match mode_key:
		"recover":
			out["hold_rounds"] = mini(int(o["recover_hold_base"]) + steps, int(o["recover_hold_max"]))
		"protect":
			out["duration_turns"] = mini(int(o["protect_guard_base"]) + steps, int(o["protect_guard_max"]))
			out["entity_max_hp"] = int(o["protect_hp_base"]) + int(o["protect_hp_step"]) * i
		"purify_shrine":
			out["hold_rounds"] = mini(int(o["shrine_rite_base"]) + steps, int(o["shrine_rite_max"]))
			out["shrine_max_hp"] = int(value_at(o["shrine_hp_by_position"], i))
		"endure":
			out["enemies_per_echo"] = float(o["endure_ratio_base"]) \
				+ float(o["endure_ratio_step"]) * i + float(o["endure_ratio_stage"]) * t
			out["phase_fear_relief"] = maxi(0, int(o["endure_relief_base"]) - i / 2)
	if mode_key in ["recover", "protect"] and position >= int(o["reinforce_fast_from_position"]):
		out["reinforce_interval"] = int(o["reinforce_fast_interval"])
		out["reinforce_max_total"] = int(o["reinforce_fast_max_total"])
	return out


## The entry of a by-position array, clamped to the array size.
static func value_at(values: Array, i: int) -> Variant:
	return values[clampi(i, 0, values.size() - 1)]
