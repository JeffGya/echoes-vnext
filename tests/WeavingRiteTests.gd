# res://tests/WeavingRiteTests.gd
# V2-WEAVE-002: Foundation Weaving Rite tests.

class_name WeavingRiteTests
extends RefCounted

const WeavingRiteServiceScript := preload("res://core/progression/WeavingRiteService.gd")


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("weave/good_fit_high_readiness_returns_accept", Callable(WeavingRiteTests, "_test_good_fit_high_readiness_returns_accept"))
	runner.register_test("weave/good_fit_low_readiness_returns_defer", Callable(WeavingRiteTests, "_test_good_fit_low_readiness_returns_defer"))
	runner.register_test("weave/poor_fit_stable_returns_reject", Callable(WeavingRiteTests, "_test_poor_fit_stable_returns_reject"))
	runner.register_test("weave/accept_removes_thread_from_reserve", Callable(WeavingRiteTests, "_test_accept_removes_thread_from_reserve"))
	runner.register_test("weave/accept_appends_to_woven_threads", Callable(WeavingRiteTests, "_test_accept_appends_to_woven_threads"))
	runner.register_test("weave/reject_removes_thread_from_reserve", Callable(WeavingRiteTests, "_test_reject_removes_thread_from_reserve"))
	runner.register_test("weave/defer_keeps_thread_in_reserve", Callable(WeavingRiteTests, "_test_defer_keeps_thread_in_reserve"))
	runner.register_test("weave/defer_does_not_touch_echo", Callable(WeavingRiteTests, "_test_defer_does_not_touch_echo"))
	runner.register_test("weave/defer_adds_memory_mark", Callable(WeavingRiteTests, "_test_defer_adds_memory_mark"))
	runner.register_test("weave/same_virtue_overspecialisation_lowers_readiness", Callable(WeavingRiteTests, "_test_same_virtue_overspecialisation_lowers_readiness"))
	runner.register_test("weave/non_chosen_consequences_applied_on_accept", Callable(WeavingRiteTests, "_test_non_chosen_consequences_applied_on_accept"))
	runner.register_test("weave/non_chosen_resist_fear_reduces_fear", Callable(WeavingRiteTests, "_test_non_chosen_resist_fear_reduces_fear"))
	runner.register_test("weave/non_chosen_consequences_exist_for_reject_and_defer", Callable(WeavingRiteTests, "_test_non_chosen_consequences_exist_for_reject_and_defer"))
	runner.register_test("weave/commitment_lock_blocks_non_confirm_runtime_actions", Callable(WeavingRiteTests, "_test_commitment_lock_blocks_non_confirm_runtime_actions"))
	runner.register_test("weave/start_for_echo_transitions_to_rite", Callable(WeavingRiteTests, "_test_start_for_echo_transitions_to_rite"))
	# chore/finish-virtue-wheel-and-dead-config: pin _compute_fit's adjacency-driven
	# tiers post-migration off the hardcoded _VIRTUE_WHEEL const. No prior test in this
	# suite covered adjacency — this is the exact regression the migration risked.
	runner.register_test("weave/fallout_preview_matches_real_consequences", Callable(WeavingRiteTests, "_test_fallout_preview_matches_real_consequences"))
	runner.register_test("weave/fallout_preview_writes_nothing", Callable(WeavingRiteTests, "_test_fallout_preview_writes_nothing"))
	runner.register_test("weave/fallout_preview_order_and_cap", Callable(WeavingRiteTests, "_test_fallout_preview_order_and_cap"))
	runner.register_test("weave/fallout_preview_hides_unshown_bond", Callable(WeavingRiteTests, "_test_fallout_preview_hides_unshown_bond"))
	runner.register_test("weave/fallout_preview_order_hides_unshown_strength", Callable(WeavingRiteTests, "_test_fallout_preview_order_hides_unshown_strength"))
	runner.register_test("weave/fallout_preview_only_before_the_rite", Callable(WeavingRiteTests, "_test_fallout_preview_only_before_the_rite"))
	runner.register_test("weave/adjacent_virtue_fit_returns_point_six", Callable(WeavingRiteTests, "_test_adjacent_virtue_fit_returns_point_six"))
	runner.register_test("weave/calling_virtue_adjacency_bonus_adds_point_one", Callable(WeavingRiteTests, "_test_calling_virtue_adjacency_bonus_adds_point_one"))


static func _make_cfg() -> Dictionary:
	return {
		"max_candidates": 3,
		"fit_threshold_accept": 0.55,
		"readiness_threshold_defer": 0.38,
		# V2-PROG-012 Phase 9: WeavingRiteService._compute_fit now reads
		# cfg.vector_virtue_composition (semantic — vector's PRIMARY [0] composing
		# virtue), not the old vector_to_virtue_primary bijection. Verbatim mirror of
		# balance.json data.contact.vector_virtue_composition (GDD-derived, see
		# docs/calling-reference.md:28-37).
		"vector_virtue_composition": {
			"vanguard":    ["courage", "leadership"],
			"protector":   ["courage", "compassion"],
			"seeker":      ["wisdom", "truth"],
			"strategist":  ["wisdom", "leadership"],
			"skeptic":     ["truth", "humility"],
			"pillar":      ["acceptance", "humility"],
			"devoted":     ["acceptance", "generosity"],
			"opportunist": ["courage", "wisdom"],
			"mediator":    ["empathy", "forgiveness"],
			"nurturer":    ["generosity", "compassion"],
		},
		# chore/finish-virtue-wheel-and-dead-config: WeavingRiteService._is_adjacent now
		# reads cfg.virtue_wheel (formerly a hardcoded _VIRTUE_WHEEL const). Verbatim
		# mirror of balance.json data.contact.virtue_wheel — omitting this key silently
		# disables the 0.6 adjacent fit tier and the +0.1 calling-adjacency bonus.
		"virtue_wheel": ["courage","leadership","truth","wisdom","humility","acceptance","forgiveness","compassion","empathy","generosity"],
		"calling_to_virtue_primary": {
			"okofor":      "courage",
			"onyamesu":    "acceptance",
			"aduro":       "courage",
			"sum_okwanfo": "courage",
			"okomfo":      "wisdom",
			"kra_soro":    "wisdom",
		},
		"clue_vocab": {
			"fit": { "high": "Drawn", "medium": "Resonant", "low": "Misaligned", "false": "FalsePull" },
			"readiness": { "high": "ClearEyed", "medium": "Unsteady", "low": "Trembling", "blocked": "NotYet" },
			"strain": { "low": "Settled", "medium": "Contested", "high": "Burdened" },
		},
		"non_chosen_consequence_base_morale_delta": -8,
		"non_chosen_consequence_base_fear_delta": 5,
		"non_chosen_consequence_base_bond_delta": -8,
	}


static func _make_logger() -> StructuredLogger:
	var logger := StructuredLogger.new()
	logger.set_level("off")
	return logger


static func _make_echo(
	echo_id: String,
	dominant_vector: String,
	morale_current: int = 60,
	fear_current: int = 10,
	woven_threads: Array = []
) -> Dictionary:
	return {
		"id": echo_id,
		"name": "Echo %s" % echo_id,
		"dominant_vector": dominant_vector,
		"calling": "",
		"calling_origin": dominant_vector,
		"standing": 1,
		"emotion": {
			"faith": 50,
			"morale_base": 50,
			"morale_current": morale_current,
			"fear_current": fear_current,
		},
		"woven_threads": woven_threads.duplicate(true),
		"weave_memory_marks": [],
	}


static func _make_save(thread_virtue: String = "courage") -> Dictionary:
	return {
		"sanctum": {
			"threads": {
				"thread.1": {
					"id": "thread.1",
					"virtue": thread_virtue,
					"quality_tier": "clean",
				}
			},
			"roster": [
				_make_echo("echo.1", "vanguard", 80, 5),
				_make_echo("echo.2", "protector", 65, 10),
				_make_echo("echo.3", "seeker", 55, 20),
			],
			"active_party_ids": ["echo.1", "echo.2", "echo.3"],
			"bonds": [],
		},
	}


static func _find_echo(save_data: Dictionary, echo_id: String) -> Dictionary:
	var roster_v: Variant = save_data.get("sanctum", {}).get("roster", [])
	var roster: Array = roster_v if roster_v is Array else []
	for e_v in roster:
		if e_v is Dictionary and str(e_v.get("id", "")) == echo_id:
			return e_v
	return {}


static func _thread(save_data: Dictionary, thread_id: String = "thread.1") -> Dictionary:
	var threads_v: Variant = save_data.get("sanctum", {}).get("threads", {})
	var threads: Dictionary = threads_v if threads_v is Dictionary else {}
	var th_v: Variant = threads.get(thread_id, {})
	return th_v if th_v is Dictionary else {}


static func _test_good_fit_high_readiness_returns_accept() -> Dictionary:
	var cfg := _make_cfg()
	var save := _make_save("courage")
	var echo := _find_echo(save, "echo.1")
	var thread := _thread(save)
	var outcome := WeavingRiteServiceScript.resolve_outcome(echo, thread, save, cfg)
	if outcome != "accept":
		return { "ok": false, "error": "Expected accept, got %s" % outcome }
	return { "ok": true }


static func _test_good_fit_low_readiness_returns_defer() -> Dictionary:
	var cfg := _make_cfg()
	var save := _make_save("courage")
	var echo := _find_echo(save, "echo.1")
	echo["emotion"]["morale_current"] = 20
	echo["emotion"]["fear_current"] = 95
	var thread := _thread(save)
	var outcome := WeavingRiteServiceScript.resolve_outcome(echo, thread, save, cfg)
	if outcome != "defer":
		return { "ok": false, "error": "Expected defer, got %s" % outcome }
	return { "ok": true }


static func _test_poor_fit_stable_returns_reject() -> Dictionary:
	var cfg := _make_cfg()
	var save := _make_save("acceptance")
	var echo := _find_echo(save, "echo.1")  # vanguard -> courage (opposite with acceptance)
	echo["emotion"]["morale_current"] = 85
	echo["emotion"]["fear_current"] = 5
	var thread := _thread(save)
	var outcome := WeavingRiteServiceScript.resolve_outcome(echo, thread, save, cfg)
	if outcome != "reject":
		return { "ok": false, "error": "Expected reject, got %s" % outcome }
	return { "ok": true }


static func _test_accept_removes_thread_from_reserve() -> Dictionary:
	var save := _make_save("courage")
	WeavingRiteServiceScript.apply_outcome("accept", "echo.1", "thread.1", save, _make_logger(), 1, 4)
	if save.get("sanctum", {}).get("threads", {}).has("thread.1"):
		return { "ok": false, "error": "Expected thread.1 to be removed after accept" }
	return { "ok": true }


static func _test_accept_appends_to_woven_threads() -> Dictionary:
	var save := _make_save("courage")
	var echo_before := _find_echo(save, "echo.1")
	var before_count := (echo_before.get("woven_threads", []) as Array).size()
	WeavingRiteServiceScript.apply_outcome("accept", "echo.1", "thread.1", save, _make_logger(), 1, 4)
	var echo_after := _find_echo(save, "echo.1")
	var woven_v: Variant = echo_after.get("woven_threads", [])
	var woven: Array = woven_v if woven_v is Array else []
	if woven.size() != before_count + 1:
		return { "ok": false, "error": "Expected woven_threads to grow by 1" }
	return { "ok": true }


static func _test_reject_removes_thread_from_reserve() -> Dictionary:
	var save := _make_save("courage")
	WeavingRiteServiceScript.apply_outcome("reject", "echo.1", "thread.1", save, _make_logger(), 1, 4)
	if save.get("sanctum", {}).get("threads", {}).has("thread.1"):
		return { "ok": false, "error": "Expected thread.1 to be removed after reject" }
	return { "ok": true }


static func _test_defer_keeps_thread_in_reserve() -> Dictionary:
	var save := _make_save("courage")
	WeavingRiteServiceScript.apply_outcome("defer", "echo.1", "thread.1", save, _make_logger(), 1, 4)
	if not save.get("sanctum", {}).get("threads", {}).has("thread.1"):
		return { "ok": false, "error": "Expected thread.1 to stay in reserve after defer" }
	return { "ok": true }


static func _test_defer_does_not_touch_echo() -> Dictionary:
	var save := _make_save("courage")
	var echo_before := _find_echo(save, "echo.1")
	var before_woven: Array = (echo_before.get("woven_threads", []) as Array).duplicate(true)
	WeavingRiteServiceScript.apply_outcome("defer", "echo.1", "thread.1", save, _make_logger(), 1, 4)
	var echo_after := _find_echo(save, "echo.1")
	var after_woven_v: Variant = echo_after.get("woven_threads", [])
	var after_woven: Array = after_woven_v if after_woven_v is Array else []
	if after_woven != before_woven:
		return { "ok": false, "error": "Expected woven_threads unchanged on defer" }
	return { "ok": true }


static func _test_defer_adds_memory_mark() -> Dictionary:
	var save := _make_save("courage")
	WeavingRiteServiceScript.apply_outcome("defer", "echo.1", "thread.1", save, _make_logger(), 9, 4)
	var echo := _find_echo(save, "echo.1")
	var marks_v: Variant = echo.get("weave_memory_marks", [])
	var marks: Array = marks_v if marks_v is Array else []
	if marks.is_empty():
		return { "ok": false, "error": "Expected defer to append a memory mark" }
	var mark_v: Variant = marks[0]
	if not (mark_v is Dictionary):
		return { "ok": false, "error": "Expected mark payload to be a Dictionary" }
	var mark: Dictionary = mark_v
	if str(mark.get("thread_id", "")) != "thread.1":
		return { "ok": false, "error": "Memory mark thread_id mismatch" }
	return { "ok": true }


static func _test_same_virtue_overspecialisation_lowers_readiness() -> Dictionary:
	var cfg := _make_cfg()
	var save := _make_save("courage")
	var base_echo := _make_echo("echo.base", "vanguard", 70, 10)
	var overspec_echo := _make_echo(
		"echo.over",
		"vanguard",
		70,
		10,
		[
			{ "id": "w1", "virtue": "courage", "quality_tier": "clean" },
			{ "id": "w2", "virtue": "courage", "quality_tier": "clean" },
			{ "id": "w3", "virtue": "courage", "quality_tier": "clean" },
		]
	)
	var thread := _thread(save)
	var base_readiness := WeavingRiteServiceScript._compute_readiness(base_echo, thread, save)
	var overspec_readiness := WeavingRiteServiceScript._compute_readiness(overspec_echo, thread, save)
	if overspec_readiness >= base_readiness:
		return {
			"ok": false,
			"error": "Expected overspecialisation readiness penalty (%f >= %f)" % [overspec_readiness, base_readiness]
		}
	return { "ok": true }


static func _test_non_chosen_consequences_applied_on_accept() -> Dictionary:
	var logger := _make_logger()
	# V2-INFRA-003 Phase 4 Slice 1: _apply_weave_non_chosen_consequences moved off
	# FlowRuntime onto WeaveController. Constructed directly (not via FlowRuntime +
	# string reflection) so this test actually exercises the extracted method on its
	# new home — a delegating shim on FlowRuntime would keep this green without
	# proving the extraction happened.
	var flow_ctx := FlowContext.new()
	flow_ctx.save_data = _make_save("courage")
	var controller := WeaveController.new(flow_ctx, ConfigService.new(), logger)

	var non_chosen := [
		{ "echo_id": "echo.2", "name": "Echo 2", "morale_delta": -8, "fear_delta": 5, "bond_delta": -8 },
		{ "echo_id": "echo.3", "name": "Echo 3", "morale_delta": -10, "fear_delta": 6, "bond_delta": -10 },
	]
	controller._apply_weave_non_chosen_consequences(non_chosen, "echo.1", 3)

	var echo_2 := _find_echo(flow_ctx.save_data, "echo.2")
	var emo_2 := EmotionService.get_emotion(echo_2)
	if int(emo_2.get("morale_current", 50)) >= 65:
		return { "ok": false, "error": "Expected echo.2 morale to drop after non-chosen consequence" }
	if int(emo_2.get("fear_current", 0)) <= 10:
		return { "ok": false, "error": "Expected echo.2 fear to increase after non-chosen consequence" }

	var bonds_v: Variant = flow_ctx.save_data.get("sanctum", {}).get("bonds", [])
	var bonds: Array = bonds_v if bonds_v is Array else []
	var edge := BondService.get_edge(bonds, "echo.1", "echo.2")
	if edge.is_empty():
		return { "ok": false, "error": "Expected bond edge between chosen and non-chosen echo" }
	if int(edge.get("strength", 0)) >= 0:
		return { "ok": false, "error": "Expected bond strain to push strength negative" }

	return { "ok": true }


static func _test_non_chosen_consequences_exist_for_reject_and_defer() -> Dictionary:
	var cfg := _make_cfg()
	var candidates: Array = [
		{ "echo_id": "echo.1", "name": "Echo 1", "strain_score": 0.5 },
		{ "echo_id": "echo.2", "name": "Echo 2", "strain_score": 0.6 },
	]

	var reject_non_chosen := WeavingRiteServiceScript.get_non_chosen_consequences(candidates, "echo.1", "reject", cfg)
	if reject_non_chosen.is_empty():
		return { "ok": false, "error": "Expected reject to produce non-chosen fallout entries" }

	var defer_non_chosen := WeavingRiteServiceScript.get_non_chosen_consequences(candidates, "echo.1", "defer", cfg)
	if defer_non_chosen.is_empty():
		return { "ok": false, "error": "Expected defer to produce non-chosen fallout entries" }

	return { "ok": true }


static func _test_commitment_lock_blocks_non_confirm_runtime_actions() -> Dictionary:
	var logger := _make_logger()
	var runtime := FlowRuntime.new(logger, ConfigService.new(), TestSaveHarness.dir() + "weaving_rite_slot.json")
	runtime.flow_ctx = FlowContext.new()
	runtime.flow_ctx.sim_tick = 0
	runtime.flow_ctx.weave_commit_locked = true
	runtime.flow_ctx.last_snapshot = {
		"type": FlowStateIds.WEAVING_RITE,
		"meta": { "t": 0 },
		"data": { "phase": "aftermath" },
		"actions": {},
	}

	var out := runtime.dispatch({
		"type": "flow.go_state",
		"to": FlowStateIds.SANCTUM,
	})

	if str(out.get("type", "")) != FlowStateIds.WEAVING_RITE:
		return { "ok": false, "error": "Expected dispatch to keep rite snapshot while locked" }
	if runtime.flow_ctx.weave_commit_locked != true:
		return { "ok": false, "error": "Expected commitment lock to remain active" }

	return { "ok": true }


# Pin: dominant_vector "vanguard" -> primary composing virtue "courage" (index 0 on
# _make_cfg's virtue_wheel). Thread virtue "leadership" (index 1) is adjacent (diff 1),
# not equal, not opposite. Both echo.calling AND echo.calling_origin are cleared —
# _calling_virtue() falls back from an empty "calling" to calling_origin's composing
# virtue (see WeavingRiteService._calling_virtue), and _make_echo() defaults
# calling_origin to the same dominant_vector, which would silently re-trigger the +0.1
# calling-adjacency bonus and mask the tier this test targets. Clearing both isolates
# the 0.6 adjacent tier itself. Fails if cfg.virtue_wheel is missing/empty (falls
# through to the 0.4 base tier instead of 0.6) or if the adjacency arithmetic regresses.
static func _test_adjacent_virtue_fit_returns_point_six() -> Dictionary:
	var cfg := _make_cfg()
	var echo := _make_echo("echo.adj", "vanguard", 60, 10)
	echo["calling"] = ""
	echo["calling_origin"] = ""
	var thread := { "id": "thread.adj", "virtue": "leadership", "quality_tier": "clean" }
	var save := { "sanctum": { "active_party_ids": ["echo.adj"], "bonds": [] } }
	var fit: float = WeavingRiteServiceScript._compute_fit(echo, thread, save, cfg)
	if not is_equal_approx(fit, 0.6):
		return { "ok": false, "error": "Expected adjacent-virtue fit 0.6 (courage/leadership), got %f" % fit }
	return { "ok": true }


# Pin: same setup as above, but echo.calling = "aduro" (cfg.calling_to_virtue_primary
# maps aduro -> "courage"). "courage" is adjacent to thread virtue "leadership", so the
# +0.1 calling-virtue-adjacency bonus in _compute_fit fires on top of the 0.6 adjacent
# tier -> 0.7. Fails if the bonus branch's own _is_adjacent call is not migrated to read
# cfg.virtue_wheel (would silently stay at 0.6), or if the bonus arithmetic regresses.
static func _test_calling_virtue_adjacency_bonus_adds_point_one() -> Dictionary:
	var cfg := _make_cfg()
	var echo := _make_echo("echo.bonus", "vanguard", 60, 10)
	echo["calling"] = "aduro"
	var thread := { "id": "thread.bonus", "virtue": "leadership", "quality_tier": "clean" }
	var save := { "sanctum": { "active_party_ids": ["echo.bonus"], "bonds": [] } }
	var fit: float = WeavingRiteServiceScript._compute_fit(echo, thread, save, cfg)
	if not is_equal_approx(fit, 0.7):
		return { "ok": false, "error": "Expected adjacent tier + calling bonus fit 0.7, got %f" % fit }
	return { "ok": true }


static func _test_start_for_echo_transitions_to_rite() -> Dictionary:
	var logger := _make_logger()
	# MOVED (fail-loud cap): the state snapshot reads the cap from flow_ctx.config_service. A null one
	# means cap 0 and an empty list, so this test sets the loaded service on the replaced FlowContext.
	var cs := ConfigService.new()
	cs.load_balance()
	var runtime := FlowRuntime.new(logger, cs, TestSaveHarness.dir() + "weaving_rite_slot.json")
	runtime.flow_ctx = FlowContext.new()
	runtime.flow_ctx.sim_tick = 0
	runtime.flow_ctx.config_service = cs
	runtime.flow_ctx.save_data = _make_save("courage")
	runtime.flow_ctx.last_snapshot = {
		"type": FlowStateIds.ECHO_PARTY,
		"meta": { "t": 0 },
		"data": {},
		"actions": {},
	}
	runtime.flow_machine = FlowStateMachine.new()
	runtime.flow_machine.register_default_states()

	runtime.dispatch({
		"type": "weave.start_for_echo",
		"echo_id": "echo.1",
	})

	var out := runtime.flow_ctx.last_snapshot
	if str(out.get("type", "")) != FlowStateIds.WEAVING_RITE:
		return { "ok": false, "error": "Expected transition to flow.weaving_rite" }
	if str(runtime.flow_ctx.selected_weave_echo_id) != "echo.1":
		return { "ok": false, "error": "Expected selected_weave_echo_id to be seeded" }
	if ((out.get("data", {}) as Dictionary).get("thread_reserve", []) as Array).is_empty():
		return { "ok": false, "error": "Expected at least one held Thread in the rite snapshot" }
	var first_entry: Dictionary = ((out["data"] as Dictionary)["thread_reserve"] as Array)[0]
	var entry_keys: Array = first_entry.keys()
	entry_keys.sort()
	if entry_keys != ["arrived_seq", "id", "quality_tier", "virtue"] or typeof(first_entry["arrived_seq"]) != TYPE_INT:
		return { "ok": false, "error": "Rite thread_reserve entry keys wrong: %s" % str(entry_keys) }

	return { "ok": true }


# echo.2 and echo.3 at rank 3 (past nascent in the real band table) take the same fear_delta;
# only echo.3 carries resist_fear.
static func _test_non_chosen_resist_fear_reduces_fear() -> Dictionary:
	var flow_ctx := FlowContext.new()
	flow_ctx.save_data = _make_save("courage")
	var plain := _find_echo(flow_ctx.save_data, "echo.2")
	var steady := _find_echo(flow_ctx.save_data, "echo.3")
	plain["rank"] = 3
	steady["rank"] = 3
	steady["resilience_traits"] = ["resist_fear"]
	var plain_before := int(plain["emotion"]["fear_current"])
	var steady_before := int(steady["emotion"]["fear_current"])
	var cs := ConfigService.new()
	cs.load_balance()
	var controller := WeaveController.new(flow_ctx, cs, _make_logger())
	controller._apply_weave_non_chosen_consequences([
		{ "echo_id": "echo.2", "name": "Echo 2", "morale_delta": 0, "fear_delta": 10, "bond_delta": 0 },
		{ "echo_id": "echo.3", "name": "Echo 3", "morale_delta": 0, "fear_delta": 10, "bond_delta": 0 },
	], "echo.1", 3)
	var plain_gain := int(plain["emotion"]["fear_current"]) - plain_before
	var steady_gain := int(steady["emotion"]["fear_current"]) - steady_before
	if plain_gain != 10:
		return { "ok": false, "error": "control drift: expected fear gain 10, got %d" % plain_gain }
	if steady_gain != 6:
		return { "ok": false, "error": "expected resist_fear fear gain 6, got %d" % steady_gain }
	return { "ok": true }


# ── Rite fallout preview (V2-BOND-004, D-162) ─────────────────────────────────

static func _loaded_cfg() -> ConfigService:
	var cs := ConfigService.new()
	cs.load_balance()
	return cs


static func _bond(other: String, strength: int) -> Dictionary:
	var edge := BondService.new_pair_record("echo.1", other)
	edge["strength"] = strength
	edge["met"] = { "source": BondService.MET_SOURCE_DEPLOYED, "t": 0 }
	return edge


static func _unmet(other: String, strength: int) -> Dictionary:
	var edge := _bond(other, strength)
	edge["met"] = {}
	return edge


## { echo_id: effect } as the rite itself would do it: each outcome applied by WeaveController to a fresh copy.
static func _real_fallout(cs: ConfigService, save_data: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var cfg := ConfigService.get_weaving_rite_cfg(cs)
	for outcome: String in ["accept", "reject", "defer"]:
		var ctx := FlowContext.new()
		ctx.save_data = save_data.duplicate(true)
		var candidates := WeavingRiteServiceScript.get_candidates(_thread(ctx.save_data), ctx.save_data["sanctum"]["roster"],
			ctx.save_data, cfg, ThreadService.cap_for(ctx.save_data, cs), ConfigService.get_bond_cfg(cs))
		WeaveController.new(ctx, cs, _make_logger())._apply_weave_non_chosen_consequences(
			WeavingRiteServiceScript.get_non_chosen_consequences(candidates, "echo.1", outcome, cfg), "echo.1", 1)
		for echo: Dictionary in save_data["sanctum"]["roster"]:
			var id := str(echo["id"])
			var now := _find_echo(ctx.save_data, id)
			if id == "echo.1":
				continue
			if int(BondService.get_edge(ctx.save_data["sanctum"]["bonds"], "echo.1", id).get("strength", 0)) \
					< int(BondService.get_edge(save_data["sanctum"]["bonds"], "echo.1", id).get("strength", 0)):
				out[id] = "strain"
			elif now["emotion"] != echo["emotion"] and not out.has(id):
				# The drift receipt `_last_drift` differs even at a clamp, so compare the two values.
				if int(now["emotion"]["morale_current"]) != int(echo["emotion"]["morale_current"]) \
						or int(now["emotion"]["fear_current"]) != int(echo["emotion"]["fear_current"]):
					out[id] = "unsettled"
	return out


static func _effects(preview: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in preview.get("rows", []):
		out[row["echo_id"]] = row["effect"]
	return out


static func _test_fallout_preview_matches_real_consequences() -> Dictionary:
	var cs := _loaded_cfg()
	# [label, bond strength (null: no pair), morale, fear, expected effect ("" = no row)]
	var cases: Array = [
		["friend", 60, 65, 10, "strain"],
		["rival above the floor", -40, 65, 10, "strain"],
		["rival at the floor", -60, 65, 10, "unsettled"],
		["neutral", 0, 65, 10, "strain"],
		["unknown", null, 65, 10, "strain"],
		["floor, no morale or fear left", -60, 0, 100, ""],
	]
	for c: Array in cases:
		var save := _make_save("courage")
		save["sanctum"]["roster"] = [_make_echo("echo.1", "vanguard", 80, 5), _make_echo("echo.2", "protector", c[2], c[3])]
		if c[1] != null:
			save["sanctum"]["bonds"] = [_bond("echo.2", c[1])]
		var want: Dictionary = {} if c[4] == "" else { "echo.2": c[4] }
		var real := _real_fallout(cs, save)
		var got := _effects(WeavingRiteServiceScript.preview_non_chosen(_thread(save), "echo.1", save, cs))
		if real != want or got != want:
			return { "ok": false, "error": "%s: preview %s, real %s, want %s" % [c[0], got, real, want] }
	return { "ok": true }


static func _test_fallout_preview_writes_nothing() -> Dictionary:
	var cs := _loaded_cfg()
	var ctx := FlowContext.new()
	ctx.config_service = cs
	ctx.save_data = _make_save("courage")
	ctx.save_data["sanctum"]["bonds"] = [_bond("echo.2", 60)]
	ctx.selected_weave_echo_id = "echo.1"
	ctx.selected_weave_thread_id = "thread.1"
	var before := JSON.stringify(ctx.save_data)
	var data: Dictionary = FlowWeavingRiteState.build_snapshot(ctx, 4)["data"]
	if JSON.stringify(ctx.save_data) != before:
		return { "ok": false, "error": "The preview changed the save" }
	var preview: Dictionary = (data.get("fallout_preview", {}) as Dictionary).get("echo.1", {})
	if _effects(preview) != { "echo.2": "strain", "echo.3": "strain" }:
		return { "ok": false, "error": "Unexpected snapshot preview: %s" % str(preview) }
	var row: Dictionary = preview["rows"][0]
	if [row["echo_id"], row["name"], row["tier"], row["tier_name"], row["bond_type"], row["effect_text"]] \
			!= ["echo.2", "Echo echo.2", 3, "Trusted", "friend", BondService.RITE_FALLOUT_WORDS["strain"]]:
		return { "ok": false, "error": "Unexpected first row: %s" % str(row) }
	return { "ok": true }


## Strain first, then the strongest bond, then roster order; the rows stop at fallout_preview_max_rows (4).
static func _test_fallout_preview_order_and_cap() -> Dictionary:
	var cs := _loaded_cfg()
	cs._balance["data"]["weaving_rite"]["max_candidates"] = 8
	var save := _make_save("courage")
	for id: String in ["echo.4", "echo.5", "echo.6"]:
		(save["sanctum"]["roster"] as Array).append(_make_echo(id, "seeker", 55, 20))
	save["sanctum"]["bonds"] = [_bond("echo.3", -60), _bond("echo.4", 50), _bond("echo.5", -80)]
	var preview := WeavingRiteServiceScript.preview_non_chosen(_thread(save), "echo.1", save, cs)
	var ids: Array = (preview.get("rows", []) as Array).map(func(r: Dictionary) -> String: return str(r["echo_id"]))
	var got: Array = [ids, preview.get("more"), preview.get("more_text")]
	var want: Array = [["echo.4", "echo.2", "echo.6", "echo.5"], 1, "and 1 more"]
	if got != want:
		return { "ok": false, "error": "want %s, got %s" % [want, got] }
	return { "ok": true }


## D-190: a pair the other screens do not show keeps its row and effect, and has no bond keys.
static func _test_fallout_preview_hides_unshown_bond() -> Dictionary:
	var cs := _loaded_cfg()
	var visible: Array = BondService.apply_pair_changes([],
		[{ "a": "echo.1", "b": "echo.2", "delta": -30, "event_key": "weave.non_chosen" }], ConfigService.get_bond_cfg(cs))
	# [label, bonds, bond keys present]
	var cases: Array = [
		["unmet companion", [_unmet("echo.2", -30)], false],
		["met friend", [_bond("echo.2", 60)], true],
		["met rival", [_bond("echo.2", -40)], true],
		["visible event, never met", visible, true],
	]
	for c: Array in cases:
		var save := _make_save("courage")
		save["sanctum"]["bonds"] = c[1]
		var preview := WeavingRiteServiceScript.preview_non_chosen(_thread(save), "echo.1", save, cs)
		var row: Dictionary = {}
		for r: Dictionary in preview.get("rows", []):
			if r["echo_id"] == "echo.2":
				row = r
		var got: Array = [row.get("effect"), row.has("tier"), row.has("tier_name"), row.has("bond_type")]
		var want: Array = ["strain", c[2], c[2], c[2]]
		if got != want:
			return { "ok": false, "error": "%s: want %s, got %s" % [c[0], want, got] }
	return { "ok": true }


## D-190: an unshown pair sorts as strength 0, so two of them keep roster order under a shown pair.
static func _test_fallout_preview_order_hides_unshown_strength() -> Dictionary:
	var cs := _loaded_cfg()
	cs._balance["data"]["weaving_rite"]["max_candidates"] = 8
	var save := _make_save("courage")
	(save["sanctum"]["roster"] as Array).append(_make_echo("echo.4", "seeker", 55, 20))
	save["sanctum"]["bonds"] = [_unmet("echo.2", -30), _unmet("echo.3", -50), _bond("echo.4", 20)]
	var preview := WeavingRiteServiceScript.preview_non_chosen(_thread(save), "echo.1", save, cs)
	var ids: Array = (preview.get("rows", []) as Array).map(func(r: Dictionary) -> String: return str(r["echo_id"]))
	var want: Array = ["echo.4", "echo.2", "echo.3"]
	if ids != want:
		return { "ok": false, "error": "want %s, got %s" % [want, ids] }
	return { "ok": true }


static func _test_fallout_preview_only_before_the_rite() -> Dictionary:
	var ctx := FlowContext.new()
	ctx.config_service = _loaded_cfg()
	ctx.save_data = _make_save("courage")
	ctx.selected_weave_echo_id = "echo.1"
	if (FlowWeavingRiteState.build_snapshot(ctx, 1)["data"] as Dictionary).has("fallout_preview"):
		return { "ok": false, "error": "A preview with no Thread selected" }
	ctx.selected_weave_thread_id = "thread.1"
	if not (FlowWeavingRiteState.build_snapshot(ctx, 2)["data"] as Dictionary).has("fallout_preview"):
		return { "ok": false, "error": "No preview in the invitation" }
	ctx.weave_resolution = { "outcome": "accept", "echo_name": "Echo 1", "thread_virtue": "courage" }
	ctx.weave_commit_locked = true
	if (FlowWeavingRiteState.build_snapshot(ctx, 3)["data"] as Dictionary).has("fallout_preview"):
		return { "ok": false, "error": "A preview after the rite" }
	return { "ok": true }
