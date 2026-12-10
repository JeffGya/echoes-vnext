extends RefCounted
## One look of the party at one hidden hazard (V2-STAGE-010 B3). Pure and static: no state, no tick.
## `party` entries: {id, family, dominant_vector, judgment, int, agi, lean}. `lean` is the signed band lean.
## `directive_look`: {stop_willingness}. `cfg` is data.stages.hazards plus a `stop_short` key (data.actor.stop_short).
## The jitter comes from a seed stream keyed by hazard and distance: the same look always gives the same jitter.
## D-74: each hazard also has one fixed stealth roll; a hazard with roll >= look.max_notice_share is never noticed.

const _STREAM := "stage.%d.explore.hazard.%d.look.%d"
const _STEALTH_STREAM := "stage.%d.explore.hazard.%d.stealth"


static func _num(d: Variant, key: String) -> float:
	var v: Variant = (d as Dictionary).get(key, 0.0) if d is Dictionary else 0.0
	return float(v) if v is int or v is float else 0.0


static func _sub(d: Variant, key: String) -> Dictionary:
	var v: Variant = (d as Dictionary).get(key, {}) if d is Dictionary else {}
	return v if v is Dictionary else {}


## The number after the last dot of a `haz.<index>` id; -1 when there is none.
static func hazard_index(hazard: Dictionary) -> int:
	var tail: String = str(hazard.get("id", "")).split(".")[-1]
	return int(tail) if tail.is_valid_int() else -1


## attention 0..1 of one Echo.
static func attention(echo: Dictionary, cfg: Dictionary) -> float:
	var look := _sub(cfg, "look")
	var weights := _sub(look, "attention")
	var stat_cfg := _sub(look, "stat")
	var span := maxf(_num(stat_cfg, "span"), 0.0001)
	var stat := clampf(
		(_num(stat_cfg, "int") * float(echo.get("int", 0)) + _num(stat_cfg, "agi") * float(echo.get("agi", 0))
		- _num(stat_cfg, "offset")) / span, 0.0, 1.0)
	var observe := float(StopShortService.cause_strength("identity", "observe", {
		"calling_family": str(echo.get("family", "")),
		"dominant_vector": str(echo.get("dominant_vector", "")),
		"judgment": float(echo.get("judgment", 0.0)),
	}, _sub(cfg, "stop_short"))["strength"])
	var calm := EmotionStatusLean.calm(float(echo.get("lean", 0.0)))
	return clampf(_num(weights, "observe") * observe + _num(weights, "stat") * stat + _num(weights, "lean") * calm, 0.0, 1.0)


## Ability A (D-74): the Directive multiplies the party's own attention. No attention gives 0.
static func ability_of(party_attention: float, stop_willingness: float, look_cfg: Dictionary) -> float:
	return party_attention * (1.0 + _num(look_cfg, "perception_buff") * stop_willingness)


## A party with no ability notices nothing, whatever the jitter.
static func beats(ability: float, jitter: float, difficulty: float) -> bool:
	return ability > 0.0 and ability + jitter >= difficulty


## The fixed stealth roll of one hazard, in [0, 1). Computed on demand; nothing is saved.
static func stealth_roll(hazard: Dictionary, realm_seed: int, stage_index: int) -> float:
	return CampaignSeed.get_rng_from(realm_seed, _STEALTH_STREAM % [stage_index, hazard_index(hazard)]).randf()


## {noticed: bool, named_echo_id: String}. The named Echo is the one with the highest attention
## (a tie goes to the lowest id); it is "" when the hazard is not noticed.
static func look(hazard: Dictionary, distance: int, party: Array, directive_look: Dictionary,
		cfg: Dictionary, realm_seed: int, stage_index: int) -> Dictionary:
	var look_cfg := _sub(cfg, "look")
	var best_id := ""
	var best := -1.0
	var sum := 0.0
	for echo_v in party:
		var echo: Dictionary = echo_v if echo_v is Dictionary else {}
		var a := attention(echo, cfg)
		sum += a
		var id := str(echo.get("id", ""))
		if a > best or (is_equal_approx(a, best) and id < best_id):
			best = a
			best_id = id
	var party_attention := 0.0
	if not party.is_empty():
		party_attention = _num(look_cfg, "party_max_weight") * best + _num(look_cfg, "party_mean_weight") * sum / party.size()
	var ability := ability_of(party_attention, float(directive_look.get("stop_willingness", 0.0)), look_cfg)
	var conceal := _num(_sub(cfg, "conceal"), str(hazard.get("type", "")))
	# D-90: a trapped hazard has its own, lower conceal, so a perceptive party can notice the trap.
	if bool(hazard.get("trapped", false)) and _sub(cfg, "trap").has("conceal"):
		conceal = _num(_sub(cfg, "trap"), "conceal")
	var difficulty := conceal + _num(look_cfg, "distance_step") * float(distance - 1)
	var jitter_range := _num(look_cfg, "jitter")
	var rng := CampaignSeed.get_rng_from(realm_seed, _STREAM % [stage_index, hazard_index(hazard), distance])
	var jitter := rng.randf_range(-jitter_range, jitter_range)
	# A missing max_notice_share means no cap, so an old config never goes blind.
	var max_share: Variant = look_cfg.get("max_notice_share", 1.0)
	var noticed := beats(ability, jitter, difficulty) \
		and stealth_roll(hazard, realm_seed, stage_index) < (float(max_share) if max_share is int or max_share is float else 1.0)
	return {"noticed": noticed, "named_echo_id": best_id if noticed else ""}
