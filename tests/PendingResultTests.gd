# res://tests/PendingResultTests.gd
# V2-INFRA-003 Phase 8B — the durable run result (`save.flow.pending_result`).
#
# WHAT THIS SUITE PROVES, and how.
#
#   1. CLASSIFICATION. All four outcomes — victory / partial / defeat / withdrawal — and the
#      three resolve cards that deliberately produce NO durable result (contact, situation,
#      the "Result unavailable." fallback scaffold). Direct calls to
#      PendingResultService.classify(), on payload shapes taken from the measured key matrix in
#      docs/resolve-snapshot-block-spec.md §1.2.
#
#   2. SURVIVES A QUIT — the headline, and it is proved the only way that means anything: a
#      SECOND FlowRuntime is constructed on the SAME save file and booted. That reads the JSON
#      back off disk through SaveService.load_from_file() and its repair pass, in a runtime
#      whose FlowContext is brand new and shares not one Dictionary with the first. Nothing is
#      carried over in memory. If the result were volatile, the second runtime could not see it.
#      Both halves are covered: the WITHDRAWAL path (stage.return_home, whose result lived in
#      two FlowContext ints documented "never persisted to save") and a REAL COMBAT driven to
#      its end through the production dispatch loop.
#
#   3. ROUTING AND CONSUMPTION. flow.continue routes a booted runtime with a pending result
#      back to flow.resolve instead of the Sanctum, the replayed card carries the same data
#      keys and the same figures as the card the player saw, and pressing its cta.continue
#      consumes the result so the NEXT flow.continue goes to the Sanctum.
#
#   4. FIRST WRITE WINS. Republishing the same card does not re-stamp result_id or created_t.
#
# ISOLATION follows tests/VentureCharacterizationTests.gd exactly: every runtime boots against
# its own file under /tmp/echoes-vnext-tests/ via TestSaveHarness.fresh_save_path(), and
# "flow.new_game" is never dispatched (AGENTS.md common mistake #17). The reboot tests
# deliberately do NOT clear the save path between the two runtimes — that is the whole point.

class_name PendingResultTests
extends RefCounted



static func register(runner) -> void:
	# 1 — classification
	runner.register_test("pending_result/classify_covers_four_outcomes", func(): return _t_classify_outcomes())
	runner.register_test("pending_result/classify_excludes_non_outcome_cards", func(): return _t_classify_exclusions())
	# 2/3 — withdrawal end to end, across a real process-level quit
	runner.register_test("pending_result/withdrawal_is_captured", func(): return _t_withdrawal_captured())
	runner.register_test("pending_result/withdrawal_survives_a_quit", func(): return _t_withdrawal_survives_quit())
	runner.register_test("pending_result/continue_consumes_and_then_reaches_sanctum", func(): return _t_consumed_on_leaving_resolve())
	# 2 — combat end to end, across a real process-level quit
	runner.register_test("pending_result/combat_result_survives_a_quit", func(): return _t_combat_survives_quit())
	# D-116 — the standoff card is durable and resumes on the card
	runner.register_test("pending_result/forced_leave_out_and_thread_marked_survive_a_quit", func(): return _t_forced_leave_survives_quit())
	runner.register_test("pending_result/fight_bond_changes_on_the_card_and_survive_a_quit", func(): return _t_bond_changes_survive_quit())
	runner.register_test("pending_result/fight_rival_bond_changes_with_negative_tiers_survive_a_quit", func(): return _t_rival_bond_changes_survive_quit())
	runner.register_test("pending_result/standoff_card_survives_a_quit", func(): return _t_standoff_survives_quit())
	runner.register_test("pending_result/standoff_second_card_replays_both_buttons", func(): return _t_standoff_replay_second())
	# 4 — idempotency of the capture
	runner.register_test("pending_result/capture_is_first_write_wins", func(): return _t_first_write_wins())
	# 5 — D84: the run's own bond and Thread movement is on the card
	runner.register_test("pending_result/bond_and_thread_are_on_the_card", func(): return _t_bond_and_thread_cadence())
	runner.register_test("pending_result/final_combat_objective_counts_once", func(): return _t_final_combat_objective_once())
	runner.register_test("pending_result/partial_combat_return_runs_once", func(): return _t_partial_combat_return_once())
	runner.register_test("pending_result/realm_end_and_explore_completion_run_once", func(): return _t_realm_end_and_explore_completion_once())


# ---------------------------------------------------------------------------
# Harness
# ---------------------------------------------------------------------------

static func _fresh_save_path(tag: String) -> String:
	return TestSaveHarness.fresh_save_path("pending_result_%s.json" % tag, "pending_result")


static func _logger() -> StructuredLogger:
	var l := StructuredLogger.new()
	l.set_level(StructuredLogger.LEVEL_DEBUG)
	return l


## A brand-new FlowRuntime booted against an EXISTING save file. This is the quit: nothing from
## the first runtime is passed in — not the FlowContext, not the save Dictionary, not the
## EconomyService. The data has to come back off disk.
static func _reboot(save_path: String) -> FlowRuntime:
	var runtime := FlowRuntime.new(_logger(), ConfigService.new(), save_path)
	runtime.boot()
	return runtime


static func _data_of(snap: Dictionary) -> Dictionary:
	var v: Variant = snap.get("data", {})
	return v if v is Dictionary else {}


static func _sorted_keys(d: Dictionary) -> Array:
	var k: Array = d.keys()
	k.sort()
	return k


## A minimal snapshot in the shape a given producer emits. Only the keys classify() reads are
## present — that is the point: it must classify on those and nothing else.
static func _resolve_snap(data: Dictionary) -> Dictionary:
	return { "type": FlowStateIds.RESOLVE, "meta": { "t": 1 }, "data": data, "actions": {} }


# ---------------------------------------------------------------------------
# 1 — classification
# ---------------------------------------------------------------------------

## Producer A emits no run_type and always calls the combat-stats block, so `encounter_id` is
## present on every combat card. victory + no objectives left = the stage is clear; victory with
## objectives left is the "partial" the action set already distinguishes (that case offers no
## cta.next_stage); victory false is a defeat. Producer C's card is the withdrawal.
static func _t_classify_outcomes() -> Dictionary:
	var cases: Array = [
		{ "name": "victory",    "data": { "encounter_id": "e1", "victory": true,  "objectives_remaining": 0 }, "want": PendingResultService.OUTCOME_VICTORY },
		{ "name": "partial",    "data": { "encounter_id": "e1", "victory": true,  "objectives_remaining": 2 }, "want": PendingResultService.OUTCOME_PARTIAL },
		{ "name": "defeat",     "data": { "encounter_id": "e1", "victory": false, "objectives_remaining": 1 }, "want": PendingResultService.OUTCOME_DEFEAT },
		{ "name": "withdrawal", "data": { "run_type": "scout_return", "victory": false, "intel_count": 3 },    "want": PendingResultService.OUTCOME_WITHDRAWAL },
		{ "name": "standoff",   "data": { "run_type": "standoff", "standoff_outcome": "nobody_moved" },       "want": PendingResultService.OUTCOME_STANDOFF },
	]
	var mismatches: Array = []
	for c_v in cases:
		var c: Dictionary = c_v
		var got := PendingResultService.classify(_resolve_snap(c["data"]))
		if got != str(c["want"]):
			mismatches.append("%s: expected '%s', got '%s'" % [str(c["name"]), str(c["want"]), got])
	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


## The three resolve cards that must NOT become durable, and one non-resolve snapshot.
##
## The fallback scaffold is the important one. Producer F emits victory:false and nothing else,
## so it would otherwise read as a defeat — and it is reached only when Resolve was entered with
## nothing to show. Persisting it would turn an error card into a real recorded defeat that
## flow.continue then served back. It is excluded by the absence of the combat-stats block,
## which producers A and B always emit and F never does.
static func _t_classify_exclusions() -> Dictionary:
	var cases: Array = [
		{ "name": "contact card",     "snap": _resolve_snap({ "run_type": "contact_result", "verdict": "passed" }) },
		{ "name": "situation card",   "snap": _resolve_snap({ "run_type": "situation_result", "ase_awarded": 12 }) },
		{ "name": "fallback scaffold","snap": _resolve_snap({ "victory": false }) },
		{ "name": "sanctum snapshot", "snap": { "type": FlowStateIds.SANCTUM, "meta": { "t": 1 }, "data": { "victory": false }, "actions": {} } },
	]
	var mismatches: Array = []
	for c_v in cases:
		var c: Dictionary = c_v
		var got := PendingResultService.classify(c["snap"] as Dictionary)
		if not got.is_empty():
			mismatches.append("%s must not classify as a run outcome, got '%s'" % [str(c["name"]), got])
	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


# ---------------------------------------------------------------------------
# 2/3 — withdrawal, end to end
# ---------------------------------------------------------------------------

## Drives a real, successful stage.return_home. The escape roll is seeded from
## (realm seed, stage id, turn_count); the helper derives the same stream and picks the first
## turn_count that rolls a success, so no production value is nudged — the same technique
## tests/VentureCharacterizationTests.gd::_t_return_home_scout_return uses.
static func _drive_withdrawal(tag: String, ase_before: int = -1) -> Dictionary:
	var save_path := _fresh_save_path(tag)
	var runtime := FlowRuntime.new(_logger(), ConfigService.new(), save_path)
	runtime.boot()

	var cfg: Dictionary = runtime.config_service.get_balance()
	var options: Array = OnboardingService.build_fragment_options(runtime.flow_ctx.save_data, cfg)
	if options.is_empty():
		return { "ok": false, "error": "could not create deterministic starter fragment options" }
	OnboardingService.select_fragment(runtime.flow_ctx.save_data, cfg, str(options[0].get("virtue", "")))
	runtime.dispatch({ "type": "onboarding.fragment.confirm" })
	# Both prologues are marked complete IN SAVE DATA, not just in memory. The sibling suites
	# only force the keeper flag, because they never reboot; this one does, and flow.continue
	# checks Chapter One first (FlowRuntime.gd, the "flow.continue" arm). A player who has run
	# a realm has finished both, so this is the honest resumed state, not a shortcut around the
	# routing order.
	var ob_v: Variant = runtime.get_save_data().get("onboarding", {})
	if ob_v is Dictionary:
		(ob_v as Dictionary)["chapter_one_complete"]  = true
		(ob_v as Dictionary)["chapter_one_step"]      = OnboardingService.STEP_COMPLETE
		(ob_v as Dictionary)["keeper_intro_complete"] = true
		(ob_v as Dictionary)["keeper_intro_step"]     = "complete"
	runtime.dispatch({ "type": "flow.go_state", "to": "flow.sanctum" })

	var sanctum_v: Variant = runtime.get_save_data().get("sanctum", {})
	var roster_v: Variant = (sanctum_v as Dictionary).get("roster", []) if sanctum_v is Dictionary else []
	var roster: Array = roster_v if roster_v is Array else []
	if roster.is_empty() or not (roster[0] is Dictionary):
		return { "ok": false, "error": "roster empty after onboarding" }
	var echo_id := str((roster[0] as Dictionary).get("id", ""))

	runtime.dispatch({ "type": "sanctum.party.toggle", "payload": { "echo_id": echo_id } })
	runtime.dispatch({ "type": "flow.select_realm", "realm_id": "realm.01" })
	runtime.dispatch({ "type": "flow.select_stage", "stage_id": "stage.0" })
	runtime.dispatch({ "type": "flow.go_state", "to": "flow.stage_explore" })

	var flow_ctx: FlowContext = runtime.flow_ctx
	var realms_v: Variant = runtime.get_save_data().get("realms", {})
	var realm: Dictionary = (realms_v as Dictionary).get("realm.01", {}) if realms_v is Dictionary else {}
	var realm_seed := int(realm.get("seed", 0))
	var directive: Dictionary = runtime.directive_service.get_active_directive()
	var escape_threshold: int = maxi(0, 40 - int(directive.get("escape_bonus", 0)))

	var stage := RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		return { "ok": false, "error": "no active stage after entering exploration" }
	var emap_v: Variant = stage.get("explore_map", {})
	var explore_map: Dictionary = emap_v if emap_v is Dictionary else {}

	var chosen_turn := -1
	for candidate in range(0, 200):
		var probe := CampaignSeed.get_rng_from(realm_seed, "stage.escape.%s.%d" % [flow_ctx.stage_id, candidate])
		if probe.randi_range(0, 100) > escape_threshold:
			chosen_turn = candidate
			break
	if chosen_turn < 0:
		return { "ok": false, "error": "no turn_count in 0..199 produced a successful escape roll" }
	explore_map["turn_count"] = chosen_turn
	stage["explore_map"] = explore_map
	RealmService.write_stage_back(flow_ctx, stage)

	if ase_before >= 0:
		runtime.get_save_data()["economy"]["ase"] = ase_before
	var card: Dictionary = runtime.dispatch({ "type": "stage.return_home" })
	if str(card.get("type", "")) != FlowStateIds.RESOLVE:
		return { "ok": false, "error": "return_home did not publish a resolve card, got '%s'" % str(card.get("type", "")) }
	return { "ok": true, "runtime": runtime, "save_path": save_path, "card": card }


## The withdrawal result is written, and it carries the two values that used to live ONLY in
## FlowContext.pending_scout_return_ase / _intel_count — fields the file itself documents as
## "never persisted to save" and which the dispatch closure zeroes one dispatch later.
static func _t_withdrawal_captured() -> Dictionary:
	var env := _drive_withdrawal("wd_cap")
	if not bool(env.get("ok", false)):
		return env
	var runtime: FlowRuntime = env["runtime"]
	var card: Dictionary = env["card"]
	var card_data := _data_of(card)

	var pr := PendingResultService.read(runtime.get_save_data())
	var mismatches: Array = []
	if pr.is_empty():
		return { "ok": false, "error": "no durable result written for a successful withdrawal" }
	if str(pr.get("outcome", "")) != PendingResultService.OUTCOME_WITHDRAWAL:
		mismatches.append("expected outcome '%s', got '%s'" % [PendingResultService.OUTCOME_WITHDRAWAL, str(pr.get("outcome", ""))])
	if int(pr.get("version", 0)) != PendingResultService.RESULT_VERSION:
		mismatches.append("expected version %d, got %s" % [PendingResultService.RESULT_VERSION, str(pr.get("version", ""))])
	if str(pr.get("source", "")) != "scout_return":
		mismatches.append("expected source 'scout_return', got '%s'" % str(pr.get("source", "")))
	if str(pr.get("realm_id", "")) != "realm.01":
		mismatches.append("expected realm_id 'realm.01', got '%s'" % str(pr.get("realm_id", "")))
	var intel_v: Variant = pr.get("intel", {})
	var intel: Dictionary = intel_v if intel_v is Dictionary else {}
	if int(intel.get("intel_count", -1)) != int(card_data.get("intel_count", -2)):
		mismatches.append("durable intel_count %s does not match the card's %s" % [str(intel.get("intel_count", "")), str(card_data.get("intel_count", ""))])
	var econ_v: Variant = pr.get("economy", {})
	var econ: Dictionary = econ_v if econ_v is Dictionary else {}
	if int(econ.get("ase_awarded", -1)) != int(card_data.get("ase_awarded", -2)):
		mismatches.append("durable ase_awarded %s does not match the card's %s" % [str(econ.get("ase_awarded", "")), str(card_data.get("ase_awarded", ""))])
	# The volatile source of those two numbers is already gone by the end of the dispatch —
	# which is exactly why the durable copy had to be taken inside it.
	if runtime.flow_ctx.pending_scout_return_ase != 0 or runtime.flow_ctx.pending_scout_return_intel_count != 0:
		mismatches.append("expected the volatile scout one-shots consumed by the end of the dispatch")
	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


## THE QUIT. A second FlowRuntime is constructed on the same file and booted — the result has
## to come back through SaveService's JSON round trip. flow.continue must then land on the card
## rather than the Sanctum, and the replayed card must carry the same keys and the same figures.
static func _t_withdrawal_survives_quit() -> Dictionary:
	var env := _drive_withdrawal("wd_quit")
	if not bool(env.get("ok", false)):
		return env
	var card: Dictionary = env["card"]
	var card_data := _data_of(card)
	var save_path: String = env["save_path"]

	var rebooted := _reboot(save_path)
	var mismatches: Array = []
	if not PendingResultService.has_pending(rebooted.get_save_data()):
		return { "ok": false, "error": "the durable result did not survive the reboot — save.flow.pending_result is empty in a runtime booted from the file" }

	var replayed: Dictionary = rebooted.dispatch({ "type": "flow.continue" })
	if str(replayed.get("type", "")) != FlowStateIds.RESOLVE:
		return { "ok": false, "error": "flow.continue with a pending result published '%s', expected %s" % [str(replayed.get("type", "")), FlowStateIds.RESOLVE] }

	var replayed_data := _data_of(replayed)
	if _sorted_keys(replayed_data) != _sorted_keys(card_data):
		mismatches.append("replayed card data keys %s differ from the original %s" % [str(_sorted_keys(replayed_data)), str(_sorted_keys(card_data))])
	if str(replayed_data.get("run_type", "")) != "scout_return":
		mismatches.append("expected the replayed card to keep run_type 'scout_return', got '%s'" % str(replayed_data.get("run_type", "")))
	if int(replayed_data.get("intel_count", -1)) != int(card_data.get("intel_count", -2)):
		mismatches.append("replayed intel_count %s != original %s" % [str(replayed_data.get("intel_count", "")), str(card_data.get("intel_count", ""))])
	if int(replayed_data.get("ase_awarded", -1)) != int(card_data.get("ase_awarded", -2)):
		mismatches.append("replayed ase_awarded %s != original %s" % [str(replayed_data.get("ase_awarded", "")), str(card_data.get("ase_awarded", ""))])
	# meta.t is this dispatch's tick, never the stored one — the snapshot contract requires it.
	var meta_v: Variant = replayed.get("meta", {})
	var meta: Dictionary = meta_v if meta_v is Dictionary else {}
	if not meta.has("t"):
		mismatches.append("replayed card has no meta.t")
	# The realm/stage context the card acts on must come back too, or its cta could not settle.
	if rebooted.flow_ctx.realm_id != "realm.01":
		mismatches.append("expected realm_id restored to 'realm.01', got '%s'" % rebooted.flow_ctx.realm_id)
	if rebooted.flow_ctx.stage_id.is_empty():
		mismatches.append("expected stage_id restored from the durable result, got ''")
	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


## D-110: the forced-leave card keeps `actors[].out` and `thread_marked` through a save-file round trip and the
## producer G replay (`PendingResultService.build_snapshot`). The fixture save is a test shape, so this is the file
## round trip plus the replay, not a full boot; the boot routing is proved by the quit tests above.
static func _t_forced_leave_survives_quit() -> Dictionary:
	var rt := StageBondInterruptTests._rt_second_stop(2, 1)
	rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "abandon" })
	var card := _data_of(rt.flow_ctx.last_snapshot)
	var errs: Array = []
	if StageBondInterruptTests._out_ids(card).size() != 2 or not (card.get("thread_marked", null) is bool and bool(card["thread_marked"])):
		errs.append("fixture card lacks out marks or thread_marked")
	var path := _fresh_save_path("forced_leave_quit")
	if not SaveService.save_to_file(path, rt.flow_ctx.save_data, null, 0):
		return { "ok": false, "error": "save refused" }
	var ctx2 := FlowContext.new()
	ctx2.save_data = SaveService.load_from_file(path, null, 0)["data"]
	TestSaveHarness.remove_save_artifacts(path)
	var replayed := _data_of(PendingResultService.build_snapshot(ctx2, 40))
	if str(replayed.get("run_type", "")) != "all_benched":
		errs.append("replayed run_type '%s'" % str(replayed.get("run_type", "")))
	if StageBondInterruptTests._out_ids(replayed) != StageBondInterruptTests._out_ids(card):
		errs.append("out ids after the round trip: %s, want %s" % [str(StageBondInterruptTests._out_ids(replayed)), str(StageBondInterruptTests._out_ids(card))])
	if not (replayed.get("thread_marked", null) is bool and bool(replayed["thread_marked"])):
		errs.append("thread_marked after the round trip: %s" % str(replayed.get("thread_marked", "absent")))
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


## D-111: a real fight card carries `bond_changes` (rows agree with the saved bonds), and the key survives a quit.
## Every pair starts at 9, one point under the first tier line, so a won fight's positive triggers cross it.
static func _t_bond_changes_survive_quit() -> Dictionary:
	return _bond_changes_quit("pr_bond_changes", 9)


## QA F8: the same fight with every pair on the rival side. A won fight lifts them, so a row that crosses runs from a negative
## tier toward zero; the negative ints and the rival type must come back after the quit.
static func _t_rival_bond_changes_survive_quit() -> Dictionary:
	return _bond_changes_quit("pr_bond_changes_rival", RIVAL_START)


const RIVAL_START := -31  # tier -2 and a rival (cuts 10, 30, ...; rival_max -30): a lift of the fight crosses toward the next tier


static func _bond_changes_quit(save_name: String, start: int) -> Dictionary:
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, save_name)
	if env.is_empty():
		return { "ok": false, "error": "encounter setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var ectx: EncounterContext = env["ectx"]
	var save_path: String = runtime.save_path
	var ob_v: Variant = runtime.get_save_data().get("onboarding", {})
	if ob_v is Dictionary:
		(ob_v as Dictionary)["chapter_one_complete"]  = true
		(ob_v as Dictionary)["chapter_one_step"]      = OnboardingService.STEP_COMPLETE
		(ob_v as Dictionary)["keeper_intro_complete"] = true
		(ob_v as Dictionary)["keeper_intro_step"]     = "complete"
	var ids: Array = []
	for a_v in ectx.actors:
		if a_v is Dictionary and str((a_v as Dictionary).get("faction", "")) == "echo":
			ids.append(str((a_v as Dictionary)["id"]))
	var bonds: Array = []
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			bonds = BondService.apply_pair_changes(bonds, [{ "a": ids[i], "b": ids[j], "delta": start }], {}, null, 0)
	(runtime.get_save_data()["sanctum"] as Dictionary)["bonds"] = bonds
	FlowFingerprintTests._drive_and_capture(runtime, ectx, 30)

	var card: Dictionary = runtime.flow_ctx.last_snapshot
	var data := _data_of(card)
	var errs: Array = []
	if not bool(data.get("victory", false)):
		return { "ok": false, "error": "fixture fight was not won" }
	var rows_v: Variant = data.get("bond_changes", null)
	if not (rows_v is Array) or (rows_v as Array).is_empty():
		return { "ok": false, "error": "a won fight with every pair one point under a tier line has no bond_changes" }
	var cfg := ConfigService.get_bond_cfg(runtime.config_service)
	var saved: Array = (runtime.get_save_data()["sanctum"] as Dictionary)["bonds"]
	for r_v in (rows_v as Array):
		var r: Dictionary = r_v
		var v: Dictionary = BondService.view(saved, cfg, str(r["a_id"]), str(r["b_id"]))
		if int(r["tier_to"]) != int(v["tier"]) or str(r["tier_to_name"]) != str(v["tier_name"]) or str(r["bond_type"]) != str(v["type"]):
			errs.append("row %s|%s disagrees with the saved bond" % [str(r["a_id"]), str(r["b_id"])])
		if start > 0 and (int(r["tier_from"]) != 0 or not bool(r["crossed"])):
			errs.append("row %s|%s should cross from tier 0" % [str(r["a_id"]), str(r["b_id"])])
		if start < 0 and (int(r["tier_from"]) >= 0 or int(r["tier_to"]) > 0 or str(r["bond_type"]) == "friend"):
			errs.append("rival row %s|%s: tier %d -> %d, type %s" % [str(r["a_id"]), str(r["b_id"]), int(r["tier_from"]), int(r["tier_to"]), str(r["bond_type"])])
	var pr := PendingResultService.read(runtime.get_save_data())
	if JSON.stringify((pr.get("resolve_data", {}) as Dictionary).get("bond_changes", null)) != JSON.stringify(rows_v):
		errs.append("the durable resolve_data lacks the card's bond_changes")

	var rebooted := _reboot(save_path)
	var replayed := _data_of(rebooted.dispatch({ "type": "flow.continue" }))
	if replayed.get("bond_changes", null) != rows_v:
		errs.append("bond_changes after the quit: %s" % JSON.stringify(replayed.get("bond_changes", null)))
	elif typeof(((replayed["bond_changes"] as Array)[0] as Dictionary)["tier_to"]) != TYPE_INT \
			or typeof(((replayed["bond_changes"] as Array)[0] as Dictionary)["tier_from"]) != TYPE_INT:
		errs.append("tier_from or tier_to is not an int after the quit")
	if replayed.has("bond_changes_more") != data.has("bond_changes_more") or int(replayed.get("bond_changes_more", 0)) != int(data.get("bond_changes_more", 0)):
		errs.append("bond_changes_more after the quit differs")
	return { "ok": errs.is_empty(), "error": " | ".join(errs) }


## Pressing the card's cta.continue publishes a non-resolve snapshot, which consumes the result.
## A LATER flow.continue must then behave normally and reach the Sanctum. Without the
## consumption the player would be trapped on the resolve card forever.
static func _t_consumed_on_leaving_resolve() -> Dictionary:
	var env := _drive_withdrawal("wd_consume")
	if not bool(env.get("ok", false)):
		return env
	var save_path: String = env["save_path"]

	var rebooted := _reboot(save_path)
	rebooted.dispatch({ "type": "flow.continue" })

	var mismatches: Array = []
	var left: Dictionary = rebooted.dispatch({ "type": "flow.go_state", "to": FlowStateIds.SANCTUM })
	if str(left.get("type", "")) != FlowStateIds.SANCTUM:
		mismatches.append("cta.continue did not reach the Sanctum, got '%s'" % str(left.get("type", "")))
	if PendingResultService.has_pending(rebooted.get_save_data()):
		mismatches.append("the durable result was not consumed on leaving the resolve card")

	# And it stays consumed across another quit: the next session goes to the Sanctum.
	var again := _reboot(save_path)
	if PendingResultService.has_pending(again.get_save_data()):
		mismatches.append("the consumption was not persisted — a rebooted runtime still sees a pending result")
	var next_snap: Dictionary = again.dispatch({ "type": "flow.continue" })
	if str(next_snap.get("type", "")) != FlowStateIds.SANCTUM:
		mismatches.append("after consumption flow.continue should reach the Sanctum, got '%s'" % str(next_snap.get("type", "")))
	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


# ---------------------------------------------------------------------------
# 2 — combat, end to end
# ---------------------------------------------------------------------------

## A REAL encounter driven to its end through the production dispatch loop, then quit and
## resumed. Reuses tests/FlowFingerprintTests.gd's setup and driver rather than keeping a second
## copy of them — the same cross-call tests/CombatBaselineTests.gd already makes.
##
## The outcome is not hard-coded: whichever of victory/partial/defeat this seed produces, the
## durable record must match the card, survive the reboot, and replay with the same keys.
static func _t_combat_survives_quit() -> Dictionary:
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "pr_combat")
	if env.is_empty():
		return { "ok": false, "error": "encounter setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var ectx: EncounterContext = env["ectx"]
	var save_path: String = runtime.save_path
	# Same reason as _drive_withdrawal: this test reboots, and flow.continue checks the two
	# prologues before anything else. Set before the drive so the flush carries them.
	var ob_v: Variant = runtime.get_save_data().get("onboarding", {})
	if ob_v is Dictionary:
		(ob_v as Dictionary)["chapter_one_complete"]  = true
		(ob_v as Dictionary)["chapter_one_step"]      = OnboardingService.STEP_COMPLETE
		(ob_v as Dictionary)["keeper_intro_complete"] = true
		(ob_v as Dictionary)["keeper_intro_step"]     = "complete"

	FlowFingerprintTests._drive_and_capture(runtime, ectx, 30)

	var card: Dictionary = runtime.flow_ctx.last_snapshot
	if str(card.get("type", "")) != FlowStateIds.RESOLVE:
		return { "ok": false, "error": "combat did not conclude on a resolve card, got '%s'" % str(card.get("type", "")) }
	var card_data := _data_of(card)

	var pr := PendingResultService.read(runtime.get_save_data())
	var mismatches: Array = []
	if pr.is_empty():
		return { "ok": false, "error": "no durable result written at the end of a real combat" }
	var outcome := str(pr.get("outcome", ""))
	if not (outcome in [PendingResultService.OUTCOME_VICTORY, PendingResultService.OUTCOME_PARTIAL, PendingResultService.OUTCOME_DEFEAT]):
		mismatches.append("combat produced outcome '%s', expected one of victory/partial/defeat" % outcome)
	if str(pr.get("source", "")) != "combat":
		mismatches.append("expected source 'combat', got '%s'" % str(pr.get("source", "")))
	if str(pr.get("encounter_id", "")) != str(card_data.get("encounter_id", "")):
		mismatches.append("durable encounter_id '%s' != card's '%s'" % [str(pr.get("encounter_id", "")), str(card_data.get("encounter_id", ""))])
	var econ_v: Variant = pr.get("economy", {})
	var econ: Dictionary = econ_v if econ_v is Dictionary else {}
	if int(econ.get("ase_awarded", -1)) != int(card_data.get("ase_awarded", -2)):
		mismatches.append("durable ase_awarded %s != card's %s" % [str(econ.get("ase_awarded", "")), str(card_data.get("ase_awarded", ""))])
	if str(econ.get("rank", "")) != str(card_data.get("rank", "")):
		mismatches.append("durable rank '%s' != card's '%s'" % [str(econ.get("rank", "")), str(card_data.get("rank", ""))])
	var emo_v: Variant = pr.get("emotion_summary", [])
	var emo: Array = emo_v if emo_v is Array else []
	var card_emo_v: Variant = card_data.get("emotion_summary", [])
	var card_emo: Array = card_emo_v if card_emo_v is Array else []
	if emo.size() != card_emo.size():
		mismatches.append("durable emotion_summary has %d rows, card has %d" % [emo.size(), card_emo.size()])

	# THE QUIT.
	var rebooted := _reboot(save_path)
	if not PendingResultService.has_pending(rebooted.get_save_data()):
		mismatches.append("the combat result did not survive the reboot")
	else:
		var replayed: Dictionary = rebooted.dispatch({ "type": "flow.continue" })
		if str(replayed.get("type", "")) != FlowStateIds.RESOLVE:
			mismatches.append("flow.continue after a combat quit published '%s', expected %s" % [str(replayed.get("type", "")), FlowStateIds.RESOLVE])
		else:
			var replayed_data := _data_of(replayed)
			if _sorted_keys(replayed_data) != _sorted_keys(card_data):
				mismatches.append("replayed combat card keys %s differ from the original %s" % [str(_sorted_keys(replayed_data)), str(_sorted_keys(card_data))])
			if bool(replayed_data.get("victory", not bool(card_data.get("victory", false)))) != bool(card_data.get("victory", false)):
				mismatches.append("replayed victory flag does not match the original")
			var r_actions_v: Variant = replayed.get("actions", {})
			var r_actions: Dictionary = r_actions_v if r_actions_v is Dictionary else {}
			var c_actions_v: Variant = card.get("actions", {})
			var c_actions: Dictionary = c_actions_v if c_actions_v is Dictionary else {}
			if _sorted_keys(r_actions) != _sorted_keys(c_actions):
				mismatches.append("replayed action slots %s differ from the original %s" % [str(_sorted_keys(r_actions)), str(_sorted_keys(c_actions))])

	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


# ---------------------------------------------------------------------------
# 4 — first write wins
# ---------------------------------------------------------------------------

## `result_id` and `created_t` name the moment the run ended. Republishing the card — a refresh,
## a rebuild, a second validation pass — must not move them. Same shape as
## StageSettlementService's `settled` receipt, and the reason the capture is safe to run on
## EVERY dispatch.
static func _t_first_write_wins() -> Dictionary:
	var env := _drive_withdrawal("wd_once")
	if not bool(env.get("ok", false)):
		return env
	var runtime: FlowRuntime = env["runtime"]
	var card: Dictionary = env["card"]

	var before := PendingResultService.read(runtime.get_save_data()).duplicate(true)
	if before.is_empty():
		return { "ok": false, "error": "nothing captured to re-capture" }

	var again := PendingResultService.capture_or_consume(runtime.flow_ctx, card, 99999)
	var after := PendingResultService.read(runtime.get_save_data())

	var mismatches: Array = []
	if not again.is_empty():
		mismatches.append("a second capture of the same card reported '%s', expected no action" % again)
	if str(after.get("result_id", "")) != str(before.get("result_id", "")):
		mismatches.append("result_id was re-stamped: '%s' -> '%s'" % [str(before.get("result_id", "")), str(after.get("result_id", ""))])
	if int(after.get("created_t", -1)) != int(before.get("created_t", -2)):
		mismatches.append("created_t was re-stamped: %s -> %s" % [str(before.get("created_t", "")), str(after.get("created_t", ""))])
	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


# ---------------------------------------------------------------------------
# 5 — D84: the consequences of the run are captured WITH the card
# ---------------------------------------------------------------------------

## THE CADENCE PIN. The bond hooks and the Thread segment used to run in the
## `flow.complete_stage` dispatch — after this card was published, and in the dispatch that
## consumes it — so `bond_outcome` was always `{}` and `thread_outcome` never named this run's
## segment. They now run in the dispatch that ends the fight.
##
## Three claims, all on one real combat driven through the production dispatch loop:
##   1. `bond_outcome` is populated on a victory, at capture time, with THIS fight's figures
##      (its echo count must match the card's own actor rows).
##   2. On a stage-clearing victory `thread_outcome.segment` names the segment this run added.
##   3. The Thread segment is still STAGE cadence: the `flow.complete_stage` that follows must
##      not append a second segment for the same stage.
static func _t_bond_and_thread_cadence() -> Dictionary:
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "pr_d84")
	if env.is_empty():
		return { "ok": false, "error": "encounter setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var ectx: EncounterContext = env["ectx"]

	# The shared harness builds a generated multi-objective stage, so its fight classifies as
	# "partial" and clears no stage. Mark the stage's other objectives done so this fight is the
	# LAST one — that is the only card that offers cta.next_stage, and therefore the only card a
	# Thread segment belongs to. Read at snapshot time only
	# (EncounterSnapshotBuilder._count_remaining_required_objectives); nothing about the fight,
	# the rewards or the RNG draw order depends on it.
	var _stage_ref := _first_stage(runtime.flow_ctx)
	if _stage_ref.is_empty():
		return { "ok": false, "error": "harness stage not found — cannot force a stage-clearing victory" }
	var _objs_v: Variant = _stage_ref.get("objectives", [])
	var _objs: Array = _objs_v if _objs_v is Array else []
	for _o_v in _objs:
		if _o_v is Dictionary:
			(_o_v as Dictionary)["completed"] = true

	FlowFingerprintTests._drive_and_capture(runtime, ectx, 30)

	var card: Dictionary = runtime.flow_ctx.last_snapshot
	if str(card.get("type", "")) != FlowStateIds.RESOLVE:
		return { "ok": false, "error": "combat did not conclude on a resolve card, got '%s'" % str(card.get("type", "")) }

	var pr := PendingResultService.read(runtime.get_save_data())
	if pr.is_empty():
		return { "ok": false, "error": "no durable result written at the end of a real combat" }

	var outcome := str(pr.get("outcome", ""))
	var bond_v: Variant = pr.get("bond_outcome", {})
	var bond: Dictionary = bond_v if bond_v is Dictionary else {}
	var thread_v: Variant = pr.get("thread_outcome", {})
	var thread: Dictionary = thread_v if thread_v is Dictionary else {}
	var mismatches: Array = []

	if outcome == PendingResultService.OUTCOME_DEFEAT:
		# A defeat fires no bond hook and clears no stage — the same reachable set the two old
		# call sites had. Nothing to record, and recording something would be an invention.
		if not bond.is_empty():
			mismatches.append("a defeat recorded a bond_outcome: %s" % JSON.stringify(bond))
	else:
		if bond.is_empty():
			mismatches.append("bond_outcome is empty on a %s — the hooks did not run before the capture" % outcome)
		else:
			var trig_v: Variant = bond.get("triggers", {})
			var trig: Dictionary = trig_v if trig_v is Dictionary else {}
			if str(trig.get("outcome", "")) != "win":
				mismatches.append("bond_outcome.triggers.outcome expected 'win', got '%s'" % str(trig.get("outcome", "")))
			var card_actors_v: Variant = _data_of(card).get("actors", [])
			var card_actors: Array = card_actors_v if card_actors_v is Array else []
			var card_echoes := 0
			for a_v in card_actors:
				if a_v is Dictionary and str((a_v as Dictionary).get("faction", "")) == "echo":
					card_echoes += 1
			if int(trig.get("echo_count", -1)) != card_echoes:
				mismatches.append("bond_outcome counted %s echoes, the card shows %d — it is not this fight" \
					% [str(trig.get("echo_count", "")), card_echoes])
			if not bond.has("aftermath") or not bond.has("rivals"):
				mismatches.append("bond_outcome is missing a hook: keys %s" % str(bond.keys()))

	var seg_v: Variant = thread.get("segment", {})
	var seg: Dictionary = seg_v if seg_v is Dictionary else {}
	if outcome == PendingResultService.OUTCOME_VICTORY:
		if seg.is_empty():
			mismatches.append("a stage-clearing victory recorded no thread_outcome.segment")
		elif int(thread.get("segments", 0)) < 1:
			mismatches.append("thread_outcome.segments did not count the segment just contributed")

		# STAGE CADENCE HOLDS. The card's own cta.next_stage dispatch must not add a second
		# segment for the stage the fight already contributed.
		var realm_before: Dictionary = RealmService.get_active(runtime.flow_ctx)
		var segs_before: int = (realm_before.get("realm_recovery_segments", []) as Array).size()
		runtime.dispatch({ "type": "flow.complete_stage" })
		var realms_v: Variant = runtime.get_save_data().get("realms", {})
		var realms: Dictionary = realms_v if realms_v is Dictionary else {}
		var realm_after_v: Variant = realms.get("realm.01", {})
		var realm_after: Dictionary = realm_after_v if realm_after_v is Dictionary else {}
		var segs_after: int = (realm_after.get("realm_recovery_segments", []) as Array).size()
		if segs_after != segs_before:
			mismatches.append("flow.complete_stage appended a SECOND recovery segment for the same stage: %d -> %d" \
				% [segs_before, segs_after])
	else:
		if not seg.is_empty():
			mismatches.append("a %s contributed a recovery segment: %s" % [outcome, JSON.stringify(seg)])

	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


## A short fight with a real situation and objective. Adjust actor stats only in the fixture.
static func _objective_fight(tag: String, second_required: bool, has_second: bool = true,
		ends_realm: bool = false, prepare: Callable = Callable(), max_rounds: int = 14) -> Dictionary:
	var env := FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, tag)
	if env.is_empty():
		return {}
	var runtime: FlowRuntime = env["runtime"]
	var ctx := runtime.flow_ctx
	var realm := RealmService.get_active(ctx)
	var stage := _first_stage(ctx)
	if stage.is_empty() or int(realm.get("stage_count", 0)) < 2:
		return {}
	if ends_realm:
		realm["stage_count"] = 1
		(realm["stages"] as Array).resize(1)
	ctx.encounter_ctx = null
	ctx.encounter_machine = null
	var onboarding: Dictionary = ctx.save_data["onboarding"]
	onboarding["chapter_one_complete"] = true
	onboarding["chapter_one_step"] = OnboardingService.STEP_COMPLETE
	onboarding["keeper_intro_complete"] = true
	onboarding["keeper_intro_step"] = "complete"
	(runtime.config_service._balance["data"] as Dictionary)["inventory"] = InventoryServiceTests._cfg(2, 2, 5)

	var fight := SituationModel.make("sit.test_fight", SituationModel.TYPE_COMBAT, 0, 5, 1, true, 0)
	var situations := [fight]
	var objectives := [ObjectiveModel.make(0, ObjectiveModel.TYPE_COMBAT, 1, {})]
	if has_second:
		situations.append(SituationModel.make("sit.test_second", SituationModel.TYPE_COMBAT, 8, 5, 2, true, 1))
		objectives.append(ObjectiveModel.make(1, ObjectiveModel.TYPE_COMBAT, 2, {}, false, second_required))
	stage["explore_map"] = StageExploreModel.make(
		StageExploreModel.MIN_WIDTH, StageExploreModel.MIN_HEIGHT, situations, {}, fight["pos"])
	stage["objectives"] = objectives
	if not second_required:
		EarningsService.record_item(stage, "sit.test_find", "a", ItemPacksTests._entry("ph_armor_a"))
	else:
		ctx.save_data["sanctum"]["active_vow"] = { "vow_id": "tikoro_nko_agyina", "tier": 1 }

	runtime.dispatch({ "type": "flow.select_stage", "stage_id": "stage.0" })
	var explore := runtime.dispatch({ "type": "flow.go_state", "to": FlowStateIds.STAGE_EXPLORE })
	var arrival := runtime.dispatch(explore["actions"]["cta.advance_turn"])
	var engage: Dictionary = arrival["actions"].get("cta.engage_situation", {})
	if engage.get("situation_id") != fight["id"]:
		return {}
	runtime.dispatch(engage)
	var encounter := ctx.encounter_ctx
	if encounter == null:
		return {}
	for actor: Dictionary in encounter.actors:
		var stats: Dictionary = actor["stats"]
		if actor["faction"] == "echo":
			stats["atk"] = 50
			stats["speed"] = 99
			actor["speed"] = 99
			actor["morale"] = 80
			actor["fear"] = 0
		elif actor["faction"] == "enemy":
			stats["atk"] = 0
			stats["def"] = 0
			actor["current_hp"] = 1
	if prepare.is_valid():
		prepare.call(runtime, encounter)
	FlowFingerprintTests._drive_and_capture(runtime, encounter, max_rounds)
	return { "runtime": runtime, "card": ctx.last_snapshot }


static func _t_final_combat_objective_once() -> Dictionary:
	var failures: Array[String] = []
	for slot: String in ["cta.next_stage", "cta.continue", "reload"]:
		var env := _objective_fight("pr_once_" + slot, false, slot != "cta.next_stage")
		if env.is_empty():
			return { "ok": false, "error": "Could not enter the objective fight" }
		var runtime: FlowRuntime = env["runtime"]
		var card: Dictionary = env["card"]
		var stage := _first_stage(runtime.flow_ctx)
		var pending := PendingResultService.read(runtime.get_save_data())
		if int(stage["explore_map"]["objectives_found"]) != 1 or not bool(stage["objectives"][0]["completed"]) \
				or pending.get("outcome") != PendingResultService.OUTCOME_VICTORY:
			return { "ok": false, "error": "%s did not record one objective and a stage victory" % slot }
		var has_optional := slot != "cta.next_stage"
		if slot == "reload":
			runtime = _reboot(runtime.save_path)
			(runtime.config_service._balance["data"] as Dictionary)["inventory"] = InventoryServiceTests._cfg(2, 2, 5)
			card = runtime.dispatch({ "type": "flow.continue" })
			stage = _first_stage(runtime.flow_ctx)
			if stage.is_empty() or card.get("type") != FlowStateIds.RESOLVE:
				return { "ok": false, "error": "Reload did not restore the victory card and stage" }
		var action_slot := "cta.next_stage" if slot == "reload" else slot
		var action: Dictionary = card.get("actions", {}).get(action_slot, {})
		var data := _data_of(card)
		if action.get("type") != "flow.complete_stage" or int(data.get("objectives_remaining", -1)) != 0 \
				or (data.get("items", {}).get("kept", []) as Array).size() != 1:
			return { "ok": false, "error": "%s did not offer stage completion with one item" % slot }
		var save := runtime.get_save_data()
		var realm := RealmService.get_active(runtime.flow_ctx)
		var before := [int(save["economy"]["ase"]), int(save["economy"]["ekwan"]), _save_generation(save)]
		var out := runtime.dispatch(action)
		var expected_destination := FlowStateIds.SANCTUM if slot == "cta.continue" else FlowStateIds.STAGE_MAP
		if out.get("type") != expected_destination or int(realm["current_stage_index"]) != 1:
			failures.append("%s did not advance one stage and reach %s" % [slot, expected_destination])
		var map: Dictionary = stage["explore_map"]
		if int(map["objectives_found"]) != 1 or not bool(map["situations"][0]["resolved"]) \
				or not bool(map["situations"][0]["revealed"]) or not bool(stage["objectives"][0]["completed"]):
			failures.append("%s expected count 1 after Resolve, got %s" % [slot, map["objectives_found"]])
		if has_optional and (bool(stage["objectives"][1]["completed"]) or map["party_state"] == StageExploreModel.STATE_COMPLETE):
			failures.append("%s marked the unplayed optional objective or full map complete" % slot)
		if not has_optional and map["party_state"] != StageExploreModel.STATE_COMPLETE:
			failures.append("%s did not mark the fully cleared map complete" % slot)
		var rows := EarningsService.rows_of(stage)
		var item := EarningsService.row_of(stage, "item:sit.test_find:a")
		if rows.size() != 2 or not EarningsService.has_row(stage, "obj:0:0") or not bool(item.get("settled", false)) \
				or item["items"][0]["fate"] != "carried" or InventoryService.held_pieces(save).size() != 1:
			failures.append("%s did not settle one objective row and one item" % slot)
		if int(save["economy"]["ase"]) != before[0] + int(data["stage_payout_ase"]) \
				or int(save["economy"]["ekwan"]) != before[1] + int(data["stage_payout_ekwan"]) \
				or _save_generation(save) != before[2] + 1 or PendingResultService.has_pending(save):
			failures.append("%s did not pay the preview and clear the result in one save" % slot)
		var settled := save.duplicate(true)
		runtime.dispatch(action)
		if save != settled:
			failures.append("%s replay changed the save (stage index %s, expected 1)" % [slot, realm["current_stage_index"]])
	return { "ok": failures.is_empty(), "error": " | ".join(failures) }


static func _t_partial_combat_return_once() -> Dictionary:
	var env := _objective_fight("pr_partial_once", true)
	if env.is_empty():
		return { "ok": false, "error": "Could not enter the non-final fight" }
	var runtime: FlowRuntime = env["runtime"]
	var card: Dictionary = env["card"]
	var save := runtime.get_save_data()
	var pending := PendingResultService.read(save)
	var actions: Dictionary = card.get("actions", {})
	var action: Dictionary = actions.get("cta.continue", {})
	if pending.get("outcome") != PendingResultService.OUTCOME_PARTIAL or actions.has("cta.next_stage") \
			or action.get("to") != FlowStateIds.STAGE_EXPLORE:
		return { "ok": false, "error": "Non-final victory did not offer Return to Exploration" }
	var economy: Dictionary = save["economy"].duplicate(true)
	var generation := _save_generation(save)
	var honors_before := int(save["sanctum"].get("vow_stats", {}).get("honors", 0))
	var explore := runtime.dispatch(action)
	var stage := _first_stage(runtime.flow_ctx)
	if explore.get("type") != FlowStateIds.STAGE_EXPLORE or int(_data_of(explore).get("objectives_found", -1)) != 1 \
			or not bool(stage["objectives"][0]["completed"]) or bool(stage["objectives"][1]["completed"]) \
			or EarningsService.rows_of(stage).size() != 1 or int(RealmService.get_active(runtime.flow_ctx)["current_stage_index"]) != 0 \
			or economy != save["economy"] or PendingResultService.has_pending(save) \
			or _save_generation(save) != generation + 1 or int(save["sanctum"]["vow_stats"]["honors"]) != honors_before + 1:
		return { "ok": false, "error": "First return did not preserve the objective and apply the Vow in one save" }
	var returned := save.duplicate(true)
	runtime.dispatch(action)
	return { "ok": save == returned, "error": "Repeating Return to Exploration applied the Vow and saved again" }


static func _t_realm_end_and_explore_completion_once() -> Dictionary:
	var env := _objective_fight("pr_end_once", false, false, true)
	var action: Dictionary = env.get("card", {}).get("actions", {}).get("cta.continue", {})
	if action.get("type") != "flow.complete_stage":
		return { "ok": false, "error": "Realm-ending fight did not offer stage completion" }
	var runtime: FlowRuntime = env["runtime"]
	var save := runtime.get_save_data()
	var realm := RealmService.get_active(runtime.flow_ctx)
	var generation := _save_generation(save)
	var out := runtime.dispatch(action)
	if out.get("type") != FlowStateIds.REALM_SELECT or not bool(realm["is_completed"]) \
			or int(realm["current_stage_index"]) != 1 or _save_generation(save) != generation + 1:
		return { "ok": false, "error": "The last stage did not complete the Realm in one save" }
	var completed := save.duplicate(true)
	runtime.dispatch(action)
	if save != completed or runtime.flow_ctx.last_snapshot.get("type") != FlowStateIds.REALM_SELECT:
		return { "ok": false, "error": "Repeating realm completion changed the save or screen" }

	env = VentureCharacterizationTests._setup_stage_env("pr_explore_once")
	if not bool(env.get("ok", false)):
		return env
	runtime = env["runtime"]
	realm = RealmService.get_active(runtime.flow_ctx)
	var stage := _first_stage(runtime.flow_ctx)
	stage["objectives"] = [ObjectiveModel.make(0, ObjectiveModel.TYPE_RECOVER, 1, {}, true)]
	out = runtime.dispatch({ "type": "flow.go_state", "to": FlowStateIds.STAGE_EXPLORE })
	action = out.get("actions", {}).get("cta.proceed_to_stage_map", {})
	if action.get("type") != "flow.complete_stage" or runtime.flow_ctx.encounter_ctx != null:
		return { "ok": false, "error": "Exploration did not offer Stage Complete without a fight" }
	save = runtime.get_save_data()
	generation = _save_generation(save)
	out = runtime.dispatch(action)
	if out.get("type") != FlowStateIds.STAGE_MAP or int(realm["current_stage_index"]) != 1 \
			or not bool(stage["settlement_receipt"]["settled"]) or _save_generation(save) != generation + 1:
		return { "ok": false, "error": "Stage Complete without a fight did not pay and advance in one save" }
	completed = save.duplicate(true)
	runtime.dispatch(action)
	return { "ok": save == completed, "error": "Repeating Stage Complete without a fight changed the save" }


static func _save_generation(save: Dictionary) -> int:
	return int(save["meta"].get("save_generation", 0))


## Stage index 0 of the harness realm, by reference into save_data.
static func _first_stage(flow_ctx: FlowContext) -> Dictionary:
	var model := RealmService.get_active(flow_ctx)
	var stages_v: Variant = model.get("stages", [])
	var stages: Array = stages_v if stages_v is Array else []
	for s_v in stages:
		if s_v is Dictionary and int((s_v as Dictionary).get("index", -1)) == 0:
			return s_v
	return {}


# ---------------------------------------------------------------------------
# D-116 — the standoff card
# ---------------------------------------------------------------------------

## A real stall, ended by the round loop, then a real quit. The card must come back from the file with the
## same facts, and its action must lead back to the path. The Echo that froze really refuses (fear 95), so the
## recorded cause and name travel through the save.
static func _t_standoff_survives_quit() -> Dictionary:
	var env: Dictionary = CombatRoundtripIntegrationTests._setup_no_progress("standoff_quit")
	if env.is_empty():
		return { "ok": false, "error": "setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var flow_ctx: FlowContext = env["flow_ctx"]
	var ectx: EncounterContext = env["ectx"]
	var ob_v: Variant = runtime.get_save_data().get("onboarding", {})
	if ob_v is Dictionary:
		(ob_v as Dictionary)["chapter_one_complete"]  = true
		(ob_v as Dictionary)["chapter_one_step"]      = OnboardingService.STEP_COMPLETE
		(ob_v as Dictionary)["keeper_intro_complete"] = true
		(ob_v as Dictionary)["keeper_intro_step"]     = "complete"
	var echo: Dictionary = RetreatTests._echo_actor(ectx)
	echo["fear"] = 95
	var entry: Dictionary = RetreatTests._roster_entry(flow_ctx, str(echo["id"]))
	entry["emotion"] = { "faith": 50, "morale_base": 50, "morale_current": 50, "fear_current": 30, "fear_base": 0 }
	CombatRoundtripIntegrationTests._drive_no_progress(
		runtime, ectx, CombatRoundtripIntegrationTests._no_progress_round_limit(runtime))

	var card: Dictionary = flow_ctx.last_snapshot
	var data := _data_of(card)
	var m: Array = []
	if str(data.get("run_type", "")) != "standoff" or str(data.get("cause", "")) != "froze" \
			or data.get("froze_names", null) != [str(echo["name"])] or data.get("calmed_names", null) != [str(echo["name"])]:
		return { "ok": false, "error": "the stall did not end as a standoff naming the frozen Echo: %s" % str(data) }
	var pr := PendingResultService.read(runtime.get_save_data())
	if str(pr.get("outcome", "")) != PendingResultService.OUTCOME_STANDOFF or str(pr.get("source", "")) != "standoff":
		m.append("durable result: outcome '%s', source '%s'" % [str(pr.get("outcome", "")), str(pr.get("source", ""))])

	var rebooted := _reboot(runtime.save_path)
	if not PendingResultService.has_pending(rebooted.get_save_data()):
		return { "ok": false, "error": "the standoff card did not survive the reboot" }
	# D-118: the fight's fear (95) is written back, then the drop (10) falls: the actor's final fear minus 10 is on disk, not the old 30 - 10.
	if int(RetreatTests._roster_entry(rebooted.flow_ctx, str(echo["id"])).get("emotion", {}).get("fear_current", -1)) != maxi(0, int(echo["fear"]) - 10):
		m.append("the written-back fear (%d) minus the drop is not on disk" % int(echo["fear"]))
	var replayed: Dictionary = rebooted.dispatch({ "type": "flow.continue" })
	if str(replayed.get("type", "")) != FlowStateIds.RESOLVE:
		return { "ok": false, "error": "flow.continue published '%s', expected the standoff card" % str(replayed.get("type", "")) }
	if JSON.stringify(_data_of(replayed)) != JSON.stringify(data):
		m.append("replayed data differs: %s" % JSON.stringify(_data_of(replayed)))
	if JSON.stringify(replayed.get("actions", {})) != JSON.stringify(card.get("actions", {})):
		m.append("replayed actions differ: %s" % JSON.stringify(replayed.get("actions", {})))
	var back: Dictionary = rebooted.dispatch({ "type": "stage.standoff_return" })
	if str(back.get("type", "")) != FlowStateIds.STAGE_EXPLORE:
		m.append("the resumed card's button did not reach the path: %s" % str(back.get("type", "")))
	if PendingResultService.has_pending(rebooted.get_save_data()):
		m.append("leaving the card did not consume the durable result")
	return { "ok": m.is_empty(), "error": "; ".join(m) }


## The second card (both buttons, calmed names) replays byte for byte from the durable result.
static func _t_standoff_replay_second() -> Dictionary:
	var env := _drive_withdrawal("standoff_second")
	if not bool(env.get("ok", false)):
		return env
	var runtime: FlowRuntime = env["runtime"]
	runtime.dispatch({ "type": "flow.go_state", "to": FlowStateIds.SANCTUM })
	var card := VentureResolveSnapshotBuilder.build_standoff_snapshot({ "standoff_count": 2, "can_go_sanctum": true,
		"cause": "blocked", "froze_names": ["A", "B"], "calmed_names": ["A"] }, 9)
	PendingResultService.capture_or_consume(runtime.flow_ctx, card, 9)
	var back := PendingResultService.build_snapshot(runtime.flow_ctx, 9)
	var m: Array = []
	if JSON.stringify(back) != JSON.stringify(card):
		m.append("replay differs: %s vs %s" % [JSON.stringify(back), JSON.stringify(card)])
	return { "ok": m.is_empty(), "error": "; ".join(m) }
