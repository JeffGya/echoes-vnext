# res://tests/PickupDebugTests.gd
# The release gate of the pickup debug console, and helpers that other files use:
# _IDS4 (StageBondInterruptTests) and _live (scripts/screenshot.gd).

class_name PickupDebugTests
extends RefCounted


const _IDS4: Array = ["ph_weapon_a", "ph_charm_a", "ph_relic_a", "ph_consumable_a"]


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("pickup_debug/console_is_gated_to_debug_builds_and_parses_the_keys", Callable(PickupDebugTests, "_t_console"))


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

static func _result(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


# ---------------------------------------------------------------------------
# Through the real dispatch
# ---------------------------------------------------------------------------

## The two-situation runtime of the C9 tests, moved to the path view, with the fixture config.
static func _prepare_live(env: Dictionary, cfg: ConfigService) -> void:
	PickupFlowTests._prepare(env, cfg, [], false, -1)
	(env["runtime"] as FlowRuntime).dispatch({ "type": "flow.go_state", "to": FlowStateIds.STAGE_EXPLORE })


static func _live(tag: String, pack: int, cap: int, chance: int = 100) -> Dictionary:
	var env := CombatRoundtripIntegrationTests._setup_two_combat_situations("pickup_debug_" + tag)
	if env.is_empty():
		return { "ok": false, "error": "setup failed" }
	_prepare_live(env, PickupFlowTests._cfg(pack, cap, chance))
	env["rt"] = env["runtime"]
	env["fc"] = env["flow_ctx"]
	env["ok"] = true
	return env


# ---------------------------------------------------------------------------
# Console
# ---------------------------------------------------------------------------

static func _t_console() -> Dictionary:
	var m: Array = []
	var src := FileAccess.get_file_as_string("res://ui/AppRoot.gd")
	# `_run_pickup_command` sends through `_dispatch_pickup_scene`, which holds the gate and the dispatch (and the F1 menu uses it too).
	for fn in ["func _run_inventory_command(", "func _dispatch_pickup_scene(", "func _run_pickup_command("]:
		var start := src.find(fn)
		if start < 0:
			m.append("%s not found" % fn)
			continue
		var end := src.find("\nfunc ", start + 10)
		var body := src.substr(start, end - start if end > 0 else src.length() - start)
		var gate := body.find("OS.is_debug_build()")
		var dispatch := body.find("runtime.dispatch")
		if fn == "func _run_pickup_command(":
			if gate < 0 or body.contains("runtime.dispatch") or not body.contains("_dispatch_pickup_scene("):
				m.append("%s: needs the debug-build check and must send only through _dispatch_pickup_scene" % fn)
		elif gate < 0 or dispatch < 0 or gate > dispatch:
			m.append("%s: the debug-build check must come before runtime.dispatch (gate %d, dispatch %d)" % [fn, gate, dispatch])
	for path in ["res://core/runtime/controllers/DebugController.gd", "res://core/inventory/PickupDebug.gd"]:
		if FileAccess.get_file_as_string(path).contains("is_debug_build"):
			m.append("%s must not hold a build gate (the console owns it)" % path)
	var app: GDScript = load("res://ui/AppRoot.gd")
	var r: Dictionary = app.parse_pickup_options(PackedStringArray(["inventory", "produce", "event", "ids=a,b", "grades=g1,g2", "count=3", "RANK=c",
		"standing=6", "chooser=e1", "fallen=e2", "cap=5", "held=x,y", "swapused", "frozen", "fullpack"]), 3)
	var want := { "ids": ["a", "b"], "grades": ["g1", "g2"], "count": 3, "rank": "C", "chooser_standing": 6, "chooser_id": "e1", "fallen": "e2",
		"cap": 5, "held": ["x", "y"], "swap_used": true, "frozen": true, "full_pack": true }
	if not bool(r["ok"]) or JSON.stringify(r["payload"], "", true) != JSON.stringify(want, "", true):
		m.append("parse gave %s" % JSON.stringify(r))
	for words in [["x", "x", "x", "count=abc"], ["x", "x", "x", "bogus=1"], ["x", "x", "x", "count="], ["x", "x", "x", "nope"]]:
		var bad: Dictionary = app.parse_pickup_options(PackedStringArray(words), 3)
		if bool(bad["ok"]) or not str(bad["usage"]).begins_with("Usage:") or not (bad["payload"] as Dictionary).is_empty():
			m.append("%s should give the usage line" % str(words))
	var no_scene_flags: Dictionary = app.parse_pickup_options(PackedStringArray(["x", "x", "x", "frozen"]), 3, false)
	var no_full: Dictionary = app.parse_pickup_options(PackedStringArray(["x", "x", "x", "fullpack"]), 3, false)
	var swap_ok: Dictionary = app.parse_pickup_options(PackedStringArray(["x", "x", "x", "swapused"]), 3, false)
	var empty_ids: Dictionary = app.parse_pickup_options(PackedStringArray(["x", "x", "x", "ids="]), 3, false)
	if bool(no_scene_flags["ok"]) or bool(no_full["ok"]) or not bool(swap_ok["ok"]) or bool(empty_ids["ok"]):
		m.append("frozen and fullpack belong to the scene commands; ids= with nothing is an error")
	for label in ["debug.pickup.scene.check", "debug.pickup.scene.apply"]:
		if FileAccess.get_file_as_string("res://core/runtime/FlowRuntime.gd").count("\"%s\":" % label) != 1:
			m.append("%s must be routed exactly once" % label)
	return _result(m)
