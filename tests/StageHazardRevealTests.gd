# res://tests/StageHazardRevealTests.gd
# V2-STAGE-010 step B3: the perception look, the known list and the beats.
# Suite: `hazard_reveal`. Filter: `tests =hazard_reveal`.
# Attention weights 0.45/0.35/0.20 come from the shipped balance. pin_look pins every look number (D-74 formula):
# conceal burning 0.00, binding 0.10, unstable 0.15; distance step 0.10; jitter 0.04; buff 2.0; max_notice_share 1.0.
# These are the old pins minus the old base 0.10, so at stop_willingness 0 every A - D is the same as before D-74.

class_name StageHazardRevealTests
extends RefCounted

const Perception := preload("res://core/movement/StageHazardPerception.gd")
const HazardService := preload("res://core/realms/StageHazardService.gd")
const Exposure := preload("res://core/movement/StageExposureMap.gd")


static func register(runner: CoreTestRunner) -> void:
	var t := StageHazardRevealTests
	runner.register_test("hazard_reveal/look_pure_same_inputs_same_result", Callable(t, "_t_pure"))
	runner.register_test("hazard_reveal/jitter_never_rerolled", Callable(t, "_t_jitter"))
	runner.register_test("hazard_reveal/distance_raises_difficulty", Callable(t, "_t_distance"))
	runner.register_test("hazard_reveal/type_conceal_order", Callable(t, "_t_conceal"))
	runner.register_test("hazard_reveal/sight_echo_adds", Callable(t, "_t_sight"))
	runner.register_test("hazard_reveal/skeptic_vector_adds", Callable(t, "_t_skeptic"))
	runner.register_test("hazard_reveal/stat_int_agi_adds", Callable(t, "_t_stat"))
	runner.register_test("hazard_reveal/calm_echo_adds_more_attention_than_afraid_echo", Callable(t, "_t_calm_attention"))
	runner.register_test("hazard_reveal/calm_helper_is_one_minus_afraid", Callable(t, "_t_calm_helper"))
	runner.register_test("hazard_reveal/scout_radius3_vs_seek_radius1_looks", Callable(t, "_t_radius"))
	runner.register_test("hazard_reveal/known_list_written_sorted_no_dup", Callable(t, "_t_sorted"))
	runner.register_test("hazard_reveal/known_triggered_false_on_notice", Callable(t, "_t_triggered"))
	runner.register_test("hazard_reveal/beat_step_index_0_origin_lift", Callable(t, "_t_origin_beat"))
	runner.register_test("hazard_reveal/beats_reset_each_advance", Callable(t, "_t_beats_reset"))
	runner.register_test("hazard_reveal/named_echo_is_argmax", Callable(t, "_t_named"))
	runner.register_test("hazard_reveal/reprice_only_when_new", Callable(t, "_t_reprice"))
	runner.register_test("hazard_reveal/hidden_never_in_known_until_noticed", Callable(t, "_t_hidden"))
	runner.register_test("hazard_reveal/reach_uses_chebyshev_distance", Callable(t, "_t_chebyshev"))
	runner.register_test("hazard_reveal/approach_gets_looks_at_3_2_1", Callable(t, "_t_approach"))
	runner.register_test("hazard_reveal/walk_noticed_hazard_changes_price", Callable(t, "_t_walk_price"))
	runner.register_test("hazard_reveal/precise_intel_bias_not_used", Callable(t, "_t_no_bias"))
	runner.register_test("hazard_reveal/with_without_hazard_bc_equal", Callable(t, "_t_bc_equal"))
	runner.register_test("hazard_reveal/debug_reveal_all_copies_hidden_untriggered", Callable(t, "_t_debug_reveal"))
	runner.register_test("hazard_reveal/debug_place_next_id_and_refusals", Callable(t, "_t_debug_place"))
	runner.register_test("hazard_reveal/d74_buff_multiplies_attention", Callable(t, "_t_d74_formula"))
	runner.register_test("hazard_reveal/d74_zero_attention_notices_nothing", Callable(t, "_t_d74_zero"))
	runner.register_test("hazard_reveal/d74_stealth_roll_caps_notice", Callable(t, "_t_d74_stealth"))
	runner.register_test("hazard_reveal/d74_stealth_stream_is_new", Callable(t, "_t_d74_stream"))


static func _fail(m: String) -> Dictionary:
	return {"ok": false, "error": m}


## Formula tests pin every look number, so tuning balance.json never moves them. max_notice_share 1.0 turns the
## stealth cap off; a test that needs the cap sets it again after this call.
static func pin_look(hazards_cfg: Dictionary) -> void:
	hazards_cfg["conceal"] = {"unstable": 0.15, "binding": 0.10, "burning": 0.00}
	if not hazards_cfg.get("look", null) is Dictionary:
		hazards_cfg["look"] = {}
	var look: Dictionary = hazards_cfg["look"]
	look["distance_step"] = 0.10
	look["jitter"] = 0.04
	look["perception_buff"] = 2.0
	look["max_notice_share"] = 1.0


static func _cfg() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return {}
	var cfg := ConfigService.get_stage_hazards_cfg(cs)
	pin_look(cfg)
	cfg["stop_short"] = (ConfigService.get_balance_data(cs).get("actor", {}) as Dictionary).get("stop_short", {})
	return cfg


# An Echo entry for `look`. Defaults: edge family (no observe), no vector, stats 10/10 (stat 0), lean 0 (calm 1): attention 0.20.
static func _echo(id: String, family: String = "edge", vector: String = "", intv: int = 10, agi: int = 10, lean: float = 0.0) -> Dictionary:
	return {"id": id, "family": family, "dominant_vector": vector, "judgment": 1.0, "int": intv, "agi": agi, "lean": lean}


static func _hz(id: String, type: String, col: int, row: int) -> Dictionary:
	return {"id": id, "type": type, "col": col, "row": row}


static func _noticed(h: Dictionary, d: int, party: Array, cfg: Dictionary, seed_v: int = 1, sw: float = 0.0) -> bool:
	return bool(Perception.look(h, d, party, {"stop_willingness": sw}, cfg, seed_v, 0)["noticed"])


static func _t_pure() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var party := [_echo("e1", "edge", "", 10, 10, -0.25), _echo("e2")]
	var before := var_to_str(party)
	var h := _hz("haz.3", "unstable", 5, 5)
	for seed_v in range(1, 30):
		var first := Perception.look(h, 1, party, {"stop_willingness": 0.3}, cfg, seed_v, 2)
		if first != Perception.look(h, 1, party, {"stop_willingness": 0.3}, cfg, seed_v, 2):
			return _fail("same inputs gave two results at seed %d" % seed_v)
	if var_to_str(party) != before:
		return _fail("look changed its party input")
	return {"ok": true}


static func _t_jitter() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	# Attention 0.15 (calm 0.75 x 0.20): A = 0.15 x (1 + 2.0 x 0) = 0.15 = unstable difficulty at distance 1.
	# So noticed exactly when the jitter is not negative. The stream path and the range are pinned here.
	var party := [_echo("e1", "edge", "", 10, 10, -0.25)]
	var h := _hz("haz.7", "unstable", 5, 5)
	var seen := 0
	for seed_v in range(1, 40):
		var j := CampaignSeed.get_rng_from(seed_v, "stage.3.explore.hazard.7.look.1").randf_range(-0.04, 0.04)
		var got := bool(Perception.look(h, 1, party, {"stop_willingness": 0.0}, cfg, seed_v, 3)["noticed"])
		if got != (j >= 0.0):
			return _fail("seed %d: noticed %s but the pinned stream gives jitter %f" % [seed_v, got, j])
		seen += 1 if got else 0
	return {"ok": true} if seen > 0 and seen < 39 else _fail("jitter never changed the outcome over 39 seeds (%d noticed)" % seen)


static func _t_distance() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	# Attention 0.20: A = 0.20, jitter +-0.04. Unstable difficulty: 0.15 at d1, 0.25 at d2, 0.35 at d3.
	var party := [_echo("e1")]
	var h := _hz("haz.0", "unstable", 5, 5)
	for seed_v in range(1, 30):
		if not _noticed(h, 1, party, cfg, seed_v):
			return _fail("distance 1 must always be noticed (seed %d)" % seed_v)
		for d in [2, 3]:
			if _noticed(h, d, party, cfg, seed_v):
				return _fail("distance %d must never be noticed (seed %d)" % [d, seed_v])
	# Through the service, hazards off the entry row. From (10,5): (11,6) is Chebyshev 1 (Manhattan 2), (12,7) is 2 (Manhattan 4).
	for seed_v in range(1, 30):
		for c: Array in [[11, 6, 1], [12, 7, 0]]:
			var em := {"hidden_hazards": [_hz("haz.0", "unstable", int(c[0]), int(c[1]))], "known_hazards": []}
			var n := HazardService.reveal_step(em, 3, {"col": 10, "row": 5}, 1, party, {"stop_willingness": 0.0}, cfg, seed_v, 0)
			if n != int(c[2]):
				return _fail("hazard at %d,%d: want %d noticed, got %d (seed %d)" % [c[0], c[1], c[2], n, seed_v])
	return {"ok": true}


static func _t_conceal() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	# Attention 0.125 (calm 0.625): A = 0.125 at distance 1. Difficulty burning 0.00, binding 0.10, unstable 0.15.
	var party := [_echo("e1", "edge", "", 10, 10, -0.375)]
	var counts := {"burning": 0, "binding": 0, "unstable": 0}
	for seed_v in range(1, 201):
		for type: String in counts:
			if _noticed(_hz("haz.0", type, 5, 5), 1, party, cfg, seed_v):
				counts[type] += 1
	if counts["burning"] != 200 or not (counts["binding"] > counts["unstable"]) or counts["unstable"] >= 200:
		return _fail("conceal order must be burning > binding > unstable noticed, got %s" % counts)
	return {"ok": true}


static func _attention(echo: Dictionary) -> float:
	return Perception.attention(echo, _cfg())


static func _close(got: float, want: float, what: String) -> String:
	return "" if is_equal_approx(got, want) else "%s: want %s, got %s" % [what, want, got]


static func _t_sight() -> Dictionary:
	# Sight observe 0.8 at judgment 1: 0.45 x 0.8 + 0 + 0.20 = 0.56. Anchor observe 0.2: 0.09 + 0.20 = 0.29.
	var e := _close(_attention(_echo("a", "sight")), 0.56, "sight")
	if e == "":
		e = _close(_attention(_echo("b", "anchor")), 0.29, "anchor")
	return {"ok": true} if e == "" else _fail(e)


static func _t_skeptic() -> Dictionary:
	# Edge observe 0, skeptic vector observe 0.6: 0.45 x 0.6 + 0.20 = 0.47. No vector: 0.20.
	var e := _close(_attention(_echo("a", "edge", "skeptic")), 0.47, "skeptic")
	if e == "":
		e = _close(_attention(_echo("b", "edge", "")), 0.20, "no vector")
	return {"ok": true} if e == "" else _fail(e)


static func _t_stat() -> Dictionary:
	# stat = (0.6 int + 0.4 agi - 10) / 30. 10/10 gives 0, 25/25 gives 0.5, 40/40 gives 1. Plus calm 0.20.
	var cases := [[10, 10, 0.20], [25, 25, 0.375], [40, 40, 0.55], [10, 40, 0.2 + 0.35 * (6.0 + 16.0 - 10.0) / 30.0]]
	for c: Array in cases:
		var e := _close(_attention(_echo("a", "edge", "", int(c[0]), int(c[1]))), float(c[2]), "int %s agi %s" % [c[0], c[1]])
		if e != "":
			return _fail(e)
	return {"ok": true}


static func _t_calm_attention() -> Dictionary:
	# Lean part only (edge, stat 0): hollow lean -1.0 adds 0, pressed -0.75 adds 0.05, grounded 0.0 adds 0.20.
	for c: Array in [[-1.0, 0.0], [-0.75, 0.05], [0.0, 0.20]]:
		var e := _close(_attention(_echo("a", "edge", "", 10, 10, float(c[0]))), float(c[1]), "lean %s" % c[0])
		if e != "":
			return _fail(e)
	return {"ok": true}


static func _t_calm_helper() -> Dictionary:
	for lean_v: float in [-1.0, -0.5, 0.0, 0.7]:
		if not is_equal_approx(EmotionStatusLean.calm(lean_v), 1.0 - EmotionStatusLean.afraid(lean_v)):
			return _fail("calm(%s) is not 1 - afraid" % lean_v)
	var cs := ConfigService.new()
	if not cs.load_balance():
		return _fail("could not load production balance.json")
	var movement: Dictionary = ((ConfigService.get_balance_data(cs).get("combat", {}) as Dictionary).get("movement", {})) as Dictionary
	var table := EmotionStatusLean.table_of(movement)
	var want := {"hollow": 0.0, "fraying": 0.05, "strained": 0.10, "pressed": 0.25, "burdened": 0.45,
		"hesitant": 0.75, "uncertain": 0.90, "grounded": 1.0, "whole": 1.0, "radiant": 1.0}
	for status: String in want:
		var got := EmotionStatusLean.calm(EmotionStatusLean.lean(status, table))
		if not is_equal_approx(got, float(want[status])):
			return _fail("calm of %s: want %s, got %s" % [status, want[status], got])
	return {"ok": true}


# Strong party (attention 0.35, A = 0.35): burning difficulty 0.00/0.10/0.20 at d1..3, so every one is noticed.
static func _strong() -> Array:
	return [_echo("e1", "edge", "", 40, 40, -1.0)]


static func _row_map(ids: Array) -> Dictionary:
	# Hazard i sits on the diagonal at (11+i, 6+i): Chebyshev distance i+1 from (10,5), Manhattan 2(i+1).
	var hidden: Array = []
	for i in ids.size():
		hidden.append(_hz(str(ids[i]), "burning", 11 + i, 6 + i))
	return {"hidden_hazards": hidden, "known_hazards": []}


static func _reveal(em: Dictionary, reach: int, step: int, party: Array, cfg: Dictionary, entered: Dictionary = {"col": 10, "row": 5}) -> int:
	return HazardService.reveal_step(em, reach, entered, step, party, {"stop_willingness": 0.0}, cfg, 1, 0)


static func _t_radius() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	# Pinned reaches: Scout 3, Seek 1. Off-row hazards: Manhattan distance would give 1, 0 and 0 looks.
	for pair: Array in [[3, 3], [1, 1], [0, 0]]:
		var n := _reveal(_row_map(["haz.0", "haz.1", "haz.2"]), int(pair[0]), 1, _strong(), cfg)
		if n != int(pair[1]):
			return _fail("reach %d must give %d looks, got %d" % [pair[0], pair[1], n])
	return {"ok": true}


static func _t_sorted() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var em := _row_map(["haz.10", "haz.2", "haz.1"])
	em["known_hazards"] = [{"id": "haz.2", "type": "burning", "col": 12, "row": 5, "triggered": true}]
	var n := _reveal(em, 3, 1, _strong(), cfg)
	var ids: Array = []
	for k: Dictionary in em["known_hazards"]:
		ids.append(k["id"])
	if n != 2 or ids != ["haz.1", "haz.2", "haz.10"]:
		return _fail("known must be sorted by index with no duplicate; got %s (new %d)" % [ids, n])
	if _reveal(em, 3, 2, _strong(), cfg) != 0 or (em["known_hazards"] as Array).size() != 3:
		return _fail("a second look at known hazards must add nothing")
	var old: Dictionary = (em["known_hazards"] as Array)[1]
	return {"ok": true} if bool(old["triggered"]) else _fail("an existing known entry must be kept as it was")


static func _t_triggered() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var em := _row_map(["haz.0", "haz.1"])
	_reveal(em, 3, 4, _strong(), cfg)
	var known: Array = em["known_hazards"]
	if known.size() != 2 or (em["hidden_hazards"] as Array).size() != 2:
		return _fail("two noticed; hidden list must stay whole")
	for k: Dictionary in known:
		if not (k["triggered"] is bool) or bool(k["triggered"]):
			return _fail("a noticed hazard must hold triggered false (bool)")
		if k.keys().size() != 5:
			return _fail("known entry must be {id, type, col, row, triggered}, got %s" % k.keys())
	var beat: Dictionary = (em["hazard_beats"] as Array)[0]
	if beat["mode"] != "noticed" or int(beat["step_index"]) != 4 or beat["echo_id"] != "e1" or beat["type"] != "burning":
		return _fail("beat must be noticed at step 4 for e1, got %s" % beat)
	return {"ok": true}


static func _hazard_runtime(directive: String) -> FlowRuntime:
	var runtime := TraversalModelTests._stance_runtime(directive, 0, 70)
	pin_look(runtime.config_service._balance["data"]["stages"]["hazards"])
	return runtime


static func _em(runtime: FlowRuntime) -> Dictionary:
	return runtime.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]


static func _t_origin_beat() -> Dictionary:
	if _cfg().is_empty():
		return _fail("could not load production balance.json")
	var runtime := _hazard_runtime("directive.scout_carefully")
	var em := _em(runtime)
	em["hidden_hazards"] = [_hz("haz.0", "burning", 2, 5)]
	em["explored_cells"] = {"29,10": true}
	var verdict := TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0)
	var beats: Array = TraversalModelTests._read_em(runtime, "hazard_beats")
	var known: Array = TraversalModelTests._read_em(runtime, "known_hazards")
	if verdict != "advanced" or beats.size() != 1 or known.size() != 1:
		return _fail("want one beat and one known hazard after the origin lift, got %s / %s / %s" % [verdict, beats, known])
	var b: Dictionary = beats[0]
	if int(b["step_index"]) != 0 or int(b["col"]) != 2 or int(b["row"]) != 5 or b["mode"] != "noticed":
		return _fail("the origin lift beat must be step_index 0, noticed, at 2,5; got %s" % b)
	return {"ok": true}


static func _t_beats_reset() -> Dictionary:
	var runtime := _hazard_runtime("directive.scout_carefully")
	_em(runtime)["hazard_beats"] = [{"stale": true}]
	var verdict := TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0)
	var beats: Array = TraversalModelTests._read_em(runtime, "hazard_beats")
	return {"ok": true} if verdict == "advanced" and beats.is_empty() else _fail("hazard_beats must reset to [] at the top of an Advance, got %s / %s" % [verdict, beats])


static func _t_named() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var h := _hz("haz.0", "burning", 11, 5)
	var party := [_echo("b"), _echo("a", "sight"), _echo("c", "anchor")]
	var got := Perception.look(h, 1, party, {"stop_willingness": 0.5}, cfg, 1, 0)
	if not got["noticed"] or got["named_echo_id"] != "a":
		return _fail("the sight Echo (attention 0.56) must be named, got %s" % got)
	for order: Array in [["e1", "e2"], ["e2", "e1"]]:
		var tie := Perception.look(h, 1, [_echo(order[0]), _echo(order[1])], {"stop_willingness": 0.5}, cfg, 1, 0)
		if tie["named_echo_id"] != "e1":
			return _fail("a tie must name the lowest id in order %s, got %s" % [order, tie])
	return {"ok": true}


static func _t_reprice() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var em := _row_map(["haz.0", "haz.1"])
	if _reveal(em, 1, 1, _strong(), cfg) != 1:
		return _fail("one new hazard in reach 1 must return 1")
	if _reveal(em, 1, 2, _strong(), cfg) != 0:
		return _fail("a hazard already known must return 0")
	if _reveal(em, 1, 3, _strong(), cfg, {"col": 0, "row": 0}) != 0:
		return _fail("no hazard in reach must return 0")
	# Empty party at distance 10: A = 0, unstable difficulty 1.05, so nothing is noticed.
	var far := {"hidden_hazards": [_hz("haz.0", "unstable", 20, 5)], "known_hazards": []}
	if HazardService.reveal_step(far, 10, {"col": 10, "row": 5}, 1, [], {"stop_willingness": 0.0}, cfg, 1, 0) != 0:
		return _fail("an unnoticed hazard must return 0")
	return {"ok": true}


static func _t_hidden() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var em := _row_map(["haz.0"])
	_reveal(em, 0, 1, _strong(), cfg)
	if not (em["known_hazards"] as Array).is_empty() or em.has("hazard_beats") and not (em["hazard_beats"] as Array).is_empty():
		return _fail("a hazard outside the reach must stay hidden")
	var far := {"hidden_hazards": [_hz("haz.0", "unstable", 20, 5)], "known_hazards": []}
	HazardService.reveal_step(far, 10, {"col": 10, "row": 5}, 1, [], {"stop_willingness": 0.0}, cfg, 1, 0)
	return {"ok": true} if (far["known_hazards"] as Array).is_empty() else _fail("a missed hazard must stay out of known_hazards")


static func _t_chebyshev() -> Dictionary:
	# From (10,5), reach 3: (13,8) is Chebyshev 3 (Manhattan 6), (13,9) is Chebyshev 4 (Manhattan 7), (10,5) is 0.
	var hidden := [_hz("haz.0", "unstable", 13, 8), _hz("haz.1", "unstable", 13, 9), _hz("haz.2", "unstable", 10, 5)]
	var got := HazardService.in_reach(hidden, {}, {"col": 10, "row": 5}, 3)
	if got.size() != 2 or int((got[0] as Array)[1]) != 3 or int((got[1] as Array)[1]) != 0:
		return _fail("want distances [3, 0] for haz.0 and haz.2, got %s" % [got.map(func(p: Array) -> Variant: return p[1])])
	if not HazardService.in_reach(hidden, {"haz.0": true, "haz.2": true}, {"col": 10, "row": 5}, 3).is_empty():
		return _fail("known hazards must be skipped")
	return {"ok": true}


static func _t_approach() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	# One unstable hazard at (11,7). The party walks (8,4) -> (9,5) -> (10,6): Chebyshev distances 3, 2, 1.
	# Attention 0.20, A = 0.20, jitter +-0.04. Unstable difficulty 0.35, 0.25, 0.15: never, never, always.
	var steps := [[8, 4], [9, 5], [10, 6]]
	var em := {"hidden_hazards": [_hz("haz.0", "unstable", 11, 7)], "known_hazards": []}
	var looks := 0
	var noticed: Array = []
	for i in steps.size():
		var at := {"col": int((steps[i] as Array)[0]), "row": int((steps[i] as Array)[1])}
		looks += HazardService.in_reach(em["hidden_hazards"], {}, at, 3).size()
		noticed.append(_reveal(em, 3, i + 1, [_echo("e1")], cfg, at))
	if looks != 3 or noticed != [0, 0, 1]:
		return _fail("want 3 looks and noticed [0, 0, 1], got %d / %s" % [looks, noticed])
	var beat: Dictionary = (em["hazard_beats"] as Array)[0]
	if int(beat["step_index"]) != 3 or (em["hazard_beats"] as Array).size() != 1:
		return _fail("one beat at step 3 expected, got %s" % [em["hazard_beats"]])
	# Seek reach 1 from the first two cells sees nothing at all.
	for c: Array in [[8, 4], [9, 5]]:
		if HazardService.in_reach(em["hidden_hazards"], {}, {"col": int(c[0]), "row": int(c[1])}, 1).size() != 0:
			return _fail("reach 1 must see no hazard at distance 2 or 3")
	return {"ok": true}


static func _t_walk_price() -> Dictionary:
	var runtime := _hazard_runtime("directive.scout_carefully")
	var cs: ConfigService = runtime.config_service
	var exposure_cfg := ConfigService.get_party_stance_cfg(cs).get("exposure", {}) as Dictionary
	var cats := ConfigService.get_situation_category_cfg(cs)
	var hcfg := ConfigService.get_stage_hazards_cfg(cs)
	var em := _em(runtime)
	em["hidden_hazards"] = [_hz("haz.0", "burning", 2, 5)]
	em["explored_cells"] = {"29,10": true}
	if Exposure.price_map(em, cats, exposure_cfg, hcfg).has("2,5"):
		return _fail("a hidden hazard must not be priced before the walk")
	TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0)
	var after := Exposure.price_map(em, cats, exposure_cfg, hcfg)
	# Pinned: burning peak 1.00 on its tile.
	return {"ok": true} if is_equal_approx(float(after.get("2,5", -1.0)), 1.0) else _fail("a noticed burning hazard must price 1.0 on its tile, got %s" % after.get("2,5"))


static func _t_no_bias() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var h := _hz("haz.0", "unstable", 5, 5)
	for seed_v in range(1, 30):
		for d in [1, 2, 3]:
			var plain := Perception.look(h, d, [_echo("e1")], {"stop_willingness": 0.3}, cfg, seed_v, 0)
			var biased := Perception.look(h, d, [_echo("e1")], {"stop_willingness": 0.3, "precise_intel_bias": 9}, cfg, seed_v, 0)
			if plain != biased:
				return _fail("precise_intel_bias changed a look (seed %d, d %d)" % [seed_v, d])
	var src := FileAccess.get_file_as_string("res://core/movement/StageHazardPerception.gd")
	return {"ok": true} if not src.contains("precise_intel_bias") else _fail("StageHazardPerception must not name precise_intel_bias")


static func _walk(runtime: FlowRuntime, advances: int) -> Array:
	var lines: Array = []
	for i in advances:
		var verdict := TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, i)
		lines.append(var_to_str([verdict, TraversalModelTests._read_em(runtime, "last_traveled_path"),
			TraversalModelTests._read_em(runtime, "last_stop"), TraversalModelTests._read_em(runtime, "travel_why")]))
	return lines


static func _t_bc_equal() -> Dictionary:
	for d in ["directive.scout_carefully", "directive.seek_signs"]:
		var plain := _hazard_runtime(d)
		var armed := _hazard_runtime(d)
		_em(armed)["hidden_hazards"] = [_hz("haz.0", "burning", 29, 0)]
		var a := _walk(plain, 2)
		var b := _walk(armed, 2)
		if a != b:
			return _fail("%s: a hazard off the route must not change path, stop or why:\n%s\n%s" % [d, a, b])
		if not (_em(armed)["known_hazards"] as Array).is_empty():
			return _fail("%s: the far hazard must stay unknown" % d)
	return {"ok": true}


# TEMPORARY (V2-STAGE-010 B4b, remove with the debug.hazard.* commands).
static func _t_debug_reveal() -> Dictionary:
	var m := {"hidden_hazards": [_hz("haz.1", "binding", 3, 3), _hz("haz.0", "burning", 1, 1)], "known_hazards": []}
	if HazardService.debug_reveal_all(m) != 2 or HazardService.debug_reveal_all(m) != 0:
		return _fail("reveal all must add 2 once, then 0")
	var known: Array = m["known_hazards"]
	if known[0]["id"] != "haz.0" or known[1]["id"] != "haz.1" or known[0]["triggered"] != false:
		return _fail("known list must be sorted with triggered false: %s" % str(known))
	var rows := HazardService.debug_list(m)
	return {"ok": true} if rows.size() == 2 and rows[0]["known"] == true else _fail("debug_list rows wrong: %s" % str(rows))


static func _t_debug_place() -> Dictionary:
	var m := {"width": 8, "height": 8, "hidden_hazards": [_hz("haz.4", "binding", 3, 3)], "known_hazards": []}
	var err: Array = []
	if HazardService.debug_place(m, "burning", 2, 2, err) != "haz.5":
		return _fail("next free id must be haz.5")
	for bad: Array in [["fire", 1, 1], ["burning", 99, 99], ["burning", 3, 3]]:
		var e: Array = []
		if HazardService.debug_place(m, bad[0], bad[1], bad[2], e) != "" or e.is_empty():
			return _fail("must refuse %s" % str(bad))
	return {"ok": true} if (m["hidden_hazards"] as Array).size() == 2 else _fail("refusals must not add a hazard")


# D-74 Set B numbers, pinned here so tuning balance.json never moves the hand arithmetic below.
static func _set_b_cfg() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return cfg
	cfg["conceal"] = {"unstable": 0.80, "binding": 0.65, "burning": 0.45}
	var look: Dictionary = cfg["look"]
	look["distance_step"] = 0.15
	look["jitter"] = 0.25
	look["perception_buff"] = 2.0
	return cfg


# One anchor Echo has attention 0.29 (see _t_sight), so party attention is 0.29.
# Scout, willingness 0.7: A = 0.29 x (1 + 2.0 x 0.7) = 0.696. Burning d1, D 0.45: chance (0.696 - 0.45 + 0.25) / 0.5 = 99%.
#   Jitter -0.25: 0.446 < 0.45, missed. Jitter 0 and +0.25: noticed.
# Seek, willingness 0.3: A = 0.29 x 1.6 = 0.464. Burning d1: (0.464 - 0.45 + 0.25) / 0.5 = 53%.
#   Binding d1 (D 0.65): 13%. Unstable d1 (D 0.80): 0.464 + 0.25 = 0.714 < 0.80, so 0%.
# Mutation: put back a flat base or an additive willingness term and A no longer equals 0.696 / 0.464.
static func _t_d74_formula() -> Dictionary:
	var cfg := _set_b_cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	var look: Dictionary = cfg["look"]
	var e := _close(Perception.ability_of(0.29, 0.7, look), 0.696, "Scout A")
	if e == "":
		e = _close(Perception.ability_of(0.29, 0.3, look), 0.464, "Seek A")
	if e != "":
		return _fail(e)
	for c: Array in [[-0.25, false], [0.0, true], [0.25, true]]:
		if Perception.beats(0.696, float(c[0]), 0.45) != bool(c[1]):
			return _fail("Scout vs burning d1 with jitter %s: want %s" % [c[0], c[1]])
	if Perception.beats(0.464, 0.25, 0.80) or not Perception.beats(0.464, 0.25, 0.65) or Perception.beats(0.464, -0.25, 0.45):
		return _fail("Seek cells: unstable d1 never, binding d1 at top jitter, burning d1 not at bottom jitter")
	# End to end through look: the jitter is the pinned stream value, so the outcome must match the hand formula.
	var party := [_echo("c", "anchor")]
	for seed_v in range(1, 40):
		for c: Array in [[0.7, "burning", 0.45], [0.3, "burning", 0.45], [0.3, "binding", 0.65], [0.3, "unstable", 0.80]]:
			var j := CampaignSeed.get_rng_from(seed_v, "stage.0.explore.hazard.0.look.1").randf_range(-0.25, 0.25)
			var want := Perception.ability_of(0.29, float(c[0]), look) + j >= float(c[2])
			if _noticed(_hz("haz.0", str(c[1]), 5, 5), 1, party, cfg, seed_v, float(c[0])) != want:
				return _fail("seed %d %s sw %s: look differs from the hand formula (jitter %f)" % [seed_v, c[1], c[0], j])
	return {"ok": true}


# Edge Echo, stats 10/10, lean -1 (calm 0): attention 0, so A = 0 x (1 + 2.0 x 0.7) = 0. Pinned burning D at d1 is 0.00,
# so a jitter >= 0 would reach it. Mutation: drop `ability > 0.0` from beats and about half the seeds notice.
static func _t_d74_zero() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	for party: Array in [[_echo("e1", "edge", "", 10, 10, -1.0)], []]:
		for seed_v in range(1, 40):
			for d in [1, 2, 3]:
				if _noticed(_hz("haz.0", "burning", 5, 5), d, party, cfg, seed_v, 0.7):
					return _fail("a party with no attention noticed (size %d, seed %d, d %d)" % [party.size(), seed_v, d])
	return {"ok": true}


# Strong party: sight Echo 40/40, lean 0: attention 0.45 x 0.8 + 0.35 + 0.20 = 0.91; willingness 5.0 gives
# A = 0.91 x 11 = 10.01, far above pinned unstable D 0.15..0.35 + 0.04. So only the stealth roll decides.
# Mutation: drop the stealth check from look and every hidden hazard is noticed.
# Not asserted: the share of r < 0.80 over 200 hazards (expected about 160). The main chat can confirm it by a probe.
static func _t_d74_stealth() -> Dictionary:
	var cfg := _cfg()
	if cfg.is_empty():
		return _fail("could not load production balance.json")
	(cfg["look"] as Dictionary)["max_notice_share"] = 0.80
	var party := [_echo("a", "sight", "", 40, 40, 0.0)]
	var hidden := 0
	var seen := 0
	for i in 200:
		var h := _hz("haz.%d" % i, "unstable", 5, 5)
		var r := Perception.stealth_roll(h, 7, 2)
		if r != CampaignSeed.get_rng_from(7, "stage.2.explore.hazard.%d.stealth" % i).randf() or r != Perception.stealth_roll(h, 7, 2):
			return _fail("haz.%d: the stealth roll is not the fixed pinned stream value" % i)
		if r < 0.0 or r >= 1.0:
			return _fail("haz.%d: stealth roll %f is outside [0, 1)" % [i, r])
		for d in [1, 2, 3]:
			if bool(Perception.look(h, d, party, {"stop_willingness": 5.0}, cfg, 7, 2)["noticed"]) != (r < 0.80):
				return _fail("haz.%d d %d: roll %f must decide the notice against 0.80" % [i, d, r])
		if r < 0.80:
			seen += 1
		else:
			hidden += 1
	return {"ok": true} if hidden > 0 and seen > 0 else _fail("200 rolls must give both outcomes, got %d seen / %d hidden" % [seen, hidden])


# The stealth path must differ from every other hazard stream path (sample stage 2, hazard 3, step 1).
static func _t_d74_stream() -> Dictionary:
	var stealth := "stage.2.explore.hazard.3.stealth"
	if Perception._STEALTH_STREAM % [2, 3] != stealth:
		return _fail("stealth path changed: %s" % (Perception._STEALTH_STREAM % [2, 3]))
	# The look stream and the Placement prefix come from the production constants; the suffixes (.count, .3.type ...) are the
	# Placement format tails. Mutation: set Perception._STEALTH_STREAM to "stage.%d.explore.hazard.%d.look.1" -> the pin above
	# and this check both go red. Hand check: 2 and 3 fill the format, so a clash needs equal text.
	var placement := load("res://core/realms/StageHazardPlacement.gd")
	var base: String = placement._STREAM % 2
	var others := [Perception._STREAM % [2, 3, 1], base + ".count", base + ".cut", base + ".cut.1", base + ".3.type", base + ".3.patch",
		base + ".3.band.1", base + ".3.grow.1", base + ".3.pick", base + ".3.retry.1"]
	if stealth in others:
		return _fail("the stealth path repeats another hazard stream")
	for path in ["res://core/realms/StageHazardPlacement.gd", "res://core/realms/StageHazardService.gd"]:
		if FileAccess.get_file_as_string(path).contains(".stealth"):
			return _fail("%s must not draw from the stealth stream" % path)
	return {"ok": true}
