# res://tests/StageHazardEffectsTests.gd
# V2-STAGE-010 step B5: effects when the party steps on a hazard.
# Suite: `hazard_effects`. Filter: `tests =hazard_effects`.
# Pinned numbers (shipped balance, D-47/D-51): unstable fear +3 morale -2; binding fear +1 morale -4; burning fear +5 morale -2;
# burning health share 0.05 of max_hp, rounded up, at least 1. The test Echo has max_hp 120, so one burn is 6.
# Walk tests use a BLIND party (look.max_notice_share 0.0, D-74): no hazard is ever noticed, so every hazard is a missed one.

class_name StageHazardEffectsTests
extends RefCounted

const Hazards := preload("res://core/realms/StageHazardService.gd")

const ROW := 5
const HAZARD_COL := 14


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardEffectsTests
	runner.register_test("hazard_effects/unstable_slip_sideways", Callable(t, "_t_slip_sideways"))
	runner.register_test("hazard_effects/slip_side_seeded_same_inputs_same_result", Callable(t, "_t_seeded"))
	runner.register_test("hazard_effects/slip_one_legal_side", Callable(t, "_t_one_side"))
	runner.register_test("hazard_effects/slip_no_legal_side_held", Callable(t, "_t_no_side"))
	runner.register_test("hazard_effects/slip_chain_burning_once", Callable(t, "_t_chain_burning"))
	runner.register_test("hazard_effects/slip_chain_binding_ends", Callable(t, "_t_chain_binding"))
	runner.register_test("hazard_effects/slip_chain_unstable_no_second_slip", Callable(t, "_t_chain_unstable"))
	runner.register_test("hazard_effects/slip_chain_plain_cell_unchanged", Callable(t, "_t_chain_plain"))
	runner.register_test("hazard_effects/slip_chain_burning_once_per_advance", Callable(t, "_t_chain_burn_guard"))
	runner.register_test("hazard_effects/unstable_lost_steps", Callable(t, "_t_lost_steps"))
	runner.register_test("hazard_effects/binding_ends_advance", Callable(t, "_t_binding"))
	runner.register_test("hazard_effects/burning_stops_advance", Callable(t, "_t_burning_stops"))
	runner.register_test("hazard_effects/PROBE_slip_onto_situation", Callable(t, "_t_probe"))
	runner.register_test("hazard_effects/burn_damage_and_card_hp_in_snapshot", Callable(t, "_t_snapshot_hp"))
	runner.register_test("hazard_effects/burning_damage_rows", Callable(t, "_t_damage_rows"))
	runner.register_test("hazard_effects/burning_once_per_advance_via_ledger", Callable(t, "_t_ledger_once"))
	runner.register_test("hazard_effects/burning_once_per_advance", Callable(t, "_t_walk_once"))
	runner.register_test("hazard_effects/ledger_fresh_per_advance", Callable(t, "_t_ledger_fresh"))
	runner.register_test("hazard_effects/burning_adds_stage_damage_five_percent_min_one", Callable(t, "_t_damage_numbers"))
	runner.register_test("hazard_effects/unstable_binding_add_no_stage_damage", Callable(t, "_t_no_damage_others"))
	runner.register_test("hazard_effects/stage_damage_survives_reset_and_save", Callable(t, "_t_survives"))
	runner.register_test("hazard_effects/hazards_survive_json_roundtrip", Callable(t, "_t_roundtrip"))
	runner.register_test("hazard_effects/emotion_through_service_not_direct_write", Callable(t, "_t_emotion_service"))
	runner.register_test("hazard_effects/emotion_values_from_config", Callable(t, "_t_emotion_values"))
	runner.register_test("hazard_effects/missed_becomes_known_and_beats", Callable(t, "_t_missed"))
	runner.register_test("hazard_effects/known_hazard_no_second_record_or_beat", Callable(t, "_t_known_once"))
	runner.register_test("hazard_effects/step_on_sets_triggered", Callable(t, "_t_triggered"))
	runner.register_test("hazard_effects/slip_never_on_situation_cell", Callable(t, "_t_slip_distance"))
	runner.register_test("hazard_effects/no_dispatch_action_added", Callable(t, "_t_no_action"))
	runner.register_test("hazard_effects/unstable_no_legal_cell_held", Callable(t, "_t_no_legal_cell"))
	runner.register_test("hazard_effects/unstable_stop_names_no_echo_cause_terrain", Callable(t, "_t_unstable_no_echo"))
	runner.register_test("hazard_effects/binding_ends_advance_reads_stage_key", Callable(t, "_t_binding_key"))
	runner.register_test("hazard_effects/debug_place_refuses_close_cells", Callable(t, "_t_debug_place"))
	runner.register_test("hazard_guard/single_resolver_grep", Callable(t, "_t_single_resolver"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


static func _hz(id: String, type: String, col: int, row: int) -> Dictionary:
	return {"id": id, "type": type, "col": col, "row": row}


static func _grid(w: int, h: int) -> Dictionary:
	var out: Dictionary = {}
	for c in w:
		for r in h:
			out["%d,%d" % [c, r]] = true
	return out


static func _roster(fear: int, morale: int, traits: Array = []) -> Dictionary:
	var roster: Array = []
	var ids: Array = []
	for i in 2:
		var echo := ActorTests._make_test_echo("echo_he_%d" % i, "He %d" % i)
		echo["calling"] = "okofor"
		echo["emotion"] = {"morale_current": morale, "fear_current": fear, "fear_base": 15}
		echo["resilience_traits"] = traits.duplicate()
		roster.append(echo)
		ids.append(echo["id"])
	return {"roster": roster, "active_party_ids": ids, "bonds": []}


# Unit fixture: a runtime for config and logger, a two-Echo roster, one shared ledger.
static func _fx(walkable: Dictionary, turn: int = 1, runtime: FlowRuntime = null) -> Dictionary:
	var rt := runtime if runtime != null else TraversalModelTests._make_runtime()
	rt.flow_ctx.save_data["sanctum"] = _roster(0, 70)
	return {
		"hazard_cfg": ConfigService.get_stage_hazards_cfg(rt.config_service),
		"move_cfg": ConfigService.get_balance_data(rt.config_service)["combat"]["movement"]["hazards"],
		"walkable": walkable, "bounds": {"w": 30, "h": 11}, "ledger": MovementHazardService.new_ledger(),
		"save_data": rt.flow_ctx.save_data, "bands": {}, "logger": rt.logger, "t": 0,
		"realm_seed": 900, "stage_index": 0, "turn": turn,
	}


static func _map(hazards: Array, known: Array = []) -> Dictionary:
	return {"hidden_hazards": hazards.duplicate(true), "known_hazards": known.duplicate(true), "hazard_beats": [], "stage_damage": {}}


static func _step(em: Dictionary, fx: Dictionary, entered: Dictionary, from_cell: Dictionary) -> Dictionary:
	var out := Hazards.trigger_entry(em, entered, from_cell, 1, fx)
	fx["ledger"] = out["ledger"]
	return out


static func _echo_emotion(fx: Dictionary, index: int) -> Dictionary:
	return ((fx["save_data"] as Dictionary)["sanctum"]["roster"][index] as Dictionary)["emotion"]


# Walk fixture: row 5 corridor, 30 wide. `pockets` are extra walkable cells. Blind party, calm Seek, start col 12.
static func _walk(hazards: Array, pockets: Array = [], known: Array = [], roundtrip: bool = false, burn_stops: bool = true) -> Dictionary:
	var runtime := TraversalModelTests._make_runtime("directive.seek_signs")
	runtime.config_service._balance["data"]["stages"]["hazards"]["look"]["max_notice_share"] = 0.0
	runtime.config_service._balance["data"]["stages"]["hazards"]["burning_ends_advance"] = burn_stops
	runtime.flow_ctx.save_data["sanctum"] = _roster(0, 70)
	var cells: Array = []
	for c in 30:
		cells.append([c, ROW])
	for p: Array in pockets:
		cells.append(p)
	var terrain := {"bounds": {"w": 30, "h": 11}, "plateaus": [{"col": 0, "row": 0, "w": 30, "h": 11, "cells": cells}], "bridges": [], "islands": []}
	TraversalModelTests._inject_stage_with_terrain(runtime, terrain, [], {"col": 12, "row": ROW}, 900, 0)
	var em: Dictionary = runtime.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
	var explored: Dictionary = {}
	for c in range(0, 17):
		for cell: Array in cells:
			if cell[0] == c:
				explored["%d,%d" % [c, cell[1]]] = true
	em["explored_cells"] = explored
	em["hidden_hazards"] = hazards.duplicate(true)
	em["known_hazards"] = known.duplicate(true)
	if roundtrip:
		em["hidden_hazards"] = JSON.parse_string(JSON.stringify(em["hidden_hazards"]))
		em["known_hazards"] = JSON.parse_string(JSON.stringify(em["known_hazards"]))
	var verdict := TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 1)
	var path: Array = []
	for c_v in (TraversalModelTests._read_em(runtime, "last_traveled_path") as Array):
		path.append("%d,%d" % [int(c_v["col"]), int(c_v["row"])])
	return {"runtime": runtime, "em": em, "verdict": verdict, "path": path,
		"kind": str((TraversalModelTests._read_em(runtime, "last_stop") as Dictionary).get("kind", "")),
		"note": str((TraversalModelTests._read_em(runtime, "travel_why") as Dictionary).get("hazard_note", ""))}


static func _t_slip_sideways() -> Dictionary:
	# Step (4,3) -> (5,3) is east: the side cells are (5,2) and (5,4). Step (4,2) -> (5,3) is diagonal: (4,4) and (6,2).
	for case: Array in [[{"col": 4, "row": 3}, [[5, 2], [5, 4]]], [{"col": 4, "row": 2}, [[4, 4], [6, 2]]]]:
		var seen: Dictionary = {}
		for turn in range(1, 25):
			var fx := _fx(_grid(12, 8), turn)
			var out := _step(_map([_hz("haz.0", "unstable", 5, 3)]), fx, {"col": 5, "row": 3}, case[0])
			var slip: Dictionary = out["slip"]
			var key := [int(slip.get("col", -1)), int(slip.get("row", -1))]
			if not (case[1] as Array).has(key):
				return _fail("slip %s is not a side cell of %s" % [key, case[0]])
			if not bool(out["stop"]) or str(out["note"]) != "slipped":
				return _fail("an unstable slip must stop with note slipped, got %s" % [out])
			seen[str(key)] = true
		if seen.size() != 2:
			return _fail("24 turns must reach both side cells, got %s" % [seen.keys()])
	return {"ok": true}


static func _t_seeded() -> Dictionary:
	var a: Array = []
	var b: Array = []
	for turn in range(1, 13):
		for into: Array in [a, b]:
			var out := _step(_map([_hz("haz.3", "unstable", 5, 3)]), _fx(_grid(12, 8), turn), {"col": 5, "row": 3}, {"col": 4, "row": 3})
			into.append(out["slip"])
	if str(a) != str(b):
		return _fail("same seed, hazard and turn gave different sides")
	var other: Array = []
	for turn in range(1, 13):
		other.append(_step(_map([_hz("haz.4", "unstable", 5, 3)]), _fx(_grid(12, 8), turn), {"col": 5, "row": 3}, {"col": 4, "row": 3})["slip"])
	if str(other) == str(a):
		return _fail("a different hazard index must key a different stream")
	return {"ok": true}


static func _t_one_side() -> Dictionary:
	var walkable := _grid(12, 8)
	walkable.erase("5,2")
	for turn in range(1, 9):
		var out := _step(_map([_hz("haz.0", "unstable", 5, 3)]), _fx(walkable, turn), {"col": 5, "row": 3}, {"col": 4, "row": 3})
		if str(out["slip"]) != str({"col": 5, "row": 4}):
			return _fail("the only legal side is (5,4), got %s" % [out["slip"]])
	# Same, through the walk: one pocket south of the hazard, nothing else.
	var w := _walk([_hz("haz.0", "unstable", HAZARD_COL, ROW)], [[HAZARD_COL, ROW + 1]])
	if not (w["path"] as Array).has("14,5"):
		return _fail("fixture: the route avoided the hazard cell: %s" % [w["path"]])
	if (w["path"] as Array).back() != "14,6" or w["kind"] != "held_up" or w["note"] != "slipped":
		return _fail("the walk must end on the south pocket, held_up, slipped; got %s %s %s" % [w["path"], w["kind"], w["note"]])
	if str(TraversalModelTests._read_em(w["runtime"], "party_pos")) != str({"col": 14, "row": 6}):
		return _fail("party_pos must be the slip cell")
	return {"ok": true}


# D-76 chain fixtures: unstable at (14,5); the only side cell is the pocket (14,6), so the slip is not a draw.
static func _chain(pocket_type: String, extra: Array = [], burn_stops: bool = true) -> Dictionary:
	var hz: Array = extra.duplicate(true)
	hz.append(_hz("haz.1", "unstable", HAZARD_COL, ROW))
	hz.append(_hz("haz.2", pocket_type, HAZARD_COL, ROW + 1))
	return _walk(hz, [[HAZARD_COL, ROW + 1]], [], false, burn_stops)


static func _known_triggered(w: Dictionary, id: String) -> bool:
	for k: Dictionary in TraversalModelTests._read_em(w["runtime"], "known_hazards"):
		if str(k["id"]) == id:
			return bool(k["triggered"])
	return false


# Hand: slip onto burning = one burn, 5% of max_hp 120 = 6 per Echo. Mutation: drop the chained trigger_entry -> damage {} fails.
static func _t_chain_burning() -> Dictionary:
	var w := _chain("burning")
	var damage: Dictionary = TraversalModelTests._read_em(w["runtime"], "stage_damage")
	if str(damage) != str({"echo_he_0": 6, "echo_he_1": 6}) or w["kind"] != "held_up" or (w["path"] as Array).back() != "14,6":
		return _fail("the slip onto burning must burn once and end on 14,6; got %s %s %s" % [damage, w["kind"], w["path"]])
	if w["note"] != "burned":
		return _fail("the chained burn must leave note burned (one stop, no lost note); got %s" % [w["note"]])
	if not _known_triggered(w, "haz.2") or not _known_triggered(w, "haz.1"):
		return _fail("both hazards must be known and triggered")
	return {"ok": true}


# Hand: binding ends the Advance and costs no health. Mutation: skip the chained entry -> haz.2 stays unknown, fails.
static func _t_chain_binding() -> Dictionary:
	var w := _chain("binding")
	if not _known_triggered(w, "haz.2") or w["kind"] != "held_up" or (w["path"] as Array).back() != "14,6":
		return _fail("the slip onto binding must fire it and end the Advance; got %s %s" % [w["kind"], w["path"]])
	if not (TraversalModelTests._read_em(w["runtime"], "stage_damage") as Dictionary).is_empty():
		return _fail("binding adds no stage damage")
	return {"ok": true}


# Hand: pocket unstable fires (known, triggered) but does not slip: party_pos stays 14,6, one slip only. Note: the pocket has no side cell, so this test alone cannot prove the no_slip flag; the turn service also never reads the chained slip.
static func _t_chain_unstable() -> Dictionary:
	var w := _chain("unstable")
	if not _known_triggered(w, "haz.2") or str(TraversalModelTests._read_em(w["runtime"], "party_pos")) != str({"col": 14, "row": 6}):
		return _fail("the chained unstable must fire and keep the party on 14,6; got %s" % [TraversalModelTests._read_em(w["runtime"], "party_pos")])
	if (w["path"] as Array).count("14,6") != 1:
		return _fail("no second slip: 14,6 appears once in %s" % [w["path"]])
	return {"ok": true}


# Hand: a plain pocket gives the old result: slipped, party on 14,6, no damage, no chained hazard. Mutation: fire a hazard on any cell -> fails.
static func _t_chain_plain() -> Dictionary:
	var w := _walk([_hz("haz.0", "unstable", HAZARD_COL, ROW)], [[HAZARD_COL, ROW + 1]])
	if w["note"] != "slipped" or (w["path"] as Array).back() != "14,6" or not (TraversalModelTests._read_em(w["runtime"], "stage_damage") as Dictionary).is_empty():
		return _fail("a plain slip must be unchanged; got %s %s" % [w["note"], w["path"]])
	return {"ok": true}


# Hand: with burning_ends_advance off, burning at 13 burns (6 per Echo) and the walk goes on; the slip at 14 lands on the chained
# burning at 14,6, which finds the ledger spent, so damage stays 6. Mutation: ignore the ledger -> 12.
static func _t_chain_burn_guard() -> Dictionary:
	var w := _chain("burning", [_hz("haz.0", "burning", 13, ROW)], false)
	var damage: Dictionary = TraversalModelTests._read_em(w["runtime"], "stage_damage")
	if str(damage) != str({"echo_he_0": 6, "echo_he_1": 6}):
		return _fail("one burn per Advance even through a chain; got %s" % [damage])
	return {"ok": true}


static func _t_no_side() -> Dictionary:
	var walkable: Dictionary = {}
	for c in 12:
		walkable["%d,3" % c] = true
	var fx := _fx(walkable)
	var em := _map([_hz("haz.0", "unstable", 5, 3)])
	var out := _step(em, fx, {"col": 5, "row": 3}, {"col": 4, "row": 3})
	if not (out["slip"] as Dictionary).is_empty() or not bool(out["stop"]) or str(out["note"]) != "held":
		return _fail("no side cell must hold the party (stop, note held), got %s" % [out])
	if not (em["stage_damage"] as Dictionary).is_empty():
		return _fail("a hold costs no health (D-49)")
	if int(_echo_emotion(fx, 0)["fear_current"]) != 3 or int(_echo_emotion(fx, 0)["morale_current"]) != 68:
		return _fail("fear and morale still apply on a hold (D-49): %s" % [_echo_emotion(fx, 0)])
	var w := _walk([_hz("haz.0", "unstable", HAZARD_COL, ROW)])
	if (w["path"] as Array).back() != "14,5" or w["kind"] != "held_up" or w["note"] != "held":
		return _fail("corridor walk must end on the hazard cell, held_up, held; got %s %s %s" % [w["path"], w["kind"], w["note"]])
	return {"ok": true}


static func _t_lost_steps() -> Dictionary:
	var w := _walk([_hz("haz.0", "unstable", HAZARD_COL, ROW)])
	var depth := int(TraversalModelTests._read_em(w["runtime"], "last_commitment_depth"))
	if (w["path"] as Array).size() != 2 or depth <= 2:
		return _fail("the Advance must end after 2 steps with steps unspent; path %s, depth %d" % [w["path"], depth])
	return {"ok": true}


static func _t_binding() -> Dictionary:
	var w := _walk([_hz("haz.0", "binding", HAZARD_COL, ROW)])
	if (w["path"] as Array).back() != "14,5" or w["kind"] != "held_up" or w["note"] != "held":
		return _fail("binding must end the Advance on its cell; got %s %s %s" % [w["path"], w["kind"], w["note"]])
	return {"ok": true}


# Hand: start col 12, burning on 14. The walk enters 13 then 14 and stops on 14 (held_up, note burned): path ["13,5","14,5"].
# Burn = ceil(0.05 x 120) = 6 per Echo. With the switch off the same walk goes past 14. Mutation: drop the stop line in trigger_entry -> fails.
static func _t_burning_stops() -> Dictionary:
	var w := _walk([_hz("haz.0", "burning", HAZARD_COL, ROW)])
	if str(w["path"]) != str(["13,5", "14,5"]) or w["kind"] != "held_up" or w["note"] != "burned":
		return _fail("burning must end the Advance on its cell; got %s %s %s" % [w["path"], w["kind"], w["note"]])
	if str(TraversalModelTests._read_em(w["runtime"], "stage_damage")) != str({"echo_he_0": 6, "echo_he_1": 6}):
		return _fail("the burn still costs 6 per Echo")
	var off := _walk([_hz("haz.0", "burning", HAZARD_COL, ROW)], [], [], false, false)
	if (off["path"] as Array).size() <= 2 or off["kind"] == "held_up" or off["note"] != "burned":
		return _fail("with burning_ends_advance false the walk goes on; got %s %s %s" % [off["path"], off["kind"], off["note"]])
	return {"ok": true}


static func _t_ledger_once() -> Dictionary:
	var fx := _fx(_grid(12, 8))
	var em := _map([_hz("haz.0", "burning", 5, 3), _hz("haz.1", "burning", 6, 3)])
	var first := _step(em, fx, {"col": 5, "row": 3}, {"col": 4, "row": 3})
	var second := _step(em, fx, {"col": 6, "row": 3}, {"col": 5, "row": 3})
	if not bool(first["stop"]) or bool(second["stop"]):
		return _fail("the burn that lands stops; a burn already spent this Advance does not: %s then %s" % [first["stop"], second["stop"]])
	if first["note"] != "burned" or second["note"] != "" or int((em["stage_damage"] as Dictionary).get("echo_he_0", 0)) != 6:
		return _fail("one ledger burns once: %s then %s, damage %s" % [first["note"], second["note"], em["stage_damage"]])
	if int(_echo_emotion(fx, 0)["fear_current"]) != 5:
		return _fail("the second burn must add no fear: %s" % [_echo_emotion(fx, 0)])
	return {"ok": true}


# Hand: burning at 13 and 14. Stop on: the walk ends on 13, one share of 6 each. Stop off: both cells are entered but the ledger
# burns once, still 6 each. Mutation: drop the ledger (stop off) -> 12 fails.
static func _t_walk_once() -> Dictionary:
	var hz := [_hz("haz.0", "burning", 13, ROW), _hz("haz.1", "burning", 14, ROW)]
	var on := _walk(hz)
	var damage: Dictionary = TraversalModelTests._read_em(on["runtime"], "stage_damage")
	if (on["path"] as Array).back() != "13,5" or int(damage.get("echo_he_0", 0)) != 6:
		return _fail("stop on: the walk ends on 13 with one share of 6; path %s, damage %s" % [on["path"], damage])
	var off := _walk(hz, [], [], false, false)
	damage = TraversalModelTests._read_em(off["runtime"], "stage_damage")
	if not (off["path"] as Array).has("14,5") or int(damage.get("echo_he_0", 0)) != 6 or int(damage.get("echo_he_1", 0)) != 6:
		return _fail("stop off: two burning cells in one Advance add one share of 6 each; path %s, damage %s" % [off["path"], damage])
	return {"ok": true}


# Hand: the walk burns once (6 per Echo, max_hp 120) on 14,5 at step 2. data.hazard_damage has two rows (party order) and every
# party_preview card reads hp 114 / max_hp 120.
# Mutation: drop the `hp` subtraction in the builder -> 120 fails.
static func _t_snapshot_hp() -> Dictionary:
	var w := _walk([_hz("haz.0", "burning", HAZARD_COL, ROW)])
	var data: Dictionary = StageExploreSnapshotBuilder.build(w["runtime"].flow_ctx, 1)["data"]
	var rows: Array = data["hazard_damage"]
	if rows.size() != 2 or rows[0]["echo_id"] != "echo_he_0" or rows[1]["echo_id"] != "echo_he_1" or int(rows[0]["amount"]) != 6 \
			or int(rows[0]["hp_before"]) != 120 or int(rows[0]["hp_after"]) != 114 or int(rows[0]["step_index"]) != 2 or int(rows[0]["col"]) != 14:
		return _fail("two rows, 6 each, 120 -> 114, step 2, col 14; got %s" % [rows])
	for card_v in data["party_preview"]:
		var card: Dictionary = card_v
		if int(card["hp"]) != 114 or int(card["max_hp"]) != 120:
			return _fail("every card reads 114/120; got %s" % [card])
	return {"ok": true}


# Hand: two Echoes, max_hp 20 and 100 (hp_share 0.05): ceil(1.0) = 1 and 5. Row 1: before 20, after 19. Row 2: 100 -> 95.
# A third Echo at max_hp 1 adds 0 and gets no row. A second burn on max_hp 2 (counter 1 already, cap 1) adds 0 and gets no row.
# Mutation: drop the (damage > before) test -> the max_hp 1 Echo gets a row with amount 0 and fails.
static func _t_damage_rows() -> Dictionary:
	var em := {"stage_damage": {"d": 1}}
	var actors := [{"id": "a", "stats": {"max_hp": 20}}, {"id": "b", "stats": {"max_hp": 100}}, {"id": "c", "stats": {"max_hp": 1}}, {"id": "d", "stats": {"max_hp": 2}}]
	var rows := Hazards.add_stage_damage(em, actors, 0.05)
	var want := [{"echo_id": "a", "amount": 1, "hp_before": 20, "hp_after": 19, "max_hp": 20},
		{"echo_id": "b", "amount": 5, "hp_before": 100, "hp_after": 95, "max_hp": 100}]
	if str(rows) != str(want):
		return _fail("rows must be %s, got %s" % [want, rows])
	# Through trigger_entry: the rows land in explore_map.hazard_damage with the cell and step, once; a spent ledger adds none.
	var fx := _fx(_grid(12, 8))
	var map := _map([_hz("haz.0", "burning", 5, 3), _hz("haz.1", "burning", 6, 3)])
	var first := Hazards.trigger_entry(map, {"col": 5, "row": 3}, {"col": 4, "row": 3}, 2, fx)
	fx["ledger"] = first["ledger"]
	var shown: Array = map["hazard_damage"]
	if str(shown[0]) != str({"col": 5, "row": 3, "step_index": 2, "echo_id": "echo_he_0", "amount": 6, "hp_before": 120, "hp_after": 114, "max_hp": 120}) or shown.size() != 2:
		return _fail("two party Echoes of max_hp 120 each lose 6, party order; got %s" % [shown])
	Hazards.trigger_entry(map, {"col": 6, "row": 3}, {"col": 5, "row": 3}, 3, fx)
	if (map["hazard_damage"] as Array).size() != 2:
		return _fail("a spent burn adds no row")
	return {"ok": true}


static func _t_ledger_fresh() -> Dictionary:
	var em := _map([_hz("haz.0", "burning", 5, 3)])
	for turn in 2:
		var fx := _fx(_grid(12, 8), turn + 1)
		_step(em, fx, {"col": 5, "row": 3}, {"col": 4, "row": 3})
	if int((em["stage_damage"] as Dictionary).get("echo_he_0", 0)) != 12:
		return _fail("two Advances (two ledgers) must burn twice: %s" % [em["stage_damage"]])
	# The walk builds one ledger per Advance: a second Advance on the same stage burns again.
	var w := _walk([_hz("haz.0", "burning", 13, ROW), _hz("haz.1", "burning", 14, ROW)])
	var svc := TraversalModelTests._adv_service(w["runtime"])
	var before := int((TraversalModelTests._read_em(w["runtime"], "stage_damage") as Dictionary).get("echo_he_0", 0))
	var rt: FlowRuntime = w["runtime"]
	var emap: Dictionary = rt.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
	emap["party_pos"] = {"col": 12, "row": ROW}
	svc.advance_turn(rt.directive_service, 2)
	var after := int((TraversalModelTests._read_em(rt, "stage_damage") as Dictionary).get("echo_he_0", 0))
	if after != before + 6:
		return _fail("a second Advance over the same burning cells must add 6 again: %d -> %d" % [before, after])
	return {"ok": true}


static func _t_damage_numbers() -> Dictionary:
	var em := {"stage_damage": {}}
	var actors := [{"id": "a", "stats": {"max_hp": 100}}, {"id": "b", "stats": {"max_hp": 10}}, {"id": "c", "stats": {"max_hp": 41}}]
	Hazards.add_stage_damage(em, actors, 0.05)
	if str(em["stage_damage"]) != str({"a": 5, "b": 1, "c": 3}):
		return _fail("100 -> 5, 10 -> 1 (not 0.5), 41 -> 3; got %s" % [em["stage_damage"]])
	for _i in 12:
		Hazards.add_stage_damage(em, [{"id": "b", "stats": {"max_hp": 10}}], 0.05)
	if int(em["stage_damage"]["b"]) != 9:
		return _fail("the stored value never exceeds max_hp - 1 (9), got %s" % [em["stage_damage"]["b"]])
	Hazards.add_stage_damage(em, [{"id": "d", "stats": {"max_hp": 1}}], 0.05)
	if int(em["stage_damage"]["d"]) != 0:
		return _fail("max_hp 1 adds 0 (D-57), got %s" % [em["stage_damage"]["d"]])
	var w := _walk([_hz("haz.0", "burning", HAZARD_COL, ROW)])
	var damage: Dictionary = TraversalModelTests._read_em(w["runtime"], "stage_damage")
	if str(damage) != str({"echo_he_0": 6, "echo_he_1": 6}):
		return _fail("each Echo (max_hp 120) gets its own 6, got %s" % [damage])
	return {"ok": true}


static func _t_no_damage_others() -> Dictionary:
	for type: String in ["unstable", "binding"]:
		var em := _map([_hz("haz.0", type, 5, 3)])
		_step(em, _fx(_grid(12, 8)), {"col": 5, "row": 3}, {"col": 4, "row": 3})
		if not (em["stage_damage"] as Dictionary).is_empty():
			return _fail("%s must leave stage_damage empty, got %s" % [type, em["stage_damage"]])
	return {"ok": true}


static func _t_survives() -> Dictionary:
	var w := _walk([_hz("haz.0", "burning", HAZARD_COL, ROW)])
	var rt: FlowRuntime = w["runtime"]
	FlowStageExploreState._reset_session_state(rt.flow_ctx, 1)
	var after_reset: Dictionary = TraversalModelTests._read_em(rt, "stage_damage")
	if str(after_reset) != str({"echo_he_0": 6, "echo_he_1": 6}):
		return _fail("_reset_session_state dropped or changed stage_damage: %s" % [after_reset])
	var parsed: Variant = JSON.parse_string(JSON.stringify(rt.flow_ctx.save_data["realms"]))
	var saved: Dictionary = (((parsed as Dictionary)["realm.01"] as Dictionary)["stages"] as Array)[0]["explore_map"]["stage_damage"]
	if int(saved.get("echo_he_0", -1)) != 6 or int(saved.get("echo_he_1", -1)) != 6:
		return _fail("stage_damage did not survive a save round trip: %s" % [saved])
	return {"ok": true}


# SaveService turns every number in a saved hazard into a float (col 14 -> 14.0). Run the same Advance with the hazard lists
# JSON round-tripped and not: the trigger, the beats and the damage must match. Hand arithmetic: party starts col 12, burning
# hazard at col 14 row 5 -> the walk enters 14,5; one burn = ceil(0.05 * 120) = 6 per Echo; blind party -> one "missed" beat.
# The known entry (haz.1, col 20) is past the explored edge, so it only has to be read. Look part: strong party (attention
# 0.35) at (10,5), burning hazard at (11,6) is Chebyshev 1 and difficulty 0.00 -> noticed, one beat.
# Mutation: remove int() from the col/row read in StageHazardService._cell_dist -> a float key never equals the entered
# cell in trigger_entry or in_reach -> red. Mutation: stop_source_id reading h["col"] without int() -> red on the known part.
static func _t_roundtrip() -> Dictionary:
	var known := [{"id": "haz.1", "type": "burning", "col": 20, "row": ROW, "triggered": false}]
	var plain := _walk([_hz("haz.0", "burning", HAZARD_COL, ROW)], [], known, false)
	var trip := _walk([_hz("haz.0", "burning", HAZARD_COL, ROW)], [], known, true)
	var held: Dictionary = trip["runtime"].flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
	if not (held["hidden_hazards"][0]["col"] is float):
		return _fail("fixture: the round trip did not make col a float")
	if not (plain["path"] as Array).has("14,5") or plain["note"] != "burned":
		return _fail("fixture: the plain walk must burn on 14,5; got %s %s" % [plain["path"], plain["note"]])
	for key in ["path", "kind", "note"]:
		if str(plain[key]) != str(trip[key]):
			return _fail("round trip changed %s: %s vs %s" % [key, plain[key], trip[key]])
	var damage := {"echo_he_0": 6, "echo_he_1": 6}
	for w: Dictionary in [plain, trip]:
		var rt: FlowRuntime = w["runtime"]
		if str(TraversalModelTests._read_em(rt, "stage_damage")) != str(damage):
			return _fail("stage_damage must be %s, got %s" % [damage, TraversalModelTests._read_em(rt, "stage_damage")])
		var beats: Array = TraversalModelTests._read_em(rt, "hazard_beats")
		if beats.size() != 1 or beats[0]["mode"] != "missed" or int(beats[0]["col"]) != HAZARD_COL:
			return _fail("want one missed beat at col %d; got %s" % [HAZARD_COL, beats])
	if str(TraversalModelTests._read_em(plain["runtime"], "hazard_beats")) != str(TraversalModelTests._read_em(trip["runtime"], "hazard_beats")):
		return _fail("the beats differ after the round trip")
	var cfg := StageHazardRevealTests._cfg()
	var seen: Array = []
	for roundtrip in [false, true]:
		var em := {"hidden_hazards": [_hz("haz.0", "burning", 11, 6)], "known_hazards": [], "hazard_beats": []}
		if roundtrip:
			em["hidden_hazards"] = JSON.parse_string(JSON.stringify(em["hidden_hazards"]))
		var n := Hazards.reveal_step(em, 3, {"col": 10, "row": 5}, 1, StageHazardRevealTests._strong(), {"stop_willingness": 0.0}, cfg, 1, 0)
		seen.append([n, str(em["known_hazards"]), str(em["hazard_beats"])])
	if seen[0][0] != 1 or seen[0] != seen[1]:
		return _fail("the look must notice once, the same after a round trip: %s" % [seen])
	return {"ok": true}


static func _t_emotion_service() -> Dictionary:
	var fx := _fx(_grid(12, 8))
	_step(_map([_hz("haz.0", "burning", 5, 3)]), fx, {"col": 5, "row": 3}, {"col": 4, "row": 3})
	for i in 2:
		var drift: Dictionary = (_echo_emotion(fx, i) as Dictionary).get("_last_drift", {})
		if str(drift.get("cause", "")) != "stage.hazard.burning":
			return _fail("Echo %d: EmotionService must stamp cause stage.hazard.burning, got %s" % [i, drift])
	return {"ok": true}


static func _t_emotion_values() -> Dictionary:
	var cfg: Dictionary = ConfigService.get_stage_hazards_cfg(TraversalModelTests._make_runtime().config_service)["effects"]
	var want := {"unstable": [3, -2], "binding": [1, -4], "burning": [5, -2]}
	for type: String in want:
		if int(cfg[type]["fear"]) != want[type][0] or int(cfg[type]["morale"]) != want[type][1]:
			return _fail("config effects.%s moved: %s" % [type, cfg[type]])
		var fx := _fx(_grid(12, 8))
		_step(_map([_hz("haz.0", type, 5, 3)]), fx, {"col": 5, "row": 3}, {"col": 4, "row": 3})
		for i in 2:
			var emo := _echo_emotion(fx, i)
			if int(emo["fear_current"]) != want[type][0] or int(emo["morale_current"]) != 70 + int(want[type][1]):
				return _fail("%s on Echo %d: fear %s morale %s" % [type, i, emo["fear_current"], emo["morale_current"]])
	return {"ok": true}


static func _t_missed() -> Dictionary:
	var fx := _fx(_grid(12, 8))
	var em := _map([_hz("haz.0", "burning", 5, 3)])
	_step(em, fx, {"col": 5, "row": 3}, {"col": 4, "row": 3})
	var known: Array = em["known_hazards"]
	if known.size() != 1 or str(known[0]) != str({"id": "haz.0", "type": "burning", "col": 5, "row": 3, "triggered": true}):
		return _fail("a missed hazard must become known with triggered true, got %s" % [known])
	if str(em["hazard_beats"]) != str([{"col": 5, "row": 3, "type": "burning", "step_index": 1, "mode": "missed", "echo_id": ""}]):
		return _fail("one beat with mode missed expected, got %s" % [em["hazard_beats"]])
	var w := _walk([_hz("haz.0", "binding", HAZARD_COL, ROW)])
	var beats: Array = TraversalModelTests._read_em(w["runtime"], "hazard_beats")
	if beats.size() != 1 or beats[0]["mode"] != "missed" or int(beats[0]["step_index"]) != 2:
		return _fail("the walk must write one missed beat at step 2, got %s" % [beats])
	return {"ok": true}


static func _t_known_once() -> Dictionary:
	var h := _hz("haz.0", "binding", 5, 3)
	var em := _map([h], [{"id": "haz.0", "type": "binding", "col": 5, "row": 3, "triggered": false}])
	_step(em, _fx(_grid(12, 8)), {"col": 5, "row": 3}, {"col": 4, "row": 3})
	if (em["known_hazards"] as Array).size() != 1 or not (em["hazard_beats"] as Array).is_empty():
		return _fail("a noticed hazard gets no second record and no missed beat: %s %s" % [em["known_hazards"], em["hazard_beats"]])
	return {"ok": true}


static func _t_triggered() -> Dictionary:
	var noticed := {"id": "haz.0", "type": "binding", "col": 5, "row": 3, "triggered": false}
	var avoided := {"id": "haz.1", "type": "binding", "col": 9, "row": 3, "triggered": false}
	for type: String in ["unstable", "binding", "burning"]:
		var em := _map([_hz("haz.0", type, 5, 3), _hz("haz.1", type, 9, 3)], [noticed, avoided])
		_step(em, _fx(_grid(12, 8)), {"col": 5, "row": 3}, {"col": 4, "row": 3})
		var k: Array = em["known_hazards"]
		if not bool(k[0]["triggered"]) or bool(k[1]["triggered"]):
			return _fail("%s: stepped-on must be true, noticed-and-avoided false; got %s" % [type, k])
	var em2 := _map([_hz("haz.0", "burning", 5, 3)])
	_step(em2, _fx(_grid(12, 8)), {"col": 5, "row": 3}, {"col": 4, "row": 3})
	if not bool(em2["known_hazards"][0]["triggered"]):
		return _fail("a missed hazard must end triggered")
	return {"ok": true}


static func _t_slip_distance() -> Dictionary:
	# A slip lands 1 cell from the hazard; placement keeps every situation at least min_from_situation away.
	var min_sit := int(ConfigService.get_stage_hazards_cfg(TraversalModelTests._make_runtime().config_service)["placement"]["min_from_situation"])
	if min_sit < 2:
		return _fail("min_from_situation must stay >= 2 so a one-cell slip never reaches a situation, got %d" % min_sit)
	var out := _step(_map([_hz("haz.0", "unstable", 5, 3)]), _fx(_grid(12, 8)), {"col": 5, "row": 3}, {"col": 4, "row": 3})
	var slip: Dictionary = out["slip"]
	if maxi(absi(int(slip["col"]) - 5), absi(int(slip["row"]) - 3)) != 1:
		return _fail("a slip is exactly one cell from the hazard, got %s" % [slip])
	return {"ok": true}


static func _t_no_action() -> Dictionary:
	if FlowTransactionTests.EXPECTED_ACTION_COUNT != 97:
		return _fail("dispatch action count moved to %d; B5 adds no action (97 with the two B4b debug commands)" % FlowTransactionTests.EXPECTED_ACTION_COUNT)
	return {"ok": true}


# Corridor, start col 12, unstable on col 14: no side cell exists, so the party is held ON the hazard cell.
static func _t_no_legal_cell() -> Dictionary:
	var w := _walk([_hz("haz.0", "unstable", HAZARD_COL, ROW)])
	var rt: FlowRuntime = w["runtime"]
	if str(w["path"]) != str(["13,5", "14,5"]):
		return _fail("held: the walk must be exactly 13,5 then 14,5, got %s" % [w["path"]])
	if str(TraversalModelTests._read_em(rt, "party_pos")) != str({"col": 14, "row": 5}):
		return _fail("held: party_pos must stay on the hazard cell")
	if not (TraversalModelTests._read_em(rt, "stage_damage") as Dictionary).is_empty():
		return _fail("held: no stage damage (D-49)")
	if w["kind"] != "held_up" or w["note"] != "held":
		return _fail("held: stop held_up and note held, got %s %s" % [w["kind"], w["note"]])
	var echo: Dictionary = (rt.flow_ctx.save_data["sanctum"]["roster"][0] as Dictionary)["emotion"]
	if int(echo["fear_current"]) != 3 or int(echo["morale_current"]) != 68:
		return _fail("held: fear 3 and morale 68 still apply, got %s" % [echo])
	return {"ok": true}


# Same fixture as hazard_stop/held_up_stop_names_no_echo_cause_terrain, with an unstable hazard stepped on (hidden, so no ring stop).
static func _t_unstable_no_echo() -> Dictionary:
	var err := StageHazardStopTests.no_echo_error(StageHazardStopTests.echo_walk("unstable", false))
	return {"ok": err.is_empty(), "error": err}


static func _t_binding_key() -> Dictionary:
	var face := {"col": 5, "row": 3}
	var from_cell := {"col": 4, "row": 3}
	var fx := _fx(_grid(12, 8))
	fx["move_cfg"]["binding"]["stops_movement"] = false
	if not bool(_step(_map([_hz("haz.0", "binding", 5, 3)]), fx, face, from_cell)["stop"]):
		return _fail("with the combat value false the stage binding must still end the Advance")
	var fx2 := _fx(_grid(12, 8))
	fx2["hazard_cfg"]["binding_ends_advance"] = false
	var out := _step(_map([_hz("haz.0", "binding", 5, 3)]), fx2, face, from_cell)
	if bool(out["stop"]) or str(out["note"]) != "held" or int(_echo_emotion(fx2, 0)["morale_current"]) != 66:
		return _fail("with binding_ends_advance false there is no stop but fear and morale still apply, got %s" % [out])
	if not bool(ConfigService.get_stage_hazards_cfg(TraversalModelTests._make_runtime().config_service)["binding_ends_advance"]):
		return _fail("data.stages.hazards.binding_ends_advance must ship true")
	return {"ok": true}


static func _t_debug_place() -> Dictionary:
	var cfg: Dictionary = ConfigService.get_stage_hazards_cfg(TraversalModelTests._make_runtime().config_service)
	var min_sit := int(cfg["placement"]["min_from_situation"])
	var min_same := int(cfg["placement"]["min_between_same"])
	var min_other := int(cfg["placement"]["min_between_other"])
	if min_sit != 2 or min_same != 1 or min_other != 2:
		return _fail("fixture: shipped minimums moved to %d, %d and %d" % [min_sit, min_same, min_other])
	var m := {"width": 30, "height": 11, "party_pos": {"col": 5, "row": 5}, "situations": [{"pos": {"col": 10, "row": 5}}],
		"hidden_hazards": [_hz("haz.0", "burning", 20, 5)], "known_hazards": []}
	# (21,5) unstable is 1 from the burning hazard at (20,5): under min_between_other 2.
	for bad: Array in [[5, 5, "burning", "party_cell"], [10, 5, "burning", "too_close_to_situation"], [11, 5, "burning", "too_close_to_situation"], [21, 5, "unstable", "too_close_to_hazard"]]:
		var err: Array = []
		if Hazards.debug_place(m, bad[2], bad[0], bad[1], err, cfg) != "" or err != [bad[3]]:
			return _fail("must refuse %s at (%d,%d) with %s, got %s" % [bad[2], bad[0], bad[1], bad[3], err])
	# (22,5) unstable is 2 from (20,5); (19,5) burning touches the burning (20,5) (same type, 1) and is 3 from (22,5).
	for ok_cell: Array in [[12, 5, "burning"], [22, 5, "unstable"], [19, 5, "burning"]]:
		var err2: Array = []
		if Hazards.debug_place(m, ok_cell[2], ok_cell[0], ok_cell[1], err2, cfg) == "":
			return _fail("must accept %s at (%d,%d), got %s" % [ok_cell[2], ok_cell[0], ok_cell[1], err2])
	return {"ok": true}


static func _scan(dir: String, hits: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd") or f == "StageHazardService.gd":
			continue
		var text := FileAccess.get_file_as_string(dir + "/" + f)
		for token in ["resolve_cell_entry(", "resolve_end_activation(", "_displacement_target("]:
			if token in text:
				hits.append("%s/%s: %s" % [dir, f, token])
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + sub, hits)


# Only StageHazardService calls the hazard resolvers on the stage. Combat callers live under core/combat and in the
# core/movement executors, which are not scanned; the stage-side movement files (Stage*.gd) are.
static func _t_single_resolver() -> Dictionary:
	var own := FileAccess.get_file_as_string("res://core/realms/StageHazardService.gd")
	if not ("resolve_cell_entry(" in own and "resolve_end_activation(" in own):
		return _fail("fixture: StageHazardService no longer calls the resolvers, the guard proves nothing")
	var hits: Array = []
	for dir in ["res://core/realms", "res://core/state", "res://core/runtime"]:
		_scan(dir, hits)
	for f in DirAccess.get_files_at("res://core/movement"):
		var text := FileAccess.get_file_as_string("res://core/movement/" + f)
		if f.begins_with("Stage") and f.ends_with(".gd") and ("resolve_cell_entry(" in text or "resolve_end_activation(" in text):
			hits.append("core/movement/%s calls a resolver" % f)
	if not hits.is_empty():
		return _fail("a second stage resolver path: %s" % [hits])
	return {"ok": true}


static func _t_probe() -> Dictionary:
	var out: Array = []
	for revealed in [false, true]:
		var runtime := TraversalModelTests._make_runtime("directive.seek_signs")
		runtime.config_service._balance["data"]["stages"]["hazards"]["look"]["max_notice_share"] = 0.0
		runtime.flow_ctx.save_data["sanctum"] = _roster(0, 70)
		var cells: Array = []
		for c in 30:
			cells.append([c, ROW])
		cells.append([HAZARD_COL, ROW + 1])
		var terrain := {"bounds": {"w": 30, "h": 11}, "plateaus": [{"col": 0, "row": 0, "w": 30, "h": 11, "cells": cells}], "bridges": [], "islands": []}
		var sit: Dictionary = SituationModel.make("sit.0", SituationModel.TYPE_COMBAT, HAZARD_COL, ROW + 1, 900, false)
		sit["revealed"] = revealed
		TraversalModelTests._inject_stage_with_terrain(runtime, terrain, [sit], {"col": 12, "row": ROW}, 900, 0)
		var em: Dictionary = runtime.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
		var explored: Dictionary = {}
		for c in range(0, 17):
			explored["%d,%d" % [c, ROW]] = true
		em["explored_cells"] = explored
		em["hidden_hazards"] = [_hz("haz.0", "unstable", HAZARD_COL, ROW)]
		em["known_hazards"] = []
		TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 1)
		var sit_after: Dictionary = (em["situations"] as Array)[0]
		out.append("revealed_before=%s pos=%s pending=%s revealed_after=%s in_transit=%s kind=%s" % [revealed, em["party_pos"], em.get("pending_situation_id", ""), sit_after.get("revealed"), em.get("in_transit"), (em["last_stop"] as Dictionary).get("kind", "")])
	return _fail("PROBE " + " || ".join(out))
