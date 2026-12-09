extends SceneTree

## V2-STAGE-010 probe P-B: walk census with REAL Advances. NOT a test. Edits no repo file. Writes only under the save
## dir (ECHOES_TEST_SAVE_DIR, else /private/tmp) and the out file.
##
## Run: godot --headless --path <checkout> --script res://tools/StageHazardWalkProbe.gd -- \
##   <out_file> <seeds_csv> <realms_csv> <directives_csv> <min_advances> <max_advances> [stage_cap_seconds]
## Example: out.txt 101,202,303 realm.01,realm.02 scout,seek 0 80
##
## Method (model: docs/stories/v2-directive-002/probes/pool_probe.gd.txt): boot a real FlowRuntime, onboard, put the
## first 4 sanctum roster Echoes (default emotion, as generated) in the party with the production toggle action,
## select the realm and stage, select the Directive, then dispatch "stage.advance_turn" until the first objective
## situation is pending, no Advance happens (no route), max_advances, or the stage time cap. Non-objective pending
## situations are ignored. min_advances only flags a stage that ended with fewer Advances (0 = no flag).
## Hazards are read from explore_map after each Advance (hazard_beats, known_hazards, last_stop). The probe reads
## hidden_hazards once at stage start; it never writes the map.
## A hazard is MET when it has a hazard_beats entry, became triggered, or lies within the Directive reach (reveal_radius,
## Chebyshev) of a walked cell. WALKED CELLS = start cell + the cell after each Advance. The explore map keeps no full
## step path, so cells passed mid-Advance are not seen: "met by distance only" is a LOWER bound.
## Not measured: Scout vs Seek choice difference (needs a paired counterfactual run, not cheap).

const DIRECTIVE_ID := { "scout": "directive.scout_carefully", "seek": "directive.seek_signs" }
const PARTY_SIZE := 4
const StageHazardService := preload("res://core/realms/StageHazardService.gd")

var _save_dir := ""
var _arms: Dictionary = {}
var _rows: Array = []
var _cap_ms := 300000


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 6:
		push_error("usage: -- <out_file> <seeds_csv> <realms_csv> <directives_csv> <min_advances> <max_advances> [stage_cap_seconds]")
		quit(1)
		return
	var root := OS.get_environment("ECHOES_TEST_SAVE_DIR")
	_save_dir = (root.rstrip("/") if root != "" else "/private/tmp/stage-hazard-walk-%d" % OS.get_process_id()) + "/walk_probe"
	var min_adv := int(args[4])
	var max_adv := int(args[5])
	if args.size() > 6:
		_cap_ms = int(args[6]) * 1000
	for sd in args[1].split(","):
		for realm in args[2].split(","):
			var ids: Array = _stage_ids(_boot(int(sd), realm), realm)
			if ids.is_empty():
				print("SKIP no stages ", sd, " ", realm)
				continue
			for stage_id in ids:
				for dk in args[3].split(","):
					_run_stage(int(sd), realm, str(stage_id), str(dk), min_adv, max_adv)
	TestSaveHarness.remove_save_artifacts(_save_dir + "/slot.json")
	var text := _report()
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % args[0])
		quit(1)
		return
	f.store_string(text + "\n")
	f.close()
	print(text)
	quit()


func _boot(seed_v: int, realm: String) -> FlowRuntime:
	var save_path := _save_dir + "/slot.json"
	DirAccess.make_dir_recursive_absolute(_save_dir)
	TestSaveHarness.remove_save_artifacts(save_path)
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var runtime := FlowRuntime.new(logger, ConfigService.new(), save_path)
	runtime.boot()
	var save: Dictionary = runtime.flow_ctx.save_data
	if not (save.get("campaign", null) is Dictionary):
		save["campaign"] = {}
	save["campaign"]["root_seed"] = seed_v
	runtime.flow_ctx.campaign_seed = CampaignSeed.new(seed_v)
	var cfg: Dictionary = runtime.config_service.get_balance()
	var options: Array = OnboardingService.build_fragment_options(save, cfg)
	OnboardingService.select_fragment(save, cfg, str(options[0].get("virtue", "")))
	runtime.dispatch({ "type": "onboarding.fragment.confirm" })
	var ob: Dictionary = runtime.get_save_data()["onboarding"]
	ob["keeper_intro_complete"] = true
	ob["keeper_intro_step"] = "complete"
	runtime.dispatch({ "type": "flow.go_state", "to": "flow.sanctum" })
	var roster: Array = runtime.get_save_data()["sanctum"]["roster"]
	for i in range(mini(PARTY_SIZE, roster.size())):
		runtime.dispatch({ "type": "sanctum.party.toggle", "payload": { "echo_id": str((roster[i] as Dictionary)["id"]) } })
	runtime.dispatch({ "type": "flow.select_realm", "realm_id": realm })
	return runtime


func _stage_ids(runtime: FlowRuntime, realm: String) -> Array:
	var out: Array = []
	var r: Variant = runtime.get_save_data().get("realms", {}).get(realm, {})
	if r is Dictionary:
		for s in (r as Dictionary).get("stages", []):
			if s is Dictionary:
				out.append("stage." + str(int((s as Dictionary).get("index", out.size()))))
	return out


func _bump(arm: String, field: String, n: int = 1) -> void:
	if not _arms.has(arm):
		_arms[arm] = {}
	_arms[arm][field] = int((_arms[arm] as Dictionary).get(field, 0)) + n


func _em(runtime: FlowRuntime) -> Dictionary:
	return RealmService.selected_stage(runtime.flow_ctx).get("explore_map", {})


func _k(c: Variant) -> String:
	var d: Dictionary = c if c is Dictionary else {}
	return "%d,%d" % [int(d.get("col", 0)), int(d.get("row", 0))]


func _triggered_by_id(em: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k_v in em.get("known_hazards", []):
		var k: Dictionary = k_v
		out[str(k.get("id", ""))] = { "t": bool(k.get("triggered", false)), "type": str(k.get("type", "")) }
	return out


func _run_stage(sd: int, realm: String, stage_id: String, dk: String, min_adv: int, max_adv: int) -> void:
	var arm := "%s / %s" % [realm, dk]
	var runtime := _boot(sd, realm)
	runtime.dispatch({ "type": "flow.select_stage", "stage_id": stage_id })
	var snap: Dictionary = runtime.dispatch({ "type": "flow.go_state", "to": "flow.stage_explore" })
	if snap.get("type", "") != "flow.stage_explore" or (snap.get("data", {}) as Dictionary).has("error"):
		print("SKIP stage ", sd, " ", realm, " ", stage_id, " ", snap.get("type", "?"))
		_bump(arm, "stages_skipped")
		return
	runtime.dispatch({ "type": "directive.select", "directive_id": DIRECTIVE_ID[dk] })

	var em0: Dictionary = _em(runtime)
	var hidden: Array = (em0.get("hidden_hazards", []) as Array).duplicate(true)
	var dir_cfg: Dictionary = ConfigService.get_directives_cfg(runtime.config_service).get(DIRECTIVE_ID[dk], {})
	var reach := int(dir_cfg.get("reveal_radius", dir_cfg.get("passive_reveal_radius", 0)))
	var id_at: Dictionary = {}
	for h in hidden:
		id_at[_k(h)] = str(h.get("id", ""))
	var by_notice: Dictionary = {}
	var by_trigger: Dictionary = {}
	var by_dist: Dictionary = {}
	var walked: Dictionary = { _k(em0.get("party_pos", {})): em0.get("party_pos", {}) }
	_bump(arm, "stages")
	_bump(arm, "hazards", hidden.size())
	for h in hidden:
		var dmin := 1000
		for s_v in em0.get("situations", []):
			var sp: Dictionary = (s_v as Dictionary).get("pos", {})
			dmin = mini(dmin, maxi(absi(int(h["col"]) - int(sp.get("col", 0))), absi(int(h["row"]) - int(sp.get("row", 0)))))
		_bump(arm, "sd_" + ("0_1" if dmin <= 1 else "2" if dmin == 2 else "3" if dmin == 3 else "4" if dmin == 4 else "5_8" if dmin <= 8 else "gt8"))
	# Reachability: every objective situation has a route from the entry cell.
	var dist: Dictionary = ActiveStageService.stage_reachable_costs(em0.get("party_pos", {}), ActiveStageService.explore_walkable(em0))
	var obj_total := 0
	var obj_reach := 0
	for s_v in em0.get("situations", []):
		if bool((s_v as Dictionary).get("is_objective", false)):
			obj_total += 1
			obj_reach += 1 if dist.has(_k((s_v as Dictionary).get("pos"))) else 0
	_bump(arm, "objectives", obj_total)
	_bump(arm, "objectives_reachable", obj_reach)

	var adv := 0
	var reached := false
	var end := "max_advances"
	var t0 := Time.get_ticks_msec()
	for _i in range(max_adv):
		if Time.get_ticks_msec() - t0 > _cap_ms:
			end = "time_cap"
			break
		var before: Dictionary = _em(runtime)
		var turn_before := int(before.get("turn_count", 0))
		var trig_before := _triggered_by_id(before)
		var s1: Dictionary = runtime.dispatch({ "type": "stage.advance_turn" })
		if s1.get("type", "") != "flow.stage_explore":
			end = "left_state"
			break
		var after: Dictionary = _em(runtime)
		if int(after.get("turn_count", 0)) == turn_before:
			end = "no_route"
			break
		adv += 1
		_bump(arm, "advances")
		walked[_k(after.get("party_pos", {}))] = after.get("party_pos", {})
		for b_v in after.get("hazard_beats", []):
			var b: Dictionary = b_v
			if str(b.get("mode", "")) == "noticed":
				_bump(arm, "notices")
				by_notice[id_at.get(_k(b), _k(b))] = true
			else:
				by_trigger[id_at.get(_k(b), _k(b))] = true
				if str(b.get("mode", "")) == "missed":
					_bump(arm, "missed_triggered")
		var trig_after := _triggered_by_id(after)
		for id in trig_after:
			if bool(trig_after[id]["t"]) and not bool((trig_before.get(id, { "t": false }) as Dictionary)["t"]):
				_bump(arm, "triggered_" + str(trig_after[id]["type"]))
				by_trigger[id] = true
		var kind := str((after.get("last_stop", {}) as Dictionary).get("kind", ""))
		if kind == "paused_to_read":
			_bump(arm, "adv_paused")
		elif kind == "held_up":
			_bump(arm, "adv_held_up")
		var pend := str(after.get("pending_situation_id", ""))
		if pend != "":
			for s_v in after.get("situations", []):
				var s: Dictionary = s_v
				if str(s.get("id", "")) == pend and bool(s.get("is_objective", false)):
					reached = true
			if reached:
				end = "objective"
				break
			runtime.dispatch({ "type": "stage.ignore_situation" })
	if reached:
		_bump(arm, "objective_reached")
		_bump(arm, "adv_to_objective", adv)
	_bump(arm, "end_" + end)
	for ck in walked:
		for pair: Array in StageHazardService.in_reach(hidden, {}, walked[ck], reach):
			by_dist[str((pair[0] as Dictionary).get("id", ""))] = true
	var met_all: Dictionary = by_dist.duplicate()
	met_all.merge(by_notice)
	met_all.merge(by_trigger)
	var dist_only := 0
	for id in by_dist:
		dist_only += 0 if (by_notice.has(id) or by_trigger.has(id)) else 1
	_bump(arm, "met", met_all.size())
	_bump(arm, "met_notice", by_notice.size())
	_bump(arm, "met_trigger", by_trigger.size())
	_bump(arm, "met_dist_only", dist_only)
	var flag := " SHORT" if adv < min_adv else ""
	_rows.append("%s seed=%d %s: advances=%d hazards=%d met=%d end=%s%s" % [arm, sd, stage_id, adv, hidden.size(), met_all.size(), end, flag])


func _pct(a: int, b: int) -> String:
	return "%.1f%%" % (100.0 * float(a) / float(maxi(b, 1)))


func _per(a: int, b: int) -> String:
	return "%.2f" % (float(a) / float(maxi(b, 1)))


func _report() -> String:
	var lines: Array = []
	var names: Array = _arms.keys()
	names.sort()
	lines.append("P-B WALK CENSUS. ARM SIZES FIRST (an arm with 0 stages or 0 advances is INVALID).")
	for n in names:
		var a: Dictionary = _arms[n]
		var ok := int(a.get("stages", 0)) > 0 and int(a.get("advances", 0)) > 0
		lines.append("%s : stages=%d advances=%d skipped=%d %s" % [n, int(a.get("stages", 0)), int(a.get("advances", 0)), int(a.get("stages_skipped", 0)), "" if ok else "INVALID"])
	lines.append("")
	lines.append("Party: first %d sanctum roster Echoes as generated (default emotion), toggled with sanctum.party.toggle." % PARTY_SIZE)
	lines.append("Walk ends at the first objective, no route, max_advances, left state, or the stage time cap. Metrics after the first objective are not measured.")
	lines.append("Targets (PROPOSED by the designer, not Jeff's): share of placed hazards met 0.6-0.8; hazards met per stage >= 2 in realm 1; missed-and-triggered per stage Seek 0.5-1.5, Scout lower than Seek.")
	lines.append("Walked cells = start + end of each Advance (no full step path in the map): met-by-distance is a lower bound.")
	for n in names:
		var a: Dictionary = _arms[n]
		var st := int(a.get("stages", 0))
		var ad := int(a.get("advances", 0))
		lines.append("")
		lines.append("== %s" % n)
		if st == 0 or ad == 0:
			lines.append("  INVALID arm: no metrics")
			continue
		var trig: Array = []
		for key in a.keys():
			if str(key).begins_with("triggered_"):
				trig.append("%s %d" % [str(key).trim_prefix("triggered_"), int(a[key])])
		trig.sort()
		var hz := int(a.get("hazards", 0))
		lines.append("  hazards placed per stage     : %s (%d)" % [_per(hz, st), hz])
		lines.append("  hazards met per stage        : %s (%d); share of placed met: %s" % [_per(int(a.get("met", 0)), st), int(a.get("met", 0)), _per(int(a.get("met", 0)), hz)])
		lines.append("  met by notice / by trigger / by distance only : %d / %d / %d" % [int(a.get("met_notice", 0)), int(a.get("met_trigger", 0)), int(a.get("met_dist_only", 0))])
		lines.append("  hazard min distance to nearest situation (0-1, 2, 3, 4, 5-8, >8): %d, %d, %d, %d, %d, %d" % [
			int(a.get("sd_0_1", 0)), int(a.get("sd_2", 0)), int(a.get("sd_3", 0)), int(a.get("sd_4", 0)), int(a.get("sd_5_8", 0)), int(a.get("sd_gt8", 0))])
		lines.append("  Scout vs Seek choice difference: not measured")
		lines.append("  paused_to_read per Advance   : %s (%d)" % [_per(int(a.get("adv_paused", 0)), ad), int(a.get("adv_paused", 0))])
		lines.append("  held_up stops per Advance    : %s (%d)" % [_per(int(a.get("adv_held_up", 0)), ad), int(a.get("adv_held_up", 0))])
		lines.append("  notices per stage            : %s (%d)" % [_per(int(a.get("notices", 0)), st), int(a.get("notices", 0))])
		lines.append("  missed-and-triggered per stage: %s (%d)" % [_per(int(a.get("missed_triggered", 0)), st), int(a.get("missed_triggered", 0))])
		lines.append("  triggered by type            : %s" % (", ".join(trig) if not trig.is_empty() else "none"))
		lines.append("  objectives reachable at start: %d of %d (%s)" % [int(a.get("objectives_reachable", 0)), int(a.get("objectives", 0)), _pct(int(a.get("objectives_reachable", 0)), int(a.get("objectives", 0)))])
		lines.append("  stages that reached an objective: %d of %d (%s)" % [int(a.get("objective_reached", 0)), st, _pct(int(a.get("objective_reached", 0)), st)])
		lines.append("  Advances to reach the objective (mean): %s" % _per(int(a.get("adv_to_objective", 0)), int(a.get("objective_reached", 0))))
		lines.append("  stage ends: objective %d, no_route %d, max_advances %d, time_cap %d, left_state %d" % [
			int(a.get("end_objective", 0)), int(a.get("end_no_route", 0)), int(a.get("end_max_advances", 0)), int(a.get("end_time_cap", 0)), int(a.get("end_left_state", 0))])
	lines.append("")
	lines.append("PER STAGE")
	lines.append_array(_rows)
	return "\n".join(lines)
