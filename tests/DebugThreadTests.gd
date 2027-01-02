# res://tests/DebugThreadTests.gd
# Helpers for ReserveEventsTests: a runtime set up through the TEMPORARY debug.thread.grant and
# debug.thread.age commands. This file registers no tests.

class_name DebugThreadTests
extends RefCounted


const _GRANT := "debug.thread.grant"


const _AGE := "debug.thread.age"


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
