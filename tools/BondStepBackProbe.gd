extends SceneTree

## V2-BOND-004 D4-1 probe: after "Go back", does the party walk into the same hazard again? NOT a test.
## Edits no repo file. Writes only save artifacts under ECHOES_TEST_SAVE_DIR (else /private/tmp), and removes them.
##
## Run: godot --headless --path <checkout> --script res://tools/BondStepBackProbe.gd -- [samples_per_pass] [first_seed] [damage|fear|both]
## Each pass stops at PASS_MS. Run parts with different first seeds (10 apart) and save dirs at the same time, and add the RAW rows.
##
## Method (boot as in tools/StageHazardWalkProbe.gd): real FlowRuntime, real Advances, real resolve handler. The bond
## stop flag is turned on in memory only. Every party pair is a friend at 50. Before the walk each party Echo gets
## stage damage just under the distress share (pass "damage"); pass "damage+fear" also sets fear 1 under refusal, so a
## binding or unstable cell can raise a stop too. A stop then comes from the real walk. From the same saved state the
## probe runs two arms: STEP (the game) and CONTROL (the record's `back` cell removed, so the party stays).
## THE HAZARD = the known hazard on the last cell of the stop walk, else on the cell before it (a slip).

const DIRECTIVES := ["directive.seek_signs", "directive.scout_carefully"]
const REALMS := ["realm.01", "realm.02"]
const PARTY_SIZE := 4
const WALKS := 4
const PASS_MS := 45000
const MAX_ADVANCES := 30
const Interrupt := preload("res://core/realms/StageBondInterrupt.gd")

var _dir := ""
var _first_seed := 101
var _rows: Dictionary = {}
var _notes: Array = []


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var samples := int(args[0]) if args.size() > 0 else 100
	_first_seed = int(args[1]) if args.size() > 1 else 101
	var which := str(args[2]) if args.size() > 2 else "both"
	var root_dir := OS.get_environment("ECHOES_TEST_SAVE_DIR")
	var base_dir := root_dir.rstrip("/") if root_dir != "" else "/private/tmp/bond-step-back-%d" % OS.get_process_id()
	_dir = base_dir + "/bond_step_back_probe"
	var started := Time.get_ticks_msec()
	for preload_fear: bool in [false, true]:
		if which == ("damage" if preload_fear else "fear"):
			continue
		_pass(preload_fear, samples)
	TestSaveHarness.remove_save_artifacts(_dir + "/slot.json")
	DirAccess.remove_absolute(_dir)
	DirAccess.remove_absolute(base_dir)
	_report(samples, Time.get_ticks_msec() - started)
	quit()


func _pass(preload_fear: bool, samples: int) -> void:
	var name := "damage+fear" if preload_fear else "damage"
	var t0 := Time.get_ticks_msec()
	var found := 0
	var trials := 0
	var seed_v := _first_seed - 1
	while found < samples and Time.get_ticks_msec() - t0 < PASS_MS:
		seed_v += 1
		for realm: String in REALMS:
			var rt := _boot(seed_v, realm)
			var base: Dictionary = rt.get_save_data().duplicate(true)
			for stage_id: String in _stage_ids(rt, realm):
				for directive: String in DIRECTIVES:
					if found >= samples or Time.get_ticks_msec() - t0 >= PASS_MS:
						break
					_restore(rt, base)
					trials += 1
					if _walk_to_stop(rt, stage_id, directive, preload_fear):
						found += 1
						_arms(rt, name)
	_notes.append("pass %s: %d stops from %d stage walks, seeds %d..%d%s" % [name, found, trials, _first_seed, seed_v,
		"" if found >= samples else " (TIME CAP before the sample count)"])


func _boot(seed_v: int, realm: String) -> FlowRuntime:
	var save_path := _dir + "/slot.json"
	DirAccess.make_dir_recursive_absolute(_dir)
	TestSaveHarness.remove_save_artifacts(save_path)
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var rt := FlowRuntime.new(logger, ConfigService.new(), save_path)
	rt.boot()
	var save: Dictionary = rt.flow_ctx.save_data
	if not (save.get("campaign", null) is Dictionary):
		save["campaign"] = {}
	save["campaign"]["root_seed"] = seed_v
	rt.flow_ctx.campaign_seed = CampaignSeed.new(seed_v)
	var cfg: Dictionary = rt.config_service.get_balance()
	var options: Array = OnboardingService.build_fragment_options(save, cfg)
	OnboardingService.select_fragment(save, cfg, str(options[0].get("virtue", "")))
	rt.dispatch({ "type": "onboarding.fragment.confirm" })
	var ob: Dictionary = rt.get_save_data()["onboarding"]
	ob["keeper_intro_complete"] = true
	ob["keeper_intro_step"] = "complete"
	# A new game has one Echo; a bond stop needs a friend in the party.
	# The others are copies of it.
	var full: Array = rt.get_save_data()["sanctum"]["roster"]
	for i in range(full.size(), PARTY_SIZE):
		var copy: Dictionary = (full[0] as Dictionary).duplicate(true)
		copy["id"] = "echo_probe_%d" % i
		copy["name"] = "Probe %d" % i
		full.append(copy)
	rt.dispatch({ "type": "flow.go_state", "to": "flow.sanctum" })
	var roster: Array = rt.get_save_data()["sanctum"]["roster"]
	rt.get_save_data()["sanctum"]["active_party_ids"] = roster.slice(0, PARTY_SIZE).map(func(e: Dictionary) -> String: return str(e["id"]))
	rt.dispatch({ "type": "flow.select_realm", "realm_id": realm })
	(rt.config_service._balance["data"]["stages"]["bond_interrupt"] as Dictionary)["enabled"] = true
	return rt


func _restore(rt: FlowRuntime, saved: Dictionary) -> void:
	var save: Dictionary = rt.flow_ctx.save_data
	save.clear()
	save.merge(saved.duplicate(true))


func _stage_ids(rt: FlowRuntime, realm: String) -> Array:
	var out: Array = []
	var r: Variant = rt.get_save_data().get("realms", {}).get(realm, {})
	if r is Dictionary:
		for s in (r as Dictionary).get("stages", []):
			if s is Dictionary:
				out.append("stage." + str(int((s as Dictionary).get("index", out.size()))))
	return out


func _em(rt: FlowRuntime) -> Dictionary:
	return RealmService.selected_stage(rt.flow_ctx).get("explore_map", {})


## One Advance with no popup left open. False when nothing happened.
func _advance(rt: FlowRuntime) -> bool:
	if str(_em(rt).get("pending_situation_id", "")) != "":
		rt.dispatch({ "type": "stage.ignore_situation" })
	var turn := int(_em(rt).get("turn_count", 0))
	var snap: Dictionary = rt.dispatch({ "type": "stage.advance_turn" })
	return snap.get("type", "") == "flow.stage_explore" and int(_em(rt).get("turn_count", 0)) != turn


func _walk_to_stop(rt: FlowRuntime, stage_id: String, directive: String, preload_fear: bool) -> bool:
	rt.dispatch({ "type": "flow.select_stage", "stage_id": stage_id })
	var snap: Dictionary = rt.dispatch({ "type": "flow.go_state", "to": "flow.stage_explore" })
	if snap.get("type", "") != "flow.stage_explore" or (snap.get("data", {}) as Dictionary).has("error"):
		return false
	rt.dispatch({ "type": "directive.select", "directive_id": directive })
	if (_em(rt).get("hidden_hazards", []) as Array).is_empty():
		return false
	var cfg_data := ConfigService.get_balance_data(rt.config_service)
	var party := Interrupt.party_of(rt.flow_ctx.save_data)
	var share := float(cfg_data["stages"]["bond_interrupt"]["distress"]["hp_share_min"])
	var damage: Dictionary = {}
	var bonds: Array = []
	for i in party.size():
		var e: Dictionary = party[i]
		var max_hp := int((EchoActor.from_echo(e).get("stats", {}) as Dictionary).get("max_hp", 0))
		damage[str(e["id"])] = maxi(int(ceil(max_hp * share)) - 1, 0)
		if preload_fear:
			(e["emotion"] as Dictionary)["fear_current"] = int(BondService.distress_of(e, {}, cfg_data)["threshold"]) - 1
		for j in range(i + 1, party.size()):
			var pair: Array = BondService.canonical_pair(str(e["id"]), str(party[j]["id"]))
			var edge: Dictionary = BondService.new_pair_record(str(pair[0]), str(pair[1]))
			edge["strength"] = 50
			bonds.append(edge)
	rt.flow_ctx.save_data["sanctum"]["bonds"] = bonds
	_em(rt)["stage_damage"] = damage
	assert(party.size() == PARTY_SIZE and bonds.size() == PARTY_SIZE * (PARTY_SIZE - 1) / 2)
	for _i in MAX_ADVANCES:
		if not _advance(rt):
			return false
		if _em(rt).has(Interrupt.PENDING_KEY):
			return true
	return false


func _hazard_at(em: Dictionary, cell: Dictionary) -> String:
	for h_v in em.get("known_hazards", []):
		if ActiveStageService.stage_integer_cell(h_v) == cell:
			return str((h_v as Dictionary).get("type", ""))
	return ""


func _arms(rt: FlowRuntime, pass_name: String) -> void:
	var saved: Dictionary = rt.flow_ctx.save_data.duplicate(true)
	var em := _em(rt)
	var path: Array = em.get("last_traveled_path", [])
	var hazard_cell: Dictionary = {}
	var type := "none"
	for back in [1, 2]:
		if path.size() >= back and hazard_cell.is_empty():
			var cell := ActiveStageService.stage_integer_cell(path[path.size() - back])
			if _hazard_at(em, cell) != "":
				hazard_cell = cell
				type = _hazard_at(em, cell)
	var key := "%s / %s" % [pass_name, type]
	var step := _run_arm(rt, hazard_cell, false)
	_restore(rt, saved)
	rt.flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)
	var control := _run_arm(rt, hazard_cell, true)
	for label: String in [key, "%s / all types" % pass_name]:
		_add(label + " | STEP", step)
		_add(label + " | CONTROL", control)
		if int(step["stepped"]) == 1:
			_add(label + " | STEP, stepped-back stops only", step)
			_add(label + " | CONTROL, the same stops", control)


func _run_arm(rt: FlowRuntime, hazard_cell: Dictionary, control: bool) -> Dictionary:
	var record: Dictionary = (_em(rt)[Interrupt.PENDING_KEY] as Dictionary).duplicate(true)
	if control:
		(_em(rt)[Interrupt.PENDING_KEY] as Dictionary)["back"] = {}
	var snap: Dictionary = rt.dispatch({ "type": "stage.bond_interrupt.resolve", "choice": "rescue" })
	var answer: Dictionary = (snap.get("data", {}) as Dictionary).get("bond_answer", {})
	var out := { "stops": 1, "stepped": 0, "walk1": 0, "within3": 0, "within4": 0, "extra_damage": 0, "walks": 0 }
	if answer.is_empty():
		out["stayed_NO_ANSWER"] = 1
		return out
	if not (answer["step"] as Dictionary).is_empty():
		out["stepped"] = 1
	elif not control:
		out["stayed_" + Interrupt.step_back_refusal(_em(rt), record)] = 1
	var walks := 0
	# The tending Advance has no step, so it is not counted as a walk.
	for _i in WALKS + 3:
		if walks >= WALKS or not _advance(rt):
			break
		var path: Array = _em(rt).get("last_traveled_path", [])
		if path.is_empty():
			continue
		walks += 1
		if hazard_cell.is_empty():
			continue
		if path.any(func(c: Variant) -> bool: return ActiveStageService.stage_integer_cell(c) == hazard_cell):
			if walks == 1:
				out["walk1"] = 1
			if walks <= 3:
				out["within3"] = 1
			out["within4"] = 1
		for d_v in _em(rt).get("hazard_damage", []):
			if ActiveStageService.stage_integer_cell(d_v) == hazard_cell:
				out["extra_damage"] += int((d_v as Dictionary).get("amount", 0))
	out["walks"] = walks
	return out


func _add(label: String, counts: Dictionary) -> void:
	var row: Dictionary = _rows.get(label, {})
	for k in counts:
		row[k] = int(row.get(k, 0)) + int(counts[k])
	_rows[label] = row


func _report(samples: int, ms: int) -> void:
	print("BOND STEP BACK PROBE. samples per pass asked: %d. elapsed %.1f s" % [samples, ms / 1000.0])
	for n in _notes:
		print(n)
	print("row | stops | stepped back | stayed by reason | re-entered SAME hazard: next walk / within 3 / within 4 walks | extra burn damage from it (party HP) | walks taken")
	var labels: Array = _rows.keys()
	labels.sort()
	for label: String in labels:
		var r: Dictionary = _rows[label]
		var stayed: Array = []
		for k in r:
			if str(k).begins_with("stayed_"):
				stayed.append("%s %d" % [str(k).trim_prefix("stayed_"), int(r[k])])
		stayed.sort()
		var n := int(r["stops"])
		print("%s | %d | %d | %s | %d (%.0f%%) / %d (%.0f%%) / %d (%.0f%%) | %d | %d" % [label, n, int(r["stepped"]),
			", ".join(stayed) if not stayed.is_empty() else "-", int(r["walk1"]), 100.0 * int(r["walk1"]) / n,
			int(r["within3"]), 100.0 * int(r["within3"]) / n, int(r["within4"]), 100.0 * int(r["within4"]) / n,
			int(r["extra_damage"]), int(r["walks"])])
	for label: String in labels:
		print("RAW\t%s\t%s" % [label, JSON.stringify(_rows[label])])
	if _rows.is_empty():
		print("INVALID: no stop was made.")
