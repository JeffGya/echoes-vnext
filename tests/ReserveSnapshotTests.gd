# res://tests/ReserveSnapshotTests.gd
# V2-WEAVE-003 step 5: held / loose Thread projection in the Sanctum and Realm Select snapshots.
# Contract: docs/stories/v2-weave-003/snapshot-contract.md

class_name ReserveSnapshotTests
extends RefCounted


static func register(runner: CoreTestRunner) -> void:
	var names := ["cap_minus_one", "exact_cap", "cap_plus_one", "multi_overflow", "loose_list_oldest_first",
		"a_thread_is_loose_flag", "realm_select_counts", "realm_result_entries", "realm_result_no_decision_when_not_full",
		"last_step_flag", "last_step_matches_advance", "nav_follows_held", "old_keys_unchanged",
		"deterministic_and_pure", "forgiven_fact", "nav_follows_held_at_zero_cap", "held_entry_key_shape",
		"no_aliasing_of_save", "cap_matches_balance_bands", "promoted_after_payout", "stale_earned_id", "decision_needs_payout", "new_game_clears_payout"]
	for n in names:
		runner.register_test("reserve_snapshot/" + n, Callable(ReserveSnapshotTests, "_t_" + n))


static func _eq(m: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		m.append("%s: got %s, want %s" % [label, str(got), str(want)])


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


## Env with an empty reserve and `n` Threads added through the one intake (ids thread.r1.<i>), oldest first.
static func _env(tag: String, n: int) -> Dictionary:
	var env: Dictionary = FlowSnapshotFingerprintTests._setup_sanctum_env("reserve_snapshot_" + tag)
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["threads"] = {}
	for i in range(n):
		ThreadService.add_thread(rt.flow_ctx.save_data, "r1", i, 0, "courage", "compromised")
	return env


static func _cap(rt: FlowRuntime) -> int:
	return ThreadService.cap_for(rt.flow_ctx.save_data, rt.config_service)


static func _sanctum(rt: FlowRuntime, t: int = 0) -> Dictionary:
	return SanctumSnapshotBuilder.build(rt.flow_ctx, t)


static func _realm(rt: FlowRuntime) -> Dictionary:
	FlowRealmSelectState.new().enter(rt.flow_ctx, 0)
	return rt.flow_ctx.last_snapshot["data"]


static func _ids(entries: Array) -> Array:
	return entries.map(func(e): return e["id"])


static func _tid(i: int) -> String:
	return "thread.r1.%d" % i


static func _sizes(m: Array, label: String, rt: FlowRuntime, n: int) -> void:
	var cap := _cap(rt)
	var data: Dictionary = _sanctum(rt)["data"]
	_eq(m, label + " held", (data["thread_held"] as Array).size(), mini(n, cap))
	_eq(m, label + " loose", (data["thread_loose"] as Array).size(), maxi(0, n - cap))
	_eq(m, label + " cap", data["thread_reserve_cap"], cap)
	_eq(m, label + " old list still all", (data["thread_reserve"] as Array).size(), n)


static func _t_cap_minus_one() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("cm1_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("cm1", cap - 1)
	_sizes(m, "cap-1", env["runtime"], cap - 1)
	return _done(m)


static func _t_exact_cap() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("ec_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("ec", cap)
	_sizes(m, "exact", env["runtime"], cap)
	_eq(m, "no loose at exact cap", (_sanctum(env["runtime"])["data"] as Dictionary)["a_thread_is_loose"], false)
	return _done(m)


static func _t_cap_plus_one() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("cp1_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("cp1", cap + 1)
	_sizes(m, "cap+1", env["runtime"], cap + 1)
	_eq(m, "the newest is the loose one", _ids((_sanctum(env["runtime"])["data"] as Dictionary)["thread_loose"]), [_tid(cap)])
	return _done(m)


static func _t_multi_overflow() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("mo_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("mo", cap + 5)
	_sizes(m, "cap+5", env["runtime"], cap + 5)
	return _done(m)


static func _t_loose_list_oldest_first() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("ord_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("ord", cap + 3)
	var rt: FlowRuntime = env["runtime"]
	# Rebuild the store with reversed key order: the list must follow arrived_seq, not Dictionary order.
	var old: Dictionary = (rt.flow_ctx.save_data["sanctum"] as Dictionary)["threads"]
	var reversed: Dictionary = {}
	var keys: Array = old.keys()
	keys.reverse()
	for k in keys:
		reversed[k] = old[k]
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["threads"] = reversed
	var data: Dictionary = _sanctum(rt)["data"]
	_eq(m, "loose oldest first", _ids(data["thread_loose"]), [_tid(cap), _tid(cap + 1), _tid(cap + 2)])
	_eq(m, "held oldest first", _ids(data["thread_held"]).slice(0, 2), [_tid(0), _tid(1)])
	return _done(m)


static func _t_a_thread_is_loose_flag() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("flag_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var none: Dictionary = _env("flag0", 0)
	_eq(m, "empty reserve: false", (_sanctum(none["runtime"])["data"] as Dictionary)["a_thread_is_loose"], false)
	var held_only: Dictionary = _env("flagh", cap)
	_eq(m, "full held: false", (_sanctum(held_only["runtime"])["data"] as Dictionary)["a_thread_is_loose"], false)
	var one_loose: Dictionary = _env("flagl", cap + 1)
	_eq(m, "one loose: true", (_sanctum(one_loose["runtime"])["data"] as Dictionary)["a_thread_is_loose"], true)
	return _done(m)


static func _t_realm_select_counts() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("rs_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	for n in [0, cap - 1, cap, cap + 2]:
		var env: Dictionary = _env("rs%d" % n, n)
		var d: Dictionary = _realm(env["runtime"])
		_eq(m, "n=%d all" % n, d["thread_count"], n)
		_eq(m, "n=%d held" % n, d["thread_held_count"], mini(n, cap))
		_eq(m, "n=%d loose" % n, d["thread_loose_count"], maxi(0, n - cap))
		_eq(m, "n=%d cap" % n, d["thread_cap"], cap)
		_eq(m, "n=%d flag" % n, d["a_thread_is_loose"], n > cap)
	return _done(m)


static func _earn(rt: FlowRuntime, ids: Array) -> void:
	var threads: Dictionary = (rt.flow_ctx.save_data["sanctum"] as Dictionary)["threads"]
	var earned: Array = []
	for id in ids:
		earned.append(threads[id])
	rt.flow_ctx.last_realm_threads_earned = earned


static func _t_realm_result_entries() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("rr_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("rr", cap + 2)
	var rt: FlowRuntime = env["runtime"]
	_earn(rt, [_tid(cap - 1), _tid(cap), _tid(cap + 1)])
	var d: Dictionary = _realm(rt)
	var res: Dictionary = d["last_threads_result"]
	_eq(m, "earned count", res["earned_count"], 3)
	_eq(m, "entered held", _ids(res["entered_held"]), [_tid(cap - 1)])
	_eq(m, "entered loose", _ids(res["entered_loose"]), [_tid(cap), _tid(cap + 1)])
	_eq(m, "reserve full", res["reserve_full"], true)
	_eq(m, "decision", res["decision"], "weave_one")
	_eq(m, "entry keys", (res["entered_loose"][0] as Dictionary).keys(), ["id", "virtue", "quality_tier", "arrived_seq", "step"])
	_eq(m, "old last_threads_earned kept", (d["last_threads_earned"] as Array).size(), 3)
	return _done(m)


static func _t_realm_result_no_decision_when_not_full() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("rn_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("rn", cap - 1)
	var rt: FlowRuntime = env["runtime"]
	_earn(rt, [_tid(cap - 2)])
	var res: Dictionary = (_realm(rt))["last_threads_result"]
	_eq(m, "not full", res["reserve_full"], false)
	_eq(m, "no decision", res["decision"], "none")
	_eq(m, "held entry", _ids(res["entered_held"]), [_tid(cap - 2)])
	_eq(m, "nothing loose", res["entered_loose"], [])
	var env2: Dictionary = _env("rn2", cap)
	var res2: Dictionary = (_realm(env2["runtime"]))["last_threads_result"]
	_eq(m, "full but none loose: no decision", res2["decision"], "none")
	_eq(m, "no earned: empty", res2["earned_count"], 0)
	return _done(m)


static func _t_last_step_flag() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("ls_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var rt0: FlowRuntime = probe["runtime"]
	var cap := _cap(rt0)
	var tcfg: Dictionary = ConfigService.get_thread_cap_cfgs(rt0.config_service)["threads"]
	var need := int(tcfg["unravel_ticks"])
	var env: Dictionary = _env("ls", cap + 3)
	var rt: FlowRuntime = env["runtime"]
	var threads: Dictionary = (rt.flow_ctx.save_data["sanctum"] as Dictionary)["threads"]
	threads[_tid(cap)]["loose_ticks"] = need - 2
	threads[_tid(cap + 1)]["loose_ticks"] = need - 1
	threads[_tid(cap + 2)]["quality_tier"] = "clean"
	threads[_tid(cap + 2)]["loose_ticks"] = need - 1   # clean needs clean_extra_ticks more
	var loose: Array = (_sanctum(rt)["data"] as Dictionary)["thread_loose"]
	_eq(m, "two short of last: loose", loose[0]["step"], "loose")
	_eq(m, "one short: last_step", loose[1]["step"], "last_step")
	_eq(m, "clean at same ticks: loose", loose[2]["step"], "loose" if int(tcfg["clean_extra_ticks"]) > 0 else "last_step")
	return _done(m)


static func _t_last_step_matches_advance() -> Dictionary:
	var m: Array = []
	var cfg: Dictionary = ReserveLooseTests._cfg()
	var save: Dictionary = ReserveLooseTests._save(["compromised", "compromised", "compromised", "clean", "compromised"])
	for token in ["a", "b", "c"]:
		var result: Dictionary = ReserveLooseTests._adv(save, token, cfg)
		var threads: Dictionary = (save["sanctum"] as Dictionary)["threads"]
		var last_steps: Array = []
		for tid in ThreadService.loose_ids(threads, 2):
			if ThreadService.loose_step(threads[tid], cfg["threads"]) == "last_step":
				last_steps.append(tid)
		_eq(m, "step helper equals coming_undone after " + token, last_steps, result["coming_undone"])
	return _done(m)


static func _t_nav_follows_held() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("nav_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	for n in [0, 1, cap, cap + 3]:
		var env: Dictionary = _env("nav%d" % n, n)
		var snap: Dictionary = _sanctum(env["runtime"])
		var held := int((snap["data"] as Dictionary)["thread_held"].size())
		_eq(m, "n=%d nav disabled iff no held" % n, bool(snap["actions"]["nav.weaving_rite"]["disabled"]), held == 0)
	return _done(m)


static func _t_old_keys_unchanged() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("old_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("old", cap + 2)
	var rt: FlowRuntime = env["runtime"]
	var snap: Dictionary = _sanctum(rt)
	var d: Dictionary = snap["data"]
	_eq(m, "actions is a Dictionary", snap["actions"] is Dictionary, true)
	_eq(m, "action slots unchanged", (snap["actions"] as Dictionary).has("nav.weaving_rite"), true)
	_eq(m, "thread_reserve lists every Thread", (d["thread_reserve"] as Array).size(), cap + 2)
	_eq(m, "thread_reserve row keys", (d["thread_reserve"][0] as Dictionary).keys(), ["virtue", "quality_tier"])
	_eq(m, "thread_reserve_cap is the real cap", d["thread_reserve_cap"], cap)
	var rd: Dictionary = _realm(rt)
	for key in ["title", "current_realm_id", "realms", "thread_count", "last_threads_earned"]:
		_eq(m, "realm select keeps " + key, rd.has(key), true)
	_eq(m, "realm select actions", (rt.flow_ctx.last_snapshot["actions"] as Dictionary).keys(), ["nav.back"])
	return _done(m)


static func _t_deterministic_and_pure() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("det_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("det", cap + 2)
	var rt: FlowRuntime = env["runtime"]
	_earn(rt, [_tid(cap), _tid(cap + 1)])
	var before := JSON.stringify(rt.flow_ctx.save_data)
	var a: Dictionary = _sanctum(rt)["data"]
	var b: Dictionary = _sanctum(rt)["data"]
	for key in ["thread_held", "thread_loose", "a_thread_is_loose", "thread_forgiven_used", "thread_last_forgiven", "thread_reserve", "thread_reserve_cap"]:
		_eq(m, "sanctum " + key + " equal", JSON.stringify(a[key]), JSON.stringify(b[key]))
	var ra: Dictionary = _realm(rt).duplicate(true)
	var rb: Dictionary = _realm(rt).duplicate(true)
	_eq(m, "realm select equal", JSON.stringify(ra), JSON.stringify(rb))
	_eq(m, "builders wrote no save data", JSON.stringify(rt.flow_ctx.save_data), before)
	return _done(m)


static func _t_forgiven_fact() -> Dictionary:
	var m: Array = []
	var env: Dictionary = _env("fg", 1)
	var rt: FlowRuntime = env["runtime"]
	var d0: Dictionary = _sanctum(rt)["data"]
	_eq(m, "none yet: unused", d0["thread_forgiven_used"], false)
	_eq(m, "none yet: empty", d0["thread_last_forgiven"], {})
	var sanctum: Dictionary = rt.flow_ctx.save_data["sanctum"]
	sanctum["first_loose_used"] = true
	sanctum["unravel_ledger"] = [
		{ "thread_id": "thread.x", "forgiven": false, "t": 1 },
		{ "thread_id": "thread.r1.0", "virtue": "courage", "quality_tier": "compromised", "forgiven": true, "t": 2, "trigger_id": "k" },
	]
	var d1: Dictionary = _sanctum(rt)["data"]
	_eq(m, "used", d1["thread_forgiven_used"], true)
	_eq(m, "last forgiven entry", (d1["thread_last_forgiven"] as Dictionary).get("thread_id", ""), "thread.r1.0")
	return _done(m)


## Cap 0 through the loaded config (private _balance, test only): held 0 while loose > 0.
static func _t_nav_follows_held_at_zero_cap() -> Dictionary:
	var m: Array = []
	var env: Dictionary = _env("nav0", 3)
	var rt: FlowRuntime = env["runtime"]
	var threads_cfg: Dictionary = rt.config_service._balance["data"]["threads"]
	threads_cfg["base_reserve_cap"] = 0
	threads_cfg.erase("cap_by_band")
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["cap_high_water"] = 0
	var snap: Dictionary = _sanctum(rt)
	var d: Dictionary = snap["data"]
	_eq(m, "held none", (d["thread_held"] as Array).size(), 0)
	_eq(m, "loose all", (d["thread_loose"] as Array).size(), 3)
	_eq(m, "nav disabled follows held, not all", bool(snap["actions"]["nav.weaving_rite"]["disabled"]), true)
	return _done(m)


static func _t_held_entry_key_shape() -> Dictionary:
	var m: Array = []
	var env: Dictionary = _env("keys", 2)
	var rt: FlowRuntime = env["runtime"]
	var d: Dictionary = _sanctum(rt)["data"]
	var held: Array = d["thread_held"]
	_eq(m, "has held", held.size() > 0, true)
	for e in held:
		var keys: Array = (e as Dictionary).keys()
		keys.sort()
		_eq(m, "held entry keys", keys, ["arrived_seq", "id", "quality_tier", "virtue"])
	return _done(m)


static func _t_no_aliasing_of_save() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("alias_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("alias", cap + 2)
	var rt: FlowRuntime = env["runtime"]
	_earn(rt, [_tid(cap - 1), _tid(cap)])
	var before := JSON.stringify(rt.flow_ctx.save_data)
	var d: Dictionary = _sanctum(rt)["data"]
	(d["thread_held"][0] as Dictionary)["virtue"] = "mutated"
	(d["thread_held"] as Array).clear()
	(d["thread_loose"][0] as Dictionary)["step"] = "mutated"
	(d["thread_loose"][0] as Dictionary)["quality_tier"] = "mutated"
	(d["thread_loose"] as Array).clear()
	_eq(m, "save unchanged after Sanctum mutation", JSON.stringify(rt.flow_ctx.save_data), before)
	var rd: Dictionary = _realm(rt)
	var res: Dictionary = rd["last_threads_result"]
	(res["entered_held"][0] as Dictionary)["virtue"] = "mutated"
	(res["entered_loose"][0] as Dictionary)["quality_tier"] = "mutated"
	(res["entered_loose"] as Array).clear()
	res["decision"] = "mutated"
	(rd["last_threads_earned"][0] as Dictionary)["virtue"] = "mutated"
	(rd["last_threads_earned"][0] as Dictionary)["loose_ticks"] = 99
	(rd["last_threads_earned"] as Array).clear()
	_eq(m, "save unchanged after Realm Select mutation", JSON.stringify(rt.flow_ctx.save_data), before)
	return _done(m)


## Expected caps come from data/balance.json (data.threads, data.continuity bands), not from cap_for.
static func _t_cap_matches_balance_bands() -> Dictionary:
	var m: Array = []
	var env: Dictionary = _env("bands", 1)
	var rt: FlowRuntime = env["runtime"]
	var data: Dictionary = rt.config_service.get_balance()["data"]
	var base := int(data["threads"]["base_reserve_cap"])
	var by_band: Dictionary = data["threads"]["cap_by_band"]
	var bands: Array = data["continuity"]["bands"]
	var save_sanctum: Dictionary = rt.flow_ctx.save_data["sanctum"]
	for b in [bands[0], bands[bands.size() - 1]]:
		save_sanctum["continuity"] = int(b["min_points"])
		save_sanctum["cap_high_water"] = 0
		var want := maxi(base, int(by_band.get(str(b["name"]), 0)))
		_eq(m, "Sanctum cap in band " + str(b["name"]), (_sanctum(rt)["data"] as Dictionary)["thread_reserve_cap"], want)
		_eq(m, "Realm Select cap in band " + str(b["name"]), _realm(rt)["thread_cap"], want)
	return _done(m)


static func _t_promoted_after_payout() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("promo_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("promo", cap + 1)
	var rt: FlowRuntime = env["runtime"]
	_earn(rt, [_tid(cap)])
	var before: Dictionary = (_realm(rt))["last_threads_result"]
	_eq(m, "before: loose", _ids(before["entered_loose"]), [_tid(cap)])
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["cap_high_water"] = cap + 1
	var after: Dictionary = (_realm(rt))["last_threads_result"]
	_eq(m, "after: held", _ids(after["entered_held"]), [_tid(cap)])
	_eq(m, "after: not loose", after["entered_loose"], [])
	return _done(m)


static func _t_stale_earned_id() -> Dictionary:
	var m: Array = []
	var env: Dictionary = _env("stale", 2)
	var rt: FlowRuntime = env["runtime"]
	_earn(rt, [_tid(0)])
	((rt.flow_ctx.save_data["sanctum"] as Dictionary)["threads"] as Dictionary).erase(_tid(0))
	var res: Dictionary = (_realm(rt))["last_threads_result"]
	_eq(m, "counted as earned", res["earned_count"], 1)
	_eq(m, "not held", res["entered_held"], [])
	_eq(m, "not loose", res["entered_loose"], [])
	_eq(m, "no decision", res["decision"], "none")
	return _done(m)


static func _t_decision_needs_payout() -> Dictionary:
	var m: Array = []
	var probe: Dictionary = _env("dec_probe", 0)
	if not bool(probe.get("ok", false)):
		return probe
	var cap := _cap(probe["runtime"])
	var env: Dictionary = _env("dec", cap + 2)
	var rt: FlowRuntime = env["runtime"]
	rt.flow_ctx.last_realm_threads_earned = []
	var idle: Dictionary = _realm(rt)
	_eq(m, "loose Threads persist", idle["a_thread_is_loose"], true)
	_eq(m, "no payout: none", (idle["last_threads_result"] as Dictionary)["decision"], "none")
	_earn(rt, [_tid(0)])
	_eq(m, "payout, same reserve: weave_one", ((_realm(rt))["last_threads_result"] as Dictionary)["decision"], "weave_one")
	return _done(m)


static func _t_new_game_clears_payout() -> Dictionary:
	var m: Array = []
	var env: Dictionary = _env("ng", 2)
	if not bool(env.get("ok", false)):
		return env
	var rt: FlowRuntime = env["runtime"]
	_earn(rt, [_tid(0), _tid(1)])
	_eq(m, "payout shown before", ((_realm(rt))["last_threads_result"] as Dictionary)["earned_count"], 2)
	rt.dispatch({ "type": "flow.new_game" })
	_eq(m, "payout cleared by new game", ((_realm(rt))["last_threads_result"] as Dictionary)["earned_count"], 0)
	return _done(m)
