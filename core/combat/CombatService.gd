# res://core/combat/CombatService.gd
# COMBAT-003: Full action resolver — dispatches on action_type and applies the result.
#
# GDD mandate (echo-and-actor-systems.md):
#   "Uncalled Echo (Rank 1–2): no active skills — only basic attack, defend/guard, movement."
#   "guard_state is a Runtime Combat State field (Layer 4)."
#
# Contract:
#   resolve_action(action_type, attacker, defender, round, melee_cfg) → ActionResultSnapshot dict or {}
#   Mutates actor dicts directly (current_hp, is_dead, death_round, guard_state).
#   Caller is responsible for: finding target, injecting t for logging.
#
# Action dispatch table (COMBAT-003):
#   melee_attack       → _resolve_melee()    — damage + guard check + kill detection
#   actor.guard        → _resolve_guard()    — sets guard_state = true on attacker
#   actor.refuse       → {}                  — no mutation; Absolute Fear Rule handled upstream
#   protect_ally       → {}                  — stub; movement already resolved by GridService
#   actor.retreat      → {}                  — stub; GridService.move_away() not yet implemented
#   actor.interact     → {}                  — stub; objective interactions (shrine, totem) deferred
#   actor.move / idle  → {}                  — no-ops; resolved elsewhere
#
# Melee damage formula — stats + emotions only.
# Calling / trait / vector modifiers apply to equipment/weapon compatibility — not base melee.
#   base          = attacker["atk"] * defence_k / (defence_k + defender["def"])
#   morale_lean   = clamp((attacker["morale"] - 50) / 50, -1, 1)
#   fear_share    = clamp(attacker["fear"] / 100, 0, 1)
#   damage        = round(base * (1 + morale_damage_share * morale_lean - fear_damage_share * fear_share)
#                         * (1 - guard share))
#   guard share   = 0 without guard_state. Echo side: guard_echo_base_share + guard_echo_share_per_standing
#                   * (Standing - 1), at most guard_echo_share_max. Enemy: guard_enemy_share.
#   final         = max(min_damage, damage after carrier / spirit / ally multipliers)
#   glancing      = base == 0 (the attacker has no attack)
#
# ActionResultSnapshot shapes:
#   melee_attack: { action_type, attacker_id, target_id, damage, glancing, defender_hp_before, defender_hp_after, is_kill }
#   actor.guard:  { action_type, actor_id, guard_state: true }
#   actor.refuse: { action_type, refused: true, actor_id }
#   stubs / no-ops: {}

class_name CombatService
extends RefCounted

# Used only for keys that melee_cfg does not carry. Same values as data.combat.melee_damage.
const DEFAULT_MELEE_CFG := { "morale_damage_share": 0.15, "fear_damage_share": 0.15, "min_damage": 1,
	"defence_k": 25.0, "guard_echo_base_share": 0.40, "guard_echo_share_per_standing": 0.025,
	"guard_echo_share_max": 0.60, "guard_enemy_share": 0.40 }


## Full action resolver — dispatches on action_type and applies the result.
## Returns a non-empty ActionResultSnapshot dict for meaningful results; {} for no-ops/stubs.
## Mutates attacker or defender dicts where noted (current_hp, guard_state, is_dead, death_round).
## Caller injects t for logging; caller resolves target lookup before calling.
static func resolve_action(action_type: String, attacker: Dictionary,
		defender: Dictionary, round: int, melee_cfg: Dictionary = {}) -> Dictionary:
	match action_type:
		"melee_attack":
			return _resolve_melee(attacker, defender, round, melee_cfg)
		"actor.guard":
			return _resolve_guard(attacker)
		"actor.refuse":
			# Absolute Fear Rule was handled in ActorStateMachine — resolver is a no-op.
			return {
				"action_type": "actor.refuse",
				"refused":     true,
				"actor_id":    str(attacker.get("id", "")),
			}
		"protect_ally", "actor.retreat", "actor.interact":
			return {}  # movement stubs — resolved elsewhere or not yet implemented
		_:
			return {}  # actor.move, actor.idle, unknown


## Resolves a melee attack: computes damage (with guard check), mutates defender HP,
## sets is_dead + death_round when HP reaches zero.
## V2-STAGE-004 Distinctiveness §4-H: if attacker._carrier_double_damage == true,
## the final melee damage is multiplied by double_damage_mult (default 2.0).
## double_damage_mult may be passed via attacker["_double_damage_mult"] as an optional
## override; otherwise defaults to 2.0 (PROTECT objective config value).
static func _resolve_melee(attacker: Dictionary, defender: Dictionary,
		round: int, melee_cfg: Dictionary) -> Dictionary:
	var hp_before: int      = int(defender.get("current_hp", 0))
	var base: float         = _melee_base(attacker, defender, melee_cfg)
	var damage: int         = _melee_damage(attacker, base * (1.0 - guard_share(defender, melee_cfg)), melee_cfg)
	# §4-H: carrier double-damage (PROTECT totem carrier deals double melee damage).
	if bool(attacker.get("_carrier_double_damage", false)):
		var _dd_mult: float = float(attacker.get("_double_damage_mult", 2.0))
		damage = int(float(damage) * _dd_mult)
	# P3c: spirit ally damage debuff (GUIDE_SPIRIT joined spirit deals reduced melee damage).
	if attacker.has("_spirit_damage_mul"):
		damage = int(float(damage) * float(attacker.get("_spirit_damage_mul", 0.75)))
	# V2-STAGE-004 Phase 4 (S12): Temporary Ally damage debuff — parallels _spirit_damage_mul.
	if attacker.has("_ally_damage_mul"):
		damage = int(float(damage) * float(attacker.get("_ally_damage_mul", 0.75)))
	# After the multipliers: they truncate, so a small hit could reach 0.
	damage = maxi(int(melee_cfg.get("min_damage", DEFAULT_MELEE_CFG["min_damage"])), damage)
	var hp_after: int       = max(0, hp_before - damage)
	defender["current_hp"]  = hp_after
	if hp_after <= 0:
		defender["is_dead"]     = true
		defender["death_round"] = round
	return {
		"action_type":        "melee_attack",
		"attacker_id":        str(attacker.get("id", "")),
		"target_id":          str(defender.get("id", "")),
		"damage":             damage,
		"glancing":           base <= 0.0,
		"defender_hp_before": hp_before,
		"defender_hp_after":  hp_after,
		# Single source of truth for the kill signal — same condition that set is_dead above.
		# Consumers (kill barks, kill ripple, kill XP, "Kills X" display) read this key.
		"is_kill":            hp_after <= 0,
	}


## Guard: actor commits to a defensive stance.
## Sets guard_state = true — cuts the damage of a melee attack by guard_share().
## guard_state is cleared by FlowRuntime at the start of the actor's own next turn.
static func _resolve_guard(actor: Dictionary) -> Dictionary:
	actor["guard_state"] = true
	return {
		"action_type": "actor.guard",
		"actor_id":    str(actor.get("id", "")),
		"guard_state": true,
	}


## The share of a blow that the guard of `defender` stops; 0.0 when it does not guard.
static func guard_share(defender: Dictionary, melee_cfg: Dictionary) -> float:
	if not defender.get("guard_state", false):
		return 0.0
	if str(defender.get("faction", "")) == "enemy":
		return _num(melee_cfg, "guard_enemy_share")
	var standing: int = maxi(1, int(defender.get("rank", 1)))
	return minf(_num(melee_cfg, "guard_echo_share_max"),
		_num(melee_cfg, "guard_echo_base_share") + _num(melee_cfg, "guard_echo_share_per_standing") * float(standing - 1))


static func _num(melee_cfg: Dictionary, key: String) -> float:
	return float(melee_cfg.get(key, DEFAULT_MELEE_CFG[key]))


## Attack left after armour: atk * K / (K + def).
## atk/def are nested under actor["stats"].
static func _melee_base(attacker: Dictionary, defender: Dictionary, melee_cfg: Dictionary) -> float:
	var a_stats: Dictionary = attacker.get("stats", {})
	var d_stats: Dictionary = defender.get("stats", {})
	var k: float = _num(melee_cfg, "defence_k")
	var def_v: float = maxf(0.0, float(d_stats.get("def", 0)))
	return maxf(0.0, float(a_stats.get("atk", 0))) * k / (k + def_v)


## Melee damage: stats + emotions only. morale/fear are flat top-level emotion fields.
## Calling / trait / vector modifiers are for equipment/weapon compatibility — not here.
static func _melee_damage(attacker: Dictionary, base: float, melee_cfg: Dictionary) -> int:
	var morale_lean: float = clampf((float(attacker.get("morale", 50)) - 50.0) / 50.0, -1.0, 1.0)
	var fear_share: float = clampf(float(attacker.get("fear", 0)) / 100.0, 0.0, 1.0)
	var mul: float = 1.0 \
		+ float(melee_cfg.get("morale_damage_share", DEFAULT_MELEE_CFG["morale_damage_share"])) * morale_lean \
		- float(melee_cfg.get("fear_damage_share", DEFAULT_MELEE_CFG["fear_damage_share"])) * fear_share
	return maxi(0, int(round(base * mul)))
