# res://tests/StageHazardTrapTests.gd
# V2-STAGE-010 D-88, D-90: unstable ground as a trap. Registered from StageHazardEffectsTests.register, into the existing
# suites `hazard_effects`, `hazard_reveal` and `hazard_snap` (no new suite, so the shard map does not change).
# Walk tests use a BLIND party (look.max_notice_share 0.0): every hazard is a missed one.

class_name StageHazardTrapTests
extends RefCounted

const Hazards := preload("res://core/realms/StageHazardService.gd")
const Perception := preload("res://core/movement/StageHazardPerception.gd")
const ROW := 5


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardTrapTests
	runner.register_test("hazard_effects/trap_flags_same_seed_same_result", Callable(t, "_t_flags_same_seed"))
	runner.register_test("hazard_effects/trap_share_hand_case_and_census_band", Callable(t, "_t_share"))
	runner.register_test("hazard_effects/trap_flag_moves_no_placement_stream", Callable(t, "_t_no_stream_moves"))
	runner.register_test("hazard_effects/min_from_situation_per_type", Callable(t, "_t_per_type_min"))
	runner.register_test("hazard_effects/slip_bias_keeps_draw_count_without_situation", Callable(t, "_t_bias_no_situation"))
	runner.register_test("hazard_effects/slip_bias_toward_one_situation_side", Callable(t, "_t_bias_one_side"))
	runner.register_test("hazard_effects/trap_springs_only_when_missed_and_slipped", Callable(t, "_t_trap_out"))
	runner.register_test("hazard_effects/ambush_created_and_engages", Callable(t, "_t_ambush"))
	runner.register_test("hazard_snap/ambush_handoff_inputs_pending_ambush_passed_engage", Callable(t, "_t_handoff_inputs"))
	runner.register_test("hazard_effects/ambush_gate_prologue", Callable(t, "_t_gate_prologue"))
	runner.register_test("hazard_effects/ambush_gate_first_realm_stage", Callable(t, "_t_gate_first"))
	runner.register_test("hazard_effects/ambush_gate_situation_radius", Callable(t, "_t_gate_radius"))
	runner.register_test("hazard_effects/ambush_gate_counts_revealed_only", Callable(t, "_t_gate_revealed_only"))
	runner.register_test("hazard_effects/ambush_fires_over_passed_situation_on_slip_cell", Callable(t, "_t_passed_on_slip_cell"))
	runner.register_test("hazard_effects/ambush_fires_over_passed_situation_in_radius", Callable(t, "_t_passed_in_radius"))
	runner.register_test("hazard_effects/debug_place_trap_next_to_party", Callable(t, "_t_debug_place_trap"))
	runner.register_test("hazard_effects/debug_trap_command_gate_and_place", Callable(t, "_t_debug_trap_command"))
	runner.register_test("hazard_effects/ambush_fight_is_smaller", Callable(t, "_t_ambush_size"))
	runner.register_test("hazard_effects/slip_onto_situation_engages_visible_and_hidden", Callable(t, "_t_slip_onto_situation"))
	runner.register_test("hazard_effects/trap_with_situation_on_slip_cell_engages_it_and_is_spent", Callable(t, "_t_trap_sit_on_cell"))
	runner.register_test("hazard_reveal/trapped_conceal_overrides_unstable_only", Callable(t, "_t_conceal"))
	runner.register_test("hazard_snap/trapped_never_leaks_before_trigger", Callable(t, "_t_no_leak"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


static func _hz(id: String, type: String, col: int, row: int, trapped: bool = false) -> Dictionary:
	var h := {"id": id, "type": type, "col": col, "row": row}
	if trapped:
		h["trapped"] = true
	return h


static func _by_id(list: Array, id: String) -> Dictionary:
	for v in list:
		if str((v as Dictionary).get("id", "")) == id:
			return v
	return {}


# Corridor row 5, 30 wide, plus `pockets`. Blind calm Seek party from (12,5); fog explored to col 16 except `unexplored`.
# opt: realm_id, run_index (default 1, so the first-realm gate is off), stage, trap (overrides), unexplored.
static func _walk(hazards: Array, pockets: Array, sits: Array = [], opt: Dictionary = {}) -> Dictionary:
	var runtime := TraversalModelTests._make_runtime("directive.seek_signs")
	var hz_cfg: Dictionary = runtime.config_service._balance["data"]["stages"]["hazards"]
	hz_cfg["look"]["max_notice_share"] = 0.0
	var trap_over: Dictionary = opt.get("trap", {})
	for k in trap_over:
		hz_cfg["trap"][k] = trap_over[k]
	runtime.flow_ctx.save_data["sanctum"] = StageHazardEffectsTests._roster(0, 70)
	if runtime.flow_ctx.config_service == null:
		runtime.flow_ctx.config_service = runtime.config_service
	var cells: Array = []
	for c in 30:
		cells.append([c, ROW])
	cells.append_array(pockets)
	var terrain := {"bounds": {"w": 30, "h": 11}, "plateaus": [{"col": 0, "row": 0, "w": 30, "h": 11, "cells": cells}], "bridges": [], "islands": []}
	TraversalModelTests._inject_stage_with_terrain(runtime, terrain, sits, {"col": 12, "row": ROW}, 900, int(opt.get("stage", 0)))
	var realms: Dictionary = runtime.flow_ctx.save_data["realms"]
	var realm: Dictionary = realms["realm.01"]
	realm["run_index"] = int(opt.get("run_index", 1))
	var realm_id := str(opt.get("realm_id", "realm.01"))
	if realm_id != "realm.01":
		realms.erase("realm.01")
		realm["id"] = realm_id
		realms[realm_id] = realm
		runtime.flow_ctx.realm_id = realm_id
	var em: Dictionary = realm["stages"][0]["explore_map"]
	var explored: Dictionary = {}
	for cell: Array in cells:
		if int(cell[0]) <= 16 and not (opt.get("unexplored", []) as Array).has("%d,%d" % [cell[0], cell[1]]):
			explored["%d,%d" % [cell[0], cell[1]]] = true
	em["explored_cells"] = explored
	em["hidden_hazards"] = hazards.duplicate(true)
	em["known_hazards"] = []
	TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 1)
	return {"runtime": runtime, "em": RealmService.selected_stage(runtime.flow_ctx)["explore_map"]}


# The F1 walk: trapped unstable haz.0 at (14,5); its only side cell is the pocket (14,6), so the slip is not a draw.
static func _trap_walk(opt: Dictionary = {}, extra_pockets: Array = [], sits: Array = []) -> Dictionary:
	var pockets: Array = [[14, ROW + 1]]
	pockets.append_array(extra_pockets)
	return _walk([_hz("haz.0", "unstable", 14, ROW, true)], pockets, sits, opt)


static func _ambushes(em: Dictionary) -> Array:
	return (em["situations"] as Array).filter(func(s: Dictionary) -> bool: return bool(s.get("ambush", false)))


# A blocked trap: no ambush, a plain slip onto (14,6), and the trap is spent in the hidden list and the known copy.
static func _blocked_error(w: Dictionary) -> String:
	var em: Dictionary = w["em"]
	if not _ambushes(em).is_empty():
		return "a gate must block the ambush, got %s" % [_ambushes(em)]
	if str(em["party_pos"]) != str({"col": 14, "row": 6}) or str((em["travel_why"] as Dictionary).get("hazard_note", "")) != "slipped":
		return "the plain slip must still happen: party_pos %s note %s" % [em["party_pos"], em["travel_why"]]
	if bool(_by_id(em["hidden_hazards"], "haz.0").get("trapped", true)) or bool(_by_id(em["known_hazards"], "haz.0").get("trapped", true)):
		return "a blocked trap is spent: hidden %s known %s" % [_by_id(em["hidden_hazards"], "haz.0"), _by_id(em["known_hazards"], "haz.0")]
	return ""


# ---- generation ----

## Same seed gives the same flags; each flag equals the hand draw on stage.S.explore.hazard.I.trap (randf < 0.15).
## A list with skipped ids (a dropped slot) keys each flag by the id, not the list position.
## Mutation: key the trap stream by list position (hazards.find) -> the skipped-id list gets other flags -> red (run 2026-12-09).
static func _t_flags_same_seed() -> Dictionary:
	var cfg := StageHazardPlacementTests._hazard_cfg()
	var fx := StageHazardPlacementTests._small_fixture()
	var unstable := 0
	for s in [11, 12, 13, 14, 15, 16]:
		var a: Array = StageHazardPlacementTests._place(fx, cfg, s, 1, "acceptance")
		if str(a) != str(StageHazardPlacementTests._place(fx, cfg, s, 1, "acceptance")):
			return _fail("seed %d: two placements differ" % s)
		for h: Dictionary in a:
			if str(h["type"]) != "unstable":
				if h.has("trapped"):
					return _fail("only unstable hazards carry trapped, got %s" % [h])
				continue
			unstable += 1
			var want: bool = CampaignSeed.get_rng_from(s, "stage.1.explore.hazard.%s.trap" % str(h["id"]).get_slice(".", 1)).randf() < 0.15
			if bool(h.get("trapped", not want)) != want:
				return _fail("seed %d %s: trapped %s, hand draw gives %s" % [s, h["id"], h.get("trapped"), want])
	var skipped: Array = []
	for i in [0, 3, 7, 12, 20, 33]:
		skipped.append(_hz("haz.%d" % i, "unstable", i, 0))
	StageHazardPlacement.mark_traps(skipped, {"trap": {"share": 0.5}}, 77, 4)
	for h: Dictionary in skipped:
		var want: bool = CampaignSeed.get_rng_from(77, "stage.4.explore.hazard.%s.trap" % str(h["id"]).get_slice(".", 1)).randf() < 0.5
		if bool(h["trapped"]) != want:
			return _fail("%s: the flag must follow the id stream" % h["id"])
	return {"ok": true} if unstable > 0 else _fail("fixture placed no unstable hazard")


## Hand case: share 1.0 traps both unstable hazards and leaves burning without the key; share 0.0 traps none; no trap block
## writes no key. Census: 400 unstable hazards at share 0.15, expected 60, sd sqrt(400 x 0.15 x 0.85) = 7.14, band 39..81 (3 sd).
## Mutation: `>` instead of `<` in mark_traps -> share 1.0 traps nothing and the census is about 340 -> red (run 2026-12-09).
static func _t_share() -> Dictionary:
	var three := [_hz("haz.0", "unstable", 1, 1), _hz("haz.1", "burning", 3, 3), _hz("haz.2", "unstable", 5, 5)]
	for c: Array in [[1.0, [true, null, true]], [0.0, [false, null, false]]]:
		var hs: Array = three.duplicate(true)
		StageHazardPlacement.mark_traps(hs, {"trap": {"share": c[0]}}, 5, 0)
		for i in 3:
			var want: Variant = (c[1] as Array)[i]
			if (want == null and hs[i].has("trapped")) or (want != null and hs[i].get("trapped", null) != want):
				return _fail("share %s: hazard %d is %s, want trapped %s" % [c[0], i, hs[i], want])
	var none: Array = three.duplicate(true)
	StageHazardPlacement.mark_traps(none, {}, 5, 0)
	if str(none) != str(three):
		return _fail("no trap block must write no key, got %s" % [none])
	var many: Array = []
	for i in 400:
		many.append(_hz("haz.%d" % i, "unstable", i, 0))
	StageHazardPlacement.mark_traps(many, StageHazardPlacementTests._hazard_cfg(), 31337, 2)
	var n := many.filter(func(h: Dictionary) -> bool: return bool(h["trapped"])).size()
	return {"ok": true} if n >= 39 and n <= 81 else _fail("400 unstable hazards at share 0.15 gave %d trapped, band 39..81" % n)


## The trap draw runs after every placement draw: with and without the trap block, ids, types and cells are identical.
## Guards a later refactor that draws the flag inside the slot loop; no mutation was run for this test.
static func _t_no_stream_moves() -> Dictionary:
	var cfg := StageHazardPlacementTests._hazard_cfg()
	var off: Dictionary = cfg.duplicate(true)
	off.erase("trap")
	var fx := StageHazardPlacementTests._open_fixture()
	var traps := 0
	for s in [21, 22, 23, 24, 25, 26]:
		for virtue in ["acceptance", "humility", "courage"]:
			var on: Array = StageHazardPlacementTests._place(fx, cfg, s, 0, virtue)
			for h: Dictionary in on:
				traps += 1 if bool(h.get("trapped", false)) else 0
				h.erase("trapped")
			if str(on) != str(StageHazardPlacementTests._place(fx, off, s, 0, virtue)):
				return _fail("seed %d %s: the trap block moved placement" % [s, virtue])
	return {"ok": true} if traps > 0 else _fail("fixture drew no trapped hazard, so the comparison proves less")


## Map 7x3, entry (0,1), situation (5,1), min_from_entry 4: every cell with col >= 4 is within Chebyshev 1 of (5,1).
## By hand: min_from_situation 2 leaves no candidate, so burning places 0; unstable (by-type 1) places 1, next to (5,1).
## (4,0) passes open ground: 5 free neighbours, sides E S W. Removing the by-type key gives the old result: 0 hazards.
## Mutation: use min_from_situation for every type in the slot filter -> unstable places 0 -> red.
static func _t_per_type_min() -> Dictionary:
	var fx := {"w": 7, "h": 3, "walkable": StageHazardPlacementTests._open(7, 3), "entry": {"col": 0, "row": 1}, "sits": [{"col": 5, "row": 1}]}
	var cfg := StageHazardPlacementTests._fixed_count_cfg(1)
	if int(cfg["placement"]["min_from_situation"]) != 2 or int(cfg["placement"]["min_from_situation_by_type"]["unstable"]) != 1 \
			or (cfg["placement"]["min_from_situation_by_type"] as Dictionary).size() != 1:
		return _fail("shipped: min_from_situation 2, by type only unstable 1; got %s" % [cfg["placement"]])
	for s in [1, 2, 3, 4, 5]:
		for c: Array in [["burning", 0], ["binding", 0], ["unstable", 1]]:
			var typed: Dictionary = cfg.duplicate(true)
			typed["type_weights"] = {c[0]: 100}
			var hs: Array = StageHazardPlacementTests._place(fx, typed, s, 0, "x", "random")
			if hs.size() != int(c[1]):
				return _fail("seed %d %s: %d hazards, want %d: %s" % [s, c[0], hs.size(), c[1], hs])
			for h: Dictionary in hs:
				if StageHazardPlacementTests._cheb(h, {"col": 5, "row": 1}) != 1:
					return _fail("seed %d: unstable %s must sit next to the situation" % [s, h])
		var old: Dictionary = cfg.duplicate(true)
		old["type_weights"] = {"unstable": 100}
		(old["placement"] as Dictionary).erase("min_from_situation_by_type")
		if not StageHazardPlacementTests._place(fx, old, s, 0, "x", "random").is_empty():
			return _fail("seed %d: without the by-type key the old rule must place nothing" % s)
	return {"ok": true}


# ---- slip bias ----

static func _grid() -> Dictionary:
	return StageHazardEffectsTests._grid(12, 8)


## Step (4,3) -> (5,3): side cells sorted (5,2), (5,4). With no situation beside the slip the result and the stream state are the
## old ones: one randi_range(0, 1) on the slip stream, and the bias stream is never drawn.
## Mutation: draw the bias roll before the situation check -> bias state moves -> red.
static func _t_bias_no_situation() -> Dictionary:
	var legal := [{"col": 5, "row": 2}, {"col": 5, "row": 4}]
	for sits: Dictionary in [{}, {"5,2": true, "5,4": true}, {"9,9": true}]:
		for turn in range(1, 41):
			var path := "stage.0.explore.hazard.0.slip.%d" % turn
			var rng := CampaignSeed.get_rng_from(900, path)
			var bias_rng := CampaignSeed.get_rng_from(900, path + ".bias")
			var bias_start := bias_rng.state
			var got := Hazards.slip_side_cell({"col": 5, "row": 3}, {"col": 4, "row": 3}, _grid(), {"w": 12, "h": 8}, rng, sits, 0.15, bias_rng)
			var ref := CampaignSeed.get_rng_from(900, path)
			var want: Dictionary = legal[ref.randi_range(0, 1)]
			if str(got) != str(want) or rng.state != ref.state or bias_rng.state != bias_start:
				return _fail("sits %s turn %d: got %s want %s; slip or bias stream drew a different count" % [sits, turn, got, want])
	return {"ok": true}


## Situation on (5,4) only. By hand per turn: i = randi_range(0, 1) on the slip stream. i = 1 lands on (5,4), no bias draw.
## i = 0 misses: u = randf() on the .bias stream; u < 0.15 moves the pick to (5,4), else (5,2). The slip stream draws once.
## Mutation: drop the bias branch -> no turn moves to (5,4) on a miss -> the "flipped" count is 0 -> red.
static func _t_bias_one_side() -> Dictionary:
	var flipped := 0
	var kept := 0
	for turn in range(1, 201):
		var path := "stage.0.explore.hazard.0.slip.%d" % turn
		var rng := CampaignSeed.get_rng_from(900, path)
		var bias_rng := CampaignSeed.get_rng_from(900, path + ".bias")
		var got := Hazards.slip_side_cell({"col": 5, "row": 3}, {"col": 4, "row": 3}, _grid(), {"w": 12, "h": 8}, rng, {"5,4": true}, 0.15, bias_rng)
		var ref := CampaignSeed.get_rng_from(900, path)
		var i := ref.randi_range(0, 1)
		var bias_ref := CampaignSeed.get_rng_from(900, path + ".bias")
		var want := {"col": 5, "row": 4}
		if i == 0:
			var u := bias_ref.randf()
			want = {"col": 5, "row": 4} if u < 0.15 else {"col": 5, "row": 2}
			flipped += 1 if u < 0.15 else 0
			kept += 0 if u < 0.15 else 1
		if str(got) != str(want) or rng.state != ref.state or bias_rng.state != bias_ref.state:
			return _fail("turn %d: got %s want %s, or a stream drew a different count" % [turn, got, want])
	return {"ok": true} if flipped > 0 and kept > 0 else _fail("fixture: 200 turns must show both a flip and a kept miss (%d, %d)" % [flipped, kept])


# ---- trap firing ----

## trigger_entry reports a trap only for a MISSED trapped unstable hazard that slipped. A noticed one (known record) never
## fires (D-90). Mutation: drop the `missed` term -> the noticed case reports a trap -> red.
static func _t_trap_out() -> Dictionary:
	var face := {"col": 5, "row": 3}
	var from_cell := {"col": 4, "row": 3}
	var noticed := {"id": "haz.0", "type": "unstable", "col": 5, "row": 3, "triggered": false}
	var cases := [
		["missed and slipped", StageHazardEffectsTests._map([_hz("haz.0", "unstable", 5, 3, true)]), _grid(), true],
		["noticed", StageHazardEffectsTests._map([_hz("haz.0", "unstable", 5, 3, true)], [noticed]), _grid(), false],
		["not trapped", StageHazardEffectsTests._map([_hz("haz.0", "unstable", 5, 3)]), _grid(), false],
	]
	var held := _grid()
	held.erase("5,2")
	held.erase("5,4")
	cases.append(["held (no side cell)", StageHazardEffectsTests._map([_hz("haz.0", "unstable", 5, 3, true)]), held, false])
	for c: Array in cases:
		var out := StageHazardEffectsTests._step(c[1], StageHazardEffectsTests._fx(c[2]), face, from_cell)
		if bool(out.get("trap", false)) != bool(c[3]):
			return _fail("%s: trap %s, want %s (%s)" % [c[0], out.get("trap"), c[3], out])
	return {"ok": true}


## F1, run_index 1, stage 0: by hand the slip lands on (14,6) at turn 1, so the ambush id is ambush.0.1. It is a revealed,
## unresolved, non-objective combat situation flagged ambush; the arrival check queues it; the trap is spent; the missed beat
## and the snapshot carry the flags. Seed = randi() of stage.0.explore.hazard.0.ambush.1 on realm seed 900.
## Mutation: drop the spring_trap call -> no ambush -> red.
static func _t_ambush() -> Dictionary:
	var w := _trap_walk()
	var em: Dictionary = w["em"]
	var amb := _ambushes(em)
	if amb.size() != 1:
		return _fail("one ambush expected, got %s" % [em["situations"]])
	var a: Dictionary = amb[0]
	var want_seed := CampaignSeed.get_rng_from(900, "stage.0.explore.hazard.0.ambush.1").randi()
	if str(a["id"]) != "ambush.0.1" or str(a["type"]) != "combat" or str(a["pos"]) != str({"col": 14, "row": 6}) \
			or not bool(a["revealed"]) or bool(a["resolved"]) or bool(a["is_objective"]) or int(a["objective_index"]) != -1 \
			or int(a["seed"]) != want_seed or not SituationModel.validate(a):
		return _fail("ambush shape wrong: %s" % [a])
	if str(em.get("pending_situation_id", "")) != "ambush.0.1" or str(em["party_pos"]) != str({"col": 14, "row": 6}):
		return _fail("the arrival check must queue the ambush: pending %s pos %s" % [em.get("pending_situation_id", ""), em["party_pos"]])
	if bool(_by_id(em["hidden_hazards"], "haz.0")["trapped"]) or not bool(_by_id(em["known_hazards"], "haz.0").get("trapped", false)):
		return _fail("a sprung trap is spent; the known copy records it")
	var snap: Dictionary = StageExploreSnapshotBuilder.build(w["runtime"].flow_ctx, 1)["data"]
	var beats: Array = snap["hazard_beats"]
	if beats.size() != 1 or str(beats[0]["mode"]) != "missed" or not bool(beats[0]["trapped"]):
		return _fail("the missed beat must carry trapped true: %s" % [beats])
	var shown: Array = (snap["situations"] as Array).filter(func(s: Dictionary) -> bool: return str(s["id"]) == "ambush.0.1")
	if shown.size() != 1 or not bool(shown[0]["ambush"]):
		return _fail("the snapshot situation must carry ambush true: %s" % [snap["situations"]])
	return {"ok": true}


## The three inputs of the UI ambush hand-off (StageAmbushHandoff), read from the Advance snapshot of the _t_ambush fixture
## (ambush ambush.0.1 at col 14, row 6). Hand-computed: pending id "ambush.0.1"; that situation has ambush true and passed false;
## actions hold cta.engage_situation. After a retreat (passed true, retreat_pass_turn 1) the same snapshot says passed true.
## Mutation: drop "ambush" or "passed" from the projection in StageExploreSnapshotBuilder.gd -> red.
static func _t_handoff_inputs() -> Dictionary:
	var w := _trap_walk()
	var ctx: FlowContext = w["runtime"].flow_ctx
	var snap := StageExploreSnapshotBuilder.build(ctx, 1)
	var data: Dictionary = snap["data"]
	var pending: Dictionary = data["situation_pending"]
	if str(pending.get("situation_id", "")) != "ambush.0.1":
		return _fail("pending situation must be ambush.0.1: %s" % [pending])
	var shown: Array = (data["situations"] as Array).filter(func(s: Dictionary) -> bool: return str(s["id"]) == "ambush.0.1")
	if shown.size() != 1 or shown[0].get("ambush", null) != true or shown[0].get("passed", null) != false:
		return _fail("ambush.0.1 must read ambush true, passed false: %s" % [shown])
	var engage: Dictionary = (snap["actions"] as Dictionary).get("cta.engage_situation", {})
	if str(engage.get("type", "")) != "stage.engage_situation" or str(engage.get("situation_id", "")) != "ambush.0.1":
		return _fail("actions must hold cta.engage_situation for ambush.0.1: %s" % [engage])
	for s: Dictionary in w["em"]["situations"]:
		if str(s["id"]) == "ambush.0.1":
			s["passed"] = true
			s["retreat_pass_turn"] = 1
	var after: Array = (StageExploreSnapshotBuilder.build(ctx, 1)["data"]["situations"] as Array).filter(
		func(s: Dictionary) -> bool: return str(s["id"]) == "ambush.0.1")
	if after.size() != 1 or after[0].get("passed", null) != true or after[0].get("ambush", null) != true:
		return _fail("after a retreat the snapshot must say passed true: %s" % [after])
	return {"ok": true}


## Mutation: drop the prologue term from ambush_allowed -> an ambush -> red.
static func _t_gate_prologue() -> Dictionary:
	var e := _blocked_error(_trap_walk({"realm_id": "realm.prologue"}))
	return {"ok": e == "", "error": e}


## run_index 0 and stage 0 blocks. run_index 0 and stage 1 does not (the gate is the FIRST stage only).
## Mutation: drop `stage_index == 0` -> stage 1 also blocked -> red.
static func _t_gate_first() -> Dictionary:
	var e := _blocked_error(_trap_walk({"run_index": 0, "stage": 0}))
	if e != "":
		return _fail("first realm stage: " + e)
	if _ambushes(_trap_walk({"run_index": 0, "stage": 1})["em"]).size() != 1:
		return _fail("stage 1 of the first realm must allow the ambush")
	return {"ok": true}


## Isolated pockets (not reachable, so never a walk target). R = 2 shipped. Slip cell (14,6).
## (16,8) revealed: Chebyshev 2 -> blocked. (17,8) revealed: 3 -> ambush. (16,8) hidden and unexplored (Seek lifts radius 1
## around the slip cell, cols 13..15) -> not seen -> ambush. Mutation: `d < radius` -> (16,8) not blocked -> red.
static func _t_gate_radius() -> Dictionary:
	var near_seen := SituationModel.make("sit.0", "loot", 16, 8, 1, false)
	near_seen["revealed"] = true
	var e := _blocked_error(_trap_walk({}, [[16, 8]], [near_seen]))
	if e != "":
		return _fail("revealed at 2: " + e)
	var far_seen := SituationModel.make("sit.0", "loot", 17, 8, 1, false)
	far_seen["revealed"] = true
	if _ambushes(_trap_walk({}, [[17, 8]], [far_seen])["em"]).size() != 1:
		return _fail("a revealed situation at 3 must not block")
	var near_hidden := SituationModel.make("sit.0", "loot", 16, 8, 1, false)
	if _ambushes(_trap_walk({"unexplored": ["16,8"]}, [[16, 8]], [near_hidden])["em"]).size() != 1:
		return _fail("a hidden, unexplored situation at 2 must not block")
	return {"ok": true}


## D-94. Same layout as the radius test: slip cell (14,6), situation at (16,8), Chebyshev max(2,2) = 2 <= R 2. The cell is explored
## either way. HIDDEN (not revealed) -> does not block -> one ambush. REVEALED -> blocks -> plain slip.
## Mutation: count `explored.has(cell)` as seen again in spring_trap -> the hidden case is blocked -> red (run 2026-12-09).
static func _t_gate_revealed_only() -> Dictionary:
	var hidden := SituationModel.make("sit.0", "loot", 16, 8, 1, false)
	var w := _trap_walk({}, [[16, 8]], [hidden])
	if not (w["em"]["explored_cells"] as Dictionary).has("16,8"):
		return _fail("fixture: (16,8) must be explored")
	if _ambushes(w["em"]).size() != 1:
		return _fail("a hidden situation on an explored cell at 2 must not block, got %s" % [w["em"]["situations"]])
	var shown := SituationModel.make("sit.0", "loot", 16, 8, 1, false)
	shown["revealed"] = true
	var e := _blocked_error(_trap_walk({}, [[16, 8]], [shown]))
	return {"ok": e == "", "error": "a revealed situation at 2 must block: " + e}


## D-94. A PASSED, unresolved situation sits on the slip cell (14,6). The ambush still fires there. The arrival check skips the
## passed node (it is not the target), so it queues the ambush; the passed node stays passed. Radius excludes the slip cell itself.
## Mutation: drop `not passed` from on_cell_blocks in spring_trap -> no ambush -> red.
static func _t_passed_on_slip_cell() -> Dictionary:
	var passed := SituationModel.make("sit.0", "omen", 14, 6, 1, false)
	passed["revealed"] = true
	passed["passed"] = true
	var em: Dictionary = _trap_walk({}, [], [passed])["em"]
	var amb := _ambushes(em)
	if amb.size() != 1 or str(amb[0]["pos"]) != str({"col": 14, "row": 6}):
		return _fail("an ambush must fire on the slip cell over a passed situation: %s" % [em["situations"]])
	if str(em.get("pending_situation_id", "")) != str(amb[0]["id"]):
		return _fail("the ambush, not the passed node, must be queued: pending '%s'" % em.get("pending_situation_id", ""))
	var node := _by_id(em["situations"], "sit.0")
	if not bool(node["passed"]) or bool(node["resolved"]):
		return _fail("the passed node must stay as it is: %s" % [node])
	return {"ok": true}


## D-95. Same layout as the radius test: slip cell (14,6), situation at (16,8), Chebyshev max(2,2) = 2 <= R 2, revealed.
## Not passed -> blocks (plain slip). Passed -> does not block -> one ambush on the slip cell.
## Mutation: drop `not passed` from the radius term in spring_trap -> the passed case is blocked -> red.
static func _t_passed_in_radius() -> Dictionary:
	var open := SituationModel.make("sit.0", "loot", 16, 8, 1, false)
	open["revealed"] = true
	var e := _blocked_error(_trap_walk({}, [[16, 8]], [open]))
	if e != "":
		return _fail("a revealed, not passed situation at 2 must block: " + e)
	var passed := SituationModel.make("sit.0", "loot", 16, 8, 1, false)
	passed["revealed"] = true
	passed["passed"] = true
	var amb := _ambushes(_trap_walk({}, [[16, 8]], [passed])["em"])
	return {"ok": amb.size() == 1, "error": "a revealed PASSED situation at 2 must not block, ambushes %d" % amb.size()}


# TEMPORARY (V2-STAGE-010, remove with the debug.hazard.* commands, D-94).
## Row 5, cols 0..9, plus the pocket (5,6). Party (4,5). By hand, a cell needs a legal step and a legal side cell.
## Heading east: heading cell (5,5), step direction (1,0), sides (5,6) walkable and (5,4) not -> qualifies. Id haz.0.
## Heading west: heading cell (3,5), sides (3,4) and (3,6) both not walkable -> skipped. Next in (col,row) order: (5,5) qualifies.
## No pocket: no cell has a side -> "no_free_cell" and no hazard added.
## Mutation: drop the has_side check -> heading west places at (3,5), not (5,5) -> red.
static func _t_debug_place_trap() -> Dictionary:
	var cells: Array = [[5, 6]]
	for c in 10:
		cells.append([c, ROW])
	var terrain := {"bounds": {"w": 10, "h": 8}, "plateaus": [{"col": 0, "row": 0, "w": 10, "h": 8, "cells": cells}], "bridges": [], "islands": []}
	var cfg := {"placement": {"min_between_same": 0, "min_between_other": 0}}
	for case: Array in [[3, 5, 5], [5, 3, 5]]:
		var em := {"width": 10, "height": 8, "terrain": terrain.duplicate(true), "party_pos": {"col": 4, "row": ROW},
			"last_traveled_origin": {"col": case[0], "row": ROW}, "hidden_hazards": [], "known_hazards": [], "situations": []}
		var err: Array = []
		var id := Hazards.debug_place_trap(em, cfg, err)
		var h := _by_id(em["hidden_hazards"], id)
		if id != "haz.0" or str(h.get("type", "")) != "unstable" or not bool(h.get("trapped", false)) or int(h["col"]) != case[2] or int(h["row"]) != ROW:
			return _fail("origin col %d: want trapped unstable haz.0 at (%d,5), got %s %s %s" % [case[0], case[2], id, h, err])
	# Heading cell and first qualifying neighbour differ. Pockets (5,6) and (3,6). Party (4,5), heading east (origin col 3).
	# By hand: neighbours run (col,row) order. (3,5) comes first: step (-1,0), side (3,6) walkable -> qualifies. Heading cell
	# (5,5): step (1,0), side (5,6) walkable -> qualifies. The heading cell is tried first -> (5,5). Inverted sign -> (3,5).
	# Mutation: invert the heading sign in debug_place_trap -> (3,5) -> red.
	var two := cells.duplicate()
	two.append([3, 6])
	var em2 := {"width": 10, "height": 8, "terrain": {"bounds": {"w": 10, "h": 8}, "plateaus": [{"col": 0, "row": 0, "w": 10, "h": 8, "cells": two}], "bridges": [], "islands": []},
		"party_pos": {"col": 4, "row": ROW}, "last_traveled_origin": {"col": 3, "row": ROW}, "hidden_hazards": [], "known_hazards": [], "situations": []}
	var h2 := _by_id(em2["hidden_hazards"], Hazards.debug_place_trap(em2, cfg, []))
	if int(h2.get("col", -1)) != 5 or int(h2.get("row", -1)) != ROW:
		return _fail("heading east with two qualifying cells: want the heading cell (5,5), got %s" % [h2])
	var bare := {"width": 10, "height": 8, "terrain": {"bounds": {"w": 10, "h": 8}, "plateaus": [{"col": 0, "row": 0, "w": 10, "h": 8,
		"cells": cells.slice(1)}], "bridges": [], "islands": []}, "party_pos": {"col": 4, "row": ROW}, "hidden_hazards": [], "known_hazards": [], "situations": []}
	var err2: Array = []
	if Hazards.debug_place_trap(bare, cfg, err2) != "" or err2 != ["no_free_cell"] or not (bare["hidden_hazards"] as Array).is_empty():
		return _fail("a corridor with no side cell must refuse with no_free_cell: %s" % [err2])
	if Hazards.ambush_allowed("realm.prologue", 1, 3) or Hazards.ambush_allowed("realm.01", 0, 0) \
			or not Hazards.ambush_allowed("realm.01", 0, 1) or not Hazards.ambush_allowed("realm.01", 1, 0):
		return _fail("ambush_allowed: prologue and (run 0, stage 0) gated, all else allowed")
	return {"ok": true}


# TEMPORARY (V2-STAGE-010, remove with the debug.hazard.* commands, D-94). Through FlowRuntime.dispatch, the real path.
## Gated stage (run 0, stage 0): denied with reason ambush_gated and a message, nothing placed. Allowed stage: a trapped unstable
## hazard appears next to the party at (14,6). By hand: (15,6) is the first qualifying cell (the other free neighbour (13,5) and (15,5)
## have no legal side cell; (14,5) holds haz.0). Mutation: drop the ambush_allowed check in handle_hazard_trap -> placed -> red.
static func _t_debug_trap_command() -> Dictionary:
	for gated in [true, false]:
		var w := _trap_walk({"run_index": 0 if gated else 1, "stage": 0}, [[15, ROW + 1]])
		var rt: FlowRuntime = w["runtime"]
		var em: Dictionary = w["em"]
		var before := (em["hidden_hazards"] as Array).size()
		rt.logger.set_level("info")
		var from := rt.logger.get_logs().size()
		rt.dispatch({"type": "debug.hazard.trap"})
		var logs: Array = rt.logger.get_logs().slice(from)
		var types: Array = logs.map(func(e: Dictionary) -> String: return str(e["type"]))
		var now: Array = RealmService.selected_stage(rt.flow_ctx)["explore_map"]["hidden_hazards"]
		if gated:
			var denied: Array = logs.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "debug.hazard.trap.denied")
			if denied.size() != 1 or str(denied[0]["data"].get("reason", "")) != "ambush_gated" or str(denied[0]["data"].get("message", "")) == "" or now.size() != before:
				return _fail("gated stage must deny with a message and place nothing: %s, hazards %d -> %d" % [types, before, now.size()])
		else:
			var placed := now.filter(func(h: Dictionary) -> bool: return h["id"] != "haz.0")
			if not types.has("debug.hazard.trap") or placed.size() != 1 or not bool(placed[0]["trapped"]) or str(placed[0]["type"]) != "unstable":
				return _fail("allowed stage must place one trapped unstable hazard: %s, %s" % [types, now])
			var party: Dictionary = em["party_pos"]
			if maxi(absi(int(placed[0]["col"]) - int(party["col"])), absi(int(placed[0]["row"]) - int(party["row"]))) != 1:
				return _fail("the hazard must be adjacent to the party %s: %s" % [party, placed[0]])
	return {"ok": true}


## Real setup through stage.engage_situation. Config: 3 enemies (base count 3, group vale_patrol_md has 3 spawns).
## By hand: a plain combat situation fights 3; the ambush fights round(3 x 0.7) = round(2.1) = 2. Counts 1, 2, 4 give 1, 1, 3.
## Mutation: drop the ambush branch in EncounterSetupService -> 3 enemies -> red.
static func _t_ambush_size() -> Dictionary:
	var hz := {"trap": {"ambush_size_share": 0.7}}
	for c: Array in [[1, 1], [2, 1], [3, 2], [4, 3]]:
		if EncounterSetupService.ambush_enemy_count(c[0], hz) != c[1]:
			return _fail("ambush count of %d must be %d" % [c[0], c[1]])
	if EncounterSetupService.ambush_enemy_count(3, {}) != 3:
		return _fail("no share in config keeps the count")
	for c: Array in [[false, 3], [true, 2]]:
		var got := _fight_enemies(c[0])
		if got != int(c[1]):
			return _fail("ambush %s: %d enemies, want %d" % [c[0], got, c[1]])
	return {"ok": true}


static func _fight_enemies(ambush: bool) -> int:
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var rt := FlowRuntime.new(logger, ConfigService.new(), TestSaveHarness.fresh_save_path("hazard_trap_fight.json", "hazard_effects"))
	rt.boot()
	var spawn: Dictionary = rt.config_service._balance["data"]["combat"]["enemy_spawn_config"]
	spawn["base_count_by_completion_index"] = {"0": 3, "1": 3, "2": 3}
	spawn["group_by_completion_index"] = {"0": "group.vale_patrol_md", "1": "group.vale_patrol_md", "2": "group.vale_patrol_md"}
	var ctx: FlowContext = rt.flow_ctx
	ctx.save_data["sanctum"] = StageHazardEffectsTests._roster(0, 70)
	ctx.realm_id = "realm.01"
	RealmService.get_or_create("realm.01", ctx, 0)
	ctx.stage_id = "stage.0"
	var stage := RealmService.selected_stage(ctx)
	var sit := SituationModel.make("ambush.0.1", SituationModel.TYPE_COMBAT, 1, 1, 7, false)
	sit["revealed"] = true
	sit["ambush"] = ambush
	(stage["explore_map"]["situations"] as Array).append(sit)
	RealmService.write_stage_back(ctx, stage)
	rt.dispatch({"type": "stage.engage_situation", "situation_id": "ambush.0.1"})
	if ctx.encounter_ctx == null or ctx.encounter_id != "realm.01.stage.0.ambush.0.1":
		return -1
	return ctx.encounter_ctx.actors.filter(func(a: Dictionary) -> bool: return str(a.get("faction", "")) == "enemy").size()


# F2: row 5 plus pockets (14,6) and (15,4). Target B = objective omen at (15,4): weight 1.6 beats A (omen, intel 0.9) at (14,6),
# and the only 3-step route from (12,5) is 13,5 -> 14,5 -> 15,4 (the corner (15,5) is walkable, (14,4) is not). So the party
# steps on the hazard at (14,5); its only side cell is (14,6), where A sits.
static func _f2(a_revealed: bool, trapped: bool, opt: Dictionary = {}) -> Dictionary:
	var a := SituationModel.make("sit.0", "omen", 14, 6, 1, false)
	a["revealed"] = a_revealed
	var b := SituationModel.make("sit.1", "omen", 15, 4, 2, true, -1)
	b["revealed"] = true
	if not a_revealed:
		opt["unexplored"] = ["14,6"]
	return _walk([_hz("haz.0", "unstable", 14, ROW, trapped)], [[14, 6], [15, 4]], [a, b], opt)


## REGRESSION (D-88 option A): a slip that lands ON a situation always engages it, revealed before the Advance or hidden
## (the fog lift explores the slip cell and the end sweep reveals it). Mutation: skip the end-of-Advance reveal sweep -> the
## hidden case stays hidden and pending stays "" -> red.
static func _t_slip_onto_situation() -> Dictionary:
	for revealed in [true, false]:
		var em: Dictionary = _f2(revealed, false)["em"]
		var path: Array = (em["last_traveled_path"] as Array).map(func(c: Dictionary) -> String: return "%d,%d" % [c["col"], c["row"]])
		if not path.has("14,5"):
			return _fail("fixture (revealed %s): the walk avoided the hazard: %s" % [revealed, path])
		if str(em["party_pos"]) != str({"col": 14, "row": 6}) or str(em.get("pending_situation_id", "")) != "sit.0":
			return _fail("revealed %s: slip onto sit.0 must engage it; pos %s pending '%s'" % [revealed, em["party_pos"], em.get("pending_situation_id", "")])
		if not bool(_by_id(em["situations"], "sit.0")["revealed"]):
			return _fail("revealed %s: sit.0 must end revealed" % revealed)
	return {"ok": true}


## Trapped hazard, situation A on the slip cell, radius -1 (the radius gate is off, so only the on-cell rule can block): no
## ambush on top of A, A is engaged, the trap is spent. Mutation: drop the `d == 0` term -> an ambush on A's cell -> red.
static func _t_trap_sit_on_cell() -> Dictionary:
	var em: Dictionary = _f2(true, true, {"trap": {"ambush_gate_situation_radius": -1}})["em"]
	if not _ambushes(em).is_empty():
		return _fail("no ambush on a situation cell, got %s" % [_ambushes(em)])
	if str(em.get("pending_situation_id", "")) != "sit.0":
		return _fail("the situation on the slip cell must be engaged, pending '%s'" % em.get("pending_situation_id", ""))
	if bool(_by_id(em["hidden_hazards"], "haz.0").get("trapped", true)):
		return _fail("the trap is spent")
	return {"ok": true}


# ---- reveal and snapshot ----

## Pinned look (StageHazardRevealTests._cfg): one edge Echo, attention 0.20, willingness 0 -> A = 0.20. Jitter 0, distance 1.
## By hand: plain unstable conceal 0.25 > 0.20 -> missed; trapped conceal 0.15 <= 0.20 -> noticed. Binding, burning and a
## trapped:false unstable give the same result with and without the trap block (distances 1..3, seeds 1..20).
## Mutation: drop the trapped override -> the trapped hazard is missed -> red.
static func _t_conceal() -> Dictionary:
	var cfg := StageHazardRevealTests._cfg()
	cfg["conceal"]["unstable"] = 0.25
	cfg["look"]["jitter"] = 0.0
	cfg["trap"]["conceal"] = 0.15
	var party := [StageHazardRevealTests._echo("e1")]
	if StageHazardRevealTests._noticed(_hz("haz.0", "unstable", 5, 5), 1, party, cfg):
		return _fail("plain unstable (0.25) must be missed by A 0.20")
	if not StageHazardRevealTests._noticed(_hz("haz.0", "unstable", 5, 5, true), 1, party, cfg):
		return _fail("trapped unstable (0.15) must be noticed by A 0.20")
	var off: Dictionary = StageHazardRevealTests._cfg()
	var on: Dictionary = off.duplicate(true)
	off.erase("trap")
	var plain_false := _hz("haz.2", "unstable", 5, 5)
	plain_false["trapped"] = false
	for h: Dictionary in [_hz("haz.1", "binding", 5, 5), _hz("haz.1", "burning", 5, 5), plain_false]:
		for d in range(1, 4):
			for s in range(1, 21):
				if StageHazardRevealTests._noticed(h, d, party, on, s) != StageHazardRevealTests._noticed(h, d, party, off, s):
					return _fail("%s d %d seed %d: the trap block changed a non-trapped look" % [h, d, s])
	return {"ok": true}


## A trapped hazard that is noticed (not triggered) adds no `trapped` key to the known record or the snapshot; the noticed
## beat says false; the snapshot JSON never holds "trapped":true. Mutation: copy `trapped` into the known record at notice
## -> red.
static func _t_no_leak() -> Dictionary:
	var cfg := StageHazardRevealTests._cfg()
	cfg["look"]["jitter"] = 0.0
	cfg["trap"]["conceal"] = 0.0
	var em := StageHazardEffectsTests._map([_hz("haz.0", "unstable", 5, 5, true), _hz("haz.1", "unstable", 20, 5, true)])
	if Hazards.reveal_step(em, 1, {"col": 4, "row": 5}, 1, [StageHazardRevealTests._echo("e1")], {"stop_willingness": 0.0}, cfg, 1, 0) != 1:
		return _fail("fixture: the near trapped hazard must be noticed")
	var keys: Array = (em["known_hazards"][0] as Dictionary).keys()
	keys.sort()
	if keys != ["col", "id", "row", "triggered", "type"]:
		return _fail("the known record of a noticed trap must not carry trapped: %s" % [keys])
	var known := StageExploreSnapshotBuilder._project_known_hazards(em)
	var beats := StageExploreSnapshotBuilder._project_hazard_beats(em)
	if (known[0] as Dictionary).has("trapped") or bool(beats[0]["trapped"]):
		return _fail("snapshot leak: known %s beats %s" % [known, beats])
	var w := _walk([_hz("haz.0", "unstable", 25, 8, true)], [[25, 8]])
	var snap_text := JSON.stringify(StageExploreSnapshotBuilder.build(w["runtime"].flow_ctx, 1))
	if JSON.stringify(known).contains("\"trapped\":true") or JSON.stringify(beats).contains("\"trapped\":true") or snap_text.contains("\"trapped\":true"):
		return _fail("a snapshot carried trapped true before any trigger")
	return {"ok": true}
