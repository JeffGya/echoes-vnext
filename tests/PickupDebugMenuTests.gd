# res://tests/PickupDebugMenuTests.gd
# V2-ITEM-001b step U11a (S0, S1): the pure parts of the F1 debug scene menu: the console lines of the shared
# helper result (AppRoot.pickup_scene_lines), the block formatter (DebugSceneReport) and the confirm state
# machine (DebugSceneState). No node, no dispatch.

class_name PickupDebugMenuTests
extends RefCounted

const _STATES: Array = ["idle", "failed", "ok", "confirm", "applied", "refused", "denied"]
const _FILES: Array = ["res://ui/components/DebugSceneReport.gd", "res://ui/components/DebugSceneState.gd", "res://ui/components/DebugScenarios.gd"]
const _APP := "res://ui/AppRoot.gd"


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("pickup_ui/debug_menu_formatter_gives_each_state_its_text_and_lines", Callable(PickupDebugMenuTests, "_t_states"))
	runner.register_test("pickup_ui/debug_menu_real_core_report_goes_through_the_formatter", Callable(PickupDebugMenuTests, "_t_real_report"))
	runner.register_test("pickup_ui/debug_menu_commands_are_listed_once_per_command_string", Callable(PickupDebugMenuTests, "_t_dedupe"))
	runner.register_test("pickup_ui/debug_menu_every_core_error_text_passes_through_unchanged", Callable(PickupDebugMenuTests, "_t_error_keys"))
	runner.register_test("pickup_ui/debug_menu_confirm_machine_transitions", Callable(PickupDebugMenuTests, "_t_machine"))
	runner.register_test("pickup_ui/debug_menu_no_path_applies_without_the_confirm_state", Callable(PickupDebugMenuTests, "_t_machine_exhaustive"))
	runner.register_test("pickup_ui/debug_menu_console_lines_stay_the_same", Callable(PickupDebugMenuTests, "_t_console_lines"))
	runner.register_test("pickup_ui/debug_menu_not_opened_log_decides_denied_or_applied_and_the_console_line_follows", Callable(PickupDebugMenuTests, "_t_not_opened"))
	runner.register_test("pickup_ui/debug_menu_event_now_apply_that_leaves_no_pickup_snapshot_is_denied", Callable(PickupDebugMenuTests, "_t_snapshot_check"))
	runner.register_test("pickup_ui/debug_menu_pure_files_hold_no_dispatch_or_node_building", Callable(PickupDebugMenuTests, "_t_source_scan"))
	runner.register_test("pickup_ui/debug_menu_scenarios_for_place_returns_the_records_of_that_place", Callable(PickupDebugMenuTests, "_t_for_place"))
	runner.register_test("pickup_ui/debug_menu_scenarios_every_record_has_the_required_keys", Callable(PickupDebugMenuTests, "_t_record_shape"))
	runner.register_test("pickup_ui/debug_menu_scenarios_every_command_has_a_console_branch", Callable(PickupDebugMenuTests, "_t_command_heads"))
	runner.register_test("pickup_ui/debug_menu_scenarios_place_of_snapshot_type", Callable(PickupDebugMenuTests, "_t_place_of"))
	runner.register_test("pickup_ui/debug_menu_hazard_commands_sit_on_the_stage_place_and_the_console_accepts_them", Callable(PickupDebugMenuTests, "_t_hazard_records"))  # TEMPORARY V2-STAGE-010 (D-94)


static func _result(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _rep(scene: String, ok: bool, errors: Array, setup: Array, extra: Dictionary = {}) -> Dictionary:
	var rep := { "scene": scene, "ok": ok, "errors": errors, "keys": [], "setup": setup }
	rep.merge(extra, true)
	return rep


static func _res(rep: Dictionary, frozen: Dictionary = {}) -> Dictionary:
	return { "kind": "report", "report": rep, "frozen_not_reached": frozen }


static func _row(id: String, text: String, commands: Array) -> Dictionary:
	return { "id": id, "text": text, "commands": commands, "saves": true }


# ---------------------------------------------------------------------------
# S1: formatter
# ---------------------------------------------------------------------------

static func _t_states() -> Dictionary:
	var m: Array = []
	var rows: Array = [_row("finds", "Open the event now.", ["inventory produce event"])]
	var cases := [
		["idle", DebugSceneReport.idle_block(), DebugSceneReport.TEXT_IDLE],
		["failed", DebugSceneReport.block_of("check", _res(_rep("event_now", false, ["Needs the path view."], rows))), DebugSceneReport.TEXT_FAILED],
		["ok", DebugSceneReport.block_of("check", _res(_rep("event_now", true, [], rows))), DebugSceneReport.TEXT_OK],
		["confirm", DebugSceneReport.with_state(DebugSceneReport.block_of("check", _res(_rep("event_now", true, [], rows))), "confirm"), DebugSceneReport.TEXT_CONFIRM],
		["applied", DebugSceneReport.block_of("apply", _res(_rep("event_now", true, [], rows, { "applied": true, "confirmed": true }))), DebugSceneReport.TEXT_APPLIED_EVENT_NOW],
		["refused", DebugSceneReport.block_of("apply", _res(_rep("event_now", false, ["Needs the path view."], rows, { "applied": false, "confirmed": true }))), DebugSceneReport.TEXT_REFUSED],
		["denied", DebugSceneReport.block_of("check", { "kind": "denied", "report": { "reason_key": "bad_scene" }, "frozen_not_reached": {} }), "Refused: bad_scene."],
	]
	var seen: Dictionary = {}
	for c in cases:
		var b: Dictionary = c[1]
		if str(b["state"]) != c[0] or str(b["status"]) != c[2]:
			m.append("%s block gave state '%s', status '%s'" % [c[0], b["state"], b["status"]])
		seen[str(b["status"])] = true
	if seen.size() != _STATES.size():
		m.append("the seven states must show seven different status lines, got %d" % seen.size())
	var arm := DebugSceneReport.block_of("apply", _res(_rep("arm", true, [], rows, { "applied": true, "confirmed": true })))
	if str(arm["status"]) != DebugSceneReport.TEXT_APPLIED_ARM or DebugSceneReport.TEXT_APPLIED_ARM == DebugSceneReport.TEXT_APPLIED_EVENT_NOW:
		m.append("applied arm must say armed, got '%s'" % arm["status"])
	var no_reason := DebugSceneReport.block_of("check", { "kind": "denied", "report": {}, "frozen_not_reached": {} })
	if str(no_reason["status"]) != "Refused: see the log.":
		m.append("a denial with no reason: '%s'" % no_reason["status"])
	var gate := DebugSceneReport.block_of("check", { "kind": "gate", "report": {}, "frozen_not_reached": {} })
	if str(gate["state"]) != "denied" or str(gate["status"]) != "Refused: not_debug_build.":
		m.append("the gate must show denied: %s" % str(gate))
	# A check never shows applied, and an unconfirmed apply never shows applied (even if the data says so).
	var sneaky := DebugSceneReport.block_of("apply", _res(_rep("event_now", true, [], rows, { "applied": true, "confirmed": false })))
	var check_only := DebugSceneReport.block_of("check", _res(_rep("event_now", true, [], rows, { "applied": true, "confirmed": true })))
	if str(sneaky["state"]) != "ok" or str(check_only["state"]) != "ok":
		m.append("applied needs an apply verb and confirmed: %s / %s" % [sneaky["state"], check_only["state"]])
	# Lines: errors are prefixed, setup lines keep order, the freeze warning follows frozen_not_reached.
	var lines := DebugSceneReport.block_of("check", _res(_rep("event_now", false, ["A.", "B."], [_row("x", "one", ["c1"]), _row("y", "two", ["c2"])])))
	if str(lines["errors"]) != str(["ERROR: A.", "ERROR: B."]) or str(lines["setup"]) != str(["one", "two"]):
		m.append("lines wrong: %s" % str(lines))
	var warn := DebugSceneReport.block_of("apply", _res(_rep("event_now", true, [], rows, { "applied": true, "confirmed": true }), { "chooser": "e2", "standing": 3 }))
	if str(warn["freeze_warning"]) != "The chooser did not freeze at fear 95. Try a lower composure Echo.":
		m.append("freeze warning missing: '%s'" % warn["freeze_warning"])
	if str(lines["freeze_warning"]) != "" or str(DebugSceneReport.idle_block()["freeze_warning"]) != "":
		m.append("no warning without frozen_not_reached")
	# with_state keeps the lines and does not change its input.
	var ok_block := DebugSceneReport.block_of("check", _res(_rep("event_now", true, [], rows)))
	var moved := DebugSceneReport.with_state(ok_block, "confirm")
	if str(moved["setup"]) != str(ok_block["setup"]) or str(ok_block["state"]) != "ok" or str(moved["state"]) != "confirm":
		m.append("with_state must copy: %s" % str(moved))
	return _result(m)


static func _t_real_report() -> Dictionary:
	var m: Array = []
	var wrong := PickupDebugTests._ctx(2, 4)
	wrong.last_snapshot["type"] = FlowStateIds.SANCTUM
	var bad := PickupDebugTests._check(wrong, "event_now")
	var bad_block := DebugSceneReport.block_of("check", _res(bad))
	if str(bad_block["state"]) != "failed" or str(bad_block["errors"]) != str(["ERROR: Needs the path view. You are in the Sanctum."]):
		m.append("the Sanctum check: %s" % str(bad_block))
	var ctx := PickupDebugTests._ctx(2, 4)
	var rep := PickupDebugTests._check(ctx, "event_now", { "ids": ["ph_weapon_a", "ph_charm_a"], "count": 2, "chooser_standing": 3,
		"held": ["ph_relic_a"], "swap_used": true, "frozen": true })
	var block := DebugSceneReport.block_of("check", _res(rep))
	var rows: Array = rep.get("setup", [])
	if str(block["state"]) != "ok" or not (block["errors"] as Array).is_empty() or rows.size() != 4:
		m.append("the path check: %s" % str(block))
		return _result(m)
	var texts: Array = rows.map(func(r: Dictionary) -> String: return str(r["text"]))
	if str(block["setup"]) != str(texts):
		m.append("setup lines are not the row texts in order: %s" % str(block["setup"]))
	var commands: Array = block["commands"]
	if commands.size() != 3 or str((commands[0] as Dictionary)["command"]) != "emotion set e2 fear 95" \
			or str((commands[1] as Dictionary)["command"]) != "emotion set e2 morale 0" \
			or not str((commands[2] as Dictionary)["command"]).begins_with("inventory produce event ids=ph_weapon_a,ph_charm_a"):
		m.append("commands: %s" % str(commands))
	var arm := DebugSceneReport.block_of("check", _res(PickupDebugTests._check(PickupDebugTests._ctx(2, 4), "arm")))
	if str(arm["state"]) != "ok" or (arm["commands"] as Array).size() != 1 or not str(((arm["commands"] as Array)[0] as Dictionary)["command"]).begins_with("inventory produce arm"):
		m.append("arm check: %s" % str(arm))
	return _result(m)


static func _t_dedupe() -> Dictionary:
	var m: Array = []
	var run := "inventory produce event ids=a count=1 rank=B"
	var rows: Array = [
		_row("fear", "Scare Kofi.", ["emotion set e2 fear 95", "emotion set e2 morale 0"]),
		_row("held", "Fill the pack.", [run]),
		_row("swap_used", "Use the swap.", [run]),
		_row("finds", "Open the event.", [run]),
	]
	var got := DebugSceneReport.commands_of(rows)
	var cmds: Array = got.map(func(c: Dictionary) -> String: return str(c["command"]))
	if str(cmds) != str(["emotion set e2 fear 95", "emotion set e2 morale 0", run]):
		m.append("expected fear, morale, run once: %s" % str(cmds))
	if not DebugSceneReport.commands_of([]).is_empty() or not DebugSceneReport.commands_of([_row("x", "t", [""])]).is_empty():
		m.append("no rows or an empty command give no entry")
	if DebugSceneReport.commands_of([_row("a", "t", ["x y"]), _row("b", "u", ["x z"])]).size() != 2:
		m.append("different commands are kept apart even when they share a start")
	return _result(m)


static func _t_error_keys() -> Dictionary:
	var m: Array = []
	var cases: Array = []
	for t in [FlowStateIds.SANCTUM, FlowStateIds.ENCOUNTER, FlowStateIds.RESOLVE, FlowStateIds.STAGE_MAP, FlowStateIds.PICKUP, "flow.nowhere"]:
		cases.append({ "place": t, "options": {} })
	cases.append({ "no_stage": true, "options": {} })
	cases.append({ "no_party": true, "options": {} })
	for o in [{ "count": 0 }, { "cap": 0 }, { "rank": "Z" }, { "rank": "F" }, { "ids": ["nope"] }, { "ids": "ph_weapon_a" }, { "chooser_standing": 99 },
			{ "chooser_standing": 2, "chooser_id": "e0" }, { "chooser_id": "zz" }, { "fallen": "zz" }, { "frozen": true },
			{ "held": ["ph_weapon_a", "ph_weapon_a", "ph_weapon_a", "ph_weapon_a", "ph_weapon_a"] }, { "count": 13 }, { "cap": 13 }, { "ids": [] },
			{ "ids": ["ph_weapon_a"], "count": 2 }]:
		cases.append({ "options": o })
	var arm_options := [{ "frozen": true, "chooser_standing": 2 }, { "rank": "S" }, { "fallen": "e1" }, { "count": -3 }]
	var keys_seen: Dictionary = {}
	for c in cases + arm_options.map(func(o: Dictionary) -> Dictionary: return { "options": o, "scene": "arm" }):
		var ctx := PickupDebugTests._ctx()
		if c.has("place"):
			ctx.last_snapshot["type"] = c["place"]
		if c.has("no_stage"):
			ctx.stage_id = ""
		if c.has("no_party"):
			ctx.save_data["sanctum"]["active_party_ids"] = []
		var rep := PickupDebugTests._check(ctx, str(c.get("scene", "event_now")), c["options"])
		var core_errors: Array = rep.get("errors", [])
		if core_errors.is_empty():
			m.append("case %s gave no error" % str(c))
			continue
		for k in rep.get("keys", []):
			keys_seen[str(k)] = true
		var block := DebugSceneReport.block_of("check", _res(rep))
		var want: Array = core_errors.map(func(e: String) -> String: return "ERROR: " + e)
		if str(block["errors"]) != str(want) or str(block["state"]) != "failed":
			m.append("case %s: %s" % [str(c), str(block["errors"])])
	for key in ["wrong_place", "event_open", "no_live_path", "no_party", "bad_count", "bad_cap", "bad_rank", "loss_rank", "unknown_id", "bad_ids",
			"no_such_standing", "chooser_conflict", "bad_chooser", "bad_fallen", "frozen_needs_chooser", "pack_room", "count_too_big", "cap_too_big",
			"count_exceeds_ids", "frozen_not_for_arm", "rank_not_allowed", "fallen_not_allowed"]:
		if not keys_seen.has(key):
			m.append("the key %s was not reached" % key)
	return _result(m)


# ---------------------------------------------------------------------------
# S1: confirm state machine
# ---------------------------------------------------------------------------

static func _t_machine() -> Dictionary:
	var m: Array = []
	var sm := DebugSceneState.new()
	_is(sm, "a fresh machine", "idle", m)
	_do(sm, "press_apply", "idle", m)
	if sm.press_yes() != "" or sm.state != "idle":
		m.append("Yes before a check must send nothing")
	_do(sm, "check_pressed", "idle", m)
	sm.check_result(false)
	_is(sm, "a failed check", "failed", m)
	sm.check_result(true)
	_is(sm, "a late passing result after a failed check", "failed", m)
	_do(sm, "press_apply", "failed", m)
	if sm.press_yes() != "" or sm.state != "failed":
		m.append("Yes after a failed check must send nothing")
	_do(sm, "option_toggled", "idle", m)
	sm.check_result(true)
	_is(sm, "a passing check", "ok", m)
	sm.check_result(false)
	_is(sm, "a late check result", "ok", m)
	if sm.press_yes() != "" or sm.state != "ok":
		m.append("Yes without the first press must send nothing")
	_do(sm, "cancel", "ok", m)
	_do(sm, "press_apply", "confirm", m)
	_do(sm, "press_apply", "confirm", m)
	_do(sm, "cancel", "ok", m)
	_do(sm, "press_apply", "confirm", m)
	if sm.press_yes() != DebugSceneState.EMIT_APPLY_CONFIRMED or sm.state != "applied":
		m.append("Yes in confirm must send the confirmed apply and move to applied (state %s)" % sm.state)
	if sm.press_yes() != "":
		m.append("a second Yes must not send again")
	_do(sm, "press_apply", "applied", m)
	for reset_op in ["option_toggled", "check_pressed", "reset"]:
		sm.state = "confirm"
		_do(sm, reset_op, "idle", m)
		if sm.press_yes() != "":
			m.append("%s then Yes must send nothing" % reset_op)
	return _result(m)


## Runs one op, which must return nothing, and checks the state after it.
static func _do(sm: DebugSceneState, op: String, want_state: String, m: Array) -> void:
	if sm.call(op) != null:
		m.append("%s must return nothing" % op)
	_is(sm, op, want_state, m)


static func _is(sm: DebugSceneState, label: String, want_state: String, m: Array) -> void:
	if sm.state != want_state:
		m.append("after %s: state %s, expected %s" % [label, sm.state, want_state])


## Every op sequence up to length 4. The flag `armed` is kept outside the machine: set by a press_apply made in ok,
## cleared by every other op that leaves confirm. Yes emits exactly when armed, and the machine is in confirm exactly when armed.
static func _t_machine_exhaustive() -> Dictionary:
	var m: Array = []
	var ops: Array = ["check_pressed", "check_ok", "check_bad", "option_toggled", "reset", "press_apply", "cancel", "press_yes"]
	var seqs: Array = [[]]
	var frontier: Array = [[]]
	for _len in 4:
		var next: Array = []
		for s: Array in frontier:
			for o in ops:
				next.append(s + [o])
		seqs.append_array(next)
		frontier = next
	var emits := 0
	for seq: Array in seqs:
		var sm := DebugSceneState.new()
		var armed := false
		for op in seq:
			var out := ""
			var was_ok := sm.state == "ok"
			var was_armed := armed
			match op:
				"check_pressed":
					sm.check_pressed()
				"check_ok":
					sm.check_result(true)
				"check_bad":
					sm.check_result(false)
				"option_toggled":
					sm.option_toggled()
				"reset":
					sm.reset()
				"press_apply":
					sm.press_apply()
				"cancel":
					sm.cancel()
				"press_yes":
					out = sm.press_yes()
			if op == "press_apply":
				armed = armed or was_ok
			elif op in ["cancel", "check_pressed", "option_toggled", "reset", "press_yes"]:
				armed = false
			if out != "":
				emits += 1
			if (out != "") != (op == "press_yes" and was_armed) or (sm.state == "confirm") != armed:
				m.append("sequence %s: state %s, emit '%s' at %s" % [str(seq), sm.state, out, op])
				break
	if emits == 0:
		m.append("no sequence reached Yes: the walk proves nothing")
	return _result(m)


# ---------------------------------------------------------------------------
# S0: console lines, source scan
# ---------------------------------------------------------------------------

static func _t_console_lines() -> Dictionary:
	var m: Array = []
	var app: GDScript = load("res://ui/AppRoot.gd")
	var setup: Array = [
		{ "id": "fear", "text": "Scare e2.", "commands": ["emotion set e2 fear 95", "emotion set e2 morale 0"], "saves": true },
		{ "id": "finds", "text": "Open the event.", "commands": ["inventory produce event ids=a"], "saves": true },
	]
	var ready := _res({ "scene": "event_now", "ok": true, "errors": [], "keys": [], "setup": setup })
	var not_ready := _res({ "scene": "arm", "ok": false, "errors": ["Needs the path view. You are in the Sanctum.", "Needs at least one Echo in the party."], "keys": [], "setup": [] })
	var cases := [
		["check", false, { "kind": "gate", "report": {}, "frozen_not_reached": {} }, ["pickup: this command works in debug builds only."]],
		["check", false, { "kind": "denied", "report": { "reason_key": "bad_scene" }, "frozen_not_reached": {} }, ["pickup scene check: refused (bad_scene)."]],
		["apply", true, { "kind": "denied", "report": {}, "frozen_not_reached": {} }, ["pickup scene apply: refused (see the log)."]],
		["check", false, ready, ["pickup scene check event_now: ready", "  - Scare e2.", "      command: emotion set e2 fear 95",
			"      command: emotion set e2 morale 0", "  - Open the event.", "      command: inventory produce event ids=a"]],
		["apply", false, ready, ["pickup scene apply event_now: ready", "  - Scare e2.", "      command: emotion set e2 fear 95",
			"      command: emotion set e2 morale 0", "  - Open the event.", "      command: inventory produce event ids=a",
			"  Nothing changed. Add the word yes to apply: pickup scene apply event_now yes"]],
		["apply", true, ready, ["pickup scene apply event_now: ready", "  - Scare e2.", "      command: emotion set e2 fear 95",
			"      command: emotion set e2 morale 0", "  - Open the event.", "      command: inventory produce event ids=a"]],
		["apply", false, not_ready, ["pickup scene apply arm: NOT ready", "  ERROR: Needs the path view. You are in the Sanctum.", "  ERROR: Needs at least one Echo in the party."]],
	]
	for c in cases:
		var got: Array = app.pickup_scene_lines(c[0], c[1], c[2])
		if str(got) != str(c[3]):
			m.append("%s confirm=%s: got %s, expected %s" % [c[0], str(c[1]), str(got), str(c[3])])
	return _result(m)


static func _t_not_opened() -> Dictionary:
	var m: Array = []
	var app: GDScript = load("res://ui/AppRoot.gd")
	var rep := _rep("event_now", true, [], [_row("finds", "Open the event now.", ["inventory produce event"])], { "applied": true, "confirmed": true })
	var apply_log := { "type": "debug.pickup.scene.apply", "data": rep }
	var not_opened := { "type": "debug.pickup.not_opened", "data": { "reason_key": "not_opened" } }
	var logs: Array = [{ "type": "other", "data": {} }, apply_log, not_opened]
	var got: Dictionary = app.pickup_scene_result("apply", logs, 0)
	if str(got.get("kind", "")) != "denied" or str((got["report"] as Dictionary).get("reason_key", "")) != "not_opened":
		m.append("an apply with the not_opened log must be denied: %s" % str(got))
	var block := DebugSceneReport.block_of("apply", got)
	if str(block["state"]) != "denied" or str(block["status"]) != "Refused: not_opened.":
		m.append("the block of a not-opened apply: %s" % str(block))
	if str(app.pickup_scene_lines("apply", true, got)) != str(["pickup scene apply: refused (not_opened)."]):
		m.append("the console must say refused, not Done: %s" % str(app.pickup_scene_lines("apply", true, got)))
	var check_logs: Array = [{ "type": "debug.pickup.scene.check", "data": rep }, not_opened]
	if str(app.pickup_scene_result("check", check_logs, 0).get("kind", "")) != "report":
		m.append("a check never reads the not_opened log")
	if str(app.pickup_scene_result("apply", [not_opened, apply_log], 1).get("kind", "")) != "report":
		m.append("a not_opened line before the start index must be ignored")
	var plain: Dictionary = app.pickup_scene_result("apply", [apply_log], 0)
	if str(plain.get("kind", "")) != "report":
		m.append("an apply without the not_opened log stays a report")
	var old_lines: Array = ["pickup scene apply event_now: ready", "  - Open the event now.", "      command: inventory produce event"]
	if str(app.pickup_scene_lines("apply", true, plain)) != str(old_lines):
		m.append("an apply without not_opened keeps the old console lines: %s" % str(app.pickup_scene_lines("apply", true, plain)))
	return _result(m)


## The snapshot the apply returned decides, not only the log. Mutation: skipping the check leaves the first case a report;
## checking the arm scene, a check, an unapplied report or a denial changes one of the unchanged cases; a check that ignores
## the snapshot type denies the open pickup case. A missing call in `_dispatch_pickup_scene` fails the source scan.
static func _t_snapshot_check() -> Dictionary:
	var m: Array = []
	var app: GDScript = load("res://ui/AppRoot.gd")
	var applied := _res(_rep("event_now", true, [], [], { "applied": true, "confirmed": true }))
	var denied: Dictionary = app.pickup_scene_checked("apply", "event_now", applied, FlowStateIds.STAGE_EXPLORE)
	if str(denied.get("kind", "")) != "denied" or str((denied["report"] as Dictionary).get("reason_key", "")) != "not_opened":
		m.append("an applied event_now with no pickup snapshot must be denied not_opened: %s" % str(denied))
	var block := DebugSceneReport.block_of("apply", denied)
	if str(block["state"]) != "denied" or str(block["status"]) != "Refused: not_opened.":
		m.append("the block of that denial: %s" % str(block))
	var same_cases := [
		["open pickup snapshot", "apply", "event_now", applied, FlowStateIds.PICKUP],
		["arm scene", "apply", "arm", _res(_rep("arm", true, [], [], { "applied": true, "confirmed": true })), FlowStateIds.STAGE_EXPLORE],
		["check verb", "check", "event_now", applied, FlowStateIds.STAGE_EXPLORE],
		["not applied", "apply", "event_now", _res(_rep("event_now", false, ["x"], [], { "applied": false, "confirmed": true })), FlowStateIds.STAGE_EXPLORE],
		["a denial", "apply", "event_now", { "kind": "denied", "report": { "reason_key": "bad_scene" }, "frozen_not_reached": {} }, FlowStateIds.STAGE_EXPLORE],
		["the gate", "apply", "event_now", { "kind": "gate", "report": {}, "frozen_not_reached": {} }, ""],
	]
	for c_v in same_cases:
		var c: Array = c_v
		if str(app.pickup_scene_checked(str(c[1]), str(c[2]), c[3], str(c[4]))) != str(c[3]):
			m.append("%s must stay unchanged" % c[0])
	var src := FileAccess.get_file_as_string(_APP)
	var start := src.find("func _dispatch_pickup_scene(")
	var end := src.find("\nfunc ", start + 1)
	var body := src.substr(start, end - start if end > 0 else -1)
	var call_at := body.find("pickup_scene_checked(")
	if start < 0 or call_at < 0 or call_at < body.find("runtime.dispatch"):
		m.append("_dispatch_pickup_scene must pass its result through pickup_scene_checked after the dispatch")
	return _result(m)


static func _t_source_scan() -> Dictionary:
	var m: Array = []
	for path in _FILES:
		if not FileAccess.file_exists(path):
			m.append("%s is missing" % path)
			continue
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#") or line.strip_edges().begins_with("##"):
				continue
			for word in ["dispatch", "FlowContext", "Node.new", "add_child", "StyleBoxFlat.new"]:
				if line.contains(word):
					m.append("%s holds '%s': %s" % [path, word, line.strip_edges()])
	return _result(m)


# ---------------------------------------------------------------------------
# DebugScenarios (pure data)
# ---------------------------------------------------------------------------

## Mutation: for_place ignoring its argument (returning all records) fails the foreign-place check; a shipped record in the
## wrong place fails the expected ids; the pickup scenes leaving the Path tab fails the first two ids.
static func _t_for_place() -> Dictionary:
	var m: Array = []
	var want := {
		"sanctum": ["sanctum_summon", "sanctum_echoes"],
		"path": ["event_now", "arm", "path_realm", "path_hazard"],
		"combat": ["combat_force", "combat_guide"],
	}
	for place in want:
		var got: Array = []
		for rec_v in DebugScenarios.for_place(place):
			var rec: Dictionary = rec_v
			got.append(str(rec["id"]))
			if str(rec["place"]) != place:
				m.append("%s came back for place %s" % [rec["id"], place])
		if str(got) != str(want[place]):
			m.append("place %s: wanted %s, got %s" % [place, str(want[place]), str(got)])
	if not DebugScenarios.for_place("nowhere").is_empty():
		m.append("an unknown place must give no record")
	if str(DebugScenarios.PLACES) != str(["sanctum", "path", "combat"]):
		m.append("the tabs follow PLACES: %s" % str(DebugScenarios.PLACES))
	var scene_options: Array = (DebugScenarios.for_place("path")[0] as Dictionary)["options"]
	var keys: Array = []
	for opt_v in scene_options:
		keys.append(str((opt_v as Dictionary)["key"]))
	if str(keys) != str(["full_pack", "swap_used", "frozen", "chooser_standing"]):
		m.append("event_now options are the keys core reads: %s" % str(keys))
	return _result(m)


## Mutation: dropping a key from one record, a wrong kind, a stepper with min above max or a `requires` that names no
## earlier toggle each fail one line below. A duplicate id fails the unique check.
static func _t_record_shape() -> Dictionary:
	var m: Array = []
	var ids: Dictionary = {}
	for place in DebugScenarios.PLACES:
		if DebugScenarios.for_place(place).is_empty():
			m.append("place %s has no record" % place)
		var place_records := DebugScenarios.for_place(place)
		if place_records.size() > DebugSceneMenu.SCENARIO_SLOTS:
			m.append("place %s has %d records; the menu draws %d" % [place, place_records.size(), DebugSceneMenu.SCENARIO_SLOTS])
		for rec_v in place_records:
			var rec: Dictionary = rec_v
			for key in ["id", "place", "label", "kind", "options", "commands"]:
				if not rec.has(key):
					m.append("%s lacks %s" % [str(rec.get("id", "?")), key])
			var id := str(rec.get("id", ""))
			if ids.has(id) or id == "":
				m.append("id '%s' is empty or repeated" % id)
			ids[id] = true
			var kind := str(rec.get("kind", ""))
			if kind == DebugScenarios.KIND_SCENE:
				if not (rec["commands"] as Array).is_empty():
					m.append("scene %s needs no commands" % id)
			elif kind == DebugScenarios.KIND_COMMANDS:
				if (rec["commands"] as Array).is_empty() or not (rec["options"] as Array).is_empty():
					m.append("commands record %s needs commands and no options" % id)
			else:
				m.append("%s has the unknown kind '%s'" % [id, kind])
			if (rec["commands"] as Array).size() > DebugSceneMenu.COMMAND_SLOTS:
				m.append("%s has %d commands; the menu draws %d" % [id, (rec["commands"] as Array).size(), DebugSceneMenu.COMMAND_SLOTS])
			if (rec["options"] as Array).size() > DebugSceneMenu.OPTION_SLOTS:
				m.append("%s has %d options; the menu draws %d" % [id, (rec["options"] as Array).size(), DebugSceneMenu.OPTION_SLOTS])
			var toggles: Array = []
			for opt_v in rec.get("options", []):
				var opt: Dictionary = opt_v
				for key in ["key", "label", "type", "min", "max", "default", "requires"]:
					if not opt.has(key):
						m.append("%s option lacks %s" % [id, key])
				if str(opt["type"]) == DebugScenarios.TYPE_TOGGLE:
					toggles.append(str(opt["key"]))
				elif str(opt["type"]) == DebugScenarios.TYPE_STEPPER:
					if int(opt["min"]) > int(opt["default"]) or int(opt["default"]) > int(opt["max"]):
						m.append("%s: %s has a default outside min..max" % [id, opt["key"]])
				else:
					m.append("%s: %s has the unknown type" % [id, opt["key"]])
				if str(opt["requires"]) != "" and not toggles.has(str(opt["requires"])):
					m.append("%s: %s requires '%s', which is no earlier toggle" % [id, opt["key"], opt["requires"]])
	return _result(m)


## The full argument forms the console accepts for each shipped menu command, read from the `_run_*` branch of each head.
## A new command needs a line here.
const _VALID_FORMS: Dictionary = {
	"summon": ["^summon( [0-9]+)?$"],
	"ase": ["^ase show$", "^ase add [0-9]+$"],
	"rankup": ["^rankup$"],
	"institution": ["^institution unlock (hearth|training_grounds|all)$"],
	"force_recruit": ["^force_recruit (success|fail|clear)$"],
	"force_claimant_combat": ["^force_claimant_combat$"],
	"spawn_ally": ["^spawn_ally$"],
	"force_charge_pressure": ["^force_charge_pressure (on|off)$"],
	"guide": ["^guide (hold|advance|protect|withdraw|engage|show|clear)$"],
	"stopshort": ["^stopshort( on| off)?$"],
	"combat_objective": ["^combat_objective show$"],
	"realm": ["^realm show$", "^realm select realm\\.0[12]$"],
	# TEMPORARY V2-STAGE-010 (remove with the debug.hazard.* commands, D-94)
	"hazard": ["^hazard reveal( all)?$", "^hazard trap$"],
}


static func _command_form_ok(command: String) -> bool:
	var head: String = command.split(" ", false)[0].to_lower() if not command.strip_edges().is_empty() else ""
	if not _VALID_FORMS.has(head):
		return false
	for pattern_v in _VALID_FORMS[head]:
		var re := RegEx.create_from_string(str(pattern_v))
		if re.search(command) != null:
			return true
	return false


## Mutation: a command whose first word has no `head ==` branch in AppRoot (a typo or a removed command) fails; a command
## whose full text is not a valid form (`realm select realm.99`, `force_recruit maybe`, `guide hodl`) fails; a command with
## a placeholder (<id>, [x]) fails because the menu has no text field. The checker is tried on bad strings first, so a
## table that accepts everything fails too.
static func _t_command_heads() -> Dictionary:
	var m: Array = []
	for bad in ["realm select realm.99", "realm.99", "force_recruit maybe", "guide hodl", "ase add x", "summon x", "institution unlock x",
			"force_charge_pressure maybe", "combat_objective nothing", "rankup now", "realm select", "unknown_head",
			"hazard reveal some", "hazard reveal  all", "hazard place burning 1 2", "hazard trapp"]:
		if _command_form_ok(bad):
			m.append("the form table accepts the bad command '%s'" % bad)
	for good in ["realm select realm.01", "guide clear", "summon", "summon 3", "ase add 100", "hazard reveal", "hazard reveal all", "hazard trap"]:
		if not _command_form_ok(good):
			m.append("the form table refuses the good command '%s'" % good)
	var heads: Dictionary = {}
	var re := RegEx.new()
	re.compile('head == "([a-z_]+)"')
	for hit in re.search_all(FileAccess.get_file_as_string(_APP)):
		heads[hit.get_string(1)] = true
	if heads.size() < 10:
		m.append("the source scan found only %d console heads" % heads.size())
	var count := 0
	for place in DebugScenarios.PLACES:
		for rec_v in DebugScenarios.for_place(place):
			var rec: Dictionary = rec_v
			for c_v in rec["commands"]:
				var command := str(c_v)
				count += 1
				var head := command.split(" ", false)[0].to_lower()
				if not heads.has(head):
					m.append("'%s' has no console branch for '%s'" % [command, head])
				if command.contains("<") or command.contains("[") or command != command.strip_edges():
					m.append("'%s' needs a typed argument or has stray space" % command)
				if not _command_form_ok(command):
					m.append("'%s' is not a valid full form of its command" % command)
	if count == 0:
		m.append("no commands record was checked")
	return _result(m)


## TEMPORARY V2-STAGE-010 (remove with the debug.hazard.* commands, D-94).
## Mutation: a typo in a command string, or the record in the wrong place, fails.
static func _t_hazard_records() -> Dictionary:
	var m: Array = []
	var rec: Dictionary = {}
	for place in DebugScenarios.PLACES:
		for r_v in DebugScenarios.for_place(str(place)):
			if str((r_v as Dictionary)["id"]) == "path_hazard":
				if str(place) != DebugScenarios.place_of_snapshot_type(FlowStateIds.STAGE_EXPLORE):
					m.append("path_hazard sits in place %s, not the place of the stage explore snapshot" % place)
				rec = r_v
	if rec.is_empty():
		return _result(["path_hazard record is missing"])
	if str(rec["commands"]) != str(["hazard reveal", "hazard reveal all", "hazard trap"]):
		m.append("hazard commands: %s" % str(rec["commands"]))
	if str(rec["kind"]) != DebugScenarios.KIND_COMMANDS:
		m.append("path_hazard kind is %s" % rec["kind"])
	for c_v in rec["commands"]:
		var parsed: Dictionary = (load(_APP) as GDScript).parse_hazard_command(PackedStringArray(str(c_v).split(" ", false)))
		if not bool(parsed["ok"]):
			m.append("the console refuses '%s'" % c_v)
	return _result(m)


## Mutation: a type moved to the wrong place fails its row; an unknown or empty type must give the path.
static func _t_place_of() -> Dictionary:
	var m: Array = []
	var cases := {
		FlowStateIds.SANCTUM: "sanctum", FlowStateIds.SUMMON: "sanctum", FlowStateIds.ECHO_PARTY: "sanctum",
		FlowStateIds.REALM_SELECT: "sanctum", FlowStateIds.VOW_MANAGE: "sanctum", FlowStateIds.WEAVING_RITE: "sanctum",
		FlowStateIds.STAGE_MAP: "path", FlowStateIds.STAGE: "path", FlowStateIds.STAGE_EXPLORE: "path",
		FlowStateIds.ENCOUNTER: "combat", FlowStateIds.PICKUP: "combat", FlowStateIds.KEEPER_TRIAL: "combat", FlowStateIds.RESOLVE: "combat",
		"flow.something_new": "path", "": "path",
	}
	for t in cases:
		if DebugScenarios.place_of_snapshot_type(str(t)) != str(cases[t]):
			m.append("'%s' gave %s, wanted %s" % [t, DebugScenarios.place_of_snapshot_type(str(t)), cases[t]])
	return _result(m)
