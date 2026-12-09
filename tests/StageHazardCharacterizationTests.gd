# res://tests/StageHazardCharacterizationTests.gd
# V2-STAGE-010 step B0: what the code does TODAY, before stage hazards are built. Production code is not touched.
# Each test pins current behaviour. A defect is labelled `# KNOWN DEFECT (STAGE-010 will change this):`
# and the step that fixes it inverts the pinned value on purpose.
# Filter: `tests =hazard_char`.

class_name StageHazardCharacterizationTests
extends RefCounted

const ExposureMapScript := preload("res://core/movement/StageExposureMap.gd")
const StopPolicyScript := preload("res://core/movement/StageStopPolicy.gd")
const StagePartyStanceScript := preload("res://core/movement/StagePartyStance.gd")
const _EPS := 1e-9


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("hazard_char/generated_map_has_no_hazard_keys", Callable(StageHazardCharacterizationTests, "_t_generated_map_has_no_hazard_keys"))
	runner.register_test("hazard_char/stage_walk_writes_known_hazards_since_b3", Callable(StageHazardCharacterizationTests, "_t_known_hazards_never_written"))
	runner.register_test("hazard_char/exposure_build_stamps_no_hazard_since_b2", Callable(StageHazardCharacterizationTests, "_t_exposure_untyped_hostile_radius"))
	runner.register_test("hazard_char/stop_kinds_are_seven_since_b4", Callable(StageHazardCharacterizationTests, "_t_stop_kinds_six"))
	runner.register_test("hazard_char/read_echo_exact_key_list", Callable(StageHazardCharacterizationTests, "_t_read_echo_keys"))
	runner.register_test("hazard_char/encounter_approach_has_no_hazard_key_and_combat_sees_fixtures_only", Callable(StageHazardCharacterizationTests, "_t_approach_no_hazard_key"))
	runner.register_test("hazard_char/encounter_approach_not_cleared_after_a_fight", Callable(StageHazardCharacterizationTests, "_t_approach_not_cleared"))


static func _result(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _near(a: float, b: float) -> bool:
	return absf(a - b) < _EPS


static func _sorted_keys(d: Dictionary) -> Array:
	var keys: Array = d.keys()
	keys.sort()
	return keys


# B1 inverted this test (it pinned "no hazard keys in a generated map"). A generated explore_map now carries
# `hidden_hazards`, `known_hazards` and `stop_events_seen`. `stage_damage` (B5) is an empty Dictionary. `hazard_beats` (B3) is written by the walk only.
# The terrain dict never holds hazards (D-04). With no stages_cfg, as here, the lists are empty.
static func _t_generated_map_has_no_hazard_keys() -> Dictionary:
	var m: Array = []
	var stages: Array = RealmGenerator.generate(12345, 3, 1, 2)
	if stages.size() != 3:
		return { "ok": false, "error": "generator gave %d stages, expected 3" % stages.size() }
	for stage_v in stages:
		var emap: Dictionary = (stage_v as Dictionary).get("explore_map", {})
		for key in ["hidden_hazards", "known_hazards", "stop_events_seen"]:
			if not emap.has(key):
				m.append("generated explore_map has no '%s'" % key)
		if emap.has("hazard_beats"):
			m.append("generated explore_map already has 'hazard_beats'")
		if emap.get("stage_damage", null) != {}:
			m.append("generated explore_map must carry an empty stage_damage (B5), got %s" % str(emap.get("stage_damage")))
		if (emap.get("terrain", {}) as Dictionary).has("hazards"):
			m.append("generated terrain already has 'hazards'")
	return _result(m)


# INVERTED AT B3 (was a known defect): `known_hazards` was never written. Now the stage walk moves a noticed hazard
# from `hidden_hazards` to `known_hazards` (copy, `triggered: false`) and writes `hazard_beats`.
# Real production chain: select_realm, select_stage, go_state, then three Advances.
static func _t_known_hazards_never_written() -> Dictionary:
	var env: Dictionary = VentureCharacterizationTests._setup_explore_env("hazard_char_walk")
	if not bool(env.get("ok", false)):
		return env
	var runtime: FlowRuntime = env["runtime"]
	# pin_look sets max_notice_share 1.0 (D-74), so the stealth roll of haz.test cannot hide it.
	StageHazardRevealTests.pin_look(runtime.config_service._balance["data"]["stages"]["hazards"])
	# One own hazard next to the party, so the test never depends on where the generator placed hazards.
	var live_em: Dictionary = RealmService.selected_stage(runtime.flow_ctx).get("explore_map", {})
	var walk_cells: Dictionary = ActiveStageService.explore_walkable(live_em)
	var at: Dictionary = live_em.get("party_pos", {})
	var spot := Vector2i(-1, -1)
	for dc in [1, 0, -1]:
		for dr in [0, 1, -1]:
			var key := "%d,%d" % [int(at.get("col", 0)) + dc, int(at.get("row", 0)) + dr]
			if (dc != 0 or dr != 0) and spot.x < 0 and walk_cells.has(key):
				spot = Vector2i(int(at.get("col", 0)) + dc, int(at.get("row", 0)) + dr)
	if spot.x < 0:
		return { "ok": false, "error": "fixture: no walkable cell next to the party" }
	live_em["hidden_hazards"] = [{ "id": "haz.test", "type": "unstable", "col": spot.x, "row": spot.y }]
	live_em["known_hazards"] = []
	var m: Array = []
	for _i in 3:
		runtime.dispatch({ "type": "stage.advance_turn" })
	var stage: Dictionary = RealmService.selected_stage(runtime.flow_ctx)
	var emap: Dictionary = stage.get("explore_map", {})
	if int(emap.get("turn_count", 0)) < 1:
		m.append("the walk did not run: turn_count %s" % str(emap.get("turn_count")))
	var known: Array = emap.get("known_hazards", []) if emap.get("known_hazards", []) is Array else []
	var hidden_ids: Array = []
	for h in emap.get("hidden_hazards", []):
		hidden_ids.append(str((h as Dictionary).get("id", "")))
	if known.is_empty():
		m.append("the walk noticed no hazard in 3 Advances (the test hazard sits next to the party)")
	for k_v in known:
		var k: Dictionary = k_v
		if bool(k.get("triggered", true)):
			m.append("a noticed hazard is already triggered: %s" % str(k.get("id")))
		if not hidden_ids.has(str(k.get("id", ""))):
			m.append("known hazard %s is not in hidden_hazards (hidden stays whole)" % str(k.get("id")))
	# hazard_beats resets at the top of every Advance, so after the last Advance it may be empty. It must exist.
	if not (emap.get("hazard_beats", null) is Array):
		m.append("the walk wrote no hazard_beats array")
	if not (emap.get("stop_events_seen", null) is Dictionary) or not (emap["stop_events_seen"] as Dictionary).is_empty():
		m.append("a stage walk wrote stop_events_seen (B4 owns it)")
	if not (emap.get("stage_damage", null) is Dictionary):
		m.append("a stage walk lost the stage_damage Dictionary (B5)")
	return _result(m)


# INVERTED AT B2 (was a known defect): `build` used to stamp an untyped hazard with the HOSTILE radius and peak.
# Now `build` stamps no hazard at all. Typed hazards come through `hazard_exposure`, which skips an untyped one.
static func _t_exposure_untyped_hostile_radius() -> Dictionary:
	var cs := ConfigService.new()
	if not cs.load_balance():
		return { "ok": false, "error": "could not load production balance.json" }
	var cfg: Dictionary = ConfigService.get_party_stance_cfg(cs).get("exposure", {})
	var m: Array = []
	var untyped: Dictionary = ExposureMapScript.build({ "known_hazards": [{ "col": 10, "row": 10 }] }, {}, cfg)
	var typed: Dictionary = ExposureMapScript.build({ "known_hazards": [{ "col": 10, "row": 10, "type": "burning" }] }, {}, cfg)
	if untyped.size() != 0:
		m.append("build stamped %d cells for an untyped hazard, expected 0" % untyped.size())
	if typed.size() != 0:
		m.append("build stamped %d cells for a typed hazard, expected 0 (hazards go through hazard_exposure)" % typed.size())
	return _result(m)


# Since B4: seven player stop kinds, `held_up` is the seventh. A saved stop with that kind is accepted and
# `sanitise_why` keeps it (both read KINDS). `WHY_SLOTS` stays six until B6.
static func _t_stop_kinds_six() -> Dictionary:
	var m: Array = []
	if str(StopPolicyScript.KINDS) != str(["arrived_at", "capacity_spent", "interrupted", "spotted_ahead", "paused_to_read", "no_route", "held_up"]):
		m.append("KINDS is %s" % str(StopPolicyScript.KINDS))
	if StopPolicyScript.KINDS.size() != 7:
		m.append("KINDS has %d entries, expected 7" % StopPolicyScript.KINDS.size())
	if not StopPolicyScript.CAUSES.has("terrain"):
		m.append("CAUSES has no 'terrain'")
	if not StopPolicyScript.valid_stop({ "kind": "held_up", "col": 1, "row": 1, "echo_id": "" }):
		m.append("valid_stop refuses held_up")
	if str(StopPolicyScript.sanitise_why({ "stop_kind": "held_up" })["stop_kind"]) != "held_up":
		m.append("sanitise_why drops held_up")
	if StopPolicyScript.kind_for("interrupted", "held_up", false) != "held_up":
		m.append("kind_for no longer lets a revealed kind win")
	return _result(m)


# KNOWN DEFECT (STAGE-010 will change this): no change is planned. This is a guard: B3 adds the calm helper beside
# `read_echo` and must not add a key (pickup_char/read_echo_standing_1_5_9 pins the same list). No HP key exists.
static func _t_read_echo_keys() -> Dictionary:
	var data: Dictionary = MoraleInfluenceTests._data()
	var echo: Dictionary = EchoFactory.generate("hazard_char", "echo.0", 0, "summon",
		data.get("summoning", {}) as Dictionary, data.get("maturity_expression", {}) as Dictionary)
	var actor: Dictionary = EchoActor.from_echo(echo)
	var read: Dictionary = StagePartyStanceScript.read_echo(actor, [], { str(actor["id"]): true }, data)
	var want: Array = ["best_style", "family", "fear", "fear_base", "id", "lean", "morale", "status", "style_score", "width"]
	if str(_sorted_keys(read)) != str(want):
		return { "ok": false, "error": "read_echo keys %s, expected %s" % [str(_sorted_keys(read)), str(want)] }
	return { "ok": true }


# KNOWN DEFECT (STAGE-010 will change this): the approach written at an async engage has five keys and no hazard
# key, and combat reads only the three authored fixtures. B7 adds `stage_hazards`, `situation_cell` and
# `situation_id`, then replaces `stage_hazards` with translated `known_hazards` at setup.
static func _t_approach_no_hazard_key() -> Dictionary:
	var bak: Dictionary = ConversationRepairTests._capture_save()
	var env: Dictionary = DirectiveCharacterizationTests._make_env(DirectiveCharacterizationTests.SEEK, "combat")
	var runtime: FlowRuntime = env["runtime"]
	runtime.dispatch({ "type": "stage.engage_situation", "situation_id": "sit.t1" })
	var m: Array = []
	var ea_v: Variant = runtime.flow_ctx.save_data.get("stage_context", {}).get("encounter_approach", null)
	if not ea_v is Dictionary:
		m.append("engage wrote no encounter_approach")
	else:
		var want: Array = ["directive_id", "party_avg_fear", "party_avg_morale", "situation_was_revealed", "turns_taken"]
		if str(_sorted_keys(ea_v as Dictionary)) != str(want):
			m.append("encounter_approach keys %s, expected %s" % [str(_sorted_keys(ea_v as Dictionary)), str(want)])
	var ids: Array = []
	for h_v in LiveMovementContextService.new(runtime.flow_ctx, runtime.logger)._live_combat_known_hazards():
		ids.append(str((h_v as Dictionary).get("id", "")))
	ids.sort()
	if str(ids) != str(["hazard.binding.a", "hazard.burning.a", "hazard.unstable.a"]):
		m.append("combat hazards are %s, expected the three authored fixtures" % str(ids))
	ConversationRepairTests._restore_save(bak)
	return _result(m)


# KNOWN DEFECT (STAGE-010 will change this): nothing clears `encounter_approach`. It survives the end of the fight and
# the return to the path, so the next setup could read a stale approach. B7 writes `known_hazards` on every setup.
static func _t_approach_not_cleared() -> Dictionary:
	var env: Dictionary = PickupCharacterizationTests._won_fight("hazard_char_won")
	if not bool(env["ok"]):
		return env
	var rt: FlowRuntime = env["rt"]
	var fc: FlowContext = env["fc"]
	var m: Array = []
	var want: Array = ["directive_id", "party_avg_fear", "party_avg_morale", "situation_was_revealed", "turns_taken"]
	var at_end: Variant = fc.save_data.get("stage_context", {}).get("encounter_approach", null)
	if not at_end is Dictionary or str(_sorted_keys(at_end as Dictionary)) != str(want):
		m.append("at the end of the fight the approach is %s" % str(at_end))
	rt.dispatch((fc.last_snapshot.get("actions", {}) as Dictionary).get("cta.continue", {}))
	if str(rt.flow_machine._current_state_id) != FlowStateIds.STAGE_EXPLORE:
		m.append("the Resolve card did not return to the path: '%s'" % str(rt.flow_machine._current_state_id))
	var after: Variant = fc.save_data.get("stage_context", {}).get("encounter_approach", null)
	if not after is Dictionary or str(_sorted_keys(after as Dictionary)) != str(want):
		m.append("after the return to the path the approach is %s" % str(after))
	return _result(m)
