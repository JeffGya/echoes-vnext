# res://tests/RiskProbeTests.gd
#
# V2-ECONOMY-004 Phase 5 PROBE (decisions.md D-52). Measures; asserts no design number.
# Question: does a player choice change how fast a fight ends (pace_state) or how many Echoes die?
# Each fight is driven to its end through the production path of FlowFingerprintTests
# (FlowRuntime, FlowEncounterState.enter, combat.init / confirm_round / next_actor).
# The seed is the seed_tag of the harness (campaign seed is pinned to 12346), so one
# (mode, seed index) pair is the same party and board in every lever row: the rows are paired.
#
# Size. The default is a smoke run (recover mode, four rows, one seed). A fight costs about
# 0.3 s per actor turn, so the full matrix is long and belongs to the main chat.
#   RISK_PROBE_SEEDS       seeds per mode and row (default 1)
#   RISK_PROBE_SEED_START  first seed index (default 0)
#   RISK_PROBE_MODES       comma list of combat,purify_shrine,recover,pursue,guide_escort, or "all"
#   RISK_PROBE_ROWS        comma list of row ids, or "all"
# Reading guide: docs/stories/v2-economy-004/phase5-risk-probe.md.
#
# Chains (V2-PROG-017 step 7): up to 5 fights of one party on one path, through the real route into
# a fight. Each chain runs in two arms on the same party and boards: "full" (every Echo healed before
# each fight, as before V2-PROG-017) and "lasting" (health and falls stay). The links after a lost
# fight do not exist: a defeat ends the path.
#   RISK_PROBE_CHAIN  chains to run (default 0: none); RISK_PROBE_SEED_START is the first index
#   RISK_PROBE_REALM  "first" (default), "later", or "lost": the starts of 25 simulated lost fights, one per index
#   RISK_PROBE_SIZE   party size (default 5; a "lost" start has its own)
# The whole table with one command: scripts/risk-chain.sh. A run with RISK_PROBE_CHAIN runs only the chains.
# Not in the chains: ambush, burns, bonds, vows, trained skills, retreat.

class_name RiskProbeTests
extends RefCounted

const _DEFAULT_SEEDS := 1
const _MAX_ROUNDS := 60
const _DEFAULT_MODES := ["recover"]
const _DEFAULT_ROWS := ["directive.scout_carefully", "directive.seek_signs", "guidance.engage", "party.size_3"]

const _MODES := {
	"combat":         {"mode": EncounterResolutionModes.COMBAT,        "guide_mode": "",       "joins": ""},
	"purify_shrine":  {"mode": EncounterResolutionModes.PURIFY_SHRINE, "guide_mode": "",       "joins": ""},
	"recover":        {"mode": EncounterResolutionModes.RECOVER,       "guide_mode": "",       "joins": ""},
	"pursue":         {"mode": EncounterResolutionModes.PURSUE,        "guide_mode": "",       "joins": ""},
	"guide_escort":   {"mode": EncounterResolutionModes.GUIDE_SPIRIT,  "guide_mode": "escort", "joins": "nojoin"},
}

# The same five suggestions as the debug command `guide` (ui/AppRoot.gd _GUIDE_PRESETS).
# Copied, not read: AppRoot cannot be instantiated in a test (AGENTS.md mistake 30).
const _GUIDE_PRESETS := {
	"hold":     {"purpose": "hold",     "action_type": "actor.guard"},
	"advance":  {"purpose": "advance",  "action_type": "actor.move"},
	"protect":  {"purpose": "protect",  "action_type": "protect_ally"},
	"withdraw": {"purpose": "withdraw", "action_type": "actor.move"},
	"engage":   {"purpose": "engage",   "action_type": "melee_attack"},
}

# One lever changes per row; every other value stays at the baseline (first row).
const _ROWS := [
	{"id": "directive.scout_carefully", "directive": "directive.scout_carefully", "guidance": "", "size": 5, "standing": 1},
	{"id": "directive.seek_signs",      "directive": "directive.seek_signs",      "guidance": "", "size": 5, "standing": 1},
	{"id": "guidance.hold",     "directive": "directive.scout_carefully", "guidance": "hold",     "size": 5, "standing": 1},
	{"id": "guidance.advance",  "directive": "directive.scout_carefully", "guidance": "advance",  "size": 5, "standing": 1},
	{"id": "guidance.protect",  "directive": "directive.scout_carefully", "guidance": "protect",  "size": 5, "standing": 1},
	{"id": "guidance.withdraw", "directive": "directive.scout_carefully", "guidance": "withdraw", "size": 5, "standing": 1},
	{"id": "guidance.engage",   "directive": "directive.scout_carefully", "guidance": "engage",   "size": 5, "standing": 1},
	{"id": "party.size_3",      "directive": "directive.scout_carefully", "guidance": "", "size": 3, "standing": 1},
	{"id": "party.standing_3",  "directive": "directive.scout_carefully", "guidance": "", "size": 5, "standing": 3},
]


static func register(runner) -> void:
	if int(OS.get_environment("RISK_PROBE_CHAIN")) > 0:
		runner.register_test("risk_probe/chain", func(): return test_chain())
		return
	runner.register_test("risk_probe/matrix", func(): return test_matrix())
	runner.register_test("risk_probe/deterministic", func(): return test_deterministic())
	runner.register_test("risk_probe/mirrors_fingerprint_harness", func(): return test_mirrors_harness())
	runner.register_test("risk_probe/chain_mirrors_real_route", func(): return test_chain_mirrors_real_route())


## Same construction as FlowFingerprintTests._setup_encounter, plus party size, Standing and
## Directive. A copy: the harness cannot change the party size, and this file may not edit it.
## test_mirrors_harness proves the copy stays equal to the harness.
static func _setup(mode_key: String, seed_tag: String, row: Dictionary) -> Dictionary:
	var spec: Dictionary = _MODES[mode_key]
	var save_path: String = TestSaveHarness.fresh_save_path("risk_probe_%s.json" % seed_tag)
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var config := ConfigService.new()
	var runtime := FlowRuntime.new(logger, config, save_path)
	runtime.boot()
	var flow_ctx: FlowContext = runtime.flow_ctx
	var t: int = 0

	var directive_id := str(row.get("directive", ""))
	if not directive_id.is_empty():
		runtime.dispatch({ "type": "directive.select", "directive_id": directive_id })

	flow_ctx.realm_id = "realm.01"
	if RealmService.get_or_create("realm.01", flow_ctx, t).is_empty():
		return {}
	flow_ctx.stage_id = "stage.0"
	flow_ctx.encounter_id = "realm.01.stage.0.%s" % seed_tag
	flow_ctx.save_data["economy"]["ase"] = 0
	flow_ctx.save_data["economy"]["ekwan"] = 0

	var bal: Dictionary = config.get_balance()
	var summ_cfg: Dictionary = bal.get("data", {}).get("summoning", {})
	var expr_cfg: Dictionary = bal.get("data", {}).get("maturity_expression", {})
	var vec_cfg: Dictionary = bal.get("data", {}).get("vectors", {})
	var standing := int(row.get("standing", 1))
	var size := int(row.get("size", 5))
	var roster: Array = []
	var party_ids: Array = []
	for i in range(5):
		var echo: Dictionary = EchoFactory.generate(seed_tag, "echo." + str(i), i, "summon", summ_cfg, expr_cfg)
		echo["id"] = "echo_%04d" % (i + 1)
		EmotionService.init_echo(echo, logger, t)
		VectorService.init_vectors(echo, vec_cfg, logger, t)
		if standing > 1:
			FlowFingerprintTests._promote_echo_rank(echo, standing, bal, flow_ctx.campaign_seed, logger, t)
		if i < size:
			roster.append(echo)
			party_ids.append(str(echo.get("id", "")))
	flow_ctx.save_data["sanctum"]["roster"] = roster
	flow_ctx.save_data["sanctum"]["active_party_ids"] = party_ids

	flow_ctx.dev_combat_objective = spec["mode"]
	if not str(spec["guide_mode"]).is_empty():
		flow_ctx.dev_guide_mode = spec["guide_mode"]
	if not str(spec["joins"]).is_empty():
		flow_ctx.dev_guide_joins = spec["joins"]
	flow_ctx.encounter_ctx = null
	flow_ctx.encounter_machine = null
	flow_ctx.active_encounter_objective_index = 0

	var enc_state := FlowEncounterState.new()
	enc_state.enter(flow_ctx, t)
	if flow_ctx.encounter_ctx == null:
		return {}

	var guidance_id := str(row.get("guidance", ""))
	if not guidance_id.is_empty():
		var g: Dictionary = (_GUIDE_PRESETS[guidance_id] as Dictionary).duplicate()
		g["guidance_id"] = guidance_id
		g["subject_id"] = ""
		g["recipient_ids"] = []
		runtime.dispatch({ "type": "debug.guidance.set", "guidance": g })

	return { "runtime": runtime, "flow_ctx": flow_ctx, "ectx": flow_ctx.encounter_ctx, "party_ids": party_ids }


## One fight to its end. Returns the measured record; "ok" false only when the fight did not finish.
static func _fight(mode_key: String, seed_idx: int, row: Dictionary) -> Dictionary:
	var seed_tag := "rp_%s_%d" % [mode_key, seed_idx]
	var env: Dictionary = _setup(mode_key, seed_tag, row)
	if env.is_empty():
		return { "ok": false, "error": "setup failed: %s %s" % [mode_key, row["id"]] }
	var flow_ctx: FlowContext = env["flow_ctx"]
	var ectx: EncounterContext = env["ectx"]
	var answers := {}
	if not _drive(env["runtime"], ectx, answers):
		return { "ok": false, "error": "no end within %d rounds: %s %s seed %d" % [_MAX_ROUNDS, mode_key, row["id"], seed_idx] }

	var cs: Dictionary = ectx.combat_state
	var data: Dictionary = flow_ctx.last_snapshot.get("data", {}) as Dictionary
	var win := bool(ectx.combat_result.get("victory", false))
	var rounds := int(ectx.combat_result.get("round_ended", 0))
	var started := 0
	var dead := 0
	for a_v in ectx.actors:
		if not (a_v is Dictionary):
			continue
		var a: Dictionary = a_v
		if str(a.get("faction", "")) == "echo" and not bool(a.get("is_ally", false)) and not bool(a.get("is_spirit", false)):
			started += 1
			if bool(a.get("is_dead", false)):
				dead += 1
	# pace_state is in the resolve data on a pace-mode win only. The fraction is not exposed,
	# so it is rebuilt from the same inputs the reward uses.
	var par := float(cs.get("par_rounds", 0.0))
	var pace_state := str(data.get("pace_state", "")) if win else ""
	var frac := -1.0
	if win and par > 0.0:
		frac = PaceService.bonus_fraction(rounds, par, float(cs.get("pace_full_ratio", 0.0)),
			float(cs.get("pace_zero_ratio", 0.0)))
	return {
		"ok": true, "mode": mode_key, "row": str(row["id"]), "seed": seed_idx,
		"win": win, "reason": str(ectx.combat_result.get("reason", "")), "rounds": rounds,
		"par": par, "pace_state": pace_state, "fraction": frac,
		"started": started, "dead": dead, "survivors": started - dead,
		"answers": JSON.stringify(answers, "", true),
	}


## The dispatch sequence of FlowFingerprintTests._drive_and_capture without its per-turn capture.
## Also counts how often an Echo answered the guidance, per consent value, so a row that shows no
## effect can be told apart from a row where the guidance never arrived.
static func _drive(runtime: FlowRuntime, ectx: EncounterContext, answers: Dictionary) -> bool:
	var seen := {}
	runtime.dispatch({ "type": "combat.init" })
	for _r in range(_MAX_ROUNDS):
		runtime.dispatch({ "type": "combat.confirm_round" })
		_tally_answers(ectx, seen, answers)
		var guard := 0
		while guard < 40:
			guard += 1
			var cs: Dictionary = ectx.combat_state
			if bool(cs.get("combat_over", false)) or str(cs.get("round_phase", "")) != "in_round":
				break
			runtime.dispatch({ "type": "combat.next_actor" })
			_tally_answers(ectx, seen, answers)
		if bool(ectx.combat_state.get("combat_over", false)):
			return true
	return false


static func _tally_answers(ectx: EncounterContext, seen: Dictionary, answers: Dictionary) -> void:
	var round_no := int(ectx.combat_state.get("round_counter", 0))
	for a_v in ectx.actors:
		if not (a_v is Dictionary):
			continue
		var resp: Variant = (a_v as Dictionary).get("_guidance_response", {})
		if not (resp is Dictionary) or (resp as Dictionary).is_empty():
			continue
		var key := "%s@%d" % [str((a_v as Dictionary).get("id", "")), round_no]
		if seen.has(key):
			continue
		seen[key] = true
		var consent := str((resp as Dictionary).get("consent", "?"))
		answers[consent] = int(answers.get(consent, 0)) + 1


static func _seeds() -> int:
	var v := OS.get_environment("RISK_PROBE_SEEDS")
	return maxi(1, int(v)) if v != "" else _DEFAULT_SEEDS


static func _seed_start() -> int:
	var v := OS.get_environment("RISK_PROBE_SEED_START")
	return maxi(0, int(v)) if v != "" else 0


static func _csv_env(name: String, all: Array, default: Array) -> Array:
	var v := OS.get_environment(name)
	if v == "":
		return default
	if v == "all":
		return all
	var out: Array = []
	for p in v.split(",", false):
		out.append(p.strip_edges())
	return out


static func _selected_modes() -> Array:
	return _csv_env("RISK_PROBE_MODES", _MODES.keys(), _DEFAULT_MODES)


static func _selected_rows() -> Array:
	var ids: Array = []
	for r in _ROWS:
		ids.append(r["id"])
	var want: Array = _csv_env("RISK_PROBE_ROWS", ids, _DEFAULT_ROWS)
	var out: Array = []
	for r in _ROWS:
		if r["id"] in want:
			out.append(r)
	return out


static func test_matrix() -> Dictionary:
	var modes: Array = _selected_modes()
	var rows: Array = _selected_rows()
	for m in modes:
		if not _MODES.has(m):
			return { "ok": false, "error": "unknown mode in RISK_PROBE_MODES: %s" % m }
	if rows.is_empty():
		return { "ok": false, "error": "RISK_PROBE_ROWS matched no row" }
	var seeds := _seeds()
	var start := _seed_start()
	var cells := {}
	var total := 0
	for row_v in rows:
		var row: Dictionary = row_v
		for m in modes:
			var recs: Array = []
			for s in range(start, start + seeds):
				var rec: Dictionary = _fight(m, s, row)
				if not bool(rec.get("ok", false)):
					return rec
				recs.append(rec)
				total += 1
				print("RISK_FIGHT %s | %s | seed=%d | win=%s | reason=%s | rounds=%d | par=%.2f | pace=%s | frac=%.2f | started=%d | dead=%d | answers=%s" % [
					row["id"], m, s, str(rec["win"]), rec["reason"], rec["rounds"], rec["par"],
					rec["pace_state"] if rec["pace_state"] != "" else "-", rec["fraction"], rec["started"], rec["dead"], rec["answers"]])
			cells["%s|%s" % [row["id"], m]] = recs
	_print_table(rows, modes, cells)
	print("RISK_PROBE total fights: %d" % total)
	return { "ok": true }


## One line per (row, mode). pace counts are over wins in pace modes; "-" marks a no-pace result.
static func _print_table(rows: Array, modes: Array, cells: Dictionary) -> void:
	print("RISK_TABLE row | mode | fights | win_rate | mean_rounds | pace full/partial/none | mean_dead | mean_frac")
	for row_v in rows:
		for m in modes:
			var recs: Array = cells["%s|%s" % [(row_v as Dictionary)["id"], m]]
			var n := recs.size()
			var wins := 0
			var rounds_sum := 0
			var dead_sum := 0
			var full := 0
			var partial := 0
			var none := 0
			var frac_sum := 0.0
			var frac_n := 0
			for r_v in recs:
				var r: Dictionary = r_v
				wins += 1 if bool(r["win"]) else 0
				rounds_sum += int(r["rounds"])
				dead_sum += int(r["dead"])
				match str(r["pace_state"]):
					"full": full += 1
					"partial": partial += 1
					"none": none += 1
				if float(r["fraction"]) >= 0.0:
					frac_sum += float(r["fraction"])
					frac_n += 1
			print("RISK_TABLE %s | %s | %d | %.2f | %.1f | %d/%d/%d | %.2f | %s" % [
				(row_v as Dictionary)["id"], m, n, float(wins) / float(n), float(rounds_sum) / float(n),
				full, partial, none, float(dead_sum) / float(n),
				("%.2f" % (frac_sum / float(frac_n))) if frac_n > 0 else "-"])


## The same cell run twice in one process must give the same record. Guidance is the lever
## with the most new state (flow_ctx.dev_guidance), so it is the cell that is repeated.
static func test_deterministic() -> Dictionary:
	for row_id in ["guidance.withdraw"]:
		var row: Dictionary = _row_by_id(row_id)
		var a: Dictionary = _fight("recover", 0, row)
		var b: Dictionary = _fight("recover", 0, row)
		if not bool(a.get("ok", false)) or not bool(b.get("ok", false)):
			return { "ok": false, "error": "determinism cell did not finish: %s" % row_id }
		if JSON.stringify(a, "", true) != JSON.stringify(b, "", true):
			return { "ok": false, "error": "two runs of %s differ: %s vs %s" % [row_id, JSON.stringify(a), JSON.stringify(b)] }
	return { "ok": true }


## The probe copy of the setup must equal the harness: same rounds hash and same result for the
## baseline row on RECOVER (the cheapest mode).
static func test_mirrors_harness() -> Dictionary:
	var row: Dictionary = _row_by_id("directive.scout_carefully")
	var mine: Dictionary = _setup("recover", "rp_mirror", row)
	var theirs: Dictionary = FlowFingerprintTests._setup_encounter(
		EncounterResolutionModes.RECOVER, "rp_mirror", "", "", {}, "directive.scout_carefully")
	if mine.is_empty() or theirs.is_empty():
		return { "ok": false, "error": "mirror setup failed" }
	if not _drive(mine["runtime"], mine["ectx"], {}):
		return { "ok": false, "error": "mirror fight did not finish" }
	var db: Dictionary = FlowFingerprintTests._drive_and_capture(theirs["runtime"], theirs["ectx"], _MAX_ROUNDS)
	var fa: Dictionary = FlowFingerprintTests._final_fingerprint(mine["flow_ctx"], mine["ectx"])
	var fb: Dictionary = FlowFingerprintTests._final_fingerprint(theirs["flow_ctx"], theirs["ectx"])
	if not bool(db.get("combat_over", false)) or FlowFingerprintTests._hash(fa) != FlowFingerprintTests._hash(fb) \
			or JSON.stringify(mine["ectx"].actors, "", true) != JSON.stringify(theirs["ectx"].actors, "", true):
		return { "ok": false, "error": "probe setup or driver no longer equals the FlowFingerprintTests harness" }
	return { "ok": true }


static func _row_by_id(id: String) -> Dictionary:
	for r in _ROWS:
		if r["id"] == id:
			return r
	return {}


# ---- Chains ----

const _CHAIN_LINKS := 5
const _CHAIN_NOW := 1_800_000_000
## "earlier" = Realms completed before this one. Standing and step are the same as in the balance probe.
const _CHAIN_REALMS := {
	"first": { "earlier": 0, "standing": 1, "step": 1 },
	"later": { "earlier": 4, "standing": 3, "step": 4 },
}
## Starts of fights that the balance probe lost (simulated, not real play):
## [Realm, mode, seed, Realms completed before, Standing, step, party size, place in the Realm from 0 to 1].
const _LOST_STARTS := [
	["realm.01", EncounterResolutionModes.COMBAT, 760, 9, 6, 4, 2, 1.0],
	["realm.01", EncounterResolutionModes.COMBAT, 760, 9, 6, 4, 3, 1.0],
	["realm.01", EncounterResolutionModes.COMBAT, 761, 9, 6, 4, 2, 1.0],
	["realm.01", EncounterResolutionModes.COMBAT, 761, 9, 6, 4, 5, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 761, 9, 6, 1, 5, 0.0],
	["realm.02", EncounterResolutionModes.COMBAT, 760, 0, 1, 3, 2, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 760, 4, 3, 4, 2, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 760, 9, 6, 4, 2, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 760, 0, 1, 3, 3, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 760, 0, 1, 3, 5, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 760, 9, 6, 4, 5, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 761, 0, 1, 3, 2, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 761, 4, 3, 4, 2, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 761, 9, 6, 4, 2, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 761, 9, 6, 4, 3, 1.0],
	["realm.02", EncounterResolutionModes.COMBAT, 761, 0, 1, 3, 5, 1.0],
	["realm.01", EncounterResolutionModes.PROTECT, 740, 0, 1, 3, 2, 1.0],
	["realm.01", EncounterResolutionModes.PROTECT, 740, 4, 3, 4, 2, 1.0],
	["realm.01", EncounterResolutionModes.PROTECT, 740, 4, 3, 4, 3, 1.0],
	["realm.01", EncounterResolutionModes.PROTECT, 740, 4, 3, 4, 5, 1.0],
	["realm.02", EncounterResolutionModes.PROTECT, 741, 0, 1, 3, 3, 1.0],
	["realm.01", EncounterResolutionModes.PROTECT, 740, 9, 6, 1, 3, 0.0],
	["realm.01", EncounterResolutionModes.PROTECT, 740, 1, 2, 1, 3, 1.0],
	["realm.02", EncounterResolutionModes.PROTECT, 741, 9, 6, 4, 2, 1.0],
	["realm.02", EncounterResolutionModes.PROTECT, 741, 1, 2, 1, 5, 1.0],
]
const _CHAIN_OBJECTIVES := [
	EncounterResolutionModes.PURIFY_SHRINE, EncounterResolutionModes.RECOVER, EncounterResolutionModes.PROTECT,
	EncounterResolutionModes.ENDURE, EncounterResolutionModes.PURSUE, EncounterResolutionModes.GUIDE_SPIRIT,
]


## A plain fight on the odd links (not seen before), an objective fight on the even links (seen before).
static func _chain_mode(seed_idx: int, link: int) -> String:
	if link % 2 == 0:
		return EncounterResolutionModes.COMBAT
	return _CHAIN_OBJECTIVES[(seed_idx * 2 + link / 2) % _CHAIN_OBJECTIVES.size()]


## What `_campaign` needs, plus "mode" when every fight of the chain has the same one.
static func _chain_spec(realm_key: String, seed_idx: int, size: int) -> Dictionary:
	if realm_key != "lost":
		var spec: Dictionary = _CHAIN_REALMS[realm_key].duplicate()
		spec.merge({ "tag": "rc_%d" % seed_idx, "realm": "realm.01", "size": size, "stage": seed_idx })
		return spec
	var row: Array = _LOST_STARTS[seed_idx]
	return { "tag": "bp_%d" % row[2], "realm": row[0], "mode": row[1], "earlier": row[3], "standing": row[4], "step": row[5],
		"size": row[6], "place": row[7] }


## A party on a path, reached with the actions of the player: Realm, stage, path.
static func _campaign(spec: Dictionary) -> FlowRuntime:
	var seed_tag := str(spec["tag"])
	var realm_id := str(spec["realm"])
	var other := "realm.02" if realm_id == "realm.01" else "realm.01"
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var config := ConfigService.new()
	var rt := FlowRuntime.new(logger, config, TestSaveHarness.fresh_save_path("risk_chain_%s.json" % seed_tag))
	rt.clock = func() -> int: return _CHAIN_NOW
	rt.boot()
	var ctx := rt.flow_ctx
	HealthTests._skip_onboarding(rt)
	var realms: Dictionary = ctx.save_data["realms"]
	realms[RealmService.PROLOGUE_REALM_ID] = { "id": RealmService.PROLOGUE_REALM_ID, "status": "completed", "is_completed": true, "run_count": 1, "virtue": "courage" }
	for i in int(spec["earlier"]):
		var id := other if i == 0 else "realm.9%d" % i
		realms[id] = { "id": id, "status": "completed", "is_completed": true, "run_count": 1, "stage_count": 5, "virtue": "wisdom" if i == 0 else "truth" }
	var data: Dictionary = config.get_balance()["data"]
	var roster: Array = []
	for i in int(spec["size"]):
		var echo := EchoFactory.generate(seed_tag, "echo.%d" % i, i, "summon", data["summoning"], data["maturity_expression"])
		echo["id"] = "echo_%04d" % (i + 1)
		EmotionService.init_echo(echo, logger, 0)
		VectorService.init_vectors(echo, data["vectors"], logger, 0)
		if int(spec["standing"]) > 1:
			FlowFingerprintTests._promote_echo_rank(echo, int(spec["standing"]), config.get_balance(), ctx.campaign_seed, logger, 0)
		echo["level"] = int(spec["step"])
		roster.append(echo)
	ctx.save_data["sanctum"]["roster"] = roster
	ctx.save_data["sanctum"]["active_party_ids"] = roster.map(func(e: Dictionary) -> String: return str(e["id"]))
	rt.dispatch({ "type": "directive.select", "directive_id": "directive.scout_carefully" })
	rt.dispatch({ "type": "flow.select_realm", "realm_id": realm_id })
	var stages: Array = RealmService.get_active(ctx).get("stages", [])
	if stages.is_empty():
		return null
	var stage_index := roundi(float(spec["place"]) * (stages.size() - 1)) if spec.has("place") else int(spec["stage"]) % stages.size()
	rt.dispatch({ "type": "flow.select_stage", "stage_id": "stage.%d" % stage_index })
	rt.dispatch({ "type": "flow.go_state", "to": FlowStateIds.STAGE_EXPLORE })
	return rt if str(ctx.last_snapshot.get("type", "")) == FlowStateIds.STAGE_EXPLORE else null


## Puts a fight of the wanted mode on the path and walks into it. A situation of the same id is replaced.
## An unseen fight surprises the party (more fear at the start).
static func _enter_link(rt: FlowRuntime, situation_id: String, mode: String, seen: bool) -> EncounterContext:
	var stage := RealmService.selected_stage(rt.flow_ctx)
	var kept: Array = (stage["explore_map"]["situations"] as Array).filter(func(s: Dictionary) -> bool: return str(s["id"]) != situation_id)
	kept.append({ "id": situation_id, "type": SituationModel.TYPE_COMBAT, "revealed": seen, "resolved": false,
		"is_objective": false, "objective_index": -1, "col": 0, "row": 0 })
	stage["explore_map"]["situations"] = kept
	RealmService.write_stage_back(rt.flow_ctx, stage)
	rt.flow_ctx.dev_combat_objective = mode
	HealthTests._engage(rt, situation_id)
	return rt.flow_ctx.encounter_ctx


static func _party_actors(ectx: EncounterContext) -> Array:
	return ectx.actors.filter(func(a: Dictionary) -> bool:
		return str(a["faction"]) == "echo" and not bool(a.get("is_ally", false)) and not bool(a.get("is_spirit", false)))


## Drives the fight to its end. Returns the number of refused turns of the party, or -1 when it does not end.
static func _drive_link(rt: FlowRuntime, ectx: EncounterContext) -> int:
	var party := _party_actors(ectx).map(func(a: Dictionary) -> String: return str(a["id"]))
	var refused := 0
	rt.dispatch({ "type": "combat.init" })
	for _r in _MAX_ROUNDS:
		rt.dispatch({ "type": "combat.confirm_round" })
		for _i in 60:
			if bool(ectx.combat_state.get("combat_over", false)) or str(ectx.combat_state.get("round_phase", "")) != "in_round":
				break
			rt.dispatch({ "type": "combat.next_actor" })
		for row: Dictionary in ectx.last_round_results:
			if str(row.get("action_type", "")) == "actor.refuse" and party.has(str(row.get("source_id", ""))):
				refused += 1
		if bool(ectx.combat_state.get("combat_over", false)):
			return refused
	return -1


## One chain in one arm: one record per fight. The chain ends after a fight that is not won, or when every Echo is Out.
static func _chain(seed_idx: int, realm_key: String, size: int, lasting: bool) -> Array:
	var spec := _chain_spec(realm_key, seed_idx, size)
	var rt := _campaign(spec)
	if rt == null:
		return []
	var ctx := rt.flow_ctx
	var roster: Array = ctx.save_data["sanctum"]["roster"]
	var share_min := BondService._distress_share_min(ConfigService.get_balance_data(rt.config_service))
	var stopped := {}
	var out: Array = []
	for link in _CHAIN_LINKS:
		if not lasting:
			for echo: Dictionary in roster:
				HealthService.restore_full(echo)
				echo.erase(HealthService.FALLEN_KEY)
		var mode := str(spec.get("mode", _chain_mode(seed_idx, link)))
		var ectx := _enter_link(rt, "rc_%d_%d" % [seed_idx, link], mode, mode != EncounterResolutionModes.COMBAT)
		if ectx == null:
			return []
		var seats := _party_actors(ectx).size()
		var start := _health_share(roster)
		var refused := _drive_link(rt, ectx)
		var fighters := _party_actors(ectx)
		var falls := fighters.filter(func(a: Dictionary) -> bool: return bool(a["is_dead"])).size()
		var win := bool(ectx.combat_result.get("victory", false))
		if refused < 0:
			refused = 0
		var stops := 0
		for echo: Dictionary in roster:
			var id := str(echo["id"])
			var lost := float(HealthService.missing_of(echo)) / float(HealthService.max_of(echo))
			if lasting and not stopped.has(id) and not HealthService.is_fallen(echo) and lost >= share_min:
				stopped[id] = true
				stops += 1
		out.append({ "link": link + 1, "mode": mode, "win": win, "reason": str(ectx.combat_result.get("reason", "round_cap")),
			"rounds": int(ectx.combat_state.get("round_counter", 0)), "seats": seats, "falls": falls, "refused": refused,
			"start": start, "left": _health_share(roster), "stops": stops,
			"fear": fighters.reduce(func(sum: float, a: Dictionary) -> float: return sum + float(a["fear"]), 0.0) / float(fighters.size()) })
		if not win:
			break
		rt.dispatch({ "type": "flow.go_state", "to": FlowStateIds.STAGE_EXPLORE })
		if str(ctx.last_snapshot.get("type", "")) != FlowStateIds.STAGE_EXPLORE:
			break
	return out


## Stored health of the whole party as a share of its maximum.
static func _health_share(roster: Array) -> float:
	var now := 0
	var full := 0
	for echo: Dictionary in roster:
		now += HealthService.current_of(echo)
		full += HealthService.max_of(echo)
	return float(now) / float(full)


## Prints one line per fight; scripts and people read the lines. Asserts only that each chain ran.
static func test_chain() -> Dictionary:
	var chains := int(OS.get_environment("RISK_PROBE_CHAIN"))
	var realm_key := OS.get_environment("RISK_PROBE_REALM") if OS.has_environment("RISK_PROBE_REALM") else "first"
	var size := int(OS.get_environment("RISK_PROBE_SIZE")) if OS.has_environment("RISK_PROBE_SIZE") else 5
	if not _CHAIN_REALMS.has(realm_key) and realm_key != "lost":
		return { "ok": false, "error": "unknown RISK_PROBE_REALM: %s" % realm_key }
	var last := _seed_start() + chains
	if realm_key == "lost":
		last = mini(last, _LOST_STARTS.size())
	for s in range(_seed_start(), last):
		for arm: String in ["full", "lasting"]:
			var links := _chain(s, realm_key, size, arm == "lasting")
			if links.is_empty():
				return { "ok": false, "error": "chain %d %s did not run" % [s, arm] }
			for rec: Dictionary in links:
				rec.merge({ "arm": arm, "realm": realm_key, "size": int(_chain_spec(realm_key, s, size)["size"]), "seed": s })
				print("RISK_CHAIN ", JSON.stringify(rec, "", true))
	return { "ok": true }


## The probe must meet the same fight as a player: for each fight that the generator put on a path, the
## probe's forced fight has the same actors and board as the real one, and the first plain one ends the same.
static func test_chain_mirrors_real_route() -> Dictionary:
	var compared := 0
	var driven := false
	for realm_key: String in _CHAIN_REALMS:
		for stage_pick in 3:
			var tag := "mirror_%s_%d" % [realm_key, stage_pick]
			var spec := _chain_spec(realm_key, stage_pick, 5)
			spec["tag"] = tag
			var listing := _campaign(spec)
			if listing == null:
				return { "ok": false, "error": "no path for %s" % tag }
			for sit: Dictionary in RealmService.selected_stage(listing.flow_ctx)["explore_map"]["situations"]:
				var id := str(sit["id"])
				var real := _campaign(spec)
				HealthTests._engage(real, id)
				var theirs := real.flow_ctx.encounter_ctx
				if theirs == null:
					continue
				var probe := _campaign(spec)
				var mine := _enter_link(probe, id, theirs.resolution_mode, bool(sit["revealed"]))
				var where := "%s %s %s" % [tag, id, theirs.resolution_mode]
				if _fight_print(mine) != _fight_print(theirs):
					return { "ok": false, "error": "another fight than on the real route: " + where }
				if not driven and theirs.resolution_mode == EncounterResolutionModes.COMBAT:
					driven = true
					_drive_link(real, theirs)
					_drive_link(probe, mine)
					if _fight_print(mine) != _fight_print(theirs) or JSON.stringify(mine.combat_result) != JSON.stringify(theirs.combat_result):
						return { "ok": false, "error": "another end than on the real route: " + where }
				compared += 1
	print("RISK_MIRROR fights compared: %d" % compared)
	return { "ok": compared >= 6 and driven, "error": "only %d real fights to compare" % compared }


static func _fight_print(ectx: EncounterContext) -> String:
	return JSON.stringify([ectx.encounter_id, ectx.resolution_mode, ectx.actors, ectx.terrain], "", true)
