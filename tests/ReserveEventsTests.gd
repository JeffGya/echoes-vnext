# res://tests/ReserveEventsTests.gd
# V2-WEAVE-003 step 7 backend: sanctum.thread_events_seen, sanctum.thread.events_seen,
# snapshot key thread_unseen_events (D-37), and the loose list in the Weaving Rite snapshot (D-38, F-1).
# Contract: docs/stories/v2-weave-003/snapshot-contract.md. Driven through FlowRuntime.dispatch.

class_name ReserveEventsTests
extends RefCounted

const _SEEN := "sanctum.thread.events_seen"
const _ENTRY_KEYS := ["arrived_seq", "forgiven", "quality_tier", "t", "thread_id", "virtue"]


static func register(runner: CoreTestRunner) -> void:
	var names := ["events_after_forgiveness", "events_after_unravel", "entry_shape", "seen_clears_events", "seen_idempotent",
		"seen_on_empty_ledger_no_save", "only_new_events_after_seen", "seen_action_runs_no_loss_logic", "repair_bad_types_and_clamp",
		"old_save_without_field", "round_trip", "snapshot_pure_no_aliasing", "rite_snapshot_loose_and_cap",
		"rite_select_loose_refused", "rite_select_unknown_refused"]
	for n in names:
		runner.register_test("reserve_events/" + n, Callable(ReserveEventsTests, "_t_" + n))


static func _eq(m: Array, label: String, got: Variant, want: Variant) -> void:
	if got != want:
		m.append("%s: got %s, want %s" % [label, str(got), str(want)])


static func _done(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _env(tag: String) -> Dictionary:
	return DebugThreadTests._env("events_" + tag)


static func _rt(env: Dictionary) -> FlowRuntime:
	return env["rt"]


static func _sanctum(env: Dictionary) -> Dictionary:
	return _rt(env).flow_ctx.save_data["sanctum"]


static func _unseen(env: Dictionary) -> Array:
	return _rt(env).flow_ctx.last_snapshot["data"]["thread_unseen_events"]


static func _need(env: Dictionary) -> int:
	return int(ConfigService.get_threads_cfg(_rt(env).config_service)["unravel_ticks"])


## One Thread over the cap, then ticks until it is forgiven (ledger size 1).
static func _forgive(env: Dictionary) -> void:
	var cap := DebugThreadTests._cap(env)
	DebugThreadTests._grant(env, cap + 1, "courage", "compromised")
	DebugThreadTests._age(env, _need(env))


## Continues from _forgive: ticks until the same Thread unravels (ledger size 2).
static func _lose(env: Dictionary) -> void:
	DebugThreadTests._age(env, _need(env))


static func _guard(env: Dictionary) -> String:
	var tc := ConfigService.get_threads_cfg(_rt(env).config_service)
	if _need(env) < 1 or _need(env) > 12 or not bool(tc["first_loose_forgiven"]):
		return "test needs 1 <= unravel_ticks <= 12 and first_loose_forgiven true (config changed?)"
	return ""


static func _t_events_after_forgiveness() -> Dictionary:
	var m: Array = []
	var env := _env("forgive")
	_eq(m, "no events at start", _unseen(env), [])
	_forgive(env)
	_eq(m, "ledger has the forgiven entry", (_sanctum(env)["unravel_ledger"] as Array).size(), 1)
	var ev := _unseen(env)
	_eq(m, "one unseen event", ev.size(), 1)
	if ev.size() == 1:
		_eq(m, "it is forgiven", ev[0]["forgiven"], true)
		_eq(m, "names the Thread", ev[0]["thread_id"], (_sanctum(env)["unravel_ledger"] as Array)[0]["thread_id"])
	return _done(m)


static func _t_events_after_unravel() -> Dictionary:
	var m: Array = []
	var env := _env("unravel")
	_forgive(env)
	_lose(env)
	var ev := _unseen(env)
	_eq(m, "two unseen events, oldest first", ev.map(func(e): return e["forgiven"]), [true, false])
	_eq(m, "loss entry keeps the virtue", ev.back()["virtue"], "courage")
	_eq(m, "loss entry keeps the tier", ev.back()["quality_tier"], "compromised")
	return _done(m)


static func _t_entry_shape() -> Dictionary:
	var m: Array = []
	var env := _env("shape")
	_forgive(env)
	var e: Dictionary = _unseen(env)[0]
	var keys: Array = e.keys()
	keys.sort()
	_eq(m, "exact keys", keys, _ENTRY_KEYS)
	var ledger_entry: Dictionary = (_sanctum(env)["unravel_ledger"] as Array)[0]
	_eq(m, "arrived_seq is the ledger value", e["arrived_seq"], int(ledger_entry["arrived_seq"]))
	_eq(m, "t is the ledger value", e["t"], int(ledger_entry["t"]))
	_eq(m, "arrived_seq is an int", typeof(e["arrived_seq"]), TYPE_INT)
	return _done(m)


static func _t_seen_clears_events() -> Dictionary:
	var m: Array = []
	var env := _env("clear")
	_forgive(env)
	_lose(env)
	_eq(m, "setup: two unseen", _unseen(env).size(), 2)
	_eq(m, "one flush", DebugThreadTests._send(env, { "type": _SEEN }), 1)
	_eq(m, "snapshot list empty", _unseen(env), [])
	_eq(m, "save field equals ledger length", _sanctum(env)["thread_events_seen"], 2)
	_eq(m, "ledger untouched", (_sanctum(env)["unravel_ledger"] as Array).size(), 2)
	_eq(m, "still on the Sanctum", str(_rt(env).flow_ctx.last_snapshot["type"]), FlowStateIds.SANCTUM)
	return _done(m)


static func _t_seen_idempotent() -> Dictionary:
	var m: Array = []
	var env := _env("idem")
	_forgive(env)
	DebugThreadTests._send(env, { "type": _SEEN })
	var before := JSON.stringify([_sanctum(env), _rt(env).flow_ctx.last_snapshot], "", true)
	_eq(m, "second dispatch: no flush", DebugThreadTests._send(env, { "type": _SEEN }), 0)
	_eq(m, "state and snapshot unchanged", JSON.stringify([_sanctum(env), _rt(env).flow_ctx.last_snapshot], "", true), before)
	return _done(m)


static func _t_seen_on_empty_ledger_no_save() -> Dictionary:
	var m: Array = []
	var env := _env("empty")
	_eq(m, "no flush with nothing to see", DebugThreadTests._send(env, { "type": _SEEN }), 0)
	_eq(m, "count stays 0", int(_sanctum(env).get("thread_events_seen", 0)), 0)
	return _done(m)


static func _t_only_new_events_after_seen() -> Dictionary:
	var m: Array = []
	var env := _env("new")
	var bad := _guard(env)
	if bad != "":
		return { "ok": false, "error": bad }
	_forgive(env)
	DebugThreadTests._send(env, { "type": _SEEN })
	_lose(env)
	var ev := _unseen(env)
	_eq(m, "only the loss is unseen", ev.map(func(e): return e["forgiven"]), [false])
	return _done(m)


static func _t_seen_action_runs_no_loss_logic() -> Dictionary:
	var m: Array = []
	var env := _env("noloss")
	var cap := DebugThreadTests._cap(env)
	DebugThreadTests._grant(env, cap + 2, "truth", "compromised")
	DebugThreadTests._age(env, 1)
	var s := _sanctum(env)
	# The action may change only thread_events_seen; compare everything else.
	var before := s.duplicate(true)
	before.erase("thread_events_seen")
	var logger: StructuredLogger = env["logger"]
	logger.clear()
	_rt(env).dispatch({ "type": _SEEN })
	var after := _sanctum(env).duplicate(true)
	after.erase("thread_events_seen")
	_eq(m, "sanctum (threads, ticks, counters, ledger, continuity) unchanged", JSON.stringify(after, "", true), JSON.stringify(before, "", true))
	for t in ["thread.unravel", "thread.unravel.forgiven"]:
		_eq(m, "no %s log" % t, DebugThreadTests._logs(env, t).size(), 0)
	return _done(m)


static func _repaired(env: Dictionary, value: Variant, ledger_len: int) -> Dictionary:
	var save: Dictionary = _rt(env).flow_ctx.save_data.duplicate(true)
	var ledger: Array = []
	for i in range(ledger_len):
		ledger.append({ "thread_id": "x%d" % i })
	(save["sanctum"] as Dictionary)["unravel_ledger"] = ledger
	(save["sanctum"] as Dictionary)["thread_events_seen"] = value
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var flagged: bool = SaveService._apply_additive_defaults_and_repairs(save, logger, 0)
	return { "seen": (save["sanctum"] as Dictionary)["thread_events_seen"], "flagged": flagged }


static func _t_repair_bad_types_and_clamp() -> Dictionary:
	var m: Array = []
	var env := _env("repair")
	var r: Dictionary = _repaired(env, "two", 3)
	_eq(m, "string becomes 0", r["seen"], 0)
	_eq(m, "string is flagged as a repair", r["flagged"], true)
	r = _repaired(env, [1], 3)
	_eq(m, "array becomes 0", r["seen"], 0)
	r = _repaired(env, 9, 2)
	_eq(m, "too large clamps to ledger length", r["seen"], 2)
	_eq(m, "clamp is flagged", r["flagged"], true)
	r = _repaired(env, -4, 2)
	_eq(m, "negative becomes 0", r["seen"], 0)
	r = _repaired(env, 2.0, 3)
	_eq(m, "float becomes int", [r["seen"], typeof(r["seen"])], [2, TYPE_INT])
	r = _repaired(env, 2, 3)
	_eq(m, "valid value is kept", r["seen"], 2)
	return _done(m)


static func _t_old_save_without_field() -> Dictionary:
	var m: Array = []
	var env := _env("old")
	_forgive(env)
	var rt := _rt(env)
	var save: Dictionary = rt.flow_ctx.save_data.duplicate(true)
	(save["sanctum"] as Dictionary).erase("thread_events_seen")
	var path := TestSaveHarness.fresh_save_path("events_old_save.json", "debug_thread")
	if not SaveService.save_to_file(path, save, rt.logger, 0):
		return { "ok": false, "error": "save_to_file refused the old-shape save" }
	var loaded: Dictionary = SaveService.load_from_file(path, rt.logger, 0, ConfigService.get_directives_cfg(rt.config_service))
	TestSaveHarness.remove_save_artifacts(path)
	save = loaded["data"]
	_eq(m, "the old save loads with its ledger", (save["sanctum"] as Dictionary)["unravel_ledger"].size(), 1)
	_eq(m, "a missing field reads as 0", int((save["sanctum"] as Dictionary).get("thread_events_seen", 0)), 0)
	_eq(m, "unseen reads the whole ledger (ASSUMED: old entries replay once)", ThreadService.unseen_events(save["sanctum"]).size(), 1)
	_eq(m, "schema default is 0", int(SaveSchema.make_new_save(1)["sanctum"].get("thread_events_seen", -1)), 0)
	(_sanctum(env)).erase("thread_events_seen")
	_eq(m, "the action works on a save without the field: one flush", DebugThreadTests._send(env, { "type": _SEEN }), 1)
	_eq(m, "the action writes the field", _sanctum(env).get("thread_events_seen"), 1)
	return _done(m)


static func _t_round_trip() -> Dictionary:
	var m: Array = []
	var env := _env("trip")
	_forgive(env)
	var path := str(env["path"])
	var rt2 := FlowRuntime.new(env["logger"], ConfigService.new(), path)
	rt2.boot()
	_eq(m, "unseen event survives a restart", ThreadService.unseen_events(rt2.flow_ctx.save_data["sanctum"]).size(), 1)
	DebugThreadTests._send(env, { "type": _SEEN })
	var rt3 := FlowRuntime.new(env["logger"], ConfigService.new(), path)
	rt3.boot()
	_eq(m, "seen count survives a restart", int(rt3.flow_ctx.save_data["sanctum"]["thread_events_seen"]), 1)
	_eq(m, "nothing unseen after the restart", ThreadService.unseen_events(rt3.flow_ctx.save_data["sanctum"]), [])
	TestSaveHarness.remove_save_artifacts(path)
	return _done(m)


static func _t_snapshot_pure_no_aliasing() -> Dictionary:
	var m: Array = []
	var env := _env("pure")
	_forgive(env)
	var rt := _rt(env)
	var a := JSON.stringify(SanctumSnapshotBuilder.build(rt.flow_ctx, 5), "", true)
	var b := JSON.stringify(SanctumSnapshotBuilder.build(rt.flow_ctx, 5), "", true)
	_eq(m, "two builds are equal", a, b)
	var ledger_before := JSON.stringify(_sanctum(env)["unravel_ledger"], "", true)
	var seen_before = _sanctum(env).get("thread_events_seen")
	var built: Dictionary = SanctumSnapshotBuilder.build(rt.flow_ctx, 5)
	var list: Array = built["data"]["thread_unseen_events"]
	(list[0] as Dictionary)["virtue"] = "MUTATED"
	list.append({ "junk": true })
	_eq(m, "ledger unchanged after the list is mutated", JSON.stringify(_sanctum(env)["unravel_ledger"], "", true), ledger_before)
	_eq(m, "seen count unchanged", _sanctum(env).get("thread_events_seen"), seen_before)
	_eq(m, "next build is clean", JSON.stringify(SanctumSnapshotBuilder.build(rt.flow_ctx, 5), "", true), a)
	return _done(m)


## Rite env: one echo in the roster, cap + 2 Threads (two loose), on the Weaving Rite screen.
static func _rite_env(tag: String) -> Dictionary:
	var env := _env(tag)
	var rt := _rt(env)
	_sanctum(env)["roster"] = [ReserveLooseTests._echo("echo.1", "vanguard")]
	DebugThreadTests._grant(env, DebugThreadTests._cap(env) + 2, "courage", "compromised")
	rt.flow_ctx.selected_weave_echo_id = "echo.1"
	rt.flow_machine.transition(FlowStateIds.WEAVING_RITE, rt.flow_ctx, env["logger"], 9, "test")
	return env


static func _rite_data(env: Dictionary) -> Dictionary:
	return _rt(env).flow_ctx.last_snapshot["data"]


static func _t_rite_snapshot_loose_and_cap() -> Dictionary:
	var m: Array = []
	var env := _rite_env("rite_snap")
	var rt := _rt(env)
	var d := _rite_data(env)
	var cap := DebugThreadTests._cap(env)
	var sanctum_data: Dictionary = SanctumSnapshotBuilder.build(rt.flow_ctx, 9)["data"]
	_eq(m, "cap is the real cap", d["thread_reserve_cap"], cap)
	_eq(m, "loose list equals the Sanctum list", JSON.stringify(d["thread_loose"]), JSON.stringify(sanctum_data["thread_loose"]))
	_eq(m, "two loose", (d["thread_loose"] as Array).size(), 2)
	_eq(m, "loose entry keys", (d["thread_loose"][0] as Dictionary).keys().size(), 5)
	_eq(m, "thread_reserve stays held only", (d["thread_reserve"] as Array).size(), cap)
	_eq(m, "selected_thread_id stays empty", d["selected_thread_id"], "")
	return _done(m)


static func _t_rite_select_loose_refused() -> Dictionary:
	var m: Array = []
	var env := _rite_env("rite_loose")
	var rt := _rt(env)
	var loose_id: String = (_rite_data(env)["thread_loose"][0] as Dictionary)["id"]
	var held_id: String = (_rite_data(env)["thread_reserve"][0] as Dictionary)["id"]
	var before := JSON.stringify(rt.flow_ctx.last_snapshot, "", true)
	_eq(m, "refusal causes no save", DebugThreadTests._send(env, { "type": "weave.select_thread", "thread_id": loose_id }), 0)
	_eq(m, "selection unchanged", rt.flow_ctx.selected_weave_thread_id, "")
	_eq(m, "snapshot unchanged", JSON.stringify(rt.flow_ctx.last_snapshot, "", true), before)
	var logs := DebugThreadTests._logs(env, "weave.select_thread.denied")
	_eq(m, "one denial logged with the reason token", logs.map(func(l): return l.get("reason", "")), ["thread_loose"])
	var controller := WeaveController.new(rt.flow_ctx, rt.config_service, env["logger"])
	var outcome := controller.handle_select_thread({ "thread_id": loose_id }, 9)
	_eq(m, "outcome error_code is the reason token", outcome.error_code, "thread_loose")
	_eq(m, "outcome changes nothing else", [outcome.has_replacement_snapshot, outcome.transition_to, outcome.save_reasons.size()], [false, "", 0])
	# A held selection first, then a loose one: the held selection stays.
	DebugThreadTests._send(env, { "type": "weave.select_thread", "thread_id": held_id })
	_eq(m, "held id selects", rt.flow_ctx.selected_weave_thread_id, held_id)
	DebugThreadTests._send(env, { "type": "weave.select_thread", "thread_id": loose_id })
	_eq(m, "loose id leaves the held selection", rt.flow_ctx.selected_weave_thread_id, held_id)
	_eq(m, "snapshot still shows the held selection", _rite_data(env)["selected_thread_id"], held_id)
	return _done(m)


static func _t_rite_select_unknown_refused() -> Dictionary:
	var m: Array = []
	var env := _rite_env("rite_unknown")
	var rt := _rt(env)
	var outcome := WeaveController.new(rt.flow_ctx, rt.config_service, env["logger"]).handle_select_thread({ "thread_id": "no.such" }, 9)
	_eq(m, "unknown id has its own token", outcome.error_code, "thread_not_held")
	_eq(m, "selection unchanged", rt.flow_ctx.selected_weave_thread_id, "")
	return _done(m)
