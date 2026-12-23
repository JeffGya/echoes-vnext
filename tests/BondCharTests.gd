# res://tests/BondCharTests.gd
# Characterization of every bond write site and reader as they behave today, with real bond data.
# Bonds are built with BondService.apply_pair_changes, the production writer; config is the
# real data/balance.json. A test asserts what the code does, not what it should do. Each defect is
# labelled `# KNOWN DEFECT (V2-BOND-004 will change this):`. The phase that fixes it inverts that
# assertion.

class_name BondCharTests
extends RefCounted

const _TESTS: Array = [
	"combat_flat_deltas",
	"combat_near_wipe_and_sacrifice",
	"combat_incompatible_pair",
	"combat_order_friend_line_protect",
	"combat_order_sacrifice_reads_type_late",
	"combat_order_loss_drops_below_line",
	"aftermath_grief_and_shared_survival",
	"rival_seeds_pair_and_idempotence",
	"contact_social_effects_pure",
	"contact_dispatch_applies_effects",
	"contact_threshold_path_is_wrong",
	"rite_non_chosen_deltas_by_outcome",
	"rite_non_chosen_bond_delta_is_flat",
	"rite_rival_count_literal",
	"vow_break_hits_every_edge",
	"vow_break_threshold_path_is_wrong",
	"companion_join_seeds_rival_edges",
	"party_toggle_writes_no_met",
	"party_rows_show_only_met_pairs",
	"threshold_readers_agree_on_default",
	"threshold_readers_diverge_when_config_moves",
	"recovery_slot_composes",
	"judgment_bond_support_and_density",
	"combat_bond_bias_and_style_pressure",
	"tier_table_and_bond_type",
	"card_rows_friend_rises_across_a_tier",
	"card_rows_rival_falls_across_a_tier",
	"card_rows_cap_up_and_cap_down_words",
	"card_rows_floor_holds_without_a_tier_change",
	"card_rows_skip_unchanged_tier_and_no_clamp",
	"card_rows_no_change_adds_no_key",
	"card_rows_cap_four_strongest_first",
	"card_rows_read_only_and_saved_bonds_equal",
	"card_rows_double_build_stable",
	"card_rows_skip_non_roster_pairs",
	"card_rows_cap_reason_follows_net_direction",
	"card_rows_ignore_old_events_in_the_ring",
]

const _StagePartyStance := preload("res://core/movement/StagePartyStance.gd")
const _ARCH_NEUTRAL: String = "loyal"
const _T: int = 7


static func register(runner: CoreTestRunner) -> void:
	for name: String in _TESTS:
		runner.register_test("bond_char/%s" % name, Callable(BondCharTests, "_t_%s" % name))


# ── helpers ─────────────────────────────────────────────────────────────────

static func _cs() -> ConfigService:
	var cs := ConfigService.new()
	cs.load_balance()
	return cs


static func _data(cs: ConfigService) -> Dictionary:
	return cs.get_balance().get("data", {}) as Dictionary


static func _logger(level: String = "off") -> StructuredLogger:
	var lg := StructuredLogger.new()
	lg.set_level(level)
	return lg


static func _res(errs: Array) -> Dictionary:
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


static func _eq(errs: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		errs.append("%s: got %s, want %s" % [label, str(got), str(want)])


## Config reads come back as floats, so compare numbers as floats.
static func _eqn(errs: Array, label: String, got: Array, want: Array) -> void:
	var g: Array = []
	var w: Array = []
	for v: Variant in got:
		g.append(float(v))
	for v: Variant in want:
		w.append(float(v))
	_eq(errs, label, g, w)


static func _near(errs: Array, label: String, got: float, want: float) -> void:
	if absf(got - want) > 0.00001:
		errs.append("%s: got %s, want %s" % [label, str(got), str(want)])


## Builds an edge list through the production writer, one edge per [a, b, strength] row.
static func _bonds(cs: ConfigService, rows: Array) -> Array:
	var thr: Dictionary = ConfigService.get_bond_thresholds_cfg(cs)
	var bonds: Array = []
	for row_v: Variant in rows:
		var row: Array = row_v
		bonds = BondService.apply_pair_changes(bonds, [{ "a": str(row[0]), "b": str(row[1]), "delta": int(row[2]) }], { "thresholds": thr }, null, 0)
	return bonds


## Strength of an edge, or null when no edge exists.
static func _str(bonds: Array, a: String, b: String) -> Variant:
	var edge: Dictionary = BondService.get_edge(bonds, a, b)
	if edge.is_empty():
		return null
	return int(edge.get("strength", 0))


static func _actor(id: String, arch: String = _ARCH_NEUTRAL, dead: bool = false) -> Dictionary:
	return { "id": id, "faction": "echo", "archetype_birth": arch, "is_dead": dead }


## A combat teardown fixture: FlowContext with save_data and an EncounterContext. guards maps
## actor id to guard_count.
static func _combat(cs: ConfigService, actors: Array, bonds: Array, guards: Dictionary = {}, level: String = "off") -> Dictionary:
	var fc := FlowContext.new()
	var roster: Array = []
	for a_v: Variant in actors:
		var a: Dictionary = a_v
		roster.append({ "id": a["id"], "archetype_birth": a["archetype_birth"], "calling_origin": "" })
	fc.save_data = { "sanctum": { "roster": roster, "bonds": bonds, "rival_incidents": [] } }
	var ectx := EncounterContext.new()
	ectx.actors = actors
	for gid: Variant in guards.keys():
		ectx.echo_action_logs[str(gid)] = { "guard_count": int(guards[gid]) }
	fc.encounter_ctx = ectx
	var lg := _logger(level)
	return { "fc": fc, "svc": BondConsequenceService.new(fc, cs, lg), "lg": lg }


static func _bonds_of(fx: Dictionary) -> Array:
	return ((fx["fc"] as FlowContext).save_data["sanctum"] as Dictionary)["bonds"] as Array


## Runs one two-actor combat and returns the pair's final strength.
static func _pair_after(cs: ConfigService, outcome: String, start: Variant, arch_a: String, arch_b: String,
		b_dead: bool, guards: Dictionary) -> Variant:
	var rows: Array = []
	if start != null:
		rows.append(["a", "b", int(start)])
	var fx := _combat(cs, [_actor("a", arch_a), _actor("b", arch_b, b_dead)], _bonds(cs, rows), guards)
	(fx["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, outcome)
	return _str(_bonds_of(fx), "a", "b")


## Real Echoes from the production path: EchoFactory, then EmotionService and VectorService init.
static func _echoes(cs: ConfigService, count: int) -> Array:
	var data: Dictionary = _data(cs)
	var lg := _logger()
	var out: Array = []
	for i in range(count):
		var e: Dictionary = EchoFactory.generate("bond_char", "echo.%d" % i, i, "summon",
			data.get("summoning", {}) as Dictionary, data.get("maturity_expression", {}) as Dictionary)
		e["id"] = "echo_%04d" % (i + 1)
		e["name"] = "Echo %d" % (i + 1)
		EmotionService.init_echo(e, lg, 0)
		VectorService.init_vectors(e, data.get("vectors", {}) as Dictionary, lg, 0)
		out.append(e)
	return out


# ── 1. combat triggers ──────────────────────────────────────────────────────

static func _t_combat_flat_deltas() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var trig: Dictionary = ConfigService.get_bond_triggers_cfg(cs)
	_eq(errs, "cfg proximity", int(trig.get("shared_combat_proximity", -99)), 1)
	_eq(errs, "cfg win", int(trig.get("shared_stage_win", -99)), 3)
	_eq(errs, "cfg defeat", int(trig.get("stage_defeat_shared", -99)), -3)

	var win := _combat(cs, [_actor("a"), _actor("b"), _actor("c")], [])
	var summary: Dictionary = (win["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "win")
	var bonds: Array = _bonds_of(win)
	_eq(errs, "win a|b", _str(bonds, "a", "b"), 4)
	_eq(errs, "win a|c", _str(bonds, "a", "c"), 4)
	_eq(errs, "win b|c", _str(bonds, "b", "c"), 4)
	_eq(errs, "win edge order", [str(bonds[0]["actor_b"]), str(bonds[1]["actor_b"]), str(bonds[2]["actor_a"])], ["b", "c", "b"])
	_eq(errs, "win summary", JSON.stringify(summary),
		JSON.stringify({ "outcome": "win", "echo_count": 3, "ko_count": 0, "near_wipe": false, "new_friend_pairs": [] }))
	_eq(errs, "win saves", (win["fc"] as FlowContext).save_request_reason, "bond.combat_triggers")

	var loss := _combat(cs, [_actor("a"), _actor("b")], [])
	(loss["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "loss")
	_eq(errs, "loss a|b", _str(_bonds_of(loss), "a", "b"), -2)

	var enemy_fx := _combat(cs, [_actor("a"), { "id": "z", "faction": "enemy", "archetype_birth": "proud", "is_dead": false }], [])
	(enemy_fx["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "win")
	_eq(errs, "enemy never bonds", _bonds_of(enemy_fx).size(), 0)

	var none := BondConsequenceService.new(FlowContext.new(), cs, _logger())
	_eq(errs, "no encounter returns empty", (none.apply_combat_bond_triggers(_T, "win") as Dictionary).is_empty(), true)
	return _res(errs)


static func _t_combat_near_wipe_and_sacrifice() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var trig: Dictionary = ConfigService.get_bond_triggers_cfg(cs)
	_eq(errs, "cfg near_wipe", int(trig.get("near_wipe_survival_together", -99)), 10)
	_eq(errs, "cfg sacrifice", int(trig.get("witnessed_ally_sacrifice", -99)), 12)

	var fresh := _combat(cs, [_actor("a"), _actor("b"), _actor("c", _ARCH_NEUTRAL, true)], [])
	var summary: Dictionary = (fresh["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "win")
	var fb: Array = _bonds_of(fresh)
	_eq(errs, "fresh a|b near wipe", _str(fb, "a", "b"), 14)
	_eq(errs, "fresh a|c neutral so no sacrifice", _str(fb, "a", "c"), 4)
	_eq(errs, "fresh b|c", _str(fb, "b", "c"), 4)
	_eq(errs, "near wipe summary", [summary["near_wipe"], summary["ko_count"]], [true, 1])

	var rows: Array = [["a", "c", 40], ["b", "c", -40]]
	var bonded := _combat(cs, [_actor("a"), _actor("b"), _actor("c", _ARCH_NEUTRAL, true)], _bonds(cs, rows))
	var bsum: Dictionary = (bonded["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "win")
	var bb: Array = _bonds_of(bonded)
	_eq(errs, "friend KO: 40+1+3+12", _str(bb, "a", "c"), 56)
	# FINDING (not in the plan's defect list): a rival's KO also pays the +12 sacrifice delta.
	_eq(errs, "rival KO: -40+1+3+12", _str(bb, "b", "c"), -24)
	_eq(errs, "survivor pair near wipe", _str(bb, "a", "b"), 14)
	_eq(errs, "no new friend pair", (bsum["new_friend_pairs"] as Array).size(), 0)
	return _res(errs)


static func _t_combat_incompatible_pair() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var trig: Dictionary = ConfigService.get_bond_triggers_cfg(cs)
	_eq(errs, "cfg incompat", int(trig.get("archetype_incompatible_shared_stage", -99)), -5)
	_eq(errs, "cfg ko incompat", int(trig.get("ko_incompatible_no_protect", -99)), -10)
	_eq(errs, "rival pairs from config", JSON.stringify(ConfigService.get_rival_archetypes_cfg(cs)),
		JSON.stringify([["proud", "empathic"], ["valiant", "stoic"], ["ambitious", "devout"], ["canny", "loyal"]]))

	_eq(errs, "win, both alive: 1+3-5", _pair_after(cs, "win", null, "proud", "empathic", false, {}), -1)
	_eq(errs, "win, b KO, no guard: 1+3-5-10", _pair_after(cs, "win", null, "proud", "empathic", true, {}), -11)
	_eq(errs, "win, b KO, a guarded: no -10", _pair_after(cs, "win", null, "proud", "empathic", true, { "a": 1 }), -1)
	_eq(errs, "defeat, both alive: 1-3-5", _pair_after(cs, "loss", null, "proud", "empathic", false, {}), -7)
	_eq(errs, "defeat, b KO: 1-3-5-10", _pair_after(cs, "loss", null, "proud", "empathic", true, {}), -17)
	_eq(errs, "reversed archetypes", _pair_after(cs, "win", null, "empathic", "proud", false, {}), -1)
	return _res(errs)


## KNOWN DEFECT (V2-BOND-004 will change this): a pair that crosses the friend line during the pass
## collects friend-only deltas, because the type is read after the earlier deltas of the same pass.
static func _t_combat_order_friend_line_protect() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	_eq(errs, "cfg protect", int(ConfigService.get_bond_triggers_cfg(cs).get("protect_action_for_ally", -99)), 8)

	# 26 is neutral before the pass: +1 -> 27, +3 -> 30 (friend), then protect +8.
	_eq(errs, "26 guarded wins protect", _pair_after(cs, "win", 26, _ARCH_NEUTRAL, _ARCH_NEUTRAL, false, { "a": 1 }), 38)
	_eq(errs, "25 guarded stays 29", _pair_after(cs, "win", 25, _ARCH_NEUTRAL, _ARCH_NEUTRAL, false, { "a": 1 }), 29)
	_eq(errs, "26 unguarded", _pair_after(cs, "win", 26, _ARCH_NEUTRAL, _ARCH_NEUTRAL, false, {}), 30)
	_eq(errs, "guard by b counts", _pair_after(cs, "win", 26, _ARCH_NEUTRAL, _ARCH_NEUTRAL, false, { "b": 2 }), 38)

	var fx := _combat(cs, [_actor("a"), _actor("b")], _bonds(cs, [["a", "b", 26]]), { "a": 1 })
	var summary: Dictionary = (fx["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "win")
	_eq(errs, "new friend pair reported", JSON.stringify(summary["new_friend_pairs"]), JSON.stringify([["a", "b"]]))
	var already := _combat(cs, [_actor("a"), _actor("b")], _bonds(cs, [["a", "b", 30]]), { "a": 1 })
	var asum: Dictionary = (already["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "win")
	_eq(errs, "friend before the pass is not new", (asum["new_friend_pairs"] as Array).size(), 0)
	return _res(errs)


## KNOWN DEFECT (V2-BOND-004 will change this): witnessed_ally_sacrifice reads the pair type after the
## earlier deltas, and pays +12 for a rival-type pair as well as a friend-type pair.
static func _t_combat_order_sacrifice_reads_type_late() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	# 26 -> 27 -> 30 (friend) -> sacrifice +12. 25 -> 29 stays neutral, so no sacrifice.
	_eq(errs, "26 with b KO", _pair_after(cs, "win", 26, _ARCH_NEUTRAL, _ARCH_NEUTRAL, true, {}), 42)
	_eq(errs, "25 with b KO", _pair_after(cs, "win", 25, _ARCH_NEUTRAL, _ARCH_NEUTRAL, true, {}), 29)
	# Incompatible, b KO: -26 +1 +3 -5 -10 = -37 (rival) then sacrifice +12. -16 ends at -27 (neutral): none.
	_eq(errs, "-26 incompat", _pair_after(cs, "win", -26, "proud", "empathic", true, {}), -25)
	_eq(errs, "-16 incompat", _pair_after(cs, "win", -16, "proud", "empathic", true, {}), -27)
	return _res(errs)


## KNOWN DEFECT (V2-BOND-004 will change this): the loss delta lowers the pair below the friend line
## before the protect delta reads the type, so a guarded friend pair loses the protect bonus.
static func _t_combat_order_loss_drops_below_line() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	_eq(errs, "31 guarded loss: 32, 29, no protect", _pair_after(cs, "loss", 31, _ARCH_NEUTRAL, _ARCH_NEUTRAL, false, { "a": 1 }), 29)
	_eq(errs, "33 guarded loss: 34, 31, protect", _pair_after(cs, "loss", 33, _ARCH_NEUTRAL, _ARCH_NEUTRAL, false, { "a": 1 }), 39)
	_eq(errs, "33 unguarded loss", _pair_after(cs, "loss", 33, _ARCH_NEUTRAL, _ARCH_NEUTRAL, false, {}), 31)
	return _res(errs)


# ── 2. recovery modifiers ───────────────────────────────────────────────────

static func _mod(echo: Dictionary) -> Array:
	var rm: Dictionary = echo.get("recovery_modifiers", {}) as Dictionary
	if rm.is_empty():
		return []
	return [float(rm["morale_multiplier"]), float(rm["fear_multiplier"]), int(rm["ticks_remaining"])]


static func _roster_fx(cs: ConfigService, ids: Array, dead: Array, bonds: Array) -> Dictionary:
	var actors: Array = []
	for id_v: Variant in ids:
		actors.append(_actor(str(id_v), _ARCH_NEUTRAL, str(id_v) in dead))
	var fx := _combat(cs, actors, bonds)
	return fx


static func _t_aftermath_grief_and_shared_survival() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var rec: Dictionary = ConfigService.get_bond_recovery_cfg(cs)
	_eqn(errs, "cfg grief", [rec["grief_morale_mul"], rec["grief_fear_mul"], rec["grief_ticks"]], [0.5, 1.5, 3])
	_eqn(errs, "cfg shared", [rec["shared_survival_morale_mul"], rec["shared_survival_fear_mul"], rec["shared_survival_ticks"]], [1.5, 0.7, 2])

	var rows: Array = [["a", "c", 40], ["b", "c", -40], ["d", "c", 5], ["a", "d", 35]]
	var fx := _roster_fx(cs, ["a", "b", "c", "d"], ["c"], _bonds(cs, rows))
	var out: Dictionary = (fx["svc"] as BondConsequenceService).apply_bond_aftermath_modifiers(_T, "win")
	var roster: Array = ((fx["fc"] as FlowContext).save_data["sanctum"] as Dictionary)["roster"]
	_eq(errs, "grief ids", out["grief_ids"], ["a", "b"])
	_eq(errs, "shared ids", out["shared_survival_ids"], ["d"])
	_eq(errs, "a grief", _mod(roster[0]), [0.5, 1.5, 3])
	# FINDING (not in the plan's defect list): a rival's KO is grief too, because any non-neutral type counts.
	_eq(errs, "b grief (rival KO)", _mod(roster[1]), [0.5, 1.5, 3])
	_eq(errs, "c untouched", _mod(roster[2]), [])
	_eq(errs, "d shared survival", _mod(roster[3]), [1.5, 0.7, 2])

	var lossfx := _roster_fx(cs, ["a", "b", "c", "d"], ["c"], _bonds(cs, rows))
	var lout: Dictionary = (lossfx["svc"] as BondConsequenceService).apply_bond_aftermath_modifiers(_T, "loss")
	var lroster: Array = ((lossfx["fc"] as FlowContext).save_data["sanctum"] as Dictionary)["roster"]
	_eq(errs, "loss grief ids", lout["grief_ids"], ["a", "b"])
	_eq(errs, "loss shared ids", lout["shared_survival_ids"], [])
	_eq(errs, "loss d untouched", _mod(lroster[3]), [])

	var nokfx := _roster_fx(cs, ["a", "d"], [], _bonds(cs, [["a", "d", 35]]))
	var nout: Dictionary = (nokfx["svc"] as BondConsequenceService).apply_bond_aftermath_modifiers(_T, "win")
	_eq(errs, "no KO means no near wipe", [nout["grief_ids"], nout["shared_survival_ids"]], [[], []])
	return _res(errs)


# ── 3. rival incident seeds ─────────────────────────────────────────────────

static func _t_rival_seeds_pair_and_idempotence() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var rows: Array = [["a", "b", -40], ["a", "c", -30], ["a", "d", -29], ["b", "c", 50], ["a", "z", -80]]
	var actors: Array = [_actor("a"), _actor("b"), _actor("c"), _actor("d"),
		{ "id": "z", "faction": "enemy", "archetype_birth": "proud", "is_dead": false }]
	var fx := _combat(cs, actors, _bonds(cs, rows))
	var svc: BondConsequenceService = fx["svc"]
	var fc: FlowContext = fx["fc"]
	var first: Dictionary = svc.seed_rival_stage_incidents(_T)
	_eq(errs, "first added", first["added"], 2)
	_eq(errs, "first pairs", JSON.stringify(first["pairs"]), JSON.stringify([["a", "b"], ["a", "c"]]))
	_eq(errs, "saved list", JSON.stringify((fc.save_data["sanctum"] as Dictionary)["rival_incidents"]), JSON.stringify([["a", "b"], ["a", "c"]]))
	_eq(errs, "save reason", fc.save_request_reason, "bond.rival_incidents")
	fc.save_request = false
	fc.save_request_reason = ""
	var second: Dictionary = svc.seed_rival_stage_incidents(_T)
	_eq(errs, "second added", [second["added"], (second["pairs"] as Array).size()], [0, 0])
	_eq(errs, "second asks no save", fc.save_request, false)

	var reversed: Array = actors.duplicate()
	reversed.reverse()
	fc.encounter_ctx.actors = reversed
	var third: Dictionary = svc.seed_rival_stage_incidents(_T)
	_eq(errs, "reversed order is canonical", third["added"], 0)

	var other := _combat(cs, [_actor("b"), _actor("a")], _bonds(cs, [["a", "b", -40]]))
	var o: Dictionary = (other["svc"] as BondConsequenceService).seed_rival_stage_incidents(_T)
	_eq(errs, "pair written alphabetically", JSON.stringify(o["pairs"]), JSON.stringify([["a", "b"]]))
	return _res(errs)


# ── 4. contact social effects ───────────────────────────────────────────────

static func _effects(consulted: Array, speaker: String, not_consulted: Array, bonds: Array, score: float, cs: ConfigService) -> Array:
	var contact_cfg: Dictionary = (_data(cs).get("contact", {}) as Dictionary)
	return ConversationService.get_social_effects(consulted, speaker, not_consulted, [], bonds, contact_cfg, score, ConfigService.get_bond_cfg(cs))


static func _row(e: Dictionary) -> String:
	return "%s|%s|%d|%s|%d" % [e["echo_id"], e["reason"], e["morale_delta"], e["bond_target_id"], e["bond_delta"]]


static func _t_contact_social_effects_pure() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var se: Dictionary = (_data(cs)["contact"] as Dictionary)["social_effects"]
	_eqn(errs, "cfg", [se["consulted_morale_delta"], se["not_consulted_morale_delta"], se["speaker_morale_delta"],
		se["speaker_good_outcome_bonus"], se["rival_jealousy_morale_delta"], se["friend_pride_morale_delta"],
		se["rival_jealousy_bond_delta"], se["friend_pride_bond_delta"]], [3, -1, 5, 3, -3, 3, -2, 2])

	var bonds: Array = _bonds(cs, [["a", "b", -30], ["a", "c", 30]])
	var rows: Array = []
	for e: Dictionary in _effects(["a", "b", "c"], "a", ["d"], bonds, 0.9, cs):
		rows.append(_row(e))
	_eq(errs, "effects", rows, [
		"a|consulted|11||0", "b|consulted|3||0", "c|consulted|3||0", "d|not_consulted|-1||0",
		"b|rival_jealousy|-3|a|-2", "c|friend_pride|3|a|2"])

	var low: Array = _effects(["a", "b"], "a", [], bonds, 0.8, cs)
	_eq(errs, "score 0.8 gives no good-outcome bonus", _row(low[0]), "a|consulted|8||0")

	var edge: Array = _bonds(cs, [["a", "b", -29], ["a", "c", 29]])
	_eq(errs, "29 and -29 give no pair effect", _effects(["a", "b", "c"], "a", [], edge, 0.5, cs).size(), 3)
	var no_speaker: Array = _effects(["b", "c"], "a", [], _bonds(cs, [["b", "c", -60]]), 0.5, cs)
	_eq(errs, "pair without the speaker gives none", no_speaker.size(), 2)
	var one_consulted: Array = _effects(["a"], "a", [], bonds, 0.5, cs)
	_eq(errs, "bond to a not-consulted Echo gives none", one_consulted.size(), 1)
	return _res(errs)


static func _contact_runtime(cs_bonds_rows: Array) -> Dictionary:
	var contact := ConversationRepairTests.ContactModelScript.make("contact.bc", "witness", "courage", "wisdom", 24, 68, "bold", "Nana Adwoa", 2)
	var save := ConversationRepairTests._make_save_with_contact_situation(contact)
	var cs := _cs()
	var echoes: Array = _echoes(cs, 3)
	for e_v: Variant in echoes:
		(e_v as Dictionary)["calling_origin"] = "vanguard"
	var sanctum: Dictionary = save["sanctum"]
	sanctum["roster"] = echoes
	sanctum["active_party_ids"] = ["echo_0001", "echo_0002", "echo_0003"]
	sanctum["bonds"] = _bonds(cs, cs_bonds_rows)
	var runtime := ConversationRepairTests._make_runtime(save, _logger("info"))
	ConversationRepairTests._seed_pending_contact_with_response(runtime, contact)
	var stage: Dictionary = RealmService.selected_stage(runtime.flow_ctx)
	var map: Dictionary = stage["explore_map"]
	(map["pending_contact"] as Dictionary)["consulted_ids_this_turn"] = ["echo_0001", "echo_0002", "echo_0003"]
	(map["contact_responses"] as Array)[0]["echo_id"] = "echo_0001"
	RealmService.write_stage_back(runtime.flow_ctx, stage)
	return { "runtime": runtime, "cs": cs }


static func _morale(echo: Dictionary) -> int:
	return int((echo["emotion"] as Dictionary)["morale_current"])


static func _t_contact_dispatch_applies_effects() -> Dictionary:
	var errs: Array = []
	var snap := ConversationRepairTests._capture_save()
	var fx := _contact_runtime([["echo_0001", "echo_0002", -30], ["echo_0001", "echo_0003", 30]])
	var runtime: FlowRuntime = fx["runtime"]
	var before: Array = []
	for e_v: Variant in runtime.flow_ctx.save_data["sanctum"]["roster"]:
		before.append(_morale(e_v))
	runtime.dispatch({ "type": "stage.speak_response", "echo_id": "echo_0001" })
	ConversationRepairTests._restore_save(snap)
	var sanctum: Dictionary = runtime.flow_ctx.save_data["sanctum"]
	var bonds: Array = sanctum["bonds"]
	_eq(errs, "rival pair 1-2", _str(bonds, "echo_0001", "echo_0002"), -32)
	_eq(errs, "friend pair 1-3", _str(bonds, "echo_0001", "echo_0003"), 32)
	var roster: Array = sanctum["roster"]
	_eq(errs, "speaker morale delta (score 0.8 is not above 0.8: no bonus)", _morale(roster[0]) - int(before[0]), 8)
	_eq(errs, "jealous morale delta", _morale(roster[1]) - int(before[1]), 0)
	_eq(errs, "proud morale delta", _morale(roster[2]) - int(before[2]), 6)
	return _res(errs)


## ContactController passes ConfigService.get_bond_cfg to the social effect and to apply_pair_changes,
## so both the effect and the logged bond types follow data.sanctum.bond_thresholds.
static func _t_contact_threshold_path_is_wrong() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var trig: Dictionary = (_data(cs)["sanctum"] as Dictionary)["bond_triggers"]
	_eq(errs, "bond_triggers has no thresholds key", trig.has("thresholds"), false)
	_eq(errs, "the real key is bond_thresholds", ((_data(cs)["sanctum"] as Dictionary)["bond_thresholds"] as Dictionary).has("rival_max"), true)

	var snap := ConversationRepairTests._capture_save()
	var fx := _contact_runtime([["echo_0001", "echo_0002", -45], ["echo_0001", "echo_0003", 25]])
	var runtime: FlowRuntime = fx["runtime"]
	var moved: Dictionary = ((runtime.config_service._balance["data"] as Dictionary)["sanctum"] as Dictionary)["bond_thresholds"]
	moved["rival_max"] = -60
	moved["friend_min"] = 20
	runtime.dispatch({ "type": "stage.speak_response", "echo_id": "echo_0001" })
	ConversationRepairTests._restore_save(snap)
	# -45 is neutral under the moved rival line (-60): no delta, nothing logged.
	# 25 is a friend under the moved friend line (20): the pair gets a delta and the log names the moved type.
	var seen: String = ""
	var seen_friend: String = ""
	for ev: Dictionary in runtime.logger.get_logs():
		if str(ev["type"]) != "sanctum.bond_updated":
			continue
		var pair_txt: String = "%s>%s" % [ev["data"]["bond_type_before"], ev["data"]["bond_type_after"]]
		if str(ev["data"].get("actor_b", "")) == "echo_0002":
			seen = pair_txt
		elif str(ev["data"].get("actor_b", "")) == "echo_0003":
			seen_friend = pair_txt
	_eq(errs, "no bond event for -45 under moved rival_max", seen, "")
	_eq(errs, "logged type for 25 follows moved friend_min", seen_friend, "friend>friend")
	return _res(errs)


# ── 5. weaving rite non-chosen ──────────────────────────────────────────────

static func _rite_rivals(echo_id: String, save: Dictionary, cs: ConfigService) -> int:
	return WeavingRiteService._rivals_in_party(echo_id, save, ConfigService.get_bond_cfg(cs))


static func _rite_cfg(cs: ConfigService) -> Dictionary:
	return (_data(cs)["weaving_rite"] as Dictionary)


static func _fallout(cs: ConfigService, strain: float, outcome: String) -> String:
	var cands: Array = [{ "echo_id": "chosen", "name": "C", "strain_score": strain }, { "echo_id": "other", "name": "O", "strain_score": strain }]
	var out: Array = WeavingRiteService.get_non_chosen_consequences(cands, "chosen", outcome, _rite_cfg(cs))
	if out.is_empty():
		return "none"
	var e: Dictionary = out[0]
	return "%d/%d/%d" % [e["morale_delta"], e["fear_delta"], e["bond_delta"]]


static func _t_rite_non_chosen_deltas_by_outcome() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var r: Dictionary = _rite_cfg(cs)
	_eqn(errs, "cfg bases", [r["non_chosen_consequence_base_morale_delta"], r["non_chosen_consequence_base_fear_delta"], r["non_chosen_consequence_base_bond_delta"]], [-8, 5, -8])
	_eqn(errs, "cfg mults", [r["non_chosen_outcome_mult_accept"], r["non_chosen_outcome_mult_reject"], r["non_chosen_outcome_mult_defer"]], [1.0, 0.75, 0.4])
	# morale/fear/bond. Intensity = 0.8 + 0.6 * strain, clamped to 0.6..1.6.
	_eq(errs, "accept strain 0.5", _fallout(cs, 0.5, "accept"), "-9/6/-9")
	_eq(errs, "reject strain 0.5", _fallout(cs, 0.5, "reject"), "-7/4/-7")
	_eq(errs, "defer strain 0.5", _fallout(cs, 0.5, "defer"), "-4/2/-4")
	_eq(errs, "accept strain 0.0", _fallout(cs, 0.0, "accept"), "-6/4/-6")
	_eq(errs, "accept strain 1.0", _fallout(cs, 1.0, "accept"), "-11/7/-11")
	_eq(errs, "unknown outcome", _fallout(cs, 0.5, "other"), "none")
	var chosen_only: Array = WeavingRiteService.get_non_chosen_consequences(
		[{ "echo_id": "chosen", "strain_score": 0.5 }], "chosen", "accept", r)
	_eq(errs, "chosen Echo is skipped", chosen_only.size(), 0)
	return _res(errs)


## KNOWN DEFECT (V2-BOND-004 will change this): the bond delta from the rite is flat. It ignores the
## existing bond, and the edge can be created from nothing. B2: the automatic floor (-60) stops the
## drop for a pair already below it.
static func _t_rite_non_chosen_bond_delta_is_flat() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var fc := FlowContext.new()
	var echoes: Array = _echoes(cs, 4)
	for e_v: Variant in echoes:
		(e_v as Dictionary)["emotion"]["morale_current"] = 60
	fc.save_data = { "sanctum": { "roster": echoes, "active_party_ids": [], "bonds": _bonds(cs, [
		["echo_0001", "echo_0002", 80], ["echo_0001", "echo_0003", -80]]) } }
	var lg := _logger("info")
	var wc := WeaveController.new(fc, cs, lg)
	var non_chosen: Array = [
		{ "echo_id": "echo_0002", "morale_delta": -8, "fear_delta": 5, "bond_delta": -9 },
		{ "echo_id": "echo_0003", "morale_delta": -8, "fear_delta": 5, "bond_delta": -9 },
		{ "echo_id": "echo_0004", "morale_delta": -8, "fear_delta": 5, "bond_delta": -9 },
	]
	wc._apply_weave_non_chosen_consequences(non_chosen, "echo_0001", _T)
	var bonds: Array = (fc.save_data["sanctum"] as Dictionary)["bonds"]
	_eq(errs, "friend +80 drops 9", _str(bonds, "echo_0001", "echo_0002"), 71)
	_eq(errs, "rival -80 is below the B2 floor, stays", _str(bonds, "echo_0001", "echo_0003"), -80)
	_eq(errs, "non-chosen echo with no edge gets one at -9", _str(bonds, "echo_0001", "echo_0004"), -9)
	_eq(errs, "morale delta applied", int((echoes[1]["emotion"] as Dictionary)["morale_current"]) - 60, -8)
	_eq(errs, "log written", lg.get_logs().filter(func(e: Dictionary) -> bool: return str(e["type"]) == "weave.non_chosen.applied").size(), 1)
	return _res(errs)


## The rite rival count at the default -30 line (A2 R2: it now reads the config line).
static func _t_rite_rival_count_literal() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var echoes: Array = _echoes(cs, 4)
	var rows: Array = [["echo_0001", "echo_0002", -30], ["echo_0001", "echo_0003", -29], ["echo_0001", "echo_0004", -80]]
	var save: Dictionary = { "sanctum": { "roster": echoes, "active_party_ids": ["echo_0001", "echo_0002", "echo_0003", "echo_0004"], "bonds": _bonds(cs, rows) } }
	_eq(errs, "rivals of echo_0001", _rite_rivals("echo_0001", save, cs), 2)
	_eq(errs, "rivals of echo_0003", _rite_rivals("echo_0003", save, cs), 0)
	(save["sanctum"] as Dictionary)["active_party_ids"] = []
	_eq(errs, "empty party", _rite_rivals("echo_0001", save, cs), 0)

	# A rival costs strain +0.2 and readiness -0.1, with every other input held equal.
	(save["sanctum"] as Dictionary)["active_party_ids"] = ["echo_0001", "echo_0002", "echo_0003"]
	var calm: Dictionary = { "sanctum": { "roster": echoes, "active_party_ids": ["echo_0001", "echo_0003"], "bonds": _bonds(cs, rows) } }
	var with_rival: float = WeavingRiteService._compute_strain(echoes[0], save)
	var without: float = WeavingRiteService._compute_strain(echoes[0], calm)
	_near(errs, "strain step per rival", with_rival - without, 0.2)
	var thread: Dictionary = { "virtue": "courage" }
	_near(errs, "readiness step per rival",
		WeavingRiteService._compute_readiness(echoes[0], thread, calm) - WeavingRiteService._compute_readiness(echoes[0], thread, save), 0.1)
	return _res(errs)


# ── 6. vow break ────────────────────────────────────────────────────────────

static func _vow_fixture(cs: ConfigService, tier: int, rows: Array) -> Dictionary:
	var cfg: Dictionary = cs.get_balance()
	var save: Dictionary = { "economy": { "ase": 900, "ekwan": 90 }, "sanctum": {
		"roster": [], "active_party_ids": ["a", "b"], "bonds": _bonds(cs, rows),
		"active_vow": {}, "vows": {} }, "realms": {} }
	var lg := _logger("info")
	VowService.unlock_vow("tikoro_nko_agyina", "realm.01", save, null, lg, 0)
	var ctx := VowServiceTests._make_ctx(save)
	VowService.pledge_vow("tikoro_nko_agyina", tier, cfg, save, ctx, lg, 1)
	return { "cfg": cfg, "save": save, "lg": lg, "ctx": ctx }


## KNOWN DEFECT (V2-BOND-004 will change this): a vow break lowers every edge in the save, not only the
## pairs in the party.
static func _t_vow_break_hits_every_edge() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var vow: Dictionary = (((_data(cs)["vows"] as Dictionary)["definitions"] as Dictionary)["tikoro_nko_agyina"] as Dictionary)
	var costs: Dictionary = (vow["breaking_costs"] as Dictionary)
	_eqn(errs, "cfg bond deltas", [costs["1"]["bond_score_delta"], costs["2"]["bond_score_delta"], costs["3"]["bond_score_delta"], costs["4"]["bond_score_delta"]], [-10, -20, -30, -50])

	var rows: Array = [["a", "b", 50], ["c", "d", 15], ["e", "f", -95], ["g", "h", -100]]
	var fx := _vow_fixture(cs, 1, rows)
	var save: Dictionary = fx["save"]
	if VowService.get_active_vow(save).is_empty():
		return { "ok": false, "error": "fixture: pledge failed" }
	var econ := EconomyService.new(save)
	var summary: Dictionary = VowService.break_vow(fx["cfg"], save, fx["ctx"], econ, fx["lg"], _T)
	var bonds: Array = (save["sanctum"] as Dictionary)["bonds"]
	_eq(errs, "party pair a|b", _str(bonds, "a", "b"), 40)
	_eq(errs, "non-party pair c|d", _str(bonds, "c", "d"), 5)
	_eq(errs, "non-party rival e|f clamps", _str(bonds, "e", "f"), -100)
	_eq(errs, "clamped g|h stays", _str(bonds, "g", "h"), -100)
	_eq(errs, "summary bond delta", summary["bond_score_delta"], -10)
	_eq(errs, "affected lists every edge", JSON.stringify(summary["bonds_affected"]),
		JSON.stringify([["a", "b"], ["c", "d"], ["e", "f"], ["g", "h"]]))
	return _res(errs)


## VowService reads data.sanctum.bond_thresholds (A4 W2). The old data.bonds key is ignored.
static func _t_vow_break_threshold_path_is_wrong() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = cs.get_balance()
	_eq(errs, "no data.bonds key in real config", (cfg["data"] as Dictionary).has("bonds"), false)
	_eq(errs, "default config gives 30 and -30", JSON.stringify(VowService._get_bond_thresholds(cfg)), JSON.stringify({ "friend_min": 30, "rival_max": -30 }))
	((cfg["data"] as Dictionary)["sanctum"] as Dictionary)["bond_thresholds"] = { "rival_max": -60, "friend_min": 70 }
	_eq(errs, "moved sanctum.bond_thresholds is followed", JSON.stringify(VowService._get_bond_thresholds(cfg)), JSON.stringify({ "friend_min": 70, "rival_max": -60 }))
	(cfg["data"] as Dictionary)["bonds"] = { "rival_max": -10, "friend_min": 15 }
	_eq(errs, "data.bonds is ignored", JSON.stringify(VowService._get_bond_thresholds(cfg)), JSON.stringify({ "friend_min": 70, "rival_max": -60 }))

	# The thresholds reach only the logged bond types, never the strength.
	var fx := _vow_fixture(cs, 1, [["a", "b", -45]])
	var moved: Dictionary = fx["cfg"]
	((moved["data"] as Dictionary)["sanctum"] as Dictionary)["bond_thresholds"] = { "rival_max": -60, "friend_min": 70 }
	VowService.break_vow(moved, fx["save"], fx["ctx"], EconomyService.new(fx["save"]), fx["lg"], _T)
	var seen: String = ""
	for ev: Dictionary in (fx["lg"] as StructuredLogger).get_logs():
		if str(ev["type"]) == "sanctum.bond_updated":
			seen = "%s>%s" % [ev["data"]["bond_type_before"], ev["data"]["bond_type_after"]]
	_eq(errs, "logged type uses the moved line", seen, "neutral>neutral")
	return _res(errs)


# ── 7. companion join ───────────────────────────────────────────────────────

## KNOWN DEFECT (V2-BOND-004 will change this): a new companion starts at -30 against every roster Echo,
## and -30 equals rival_max, so each one is a rival on day one.
static func _t_companion_join_seeds_rival_edges() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var data: Dictionary = _data(cs)
	var thr: Dictionary = ConfigService.get_bond_thresholds_cfg(cs)
	var debuff: int = int(((data["contact"] as Dictionary)["recruitment"] as Dictionary)["companion_bond_debuff"])
	_eq(errs, "debuff equals rival_max", debuff, int(thr["rival_max"]))
	_eq(errs, "debuff reads as rival", BondService.get_bond_type(debuff, thr), "rival")

	var echoes: Array = _echoes(cs, 2)
	var save: Dictionary = { "sanctum": { "roster": echoes, "active_party_ids": [], "bonds": _bonds(cs, [["echo_0001", "echo_0002", 40]]) } }
	var ally: Dictionary = { "id": "ally.1", "name": "Ally", "archetype_birth": "loyal", "traits": { "courage": 50, "wisdom": 50, "faith": 50 }, "stats": { "max_hp": 100 } }
	var contact: Dictionary = { "id": "contact.ally", "name": "Ally", "role": "witness" }
	var new_id: String = RecruitmentService.promote_ally_to_echo(ally, contact, save, data, _logger(), _T)
	var bonds: Array = (save["sanctum"] as Dictionary)["bonds"]
	_eq(errs, "new id", new_id, "echo_0003")
	_eq(errs, "edge to 1", _str(bonds, new_id, "echo_0001"), -30)
	_eq(errs, "edge to 2", _str(bonds, new_id, "echo_0002"), -30)
	_eq(errs, "existing edge untouched", _str(bonds, "echo_0001", "echo_0002"), 40)
	_eq(errs, "edge count", bonds.size(), 3)
	_eq(errs, "no meeting recorded", _met_pairs(bonds), [])
	return _res(errs)


# ── 8. party met ────────────────────────────────────────────────────────────

static func _party_fixture(cs: ConfigService, count: int) -> Dictionary:
	var fc := FlowContext.new()
	fc.config_service = cs
	var echoes: Array = _echoes(cs, count)
	fc.save_data = { "economy": { "ase": 0 }, "sanctum": { "roster": echoes, "active_party_ids": [], "bonds": [] } }
	fc.last_snapshot = { "type": FlowStateIds.ECHO_PARTY, "meta": { "t": 0 }, "data": {}, "actions": {} }
	var ctl := SanctumController.new(fc, cs, EconomyService.new(fc.save_data), _logger())
	return { "fc": fc, "ctl": ctl }


static func _toggle(fx: Dictionary, id: String) -> void:
	(fx["ctl"] as SanctumController).handle_party_toggle({ "payload": { "echo_id": id } }, _T)


static func _encounters(fx: Dictionary) -> String:
	return JSON.stringify(_met_pairs(_bonds_of(fx)))


## Canonical pairs whose record has a `met`, in bonds order.
static func _met_pairs(bonds: Array) -> Array:
	var out: Array = []
	for e: Dictionary in bonds:
		if not (e.get("met", {}) as Dictionary).is_empty():
			out.append([e["actor_a"], e["actor_b"]])
	return out


static func _meet(bonds: Array, pairs: Array) -> Array:
	return BondService.record_met(bonds, pairs, "party_toggle", _T)


## D-32 (B3): toggling the pending party writes no meeting. Echoes meet when they are deployed.
static func _t_party_toggle_writes_no_met() -> Dictionary:
	var errs: Array = []
	var fx := _party_fixture(_cs(), 3)
	_toggle(fx, "echo_0001")
	_eq(errs, "one Echo alone", _encounters(fx), "[]")
	_toggle(fx, "echo_0002")
	_eq(errs, "second toggled in", _encounters(fx), "[]")
	_toggle(fx, "echo_0003")
	_eq(errs, "third toggled in", _encounters(fx), "[]")
	_toggle(fx, "echo_0002")
	var sanctum: Dictionary = (fx["fc"] as FlowContext).save_data["sanctum"]
	_eq(errs, "party after toggle out", JSON.stringify(sanctum["active_party_ids"]), JSON.stringify(["echo_0001", "echo_0003"]))
	_toggle(fx, "echo_0002")
	_eq(errs, "toggles write no pair record", (sanctum["bonds"] as Array).size(), 0)
	return _res(errs)


# ── 9. party screen rows ────────────────────────────────────────────────────

## A bond changed only by a raw write (no visible event key) and never met stays hidden (D-22).
static func _t_party_rows_show_only_met_pairs() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var thr: Dictionary = ConfigService.get_bond_thresholds_cfg(cs)
	var roster: Array = _echoes(cs, 4)
	roster.append({ "id": "echo_0005", "name": "  " })
	var bonds: Array = _bonds(cs, [["echo_0001", "echo_0002", 40], ["echo_0001", "echo_0003", -50], ["echo_0001", "echo_0004", 10], ["echo_0001", "echo_0005", 5]])
	bonds = _meet(bonds, [["echo_0001", "echo_0002"], ["echo_0003", "echo_0001"], ["echo_0001", "echo_0005"]])
	var rows: Array = _rows("echo_0001", roster, bonds, thr)
	var shown: Array = []
	for r: Dictionary in rows:
		shown.append("%s|%d|%s|%d|%s|%s" % [r["echo_id"], r["tier"], r["tier_name"], r["strength"], r["bond_type"], r["name"]])
	_eq(errs, "rows sorted by tier, lowest first", shown, [
		"echo_0003|-3|Resentful|-50|rival|Echo 3", "echo_0005|0|Indifferent|5|neutral|Unknown Echo", "echo_0002|2|Friendly|40|friend|Echo 2"])
	var hidden: bool = true
	for r: Dictionary in rows:
		if str(r["echo_id"]) == "echo_0004":
			hidden = false
	_eq(errs, "bonded but never met stays hidden", hidden, true)
	var unmet: Array = _rows("echo_0004", roster, bonds, thr)
	_eq(errs, "no encounters gives no rows", unmet.size(), 0)
	var no_edge: Array = _rows("echo_0002", roster, _meet([], [["echo_0002", "echo_0003"]]), thr)
	_eq(errs, "met pair with no edge shows at 0", [no_edge.size(), no_edge[0]["strength"], no_edge[0]["tier_name"]], [1, 0, "Indifferent"])

	# The two screens that build rows read the same record and the same thresholds.
	var fc := FlowContext.new()
	fc.config_service = cs
	var rosters: Array = _echoes(cs, 3)
	fc.save_data = { "economy": { "ase": 0 }, "sanctum": { "roster": rosters, "active_party_ids": [],
		"bonds": _meet(_bonds(cs, [["echo_0001", "echo_0002", 40], ["echo_0001", "echo_0003", -50]]), [["echo_0001", "echo_0002"]]) } }
	var snap: Dictionary = FlowEchoPartyState.build_snapshot(fc, _T)
	var echo_rows: Array = (snap["data"] as Dictionary)["echoes"]
	_eq(errs, "echo_party rows for echo 1", JSON.stringify(echo_rows[0]["bond_entries"]), JSON.stringify(rows_for(rosters, fc, cs, "echo_0001")))
	_eq(errs, "echo_party shows only met pair", (echo_rows[0]["bond_entries"] as Array).size(), 1)
	_eq(errs, "echo_party echo 3 has no rows", (echo_rows[2]["bond_entries"] as Array).size(), 0)

	var data: Dictionary = _data(cs)
	var detail: Array = FlowSanctumState._build_echo_detail_roster(rosters, [], (fc.save_data["sanctum"] as Dictionary)["bonds"],
		{ "thresholds": thr }, (data["skills"] as Dictionary), (data["progression"] as Dictionary), 5, 0, data)
	_eq(errs, "sanctum detail rows match echo_party", JSON.stringify(detail[0]["bond_entries"]), JSON.stringify(echo_rows[0]["bond_entries"]))
	var built: Dictionary = SanctumSnapshotBuilder.build(fc, _T)
	var built_rows: Array = (built["data"] as Dictionary)["echo_detail_roster"]
	_eq(errs, "SanctumSnapshotBuilder rows match", JSON.stringify(built_rows[0]["bond_entries"]), JSON.stringify(echo_rows[0]["bond_entries"]))
	return _res(errs)


static func rows_for(roster: Array, fc: FlowContext, cs: ConfigService, id: String) -> Array:
	var sanctum: Dictionary = fc.save_data["sanctum"]
	return _rows(id, roster, sanctum["bonds"], ConfigService.get_bond_thresholds_cfg(cs))


static func _rows(id: String, roster: Array, bonds: Array, thr: Dictionary) -> Array:
	return BondService.entries_for(id, BondService.met_partners(bonds, id), roster, bonds, { "thresholds": thr })


# ── 10. the places that decide friend and rival ─────────────────────────────

static func _t_threshold_readers_agree_on_default() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	_eq(errs, "ConfigService.get_bond_thresholds_cfg", JSON.stringify(ConfigService.get_bond_thresholds_cfg(cs)), JSON.stringify({ "friend_min": 30.0, "rival_max": -30.0 }))
	_eq(errs, "VowService fallback (data.bonds)", JSON.stringify(VowService._get_bond_thresholds(cs.get_balance())), JSON.stringify({ "friend_min": 30, "rival_max": -30 }))
	_eq(errs, "Contact fallback key absent", ((_data(cs)["sanctum"] as Dictionary)["bond_triggers"] as Dictionary).has("thresholds"), false)
	# Literal -30 and 30 in ConversationService and WeavingRiteService agree at the line itself.
	var line: Array = _bonds(cs, [["a", "b", -30], ["a", "c", 30]])
	_eq(errs, "ConversationService rival at -30", _effects(["a", "b"], "a", [], line, 0.5, cs).size(), 3)
	_eq(errs, "ConversationService friend at 30", _effects(["a", "c"], "a", [], line, 0.5, cs).size(), 3)
	var save: Dictionary = { "sanctum": { "active_party_ids": ["a", "b", "c"], "bonds": line } }
	_eq(errs, "WeavingRiteService rival at -30", _rite_rivals("a", save, cs), 1)
	var thr: Dictionary = ConfigService.get_bond_thresholds_cfg(cs)
	_eq(errs, "get_bond_type at -30", BondService.get_bond_type(-30, thr), "rival")
	_eq(errs, "get_bond_type at 30", BondService.get_bond_type(30, thr), "friend")
	_eq(errs, "get_bond_type at -29 and 29", [BondService.get_bond_type(-29, thr), BondService.get_bond_type(29, thr)], ["neutral", "neutral"])
	return _res(errs)


## Every reader follows data.sanctum.bond_thresholds: ConversationService and WeavingRiteService since A2
## (R1, R2), VowService since A4 (W2), ContactController since A4 (W3).
static func _t_threshold_readers_diverge_when_config_moves() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	((cs._balance["data"] as Dictionary)["sanctum"] as Dictionary)["bond_thresholds"] = { "rival_max": -60, "friend_min": 70 }
	var thr: Dictionary = ConfigService.get_bond_thresholds_cfg(cs)
	_eq(errs, "config getter follows", JSON.stringify(thr), JSON.stringify({ "rival_max": -60, "friend_min": 70 }))
	var bonds: Array = _bonds(cs, [["a", "b", -45], ["a", "c", 40]])
	_eq(errs, "type at -45", BondService.get_bond_type(-45, thr), "neutral")
	_eq(errs, "VowService follows it", JSON.stringify(VowService._get_bond_thresholds(cs.get_balance())), JSON.stringify({ "friend_min": 70, "rival_max": -60 }))
	_eq(errs, "ConversationService follows config at -45 (no rival)", _effects(["a", "b"], "a", [], bonds, 0.5, cs).size(), 2)
	_eq(errs, "ConversationService follows config at 40 (no friend)", _effects(["a", "c"], "a", [], bonds, 0.5, cs).size(), 2)
	_eq(errs, "WeavingRiteService follows config at -45 (no rival)", _rite_rivals("a", { "sanctum": { "active_party_ids": ["a", "b"], "bonds": bonds } }, cs), 0)

	# BondConsequenceService reads the config getter: at friend_min 70 the pair at 26 never reaches the protect line.
	var fx := _combat(cs, [_actor("a"), _actor("b")], _bonds(cs, [["a", "b", 26]]), { "a": 1 })
	(fx["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "win")
	_eq(errs, "combat follows the moved line", _str(_bonds_of(fx), "a", "b"), 30)
	return _res(errs)


# ── 11. the recovery slot ───────────────────────────────────────────────────

## D-23 (fixed in B1, D-68): each writer keeps its own source entry. The slot reads the product, so
## no writer erases another and the write order does not matter.
static func _t_recovery_slot_composes() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var rows: Array = [["echo_0001", "echo_0002", 40]]

	# Order A is the production order for a won path: the fight end, then the run end.
	var a := _slot_fixture(cs, rows)
	(a["bond"] as BondConsequenceService).apply_bond_aftermath_modifiers(_T, "win")
	var after_bond: Array = _mod(a["echo"])
	(a["emo"] as EmotionConsequenceService).apply_run_emotion_modifiers("victory", _T)
	_eq(errs, "A: grief set first", after_bond, [0.5, 1.5, 3])
	_eq(errs, "A: grief and victory compose", _mod(a["echo"]), [0.75, 1.5, 3])

	var b := _slot_fixture(cs, rows)
	(b["emo"] as EmotionConsequenceService).apply_run_emotion_modifiers("victory", _T)
	(b["bond"] as BondConsequenceService).apply_bond_aftermath_modifiers(_T, "win")
	_eq(errs, "B: same result in the other order", _mod(b["echo"]), [0.75, 1.5, 3])

	# The vow break writes the whole roster; it composes with the grief.
	var c := _slot_fixture(cs, rows)
	(c["bond"] as BondConsequenceService).apply_bond_aftermath_modifiers(_T, "win")
	var vow := VowConsequenceService.new(c["fc"], cs, EconomyService.new((c["fc"] as FlowContext).save_data), _logger())
	vow.apply_vow_break_aftermath({ "vow_id": "tikoro_nko_agyina", "tier": 1, "morale_delta": 0, "fear_delta": 0, "ase_spent": 0, "bond_score_delta": 0 }, cs.get_balance(), _T)
	_eq(errs, "vow break composes with grief", _mod(c["echo"]), [0.25, 0.75, 3])

	# Institution: its own entry, own ticks. The grief expires first, the hearth stays.
	var d := _slot_fixture(cs, rows)
	(d["bond"] as BondConsequenceService).apply_bond_aftermath_modifiers(_T, "win")
	var dsave: Dictionary = (d["fc"] as FlowContext).save_data
	(dsave["sanctum"] as Dictionary)["institutions"] = { "hearth": { "unlocked": true, "condition": "healthy", "occupant_ids": ["echo_0001"] } }
	var bldg: Dictionary = ConfigService.get_buildings_cfg(cs)
	var rec_cfg: Dictionary = ConfigService.get_emotion_recovery_cfg(cs)
	InstitutionService.apply_institution_modifiers(dsave, bldg, ConfigService.get_institutions_cfg(cs), _logger(), _T, rec_cfg)
	var hearth: Dictionary = bldg["hearth"]
	var h_m := float(hearth["morale_mul_healthy"])
	var h_f := float(hearth["fear_mul_healthy"])
	var h_t := int(hearth.get("ticks", 4))
	_eqn(errs, "institution composes with grief", _mod(d["echo"]), [0.5 * h_m, 1.5 * h_f, h_t])
	for _i in range(3):
		EmotionRecoveryService.apply_recovery_from_elapsed([d["echo"]], 600, rec_cfg, 80, _logger(), _T)
	_eqn(errs, "grief expires after 3 ticks, hearth stays", _mod(d["echo"]), [h_m, h_f, h_t - 3])

	var echo: Dictionary = { "id": "x" }
	EmotionRecoveryService.set_modifier(echo, 2.0, 3.0, -5, _logger(), _T)
	_eq(errs, "negative ticks clamp to 0", _mod(echo), [2.0, 3.0, 0])
	EmotionRecoveryService.set_modifier(echo, 9.0, 9.0, 1, _logger(), _T)
	_eq(errs, "set_modifier overwrites", _mod(echo), [9.0, 9.0, 1])
	return _res(errs)


static func _slot_fixture(cs: ConfigService, rows: Array) -> Dictionary:
	var echoes: Array = _echoes(cs, 2)
	var fc := FlowContext.new()
	fc.config_service = cs
	fc.save_data = { "sanctum": { "roster": echoes, "active_party_ids": ["echo_0001", "echo_0002"], "bonds": _bonds(cs, rows), "rival_incidents": [] } }
	var ectx := EncounterContext.new()
	ectx.actors = [_actor("echo_0001"), _actor("echo_0002", _ARCH_NEUTRAL, true)]
	fc.encounter_ctx = ectx
	var lg := _logger()
	return { "fc": fc, "echo": echoes[0], "bond": BondConsequenceService.new(fc, cs, lg), "emo": EmotionConsequenceService.new(fc, cs, lg) }


# ── 12. Judgment ────────────────────────────────────────────────────────────

static func _party_widths(cs: ConfigService, rows: Array, party: Array) -> Dictionary:
	var echoes: Array = _echoes(cs, 4)
	var save: Dictionary = { "sanctum": { "roster": echoes, "active_party_ids": party, "bonds": _bonds(cs, rows) } }
	var widths: Dictionary = {}
	for e: Dictionary in _StagePartyStance.read_party(save, _data(cs)):
		widths[str(e["id"])] = float(e["width"])
	return widths


static func _t_judgment_bond_support_and_density() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var data: Dictionary = _data(cs)
	var thr: Dictionary = ConfigService.get_bond_thresholds_cfg(cs)
	var scale: Dictionary = ((data["maturity_expression"] as Dictionary)["autonomy_outputs"] as Dictionary)["bond_scale"]
	_eq(errs, "cfg max_bonds", int(scale["max_bonds"]), 4)

	var friend := { "strength": 40 }
	var rival := { "strength": -40 }
	var neutral := { "strength": 5 }
	var v: Dictionary = MaturityExpressionService._bond_support_and_density([friend, friend], thr, scale)
	_eq(errs, "two friends", [v["support"], v["density"]], [0.5, 0.5])
	v = MaturityExpressionService._bond_support_and_density([rival, rival], thr, scale)
	_eq(errs, "two rivals", [v["support"], v["density"]], [-0.5, 0.5])
	v = MaturityExpressionService._bond_support_and_density([friend, rival, neutral], thr, scale)
	_eq(errs, "friend, rival, neutral", [v["support"], v["density"]], [0.0, 0.5])
	v = MaturityExpressionService._bond_support_and_density([friend, friend, friend, friend, friend], thr, scale)
	_eq(errs, "five friends clamp at 1", [v["support"], v["density"]], [1.0, 1.0])

	# Through the stage reader: the width of each Echo moves by bond_support_weight * support.
	var party: Array = ["echo_0001", "echo_0002", "echo_0003"]
	var base := _party_widths(cs, [], party)
	var friends := _party_widths(cs, [["echo_0001", "echo_0002", 40], ["echo_0001", "echo_0003", 40]], party)
	var rivals := _party_widths(cs, [["echo_0001", "echo_0002", -40], ["echo_0001", "echo_0003", -40]], party)
	var outside := _party_widths(cs, [["echo_0001", "echo_0004", 40]], party)
	var w: float = float(((data["maturity_expression"] as Dictionary)["autonomy_outputs"] as Dictionary)["judgment"]["bond_support_weight"])
	_near(errs, "echo 1 with two friends", friends["echo_0001"] - base["echo_0001"], w * 0.5)
	_near(errs, "echo 2 with one friend", friends["echo_0002"] - base["echo_0002"], w * 0.25)
	_near(errs, "echo 1 with two rivals", rivals["echo_0001"] - base["echo_0001"], -w * 0.5)
	_near(errs, "bond to a non-party Echo counts for nothing", outside["echo_0001"] - base["echo_0001"], 0.0)
	for id: String in party:
		if base[id] <= 0.0 or base[id] >= 1.0:
			errs.append("fixture: base width of %s sits on a clamp (%s)" % [id, str(base[id])])
	return _res(errs)


# ── 13. combat bias ─────────────────────────────────────────────────────────

static func _bias_of(arb: BehaviorArbiter, bonds: Array, thr: Dictionary, cfg: Dictionary, target: String) -> float:
	var cand: Dictionary = { "action_type": "protect_ally", "target_id": target, "_score": 0.0 }
	arb._apply_bond_bias([cand], { "id": "a" }, bonds, thr, cfg)
	return float((cand.get("_score_bias", {}) as Dictionary).get("bond", 0.0))


static func _t_combat_bond_bias_and_style_pressure() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var thr: Dictionary = ConfigService.get_bond_thresholds_cfg(cs)
	var cfg: Dictionary = ConfigService.get_bond_behavior_cfg(cs)
	_eq(errs, "cfg", [cfg["friend_protect_weight_bonus"], cfg["rival_protect_penalty"]], [12.0, -10.0])
	var arb := BehaviorArbiter.new({})
	var bonds: Array = _bonds(cs, [["a", "f", 30], ["a", "r", -30], ["a", "n", 29], ["a", "m", -29]])
	_eq(errs, "friend", _bias_of(arb, bonds, thr, cfg, "f"), 12.0)
	_eq(errs, "rival", _bias_of(arb, bonds, thr, cfg, "r"), -10.0)
	_eq(errs, "29 neutral", _bias_of(arb, bonds, thr, cfg, "n"), 0.0)
	_eq(errs, "-29 neutral", _bias_of(arb, bonds, thr, cfg, "m"), 0.0)
	_eq(errs, "no edge", _bias_of(arb, bonds, thr, cfg, "q"), 0.0)
	_eq(errs, "empty config uses literals", _bias_of(arb, bonds, thr, {}, "f"), 12.0)

	var not_protect: Dictionary = { "action_type": "melee_attack", "target_id": "f", "_score": 0.0 }
	arb._apply_bond_bias([not_protect], { "id": "a" }, bonds, thr, cfg)
	_eq(errs, "only protect_ally is biased", not_protect.has("_score_bias"), false)

	# FINDING (not in the plan's defect list): style pressure is 1.0 for a friend and 0.0 for a rival.
	var actor: Dictionary = { "id": "a" }
	_eq(errs, "pressure friend", arb._movement_style_bond_pressure(bonds, actor, "f", thr), 1.0)
	_eq(errs, "pressure rival", arb._movement_style_bond_pressure(bonds, actor, "r", thr), 0.0)
	_eq(errs, "pressure neutral", arb._movement_style_bond_pressure(bonds, actor, "n", thr), 0.0)
	_eq(errs, "pressure no subject", arb._movement_style_bond_pressure(bonds, actor, "", thr), 0.0)
	return _res(errs)


# ── 14. tiers and types ─────────────────────────────────────────────────────

static func _t_tier_table_and_bond_type() -> Dictionary:
	var errs: Array = []
	var cases: Array = [[100, 5], [90, 5], [89, 4], [70, 4], [69, 3], [50, 3], [49, 2], [30, 2], [29, 1], [10, 1], [9, 0],
		[0, 0], [-9, 0], [-10, -1], [-29, -1], [-30, -2], [-49, -2], [-50, -3], [-69, -3], [-70, -4], [-89, -4], [-90, -5], [-100, -5]]
	for c: Array in cases:
		_eq(errs, "tier of %d" % int(c[0]), BondService.get_tier(int(c[0])), int(c[1]))
	_eq(errs, "tier names", BondService.TIER_NAMES, ["Nemesis", "Rival", "Resentful", "Tense", "Wary", "Indifferent", "Familiar", "Friendly", "Trusted", "Bonded", "Kindred"])
	_eq(errs, "name of tier -5 and 5", [BondService.get_tier_name(-5), BondService.get_tier_name(5)], ["Nemesis", "Kindred"])
	_eq(errs, "name clamps", [BondService.get_tier_name(-9), BondService.get_tier_name(9)], ["Nemesis", "Kindred"])
	# The type line (30) and the tier cuts (10, 30, ...) are separate: tier 2 starts at 30, tier 1 is still neutral.
	var thr: Dictionary = ConfigService.get_bond_thresholds_cfg(_cs())
	_eq(errs, "type at tier 1", BondService.get_bond_type(10, thr), "neutral")
	_eq(errs, "type at -10 (tier -1)", BondService.get_bond_type(-10, thr), "neutral")
	_eq(errs, "empty thresholds use 30 and -30", [BondService.get_bond_type(30, {}), BondService.get_bond_type(-30, {})], ["friend", "rival"])
	return _res(errs)


# ── 15. Resolve card Bonds rows (D3b-3, D-111) ──────────────────────────────

const _ROSTER: Array = [
	{ "id": "a", "name": "Ama" }, { "id": "b", "name": "Bo" }, { "id": "c", "name": "Cy" }, { "id": "d", "name": "Di" },
	{ "id": "e", "name": "Eko" }, { "id": "f", "name": "Fia" }, { "id": "g", "name": "Gus" }, { "id": "h", "name": "Hal" },
]


## { before, after, cfg, card }: pairs from [a, b, strength] rows, then `changes` applied with an automatic event key,
## so the real limits (cap 25, floor -60) bind. The card is the read of the two arrays.
static func _card_case(rows: Array, changes: Array, roster: Array = _ROSTER) -> Dictionary:
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	var before: Array = _bonds(cs, rows)
	var after: Array = before.duplicate(true)
	var budget: Dictionary = {}
	var list: Array = []
	for c_v: Variant in changes:
		var c: Array = c_v
		list.append({ "a": str(c[0]), "b": str(c[1]), "delta": int(c[2]), "reason": "test", "event_key": "fight.test" })
	after = BondService.apply_pair_changes(after, list, cfg, null, 5, budget)
	return { "before": before, "after": after, "cfg": cfg, "card": BondCardChanges.rows_between(before, after, roster, cfg) }


static func _t_card_rows_friend_rises_across_a_tier() -> Dictionary:
	var errs: Array = []
	var res := _card_case([["a", "b", 28]], [["a", "b", 4]])
	var card: Dictionary = res["card"]
	var rows: Array = card["rows"]
	_eq(errs, "one row", rows.size(), 1)
	_eq(errs, "no more", card["more"], 0)
	if rows.size() == 1:
		var r: Dictionary = rows[0]
		_eq(errs, "ids and names", [r["a_id"], r["b_id"], r["a_name"], r["b_name"]], ["a", "b", "Ama", "Bo"])
		_eq(errs, "tiers", [r["tier_from"], r["tier_to"]], [1, 2])
		_eq(errs, "tier words from the service", [r["tier_from_name"], r["tier_to_name"]], [BondService.get_tier_name(1), BondService.get_tier_name(2)])
		_eq(errs, "friend, crossed, no reason", [r["bond_type"], r["crossed"], r.has("reason"), r.has("reason_text")], ["friend", true, false, false])
	return _res(errs)


static func _t_card_rows_rival_falls_across_a_tier() -> Dictionary:
	var errs: Array = []
	var res := _card_case([["c", "d", -49]], [["c", "d", -3]])
	var rows: Array = res["card"]["rows"]
	_eq(errs, "one row", rows.size(), 1)
	if rows.size() == 1:
		var r: Dictionary = rows[0]
		_eq(errs, "tiers", [r["tier_from"], r["tier_to"]], [-2, -3])
		_eq(errs, "tier words", [r["tier_from_name"], r["tier_to_name"]], [BondService.get_tier_name(-2), BondService.get_tier_name(-3)])
		_eq(errs, "rival and crossed", [r["bond_type"], r["crossed"]], ["rival", true])
	return _res(errs)


static func _t_card_rows_cap_up_and_cap_down_words() -> Dictionary:
	var errs: Array = []
	var up := _card_case([["e", "f", 0], ["g", "h", 92]], [["e", "f", 40], ["g", "h", 40]])
	var rows: Array = up["card"]["rows"]
	_eq(errs, "cap up rows", rows.size(), 2)
	for r_v: Variant in rows:
		var r: Dictionary = r_v
		_eq(errs, "%s cap up reason" % r["a_id"], [r["reason"], r["reason_text"]], ["cap", BondService.REASON_WORDS["cap_up"]])
	if rows.size() == 2:
		_eq(errs, "e|f crosses, g|h stays at the top tier", [(rows[0] as Dictionary)["crossed"], (rows[1] as Dictionary)["crossed"]], [true, false])
	var down := _card_case([["e", "f", -20]], [["e", "f", -40]])
	var drows: Array = down["card"]["rows"]
	_eq(errs, "cap down rows", drows.size(), 1)
	if drows.size() == 1:
		_eq(errs, "cap down text", [(drows[0] as Dictionary)["reason"], (drows[0] as Dictionary)["reason_text"]], ["cap", BondService.REASON_WORDS["cap_down"]])
	_eq(errs, "words are non-empty", BondService.REASON_WORDS.values().all(func(v: Variant) -> bool: return str(v) != ""), true)
	return _res(errs)


static func _t_card_rows_floor_holds_without_a_tier_change() -> Dictionary:
	var errs: Array = []
	var res := _card_case([["a", "b", -70]], [["a", "b", -5]])
	var rows: Array = res["card"]["rows"]
	_eq(errs, "one row", rows.size(), 1)
	if rows.size() == 1:
		var r: Dictionary = rows[0]
		_eq(errs, "floor reason", [r["reason"], r["reason_text"]], ["floor", BondService.REASON_WORDS["floor"]])
		_eq(errs, "not crossed, same tier", [r["crossed"], r["tier_from"], r["tier_to"], r["bond_type"]], [false, -4, -4, "rival"])
	return _res(errs)


static func _t_card_rows_skip_unchanged_tier_and_no_clamp() -> Dictionary:
	var res := _card_case([["a", "b", 12]], [["a", "b", 3]])
	var errs: Array = []
	_eq(errs, "no row", (res["card"]["rows"] as Array).size(), 0)
	_eq(errs, "no more", res["card"]["more"], 0)
	return _res(errs)


static func _t_card_rows_no_change_adds_no_key() -> Dictionary:
	var errs: Array = []
	var res := _card_case([["a", "b", 12]], [])
	_eq(errs, "no rows", (res["card"]["rows"] as Array).size(), 0)
	var data: Dictionary = { "victory": true }
	ResolveSnapshotBuilder.add_bond_changes(data, res["card"]["rows"], int(res["card"]["more"]))
	_eq(errs, "no bond_changes key", data.has("bond_changes"), false)
	_eq(errs, "no bond_changes_more key", data.has("bond_changes_more"), false)
	return _res(errs)


static func _t_card_rows_cap_four_strongest_first() -> Dictionary:
	var errs: Array = []
	var rows_in: Array = []
	var changes: Array = []
	var deltas: Array = [4, 7, 4, 5, 3, 6]
	var roster: Array = []
	for i in range(deltas.size()):
		rows_in.append(["p%da" % i, "p%db" % i, 9])
		changes.append(["p%da" % i, "p%db" % i, deltas[i]])
		roster.append({ "id": "p%da" % i, "name": "A%d" % i })
		roster.append({ "id": "p%db" % i, "name": "B%d" % i })
	var res := _card_case(rows_in, changes, roster)
	var rows: Array = res["card"]["rows"]
	var ids: Array = []
	for r_v: Variant in rows:
		ids.append((r_v as Dictionary)["a_id"])
	_eq(errs, "four rows, strongest first, tie keeps bonds array order", ids, ["p1a", "p5a", "p3a", "p0a"])
	_eq(errs, "two left out", res["card"]["more"], 2)
	var data: Dictionary = {}
	ResolveSnapshotBuilder.add_bond_changes(data, rows, int(res["card"]["more"]))
	_eq(errs, "card keys", [(data["bond_changes"] as Array).size(), data["bond_changes_more"]], [4, 2])
	var exact := _card_case(rows_in.slice(0, 4), changes.slice(0, 4), roster)
	_eq(errs, "exactly four: no more", [(exact["card"]["rows"] as Array).size(), exact["card"]["more"]], [4, 0])
	var d2: Dictionary = {}
	ResolveSnapshotBuilder.add_bond_changes(d2, exact["card"]["rows"], int(exact["card"]["more"]))
	_eq(errs, "exactly four: no more key", d2.has("bond_changes_more"), false)
	return _res(errs)


## The card read writes nothing: the saved bonds and their event rings are byte-equal to a fight run that never asks.
static func _t_card_rows_read_only_and_saved_bonds_equal() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var actors: Array = [_actor("a"), _actor("b")]
	var plain := _combat(cs, actors.duplicate(true), _bonds(cs, [["a", "b", 8]]))
	(plain["svc"] as BondConsequenceService).apply_combat_bond_triggers(_T, "win")
	var read := _combat(cs, actors.duplicate(true), _bonds(cs, [["a", "b", 8]]))
	for fx: Dictionary in [plain, read]:
		for r: Dictionary in ((fx["fc"] as FlowContext).save_data["sanctum"] as Dictionary)["roster"]:
			r["name"] = str(r["id"]).to_upper()
	var svc := read["svc"] as BondConsequenceService
	var before: Array = svc.bonds_copy()
	svc.apply_combat_bond_triggers(_T, "win")
	var written: String = JSON.stringify(_bonds_of(read), "", true)
	var card: Dictionary = svc.card_bond_changes(before)
	svc.card_bond_changes(before)
	_eq(errs, "saved bonds equal a run with no card read", JSON.stringify(_bonds_of(read), "", true), JSON.stringify(_bonds_of(plain), "", true))
	_eq(errs, "the card read changed nothing", JSON.stringify(_bonds_of(read), "", true), written)
	_eq(errs, "whole sanctum equal", JSON.stringify((read["fc"] as FlowContext).save_data, "", true), JSON.stringify((plain["fc"] as FlowContext).save_data, "", true))
	_eq(errs, "the win crossed the tier line (8 -> 12)", (card["rows"] as Array).size(), 1)
	var edge: Dictionary = BondService.get_edge(_bonds_of(read), "a", "b")
	if (card["rows"] as Array).size() == 1:
		_eq(errs, "tier_to equals the saved tier", (card["rows"][0] as Dictionary)["tier_to"], BondService.get_tier(int(edge["strength"]), ConfigService.get_bond_cfg(cs)["tier_cuts"]))
	return _res(errs)


static func _t_card_rows_double_build_stable() -> Dictionary:
	var errs: Array = []
	var res := _card_case([["a", "b", 28], ["a", "c", -70]], [["a", "b", 4], ["a", "c", -5]])
	var first: Dictionary = BondCardChanges.rows_between(res["before"], res["after"], _ROSTER, res["cfg"])
	var second: Dictionary = BondCardChanges.rows_between(res["before"], res["after"], _ROSTER, res["cfg"])
	_eq(errs, "same rows twice", JSON.stringify(first), JSON.stringify(second))
	var d1: Dictionary = {}
	var d2: Dictionary = {}
	ResolveSnapshotBuilder.add_bond_changes(d1, first["rows"], int(first["more"]))
	ResolveSnapshotBuilder.add_bond_changes(d2, second["rows"], int(second["more"]))
	_eq(errs, "same card data twice", JSON.stringify(d1), JSON.stringify(d2))
	_eq(errs, "two rows", (first["rows"] as Array).size(), 2)
	return _res(errs)


static func _t_card_rows_skip_non_roster_pairs() -> Dictionary:
	var errs: Array = []
	var res := _card_case([["a", "b", 9], ["a", "guide_spirit_01", 9], ["c", "ally_x", 9], ["d", "e", 9]],
		[["a", "b", 14], ["a", "guide_spirit_01", 14], ["c", "ally_x", 14], ["d", "e", 14]])
	var rows: Array = res["card"]["rows"]
	var ids: Array = []
	for r_v: Variant in rows:
		ids.append((r_v as Dictionary)["a_id"] + "|" + (r_v as Dictionary)["b_id"])
	_eq(errs, "roster pairs only", ids, ["a|b", "d|e"])
	_eq(errs, "skipped pairs are not counted in more", res["card"]["more"], 0)
	var nameless := BondCardChanges.rows_between(res["before"], res["after"], [{ "id": "a", "name": "Ama" }, { "id": "b", "name": " " }], res["cfg"])
	_eq(errs, "an empty roster name is skipped", (nameless["rows"] as Array).size(), 0)
	var many_in: Array = []
	var many_ch: Array = []
	var roster: Array = []
	for i in range(6):
		many_in.append(["q%da" % i, "q%db" % i, 9])
		many_ch.append(["q%da" % i, "q%db" % i, 14])
		if i < 5:
			roster.append({ "id": "q%da" % i, "name": "A" })
			roster.append({ "id": "q%db" % i, "name": "B" })
	var many := _card_case(many_in, many_ch, roster)
	_eq(errs, "5 roster pairs: 4 rows, more 1 (skipped sixth ignored)", [(many["card"]["rows"] as Array).size(), many["card"]["more"]], [4, 1])
	return _res(errs)


static func _t_card_rows_cap_reason_follows_net_direction() -> Dictionary:
	var errs: Array = []
	var cases: Array = [
		["friend side, net up", [["a", "b", 5]], [["a", "b", 30], ["a", "b", -10]], "cap_up"],
		["friend side, net down", [["a", "b", 40]], [["a", "b", -30], ["a", "b", 10]], "cap_down"],
		["rival side, net down", [["c", "d", -35]], [["c", "d", -30], ["c", "d", 10]], "cap_down"],
		["rival side, net up", [["c", "d", -40]], [["c", "d", 30], ["c", "d", -10]], "cap_up"],
	]
	for c: Array in cases:
		var res := _card_case(c[1], c[2])
		var rows: Array = res["card"]["rows"]
		if rows.size() != 1:
			errs.append("%s: %d rows" % [c[0], rows.size()])
			continue
		_eq(errs, str(c[0]), (rows[0] as Dictionary)["reason_text"], BondService.REASON_WORDS[c[3]])
	return _res(errs)


## Old clamped events in the BEFORE ring must not read as this fight's.
static func _t_card_rows_ignore_old_events_in_the_ring() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	var old: Array = [{ "a": "a", "b": "b", "delta": -5, "reason": "old", "event_key": "old.floor" }]
	var start: Array = _bonds(cs, [["a", "b", -75]])
	start = BondService.apply_pair_changes(start, old, cfg, null, 1, {})
	var edge: Dictionary = BondService.get_edge(start, "a", "b")
	_eq(errs, "fixture holds an old floor event", ((edge["events"] as Array).back() as Dictionary).has("clamped"), true)
	var after: Array = BondService.apply_pair_changes(start.duplicate(true), [{ "a": "a", "b": "b", "delta": 3, "reason": "new", "event_key": "new.small" }], cfg, null, 5, {})
	_eq(errs, "small change, same tier, old floor event: no row", (BondCardChanges.rows_between(start, after, _ROSTER, cfg)["rows"] as Array).size(), 0)

	# A full ring (12) drops its oldest entries when one event is added.
	var full: Array = _bonds(cs, [["a", "b", -75]])
	for i in range(14):
		full = BondService.apply_pair_changes(full, [{ "a": "a", "b": "b", "delta": -1, "reason": "old", "event_key": "old.%d" % i }], cfg, null, 1, {})
	var ring: Array = (BondService.get_edge(full, "a", "b")["events"] as Array)
	_eq(errs, "ring is full", ring.size(), 12)
	var after2: Array = BondService.apply_pair_changes(full.duplicate(true), [{ "a": "a", "b": "b", "delta": 3, "reason": "new", "event_key": "new.small" }], cfg, null, 5, {})
	var ring2: Array = (BondService.get_edge(after2, "a", "b")["events"] as Array)
	_eq(errs, "ring dropped its oldest", [ring2.size(), ring2[0] == ring[0]], [12, false])
	_eq(errs, "full ring, old floor events: no row", (BondCardChanges.rows_between(full, after2, _ROSTER, cfg)["rows"] as Array).size(), 0)
	return _res(errs)
