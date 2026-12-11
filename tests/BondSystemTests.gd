# res://tests/BondSystemTests.gd
# V2-BOND-004 A1, A4: BondService Ask face, Resolve and Apply against the legacy path on the same input.
# The `_legacy_*` helpers are frozen copies of the SocialGraphService bodies from before A1,
# because SocialGraphService now forwards to BondService and would compare the service to itself.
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
		bonds = SocialGraphService.apply_score_delta(bonds, str(row[0]), str(row[1]), int(row[2]), thr, null, 0)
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
		var edge: Dictionary = SocialGraphService.get_edge(bonds, actor_id, partner_id)
		var strength: int = int(edge.get("strength", 0)) if not edge.is_empty() else 0
		var tier: int = _legacy_tier(strength)
		var partner_name := str(name_by_id.get(partner_id, "")).strip_edges()
		if partner_name.is_empty():
			partner_name = "Unknown Echo"
		entries.append({
			"echo_id": partner_id, "name": partner_name, "tier": tier,
			"tier_name": SocialGraphService.TIER_NAMES[clampi(tier + 5, 0, 10)],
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
		_eq(errs, "name %d" % tier, BondService.get_tier_name(tier), SocialGraphService.TIER_NAMES[clampi(tier + 5, 0, 10)])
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
		var edge: Dictionary = SocialGraphService.get_edge(bonds, str(pair[0]), str(pair[1]))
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
		var edge := SocialGraphService.get_edge(bonds, echo_id, pid)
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
		many = SocialGraphService.apply_score_delta(many, "a", other, 60, cfg["thresholds"], null, 0)
	for case_v: Variant in [["a", ["a", "b", "c", "d"]], ["a", ["b", "c"]], ["a", ["b", "d"]], ["a", ["c"]], ["a", []], ["c", ["a", "b", "d"]],
			["a", ["b", "f", "g", "h", "d"]]]:
		var case: Array = case_v
		var actor_id: String = str(case[0])
		var ids: Array = case[1]
		var edges: Array = []
		for edge_v: Variant in SocialGraphService.get_bonds_for_actor(many, actor_id):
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
	_eq(errs, "edge", SocialGraphService.get_edge(bonds, "c", "a"), BondService.get_edge(bonds, "a", "c"))
	_eq(errs, "bonds for actor", SocialGraphService.get_bonds_for_actor(bonds, "c"), BondService.get_bonds_for_actor(bonds, "c"))
	_eq(errs, "rival pairs", SocialGraphService.get_rival_pairs_in_party(bonds, ["a", "b", "c", "d"], thr),
		_legacy_pairs(bonds, ["a", "b", "c", "d"], thr, "rival"))
	_eq(errs, "friend pairs", SocialGraphService.get_friend_pairs_in_party(bonds, ["a", "b", "c", "d"], thr),
		_legacy_pairs(bonds, ["a", "b", "c", "d"], thr, "friend"))
	for s in range(-100, 101, 7):
		_eq(errs, "tier %d" % s, SocialGraphService.get_tier(s), _legacy_tier(s))
		_eq(errs, "type %d" % s, SocialGraphService.get_bond_type(s, thr), _legacy_type(s, thr))
	return _res(errs)


# ── A4: Resolve and Apply ───────────────────────────────────────────────────

const _OUTCOME_KEYS: Array = ["bark_requests", "emotion_deltas", "event_key", "health_delta", "incident_seeds",
	"info", "marks_add", "marks_remove", "pair_changes", "recovery_modifiers"]

const _CFG: Dictionary = { "thresholds": { "rival_max": -30, "friend_min": 30 } }


## Frozen copy of SocialGraphService.apply_score_delta from before A4 (it now forwards to BondService).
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

	# The forwarder returns what the old writer returned for the same input.
	var fwd: Array = SocialGraphService.apply_score_delta([], "q", "p", -150, thr, null, 0)
	_eq(errs, "forwarder clamps and canonicalises", JSON.stringify(_strip_a5(fwd)), JSON.stringify([{ "actor_a": "p", "actor_b": "q", "strength": -100 }]))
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
