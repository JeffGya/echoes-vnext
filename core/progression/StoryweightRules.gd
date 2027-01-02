## StoryweightRules
## Pure static owner of the Storyweight limit of a place (balance core B). `replay_cfg` is data.replay.
## No RNG, no save writes.

class_name StoryweightRules
extends RefCounted

const _EPSILON := 0.0001


## The strength of the enemies of one path as a Standing: 1 + (level - 1) / levels_per_standing.
## -1.0 = no limit: the visit is not a replay as it was. `balance_data` is the data block of balance.json.
static func place_standing(realm_model: Dictionary, save_realms: Dictionary, stage_index: int,
		balance_data: Dictionary) -> float:
	if RealmService.replay_mode(realm_model) != RealmService.REPLAY_AS_IT_WAS:
		return -1.0
	var combat: Dictionary = balance_data.get("combat", {})
	var growth: Dictionary = combat.get("realm_growth", {})
	var strength: Dictionary = combat.get("enemy_strength", {})
	var position := RealmService.difficulty_position(realm_model, save_realms)
	if growth.is_empty() or strength.is_empty() or position < 1:
		return -1.0
	var share := RealmGrowthRules.stage_share(stage_index, int(realm_model.get("stage_count", 1)))
	var level := float(RealmGrowthRules.enemy_level(growth, position, share,
		int(realm_model.get("run_count", 0)))["level"])
	return 1.0 + (level - 1.0) / float(strength["levels_per_standing"])


## The part of its Storyweight that an Echo of Standing `standing` gets in a place of `place` strength.
static func place_share(standing: int, place: float, replay_cfg: Dictionary) -> float:
	if place < 0.0 or float(standing) <= place + _EPSILON:
		return 1.0
	if float(standing) <= place + float(replay_cfg.get("place_above_standings", 0.0)) + _EPSILON:
		return float(replay_cfg.get("place_above_share", 0.0))
	return 0.0
