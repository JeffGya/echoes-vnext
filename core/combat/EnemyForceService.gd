## EnemyForceService
## Pure static owner of WHICH enemies stand in one fight of a Realm with growth (position 1 to 10):
## the Realm addition, at most one guest, and the levels that plain enemies pay or receive.
## One budget point = one level on one enemy. RealmGrowthRules owns the count and the common level.
## `cfg` is balance.json data.combat.realm_growth, checked by ConfigValidator.validate_realm_growth at load.
## No RNG, no config reads, no save reads.
##
## A unit is { template_id, level, form }. form 0..1 blends the traits from cfg.base_template (0) to the
## template's own type (1); see EnemyActor.from_definition().
##
## `stage` = { index, count, has_boss, is_boss_fight }. has_boss: the last stage has an objective that
## carries the "last_stage" unit. is_boss_fight: this fight is that objective.

class_name EnemyForceService
extends RefCounted

const RealmGrowthRulesScript = preload("res://core/combat/RealmGrowthRules.gd")

const KIND_UNITS := "units"
const KIND_LAST_STAGE := "last_stage"
const TEMPLATE_PREFIX := "enemy."

## The enemy count that sets the debt the earlier stages pay for the last-stage unit. It is fixed, so
## every earlier fight of the Realm pays the same share.
const DEBT_ENEMY_COUNT := 4

## A fight with this enemy count or less takes at most one unit of the Realm addition. The strength of a
## unit that is left out does not go to the other enemies.
const ONE_ADDITION_MAX_COUNT := 2


static func compose(cfg: Dictionary, position: int, virtue: String, stage: Dictionary, n: int,
		level: int, met: Array) -> Array:
	return plan(cfg, position, virtue, stage, n, level, met)["units"]


## n enemies of the base type at the common level: a fight or a group without the Realm addition.
static func plain_units(cfg: Dictionary, n: int, level: int) -> Array:
	var units: Array = []
	for slot in range(n):
		units.append(_unit(str(cfg["base_template"]), level, 1.0))
	return units


## compose() with its account: { units, allowance, cost, taken, given, unpaid, deferred }.
## deferred = the points that the earlier stages pay for the last-stage unit.
static func plan(cfg: Dictionary, position: int, virtue: String, stage: Dictionary, n: int,
		level: int, met: Array) -> Dictionary:
	var i := position - 1
	var base: String = str(cfg["base_template"])
	var addition: Dictionary = (cfg["additions_by_virtue"] as Dictionary).get(virtue, {})
	var kind: String = str(addition.get("kind", ""))
	var stage_count := int(stage.get("count", 1))
	var budget := allowance(cfg, position, n)
	var units: Array = []
	var cost := 0.0
	var deferred := 0.0

	if kind == KIND_UNITS or (kind == KIND_LAST_STAGE and bool(stage.get("is_boss_fight", false))):
		var most := 1 if n <= ONE_ADDITION_MAX_COUNT else n
		for form in (RealmGrowthRulesScript.value_at(addition["forms"], i) as Array).slice(0, most):
			units.append(_unit(str(addition["template_id"]), level, float(form)))
			cost += float(form) * float(addition["price"])
		if kind == KIND_LAST_STAGE and stage_count > 1:
			deferred = maxf(0.0, cost - budget)
	elif kind == KIND_LAST_STAGE and bool(stage.get("has_boss", false)) and int(stage.get("index", 0)) < stage_count - 1:
		var debt := maxf(0.0, float(RealmGrowthRulesScript.value_at(addition["forms"], i)[0]) * float(addition["price"])
			- allowance(cfg, position, DEBT_ENEMY_COUNT))
		budget = maxf(0.0, budget - debt / float(stage_count - 1))

	if not met.is_empty() and units.size() < n:
		var guest: Dictionary = met[int(stage.get("index", 0)) % met.size()]
		var form := minf(1.0, _points(budget - cost) / float(guest["price"]))
		if form >= float(cfg["guest_min_form"]):
			units.append(_unit(str(guest["template_id"]), level, form))
			cost += form * float(guest["price"])

	var first_plain := units.size()
	while units.size() < n:
		units.append(_unit(base, level, 1.0))

	var balance := _points(budget + deferred - cost)
	var owed := roundi(-balance)
	var taken := 0
	var given := 0
	if owed > 0:
		taken = _take_levels(units, first_plain, owed)
	elif owed < 0 and first_plain < n:
		given = floori(balance)
		for step in range(given):
			units[first_plain + step % (n - first_plain)]["level"] += 1
	return { "units": units, "allowance": budget, "cost": cost, "taken": taken, "given": given,
		"unpaid": maxi(0, owed) - taken, "deferred": deferred }


## Budget points of one fight with n enemies, before the share paid for the last-stage unit.
static func allowance(cfg: Dictionary, position: int, n: int) -> float:
	return maxf(float(cfg["min_points"]),
		float(RealmGrowthRulesScript.value_at(cfg["strong_share"], position - 1)) * n * float(cfg["full_type_points"]))


## The guest types of a Realm: the additions with `guest` true of the finished Realms' virtues,
## in the order given, one entry per type.
static func guest_types(cfg: Dictionary, virtues: Array) -> Array:
	var out: Array = []
	for virtue in virtues:
		var addition: Dictionary = (cfg["additions_by_virtue"] as Dictionary).get(str(virtue), {})
		if bool(addition.get("guest", false)) and not out.has(addition):
			out.append(addition)
	return out


static func has_last_stage_unit(cfg: Dictionary, virtue: String) -> bool:
	var addition: Dictionary = (cfg["additions_by_virtue"] as Dictionary).get(virtue, {})
	return str(addition.get("kind", "")) == KIND_LAST_STAGE


## Index of the last-stage objective that carries the "last_stage" unit: the highest one that the party can
## engage. That is not the BOSS stub and not PURSUE (only the quarry), and a situation of the stage carries it
## if the stage has situations. -1 = none.
static func boss_objective_index(stages: Array, stage_count: int) -> int:
	for stage: Dictionary in stages:
		if int(stage.get("index", -1)) != stage_count - 1:
			continue
		var situations: Array = (stage.get("explore_map", {}) as Dictionary).get("situations", [])
		var carried: Array = situations.map(func(s: Dictionary) -> int: return int(s.get("objective_index", -1)))
		var objectives: Array = stage.get("objectives", [])
		for index in range(objectives.size() - 1, -1, -1):
			var type: String = str((objectives[index] as Dictionary).get("type", ""))
			if type != ObjectiveModel.TYPE_BOSS and type != ObjectiveModel.TYPE_PURSUE \
					and (situations.is_empty() or carried.has(index)):
				return index
	return -1


## One unit as an actor. `templates` is actors.json data.enemies; {} for an unknown template.
static func build_actor(unit: Dictionary, id: String, templates: Dictionary, base_template: String,
		t: int, actor_cfg: Dictionary) -> Dictionary:
	var template_id: String = str(unit["template_id"])
	var template: Dictionary = templates.get(template_id, {})
	if template.is_empty():
		return {}
	return EnemyActor.from_definition({
		"id":             id,
		"name":           str(template.get("name", template_id)),
		"type":           template_id.trim_prefix(TEMPLATE_PREFIX),
		"level":          int(unit["level"]),
		"faction":        "enemy",
		"form":           float(unit["form"]),
		"form_base_type": base_template.trim_prefix(TEMPLATE_PREFIX),
	}, t, actor_cfg)


## Takes up to `owed` levels from the plain units, last slot first, in a cycle; none falls below 1.
static func _take_levels(units: Array, first_plain: int, owed: int) -> int:
	var taken := 0
	var before := -1
	while taken < owed and taken != before:
		before = taken
		for slot in range(units.size() - 1, first_plain - 1, -1):
			if taken < owed and int(units[slot]["level"]) > 1:
				units[slot]["level"] -= 1
				taken += 1
	return taken


static func _unit(template_id: String, level: int, form: float) -> Dictionary:
	return { "template_id": template_id, "level": level, "form": form }


## Removes float noise, so that a spent budget is exactly 0 and floori() never loses a whole point.
static func _points(value: float) -> float:
	return snappedf(value, 0.0001)
