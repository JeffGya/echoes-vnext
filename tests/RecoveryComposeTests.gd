# res://tests/RecoveryComposeTests.gd
# V2-BOND-004 B1 (D-23, D-68): the recovery slot keeps one entry per source. Real writers, real
# data/balance.json, fixtures from BondCharTests (a friend pair, one Echo KO'd in a won fight).

class_name RecoveryComposeTests
extends RefCounted

const _TESTS: Array = [
	"single_writer_equals_today",
	"grief_survives_victory_and_hearth",
	"order_independence",
	"same_source_replaces",
	"institution_compounds_to_stored_cap",
	"run_restarts_institution_chain",
	"read_clamp_floor_and_cap",
	"legacy_slot_composes",
	"save_round_trip_and_repair_guard",
	"expiry_per_source",
]

const _T: int = 11
const _ROWS: Array = [["echo_0001", "echo_0002", 40]]


static func register(runner: CoreTestRunner) -> void:
	for name: String in _TESTS:
		runner.register_test("recovery_compose/%s" % name, Callable(RecoveryComposeTests, "_t_%s" % name))


# ── helpers ─────────────────────────────────────────────────────────────────

static func _cs() -> ConfigService:
	return BondCharTests._cs()


static func _lg() -> StructuredLogger:
	return BondCharTests._logger()


## hearth: echo_0001 lives in a healthy hearth, so the run writer also compounds the hearth entry.
static func _fx(cs: ConfigService, hearth: bool = false) -> Dictionary:
	var fx := BondCharTests._slot_fixture(cs, _ROWS)
	if hearth:
		var save: Dictionary = (fx["fc"] as FlowContext).save_data
		(save["sanctum"] as Dictionary)["institutions"] = { "hearth": { "unlocked": true, "condition": "healthy", "occupant_ids": ["echo_0001"] } }
	return fx


static func _rec(cs: ConfigService) -> Dictionary:
	return ConfigService.get_emotion_recovery_cfg(cs)


static func _settle_institutions(cs: ConfigService, fx: Dictionary) -> void:
	InstitutionService.apply_institution_modifiers((fx["fc"] as FlowContext).save_data, ConfigService.get_buildings_cfg(cs),
		ConfigService.get_institutions_cfg(cs), _lg(), _T, _rec(cs))


## Each writer is called as writer.call(fx).
static func _writers(cs: ConfigService) -> Dictionary:
	return {
		"aftermath":   Callable(RecoveryComposeTests, "_w_aftermath").bind(cs),
		"victory":     Callable(RecoveryComposeTests, "_w_victory").bind(cs),
		"vow_break":   Callable(RecoveryComposeTests, "_w_vow_break").bind(cs),
		"institution": Callable(RecoveryComposeTests, "_settle_institutions_fx").bind(cs),
	}


static func _w_aftermath(fx: Dictionary, _cs_unused: ConfigService) -> void:
	(fx["bond"] as BondConsequenceService).apply_bond_aftermath_modifiers(_T, "win")


static func _w_victory(fx: Dictionary, _cs_unused: ConfigService) -> void:
	(fx["emo"] as EmotionConsequenceService).apply_run_emotion_modifiers("victory", _T)


static func _w_vow_break(fx: Dictionary, cs: ConfigService) -> void:
	var vow := VowConsequenceService.new(fx["fc"], cs, EconomyService.new((fx["fc"] as FlowContext).save_data), _lg())
	vow.apply_vow_break_aftermath({ "vow_id": "tikoro_nko_agyina", "tier": 1, "morale_delta": 0, "fear_delta": 0,
		"ase_spent": 0, "bond_score_delta": 0 }, cs.get_balance(), _T)


static func _settle_institutions_fx(fx: Dictionary, cs: ConfigService) -> void:
	_settle_institutions(cs, fx)


static func _slot(echo: Dictionary) -> String:
	return JSON.stringify(echo.get("recovery_modifiers", {}), "", true)


static func _keys(echo: Dictionary) -> Array:
	var k: Array = ((echo["recovery_modifiers"] as Dictionary).get("sources", {}) as Dictionary).keys()
	k.sort()
	return k


## An Echo with room to recover in both directions.
static func _low(echo: Dictionary) -> Dictionary:
	var e: Dictionary = echo.duplicate(true)
	var emo: Dictionary = e["emotion"]
	emo["morale_current"] = 0
	emo["fear_current"] = 70
	return e


static func _tick(cs: ConfigService, echo: Dictionary) -> Array:
	return EmotionRecoveryService.apply_recovery_from_elapsed([echo], 600, _rec(cs), 80, _lg(), _T)


# ── tests ───────────────────────────────────────────────────────────────────

## One writer on a fresh slot: same fields and the same recovery deltas on every tick as the raw
## set_modifier write that each writer used before D-23.
static func _t_single_writer_equals_today() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var w := _writers(cs)
	var rec := _rec(cs)
	var bonds: Dictionary = ConfigService.get_bond_recovery_cfg(cs)
	var hearth: Dictionary = ConfigService.get_buildings_cfg(cs)["hearth"]
	var today: Dictionary = {
		"aftermath":   [float(bonds["grief_morale_mul"]), float(bonds["grief_fear_mul"]), int(bonds["grief_ticks"])],
		"victory":     [float(rec["modifier_victory_morale_mul"]), 1.0, int(rec["modifier_ticks_duration"])],
		"vow_break":   [float(rec["modifier_vow_break_morale_mul"]), float(rec["modifier_vow_break_fear_mul"]), int(rec["modifier_ticks_duration"])],
		"institution": [float(hearth["morale_mul_healthy"]), float(hearth["fear_mul_healthy"]), int(hearth["ticks"])],
	}
	for name: String in today:
		var fx := _fx(cs, name == "institution")
		var roster: Array = ((fx["fc"] as FlowContext).save_data["sanctum"] as Dictionary)["roster"]
		roster[0] = _low(roster[0])
		var echo: Dictionary = roster[0]
		(w[name] as Callable).call(fx)
		var want: Array = today[name]
		var old: Dictionary = _low(echo)
		old.erase("recovery_modifiers")
		EmotionRecoveryService.set_modifier(old, want[0], want[1], want[2], _lg(), _T)
		BondCharTests._eq(errs, name + " slot", BondCharTests._mod(echo), want)
		for i in range(int(want[2]) + 1):
			BondCharTests._eq(errs, "%s tick %d deltas" % [name, i], _tick(cs, echo), _tick(cs, old))
			BondCharTests._eq(errs, "%s tick %d slot" % [name, i], BondCharTests._mod(echo), BondCharTests._mod(old))
	return BondCharTests._res(errs)


static func _t_grief_survives_victory_and_hearth() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var w := _writers(cs)
	var fx := _fx(cs, true)
	for name: String in ["aftermath", "victory"]:
		(w[name] as Callable).call(fx)
	var echo: Dictionary = fx["echo"]
	BondCharTests._eqn(errs, "grief x victory x hearth", BondCharTests._mod(echo), [0.5 * 1.5 * 1.5, 1.5, 4])
	BondCharTests._eq(errs, "sources", _keys(echo), ["bond.grief", "institution.hearth", "run.outcome"])
	for _i in range(3):
		_tick(cs, echo)
	# D-70: on an occupant the run entry takes the hearth's 4 ticks; only the grief has expired.
	BondCharTests._eqn(errs, "after 3 ticks victory and hearth", BondCharTests._mod(echo), [1.5 * 1.5, 1.0, 1])
	_tick(cs, echo)
	BondCharTests._eqn(errs, "after 4 ticks neutral", BondCharTests._mod(echo), [1.0, 1.0, 0])
	BondCharTests._eq(errs, "no source left", _keys(echo), [])
	return BondCharTests._res(errs)


## The institution settle is left out: a run outcome restarts the institution chain (D-70), so the
## run and the settle do not commute, as before D-23.
static func _t_order_independence() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var w := _writers(cs)
	var names: Array = ["aftermath", "victory", "vow_break"]
	var first := ""
	var count := 0
	for p in _perms(names):
		var fx := _fx(cs, true)
		for name: String in p:
			(w[name] as Callable).call(fx)
		var got := _slot(fx["echo"])
		if first.is_empty():
			first = got
		elif got != first:
			errs.append("order %s gives %s, want %s" % [str(p), got, first])
		count += 1
	BondCharTests._eq(errs, "orders run", count, 6)
	# The run writer adds one hearth step (1.5).
	var expect := _fx(cs, true)
	for name: String in names:
		(w[name] as Callable).call(expect)
	BondCharTests._eqn(errs, "all three plus one hearth step", BondCharTests._mod(expect["echo"]), [0.5 * 1.5 * 0.5 * 1.5, 1.5 * 0.5, 4])
	return BondCharTests._res(errs)


static func _perms(items: Array) -> Array:
	if items.size() <= 1:
		return [items.duplicate()]
	var out: Array = []
	for i in range(items.size()):
		var rest := items.duplicate()
		rest.remove_at(i)
		for p: Array in _perms(rest):
			out.append([items[i]] + p)
	return out


static func _t_same_source_replaces() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var fx := _fx(cs)
	var bond := fx["bond"] as BondConsequenceService
	bond.apply_bond_aftermath_modifiers(_T, "win")
	bond.apply_bond_aftermath_modifiers(_T, "win")
	BondCharTests._eq(errs, "two griefs are one grief", BondCharTests._mod(fx["echo"]), [0.5, 1.5, 3])
	var rx := _fx(cs)
	var emo := rx["emo"] as EmotionConsequenceService
	emo.apply_run_emotion_modifiers("victory", _T)
	emo.apply_run_emotion_modifiers("defeat", _T)
	BondCharTests._eq(errs, "defeat replaces victory", BondCharTests._mod(rx["echo"]), [1.0, 0.5, 3])
	BondCharTests._eq(errs, "one run source", _keys(rx["echo"]), ["run.outcome"])
	return BondCharTests._res(errs)


## D-68 (c): the institution entry still multiplies its own value on each settle, and resets its
## ticks. The stored entry stops at the cap (before B1 the third settle gave 3.375).
static func _t_institution_compounds_to_stored_cap() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var fx := _fx(cs, true)
	var echo: Dictionary = fx["echo"]
	var got: Array = []
	for _i in range(3):
		_settle_institutions(cs, fx)
		got.append(BondCharTests._mod(echo))
		_tick(cs, echo)
	BondCharTests._eq(errs, "settles", got, [[1.5, 1.0, 4], [2.25, 1.0, 4], [2.25, 1.0, 4]])
	var entry: Dictionary = (echo["recovery_modifiers"] as Dictionary)["sources"]["institution.hearth"]
	BondCharTests._eq(errs, "stored entry clamped to the cap", float(entry["morale_mul"]), float(EmotionRecoveryService.compose_bounds(_rec(cs))[1]))
	return BondCharTests._res(errs)


## D-70: a hearth occupant after earlier settles, then a run outcome: the same values as on main
## before B1 (run multiplier x one hearth step, hearth ticks).
static func _t_run_restarts_institution_chain() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var want: Dictionary = { "defeat": [1.5, 0.5, 4], "victory": [2.25, 1.0, 4], "withdrawal": [1.875, 1.0, 4] }
	for settles: int in [1, 2]:
		for outcome: String in want:
			var fx := _fx(cs, true)
			for _i in range(settles):
				_settle_institutions(cs, fx)
			(fx["emo"] as EmotionConsequenceService).apply_run_emotion_modifiers(outcome, _T)
			BondCharTests._eqn(errs, "%d settle(s) then %s" % [settles, outcome], BondCharTests._mod(fx["echo"]), want[outcome])
			var entry: Dictionary = (fx["echo"]["recovery_modifiers"] as Dictionary)["sources"]["institution.hearth"]
			BondCharTests._eqn(errs, "%d settle(s) then %s: hearth entry is one step" % [settles, outcome],
				[entry["morale_mul"], entry["fear_mul"], entry["ticks"]], [1.5, 1.0, 4])
			# On main the run part lasts the institution's 4 ticks, then the slot is neutral.
			var w: Array = want[outcome]
			var main_ticks: Array = [[w[0], w[1], 3], [w[0], w[1], 2], [w[0], w[1], 1], [1.0, 1.0, 0]]
			for i in range(4):
				_tick(cs, fx["echo"])
				BondCharTests._eqn(errs, "%d settle(s) then %s: after tick %d" % [settles, outcome, i + 1],
					BondCharTests._mod(fx["echo"]), main_ticks[i])
	return BondCharTests._res(errs)


static func _t_read_clamp_floor_and_cap() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var b: Array = EmotionRecoveryService.compose_bounds(_rec(cs))
	BondCharTests._eqn(errs, "bounds from balance", b, [0.25, 2.25])
	var base: Dictionary = _low(BondCharTests._echoes(cs, 1)[0])
	for case: Array in [[2.0, 2.0, b[1]], [0.1, 0.1, b[0]]]:
		var composed: Dictionary = base.duplicate(true)
		EmotionRecoveryService.compose_modifier(composed, "x.a", case[0], case[0], 3, _lg(), _T)
		EmotionRecoveryService.compose_modifier(composed, "x.b", case[1], case[1], 3, _lg(), _T)
		var clamped: Dictionary = base.duplicate(true)
		EmotionRecoveryService.set_modifier(clamped, case[2], case[2], 3, _lg(), _T)
		BondCharTests._eq(errs, "product %s reads as %s" % [str(float(case[0]) * float(case[1])), str(case[2])],
			_tick(cs, composed), _tick(cs, clamped))
	return BondCharTests._res(errs)


## A slot from an old save has no `sources`; it reads as one legacy entry.
static func _t_legacy_slot_composes() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var fx := _fx(cs)
	var echo: Dictionary = fx["echo"]
	echo["recovery_modifiers"] = { "morale_multiplier": 0.5, "fear_multiplier": 1.5, "ticks_remaining": 2 }
	(fx["emo"] as EmotionConsequenceService).apply_run_emotion_modifiers("victory", _T)
	BondCharTests._eq(errs, "legacy x victory", BondCharTests._mod(echo), [0.75, 1.5, 3])
	BondCharTests._eq(errs, "sources", _keys(echo), ["legacy", "run.outcome"])
	_tick(cs, echo)
	_tick(cs, echo)
	BondCharTests._eq(errs, "legacy expires after its 2 ticks", BondCharTests._mod(echo), [1.5, 1.0, 1])
	return BondCharTests._res(errs)


static func _t_save_round_trip_and_repair_guard() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var fx := _fx(cs, true)
	var w := _writers(cs)
	for name: String in ["aftermath", "victory", "institution"]:
		(w[name] as Callable).call(fx)
	var echo: Dictionary = fx["echo"]
	var loaded: Dictionary = (echo as Dictionary).duplicate(true)
	loaded["recovery_modifiers"] = JSON.parse_string(JSON.stringify(echo["recovery_modifiers"]))
	BondCharTests._eq(errs, "parsed sources are valid", SaveService._valid_recovery_sources(loaded["recovery_modifiers"]["sources"]), true)
	for i in range(5):
		BondCharTests._eq(errs, "tick %d deltas" % i, _tick(cs, loaded), _tick(cs, echo))
		BondCharTests._eqn(errs, "tick %d slot" % i, BondCharTests._mod(loaded), BondCharTests._mod(echo))
	for bad: Variant in [[], { "a": 1 }, { "a": { "morale_mul": 1.0, "fear_mul": "x", "ticks": 1 } }, { "a": { "morale_mul": 1.0, "ticks": 1 } }]:
		BondCharTests._eq(errs, "malformed %s" % str(bad), SaveService._valid_recovery_sources(bad), false)
	return BondCharTests._res(errs)


static func _t_expiry_per_source() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var bonds: Dictionary = ConfigService.get_bond_recovery_cfg(cs)
	var fx := _fx(cs)
	var echo: Dictionary = fx["echo"]
	EmotionRecoveryService.compose_modifier(echo, "bond.shared_survival", float(bonds["shared_survival_morale_mul"]),
		float(bonds["shared_survival_fear_mul"]), int(bonds["shared_survival_ticks"]), _lg(), _T)
	(fx["emo"] as EmotionConsequenceService).apply_run_emotion_modifiers("victory", _T)
	BondCharTests._eqn(errs, "both", BondCharTests._mod(echo), [1.5 * 1.5, 0.7, 3])
	_tick(cs, echo)
	_tick(cs, echo)
	BondCharTests._eq(errs, "shared survival gone after 2", _keys(echo), ["run.outcome"])
	BondCharTests._eqn(errs, "run only", BondCharTests._mod(echo), [1.5, 1.0, 1])
	return BondCharTests._res(errs)
