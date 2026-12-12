# res://tests/StageBondInterruptTests.gd
# V2-BOND-004 C1 (D-01): the distress reader, BondService.distress_of and distressed_ids.
# Real Echoes from EchoFactory, real data/balance.json, no bonds anywhere in the fixtures.

class_name StageBondInterruptTests
extends RefCounted

const _TESTS: Array = [
	"config_key_and_range",
	"fear_below_at_above_every_band",
	"damage_below_at_above_share",
	"cause_both_and_none",
	"same_number_as_combat",
	"nascent_echo",
	"calling_offset_and_trait",
	"share_config_is_read_and_clamped",
	"party_scan_order_and_small_parties",
	"reader_has_no_pair_walk",
	"deterministic_and_pure",
]

const _BAND_RANK: Dictionary = { "nascent": 1, "forming": 3, "grounded": 6, "whole": 9 }


static func register(runner: CoreTestRunner) -> void:
	for name: String in _TESTS:
		runner.register_test("stage_bond_interrupt/%s" % name, Callable(StageBondInterruptTests, "_t_%s" % name))


# ── helpers ─────────────────────────────────────────────────────────────────

static func _data() -> Dictionary:
	var cs := ConfigService.new()
	cs.load_balance()
	return (cs.get_balance().get("data", {}) as Dictionary).duplicate(true)


static func _res(errs: Array) -> Dictionary:
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


static func _eq(errs: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		errs.append("%s: got %s, want %s" % [label, str(got), str(want)])


## A real Echo of the given rank, no bonds, fear and max health set.
static func _echo(data: Dictionary, idx: int, rank: int, fear: int, max_hp: int = 100, calling: String = "", traits: Array = []) -> Dictionary:
	var lg := StructuredLogger.new()
	lg.set_level("off")
	var e: Dictionary = EchoFactory.generate("stage_bond_interrupt", "echo.%d" % idx, idx, "summon",
		data.get("summoning", {}) as Dictionary, data.get("maturity_expression", {}) as Dictionary)
	e["id"] = "echo_%04d" % (idx + 1)
	EmotionService.init_echo(e, lg, 0)
	e["rank"] = rank
	e["calling"] = calling
	e["calling_origin"] = calling
	e["resilience_traits"] = traits.duplicate()
	(e["emotion"] as Dictionary)["fear_current"] = fear
	(e["stats"] as Dictionary)["max_hp"] = max_hp
	return e


static func _combat_threshold(echo: Dictionary, data: Dictionary) -> int:
	var expr: Dictionary = data["maturity_expression"]
	var actor: Dictionary = EchoActor.from_echo(echo)
	var res: Dictionary = MaturityExpressionService.derive_expression(actor, {}, expr)
	return MaturityExpressionService.refusal_threshold(str(res["expression_band"]), res["calling_behavior"] as Dictionary,
		actor.get("resilience_traits", []) as Array, false, data)


# ── tests ───────────────────────────────────────────────────────────────────

static func _t_config_key_and_range() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var share: float = float(((d["stages"] as Dictionary)["bond_interrupt"] as Dictionary)["distress"]["hp_share_min"])
	_eq(errs, "hp_share_min", share, 0.25)
	return _res(errs)


static func _t_fear_below_at_above_every_band() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var i := 0
	for band: String in _BAND_RANK:
		var e: Dictionary = _echo(d, i, int(_BAND_RANK[band]), 0)
		var th: int = int(BondService.distress_of(e, {}, d)["threshold"])
		for delta: int in [-1, 0, 1]:
			(e["emotion"] as Dictionary)["fear_current"] = th + delta
			var r: Dictionary = BondService.distress_of(e, {}, d)
			_eq(errs, "%s fear %d in_distress" % [band, th + delta], r["in_distress"], delta >= 0)
			_eq(errs, "%s fear %d cause" % [band, th + delta], r["cause"], "fear" if delta >= 0 else "")
			_eq(errs, "%s fear read" % band, r["fear"], th + delta)
		i += 1
	return _res(errs)


static func _t_damage_below_at_above_share() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var e: Dictionary = _echo(d, 0, 6, 0, 100)
	var id: String = str(e["id"])
	for pair: Array in [[24, false], [25, true], [26, true], [0, false], [99, true]]:
		var r: Dictionary = BondService.distress_of(e, { id: pair[0] }, d)
		_eq(errs, "damage %d" % pair[0], r["in_distress"], pair[1])
		_eq(errs, "damage %d cause" % pair[0], r["cause"], "damage" if pair[1] else "")
	var odd: Dictionary = _echo(d, 1, 6, 0, 90)
	_eq(errs, "90 hp, 22 damage", BondService.distress_of(odd, { str(odd["id"]): 22 }, d)["in_distress"], false)
	_eq(errs, "90 hp, 23 damage", BondService.distress_of(odd, { str(odd["id"]): 23 }, d)["in_distress"], true)
	_eq(errs, "other echo's damage ignored", BondService.distress_of(e, { "echo_9999": 99 }, d)["in_distress"], false)
	var zero: Dictionary = _echo(d, 2, 6, 0, 0)
	_eq(errs, "zero max hp", BondService.distress_of(zero, { str(zero["id"]): 5 }, d)["in_distress"], false)
	return _res(errs)


static func _t_cause_both_and_none() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var e: Dictionary = _echo(d, 0, 3, 0, 100)
	var th: int = int(BondService.distress_of(e, {}, d)["threshold"])
	(e["emotion"] as Dictionary)["fear_current"] = th
	var dmg := { str(e["id"]): 40 }
	var r: Dictionary = BondService.distress_of(e, dmg, d)
	_eq(errs, "both", r["cause"], "both")
	_eq(errs, "both in_distress", r["in_distress"], true)
	_eq(errs, "damage_share", r["damage_share"], 0.4)
	(e["emotion"] as Dictionary)["fear_current"] = 0
	_eq(errs, "neither", BondService.distress_of(e, {}, d)["cause"], "")
	return _res(errs)


## Same inputs, same number as the combat path (derive_expression then refusal_threshold), 4 bands x callings x traits.
static func _t_same_number_as_combat() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var callings: Array = ((d["maturity_expression"] as Dictionary)["calling_behavior"] as Dictionary).keys()
	callings = callings.filter(func(k: Variant) -> bool: return not str(k).begins_with("_"))
	var i := 0
	for rank in range(1, 10):
		for calling: String in callings:
			for traits: Array in [[], ["suppress_panic_spiral"]]:
				var e: Dictionary = _echo(d, i, rank, 0, 100, calling, traits)
				i += 1
				var got: int = int(BondService.distress_of(e, {}, d)["threshold"])
				var want: int = _combat_threshold(e, d)
				if got != want:
					errs.append("rank %d %s %s: got %d, combat %d" % [rank, calling, str(traits), got, want])
	return _res(errs)


static func _t_nascent_echo() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var base: int = int((((d["maturity_expression"] as Dictionary)["refusal_thresholds_by_band"]) as Dictionary)["nascent"])
	var e: Dictionary = _echo(d, 0, 1, 0, 100, "", ["suppress_panic_spiral"])
	var plain: Dictionary = _echo(d, 1, 1, 0, 100, "", [])
	_eq(errs, "trait adds 0 at nascent", BondService.distress_of(e, {}, d)["threshold"], BondService.distress_of(plain, {}, d)["threshold"])
	var off: int = int(((d["maturity_expression"] as Dictionary)["calling_behavior"] as Dictionary).get("uncalled", {}).get("absolute_fear_offset", 0))
	_eq(errs, "nascent base plus uncalled offset", BondService.distress_of(plain, {}, d)["threshold"], clampi(base + off, 0, 100))
	return _res(errs)


static func _t_calling_offset_and_trait() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var cb: Dictionary = (d["maturity_expression"] as Dictionary)["calling_behavior"]
	var base: int = int((((d["maturity_expression"] as Dictionary)["refusal_thresholds_by_band"]) as Dictionary)["grounded"])
	for calling: String in ["aduro", "sum_okwanfo", "okomfo"]:
		var off: int = int((cb[calling] as Dictionary)["absolute_fear_offset"])
		var e: Dictionary = _echo(d, 0, 6, 0, 100, calling)
		_eq(errs, calling + " offset", BondService.distress_of(e, {}, d)["threshold"], clampi(base + off, 0, 100))
		var steady: Dictionary = _echo(d, 1, 6, 0, 100, calling, ["suppress_panic_spiral"])
		_eq(errs, calling + " steadied", BondService.distress_of(steady, {}, d)["threshold"], mini(clampi(base + off, 0, 100) + 5, 100))
	return _res(errs)


static func _t_share_config_is_read_and_clamped() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var e: Dictionary = _echo(d, 0, 6, 0, 100)
	var dmg := { str(e["id"]): 50 }
	var bi: Dictionary = (d["stages"] as Dictionary)["bond_interrupt"]
	for row: Array in [[0.5, true], [0.51, false], [0.0, true], [5.0, false]]:
		(bi["distress"] as Dictionary)["hp_share_min"] = row[0]
		_eq(errs, "share %s" % str(row[0]), BondService.distress_of(e, dmg, d)["in_distress"], row[1])
	(bi["distress"] as Dictionary)["hp_share_min"] = 0.0
	_eq(errs, "floor 0.10", BondService.distress_of(e, dmg, d)["damage_share_min"], 0.10)
	(bi["distress"] as Dictionary)["hp_share_min"] = 5.0
	_eq(errs, "cap 0.95", BondService.distress_of(e, dmg, d)["damage_share_min"], 0.95)
	(d["stages"] as Dictionary).erase("bond_interrupt")
	_eq(errs, "missing block reads 0.25", BondService.distress_of(e, dmg, d)["damage_share_min"], 0.25)
	return _res(errs)


static func _t_party_scan_order_and_small_parties() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var a: Dictionary = _echo(d, 0, 6, 0)
	var b: Dictionary = _echo(d, 1, 6, 99)
	var c: Dictionary = _echo(d, 2, 6, 0)
	var e2: Dictionary = _echo(d, 3, 6, 0)
	var dmg := { str(c["id"]): 60, str(e2["id"]): 25 }
	_eq(errs, "party order", BondService.distressed_ids([a, b, c, e2], dmg, d), [b["id"], c["id"], e2["id"]])
	_eq(errs, "reversed party order", BondService.distressed_ids([e2, c, b, a], dmg, d), [e2["id"], c["id"], b["id"]])
	_eq(errs, "none distressed", BondService.distressed_ids([a, c], {}, d), [])
	_eq(errs, "empty party", BondService.distressed_ids([], dmg, d), [])
	_eq(errs, "one Echo, distressed", BondService.distressed_ids([b], dmg, d), [])
	return _res(errs)


## The scan takes no bonds argument, and the reader's source names no bond query that walks pairs.
static func _t_reader_has_no_pair_walk() -> Dictionary:
	var errs: Array = []
	var src: String = FileAccess.get_file_as_string("res://core/sanctum/BondService.gd")
	var from: int = src.find("static func distress_of(")
	var to: int = src.find("# Resolve face:")
	if from < 0 or to < from:
		return { "ok": false, "error": "reader source not found" }
	var body: String = src.substr(from, to - from)
	for banned: String in ["web(", "near(", "rival_count(", "support_and_density", "entries_for(", "pairs_in_party(", "get_bonds_for_actor(", "get_edge(", "bonds"]:
		if body.contains(banned):
			errs.append("reader source contains " + banned)
	var d: Dictionary = _data()
	var party: Array = [_echo(d, 0, 6, 99), _echo(d, 1, 6, 0)]
	for e: Dictionary in party:
		_eq(errs, "fixture carries no bonds", e.has("bonds"), false)
	_eq(errs, "scan works with no bonds anywhere", BondService.distressed_ids(party, {}, d), [party[0]["id"]])
	return _res(errs)


static func _t_deterministic_and_pure() -> Dictionary:
	var errs: Array = []
	var d: Dictionary = _data()
	var party: Array = [_echo(d, 0, 3, 90), _echo(d, 1, 6, 0), _echo(d, 2, 9, 0)]
	var dmg := { str(party[1]["id"]): 30 }
	var before: String = JSON.stringify([party, dmg, d])
	var first: Variant = [BondService.distressed_ids(party, dmg, d), BondService.distress_of(party[0], dmg, d), BondService.distress_of(party[1], dmg, d)]
	var second: Variant = [BondService.distressed_ids(party, dmg, d), BondService.distress_of(party[0], dmg, d), BondService.distress_of(party[1], dmg, d)]
	_eq(errs, "double run", JSON.stringify(first), JSON.stringify(second))
	_eq(errs, "inputs unchanged", JSON.stringify([party, dmg, d]), before)
	return _res(errs)
