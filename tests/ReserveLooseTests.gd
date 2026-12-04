# res://tests/ReserveLooseTests.gd
# V2-WEAVE-003 step 4: ThreadService.advance_reserve_loose, called DIRECTLY (nothing in production calls it).
# Pure saves built here; no FlowRuntime. Cfg numbers are test values, not the shipped ones.

class_name ReserveLooseTests
extends RefCounted


static func register(runner: CoreTestRunner) -> void:
	var names := ["held_never_age", "loose_aging_and_coming_undone", "clean_needs_extra_ticks", "one_per_call_oldest_first",
		"first_loose_forgiven_once", "skip_after_accept_and_reject", "defer_skip_run_limit", "repeat_token_ignored",
		"penalty_floor_and_amount", "morale_to_drawn_echoes_only_and_ledger", "promotion_stops_aging",
		"save_load_keeps_fields", "arrival_below_cap_is_held", "config_guard_shipped_loss_keys",
		"missing_loss_config_is_loud_and_loses_nothing", "missing_defer_max_gives_no_defer_skip",
		"unravel_with_no_fit_echo_and_empty_roster", "drawn_threshold_boundary", "max_per_tick_two_and_three",
		"thread_without_loose_ticks_ages_from_zero",
		"missing_rite_and_block_config_is_loud", "unravel_erases_by_dict_key", "forgiven_fact_in_result_and_ledger",
		"non_dictionary_threads_block_is_loud", "empty_trigger_is_refused"]
	for n in names:
		runner.register_test("reserve_loose/" + n, Callable(ReserveLooseTests, "_t_" + n))


static func _eq(m: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		m.append("%s: got %s, want %s" % [label, str(got), str(want)])


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _logger() -> StructuredLogger:
	var l := StructuredLogger.new()
	l.set_level("off")
	return l


static func _cfg(forgive: bool = false) -> Dictionary:
	var rite: Dictionary = WeavingRiteTests._make_cfg()
	rite["max_candidates"] = 1
	return {
		"threads": { "base_reserve_cap": 2, "cap_by_band": {}, "unravel_ticks": 3, "clean_extra_ticks": 2, "first_loose_forgiven": forgive,
			"unravel_continuity_penalty": 3, "unravel_morale_delta": -6, "unravel_max_per_tick": 1, "defer_pause_max_run": 2 },
		"continuity": {},
		"weaving_rite": rite,
	}


static func _echo(id: String, vector: String) -> Dictionary:
	return WeavingRiteTests._make_echo(id, vector, 60, 10)


## n Threads arriving in order thread.0..n-1 (arrived_seq = index). Cap 2: the first two are held.
static func _save(tiers: Array, continuity: int = 10, virtue: String = "courage") -> Dictionary:
	var threads: Dictionary = {}
	for i in range(tiers.size()):
		threads["thread.%d" % i] = { "id": "thread.%d" % i, "virtue": virtue, "quality_tier": tiers[i], "arrived_seq": i, "loose_ticks": 0 }
	return { "sanctum": { "continuity": continuity, "threads": threads, "roster": [_echo("echo.1", "vanguard"), _echo("echo.2", "protector"), _echo("echo.3", "seeker")] } }


static func _adv(save: Dictionary, token: String, cfg: Dictionary) -> Dictionary:
	return ThreadService.advance_reserve_loose(save, token, cfg, 1, _logger())


static func _sanctum(save: Dictionary) -> Dictionary:
	return save["sanctum"]


static func _ticks(save: Dictionary, id: String) -> int:
	return int((_sanctum(save)["threads"] as Dictionary)[id]["loose_ticks"])


static func _t_held_never_age() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	for i in range(5):
		_adv(save, "t%d" % i, _cfg())
	_eq(m, "held thread.0 never ages", _ticks(save, "thread.0"), 0)
	_eq(m, "held thread.1 never ages", _ticks(save, "thread.1"), 0)
	return _done(m)


static func _t_loose_aging_and_coming_undone() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	var r1 := _adv(save, "a", _cfg())
	_eq(m, "call 1 aged", r1["aged"], ["thread.2"])
	_eq(m, "call 1 not yet coming undone", r1["coming_undone"], [])
	var r2 := _adv(save, "b", _cfg())
	_eq(m, "call 2: ticks 2", _ticks(save, "thread.2"), 2)
	_eq(m, "call 2: coming undone one tick early", r2["coming_undone"], ["thread.2"])
	_eq(m, "call 2: still stored", (_sanctum(save)["threads"] as Dictionary).has("thread.2"), true)
	var r3 := _adv(save, "c", _cfg())
	_eq(m, "call 3: unravelled", (r3["unravelled"] as Array).size(), 1)
	_eq(m, "call 3: removed", (_sanctum(save)["threads"] as Dictionary).has("thread.2"), false)
	return _done(m)


static func _t_clean_needs_extra_ticks() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "clean"])
	for i in range(3):
		_adv(save, "c%d" % i, _cfg())
	_eq(m, "clean Thread survives unravel_ticks", (_sanctum(save)["threads"] as Dictionary).has("thread.2"), true)
	var r4 := _adv(save, "c3", _cfg())
	_eq(m, "clean: coming undone at 4 (required 5)", r4["coming_undone"], ["thread.2"])
	var r5 := _adv(save, "c4", _cfg())
	_eq(m, "clean: unravelled at 5", (r5["unravelled"] as Array).size(), 1)
	return _done(m)


static func _t_one_per_call_oldest_first() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised", "compromised", "compromised"])
	for i in range(2):
		_adv(save, "p%d" % i, _cfg())
	var r3 := _adv(save, "p2", _cfg())
	_eq(m, "call 3 unravels one, the oldest", (r3["unravelled"] as Array).map(func(e): return e["thread_id"]), ["thread.2"])
	var r4 := _adv(save, "p3", _cfg())
	_eq(m, "call 4 unravels the next oldest", (r4["unravelled"] as Array).map(func(e): return e["thread_id"]), ["thread.3"])
	_eq(m, "the youngest is still stored and due", (_sanctum(save)["threads"] as Dictionary).has("thread.4"), true)
	return _done(m)


## Reading: the forgiven Thread uses the one slot of that call; it stays, its loose_ticks reset to 0,
## and the ledger records it as forgiven. No Continuity or morale cost.
static func _t_first_loose_forgiven_once() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised", "compromised"])
	var cfg := _cfg(true)
	for i in range(2):
		_adv(save, "f%d" % i, cfg)
	var r3 := _adv(save, "f2", cfg)
	_eq(m, "forgiven list", r3["forgiven"], ["thread.2"])
	_eq(m, "nothing unravelled in the forgiving call", (r3["unravelled"] as Array).size(), 0)
	_eq(m, "kept with ticks reset", _ticks(save, "thread.2"), 0)
	_eq(m, "first_loose_used set", bool(_sanctum(save)["first_loose_used"]), true)
	_eq(m, "ledger says forgiven", (_sanctum(save)["unravel_ledger"] as Array)[0]["forgiven"], true)
	_eq(m, "Continuity untouched by a forgiven Thread", int(_sanctum(save)["continuity"]), 10)
	var r4 := _adv(save, "f3", cfg)
	_eq(m, "the next due Thread really unravels (thread.3 is oldest due)", (r4["unravelled"] as Array).map(func(e): return e["thread_id"]), ["thread.3"])
	return _done(m)


static func _t_skip_after_accept_and_reject() -> Dictionary:
	var m: Array = []
	for outcome in ["accept", "reject"]:
		var save := _save(["compromised", "compromised", "compromised"])
		ThreadService.note_weave_outcome(save, outcome, _cfg()["threads"])
		var r1 := _adv(save, "s1", _cfg())
		_eq(m, "%s: next call skipped" % outcome, r1["skipped"], true)
		_eq(m, "%s: skipped call ages nothing" % outcome, _ticks(save, "thread.2"), 0)
		_eq(m, "%s: skipped call still records the token" % outcome, str(_sanctum(save)["last_loose_token"]), "s1")
		var r2 := _adv(save, "s2", _cfg())
		_eq(m, "%s: the call after runs" % outcome, [r2["skipped"], _ticks(save, "thread.2")], [false, 1])
	return _done(m)


static func _t_defer_skip_run_limit() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	var tcfg: Dictionary = _cfg()["threads"]
	for i in range(2):
		ThreadService.note_weave_outcome(save, "defer", tcfg)
		var r := _adv(save, "d%d" % i, _cfg())
		_eq(m, "defer %d: tick skipped" % i, r["skipped"], true)
	_eq(m, "run counted 2", int(_sanctum(save)["defer_skip_run"]), 2)
	ThreadService.note_weave_outcome(save, "defer", tcfg)
	_eq(m, "third defer in a row sets no skip", bool(_sanctum(save)["weave_since_tick"]), false)
	var r3 := _adv(save, "d3", _cfg())
	_eq(m, "third tick runs", [r3["skipped"], _ticks(save, "thread.2")], [false, 1])
	_eq(m, "an advance that runs resets the run", int(_sanctum(save)["defer_skip_run"]), 0)
	ThreadService.note_weave_outcome(save, "defer", tcfg)
	ThreadService.note_weave_outcome(save, "accept", tcfg)
	_eq(m, "accept resets the run", int(_sanctum(save)["defer_skip_run"]), 0)
	return _done(m)


static func _t_repeat_token_ignored() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	_adv(save, "same", _cfg())
	var r := _adv(save, "same", _cfg())
	_eq(m, "repeat is ignored", r["ignored_repeat"], true)
	_eq(m, "repeat ages nothing", _ticks(save, "thread.2"), 1)
	ThreadService.note_weave_outcome(save, "accept", _cfg()["threads"])
	_adv(save, "skipme", _cfg())
	var again := _adv(save, "skipme", _cfg())
	_eq(m, "a skipped call's token is also ignored on repeat", again["ignored_repeat"], true)
	return _done(m)


static func _t_penalty_floor_and_amount() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"], 10)
	for i in range(3):
		_adv(save, "x%d" % i, _cfg())
	_eq(m, "Continuity 10 -> 7", int(_sanctum(save)["continuity"]), 7)
	var zero := _save(["compromised", "compromised", "compromised"], 0)
	for i in range(3):
		_adv(zero, "y%d" % i, _cfg())
	_eq(m, "Continuity 0 stays 0", int(_sanctum(zero)["continuity"]), 0)
	return _done(m)


static func _t_morale_to_drawn_echoes_only_and_ledger() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	var before: Dictionary = {}
	for e in (_sanctum(save)["roster"] as Array):
		before[e["id"]] = int(e["emotion"]["morale_current"])
	var res: Dictionary
	for i in range(3):
		res = _adv(save, "m%d" % i, _cfg())
	var entry: Dictionary = (res["unravelled"] as Array)[0]
	_eq(m, "max_candidates 1, tie by id: echo.1 only", entry["echo_ids"], ["echo.1"])
	for e in (_sanctum(save)["roster"] as Array):
		var want: int = before[e["id"]] - (6 if e["id"] == "echo.1" else 0)
		_eq(m, "morale of %s" % e["id"], int(e["emotion"]["morale_current"]), want)
	var ledger: Array = _sanctum(save)["unravel_ledger"]
	_eq(m, "one ledger entry (never silent)", ledger.size(), 1)
	_eq(m, "ledger fields", [ledger[0]["thread_id"], ledger[0]["virtue"], ledger[0]["quality_tier"], ledger[0]["arrived_seq"], ledger[0]["trigger_id"], ledger[0]["forgiven"]],
		["thread.2", "courage", "compromised", 2, "m2", false])
	return _done(m)


## A loose Thread that becomes held (a held one is woven away, or the cap grows) stops aging.
static func _t_promotion_stops_aging() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	_adv(save, "a", _cfg())
	_eq(m, "loose Thread aged once", _ticks(save, "thread.2"), 1)
	(_sanctum(save)["threads"] as Dictionary).erase("thread.0")
	_adv(save, "b", _cfg())
	_eq(m, "promoted by a weave: no more aging", _ticks(save, "thread.2"), 1)
	var grown := _save(["compromised", "compromised", "compromised"], 15)
	_adv(grown, "a", _cfg())
	var cfg := _cfg()
	(cfg["threads"] as Dictionary)["cap_by_band"] = { "role": 3 }
	cfg["continuity"] = { "bands": [{ "name": "awakening", "min_points": 0 }, { "name": "role", "min_points": 15 }] }
	_adv(grown, "b", cfg)
	_eq(m, "promoted by cap growth: no more aging", _ticks(grown, "thread.2"), 1)
	return _done(m)


static func _t_save_load_keeps_fields() -> Dictionary:
	var m: Array = []
	var save: Dictionary = SaveService.make_new_save(1)
	var sanctum: Dictionary = save["sanctum"]
	sanctum["threads"] = { "thread.0": { "id": "thread.0", "virtue": "courage", "quality_tier": "clean", "realm_id": "r", "run_index": 0, "arrived_seq": 0, "loose_ticks": 2 } }
	sanctum["first_loose_used"] = true
	sanctum["weave_since_tick"] = true
	sanctum["defer_skip_run"] = 1
	sanctum["last_loose_token"] = "tok"
	sanctum["unravel_ledger"] = [{ "thread_id": "thread.9", "forgiven": false }]
	var path: String = TestSaveHarness.fresh_save_path("reserve_loose_roundtrip.json")
	var logger := _logger()
	if not SaveService.save_to_file(path, save, logger, 0):
		return { "ok": false, "error": "save_to_file refused the save" }
	var loaded: Dictionary = SaveService.load_from_file(path, logger, 0)
	TestSaveHarness.remove_save_artifacts(path)
	var after: Dictionary = (loaded["data"] as Dictionary)["sanctum"]
	_eq(m, "loose_ticks", int(after["threads"]["thread.0"]["loose_ticks"]), 2)
	_eq(m, "flags and counters", [after["first_loose_used"], after["weave_since_tick"], int(after["defer_skip_run"]), after["last_loose_token"]], [true, true, 1, "tok"])
	_eq(m, "ledger", (after["unravel_ledger"] as Array).size(), 1)
	return _done(m)


static func _t_arrival_below_cap_is_held() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised"])
	var tcfg: Dictionary = _cfg()["threads"]
	_eq(m, "the only Thread is held", ThreadService.held_ids(_sanctum(save)["threads"], ThreadService.reserve_cap(tcfg, {}, save)), ["thread.0"])
	_adv(save, "a", _cfg())
	_eq(m, "a held arrival does not age", _ticks(save, "thread.0"), 0)
	return _done(m)


## The shipped loss keys exist with the right type and sane ranges (a positive morale delta would raise morale).
static func _t_config_guard_shipped_loss_keys() -> Dictionary:
	var m: Array = []
	var cs := ConfigService.new()
	cs.load_balance()
	var tcfg: Dictionary = ConfigService.get_threads_cfg(cs)
	for key in ["unravel_ticks", "clean_extra_ticks", "unravel_continuity_penalty", "unravel_morale_delta", "unravel_max_per_tick", "defer_pause_max_run"]:
		if typeof(tcfg.get(key)) != TYPE_INT and typeof(tcfg.get(key)) != TYPE_FLOAT:
			m.append("%s is missing or not a number" % key)
	if typeof(tcfg.get("first_loose_forgiven")) != TYPE_BOOL:
		m.append("first_loose_forgiven is missing or not a bool")
	if not m.is_empty():
		return _done(m)
	_eq(m, "unravel_ticks >= 1", int(tcfg["unravel_ticks"]) >= 1, true)
	_eq(m, "clean_extra_ticks >= 0", int(tcfg["clean_extra_ticks"]) >= 0, true)
	_eq(m, "unravel_max_per_tick >= 1", int(tcfg["unravel_max_per_tick"]) >= 1, true)
	_eq(m, "unravel_continuity_penalty >= 0", int(tcfg["unravel_continuity_penalty"]) >= 0, true)
	_eq(m, "unravel_morale_delta <= 0", int(tcfg["unravel_morale_delta"]) <= 0, true)
	_eq(m, "defer_pause_max_run >= 0", int(tcfg["defer_pause_max_run"]) >= 0, true)
	return _done(m)


## A missing or wrong-typed loss key is loud (push_error: ERROR lines are expected in this test's output) and
## nothing is lost: the call is skipped with "config_missing", ages nothing and keeps the weave flag and token.
static func _t_missing_loss_config_is_loud_and_loses_nothing() -> Dictionary:
	var m: Array = []
	for key in ["base_reserve_cap", "unravel_ticks", "clean_extra_ticks", "first_loose_forgiven", "unravel_continuity_penalty", "unravel_morale_delta", "unravel_max_per_tick", "defer_pause_max_run"]:
		for broken in [null, "bad"]:
			var cfg := _cfg()
			if broken == null:
				(cfg["threads"] as Dictionary).erase(key)
			else:
				(cfg["threads"] as Dictionary)[key] = broken
			var save := _save(["compromised", "compromised", "compromised"])
			(_sanctum(save)["threads"] as Dictionary)["thread.2"]["loose_ticks"] = 2
			_sanctum(save)["weave_since_tick"] = true
			var r := _adv(save, "tok", cfg)
			var label := "%s %s" % [key, "missing" if broken == null else "wrong type"]
			_eq(m, label + ": skipped config_missing", [r["skipped"], r["skip_reason"]], [true, "config_missing"])
			_eq(m, label + ": Thread kept, ticks unchanged", [(_sanctum(save)["threads"] as Dictionary).has("thread.2"), _ticks(save, "thread.2")], [true, 2])
			_eq(m, label + ": Continuity unchanged, ledger empty", [int(_sanctum(save)["continuity"]), (_sanctum(save).get("unravel_ledger", []) as Array).size()], [10, 0])
			_eq(m, label + ": flag and token untouched", [bool(_sanctum(save)["weave_since_tick"]), str(_sanctum(save).get("last_loose_token", ""))], [true, ""])
	return _done(m)


static func _t_missing_defer_max_gives_no_defer_skip() -> Dictionary:
	var m: Array = []
	var tcfg: Dictionary = _cfg()["threads"]
	tcfg.erase("defer_pause_max_run")
	var save := _save(["compromised"])
	ThreadService.note_weave_outcome(save, "defer", tcfg)
	_eq(m, "Defer sets no skip", [bool(_sanctum(save).get("weave_since_tick", false)), int(_sanctum(save).get("defer_skip_run", 0))], [false, 0])
	ThreadService.note_weave_outcome(save, "accept", tcfg)
	_eq(m, "Accept still sets the flag", bool(_sanctum(save)["weave_since_tick"]), true)
	return _done(m)


## Costs still apply when nobody is drawn: Continuity is cut, the ledger entry has echo_ids [], the result lists it.
static func _t_unravel_with_no_fit_echo_and_empty_roster() -> Dictionary:
	var m: Array = []
	for roster_case in ["no_fit", "empty"]:
		var save := _save(["compromised", "compromised", "compromised"], 10, "acceptance")
		if roster_case == "empty":
			_sanctum(save)["roster"] = []
		else:
			_sanctum(save)["roster"] = [_echo("echo.1", "vanguard"), _echo("echo.2", "protector")]
		var drawn := WeavingRiteService.drawn_echoes(_sanctum(save)["threads"]["thread.2"], _sanctum(save)["roster"], save, _cfg()["weaving_rite"])
		_eq(m, roster_case + ": nobody is drawn", drawn, [])
		var logger := StructuredLogger.new()
		var res: Dictionary
		for i in range(3):
			res = ThreadService.advance_reserve_loose(save, "n%d" % i, _cfg(), 1, logger)
		_eq(m, roster_case + ": unravelled once", (res["unravelled"] as Array).size(), 1)
		_eq(m, roster_case + ": Continuity cut", int(_sanctum(save)["continuity"]), 7)
		_eq(m, roster_case + ": ledger echo_ids empty", (_sanctum(save)["unravel_ledger"] as Array)[0]["echo_ids"], [])
		var logged := false
		for entry in logger.get_logs():
			if str(entry.get("type", "")) == "thread.unravel":
				logged = true
		_eq(m, roster_case + ": logged", logged, true)
	return _done(m)


## Fit exactly at fit_threshold_accept is drawn; a hair above the fit is not.
static func _t_drawn_threshold_boundary() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised"])
	var thread: Dictionary = _sanctum(save)["threads"]["thread.0"]
	var roster: Array = _sanctum(save)["roster"]
	var cfg: Dictionary = _cfg()["weaving_rite"]
	var fit: float = WeavingRiteService._compute_fit(roster[0], thread, save, cfg)
	cfg["fit_threshold_accept"] = fit
	_eq(m, "fit == threshold: drawn", WeavingRiteService.drawn_echoes(thread, [roster[0]], save, cfg), ["echo.1"])
	cfg["fit_threshold_accept"] = fit + 0.001
	_eq(m, "threshold just above the fit: not drawn", WeavingRiteService.drawn_echoes(thread, [roster[0]], save, cfg), [])
	return _done(m)


static func _t_max_per_tick_two_and_three() -> Dictionary:
	var m: Array = []
	for limit in [2, 3]:
		var cfg := _cfg()
		(cfg["threads"] as Dictionary)["unravel_max_per_tick"] = limit
		var save := _save(["compromised", "compromised", "compromised", "compromised", "compromised"])
		_adv(save, "a", cfg)
		_adv(save, "b", cfg)
		var r := _adv(save, "c", cfg)
		var ids: Array = (r["unravelled"] as Array).map(func(e): return e["thread_id"])
		_eq(m, "limit %d: oldest first" % limit, ids, ["thread.2", "thread.3", "thread.4"].slice(0, limit))
		_eq(m, "limit %d: Continuity cut once per Thread" % limit, int(_sanctum(save)["continuity"]), 10 - 3 * limit)
	return _done(m)


## A Thread from an older save has no loose_ticks key: it counts from 0.
static func _t_thread_without_loose_ticks_ages_from_zero() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	(_sanctum(save)["threads"] as Dictionary)["thread.2"].erase("loose_ticks")
	_adv(save, "a", _cfg())
	_eq(m, "first call: 1 tick", _ticks(save, "thread.2"), 1)
	return _done(m)



## Each block the loss path reads is checked: gone or wrong type gives config_missing and nothing is lost.
static func _t_missing_rite_and_block_config_is_loud() -> Dictionary:
	var m: Array = []
	var cases := [["threads", "cap_by_band"], ["continuity"], ["weaving_rite"], ["weaving_rite", "fit_threshold_accept"], ["weaving_rite", "max_candidates"]]
	for path in cases:
		for broken in [null, "bad"]:
			var cfg := _cfg()
			var holder: Dictionary = cfg if path.size() == 1 else cfg[path[0]]
			if broken == null:
				holder.erase(path[path.size() - 1])
			else:
				holder[path[path.size() - 1]] = broken
			var save := _save(["compromised", "compromised", "compromised"])
			(_sanctum(save)["threads"] as Dictionary)["thread.2"]["loose_ticks"] = 2
			var r := _adv(save, "tok", cfg)
			var label := "%s %s" % [".".join(path), "missing" if broken == null else "wrong type"]
			_eq(m, label + ": config_missing", [r["skipped"], r["skip_reason"]], [true, "config_missing"])
			_eq(m, label + ": Thread kept", [(_sanctum(save)["threads"] as Dictionary).has("thread.2"), _ticks(save, "thread.2")], [true, 2])
			_eq(m, label + ": no ledger, token untouched", [(_sanctum(save).get("unravel_ledger", []) as Array).size(), str(_sanctum(save).get("last_loose_token", ""))], [0, ""])
	return _done(m)


## The Thread is stored under key thread.2 but its id field differs or is gone: it is removed once.
static func _t_unravel_erases_by_dict_key() -> Dictionary:
	var m: Array = []
	for variant in ["id_differs", "id_missing"]:
		var save := _save(["compromised", "compromised", "compromised"])
		var threads: Dictionary = _sanctum(save)["threads"]
		if variant == "id_differs":
			threads["thread.2"]["id"] = "thread.other"
		else:
			(threads["thread.2"] as Dictionary).erase("id")
		threads["thread.2"]["loose_ticks"] = 2
		var r := _adv(save, "k1", _cfg())
		_eq(m, variant + ": one unravelled", (r["unravelled"] as Array).size(), 1)
		_eq(m, variant + ": removed by key", threads.has("thread.2"), false)
		var r2 := _adv(save, "k2", _cfg())
		_eq(m, variant + ": not unravelled again", (r2["unravelled"] as Array).size(), 0)
		_eq(m, variant + ": ledger has one entry", (_sanctum(save)["unravel_ledger"] as Array).size(), 1)
	return _done(m)


## D-35: the first unravel event is forgiven. The result lists the Thread id; the ledger entry has forgiven true.
static func _t_forgiven_fact_in_result_and_ledger() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	(_sanctum(save)["threads"] as Dictionary)["thread.2"]["loose_ticks"] = 2
	var r := _adv(save, "g1", _cfg(true))
	_eq(m, "result.forgiven holds the Thread id", r["forgiven"], ["thread.2"])
	var entry: Dictionary = (_sanctum(save)["unravel_ledger"] as Array)[0]
	_eq(m, "ledger entry forgiven + thread_id", [entry["forgiven"], entry["thread_id"]], [true, "thread.2"])
	(_sanctum(save)["threads"] as Dictionary)["thread.2"]["loose_ticks"] = 2
	var r2 := _adv(save, "g2", _cfg(true))
	_eq(m, "second event is a real loss, not forgiven", [(r2["forgiven"] as Array).size(), (r2["unravelled"] as Array)[0]["forgiven"]], [0, false])
	return _done(m)


## A threads block that is not a Dictionary must not raise a script error.
static func _t_non_dictionary_threads_block_is_loud() -> Dictionary:
	var m: Array = []
	for bad in ["bad", 5, [], null]:
		var cfg := _cfg()
		cfg["threads"] = bad
		var save := _save(["compromised", "compromised", "compromised"])
		var r := _adv(save, "tok", cfg)
		_eq(m, "threads=%s: config_missing" % str(bad), [r["skipped"], r["skip_reason"]], [true, "config_missing"])
	return _done(m)


## An empty trigger_id would disable the repeat guard: refused, nothing ages, no token recorded.
static func _t_empty_trigger_is_refused() -> Dictionary:
	var m: Array = []
	var save := _save(["compromised", "compromised", "compromised"])
	var r := _adv(save, "", _cfg())
	_eq(m, "skipped no_trigger", [r["skipped"], r["skip_reason"]], [true, "no_trigger"])
	_eq(m, "nothing aged", _ticks(save, "thread.2"), 0)
	_eq(m, "no token recorded", str(_sanctum(save).get("last_loose_token", "")), "")
	return _done(m)
