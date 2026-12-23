# res://tests/BondSystemTests.gd
# V2-BOND-004 A1, A4: BondService Ask face, Resolve and Apply against the legacy path on the same input.
# The `_legacy_*` helpers are frozen copies of the old SocialGraphService bodies (deleted in A7)
# so the service is never compared with itself.
# The Maturity and WeavingRite callers are still the real, untouched legacy code.

class_name BondSystemTests
extends RefCounted

const _TESTS: Array = [
	"cfg_assembles_from_current_homes",
	"cfg_missing_keys_fall_back",
	"tier_parity_every_strength",
	"tier_cuts_come_from_config",
	"bond_type_parity_and_moved_thresholds",
	"view_type_connected",
	"web_matches_legacy_pair_lists",
	"near_matches_judgment_inputs",
	"entries_match_legacy_rows",
	"rival_count_matches_rite",
	"support_and_density_match_maturity",
	"social_graph_forwards_to_service",
	"outcome_shape_every_situation",
	"apply_matches_legacy_score_delta",
	"resolve_contact_effects_order",
	"resolve_rite_non_chosen_steps",
	"resolve_vow_break_every_edge",
	"resolve_companion_join_order",
	"resolve_party_met_and_record",
	"apply_writes_events_and_last_changed",
	"apply_once_key_writes_once",
	"ring_sizes_from_config",
	"met_only_record_is_neutral",
	"combat_triggers_match_legacy",
	"combat_triggers_reasons_in_pass_order",
	"combat_aftermath_matches_legacy",
	"rival_seeds_match_legacy",
	"party_rows_follow_tier_cuts",
	"met_records_do_not_change_real_combat",
	"ledger_dump_read_only",  # TEMP V2-BOND-004 ledger, remove at story close
	"limits_config_keys",
	"floor_stops_automatic_drop",
	"pair_below_floor_is_not_raised",
	"cap_limits_combat_triggers_in_one_dispatch",
	"positive_cap_and_shared_budget",
	"named_events_are_exempt",
	"cap_uses_net_with_mixed_signs",
	"clamp_reason_and_log",
	"limits_deterministic",
	"deploy_records_met_not_toggle",
	"double_deploy_keeps_first_meeting",
	"visible_event_pair_shows_without_met",
	"join_seed_hidden_until_deployed",
	"met_partners_without_a_party",
	"legacy_met_reads_legacy",
	"left_behind_mark_is_directed",
	"unmet_pair_shows_after_abandon",
	"mark_stamp_orders_names_most_recent_first",
	"lines_for_stayer_for_abandoned_and_for_both",
	"lines_name_four_then_and_n_more",
	"rows_carry_word_only_when_marked",
	"biggest_change_directions_by_pair_type",
	"biggest_change_tie_order",
	"biggest_change_skips_capped_and_unnamed",
]


static func register(runner: CoreTestRunner) -> void:
	for name: String in _TESTS:
		runner.register_test("bond_system/%s" % name, Callable(BondSystemTests, "_t_%s" % name))


# ── helpers ─────────────────────────────────────────────────────────────────

static func _cs() -> ConfigService:
	var cs := ConfigService.new()
	cs.load_balance()
	return cs


static func _res(errs: Array) -> Dictionary:
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


static func _eq(errs: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		errs.append("%s: got %s, want %s" % [label, str(got), str(want)])


## Fixture: a-b friend, a-c rival, a-d neutral, b-c friend (edge at the line), c-d rival (edge at the line),
## a-e a rival outside the party. Built through the production writer.
static func _bonds() -> Array:
	var thr: Dictionary = { "rival_max": -30, "friend_min": 30 }
	var bonds: Array = []
	for row_v: Variant in [["a", "b", 80], ["a", "c", -45], ["a", "d", 12], ["c", "b", 30], ["d", "c", -30], ["e", "a", -100]]:
		var row: Array = row_v
		bonds = BondService.apply_pair_changes(bonds, [{ "a": str(row[0]), "b": str(row[1]), "delta": int(row[2]) }], { "thresholds": thr }, null, 0)
	return bonds


static func _legacy_tier(strength: int) -> int:
	if strength >= 90: return 5
	if strength >= 70: return 4
	if strength >= 50: return 3
	if strength >= 30: return 2
	if strength >= 10: return 1
	if strength >= -9: return 0
	if strength >= -29: return -1
	if strength >= -49: return -2
	if strength >= -69: return -3
	if strength >= -89: return -4
	return -5


static func _legacy_type(strength: int, thresholds: Dictionary) -> String:
	if strength <= int(thresholds.get("rival_max", -30)):
		return "rival"
	if strength >= int(thresholds.get("friend_min", 30)):
		return "friend"
	return "neutral"


static func _legacy_pairs(bonds: Array, party_ids: Array, thresholds: Dictionary, want: String) -> Array:
	var result: Array = []
	for edge_v in bonds:
		var edge: Dictionary = edge_v
		var a := str(edge.get("actor_a", ""))
		var b := str(edge.get("actor_b", ""))
		if not (a in party_ids) or not (b in party_ids):
			continue
		if _legacy_type(int(edge.get("strength", 0)), thresholds) == want:
			result.append([a, b])
	return result


static func _legacy_entries(actor_id: String, roster: Array, bonds: Array, partner_ids: Array, thresholds: Dictionary) -> Array:
	if actor_id.is_empty() or partner_ids.is_empty():
		return []
	var name_by_id: Dictionary = {}
	for r_v in roster:
		var r: Dictionary = r_v
		name_by_id[str(r.get("id", ""))] = str(r.get("name", ""))
	var entries: Array = []
	for partner_id_v in partner_ids:
		var partner_id: String = str(partner_id_v)
		var edge: Dictionary = BondService.get_edge(bonds, actor_id, partner_id)
		var strength: int = int(edge.get("strength", 0)) if not edge.is_empty() else 0
		var tier: int = _legacy_tier(strength)
		var partner_name := str(name_by_id.get(partner_id, "")).strip_edges()
		if partner_name.is_empty():
			partner_name = "Unknown Echo"
		entries.append({
			"echo_id": partner_id, "name": partner_name, "tier": tier,
			"tier_name": BondService.TIER_NAMES[clampi(tier + 5, 0, 10)],
			"strength": strength, "bond_type": _legacy_type(strength, thresholds),
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("tier", 0)) < int(b.get("tier", 0)))
	return entries


# ── tests ───────────────────────────────────────────────────────────────────

static func _t_cfg_assembles_from_current_homes() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	_eq(errs, "thresholds", cfg["thresholds"], ConfigService.get_bond_thresholds_cfg(cs))
	_eq(errs, "threshold values as floats", [float(cfg["thresholds"]["friend_min"]), float(cfg["thresholds"]["rival_max"])], [30.0, -30.0])
	_eq(errs, "triggers", cfg["triggers"], ConfigService.get_bond_triggers_cfg(cs))
	_eq(errs, "behavior", cfg["behavior"], ConfigService.get_bond_behavior_cfg(cs))
	_eq(errs, "recovery", cfg["recovery"], ConfigService.get_bond_recovery_cfg(cs))
	_eq(errs, "rival archetypes", cfg["rival_archetypes"], ConfigService.get_rival_archetypes_cfg(cs))
	_eq(errs, "bond_scale max_bonds", float(cfg["bond_scale"]["max_bonds"]), 4.0)
	_eq(errs, "null service gives empty", ConfigService.get_bond_cfg(null), {})
	var pull: Dictionary = cfg["pull"]
	var w: Dictionary = pull["weights"]
	_eq(errs, "pull weights sum to 1.0", is_equal_approx(float(w["bond"]) + float(w["lean"]) + float(w["emotion"]) + float(w["judgment"]), 1.0), true)
	_eq(errs, "pull edges, ceiling, reluctance", [float(pull["band_weak_below"]), float(pull["band_strong_from"]), int(pull["override_max_per_echo"]), int(pull["reluctant_strength_below"])], [0.40, 0.70, 1, 15])
	return _res(errs)


static func _t_cfg_missing_keys_fall_back() -> Dictionary:
	var errs: Array = []
	var bonds: Array = _bonds()
	var v: Dictionary = BondService.view(bonds, {}, "a", "b")
	_eq(errs, "empty cfg view", [v["strength"], v["tier"], v["type"]], [80, 4, "friend"])
	_eq(errs, "empty cfg type", BondService.type_of(bonds, {}, "a", "c"), "rival")
	_eq(errs, "wrong-sized cuts fall back", BondService.view(bonds, { "tier_cuts": [1, 2] }, "a", "b")["tier"], 4)
	_eq(errs, "empty cfg density", BondService.support_and_density(bonds, {}, "a", ["b", "c", "d"]), { "support": 0.0, "density": 0.5 })
	return _res(errs)


static func _t_tier_parity_every_strength() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	for s in range(-100, 101):
		var want: int = _legacy_tier(s)
		_eq(errs, "default cuts at %d" % s, BondService.get_tier(s), want)
		_eq(errs, "config cuts at %d" % s, BondService.get_tier(s, cfg["tier_cuts"]), want)
	for tier in range(-7, 8):
		_eq(errs, "name %d" % tier, BondService.get_tier_name(tier), BondService.TIER_NAMES[clampi(tier + 5, 0, 10)])
	return _res(errs)


static func _t_tier_cuts_come_from_config() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	var cuts: Array = []
	for c: Variant in cfg["tier_cuts"]:
		cuts.append(int(c))
	_eq(errs, "config cuts", cuts, [10, 30, 50, 70, 90])
	_eq(errs, "config cuts equal the code default", cuts, BondService.DEFAULT_TIER_CUTS)
	var moved: Dictionary = { "tier_cuts": [20, 40, 60, 80, 95] }
	var bonds: Array = _bonds()
	_eq(errs, "a-b 80 under moved cuts", BondService.view(bonds, moved, "a", "b")["tier"], 4)
	_eq(errs, "a-d 12 under moved cuts is neutral", BondService.view(bonds, moved, "a", "d")["tier"], 0)
	_eq(errs, "a-c -45 under moved cuts", BondService.view(bonds, moved, "a", "c")["tier"], -2)
	return _res(errs)


static func _t_bond_type_parity_and_moved_thresholds() -> Dictionary:
	var errs: Array = []
	var thr_sets: Array = [ConfigService.get_bond_thresholds_cfg(_cs()), {}, { "rival_max": -10, "friend_min": 15 }]
	for thr_v: Variant in thr_sets:
		var thr: Dictionary = thr_v
		for s in range(-100, 101):
			_eq(errs, "type at %d for %s" % [s, str(thr)], BondService.get_bond_type(s, thr), _legacy_type(s, thr))
	return _res(errs)


static func _t_view_type_connected() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	var bonds: Array = _bonds()
	var v: Dictionary = BondService.view(bonds, cfg, "b", "a")
	_eq(errs, "view a-b given in reverse order", v, { "exists": true, "strength": 80, "tier": 4, "tier_name": "Bonded", "type": "friend" })
	v = BondService.view(bonds, cfg, "b", "d")
	_eq(errs, "view with no edge", v, { "exists": false, "strength": 0, "tier": 0, "tier_name": "Indifferent", "type": "neutral" })
	for pair_v: Variant in [["a", "b"], ["a", "c"], ["a", "d"], ["b", "c"], ["c", "d"], ["b", "d"], ["a", "e"]]:
		var pair: Array = pair_v
		var edge: Dictionary = BondService.get_edge(bonds, str(pair[0]), str(pair[1]))
		var want_type: String = _legacy_type(int(edge.get("strength", 0)), ConfigService.get_bond_thresholds_cfg(_cs()))
		_eq(errs, "type_of %s" % str(pair), BondService.type_of(bonds, cfg, str(pair[0]), str(pair[1])), want_type)
		# BondConsequenceService reads "connected" as `type != "neutral"` (the grief gate).
		_eq(errs, "connected %s" % str(pair), BondService.connected(bonds, cfg, str(pair[0]), str(pair[1])), want_type != "neutral")
	_eq(errs, "connected is symmetric", BondService.connected(bonds, cfg, "c", "a"), BondService.connected(bonds, cfg, "a", "c"))
	return _res(errs)


static func _t_web_matches_legacy_pair_lists() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	var thr: Dictionary = cfg["thresholds"]
	var bonds: Array = _bonds()
	for ids_v: Variant in [["a", "b", "c", "d"], ["a", "b", "c", "d", "e"], ["a", "d"], ["b"], []]:
		var ids: Array = ids_v
		var friends: Array = []
		var rivals: Array = []
		var both: Array = []
		for row_v: Variant in BondService.web(bonds, cfg, ids):
			var row: Dictionary = row_v
			both.append([row["a"], row["b"]])
			if row["type"] == "friend":
				friends.append([row["a"], row["b"]])
			else:
				rivals.append([row["a"], row["b"]])
		_eq(errs, "friends in %s" % str(ids), friends, _legacy_pairs(bonds, ids, thr, "friend"))
		_eq(errs, "rivals in %s" % str(ids), rivals, _legacy_pairs(bonds, ids, thr, "rival"))
		_eq(errs, "web size in %s" % str(ids), both.size(), friends.size() + rivals.size())
	var row0: Dictionary = BondService.web(bonds, cfg, ["a", "b"])[0]
	_eq(errs, "web row shape", row0, { "a": "a", "b": "b", "strength": 80, "type": "friend" })
	return _res(errs)


static func _t_near_matches_judgment_inputs() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	var data: Dictionary = cs.get_balance().get("data", {}) as Dictionary
	var bonds: Array = _bonds()
	for case_v: Variant in [["a", ["a", "b", "c", "d"]], ["a", ["b"]], ["c", ["a", "b", "d"]], ["a", []], ["d", ["a", "b", "c", "e"]]]:
		var case: Array = case_v
		var actor_id: String = str(case[0])
		var ids: Array = case[1]
		var living: Dictionary = {}
		for id_v: Variant in ids:
			living[str(id_v)] = true
		var inputs: Dictionary = MaturityExpressionService.build_ctx_inputs(
			{ "id": actor_id }, bonds, living, data, cfg["thresholds"], {}, 0.0)
		_eq(errs, "near for %s in %s" % [actor_id, str(ids)], BondService.near(bonds, cfg, actor_id, ids), inputs["bonds"])
	return _res(errs)


static func _t_entries_match_legacy_rows() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	var thr: Dictionary = cfg["thresholds"]
	var bonds: Array = _bonds()
	var roster: Array = [
		{ "id": "a", "name": "Ada" }, { "id": "b", "name": "  Bo " }, { "id": "c", "name": "Cy" },
		{ "id": "d", "name": "" },
	]
	var encounters: Array = [["a", "b"], ["a", "c"], ["a", "d"], ["a", "e"], ["b", "c"]]
	var met_bonds: Array = BondService.record_met(_bonds(), encounters, "party_toggle", 0)
	for actor_id: String in ["a", "b", "c", "d", "z", ""]:
		var partners: Array = _legacy_partners(encounters, actor_id)
		var want: Array = _legacy_entries(actor_id, roster, bonds, partners, thr)
		_eq(errs, "service rows for %s" % actor_id, BondService.entries_for(actor_id, partners, roster, bonds, cfg), want)
		_eq(errs, "service rows with thresholds-only cfg for %s" % actor_id,
			BondService.entries_for(actor_id, partners, roster, bonds, { "thresholds": thr }), want)
		_eq(errs, "met partners for %s" % actor_id, BondService.met_partners(met_bonds, actor_id), partners)
		_eq(errs, "caller path for %s" % actor_id, BondService.entries_for(actor_id, BondService.met_partners(met_bonds, actor_id),
			roster, met_bonds, { "thresholds": thr }), want)
	var rows: Array = BondService.entries_for("a", ["b", "c", "d", "e"], roster, bonds, cfg)
	_eq(errs, "rows sorted most negative first", rows.map(func(r: Dictionary) -> String: return r["echo_id"]), ["e", "c", "d", "b"])
	_eq(errs, "unknown name placeholder", rows[0]["name"], "Unknown Echo")
	return _res(errs)


## Frozen copy of the removed WeavingRiteService._count_rivals_in_party (literal -30).
static func _legacy_rite_rivals(echo_id: String, save_data: Dictionary) -> int:
	if echo_id.is_empty():
		return 0
	var sanctum: Dictionary = save_data.get("sanctum", {})
	var bonds: Array = sanctum.get("bonds", [])
	var party_ids: Array = sanctum.get("active_party_ids", [])
	var rivals := 0
	for pid_v in party_ids:
		var pid := str(pid_v)
		if pid == echo_id:
			continue
		var edge := BondService.get_edge(bonds, echo_id, pid)
		if not edge.is_empty() and int(edge.get("strength", 0)) <= -30:
			rivals += 1
	return rivals


static func _t_rival_count_matches_rite() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	var bonds: Array = _bonds()
	for ids_v: Variant in [["a", "b", "c", "d"], ["a", "c", "e"], ["c", "a", "d", "a"], [], ["b"]]:
		var ids: Array = ids_v
		for echo_id: String in ["a", "b", "c", "d", "e", "z", ""]:
			var save_data: Dictionary = { "sanctum": { "bonds": bonds, "active_party_ids": ids } }
			_eq(errs, "rivals of %s among %s" % [echo_id, str(ids)],
				BondService.rival_count(bonds, cfg, echo_id, ids), _legacy_rite_rivals(echo_id, save_data))
	return _res(errs)


static func _t_support_and_density_match_maturity() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	var scale: Dictionary = cs.get_balance()["data"]["maturity_expression"]["autonomy_outputs"]["bond_scale"]
	var many: Array = _bonds()
	for other: String in ["f", "g", "h"]:
		many = BondService.apply_pair_changes(many, [{ "a": "a", "b": other, "delta": 60 }], { "thresholds": cfg["thresholds"] }, null, 0)
	for case_v: Variant in [["a", ["a", "b", "c", "d"]], ["a", ["b", "c"]], ["a", ["b", "d"]], ["a", ["c"]], ["a", []], ["c", ["a", "b", "d"]],
			["a", ["b", "f", "g", "h", "d"]]]:
		var case: Array = case_v
		var actor_id: String = str(case[0])
		var ids: Array = case[1]
		var edges: Array = []
		for edge_v: Variant in BondService.get_bonds_for_actor(many, actor_id):
			var edge: Dictionary = edge_v
			var other: String = str(edge["actor_b"]) if str(edge["actor_a"]) == actor_id else str(edge["actor_a"])
			if other in ids:
				edges.append(edge)
		var want: Dictionary = MaturityExpressionService._bond_support_and_density(edges, cfg["thresholds"], scale)
		_eq(errs, "support and density for %s in %s" % [actor_id, str(ids)], BondService.support_and_density(many, cfg, actor_id, ids), want)
	var clamped: Dictionary = BondService.support_and_density(many, cfg, "a", ["b", "f", "g", "h", "d"])
	_eq(errs, "four friends fill the scale and clamp", [clamped["support"], clamped["density"]], [1.0, 1.0])
	return _res(errs)


static func _t_social_graph_forwards_to_service() -> Dictionary:
	var errs: Array = []
	var bonds: Array = _bonds()
	var thr: Dictionary = { "rival_max": -30, "friend_min": 30 }
	_eq(errs, "edge", BondService.get_edge(bonds, "c", "a"), BondService.get_edge(bonds, "a", "c"))
	var want_edges: Array = []
	for edge_v: Variant in bonds:
		var edge: Dictionary = edge_v
		if str(edge["actor_a"]) == "c" or str(edge["actor_b"]) == "c":
			want_edges.append(edge)
	_eq(errs, "bonds for actor", BondService.get_bonds_for_actor(bonds, "c"), want_edges)
	_eq(errs, "rival pairs", BondService.pairs_in_party(bonds, ["a", "b", "c", "d"], thr, "rival"),
		_legacy_pairs(bonds, ["a", "b", "c", "d"], thr, "rival"))
	_eq(errs, "friend pairs", BondService.pairs_in_party(bonds, ["a", "b", "c", "d"], thr, "friend"),
		_legacy_pairs(bonds, ["a", "b", "c", "d"], thr, "friend"))
	for s in range(-100, 101, 7):
		_eq(errs, "tier %d" % s, BondService.get_tier(s), _legacy_tier(s))
		_eq(errs, "type %d" % s, BondService.get_bond_type(s, thr), _legacy_type(s, thr))
	return _res(errs)


# ── A4: Resolve and Apply ───────────────────────────────────────────────────

const _OUTCOME_KEYS: Array = ["bark_requests", "emotion_deltas", "event_key", "health_delta", "incident_seeds",
	"info", "marks_add", "marks_remove", "pair_changes", "recovery_modifiers"]

const _CFG: Dictionary = { "thresholds": { "rival_max": -30, "friend_min": 30 } }


## Frozen copy of the deleted SocialGraphService.apply_score_delta.
static func _legacy_apply(bonds: Array, a: String, b: String, delta: int, thresholds: Dictionary, logger: StructuredLogger, t: int) -> Array:
	if delta == 0:
		return bonds
	var pair: Array = [a, b] if a < b else [b, a]
	var idx: int = -1
	for i in range(bonds.size()):
		var e: Dictionary = bonds[i]
		if str(e.get("actor_a", "")) == pair[0] and str(e.get("actor_b", "")) == pair[1]:
			idx = i
			break
	var before: int = int((bonds[idx] as Dictionary).get("strength", 0)) if idx >= 0 else 0
	var after: int = clampi(before + delta, -100, 100)
	if after == before:
		return bonds
	if idx >= 0:
		(bonds[idx] as Dictionary)["strength"] = after
	else:
		bonds.append({ "actor_a": pair[0], "actor_b": pair[1], "strength": after })
	if logger != null:
		logger.info(t, "sanctum.bond_updated", "Bond edge updated", {
			"actor_a": pair[0], "actor_b": pair[1], "delta": delta,
			"strength_before": before, "strength_after": after,
			"bond_type_before": _legacy_type(before, thresholds), "bond_type_after": _legacy_type(after, thresholds),
		})
	return bonds


static func _log_lines(lg: StructuredLogger) -> Array:
	var lines: Array = []
	for ev: Dictionary in lg.get_logs():
		if str(ev["type"]) == "sanctum.bond_updated":
			lines.append(JSON.stringify(ev["data"]))
	return lines


static func _t_outcome_shape_every_situation() -> Dictionary:
	var errs: Array = []
	var bonds: Array = _bonds()
	var inputs: Dictionary = {
		"contact_effects": { "effects": [{ "echo_id": "a", "morale_delta": 3, "bond_delta": 2, "bond_target_id": "b", "reason": "r" }] },
		"rite_non_chosen": { "consequences": [{ "echo_id": "b", "morale_delta": -8, "fear_delta": 5, "bond_delta": -8 }], "chosen_id": "a", "roster": [{ "id": "b" }] },
		"vow_break": { "bond_delta": -10, "vow_id": "v" },
		"companion_join": { "echo_id": "z", "existing_ids": ["a", "b"], "debuff": -30 },
		"party_met": { "echo_id": "a", "party_ids": ["b", "a"] },
		"no_such_situation": {},
	}
	for situation: String in inputs:
		var out: Dictionary = BondService.resolve(situation, inputs[situation], bonds, _CFG)
		var keys: Array = out.keys()
		keys.sort()
		_eq(errs, "%s keys" % situation, keys, _OUTCOME_KEYS)
		_eq(errs, "%s A4 slots empty" % situation, [out["recovery_modifiers"], out["marks_add"], out["marks_remove"], out["incident_seeds"], out["bark_requests"], out["health_delta"]], [[], [], [], [], [], 0])
		_eq(errs, "%s info is a Dictionary" % situation, out["info"] is Dictionary, true)
	_eq(errs, "unknown situation has no changes", [(BondService.resolve("no_such_situation", {}, bonds, _CFG)["pair_changes"] as Array).size()], [0])
	return _res(errs)


static func _t_apply_matches_legacy_score_delta() -> Dictionary:
	var errs: Array = []
	var thr: Dictionary = _CFG["thresholds"]
	# create, update, reverse argument order, clamp both ends, a clamp-absorbed change, zero delta, a type crossing
	var steps: Array = [["a", "b", 10], ["b", "a", 25], ["a", "b", 0], ["c", "a", -45], ["a", "c", -80], ["a", "c", -10],
		["b", "a", 100], ["b", "a", 5], ["d", "e", -29], ["e", "d", -2], ["e", "d", 62], ["x", "y", 30]]
	var old_bonds: Array = []
	var old_lg := StructuredLogger.new()
	old_lg.set_level("info")
	var new_bonds: Array = []
	var new_lg := StructuredLogger.new()
	new_lg.set_level("info")
	for i in range(steps.size()):
		var st: Array = steps[i]
		old_bonds = _legacy_apply(old_bonds, str(st[0]), str(st[1]), int(st[2]), thr, old_lg, i)
		new_bonds = BondService.apply_pair_changes(new_bonds, [{ "a": st[0], "b": st[1], "delta": st[2] }], _CFG, new_lg, i)
		_eq(errs, "bonds after step %d" % i, JSON.stringify(_strip_a5(new_bonds)), JSON.stringify(old_bonds))
	_eq(errs, "log lines match", _log_lines(new_lg), _log_lines(old_lg))
	_eq(errs, "log is not empty", _log_lines(new_lg).is_empty(), false)

	# One call with many changes equals the same changes one by one.
	var batch: Array = []
	for st_v: Variant in steps:
		var st: Array = st_v
		batch.append({ "a": st[0], "b": st[1], "delta": st[2], "reason": "x", "event_key": "y" })
	_eq(errs, "one batch call", JSON.stringify(_strip_a5(BondService.apply_pair_changes([], batch, _CFG))), JSON.stringify(old_bonds))

	# The writer clamps and canonicalises like the old writer did.
	var fwd: Array = BondService.apply_pair_changes([], [{ "a": "q", "b": "p", "delta": -150 }], { "thresholds": thr }, null, 0)
	_eq(errs, "writer clamps and canonicalises", JSON.stringify(_strip_a5(fwd)), JSON.stringify([{ "actor_a": "p", "actor_b": "q", "strength": -100 }]))
	return _res(errs)


static func _t_resolve_contact_effects_order() -> Dictionary:
	var errs: Array = []
	var effects: Array = [
		{ "echo_id": "a", "morale_delta": 8, "bond_delta": -2, "bond_target_id": "b", "reason": "ignored" },
		{ "echo_id": "b", "morale_delta": 0, "bond_delta": 2, "bond_target_id": "c", "reason": "agree" },
		{ "echo_id": "c", "morale_delta": -4, "bond_delta": 3, "bond_target_id": "", "reason": "no_target" },
		{ "echo_id": "d", "morale_delta": 0, "bond_delta": 0, "bond_target_id": "a", "reason": "nothing" },
	]
	var out: Dictionary = BondService.resolve("contact_effects", { "effects": effects }, [], _CFG)
	_eq(errs, "event key", out["event_key"], "contact.social")
	_eq(errs, "emotion rows", JSON.stringify(out["emotion_deltas"]), JSON.stringify([
		{ "echo_id": "a", "morale": 8, "fear": 0, "reason": "contact.social.ignored", "step": 0 },
		{ "echo_id": "c", "morale": -4, "fear": 0, "reason": "contact.social.no_target", "step": 2 },
	]))
	_eq(errs, "pair rows in effect order", JSON.stringify(out["pair_changes"]), JSON.stringify([
		{ "a": "a", "b": "b", "delta": -2, "reason": "ignored", "event_key": "contact.social", "step": 0 },
		{ "a": "b", "b": "c", "delta": 2, "reason": "agree", "event_key": "contact.social", "step": 1 },
	]))
	_eq(errs, "steps", out["info"]["steps"], 4)
	_eq(errs, "entries_at_step 2", (BondService.entries_at_step(out["emotion_deltas"], 2) as Array).size(), 1)
	_eq(errs, "entries_at_step 1 emotion", (BondService.entries_at_step(out["emotion_deltas"], 1) as Array).size(), 0)
	return _res(errs)


static func _t_resolve_rite_non_chosen_steps() -> Dictionary:
	var errs: Array = []
	var cons: Array = [
		{ "echo_id": "chosen", "morale_delta": -8, "fear_delta": 5, "bond_delta": -8 },
		{ "echo_id": "gone", "morale_delta": -8, "fear_delta": 5, "bond_delta": -8 },
		{ "echo_id": " b ", "morale_delta": -8, "fear_delta": 5, "bond_delta": -8 },
		{ "echo_id": "c", "morale_delta": 0, "fear_delta": 4, "bond_delta": 0 },
		{ "echo_id": "d", "morale_delta": 0, "fear_delta": 0, "bond_delta": -3 },
	]
	var roster: Array = [{ "id": "chosen" }, { "id": "b" }, { "id": "c" }, { "id": "d" }]
	var out: Dictionary = BondService.resolve("rite_non_chosen", { "consequences": cons, "chosen_id": "chosen", "roster": roster }, [], _CFG)
	_eq(errs, "event key", out["event_key"], "weave.non_chosen")
	_eq(errs, "applied counts roster Echoes other than the chosen one", out["info"]["applied"], 3)
	_eq(errs, "emotion rows", JSON.stringify(out["emotion_deltas"]), JSON.stringify([
		{ "echo_id": "b", "morale": -8, "fear": 5, "reason": "weave.non_chosen", "step": 0 },
		{ "echo_id": "c", "morale": 0, "fear": 4, "reason": "weave.non_chosen", "step": 1 },
	]))
	_eq(errs, "pair rows keep the flat delta", JSON.stringify(out["pair_changes"]), JSON.stringify([
		{ "a": "chosen", "b": "b", "delta": -8, "reason": "weave.non_chosen", "event_key": "weave.non_chosen", "step": 0 },
		{ "a": "chosen", "b": "d", "delta": -3, "reason": "weave.non_chosen", "event_key": "weave.non_chosen", "step": 2 },
	]))
	return _res(errs)


static func _t_resolve_vow_break_every_edge() -> Dictionary:
	var errs: Array = []
	var bonds: Array = _bonds()
	var out: Dictionary = BondService.resolve("vow_break", { "bond_delta": -10, "vow_id": "v" }, bonds, _CFG)
	var want_pairs: Array = []
	for e: Dictionary in bonds:
		want_pairs.append([e["actor_a"], e["actor_b"]])
	_eq(errs, "edges affected, bonds order, no party filter", out["info"]["edges_affected"], want_pairs)
	_eq(errs, "one change per edge", (out["pair_changes"] as Array).size(), bonds.size())
	_eq(errs, "resolve changed nothing", JSON.stringify(bonds), JSON.stringify(_bonds()))
	var applied: Array = BondService.apply_pair_changes(_bonds(), out["pair_changes"], _CFG)
	var strengths: Array = []
	for e: Dictionary in applied:
		strengths.append(e["strength"])
	_eq(errs, "strengths after", strengths, [70, -55, 2, 20, -40, -100])
	var none: Dictionary = BondService.resolve("vow_break", { "bond_delta": 0 }, bonds, _CFG)
	_eq(errs, "a zero delta lists no edge", [(none["pair_changes"] as Array).size(), (none["info"]["edges_affected"] as Array).size()], [0, 0])
	return _res(errs)


static func _t_resolve_companion_join_order() -> Dictionary:
	var errs: Array = []
	var out: Dictionary = BondService.resolve("companion_join", { "echo_id": "echo_0003", "existing_ids": ["echo_0002", "echo_0001"], "debuff": -30 }, [], _CFG)
	_eq(errs, "event key", out["event_key"], "recruit.companion_join")
	var pairs: Array = []
	for c: Dictionary in out["pair_changes"]:
		pairs.append([c["a"], c["b"], c["delta"]])
	_eq(errs, "one seed per roster Echo, roster order", pairs, [["echo_0003", "echo_0002", -30], ["echo_0003", "echo_0001", -30]])
	var bonds: Array = BondService.apply_pair_changes([], out["pair_changes"], _CFG)
	_eq(errs, "edges written in that order", JSON.stringify(_strip_a5(bonds)), JSON.stringify([
		{ "actor_a": "echo_0002", "actor_b": "echo_0003", "strength": -30 },
		{ "actor_a": "echo_0001", "actor_b": "echo_0003", "strength": -30 },
	]))
	return _res(errs)


static func _t_resolve_party_met_and_record() -> Dictionary:
	var errs: Array = []
	var out: Dictionary = BondService.resolve("party_met", { "echo_id": "m", "party_ids": ["b", "z", "m"] }, [], _CFG)
	_eq(errs, "pairs, canonical, in party order, self skipped", out["info"]["met_pairs"], [["b", "m"], ["m", "z"]])
	_eq(errs, "no bond change", (out["pair_changes"] as Array).size(), 0)
	var bonds: Array = BondService.record_met([], [["m", "b"]], "party_toggle", 3)
	bonds = BondService.apply_pair_changes(bonds, [{ "a": "b", "b": "m", "delta": 40 }], _CFG, null, 4)
	bonds = BondService.record_met(bonds, out["info"]["met_pairs"], "party_toggle", 5)
	var got: Array = []
	for e: Dictionary in bonds:
		got.append([e["actor_a"], e["actor_b"], e["strength"], e["met"]])
	_eq(errs, "a known pair keeps its first meeting and strength", JSON.stringify(got), JSON.stringify([
		["b", "m", 40, { "source": "party_toggle", "t": 3 }], ["m", "z", 0, { "source": "party_toggle", "t": 5 }]]))
	_eq(errs, "an existing edge gains met", BondService.record_met([{ "actor_a": "b", "actor_b": "m", "strength": -20 }], [["m", "b"]], "party_toggle", 6)[0]["met"],
		{ "source": "party_toggle", "t": 6 })
	return _res(errs)


## Port of the deleted SocialGraphService.get_encounters_for_actor (party_encounters reader).
static func _legacy_partners(encounters: Array, actor_id: String) -> Array:
	var result: Array = []
	for pair: Array in encounters:
		if str(pair[0]) == actor_id:
			result.append(pair[1])
		elif str(pair[1]) == actor_id:
			result.append(pair[0])
	return result


## The pre-A5 edge shape: the A5 fields removed, so legacy parity compares only what A5 left alone.
static func _strip_a5(bonds: Array) -> Array:
	var out: Array = []
	for e: Dictionary in bonds:
		out.append({ "actor_a": e["actor_a"], "actor_b": e["actor_b"], "strength": e["strength"] })
	return out


static func _t_apply_writes_events_and_last_changed() -> Dictionary:
	var errs: Array = []
	var bonds: Array = BondService.apply_pair_changes([], [
		{ "a": "b", "b": "a", "delta": 10, "reason": "r1", "event_key": "k1" },
		{ "a": "a", "b": "b", "delta": 0, "reason": "zero", "event_key": "k0" },
		{ "a": "a", "b": "b", "delta": 95, "reason": "r2", "event_key": "k2" },
		{ "a": "a", "b": "b", "delta": 5, "reason": "absorbed", "event_key": "k3" },
	], _CFG, null, 7)
	_eq(errs, "fresh record fields", JSON.stringify(bonds), JSON.stringify([{ "actor_a": "a", "actor_b": "b", "strength": 100,
		"events": [{ "t": 7, "delta": 10, "reason": "r1", "event_key": "k1" }, { "t": 7, "delta": 95, "reason": "r2", "event_key": "k2" }],
		"event_keys": [], "marks": [], "last_changed_t": 7, "met": {} }]))
	bonds = BondService.apply_pair_changes(bonds, [{ "a": "a", "b": "b", "delta": -1 }], _CFG, null, 9)
	_eq(errs, "last_changed_t follows t", bonds[0]["last_changed_t"], 9)
	_eq(errs, "newest event last", bonds[0]["events"][-1], { "t": 9, "delta": -1, "reason": "", "event_key": "" })
	var legacy: Array = [{ "actor_a": "a", "actor_b": "b", "strength": 3 }]
	legacy = BondService.apply_pair_changes(legacy, [{ "a": "a", "b": "b", "delta": 2 }], _CFG, null, 1)
	_eq(errs, "a record without ring fields gains them", [legacy[0]["strength"], (legacy[0]["events"] as Array).size(), legacy[0]["last_changed_t"]], [5, 1, 1])
	return _res(errs)


static func _t_apply_once_key_writes_once() -> Dictionary:
	var errs: Array = []
	var once: Dictionary = { "a": "a", "b": "b", "delta": 4, "reason": "r", "event_key": "rescue.1", "once": true }
	var bonds: Array = BondService.apply_pair_changes([], [once, once], _CFG, null, 1)
	bonds = BondService.apply_pair_changes(bonds, [once], _CFG, null, 2)
	_eq(errs, "a repeated once key writes once", [bonds[0]["strength"], (bonds[0]["events"] as Array).size(), bonds[0]["event_keys"]], [4, 1, ["rescue.1"]])
	bonds = BondService.apply_pair_changes(bonds, [{ "a": "a", "b": "c", "delta": 4, "event_key": "rescue.1", "once": true }], _CFG, null, 3)
	_eq(errs, "the key is per pair", BondService.view(bonds, _CFG, "a", "c")["strength"], 4)
	# Situation labels repeat on purpose: two contact turns on one pair both write.
	var label: Dictionary = { "a": "a", "b": "b", "delta": 2, "reason": "friend_pride", "event_key": "contact.social" }
	bonds = BondService.apply_pair_changes(bonds, [label], _CFG, null, 4)
	bonds = BondService.apply_pair_changes(bonds, [label], _CFG, null, 4)
	_eq(errs, "a label without once writes each time", [bonds[0]["strength"], bonds[0]["event_keys"]], [8, ["rescue.1"]])
	return _res(errs)


static func _t_ring_sizes_from_config() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	_eq(errs, "config ring sizes", [int(cfg["limits"]["events_ring_size"]), int(cfg["limits"]["event_keys_ring_size"])], [12, 12])
	var changes: Array = []
	for i in range(20):
		changes.append({ "a": "a", "b": "b", "delta": 1, "event_key": "e%d" % i, "once": true })
	var at_cfg: Dictionary = BondService.apply_pair_changes([], changes, cfg)[0]
	_eq(errs, "trimmed to 12, newest last", [(at_cfg["events"] as Array).size(), at_cfg["events"][-1]["event_key"], at_cfg["event_keys"][0], at_cfg["strength"]], [12, "e19", "e8", 20])
	var small: Dictionary = BondService.apply_pair_changes([], changes, { "limits": { "events_ring_size": 2, "event_keys_ring_size": 40 } })[0]
	_eq(errs, "floor 8 and cap 16", [(small["events"] as Array).size(), (small["event_keys"] as Array).size()], [8, 16])
	return _res(errs)


## A met-only record (strength 0, no change yet) reads exactly as a missing pair everywhere.
static func _t_met_only_record_is_neutral() -> Dictionary:
	var errs: Array = []
	var base: Array = _bonds()
	var met: Array = BondService.record_met(_bonds(), [["a", "z"], ["b", "z"], ["c", "d"]], "party_toggle", 0)
	var ids: Array = ["a", "b", "c", "d", "z"]
	_eq(errs, "view type", BondService.view(met, _CFG, "a", "z")["type"], BondService.view(base, _CFG, "a", "z")["type"])
	_eq(errs, "web", BondService.web(met, _CFG, ids), BondService.web(base, _CFG, ids))
	for id: String in ids:
		_eq(errs, "rival_count %s" % id, BondService.rival_count(met, _CFG, id, ids), BondService.rival_count(base, _CFG, id, ids))
		_eq(errs, "support %s" % id, BondService.support_and_density(met, _CFG, id, ids), BondService.support_and_density(base, _CFG, id, ids))
	for t: String in ["friend", "rival"]:
		_eq(errs, "pairs_in_party %s" % t, BondService.pairs_in_party(met, ids, _CFG["thresholds"], t), BondService.pairs_in_party(base, ids, _CFG["thresholds"], t))
	var vb_met: Dictionary = BondService.resolve("vow_break", { "bond_delta": -10 }, met, _CFG)
	var vb_base: Dictionary = BondService.resolve("vow_break", { "bond_delta": -10 }, base, _CFG)
	_eq(errs, "vow break skips met-only records", vb_met["info"]["edges_affected"], vb_base["info"]["edges_affected"])
	_eq(errs, "vow break strengths", _strip_a5(BondService.apply_pair_changes(met, vb_met["pair_changes"], _CFG)).filter(func(e: Dictionary) -> bool: return e["actor_b"] != "z"),
		_strip_a5(BondService.apply_pair_changes(base, vb_base["pair_changes"], _CFG)))
	var back: Array = BondService.apply_pair_changes([], [{ "a": "a", "b": "z", "delta": 5 }, { "a": "a", "b": "z", "delta": -5 }], _CFG)
	back = BondService.record_met(back, [["a", "z"]], "party_toggle", 0)
	_eq(errs, "a record back at 0 with history is hit", (BondService.resolve("vow_break", { "bond_delta": -10 }, back, _CFG)["pair_changes"] as Array).size(), 1)
	return _res(errs)


# ── A6: combat situations against frozen copies of the pre-A6 BondConsequenceService bodies ──

const _ARCHES: Array = [["loyal", "loyal", "loyal"], ["proud", "empathic", "loyal"], ["empathic", "loyal", "proud"]]
const _STARTS: Array = [null, -100, -40, -31, -30, -26, -16, 0, 25, 26, 29, 30, 31, 33, 100]
const _KO_SETS: Array = [[], ["c"], ["b"], ["b", "c"], ["a", "b", "c"]]
const _GUARDS: Array = [{}, { "a": 1 }, { "c": 2 }]


static func _real_cfg() -> Dictionary:
	return ConfigService.get_bond_cfg(_cs())


static func _limits_off(cfg: Dictionary) -> Dictionary:
	var off: Dictionary = cfg.duplicate(true)
	(off["limits"] as Dictionary).erase("automatic_floor")
	(off["limits"] as Dictionary).erase("per_dispatch_cap")
	return off


static func _grid_actors(arches: Array, kos: Array) -> Array:
	var actors: Array = []
	var ids: Array = ["a", "b", "c"]
	for k in range(3):
		actors.append({ "id": ids[k], "faction": "echo", "archetype_birth": arches[k], "is_dead": ids[k] in kos })
	actors.append({ "id": "z", "faction": "enemy", "archetype_birth": "proud", "is_dead": true })
	return actors


static func _grid_bonds(ab: Variant, ac: Variant) -> Array:
	var bonds: Array = []
	if ab != null:
		bonds.append({ "actor_a": "a", "actor_b": "b", "strength": int(ab) })
	if ac != null:
		bonds.append({ "actor_a": "a", "actor_b": "c", "strength": int(ac) })
	bonds.append({ "actor_a": "b", "actor_b": "c", "strength": 28 })
	return bonds


## Frozen copy of apply_combat_bond_triggers from before A6 (pair loop and friend detection only).
static func _legacy_triggers(actors: Array, logs: Dictionary, outcome: String, bonds: Array, cfg: Dictionary, lg: StructuredLogger) -> Dictionary:
	var bond_cfg: Dictionary = cfg["triggers"]
	var thresholds: Dictionary = cfg["thresholds"]
	var rival_pairs: Array = cfg["rival_archetypes"]
	var is_victory := outcome == "win"
	var echo_actors: Array = []
	var ko: Array = []
	for a_v in actors:
		var a: Dictionary = a_v
		if str(a.get("faction", "")) != "echo":
			continue
		echo_actors.append(a)
		if a.get("is_dead", false):
			ko.append(str(a.get("id", "")))
	var near_wipe := is_victory and not ko.is_empty()
	var pre: Dictionary = {}
	for i in range(echo_actors.size()):
		for j in range(i + 1, echo_actors.size()):
			var pa := str(echo_actors[i]["id"])
			var pb := str(echo_actors[j]["id"])
			var pe := BondService.get_edge(bonds, pa, pb)
			if not pe.is_empty() and _legacy_type(int(pe.get("strength", 0)), thresholds) == "friend":
				pre[pa + "|" + pb if pa < pb else pb + "|" + pa] = true
	for i in range(echo_actors.size()):
		for j in range(i + 1, echo_actors.size()):
			var a: Dictionary = echo_actors[i]
			var b: Dictionary = echo_actors[j]
			var a_id := str(a["id"])
			var b_id := str(b["id"])
			var inc := BondService.is_rival_archetype_pair(str(a["archetype_birth"]), str(b["archetype_birth"]), rival_pairs)
			bonds = _legacy_apply(bonds, a_id, b_id, int(bond_cfg.get("shared_combat_proximity", 1)), thresholds, lg, 5)
			if is_victory:
				bonds = _legacy_apply(bonds, a_id, b_id, int(bond_cfg.get("shared_stage_win", 3)), thresholds, lg, 5)
			else:
				bonds = _legacy_apply(bonds, a_id, b_id, int(bond_cfg.get("stage_defeat_shared", -3)), thresholds, lg, 5)
			if inc:
				bonds = _legacy_apply(bonds, a_id, b_id, int(bond_cfg.get("archetype_incompatible_shared_stage", -5)), thresholds, lg, 5)
			var a_ko := a_id in ko
			var b_ko := b_id in ko
			var ag := int(logs.get(a_id, {}).get("guard_count", 0))
			var bg := int(logs.get(b_id, {}).get("guard_count", 0))
			if inc and (a_ko or b_ko) and ag == 0 and bg == 0:
				bonds = _legacy_apply(bonds, a_id, b_id, int(bond_cfg.get("ko_incompatible_no_protect", -10)), thresholds, lg, 5)
			if _legacy_type(int(BondService.get_edge(bonds, a_id, b_id).get("strength", 0)), thresholds) == "friend" and (ag > 0 or bg > 0):
				bonds = _legacy_apply(bonds, a_id, b_id, int(bond_cfg.get("protect_action_for_ally", 8)), thresholds, lg, 5)
			if (a_ko or b_ko) and not (a_ko and b_ko):
				var es := BondService.get_edge(bonds, a_id, b_id)
				if not es.is_empty() and _legacy_type(int(es.get("strength", 0)), thresholds) != "neutral":
					bonds = _legacy_apply(bonds, a_id, b_id, int(bond_cfg.get("witnessed_ally_sacrifice", 12)), thresholds, lg, 5)
			if near_wipe and not a_ko and not b_ko:
				bonds = _legacy_apply(bonds, a_id, b_id, int(bond_cfg.get("near_wipe_survival_together", 10)), thresholds, lg, 5)
	var new_pairs: Array = []
	for i in range(echo_actors.size()):
		for j in range(i + 1, echo_actors.size()):
			var fa := str(echo_actors[i]["id"])
			var fb := str(echo_actors[j]["id"])
			var fe := BondService.get_edge(bonds, fa, fb)
			if fe.is_empty() or _legacy_type(int(fe.get("strength", 0)), thresholds) != "friend":
				continue
			if not pre.has(fa + "|" + fb if fa < fb else fb + "|" + fa):
				new_pairs.append([fa, fb])
	return { "bonds": bonds, "near_wipe": near_wipe, "ko_count": ko.size(), "echo_count": echo_actors.size(), "new_friend_pairs": new_pairs }


## B2: parity holds with the floor and cap off. With them on, only pairs at -100 move (240 cases).
static func _t_combat_triggers_match_legacy() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = _limits_off(_real_cfg())
	var limited_cfg: Dictionary = _real_cfg()
	var cases: int = 0
	var moved: int = 0
	var moved_starts: Dictionary = {}
	for arches: Array in _ARCHES:
		for ab: Variant in _STARTS:
			for ac: Variant in [null, -35, 27, 31]:
				for kos: Array in _KO_SETS:
					for guards: Dictionary in _GUARDS:
						for outcome: String in ["win", "loss"]:
							var logs: Dictionary = {}
							for g: String in guards:
								logs[g] = { "guard_count": guards[g] }
							var actors: Array = _grid_actors(arches, kos)
							var lg_old := StructuredLogger.new()
							var old: Dictionary = _legacy_triggers(actors, logs, outcome, _grid_bonds(ab, ac), cfg, lg_old)
							var lg_new := StructuredLogger.new()
							var bonds: Array = _grid_bonds(ab, ac)
							var res: Dictionary = BondService.resolve("combat_triggers", { "actors": actors, "outcome": outcome, "action_logs": logs }, bonds, cfg)
							bonds = BondService.apply_pair_changes(bonds, res["pair_changes"], cfg, lg_new, 5)
							var limited: Array = BondService.apply_pair_changes(_grid_bonds(ab, ac), BondService.resolve("combat_triggers",
								{ "actors": actors, "outcome": outcome, "action_logs": logs }, _grid_bonds(ab, ac), limited_cfg)["pair_changes"], limited_cfg)
							if JSON.stringify(_strip_a5(limited)) != JSON.stringify(_strip_a5(bonds)):
								moved += 1
								moved_starts[ab] = true
							var label := "%s %s %s %s %s %s" % [arches, ab, ac, kos, guards, outcome]
							var info: Dictionary = res["info"]
							if JSON.stringify(_strip_a5(bonds)) != JSON.stringify(old["bonds"]) \
									or JSON.stringify(_log_lines(lg_new)) != JSON.stringify(_log_lines(lg_old)) \
									or JSON.stringify([info["echo_count"], info["ko_count"], info["near_wipe"], info["new_friend_pairs"]]) \
										!= JSON.stringify([old["echo_count"], old["ko_count"], old["near_wipe"], old["new_friend_pairs"]]):
								errs.append(label)
							cases += 1
	_eq(errs, "case count", cases, 3 * 15 * 4 * 5 * 3 * 2)
	_eq(errs, "limits move only the -100 start", [moved, moved_starts.keys()], [240, [-100]])
	if errs.size() > 5:
		errs = errs.slice(0, 5) + ["... and more"]
	return _res(errs)


static func _t_combat_triggers_reasons_in_pass_order() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = _real_cfg()
	# 26 neutral: proximity and win cross the friend line, so protect and sacrifice follow (A0 KNOWN DEFECT).
	var actors: Array = [{ "id": "b", "faction": "echo", "archetype_birth": "loyal", "is_dead": true },
		{ "id": "a", "faction": "echo", "archetype_birth": "loyal", "is_dead": false }]
	var bonds: Array = [{ "actor_a": "a", "actor_b": "b", "strength": 26 }]
	var res: Dictionary = BondService.resolve("combat_triggers", { "actors": actors, "outcome": "win", "action_logs": { "a": { "guard_count": 1 } } }, bonds, cfg)
	var got: Array = []
	for c: Dictionary in res["pair_changes"]:
		got.append([c["a"], c["b"], c["delta"], c["reason"], c["event_key"]])
	_eq(errs, "order, actor order kept", JSON.stringify(got), JSON.stringify([
		["b", "a", 1, "shared_combat_proximity", "combat.triggers"], ["b", "a", 3, "shared_stage_win", "combat.triggers"],
		["b", "a", 8, "protect_action_for_ally", "combat.triggers"], ["b", "a", 12, "witnessed_ally_sacrifice", "combat.triggers"]]))
	_eq(errs, "resolve changes nothing", bonds[0]["strength"], 26)
	_eq(errs, "new friend pair in actor order", res["info"]["new_friend_pairs"], [["b", "a"]])
	return _res(errs)


## Frozen copy of apply_bond_aftermath_modifiers from before A6, writing into roster dicts.
static func _legacy_aftermath(actors: Array, roster: Array, bonds: Array, outcome: String, cfg: Dictionary) -> Dictionary:
	var thresholds: Dictionary = cfg["thresholds"]
	var rec: Dictionary = cfg["recovery"]
	var ko: Array = []
	var alive: Array = []
	for a: Dictionary in actors:
		if str(a.get("faction", "")) != "echo":
			continue
		if a.get("is_dead", false):
			ko.append(str(a["id"]))
		else:
			alive.append(str(a["id"]))
	var near_wipe := outcome == "win" and not ko.is_empty()
	var grief: Array = []
	var shared: Array = []
	for echo: Dictionary in roster:
		var eid := str(echo["id"])
		if not (eid in alive):
			continue
		var bonded_ko := false
		for k in ko:
			var e := BondService.get_edge(bonds, eid, k)
			if not e.is_empty() and _legacy_type(int(e.get("strength", 0)), thresholds) != "neutral":
				bonded_ko = true
				break
		if bonded_ko:
			EmotionRecoveryService.set_modifier(echo, float(rec["grief_morale_mul"]), float(rec["grief_fear_mul"]), int(rec["grief_ticks"]), StructuredLogger.new(), 0)
			grief.append(eid)
		elif near_wipe:
			for s in alive:
				if s == eid:
					continue
				var e2 := BondService.get_edge(bonds, eid, s)
				if not e2.is_empty() and _legacy_type(int(e2.get("strength", 0)), thresholds) == "friend":
					EmotionRecoveryService.set_modifier(echo, float(rec["shared_survival_morale_mul"]), float(rec["shared_survival_fear_mul"]), int(rec["shared_survival_ticks"]), StructuredLogger.new(), 0)
					shared.append(eid)
					break
	return { "grief_ids": grief, "shared_survival_ids": shared }


## D-68: the source key differs by design ("bond.grief" against the oracle's "legacy"), so the
## oracle compares the cached aggregate fields only.
static func _no_sources(roster: Array) -> Array:
	var out: Array = roster.duplicate(true)
	for e: Dictionary in out:
		if e.get("recovery_modifiers", null) is Dictionary:
			(e["recovery_modifiers"] as Dictionary).erase("sources")
	return out


static func _t_combat_aftermath_matches_legacy() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	for arches: Array in _ARCHES:
		for ab: Variant in _STARTS:
			for ac: Variant in [null, -35, 27, 31]:
				for kos: Array in _KO_SETS:
					for outcome: String in ["win", "loss"]:
						var actors: Array = _grid_actors(arches, kos)
						var bonds: Array = _grid_bonds(ab, ac)
						var old_roster: Array = [{ "id": "c" }, { "id": "a" }, { "id": "b" }, { "id": "x" }]
						var old: Dictionary = _legacy_aftermath(actors, old_roster, bonds, outcome, cfg)
						var fc := FlowContext.new()
						fc.save_data = { "sanctum": { "roster": [{ "id": "c" }, { "id": "a" }, { "id": "b" }, { "id": "x" }], "bonds": _grid_bonds(ab, ac) } }
						fc.encounter_ctx = EncounterContext.new()
						fc.encounter_ctx.actors = actors
						var got: Dictionary = BondConsequenceService.new(fc, cs, StructuredLogger.new()).apply_bond_aftermath_modifiers(0, outcome)
						var new_roster: Array = (fc.save_data["sanctum"] as Dictionary)["roster"]
						if JSON.stringify(got) != JSON.stringify(old) or JSON.stringify(_no_sources(new_roster)) != JSON.stringify(_no_sources(old_roster)):
							errs.append("%s %s %s %s %s" % [arches, ab, ac, kos, outcome])
	if errs.size() > 5:
		errs = errs.slice(0, 5) + ["... and more"]
	var empty_cfg: Dictionary = BondService.resolve("combat_aftermath", { "actors": [], "outcome": "win", "roster_ids": [] }, [], _CFG)
	_eq(errs, "no recovery cfg flags no_cfg", empty_cfg["info"].get("no_cfg", false), true)
	return _res(errs)


static func _t_rival_seeds_match_legacy() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = _real_cfg()
	var actors: Array = [{ "id": "d", "faction": "echo" }, { "id": "a", "faction": "echo" }, { "id": "c", "faction": "echo" },
		{ "id": "a", "faction": "echo" }, { "id": "z", "faction": "enemy" }, { "id": "b", "faction": "echo" }]
	var bonds: Array = [{ "actor_a": "a", "actor_b": "d", "strength": -30 }, { "actor_a": "a", "actor_b": "c", "strength": -29 },
		{ "actor_a": "c", "actor_b": "d", "strength": -90 }, { "actor_a": "a", "actor_b": "b", "strength": -50 }, { "actor_a": "a", "actor_b": "z", "strength": -90 }]
	var incidents: Array = [["c", "d"], "junk"]
	var res: Dictionary = BondService.resolve("rival_seeds", { "actors": actors, "incidents": incidents }, bonds, cfg)
	_eq(errs, "seeds: canonical, pair order, duplicate id seeded once, known skipped", JSON.stringify(res["incident_seeds"]),
		JSON.stringify([["a", "d"], ["a", "b"]]))
	_eq(errs, "resolve leaves incidents alone", incidents.size(), 2)
	return _res(errs)


# ── party rows read the tier cuts and thresholds from config ────────────────

static func _row_fixture(cs: ConfigService) -> FlowContext:
	var fc := FlowContext.new()
	fc.config_service = cs
	var roster: Array = []
	for i in range(3):
		roster.append({ "id": "echo_%04d" % (i + 1), "name": "Echo %d" % (i + 1), "rank": 1, "level": 1, "xp": 0, "emotion": {}, "stats": {} })
	var bonds: Array = []
	bonds = BondService.apply_pair_changes(bonds, [{ "a": "echo_0001", "b": "echo_0002", "delta": 40 }, { "a": "echo_0001", "b": "echo_0003", "delta": -50 }], ConfigService.get_bond_cfg(cs))
	bonds = BondService.record_met(bonds, [["echo_0001", "echo_0002"], ["echo_0001", "echo_0003"]], "party_toggle", 0)
	fc.save_data = { "economy": { "ase": 0 }, "sanctum": { "roster": roster, "active_party_ids": [], "bonds": bonds } }
	return fc


## "tier|type" per partner row of echo 1, from both production row builders.
static func _row_shapes(fc: FlowContext) -> Dictionary:
	var party: Array = (FlowEchoPartyState.build_snapshot(fc, 0)["data"] as Dictionary)["echoes"]
	var detail: Array = (SanctumSnapshotBuilder.build(fc, 0)["data"] as Dictionary)["echo_detail_roster"]
	var out: Dictionary = {}
	for pair: Array in [["party", party], ["sanctum", detail]]:
		var rows: Array = []
		for r_v: Variant in ((pair[1] as Array)[0] as Dictionary)["bond_entries"]:
			var r: Dictionary = r_v
			rows.append("%s|%d|%s" % [r["echo_id"], int(r["tier"]), r["bond_type"]])
		out[pair[0]] = rows
	return out


static func _t_party_rows_follow_tier_cuts() -> Dictionary:
	var errs: Array = []
	var cs := _cs()
	var base: Dictionary = _row_shapes(_row_fixture(cs))
	var want: Array = ["echo_0003|-3|rival", "echo_0002|2|friend"]
	_eq(errs, "default party rows", base["party"], want)
	_eq(errs, "default sanctum rows", base["sanctum"], want)

	var moved := _cs()
	var sanctum: Dictionary = (moved._balance["data"] as Dictionary)["sanctum"]
	_eq(errs, "default cuts present", sanctum.get("bond_tier_cuts", []).size(), 5)
	sanctum["bond_tier_cuts"] = [20, 45, 60, 80, 95]
	var shifted: Dictionary = _row_shapes(_row_fixture(moved))
	var want_moved: Array = ["echo_0003|-2|rival", "echo_0002|1|friend"]
	_eq(errs, "moved cuts, party rows", shifted["party"], want_moved)
	_eq(errs, "moved cuts, sanctum rows", shifted["sanctum"], want_moved)

	sanctum["bond_thresholds"] = { "rival_max": -60, "friend_min": 45 }
	var thr: Dictionary = _row_shapes(_row_fixture(moved))
	var want_thr: Array = ["echo_0003|-2|neutral", "echo_0002|1|neutral"]
	_eq(errs, "moved thresholds, party rows", thr["party"], want_thr)
	_eq(errs, "moved thresholds, sanctum rows", thr["sanctum"], want_thr)
	return _res(errs)


# ── met-only records leave a real combat unchanged ──────────────────────────

## One real combat to combat_over, the way CombatBaselineTests drives it. Returns everything a bond
## record could reach: the action log, final HP, emotion, the bond result and every pair strength.
static func _combat_run(with_met_records: bool) -> Dictionary:
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "bond_sys_met")
	if env.is_empty():
		return { "error": "setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var fc: FlowContext = env["flow_ctx"]
	var ectx: EncounterContext = env["ectx"]
	var ids: Array = env["party_ids"]
	var sanctum: Dictionary = fc.save_data["sanctum"]
	if with_met_records:
		var pairs: Array = []
		for i in range(ids.size()):
			for j in range(i + 1, ids.size()):
				pairs.append([ids[i], ids[j]])
		sanctum["bonds"] = BondService.record_met([], pairs, "party_toggle", 0)
	else:
		sanctum["bonds"] = []
	var action_log: Array = []
	runtime.dispatch({ "type": "combat.init" })
	for _r in range(CombatBaselineTests.MAX_ROUNDS):
		runtime.dispatch({ "type": "combat.confirm_round" })
		action_log.append(ectx.last_round_results.duplicate(true))
		var guard: int = 0
		while guard < 40 and not bool(ectx.combat_state.get("combat_over", false)) and str(ectx.combat_state.get("round_phase", "")) == "in_round":
			guard += 1
			runtime.dispatch({ "type": "combat.next_actor" })
			action_log.append(ectx.last_round_results.duplicate(true))
		if bool(ectx.combat_state.get("combat_over", false)):
			break
	var hp: Dictionary = {}
	for a_v: Variant in ectx.actors:
		hp[str((a_v as Dictionary).get("id", ""))] = int((a_v as Dictionary).get("current_hp", -1))
	var strengths: Dictionary = {}
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			strengths["%s|%s" % [ids[i], ids[j]]] = int(BondService.get_edge(sanctum["bonds"], ids[i], ids[j]).get("strength", 0))
	var roster_emotion: Array = []
	for e_v: Variant in sanctum["roster"]:
		roster_emotion.append(CombatBaselineTests._actor_emotion(e_v as Dictionary))
	return {
		"combat_over": bool(ectx.combat_state.get("combat_over", false)),
		"action_log": JSON.stringify(action_log, "", true).sha256_text(),
		"actions": action_log.size(),
		"hp": hp,
		"emotion": CombatBaselineTests._emotion_snapshot(ectx.actors),
		"roster_emotion": roster_emotion,
		"bond_outcome": JSON.stringify(fc.bond_outcome, "", true),
		"strengths": strengths,
	}


static func _t_met_records_do_not_change_real_combat() -> Dictionary:
	var errs: Array = []
	var without: Dictionary = _combat_run(false)
	var with_met: Dictionary = _combat_run(true)
	if without.has("error") or with_met.has("error"):
		return { "ok": false, "error": "fixture: %s" % str(without.get("error", with_met.get("error"))) }
	_eq(errs, "combat reached its end", [without["combat_over"], with_met["combat_over"]], [true, true])
	_eq(errs, "combat ran more than one action", int(without["actions"]) > 1, true)
	for key: String in ["action_log", "hp", "emotion", "roster_emotion", "bond_outcome", "strengths"]:
		_eq(errs, key, with_met[key], without[key])
	return _res(errs)


# TEMP V2-BOND-004 ledger, remove at story close
static func _t_ledger_dump_read_only() -> Dictionary:
	var errs: Array = []
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "bond_sys_ledger")
	if env.is_empty():
		return { "ok": false, "error": "fixture: setup failed" }
	var fc: FlowContext = env["flow_ctx"]
	var ids: Array = env["party_ids"]
	var sanctum: Dictionary = fc.save_data["sanctum"]
	var cfg: Dictionary = ConfigService.get_bond_cfg(fc.config_service)
	var bonds: Array = BondService.apply_pair_changes([], [{ "a": ids[0], "b": ids[1], "delta": 45 }, { "a": ids[0], "b": ids[2], "delta": -40 }], cfg)
	sanctum["bonds"] = BondService.record_met(bonds, [[ids[1], ids[2]]], "party_toggle", 0)
	var echo0: Dictionary = (sanctum["roster"] as Array)[0]
	echo0["emotion"] = { "morale_current": 62, "fear_current": 7, "faith": 50 }
	echo0["recovery_modifiers"] = { "morale_multiplier": 0.5, "ticks_remaining": 3 }
	var before: String = JSON.stringify(fc.save_data, "", true).sha256_text()
	var first: String = BondLedgerDump.render(fc.save_data, cfg["thresholds"], cfg["tier_cuts"])
	var mid: String = JSON.stringify(fc.save_data, "", true).sha256_text()
	var second: String = BondLedgerDump.render(fc.save_data, cfg["thresholds"], cfg["tier_cuts"])
	BondLedgerDump.dump(fc, "test")
	var after: String = JSON.stringify(fc.save_data, "", true).sha256_text()
	_eq(errs, "save hash after one dump", mid, before)
	_eq(errs, "save hash after dump and hook", after, before)
	_eq(errs, "two dumps give the same text", second, first)
	_eq(errs, "dump lists the pair with history", first.contains("strength=45"), true)
	_eq(errs, "dump shows emotion and recovery slots", first.contains("morale_current=62") and first.contains("morale_multiplier=0.5"), true)
	_eq(errs, "dump counts met-only", first.contains("met_only_records=1"), true)
	return _res(errs)


# ── B2: floor and per-dispatch cap for automatic deltas (D-25, D-44) ──────────

static func _lim_cfg() -> Dictionary:
	return _real_cfg()


static func _auto(a: String, b: String, delta: int, key: String = "combat.triggers") -> Dictionary:
	return { "a": a, "b": b, "delta": delta, "reason": "r", "event_key": key }


static func _seed(strength: int) -> Array:
	return BondService.apply_pair_changes([], [{ "a": "a", "b": "b", "delta": strength }], { "thresholds": _CFG["thresholds"] })


static func _t_limits_config_keys() -> Dictionary:
	var errs: Array = []
	var limits: Dictionary = _lim_cfg()["limits"]
	_eq(errs, "floor and cap", [int(limits["automatic_floor"]), int(limits["per_dispatch_cap"])], [-60, 25])
	_eq(errs, "exempt list", limits["exempt_events"], ["vow.break", "recruit.companion_join", "bond.rupture"])
	_eq(errs, "an unlabelled write is not limited", BondService.apply_pair_changes([], [{ "a": "a", "b": "b", "delta": 40 }], _lim_cfg())[0]["strength"], 40)
	_eq(errs, "a cfg without limits is not limited", BondService.apply_pair_changes([], [_auto("a", "b", 40)], _CFG)[0]["strength"], 40)
	return _res(errs)


static func _t_floor_stops_automatic_drop() -> Dictionary:
	var errs: Array = []
	var bonds: Array = BondService.apply_pair_changes(_seed(-55), [_auto("a", "b", -10)], _lim_cfg(), null, 3)
	_eq(errs, "stops at -60", bonds[0]["strength"], -60)
	_eq(errs, "event shows the clamp", bonds[0]["events"][-1],
		{ "t": 3, "delta": -5, "reason": "r", "event_key": "combat.triggers", "clamped": { "reason": "floor", "requested": -10, "applied": -5 } })
	bonds = BondService.apply_pair_changes(_seed(-40), [_auto("a", "b", -15, "contact.social")], _lim_cfg())
	_eq(errs, "a change above the floor is not clamped", [bonds[0]["strength"], bonds[0]["events"][-1].has("clamped")], [-55, false])
	return _res(errs)


static func _t_pair_below_floor_is_not_raised() -> Dictionary:
	var errs: Array = []
	var bonds: Array = BondService.apply_pair_changes(_seed(-75), [_auto("a", "b", -5, "weave.non_chosen")], _lim_cfg(), null, 4)
	_eq(errs, "-75 stays -75", bonds[0]["strength"], -75)
	_eq(errs, "the absorbed change is recorded", bonds[0]["events"][-1]["clamped"], { "reason": "floor", "requested": -5, "applied": 0 })
	_eq(errs, "last_changed_t only on a strength change", bonds[0]["last_changed_t"], 0)
	bonds = BondService.apply_pair_changes(bonds, [_auto("a", "b", 3)], _lim_cfg(), null, 5)
	_eq(errs, "a positive change still applies", bonds[0]["strength"], -72)
	return _res(errs)


static func _t_cap_limits_combat_triggers_in_one_dispatch() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = _lim_cfg()
	(cfg["limits"] as Dictionary)["per_dispatch_cap"] = 10
	var actors: Array = [{ "id": "a", "faction": "echo", "archetype_birth": "loyal", "is_dead": false },
		{ "id": "b", "faction": "echo", "archetype_birth": "loyal", "is_dead": false }]
	var bonds: Array = _seed(40)
	var res: Dictionary = BondService.resolve("combat_triggers", { "actors": actors, "outcome": "win", "action_logs": { "a": { "guard_count": 1 } } }, bonds, cfg)
	var requested: Array = []
	for c: Dictionary in res["pair_changes"]:
		requested.append(c["delta"])
	_eq(errs, "three triggers requested", requested, [1, 3, 8])
	bonds = BondService.apply_pair_changes(bonds, res["pair_changes"], cfg)
	_eq(errs, "sum capped at 10", bonds[0]["strength"], 50)
	_eq(errs, "third trigger clamped", bonds[0]["events"][-1]["clamped"], { "reason": "cap", "requested": 8, "applied": 6 })
	var real: Dictionary = BondService.resolve("combat_triggers", { "actors": actors, "outcome": "win", "action_logs": { "a": { "guard_count": 1 } } }, _seed(40), _lim_cfg())
	_eq(errs, "the real cap 25 does not bind on 12", BondService.apply_pair_changes(_seed(40), real["pair_changes"], _lim_cfg())[0]["strength"], 52)
	return _res(errs)


static func _t_positive_cap_and_shared_budget() -> Dictionary:
	var errs: Array = []
	var three: Array = [_auto("a", "b", 10, "contact.social"), _auto("b", "a", 10, "contact.social"), _auto("a", "b", 10, "contact.social")]
	var bonds: Array = BondService.apply_pair_changes([], three, _lim_cfg())
	_eq(errs, "+30 capped at +25", bonds[0]["strength"], 25)
	_eq(errs, "event deltas", [bonds[0]["events"][0]["delta"], bonds[0]["events"][1]["delta"], bonds[0]["events"][2]["delta"]], [10, 10, 5])
	var budget: Dictionary = {}
	var stepped: Array = []
	for c: Dictionary in three:
		stepped = BondService.apply_pair_changes(stepped, [c], _lim_cfg(), null, 0, budget)
	_eq(errs, "one budget across calls", stepped[0]["strength"], 25)
	var fresh: Array = []
	for c: Dictionary in three:
		fresh = BondService.apply_pair_changes(fresh, [c], _lim_cfg())
	_eq(errs, "no budget: each call is its own dispatch", fresh[0]["strength"], 30)
	return _res(errs)


static func _t_named_events_are_exempt() -> Dictionary:
	var errs: Array = []
	var vow: Dictionary = BondService.resolve("vow_break", { "bond_delta": -50, "vow_id": "v" }, _seed(-55), _lim_cfg())
	var bonds: Array = BondService.apply_pair_changes(_seed(-55), vow["pair_changes"], _lim_cfg())
	_eq(errs, "vow break goes below -60", [bonds[0]["strength"], bonds[0]["events"][-1].has("clamped")], [-100, false])
	var join: Dictionary = BondService.resolve("companion_join", { "echo_id": "z", "existing_ids": ["a"], "debuff": -30 }, [], _lim_cfg())
	_eq(errs, "join seed -30 is not capped", BondService.apply_pair_changes([], join["pair_changes"], _lim_cfg())[0]["strength"], -30)
	var rupture: Array = BondService.apply_pair_changes(_seed(-55), [_auto("a", "b", -40, "bond.rupture")], _lim_cfg())
	_eq(errs, "rupture key is exempt", rupture[0]["strength"], -95)
	return _res(errs)


## The applied net is the requested net clamped to the cap, in either order.
static func _t_cap_uses_net_with_mixed_signs() -> Dictionary:
	var errs: Array = []
	var fwd: Array = BondService.apply_pair_changes([], [_auto("a", "b", 30), _auto("a", "b", -10)], _lim_cfg())
	_eq(errs, "+30 then -10", [fwd[0]["strength"], fwd[0]["events"][0]["delta"], fwd[0]["events"][1]["delta"]], [20, 25, -5])
	_eq(errs, "the -10 is clamped too", fwd[0]["events"][1]["clamped"], { "reason": "cap", "requested": -10, "applied": -5 })
	var rev: Array = BondService.apply_pair_changes([], [_auto("a", "b", -10), _auto("a", "b", 30)], _lim_cfg())
	_eq(errs, "-10 then +30", [rev[0]["strength"], rev[0]["events"][0].has("clamped"), rev[0]["events"][1].has("clamped")], [20, false, false])
	var neg: Array = BondService.apply_pair_changes(_seed(0), [_auto("a", "b", -20), _auto("a", "b", -20), _auto("a", "b", 10)], _lim_cfg())
	_eq(errs, "-20, -20, +10: requested net -30 applies -25", [neg[0]["strength"], neg[0]["events"][-1]["clamped"]],
		[-25, { "reason": "cap", "requested": 10, "applied": 0 }])
	return _res(errs)


static func _t_clamp_reason_and_log() -> Dictionary:
	var errs: Array = []
	var lg := StructuredLogger.new()
	lg.set_level("info")
	BondService.apply_pair_changes(_seed(-58), [_auto("a", "b", -4)], _lim_cfg(), lg, 6)
	var limited: Array = lg.get_logs().filter(func(e: Dictionary) -> bool: return str(e["type"]) == "sanctum.bond_limited")
	_eq(errs, "one limited line", limited.size(), 1)
	_eq(errs, "line data", limited[0]["data"], { "actor_a": "a", "actor_b": "b", "event_key": "combat.triggers", "reason": "floor",
		"requested": -4, "applied": -2, "strength_before": -58 })
	var updated: Array = lg.get_logs().filter(func(e: Dictionary) -> bool: return str(e["type"]) == "sanctum.bond_updated")
	_eq(errs, "update line shows the applied delta", [updated.size(), updated[0]["data"]["delta"], updated[0]["data"]["strength_after"]], [1, -2, -60])
	var lg2 := StructuredLogger.new()
	lg2.set_level("info")
	BondService.apply_pair_changes(_seed(-75), [_auto("a", "b", -4)], _lim_cfg(), lg2, 6)
	_eq(errs, "absorbed change: limited line only", lg2.get_logs().map(func(e: Dictionary) -> String: return str(e["type"])).filter(func(k: String) -> bool: return k.begins_with("sanctum.bond")), ["sanctum.bond_limited"])
	return _res(errs)


static func _t_limits_deterministic() -> Dictionary:
	var errs: Array = []
	var changes: Array = [_auto("a", "b", 30), _auto("c", "a", -8, "weave.non_chosen"), _auto("a", "b", -10), _auto("a", "c", -70),
		_auto("b", "a", 9, "contact.social"), _auto("a", "c", -5, "vow.break")]
	var runs: Array = []
	for i in range(2):
		var lg := StructuredLogger.new()
		lg.set_level("info")
		var bonds: Array = BondService.apply_pair_changes(_seed(-50), changes, _lim_cfg(), lg, 2)
		runs.append(JSON.stringify(bonds) + JSON.stringify(lg.get_logs()))
	_eq(errs, "two runs equal", runs[0], runs[1])
	var last: Array = BondService.apply_pair_changes(_seed(-50), changes, _lim_cfg())
	_eq(errs, "strengths", [BondService.view(last, _CFG, "a", "b")["strength"], BondService.view(last, _CFG, "a", "c")["strength"]], [-25, -30])
	return _res(errs)


# ── B3: met = deployed together (D-32, D-33, D-22) ──────────────────────────

static func _deploy_svc(party: Array, bonds: Array) -> BondConsequenceService:
	var fc := FlowContext.new()
	fc.save_data = { "sanctum": { "roster": [], "active_party_ids": party, "bonds": bonds } }
	var lg := StructuredLogger.new()
	lg.set_level("off")
	return BondConsequenceService.new(fc, _cs(), lg)


static func _deploy_bonds(svc: BondConsequenceService) -> Array:
	return (svc.flow_ctx.save_data["sanctum"] as Dictionary)["bonds"]


## The real dispatch path: toggles in the Sanctum write nothing; Begin (go_state to stage_explore) writes
## a "deployed" meeting for every pair of the saved party, at the dispatch tick.
static func _t_deploy_records_met_not_toggle() -> Dictionary:
	var errs: Array = []
	var env: Dictionary = FlowSnapshotFingerprintTests._setup_sanctum_env("bond_sys_deploy")
	if not bool(env.get("ok", false)):
		return { "ok": false, "error": "fixture: %s" % str(env.get("error", "")) }
	var runtime: FlowRuntime = env["runtime"]
	var fc: FlowContext = runtime.flow_ctx
	var sanctum: Dictionary = fc.save_data["sanctum"]
	var data: Dictionary = fc.config_service.get_balance()["data"]
	var lg := StructuredLogger.new()
	lg.set_level("off")
	for i in range(2):
		var e: Dictionary = EchoFactory.generate("bond_sys_deploy", "echo.%d" % i, i, "summon",
			data["summoning"] as Dictionary, data["maturity_expression"] as Dictionary)
		e["id"] = "echo_90%02d" % (i + 1)
		e["name"] = "Deploy %d" % (i + 1)
		EmotionService.init_echo(e, lg, 0)
		VectorService.init_vectors(e, data["vectors"] as Dictionary, lg, 0)
		(sanctum["roster"] as Array).append(e)
	sanctum["active_party_ids"] = []
	sanctum["bonds"] = []
	var ids: Array = []
	for e_v: Variant in sanctum["roster"]:
		ids.append(str((e_v as Dictionary)["id"]))
		runtime.dispatch({ "type": "sanctum.party.toggle", "payload": { "echo_id": ids[-1] } })
	_eq(errs, "three Echoes in the party", (fc.save_data["sanctum"] as Dictionary)["active_party_ids"], ids)
	_eq(errs, "toggles write no pair record", ((fc.save_data["sanctum"] as Dictionary)["bonds"] as Array).size(), 0)
	runtime.dispatch({ "type": "flow.select_realm", "realm_id": "realm.01" })
	runtime.dispatch({ "type": "flow.select_stage", "stage_id": "stage.0" })
	var out: Dictionary = runtime.dispatch({ "type": "flow.go_state", "to": FlowStateIds.STAGE_EXPLORE })
	_eq(errs, "reached stage_explore", str(out.get("type", "")), FlowStateIds.STAGE_EXPLORE)
	var bonds: Array = (fc.save_data["sanctum"] as Dictionary)["bonds"]
	var got: Array = []
	var ticks: Dictionary = {}
	for e: Dictionary in bonds:
		got.append([e["actor_a"], e["actor_b"], e["strength"], BondService.met_source(e)])
		ticks[int((e["met"] as Dictionary)["t"])] = true
	var want: Array = []
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var pair: Array = BondService.canonical_pair(ids[i], ids[j])
			want.append([pair[0], pair[1], 0, "deployed"])
	_eq(errs, "one deployed meeting per pair", got, want)
	_eq(errs, "one tick for all pairs", ticks.size(), 1)
	return _res(errs)


static func _t_double_deploy_keeps_first_meeting() -> Dictionary:
	var errs: Array = []
	var runs: Array = []
	for _i in range(2):
		var svc := _deploy_svc(["a", "b", "c"], BondService.record_met([], [["b", "a"]], "party_toggle", 1))
		var first: int = svc.record_deployed_party(5)
		var again: int = svc.record_deployed_party(6)
		(svc.flow_ctx.save_data["sanctum"] as Dictionary)["active_party_ids"] = ["c", "d", "a", "b"]
		var grown: int = svc.record_deployed_party(9)
		_eq(errs, "new meetings per call", [first, again, grown], [2, 0, 3])
		var mets: Array = []
		for e: Dictionary in _deploy_bonds(svc):
			mets.append([e["actor_a"], e["actor_b"], e["met"]])
		_eq(errs, "first source and t stay", mets, [
			["a", "b", { "source": "party_toggle", "t": 1 }], ["a", "c", { "source": "deployed", "t": 5 }],
			["b", "c", { "source": "deployed", "t": 5 }], ["c", "d", { "source": "deployed", "t": 9 }],
			["a", "d", { "source": "deployed", "t": 9 }], ["b", "d", { "source": "deployed", "t": 9 }]])
		runs.append(JSON.stringify(_deploy_bonds(svc)))
	_eq(errs, "deterministic", runs[0], runs[1])
	_eq(errs, "an empty or single party writes nothing", [_deploy_svc([], []).record_deployed_party(1), _deploy_svc(["a"], []).record_deployed_party(1)], [0, 0])
	return _res(errs)


## Rows from both production builders for echo_0001, as "partner|strength".
static func _shown_rows(bonds: Array) -> Dictionary:
	var fc := _row_fixture(_cs())
	(fc.save_data["sanctum"] as Dictionary)["bonds"] = bonds
	var out: Dictionary = {}
	var party: Array = (FlowEchoPartyState.build_snapshot(fc, 0)["data"] as Dictionary)["echoes"]
	var detail: Array = (SanctumSnapshotBuilder.build(fc, 0)["data"] as Dictionary)["echo_detail_roster"]
	for pair: Array in [["party", party], ["sanctum", detail]]:
		var rows: Array = []
		for r_v: Variant in ((pair[1] as Array)[0] as Dictionary)["bond_entries"]:
			rows.append("%s|%d" % [(r_v as Dictionary)["echo_id"], int((r_v as Dictionary)["strength"])])
		out[pair[0]] = rows
	return out


static func _t_visible_event_pair_shows_without_met() -> Dictionary:
	var errs: Array = []
	_eq(errs, "visible keys", BondService.VISIBLE_EVENT_KEYS, ["weave.non_chosen", "bond.rescue", "bond.rescue_forced", "bond.abandon", "bond.override"])
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	var bonds: Array = BondService.apply_pair_changes([], [
		{ "a": "echo_0002", "b": "echo_0001", "delta": -8, "reason": "weave.non_chosen", "event_key": "weave.non_chosen" },
		{ "a": "echo_0001", "b": "echo_0003", "delta": 6, "reason": "contact", "event_key": "contact.social" }], cfg)
	_eq(errs, "no meeting", BondService.met_partners(bonds, "echo_0001"), [])
	_eq(errs, "rite pair shown, other event hidden", BondService.shown_partners(bonds, "echo_0001"), ["echo_0002"])
	_eq(errs, "builders show the rite pair", _shown_rows(bonds), { "party": ["echo_0002|-8"], "sanctum": ["echo_0002|-8"] })
	return _res(errs)


## D-22: the -30 join seed (and a vow break on it) stays hidden until the pair is deployed together.
static func _t_join_seed_hidden_until_deployed() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	var join: Dictionary = BondService.resolve("companion_join", { "echo_id": "echo_0003", "existing_ids": ["echo_0001"], "debuff": -30 }, [], cfg)
	var bonds: Array = BondService.apply_pair_changes([], join["pair_changes"], cfg)
	bonds = BondService.apply_pair_changes(bonds, BondService.resolve("vow_break", { "bond_delta": -5 }, bonds, cfg)["pair_changes"], cfg)
	_eq(errs, "seed hidden", _shown_rows(bonds), { "party": [], "sanctum": [] })
	var svc := _deploy_svc(["echo_0001", "echo_0003"], bonds)
	svc.record_deployed_party(4)
	_eq(errs, "shown after deploy", _shown_rows(_deploy_bonds(svc)), { "party": ["echo_0003|-35"], "sanctum": ["echo_0003|-35"] })
	return _res(errs)


## D-33: a meeting needs no party. Any caller can record one for any two Echo ids.
static func _t_met_partners_without_a_party() -> Dictionary:
	var errs: Array = []
	var bonds: Array = BondService.record_met([], [["y", "x"]], "event", 2)
	_eq(errs, "partners", [BondService.met_partners(bonds, "x"), BondService.met_partners(bonds, "y")], [["y"], ["x"]])
	_eq(errs, "source", BondService.met_source(bonds[0]), "event")
	_eq(errs, "shown too", BondService.shown_partners(bonds, "x"), ["y"])
	return _res(errs)


static func _t_legacy_met_reads_legacy() -> Dictionary:
	var errs: Array = []
	var legacy: Dictionary = { "actor_a": "a", "actor_b": "b", "strength": 12, "met": { "t": 4 } }
	var bonds: Array = [legacy, { "actor_a": "a", "actor_b": "c", "strength": 5, "met": {} }, { "actor_a": "a", "actor_b": "d", "strength": 0, "met": true }]
	_eq(errs, "sources", [BondService.met_source(bonds[0]), BondService.met_source(bonds[1]), BondService.met_source(bonds[2]), BondService.met_source({})],
		["legacy", "", "legacy", ""])
	_eq(errs, "partners", BondService.met_partners(bonds, "a"), ["b", "d"])
	var before: String = JSON.stringify(bonds)
	BondService.record_met(bonds, [["a", "b"], ["a", "d"]], "deployed", 9)
	_eq(errs, "a legacy meeting is not rewritten", JSON.stringify(bonds), before)
	return _res(errs)


# ── left behind (V2-BOND-004 D3c-1) ─────────────────────────────────────────

static func _mark(bonds: Array, stayer: String, abandoned: String) -> Array:
	return BondService.apply_marks(bonds, [{ "a": stayer, "b": abandoned, "mark": BondService.left_behind_mark(abandoned) }])


static func _lines_text(bonds: Array, id: String, roster: Array) -> Array:
	return BondService.left_behind_lines(bonds, id, roster).map(func(l: Dictionary) -> String: return str(l["dir"]) + "|" + str(l["text"]))


## Expected `dir|text` rows, built from the service words.
static func _left(names: String) -> String:
	return "left|" + str(BondService.left_behind_words()["left"]) % names


static func _was(them: String = "her") -> String:
	return "was|" + str(BondService.left_behind_words()["was"]).replace("{them}", them)


## The roster x1..x7 plus the stayer `s`; every x is abandoned by `s` in order.
static func _many(count: int) -> Array:
	var bonds: Array = []
	for k in range(count):
		_mark(bonds, "s", "x%d" % (k + 1))
	return bonds


static func _many_roster() -> Array:
	var roster: Array = [{ "id": "s", "name": "Sade" }]
	for k in range(1, 8):
		roster.append({ "id": "x%d" % k, "name": "N%d" % k })
	return roster


static func _t_left_behind_mark_is_directed() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	var out: Dictionary = BondService.resolve("distress_abandon", {
		"record": { "echo_id": "z", "candidates": [{ "echo_id": "a" }, { "echo_id": "b" }] },
		"party": [{ "id": "a" }, { "id": "b" }, { "id": "z" }],
	}, [], cfg)
	var marks: Array = out["marks_add"]
	_eq(errs, "one mark per stayer", marks.size(), 2)
	for m_v in marks:
		var m: Dictionary = m_v
		_eq(errs, "mark names the abandoned Echo", m["mark"], "left_behind:z")
		_eq(errs, "b is the abandoned Echo", m["b"], "z")
	_eq(errs, "mark text", BondService.left_behind_mark("q"), BondService.MARK_LEFT_BEHIND_PREFIX + "q")
	return _res(errs)


static func _t_unmet_pair_shows_after_abandon() -> Dictionary:
	var errs: Array = []
	# friend, rival and neutral pairs of `a`, positive and negative strengths; none of them has met.
	var bonds: Array = []
	for row_v: Variant in [["a", "f", 80], ["a", "r", -80], ["a", "n", 5], ["a", "m", -5]]:
		var row: Array = row_v
		bonds = BondService.apply_pair_changes(bonds, [{ "a": str(row[0]), "b": str(row[1]), "delta": int(row[2]) }], { "thresholds": { "rival_max": -30, "friend_min": 30 } }, null, 0)
	_eq(errs, "hidden before", BondService.shown_partners(bonds, "a"), [])
	_mark(bonds, "a", "f")
	_mark(bonds, "r", "a")
	_mark(bonds, "a", "n")
	_eq(errs, "shown after (either direction), bonds order", BondService.shown_partners(bonds, "a"), ["f", "r", "n"])
	_eq(errs, "m stays hidden", "m" in BondService.shown_partners(bonds, "a"), false)
	_eq(errs, "met partners unchanged", BondService.met_partners(bonds, "a"), [])
	_eq(errs, "the abandoned Echo sees the pair too", BondService.shown_partners(bonds, "f"), ["a"])
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	var rows: Array = BondService.entries_for("a", BondService.shown_partners(bonds, "a"), [], bonds, cfg)
	_eq(errs, "side counts include the pairs", BondService.side_counts(rows), { "friend": 1, "rival": 1 })
	# A never-met pair with no record yet gets one from the mark.
	var fresh: Array = _mark([], "a", "q")
	_eq(errs, "no record before: shown", BondService.shown_partners(fresh, "a"), ["q"])
	return _res(errs)


static func _t_mark_stamp_orders_names_most_recent_first() -> Dictionary:
	var errs: Array = []
	var roster: Array = _many_roster()
	var bonds: Array = []
	_mark(bonds, "s", "x1")
	_mark(bonds, "s", "x2")
	_eq(errs, "stamp stored", BondService.get_edge(bonds, "s", "x2")["mark_seq"], { "left_behind:x2": 2 })
	_eq(errs, "later abandon first", _lines_text(bonds, "s", roster), [_left("N2 and N1")])
	# Marks of one call share a number: the order of the bonds array.
	var tie: Array = BondService.apply_marks([], ["x3", "x1", "x2"].map(func(x: String) -> Dictionary: return { "a": "s", "b": x, "mark": BondService.left_behind_mark(x) }))
	_eq(errs, "tie keeps array order", _lines_text(tie, "s", roster), [_left("N3, N1 and N2")])
	# A second write of the same mark does not move the stamp.
	_mark(bonds, "s", "x1")
	_eq(errs, "stamp not moved", _lines_text(bonds, "s", roster), [_left("N2 and N1")])
	# After a save and a restart the numbers are floats and the sim tick is 0 again: a new mark still comes first.
	var reloaded: Array = JSON.parse_string(JSON.stringify(bonds))
	_mark(reloaded, "s", "x3")
	_eq(errs, "newest first after a restart", _lines_text(reloaded, "s", roster), [_left("N3, N2 and N1")])
	return _res(errs)


static func _t_lines_for_stayer_for_abandoned_and_for_both() -> Dictionary:
	var errs: Array = []
	var roster: Array = [{ "id": "a", "name": "Ada" }, { "id": "b", "name": "Bo" }, { "id": "c", "name": "" }, { "id": "d", "name": "Di" }]
	var bonds: Array = []
	_mark(bonds, "a", "b")  # a stays, b is left behind
	_mark(bonds, "b", "c")  # b stays, c is left behind
	_eq(errs, "stayer", _lines_text(bonds, "a", roster), [_left("Bo")])
	_eq(errs, "abandoned: one line, no names", _lines_text(bonds, "c", roster), [_was()])
	_eq(errs, "both: left first, was second", _lines_text(bonds, "b", roster), [_left("Unknown Echo"), _was()])
	_eq(errs, "no mark, no lines", BondService.left_behind_lines(bonds, "d", roster), [])
	_eq(errs, "no bonds, no lines", BondService.left_behind_lines([], "a", roster), [])
	# A lone abandoned Echo in two pairs still gets ONE line.
	_mark(bonds, "d", "c")
	_eq(errs, "abandoned twice, one line", _lines_text(bonds, "c", roster), [_was()])
	return _res(errs)


static func _t_lines_name_four_then_and_n_more() -> Dictionary:
	var errs: Array = []
	var roster: Array = _many_roster()
	_eq(errs, "four names", _lines_text(_many(4), "s", roster), [_left("N4, N3, N2 and N1")])
	_eq(errs, "five: four and 1 more", _lines_text(_many(5), "s", roster), [_left("N5, N4, N3, N2 and 1 more")])
	_eq(errs, "six: four and 2 more", _lines_text(_many(6), "s", roster), [_left("N6, N5, N4, N3 and 2 more")])
	_eq(errs, "one name", _lines_text(_many(1), "s", roster), [_left("N1")])
	return _res(errs)


static func _t_rows_carry_word_only_when_marked() -> Dictionary:
	var errs: Array = []
	var cfg: Dictionary = ConfigService.get_bond_cfg(_cs())
	var bonds: Array = _bonds()
	var plain: Array = BondService.entries_for("a", ["b", "c", "d", "e"], [], bonds, cfg)
	for r_v in plain:
		_eq(errs, "no key on unmarked row", [(r_v as Dictionary).has("left_behind"), (r_v as Dictionary).has("left_behind_word")], [false, false])
	_mark(bonds, "a", "c")
	for pair: Array in [["a", "c"], ["c", "a"]]:
		var rows: Array = BondService.entries_for(pair[0], BondService.shown_partners(bonds, pair[0]), [], bonds, cfg)
		for r_v in rows:
			var r: Dictionary = r_v
			if r["echo_id"] == pair[1]:
				_eq(errs, "%s row marked, word from the service" % pair[0], [r.get("left_behind"), r.get("left_behind_word")], [true, BondService.left_behind_words()["chip"]])
			else:
				_eq(errs, "%s other rows unmarked" % pair[0], r.has("left_behind") or r.has("left_behind_word"), false)
	return _res(errs)


# ── D-143: the one pair that changed most ────────────────────────────────────

static func _pairs(rows: Array) -> Array:
	var out: Array = []
	for row: Array in rows:
		var edge: Dictionary = BondService.new_pair_record(str(row[0]), str(row[1]))
		edge["strength"] = int(row[2])
		out.append(edge)
	return out


const _NAMED: Array = [{ "id": "a", "name": "Ama" }, { "id": "b", "name": "Baako" }, { "id": "c", "name": "Cudjoe" },
	{ "id": "d", "name": "Dede" }, { "id": "s", "name": "" }]


static func _biggest(before: Array, after: Array) -> Dictionary:
	return BondCardChanges.biggest_change(_pairs(before), _pairs(after), _NAMED, ConfigService.get_bond_cfg(_cs()))


static func _t_biggest_change_directions_by_pair_type() -> Dictionary:
	var errs: Array = []
	for start: int in [50, 0, -50]:
		for step: int in [8, -8]:
			_eq(errs, "from %d by %d" % [start, step], _biggest([["a", "b", start]], [["a", "b", start + step]]),
				{ "a_id": "a", "b_id": "b", "a_name": "Ama", "b_name": "Baako", "direction": "closer" if step > 0 else "apart" })
	_eq(errs, "a new pair", _biggest([], [["a", "b", 3]]).get("direction"), "closer")
	_eq(errs, "no change", _biggest([["a", "b", 20]], [["a", "b", 20]]), {})
	_eq(errs, "the larger absolute change wins", _biggest([["a", "b", 50], ["a", "c", 0]], [["a", "b", 53], ["a", "c", -10]]).get("b_id"), "c")
	return _res(errs)


static func _t_biggest_change_tie_order() -> Dictionary:
	var errs: Array = []
	_eq(errs, "a changed tier first", _biggest([["a", "b", 40], ["a", "c", 8]], [["a", "b", 43], ["a", "c", 11]]).get("b_id"), "c")
	_eq(errs, "then the larger absolute strength", _biggest([["a", "b", 0], ["a", "c", -40]], [["a", "b", 3], ["a", "c", -43]]).get("b_id"), "c")
	_eq(errs, "then array order", _biggest([["a", "b", 40], ["a", "d", 40]], [["a", "b", 43], ["a", "d", 43]]).get("b_id"), "b")
	_eq(errs, "array order reversed", _biggest([["a", "d", 40], ["a", "b", 40]], [["a", "d", 43], ["a", "b", 43]]).get("b_id"), "d")
	return _res(errs)


static func _t_biggest_change_skips_capped_and_unnamed() -> Dictionary:
	var errs: Array = []
	var cfg := ConfigService.get_bond_cfg(_cs())
	var before := _pairs([["a", "b", -60], ["a", "c", 40]])
	var change := [{ "a": "a", "b": "b", "delta": -10, "reason": "x", "event_key": "bond.abandon" }]
	var floored := BondService.apply_pair_changes(before.duplicate(true), change, cfg)
	_eq(errs, "floor: the change is 0", BondCardChanges.biggest_change(before, floored, _NAMED, cfg), {})
	change = [{ "a": "a", "b": "c", "delta": 8, "reason": "x", "event_key": "bond.rescue" }]
	var capped := BondService.apply_pair_changes(before.duplicate(true), change, cfg, null, 0, { "a|c": 25 })
	_eq(errs, "cap: the change is 0", BondCardChanges.biggest_change(before, capped, _NAMED, cfg), {})
	_eq(errs, "outside the roster or unnamed", _biggest([], [["a", "spirit", 30], ["a", "s", 30], ["a", "b", 2]]).get("b_id"), "b")
	_eq(errs, "only unnamed", _biggest([], [["a", "s", 30]]), {})
	return _res(errs)
