# res://tests/DebugThreadTests.gd
# V2-WEAVE-003 step 4b: the TEMPORARY debug.thread.grant and debug.thread.age commands, driven through
# FlowRuntime.dispatch on a real ConfigService. Cap and loss numbers are read from the shipped config.

class_name DebugThreadTests
extends RefCounted

const _GRANT := "debug.thread.grant"
const _AGE := "debug.thread.age"


static func register(runner: CoreTestRunner) -> void:
	var names := ["grant_creates_threads_in_order", "grant_over_cap_arrives_loose", "grant_denials_change_nothing",
		"age_without_loose_says_so", "age_ages_forgives_and_unravels", "age_steps_distinct_trigger_ids",
		"age_generated_ids_never_repeat", "age_repeat_id_not_double_processed", "age_denials_change_nothing",
		"commands_flush_once_and_round_trip", "grant_refreshes_sanctum_snapshot", "age_refreshes_sanctum_snapshot",
		"age_repeat_multi_step_not_rerun", "age_generated_ids_continue_after_given_id", "console_parse_grant", "console_parse_age", "console_lines",
		"console_parse_hazard_reveal", "console_parse_hazard_place", "console_parse_hazard_trap", "console_lines_hazard_trap"]
	for n in names:
		runner.register_test("debug_thread/" + n, Callable(DebugThreadTests, "_t_" + n))


static func _eq(m: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		m.append("%s: got %s, want %s" % [label, str(got), str(want)])


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _env(tag: String) -> Dictionary:
	var logger := StructuredLogger.new()
	logger.set_level(StructuredLogger.LEVEL_DEBUG)
	var path := TestSaveHarness.fresh_save_path("debug_thread_%s.json" % tag, "debug_thread")
	var rt := FlowRuntime.new(logger, ConfigService.new(), path)
	rt.boot()
	rt.flow_machine.transition(FlowStateIds.SANCTUM, rt.flow_ctx, logger, 1, "test")
	var s: Dictionary = rt.flow_ctx.save_data["sanctum"]
	s["threads"] = {}
	s["thread_seq_next"] = 0
	s["last_loose_token"] = ""
	s["unravel_ledger"] = []
	s["first_loose_used"] = false
	s["weave_since_tick"] = false
	s["roster"] = []
	rt.dispatch({ "type": "debug.seed.show" })
	return { "rt": rt, "logger": logger, "path": path }


static func _sanctum(env: Dictionary) -> Dictionary:
	return (env["rt"] as FlowRuntime).flow_ctx.save_data["sanctum"]


static func _threads(env: Dictionary) -> Dictionary:
	return _sanctum(env)["threads"]


static func _cap(env: Dictionary) -> int:
	var rt: FlowRuntime = env["rt"]
	return ThreadService.cap_for(rt.flow_ctx.save_data, rt.config_service)


static func _grant(env: Dictionary, count: Variant, virtue: String = "", tier: String = "") -> int:
	var p := { "count": count }
	if virtue != "":
		p["virtue"] = virtue
	if tier != "":
		p["tier"] = tier
	return _send(env, { "type": _GRANT, "payload": p })


static func _age(env: Dictionary, steps: Variant, trigger: String = "") -> int:
	var p := { "steps": steps }
	if trigger != "":
		p["trigger_id"] = trigger
	return _send(env, { "type": _AGE, "payload": p })


## Dispatches and returns the number of save flushes it caused.
static func _send(env: Dictionary, action: Dictionary) -> int:
	var logger: StructuredLogger = env["logger"]
	logger.clear()
	(env["rt"] as FlowRuntime).dispatch(action)
	return _logs(env, "save.flush").size()


static func _logs(env: Dictionary, type: String) -> Array:
	var out: Array = []
	for e in (env["logger"] as StructuredLogger).get_logs():
		if str((e as Dictionary).get("type", "")) == type:
			out.append((e as Dictionary).get("data", {}))
	return out


static func _snapshot(env: Dictionary) -> String:
	return JSON.stringify([_sanctum(env), (env["rt"] as FlowRuntime).flow_ctx.save_data.get("economy", {})], "", true)


static func _t_grant_creates_threads_in_order() -> Dictionary:
	var m: Array = []
	var env := _env("grant_order")
	_grant(env, 3)
	var ths: Array = _threads(env).values()
	_eq(m, "three threads", ths.size(), 3)
	var seqs: Array = []
	var ids: Dictionary = {}
	for th: Dictionary in ths:
		seqs.append(int(th["arrived_seq"]))
		ids[th["id"]] = true
		_eq(m, "loose_ticks 0", int(th["loose_ticks"]), 0)
		_eq(m, "tier default clean", th["quality_tier"], "clean")
	seqs.sort()
	_eq(m, "arrived_seq 0,1,2", seqs, [0, 1, 2])
	_eq(m, "unique ids", ids.size(), 3)
	_eq(m, "seq counter", int(_sanctum(env)["thread_seq_next"]), 3)
	var virtues: Dictionary = {}
	for th: Dictionary in ths:
		virtues[th["virtue"]] = true
	_eq(m, "default virtues cycle (3 distinct)", virtues.size(), 3)
	_grant(env, 2, "wisdom", "broken")
	_eq(m, "second batch adds, ids stay unique", _threads(env).size(), 5)
	_eq(m, "seq continues", int(_sanctum(env)["thread_seq_next"]), 5)
	var wise := 0
	for th: Dictionary in _threads(env).values():
		if th["virtue"] == "wisdom" and th["quality_tier"] == "broken" and th["realm_id"] == "debug.thread":
			wise += 1
	_eq(m, "given virtue, tier and debug realm", wise, 2)
	return _done(m)


static func _t_grant_over_cap_arrives_loose() -> Dictionary:
	var m: Array = []
	var env := _env("grant_cap")
	var cap := _cap(env)
	if cap < 1 or cap > 10:
		return { "ok": false, "error": "test needs 1 <= cap <= 10, got %d" % cap }
	_grant(env, cap + 2)
	var ths: Dictionary = _threads(env)
	var rt: FlowRuntime = env["rt"]
	_eq(m, "held", ThreadService.held_ids(ths, cap).size(), cap)
	_eq(m, "loose", ThreadService.loose_ids(ths, cap).size(), 2)
	for tid in ThreadService.loose_ids(ths, cap):
		_eq(m, "loose arrived last", int(ths[tid]["arrived_seq"]) >= cap, true)
	var line: Dictionary = _logs(env, _GRANT)[0]
	_eq(m, "log held and loose", [line["held"], line["loose"]], [cap, 2])
	_eq(m, "cap unchanged by grant", ThreadService.cap_for(rt.flow_ctx.save_data, rt.config_service), cap)
	return _done(m)


static func _t_grant_denials_change_nothing() -> Dictionary:
	var m: Array = []
	var env := _env("grant_deny")
	_grant(env, 1)
	var before := _snapshot(env)
	var bad: Array = [[0, "", ""], [13, "", ""], [-1, "", ""], ["2", "", ""], [1.5, "", ""], [1, "nope", ""], [1, "", "shiny"]]
	for b in bad:
		var flushes := _grant(env, b[0], b[1], b[2])
		_eq(m, "no change for %s" % str(b), _snapshot(env), before)
		_eq(m, "no flush for %s" % str(b), flushes, 0)
		_eq(m, "denial logged for %s" % str(b), _logs(env, _GRANT + ".denied").size(), 1)
	return _done(m)


static func _t_age_without_loose_says_so() -> Dictionary:
	var m: Array = []
	var env := _env("age_none")
	_grant(env, 2)
	var cap_ok := _cap(env) >= 2
	_eq(m, "setup: both held", cap_ok, true)
	_age(env, 1)
	var lines := _logs(env, _AGE)
	_eq(m, "one line", lines.size(), 1)
	_eq(m, "says no loose Threads", str(lines[0]["note"]), "no loose Threads")
	_eq(m, "aged empty", lines[0]["aged"], [])
	for th: Dictionary in _threads(env).values():
		_eq(m, "held never age", int(th["loose_ticks"]), 0)
	_eq(m, "ledger empty", (_sanctum(env)["unravel_ledger"] as Array).size(), 0)
	return _done(m)


static func _t_age_ages_forgives_and_unravels() -> Dictionary:
	var m: Array = []
	var env := _env("age_unravel")
	var rt: FlowRuntime = env["rt"]
	var tc := ConfigService.get_threads_cfg(rt.config_service)
	var need := int(tc["unravel_ticks"])
	if need < 1 or need * 2 > 12 or not bool(tc["first_loose_forgiven"]) or int(tc["unravel_max_per_tick"]) < 1:
		return { "ok": false, "error": "test needs unravel_ticks*2 <= 12 and first_loose_forgiven true (config changed?)" }
	var cap := _cap(env)
	_grant(env, cap + 1, "courage", "compromised")
	var loose_id: String = ThreadService.loose_ids(_threads(env), cap)[0]
	_age(env, need - 1)
	_eq(m, "ticks before the limit", int(_threads(env)[loose_id]["loose_ticks"]), need - 1)
	_eq(m, "nothing lost yet", (_sanctum(env)["unravel_ledger"] as Array).size(), 0)
	var last_before: Dictionary = _logs(env, _AGE).back()
	_eq(m, "coming undone reported on the last step", (last_before["coming_undone"] as Array).has(loose_id), true)
	_age(env, 1)
	var line: Dictionary = _logs(env, _AGE)[0]
	_eq(m, "first loose forgiven, reported", line["forgiven"], [loose_id])
	_eq(m, "forgiven Thread stays, ticks reset", int(_threads(env)[loose_id]["loose_ticks"]), 0)
	var cont_before := int(_sanctum(env)["continuity"])
	_age(env, need)
	var lines := _logs(env, _AGE)
	_eq(m, "one log line per step", lines.size(), need)
	var last: Dictionary = lines.back()
	_eq(m, "unravel reported with a ledger entry", (last["unravelled"] as Array).size(), 1)
	_eq(m, "entry names the Thread", last["unravelled"][0]["thread_id"], loose_id)
	_eq(m, "Thread removed", _threads(env).has(loose_id), false)
	var ledger: Array = _sanctum(env)["unravel_ledger"]
	_eq(m, "ledger holds forgiven then lost", [ledger.size(), ledger.back()["forgiven"]], [2, false])
	_eq(m, "Continuity paid", int(_sanctum(env)["continuity"]) < cont_before or cont_before == 0, true)
	_eq(m, "unravel logged by the service", _logs(env, "thread.unravel").size(), 1)
	return _done(m)


static func _t_age_steps_distinct_trigger_ids() -> Dictionary:
	var m: Array = []
	var env := _env("age_ids")
	_age(env, 3, "X")
	var ids: Array = []
	for l in _logs(env, _AGE):
		ids.append(l["trigger_id"])
	_eq(m, "given id with step suffix", ids, ["X#1", "X#2", "X#3"])
	_age(env, 1, "Y")
	_eq(m, "one step keeps the given id", _logs(env, _AGE)[0]["trigger_id"], "Y")
	return _done(m)


static func _t_age_generated_ids_never_repeat() -> Dictionary:
	var m: Array = []
	var env := _env("age_gen")
	var seen: Dictionary = {}
	for call in [2, 1, 3]:
		_age(env, call)
		for l in _logs(env, _AGE):
			var id := str(l["trigger_id"])
			if seen.has(id):
				m.append("repeated id " + id)
			seen[id] = true
			_eq(m, "never ignored as a repeat: " + id, l["ignored_repeat"], false)
	_eq(m, "six distinct ids", seen.size(), 6)
	_eq(m, "ids counted on", seen.has("debug.age.6"), true)
	return _done(m)


static func _t_age_repeat_id_not_double_processed() -> Dictionary:
	var m: Array = []
	var env := _env("age_repeat")
	var cap := _cap(env)
	_grant(env, cap + 1, "courage", "compromised")
	var tid: String = ThreadService.loose_ids(_threads(env), cap)[0]
	_age(env, 1, "R")
	_eq(m, "aged once", int(_threads(env)[tid]["loose_ticks"]), 1)
	_age(env, 1, "R")
	_eq(m, "repeat ignored", int(_threads(env)[tid]["loose_ticks"]), 1)
	_eq(m, "repeat reported", _logs(env, _AGE)[0]["ignored_repeat"], true)
	return _done(m)


static func _t_age_denials_change_nothing() -> Dictionary:
	var m: Array = []
	var env := _env("age_deny")
	_grant(env, _cap(env) + 1)
	var before := _snapshot(env)
	for bad in [0, 13, -2, "3", 2.5]:
		var flushes := _age(env, bad)
		_eq(m, "no change for %s" % str(bad), _snapshot(env), before)
		_eq(m, "no flush for %s" % str(bad), flushes, 0)
		_eq(m, "denial logged for %s" % str(bad), _logs(env, _AGE + ".denied").size(), 1)
	var hash_before := _snapshot(env)
	var hash_flushes := _age(env, 2, "x#1")
	_eq(m, "no change for hash id", _snapshot(env), hash_before)
	_eq(m, "no flush for hash id", hash_flushes, 0)
	var hash_denials := _logs(env, _AGE + ".denied")
	_eq(m, "hash denial logged", hash_denials.size(), 1)
	_eq(m, "hash denial reason", hash_denials[0].get("reason", "") if hash_denials.size() == 1 else "", "trigger_id_contains_hash")
	return _done(m)


static func _t_commands_flush_once_and_round_trip() -> Dictionary:
	var m: Array = []
	var env := _env("roundtrip")
	var cap := _cap(env)
	_eq(m, "grant flushes once", _grant(env, cap + 2, "truth", "compromised"), 1)
	_eq(m, "age flushes once", _age(env, 2), 1)
	# The save loads whole numbers as floats; compare after the same JSON pass.
	var want := JSON.stringify(JSON.parse_string(JSON.stringify([_threads(env), _sanctum(env)["unravel_ledger"], _sanctum(env)["last_loose_token"]])), "", true)
	var rt2 := FlowRuntime.new(env["logger"], ConfigService.new(), str(env["path"]))
	rt2.boot()
	var s2: Dictionary = rt2.flow_ctx.save_data["sanctum"]
	var got := JSON.stringify(JSON.parse_string(JSON.stringify([s2["threads"], s2["unravel_ledger"], s2["last_loose_token"]])), "", true)
	_eq(m, "saved result survives a reload", got, want)
	TestSaveHarness.remove_save_artifacts(str(env["path"]))
	return _done(m)


static func _data(env: Dictionary) -> Dictionary:
	return (env["rt"] as FlowRuntime).flow_ctx.last_snapshot["data"]


static func _t_grant_refreshes_sanctum_snapshot() -> Dictionary:
	var m: Array = []
	var env := _env("grant_refresh")
	var rt: FlowRuntime = env["rt"]
	_eq(m, "setup: Sanctum", str(rt.flow_ctx.last_snapshot.get("type", "")), FlowStateIds.SANCTUM)
	var cap := _cap(env)
	_eq(m, "before: nothing held", (_data(env)["thread_held"] as Array).size(), 0)
	_grant(env, cap + 2)
	_eq(m, "held list rebuilt", (_data(env)["thread_held"] as Array).size(), cap)
	_eq(m, "loose list rebuilt", (_data(env)["thread_loose"] as Array).size(), 2)
	return _done(m)


static func _t_age_refreshes_sanctum_snapshot() -> Dictionary:
	var m: Array = []
	var env := _env("age_refresh")
	var rt: FlowRuntime = env["rt"]
	var tc := ConfigService.get_threads_cfg(rt.config_service)
	var need := int(tc["unravel_ticks"])
	if need < 1 or need * 2 > 12 or not bool(tc["first_loose_forgiven"]):
		return { "ok": false, "error": "test needs unravel_ticks*2 <= 12 and first_loose_forgiven true (config changed?)" }
	var cap := _cap(env)
	_grant(env, cap + 1, "courage", "compromised")
	_eq(m, "loose Thread listed", (_data(env)["thread_loose"] as Array).size(), 1)
	_age(env, need - 1)
	_eq(m, "step shows last_step", (_data(env)["thread_loose"][0] as Dictionary)["step"], "last_step")
	_age(env, need + 1)
	_eq(m, "unravelled Thread gone from the loose list", (_data(env)["thread_loose"] as Array).size(), 0)
	_eq(m, "unease fact cleared", _data(env)["a_thread_is_loose"], false)
	return _done(m)


static func _t_age_repeat_multi_step_not_rerun() -> Dictionary:
	var m: Array = []
	var env := _env("age_repeat3")
	_grant(env, _cap(env) + 1, "courage", "compromised")
	_age(env, 3, "Z")
	var after_first := _snapshot(env)
	_eq(m, "last token is the final tick", _sanctum(env)["last_loose_token"], "Z#3")
	_age(env, 3, "Z")
	_eq(m, "repeat changes nothing", _snapshot(env), after_first)
	var lines := _logs(env, _AGE)
	_eq(m, "one line for the whole repeat", lines.size(), 1)
	_eq(m, "reported as a repeat", lines[0]["ignored_repeat"], true)
	_age(env, 2, "Z")
	_eq(m, "a different step count is a new command", _logs(env, _AGE).size(), 2)
	return _done(m)


static func _t_age_generated_ids_continue_after_given_id() -> Dictionary:
	var m: Array = []
	var env := _env("age_gen_given")
	_age(env, 1)
	_eq(m, "first generated", _logs(env, _AGE)[0]["trigger_id"], "debug.age.1")
	_age(env, 1, "G")
	_age(env, 1)
	_eq(m, "generated id does not restart", _logs(env, _AGE)[0]["trigger_id"], "debug.age.2")
	return _done(m)


static func _parse(words: Array) -> Dictionary:
	var app: GDScript = load("res://ui/AppRoot.gd")
	return app.parse_thread_command(PackedStringArray(words))


static func _t_console_parse_grant() -> Dictionary:
	var m: Array = []
	_eq(m, "count only", str(_parse(["thread", "grant", "6"])["action"]), str({ "type": _GRANT, "payload": { "count": 6 } }))
	_eq(m, "virtue and tier", str(_parse(["thread", "grant", "2", "Wisdom", "broken"])["action"]), str({ "type": _GRANT, "payload": { "count": 2, "virtue": "wisdom", "tier": "broken" } }))
	_eq(m, "tier only", str(_parse(["thread", "grant", "1", "clean"])["action"]), str({ "type": _GRANT, "payload": { "count": 1, "tier": "clean" } }))
	_eq(m, "virtue only", str(_parse(["thread", "grant", "1", "truth"])["action"]), str({ "type": _GRANT, "payload": { "count": 1, "virtue": "truth" } }))
	for words in [["thread"], ["thread", "grant"], ["thread", "grant", "x"], ["thread", "grant", "0"], ["thread", "grant", "-2"], ["thread", "grant", "1.5"],
			["thread", "grant", "2", "truth", "shiny"], ["thread", "grant", "2", "truth", "broken", "junk"], ["thread", "melt", "2"]]:
		var r := _parse(words)
		if r["ok"] != false or not str(r["usage"]).begins_with("Usage: thread") or not (r["action"] as Dictionary).is_empty():
			m.append("%s should give usage, got %s" % [str(words), str(r)])
	return _done(m)


static func _t_console_parse_age() -> Dictionary:
	var m: Array = []
	_eq(m, "default", str(_parse(["thread", "age"])["action"]), str({ "type": _AGE, "payload": { "steps": 1 } }))
	_eq(m, "steps", str(_parse(["thread", "age", "3"])["action"]), str({ "type": _AGE, "payload": { "steps": 3 } }))
	_eq(m, "steps and id", str(_parse(["thread", "age", "1", "R"])["action"]), str({ "type": _AGE, "payload": { "steps": 1, "trigger_id": "R" } }))
	for words in [["thread", "age", "x"], ["thread", "age", "0"], ["thread", "age", "2.5"], ["thread", "age", "1", "R", "junk"]]:
		var r := _parse(words)
		if r["ok"] != false or not str(r["usage"]).begins_with("Usage: thread age") or not (r["action"] as Dictionary).is_empty():
			m.append("%s should give usage, got %s" % [str(words), str(r)])
	return _done(m)


static func _parse_hazard(words: Array) -> Dictionary:
	var app: GDScript = load("res://ui/AppRoot.gd")
	return app.parse_hazard_command(PackedStringArray(words))


static func _t_console_parse_hazard_reveal() -> Dictionary:
	var m: Array = []
	_eq(m, "list", str(_parse_hazard(["hazard", "reveal"])["action"]), str({ "type": "debug.hazard.reveal", "all": false }))
	_eq(m, "all", str(_parse_hazard(["hazard", "reveal", "ALL"])["action"]), str({ "type": "debug.hazard.reveal", "all": true }))
	for words in [["hazard"], ["hazard", "reveal", "some"], ["hazard", "reveal", "all", "x"], ["hazard", "melt"]]:
		var r := _parse_hazard(words)
		if r["ok"] != false or not str(r["usage"]).begins_with("Usage: hazard") or not (r["action"] as Dictionary).is_empty():
			m.append("%s should give usage, got %s" % [str(words), str(r)])
	return _done(m)


static func _t_console_parse_hazard_place() -> Dictionary:
	var m: Array = []
	_eq(m, "place", str(_parse_hazard(["hazard", "place", "Burning", "3", "-1"])["action"]),
		str({ "type": "debug.hazard.place", "hazard_type": "burning", "col": 3, "row": -1 }))
	for words in [["hazard", "place"], ["hazard", "place", "unstable", "1"], ["hazard", "place", "lava", "1", "2"],
			["hazard", "place", "binding", "a", "2"], ["hazard", "place", "binding", "1.5", "2"], ["hazard", "place", "binding", "1", "2", "3"]]:
		var r := _parse_hazard(words)
		if r["ok"] != false or not str(r["usage"]).begins_with("Usage: hazard") or not (r["action"] as Dictionary).is_empty():
			m.append("%s should give usage, got %s" % [str(words), str(r)])
	return _done(m)


# Mutation check: change `parts.size() == 2` to `parts.size() >= 2` in parse_hazard_command; the "hazard trap 1" case then fails.
static func _t_console_parse_hazard_trap() -> Dictionary:
	var m: Array = []
	_eq(m, "trap", str(_parse_hazard(["hazard", "TRAP"])["action"]), str({ "type": "debug.hazard.trap" }))
	for words in [["hazard", "trap", "1"], ["hazard", "trap", "unstable", "1", "2"]]:
		var r := _parse_hazard(words)
		if r["ok"] != false or not str(r["usage"]).contains("hazard trap") or not (r["action"] as Dictionary).is_empty():
			m.append("%s should give usage, got %s" % [str(words), str(r)])
	return _done(m)


static func _t_console_lines_hazard_trap() -> Dictionary:
	var m: Array = []
	var app: GDScript = load("res://ui/AppRoot.gd")
	var logs := [
		{ "type": "debug.hazard.trap", "data": { "id": "h7", "col": 4, "row": 2, "party": { "col": 1, "row": 0 } } },
		{ "type": "debug.hazard.trap.denied", "data": { "reason": "ambush_gated", "message": "Too early." } },
		{ "type": "debug.hazard.trap.denied", "data": { "reason": "no_active_stage" } },
	]
	var lines: Array = app.hazard_console_lines(logs, 0)
	_eq(m, "count", lines.size(), 3)
	if lines.size() == 3:
		_eq(m, "trap", lines[0], "hazard trap: h7 trapped unstable at (4,2), hidden. Party at (1,0).")
		_eq(m, "denied message", lines[1], "hazard trap: Too early.")
		_eq(m, "denied reason", lines[2], "hazard trap: no_active_stage")
	return _done(m)


static func _t_console_lines() -> Dictionary:
	var m: Array = []
	var app: GDScript = load("res://ui/AppRoot.gd")
	var logs := [
		{ "type": "other", "data": {} },
		{ "type": "debug.thread.grant", "data": { "granted": ["a", "b"], "tier": "broken", "cap": 6, "held": 2, "loose": 0 } },
		{ "type": "debug.thread.grant.denied", "data": { "reason": "unknown_tier" } },
		{ "type": "debug.thread.age.denied", "data": { "reason": "steps_out_of_range_1_12" } },
		{ "type": "debug.thread.age", "data": { "step": 1, "steps": 2, "trigger_id": "R#1", "loose_before_call": 0,
			"ignored_repeat": false, "skipped": false, "skip_reason": "", "aged": [], "coming_undone": [], "forgiven": [],
			"unravelled": [], "note": "no loose Threads" } },
		{ "type": "debug.thread.age", "data": { "step": 2, "steps": 2, "trigger_id": "R#2", "loose_before_call": 1,
			"ignored_repeat": false, "skipped": true, "skip_reason": "bad_cfg", "aged": ["t1"], "coming_undone": ["t2"], "forgiven": ["t3"],
			"unravelled": [{ "thread_id": "t4", "virtue": "truth", "quality_tier": "clean", "echo_ids": ["e1"] }] } },
	]
	var lines: Array = app.thread_console_lines(logs, 1)
	_eq(m, "line count", lines.size(), 7)
	if lines.size() == 7:
		_eq(m, "grant", lines[0], "thread grant: granted a, b | tier broken | cap 6 | held 2 | loose 0")
		_eq(m, "grant denied", lines[1], "thread grant denied: unknown_tier")
		_eq(m, "age denied", lines[2], "thread age denied: steps_out_of_range_1_12")
		if not (lines[3] as String).begins_with("thread age step 1 of 2 | trigger_id R#1 | loose_before_call 0 | ignored_repeat false | skipped false | aged []"):
			m.append("age step 1: " + str(lines[3]))
		_eq(m, "note", lines[4], "  note: no loose Threads")
		if not (lines[5] as String).contains("skipped true (bad_cfg)") or not (lines[5] as String).contains("forgiven [\"t3\"]"):
			m.append("age step 2: " + str(lines[5]))
		_eq(m, "unravelled", lines[6], "  unravelled: thread_id t4 | virtue truth | quality_tier clean | echo_ids [\"e1\"]")
	return _done(m)
