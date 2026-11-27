# res://tests/PickupDebugMenuSceneTests.gd
# V2-ITEM-001b step U11a (S2, S3): the F1 debug menu as a scene (DebugSceneMenu.tscn), drawn from DebugScenarios records,
# and its AppRoot wiring. The menu only emits signals; these tests press its buttons and read what it emitted and showed.

class_name PickupDebugMenuSceneTests
extends RefCounted

const _SCENE := "res://ui/components/DebugSceneMenu.tscn"
const _MENU_FILES: Array = ["res://ui/components/DebugSceneMenu.gd", "res://ui/components/DebugSceneMenu.tscn"]
const _APP := "res://ui/AppRoot.gd"
const _APP_SCENE := "res://ui/Approot.tscn"
const _MIN_ROW := 24.0
const _MAX_ROW := 32.0
const _MAX_GAP := 8
# Measured worst case 447 (all options on, confirm state). The 960x540 still `debugmenu_worst` shows that height ends above the debug input row (about 470), so 460 is the real room.
const _FIT_HEIGHT := 460.0
const _WRAP_WIDTH := 500.0
const _RUN_CMD := "inventory produce event ids=ph_weapon_a count=1 rank=B"
## The cells of the option grid, 1-based, as DebugScenarios lists event_now: full pack, swap used, frozen, standing.
const _CELL_FULL := 1
const _CELL_SWAP := 2
const _CELL_FROZEN := 3
const _CELL_STANDING := 4


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("pickup_ui/debug_menu_scene_builds_and_shows_the_idle_text", Callable(PickupDebugMenuSceneTests, "_t_builds"))
	runner.register_test("pickup_ui/debug_menu_scene_each_button_emits_only_its_signal", Callable(PickupDebugMenuSceneTests, "_t_signals"))
	runner.register_test("pickup_ui/debug_menu_scene_one_apply_press_never_emits_apply", Callable(PickupDebugMenuSceneTests, "_t_apply_two_presses"))
	runner.register_test("pickup_ui/debug_menu_scene_stepper_stops_at_1_and_9", Callable(PickupDebugMenuSceneTests, "_t_stepper"))
	runner.register_test("pickup_ui/debug_menu_scene_any_change_resets_the_confirm", Callable(PickupDebugMenuSceneTests, "_t_resets"))
	runner.register_test("pickup_ui/debug_menu_scene_shows_each_block_state", Callable(PickupDebugMenuSceneTests, "_t_blocks"))
	runner.register_test("pickup_ui/debug_menu_scene_hidden_outside_debug_builds", Callable(PickupDebugMenuSceneTests, "_t_release"))
	runner.register_test("pickup_ui/debug_console_and_overlay_are_gated_for_release_builds", Callable(PickupDebugMenuSceneTests, "_t_release_gate"))
	runner.register_test("pickup_ui/debug_menu_scene_compact_layout_and_corner_button", Callable(PickupDebugMenuSceneTests, "_t_layout"))
	runner.register_test("pickup_ui/debug_menu_scene_source_scan_and_app_wiring", Callable(PickupDebugMenuSceneTests, "_t_source"))
	runner.register_test("pickup_ui/debug_menu_draws_two_records_from_data", Callable(PickupDebugMenuSceneTests, "_t_two_records"))
	runner.register_test("pickup_ui/debug_menu_run_emits_the_exact_command_string", Callable(PickupDebugMenuSceneTests, "_t_run_exact"))
	runner.register_test("pickup_ui/debug_menu_draws_a_record_added_in_a_test", Callable(PickupDebugMenuSceneTests, "_t_new_record"))
	runner.register_test("pickup_ui/debug_menu_pickup_scene_fits_560_by_460_without_scroll", Callable(PickupDebugMenuSceneTests, "_t_fit"))


static func _result(m: Array) -> Dictionary:
	return { "ok": m.is_empty(), "error": "; ".join(m) }


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

## { menu, host, rec } or {} when the test host is missing. `rec` holds what the menu emitted. `apply_build_now` false
## leaves the menu as its own `_ready` made it.
static func _mount(apply_build_now: bool = true) -> Dictionary:
	var menu := (load(_SCENE) as PackedScene).instantiate() as DebugSceneMenu
	var host := Control.new()
	host.add_child(menu)
	if not PickupInputTests._mount_host(host):
		host.free()
		return {}
	if apply_build_now:
		menu.apply_build(true)
	var rec := { "check": [], "apply": [], "run": [] }
	menu.scene_check_requested.connect(func(s: String, o: Dictionary) -> void: (rec["check"] as Array).append([s, o]))
	menu.scene_apply_requested.connect(func(s: String, o: Dictionary) -> void: (rec["apply"] as Array).append([s, o]))
	menu.command_run_requested.connect(func(c: String) -> void: (rec["run"] as Array).append(c))
	return { "menu": menu, "host": host, "rec": rec }


static func _press(menu: DebugSceneMenu, node_name: String) -> void:
	(menu.get_node("%" + node_name) as Button).pressed.emit()


static func _button(menu: DebugSceneMenu, node_name: String) -> Button:
	return menu.get_node("%" + node_name) as Button


static func _text(menu: DebugSceneMenu, node_name: String) -> String:
	return (menu.get_node("%" + node_name) as Label).text


static func _scenario(menu: DebugSceneMenu, n: int) -> Button:
	return menu.get_node("Body/ScenarioRows/Scenario%d" % n) as Button


static func _cell(menu: DebugSceneMenu, n: int) -> Control:
	return menu.get_node("Body/OptionGrid/Cell%d" % n) as Control


static func _toggle(menu: DebugSceneMenu, n: int) -> void:
	(_cell(menu, n).get_node("Toggle") as Button).pressed.emit()


static func _step(menu: DebugSceneMenu, n: int, node_name: String) -> void:
	(_cell(menu, n).get_node(node_name) as Button).pressed.emit()


static func _run_row(menu: DebugSceneMenu, n: int) -> Control:
	return menu.get_node("%CommandRows").get_child(n) as Control


static func _run_button(menu: DebugSceneMenu, n: int) -> Button:
	return _run_row(menu, n).get_node("Run") as Button


static func _count(rec: Dictionary) -> String:
	return "check %d, apply %d, run %d" % [(rec["check"] as Array).size(), (rec["apply"] as Array).size(), (rec["run"] as Array).size()]


## A passing check block with three commands (the shape the frozen scene gives).
static func _ok_block(scene: String = "event_now") -> Dictionary:
	var rows: Array = [
		{ "id": "fear", "text": "Scare Kofi.", "commands": ["emotion set e2 fear 95", "emotion set e2 morale 0"], "saves": true },
		{ "id": "finds", "text": "Open the event now.", "commands": [_RUN_CMD], "saves": true },
	]
	var rep := { "scene": scene, "ok": true, "errors": [], "keys": [], "setup": rows }
	return DebugSceneReport.block_of("check", { "kind": "report", "report": rep, "frozen_not_reached": {} })


static func _apply_block(scene: String, applied: bool, frozen: Dictionary = {}) -> Dictionary:
	var rep := { "scene": scene, "ok": applied, "errors": [] if applied else ["Needs the path view."], "keys": [], "setup": [], "applied": applied, "confirmed": true }
	return DebugSceneReport.block_of("apply", { "kind": "report", "report": rep, "frozen_not_reached": frozen })


## What AppRoot does after a Check press: the machine is idle, then the answer arrives. `reset` stands for the press
## here so the test does not emit a check signal.
static func _answer(menu: DebugSceneMenu, block: Dictionary) -> void:
	menu.reset()
	menu.show_check_block(block)


## Check passed, Apply pressed: the menu is in confirm.
static func _to_confirm(menu: DebugSceneMenu) -> void:
	_answer(menu, _ok_block())
	_press(menu, "ApplyButton")


static func _free(ctx: Dictionary) -> void:
	(ctx["host"] as Control).free()


## The height the visible content needs at `_WRAP_WIDTH`, plus the panel margins. A wrapped label is counted by its lines:
## its own minimum height depends on a layout pass that a test does not run.
static func _content_height(menu: DebugSceneMenu) -> float:
	var body := menu.get_node("Body") as Control
	var total := 12.0
	var shown := 0
	for child_v in body.get_children():
		var child := child_v as Control
		if not child.visible:
			continue
		shown += 1
		if child is Label:
			var label := child as Label
			var font := label.get_theme_font("font")
			var size := label.get_theme_font_size("font_size")
			var lines := 0
			for line in label.text.split("\n"):
				lines += maxi(1, ceili(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / _WRAP_WIDTH))
			total += lines * font.get_height(size)
		else:
			total += child.get_combined_minimum_size().y
	return total + (shown - 1) * float(body.get_theme_constant("separation"))


# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------


## Mutation: a missing node (renamed in the .tscn) fails the node list; a first tab that is not the Path, or scenario
## rows not read from DebugScenarios, fail the tab and label checks; a Check or command row visible at start fails.
static func _t_builds() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var m: Array = []
	for n in ["TabSanctum", "TabPath", "TabCombat", "SceneCheckButton", "ApplyButton", "YesButton", "CancelButton", "StatusLabel", "ErrorsLabel",
			"FreezeLabel", "SetupLabel", "ActionRow", "CommandRows"]:
		if menu.get_node_or_null("%" + n) == null:
			m.append("the scene has no %s" % n)
	if menu.get_node("%CommandRows").get_child_count() != DebugSceneMenu.COMMAND_SLOTS:
		m.append("expected %d command rows" % DebugSceneMenu.COMMAND_SLOTS)
	if menu.get_node("Body/ScenarioRows").get_child_count() != DebugSceneMenu.SCENARIO_SLOTS or menu.get_node("Body/OptionGrid").get_child_count() != DebugSceneMenu.OPTION_SLOTS:
		m.append("the scenario or option slots do not match the constants")
	if m.is_empty():
		if _text(menu, "StatusLabel") != DebugSceneReport.TEXT_IDLE:
			m.append("the first status must be the idle text, got '%s'" % _text(menu, "StatusLabel"))
		if _button(menu, "SceneCheckButton").text != DebugSceneMenu.TEXT_CHECK or _button(menu, "TabPath").text != DebugSceneMenu.TEXT_PATH:
			m.append("button texts must come from the constants")
		if not _button(menu, "TabPath").button_pressed or _button(menu, "TabSanctum").button_pressed or _button(menu, "TabCombat").button_pressed:
			m.append("the menu opens on the Path tab")
		var path_records := DebugScenarios.for_place("path")
		for i in DebugSceneMenu.SCENARIO_SLOTS:
			var row := _scenario(menu, i + 1)
			if row.visible != (i < path_records.size()) or (row.visible and row.text != str((path_records[i] as Dictionary)["label"])):
				m.append("scenario row %d does not match the Path records" % (i + 1))
		if _button(menu, "ApplyButton").disabled != true or _button(menu, "YesButton").visible or not _button(menu, "SceneCheckButton").visible:
			m.append("before a check, Apply is disabled, Yes is hidden and Check shows")
		for i in DebugSceneMenu.COMMAND_SLOTS:
			if _run_row(menu, i).visible:
				m.append("command row %d is visible before a check" % i)
	_free(ctx)
	return _result(m)


## Mutation: any plain button (tab, scenario row, option, Apply, Cancel, Yes) that emits a signal fails the first count;
## Check sending the wrong scene id or options fails the check lines; Run emitting a changed string, or a hidden Run row
## emitting anything, fails the run lines.
static func _t_signals() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var rec: Dictionary = ctx["rec"]
	var m: Array = []
	for n in ["TabSanctum", "TabCombat", "TabPath", "ApplyButton", "CancelButton", "YesButton"]:
		_press(menu, n)
	for i in [1, 2, 3, 4]:
		(_scenario(menu, i)).pressed.emit()
	(_scenario(menu, 1)).pressed.emit()
	for c in [_CELL_FULL, _CELL_SWAP, _CELL_FROZEN, _CELL_STANDING]:
		_toggle(menu, c)
		_step(menu, c, "Plus")
		_step(menu, c, "Minus")
	if _count(rec) != "check 0, apply 0, run 0":
		m.append("the plain buttons emitted: %s" % _count(rec))
	_press(menu, "SceneCheckButton")
	var checks: Array = rec["check"]
	if _count(rec) != "check 1, apply 0, run 0" or str((checks[0] as Array)[0]) != "event_now":
		m.append("Check must emit one check for event_now: %s" % _count(rec))
	_scenario(menu, 2).pressed.emit()
	_press(menu, "SceneCheckButton")
	if checks.size() != 2 or str((checks[1] as Array)[0]) != "arm":
		m.append("Check after Arm must send arm: %s" % str(checks))
	_answer(menu, _ok_block())
	_run_button(menu, 2).pressed.emit()
	_run_button(menu, 0).pressed.emit()
	if str(rec["run"]) != str([_RUN_CMD, "emotion set e2 fear 95"]) or (rec["apply"] as Array).size() != 0 or checks.size() != 2:
		m.append("Run must emit the exact command and nothing else: %s / %s" % [str(rec["run"]), _count(rec)])
	_run_button(menu, 3).pressed.emit()
	if (rec["run"] as Array).size() != 2:
		m.append("a hidden Run row must emit nothing")
	_free(ctx)
	return _result(m)


## Mutation: an apply signal from Apply, from a second Apply, from Cancel or from Yes after Cancel fails the zero checks;
## no apply from the full path fails the exactly-once check; a changed scene id or option set fails the payload line; an
## apply after a failed check fails the last check.
static func _t_apply_two_presses() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var rec: Dictionary = ctx["rec"]
	var applies: Array = rec["apply"]
	var m: Array = []
	_toggle(menu, _CELL_FULL)
	_toggle(menu, _CELL_FROZEN)
	_step(menu, _CELL_STANDING, "Plus")
	_step(menu, _CELL_STANDING, "Plus")
	_to_confirm(menu)
	if applies.size() != 0:
		m.append("one Apply press must not emit the apply signal")
	if not _button(menu, "YesButton").visible or _button(menu, "ApplyButton").visible or _text(menu, "StatusLabel") != DebugSceneReport.TEXT_CONFIRM:
		m.append("Apply must show Yes and Cancel, hide itself and show the confirm text")
	_press(menu, "ApplyButton")
	if applies.size() != 0:
		m.append("a second Apply press must not emit")
	_press(menu, "CancelButton")
	_press(menu, "YesButton")
	if applies.size() != 0 or _button(menu, "YesButton").visible or not _button(menu, "ApplyButton").visible or _button(menu, "ApplyButton").disabled:
		m.append("Cancel must emit nothing, hide Yes and keep the check (Apply enabled); Yes after Cancel must emit nothing")
	_press(menu, "ApplyButton")
	_press(menu, "YesButton")
	_press(menu, "YesButton")
	if applies.size() != 1:
		m.append("Yes in confirm must emit the apply signal exactly once, got %d" % applies.size())
	elif str((applies[0] as Array)[0]) != "event_now" or str((applies[0] as Array)[1]) != str({ "full_pack": true, "frozen": true, "chooser_standing": 3 }):
		m.append("the apply signal must carry the scene and the options: %s" % str(applies[0]))
	if (rec["check"] as Array).size() != 0:
		m.append("Apply and Yes must not emit a check")
	menu.reset()
	_press(menu, "YesButton")
	_press(menu, "ApplyButton")
	_press(menu, "YesButton")
	_answer(menu, _apply_block("event_now", false))
	_press(menu, "ApplyButton")
	_press(menu, "YesButton")
	if applies.size() != 1:
		m.append("Yes without a passing check must emit nothing (now %d)" % applies.size())
	_free(ctx)
	return _result(m)


## Mutation: a stepper that goes below 1 or above 9, a stepper shown while Frozen is off, a press at a limit that drops
## the check, or a frozen option sent for the arm scene each fail one line.
static func _t_stepper() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var m: Array = []
	var cell := _cell(menu, _CELL_STANDING)
	if cell.visible:
		m.append("the stepper is hidden while Frozen is off")
	_toggle(menu, _CELL_FROZEN)
	if not cell.visible or (cell.get_node("Value") as Label).text != "1" or not (cell.get_node("Minus") as Button).disabled:
		m.append("Frozen on shows the stepper at 1 with Minus disabled")
	_step(menu, _CELL_STANDING, "Minus")
	if (cell.get_node("Value") as Label).text != "1" or int(menu.options().get("chooser_standing", 0)) != 1:
		m.append("Minus at 1 must stay at 1")
	for i in 12:
		_step(menu, _CELL_STANDING, "Plus")
	if (cell.get_node("Value") as Label).text != "9" or int(menu.options().get("chooser_standing", 0)) != 9 or not (cell.get_node("Plus") as Button).disabled:
		m.append("Plus must stop at 9: %s, %s" % [(cell.get_node("Value") as Label).text, str(menu.options())])
	_answer(menu, _ok_block())
	_step(menu, _CELL_STANDING, "Plus")
	if _button(menu, "ApplyButton").disabled:
		m.append("a press at a limit changes nothing, so it must not drop the check")
	_step(menu, _CELL_STANDING, "Minus")
	if (cell.get_node("Value") as Label).text != "8" or not _button(menu, "ApplyButton").disabled:
		m.append("Minus from 9 gives 8 and drops the check")
	_scenario(menu, 2).pressed.emit()
	if cell.visible or menu.options().has("frozen") or menu.options().has("chooser_standing"):
		m.append("the arm scene has no frozen switch and sends no frozen option: %s" % str(menu.options()))
	_free(ctx)
	return _result(m)


## Mutation: any of these changes that leaves the confirm (or a shown block) in place fails its line; reset that keeps
## the confirm fails the last lines. A tab switch that keeps Yes live fails the tab line.
static func _t_resets() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var rec: Dictionary = ctx["rec"]
	var m: Array = []
	_toggle(menu, _CELL_FROZEN)
	var changes: Array = [
		["full pack", func() -> void: _toggle(menu, _CELL_FULL)],
		["swap used", func() -> void: _toggle(menu, _CELL_SWAP)],
		["standing", func() -> void: _step(menu, _CELL_STANDING, "Plus")],
		["scenario event_now", func() -> void: _scenario(menu, 1).pressed.emit()],
		["scenario arm", func() -> void: _scenario(menu, 2).pressed.emit()],
		["tab", func() -> void: _press(menu, "TabPath")],
		["check", func() -> void: _press(menu, "SceneCheckButton")],
		["frozen", func() -> void: _toggle(menu, _CELL_FROZEN)],
	]
	for change_v in changes:
		var change: Array = change_v
		_to_confirm(menu)
		(change[1] as Callable).call()
		_press(menu, "YesButton")
		if (rec["apply"] as Array).size() != 0:
			m.append("%s then Yes emitted an apply" % change[0])
		if _button(menu, "YesButton").visible or _text(menu, "StatusLabel") != DebugSceneReport.TEXT_IDLE:
			m.append("%s must reset the block to the idle text, got '%s'" % [change[0], _text(menu, "StatusLabel")])
	_to_confirm(menu)
	menu.reset()
	_press(menu, "YesButton")
	if (rec["apply"] as Array).size() != 0 or _text(menu, "StatusLabel") != DebugSceneReport.TEXT_IDLE:
		m.append("reset (a closed or reopened panel) must drop the confirm")
	_to_confirm(menu)
	menu.show_place("combat")
	menu.show_place("path")
	_press(menu, "YesButton")
	if (rec["apply"] as Array).size() != 0 or _text(menu, "StatusLabel") != DebugSceneReport.TEXT_IDLE:
		m.append("show_place (AppRoot calls it on open) must drop the confirm")
	_free(ctx)
	return _result(m)


## Mutation: a block state shown with the wrong text, Apply left enabled after a failed check or a denial, a hidden setup
## list or command row, or a missing freeze warning each fail one line.
static func _t_blocks() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var m: Array = []
	_answer(menu, _ok_block())
	if _text(menu, "StatusLabel") != DebugSceneReport.TEXT_OK or _button(menu, "ApplyButton").disabled or not _button(menu, "ApplyButton").visible:
		m.append("a passing check shows the ok text and an enabled Apply")
	if not _text(menu, "SetupLabel").begins_with(DebugSceneMenu.TEXT_SETUP_PREFIX + "Scare Kofi.") or not (menu.get_node("%SetupLabel") as Control).visible:
		m.append("the setup list must show: '%s'" % _text(menu, "SetupLabel"))
	var want: Array = ["emotion set e2 fear 95", "emotion set e2 morale 0", _RUN_CMD]
	for i in DebugSceneMenu.COMMAND_SLOTS:
		var row := _run_row(menu, i)
		if row.visible != (i < want.size()) or (i < want.size() and (row.get_node("Text") as Label).text != want[i]):
			m.append("command row %d: visible %s" % [i, str(row.visible)])
	var failed := DebugSceneReport.block_of("check", { "kind": "report", "report": { "scene": "event_now", "ok": false,
		"errors": ["Needs the path view."], "keys": [], "setup": [] }, "frozen_not_reached": {} })
	_answer(menu, failed)
	if _text(menu, "StatusLabel") != DebugSceneReport.TEXT_FAILED or _text(menu, "ErrorsLabel") != "ERROR: Needs the path view." or not _button(menu, "ApplyButton").disabled:
		m.append("a failed check shows the error line and disables Apply: '%s' '%s'" % [_text(menu, "StatusLabel"), _text(menu, "ErrorsLabel")])
	if _run_row(menu, 0).visible:
		m.append("a failed check with no commands shows no command row")
	_answer(menu, DebugSceneReport.block_of("apply", { "kind": "denied", "report": { "reason_key": "not_opened" }, "frozen_not_reached": {} }))
	if _text(menu, "StatusLabel") != "Refused: not_opened." or not _button(menu, "ApplyButton").disabled:
		m.append("a denial shows its reason and disables Apply: '%s'" % _text(menu, "StatusLabel"))
	_to_confirm(menu)
	_press(menu, "YesButton")
	menu.show_apply_block(_apply_block("event_now", true))
	if _text(menu, "StatusLabel") != DebugSceneReport.TEXT_APPLIED_EVENT_NOW or not _button(menu, "ApplyButton").disabled:
		m.append("an applied event_now shows the done text and disables Apply: '%s'" % _text(menu, "StatusLabel"))
	_to_confirm(menu)
	_press(menu, "YesButton")
	menu.show_apply_block(_apply_block("event_now", false))
	if _text(menu, "StatusLabel") != DebugSceneReport.TEXT_REFUSED:
		m.append("a refused apply shows the refused text: '%s'" % _text(menu, "StatusLabel"))
	menu.show_apply_block(_apply_block("arm", true, { "chooser": "e2", "standing": 3 }))
	if _text(menu, "StatusLabel") != DebugSceneReport.TEXT_APPLIED_ARM or _text(menu, "FreezeLabel") != DebugSceneReport.TEXT_FREEZE_WARNING \
			or not (menu.get_node("%FreezeLabel") as Control).visible:
		m.append("an armed apply shows the armed text and the freeze warning")
	_free(ctx)
	return _result(m)


## The text of one function: from its signature to the next `func` line. "" when the signature is missing.
static func _body_of(src: String, signature: String) -> String:
	var start := src.find(signature)
	if start < 0:
		return ""
	var end := src.find("\nfunc ", start + 1)
	return src.substr(start, (end - start) if end >= 0 else -1)


## Mutation: removing `apply_build(OS.is_debug_build())` from the menu's `_ready` fails the scan (the mount here does not
## call apply_build itself); an apply_build that ignores its argument fails the hidden case; a DBG button not set from the
## build kind fails the AppRoot scan.
static func _t_release() -> Dictionary:
	var m: Array = []
	var ready_body := _body_of(FileAccess.get_file_as_string(_MENU_FILES[0]), "func _ready()")
	if not ready_body.contains("\tapply_build(OS.is_debug_build())"):
		m.append("the menu's _ready must call apply_build(OS.is_debug_build())")
	if not FileAccess.get_file_as_string(_APP).contains("debug_toggle.visible = OS.is_debug_build()"):
		m.append("AppRoot must set the DBG button from OS.is_debug_build()")
	var ctx := _mount(false)
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	if menu.visible != OS.is_debug_build():
		m.append("after _ready alone the menu must follow the build kind")
	menu.apply_build(false)
	if menu.visible:
		m.append("the menu must be hidden in a release build")
	menu.apply_build(true)
	if not menu.visible:
		m.append("the menu must show in a debug build")
	_free(ctx)
	return _result(m)


## The release gate of the whole debug console. Mutation: removing `debug_allowed` from `_on_debug_command` or from
## `_set_debug_overlay_open`, or moving it after the first effect, fails the order lines; a debug_allowed that returns true
## in a release build fails the pure line; an F1 or DBG path that writes the overlay itself fails the writer lines.
static func _t_release_gate() -> Dictionary:
	var m: Array = []
	var app: GDScript = load(_APP)
	if app.debug_allowed(false) or not app.debug_allowed(true):
		m.append("debug_allowed must follow the build kind")
	var src := FileAccess.get_file_as_string(_APP)
	var console := _body_of(src, "func _on_debug_command(")
	var gate := console.find("debug_allowed(OS.is_debug_build())")
	var first_effect := console.length()
	for effect in ["_log_debug_cmd_in(", "_run_", "runtime.", "logger."]:
		var at := console.find(effect)
		if at >= 0:
			first_effect = mini(first_effect, at)
	if console == "" or gate < 0 or gate > first_effect:
		m.append("_on_debug_command must check debug_allowed before any command runs (gate %d, first effect %d)" % [gate, first_effect])
	var overlay := _body_of(src, "func _set_debug_overlay_open(")
	var overlay_gate := overlay.find("debug_allowed(OS.is_debug_build())")
	if overlay == "" or overlay_gate < 0 or overlay_gate > overlay.find("debug_overlay.visible =") or overlay_gate > overlay.find("show_place("):
		m.append("_set_debug_overlay_open must check debug_allowed before it shows the overlay or opens a place")
	var toggle := _body_of(src, "func _toggle_debug_overlay(")
	if not toggle.contains("_set_debug_overlay_open(") or toggle.contains("debug_overlay.visible ="):
		m.append("_toggle_debug_overlay must go through _set_debug_overlay_open")
	var input := _body_of(src, "func _unhandled_input(")
	if not input.contains("_toggle_debug_overlay()") or input.replace("_toggle_debug_overlay", "").contains("debug_overlay"):
		m.append("the F1 key must go through _toggle_debug_overlay and touch no overlay itself")
	return _result(m)


## The compact rules replace the 48 px rules (Jeff: debug needs no accessibility sizes). Mutation: a button under 24 px
## high (a click is hard) or over 32 px (the panel grows again), a gap over 8, a wrapped label with no authored width, a
## missing look in the embedded theme, a DBG button that is not 40x40 in the bottom right corner, or a panel whose bottom
## is not above the DBG button each fail one line.
static func _t_layout() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var m: Array = []
	var buttons := menu.find_children("*", "Button", true, false)
	if buttons.size() != 3 + DebugSceneMenu.SCENARIO_SLOTS + 3 * DebugSceneMenu.OPTION_SLOTS + 4 + DebugSceneMenu.COMMAND_SLOTS:
		m.append("expected the tab, scenario, option, action and run buttons, found %d" % buttons.size())
	for b_v in buttons:
		var b := b_v as Button
		if b.custom_minimum_size.y < _MIN_ROW or b.custom_minimum_size.y > _MAX_ROW:
			m.append("%s is %s high; wanted %d to %d" % [b.name, str(b.custom_minimum_size.y), int(_MIN_ROW), int(_MAX_ROW)])
		if b.name in ["Minus", "Plus", "Run"] and b.custom_minimum_size.x < _MIN_ROW:
			m.append("%s is under %d wide" % [b.name, int(_MIN_ROW)])
		if not (b.theme_type_variation in [DebugSceneMenu.VARIATION_ON, DebugSceneMenu.VARIATION_OFF]):
			m.append("%s uses variation '%s'" % [b.name, b.theme_type_variation])
	for variation in [DebugSceneMenu.VARIATION_ON, DebugSceneMenu.VARIATION_OFF]:
		if not menu.theme.has_stylebox("normal", variation):
			m.append("the menu theme has no %s" % variation)
	for box_v in menu.find_children("*", "BoxContainer", true, false):
		var box := box_v as BoxContainer
		if box.get_theme_constant("separation") > _MAX_GAP:
			m.append("%s has a gap over %d" % [box.name, _MAX_GAP])
	for label_v in menu.find_children("*", "Label", true, false):
		var label := label_v as Label
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF and label.custom_minimum_size.x < 200.0:
			m.append("%s wraps with no authored width" % label.name)
	_free(ctx)
	var app_text := FileAccess.get_file_as_string(_APP_SCENE)
	var toggle := _node_block(app_text, "DebugToggle")
	if not toggle.contains("custom_minimum_size = Vector2(40, 40)") or not toggle.contains("anchor_left = 1.0") or not toggle.contains("anchor_top = 1.0") \
			or not toggle.contains("offset_right = -16.0") or not toggle.contains("offset_bottom = -16.0") or not toggle.contains("offset_left = -56.0"):
		m.append("the DBG button must be 40x40, 16 from the bottom right corner: %s" % toggle)
	var panel := _node_block(app_text, "DebugPanel")
	if not panel.contains("anchor_left = 1.0") or not panel.contains("anchor_right = 1.0") or not panel.contains("offset_left = -560.0") or panel.contains("966"):
		m.append("the debug panel must hang from the right edge, 560 wide: %s" % panel)
	if not panel.contains("offset_bottom = -64.0"):
		m.append("the panel must end 64 above the bottom (16 + 40 DBG + 8) so it never sits under the DBG button: %s" % panel)
	return _result(m)


## The text of one node block of a .tscn: from its [node name="..."] line to the next [node line.
static func _node_block(tscn: String, node_name: String) -> String:
	var start := tscn.find('[node name="%s"' % node_name)
	if start < 0:
		return ""
	var end := tscn.find("\n[node", start + 1)
	return tscn.substr(start, (end - start) if end >= 0 else -1)


## Mutation: dispatch, a runtime or save reach, or node building in a menu file fails the scan; a second writer of the
## overlay's visibility, a lost signal connection, an open that does not pick the place from the snapshot type, or a menu
## handler that sends the wrong verb or confirm flag each fail one AppRoot line. (`Color(` is checked in the .gd only: the
## .tscn holds its own look.)
static func _t_source() -> Dictionary:
	var m: Array = []
	for path in _MENU_FILES:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var t := line.strip_edges()
			if t.begins_with("#"):
				continue
			var words: Array = ["dispatch", "FlowContext", "Node.new", "add_child", "StyleBoxFlat.new", "save_data", "runtime"]
			if path.ends_with(".gd"):
				words.append("Color(")
			for word in words:
				if t.contains(str(word)):
					m.append("%s holds '%s': %s" % [path, word, t])
	var app := FileAccess.get_file_as_string(_APP)
	var writers := 0
	for writer in ["debug_overlay.visible =", "debug_overlay.show(", "debug_overlay.hide(", "debug_overlay.set_visible("]:
		writers += app.count(writer)
	if writers != 1:
		m.append("the overlay must open and close through one function, found %d writers" % writers)
	for handler in ["func _on_scene_check_requested(", "func _on_scene_apply_requested("]:
		var handler_body := _body_of(app, handler)
		if handler_body == "" or handler_body.contains("runtime.") or handler_body.contains("dispatch("):
			m.append("%s must send only through _dispatch_pickup_scene" % handler)
	for need in ["debug_scene_menu.scene_check_requested.connect(_on_scene_check_requested)", "debug_scene_menu.scene_apply_requested.connect(_on_scene_apply_requested)",
			"debug_scene_menu.command_run_requested.connect(_on_debug_command)", "debug_toggle.pressed.connect(_toggle_debug_overlay)",
			"debug_scene_menu.show_place(DebugScenarios.place_of_snapshot_type(",
			'_dispatch_pickup_scene("check", scene, options, false)', '_dispatch_pickup_scene("apply", scene, options, true)']:
		if not app.contains(need):
			m.append("AppRoot lacks: %s" % need)
	if app.count("_dispatch_pickup_scene(") != 4:
		m.append("expected the helper defined once and called by the console and the two menu handlers, found %d" % app.count("_dispatch_pickup_scene("))
	return _result(m)


## Mutation: tabs that show the same rows (a place ignored), a scenario row that does not change the command rows, or a
## commands record that still shows Check, Apply or the status each fail one line. The texts come from DebugScenarios.
static func _t_two_records() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var m: Array = []
	var shown: Dictionary = {}
	for place in DebugScenarios.PLACES:
		var tab := _button(menu, "Tab" + str(place).capitalize())
		tab.pressed.emit()
		var records := DebugScenarios.for_place(place)
		if not tab.button_pressed:
			m.append("tab %s is not marked after its press" % place)
		for i in DebugSceneMenu.SCENARIO_SLOTS:
			var row := _scenario(menu, i + 1)
			if row.visible != (i < records.size()) or (row.visible and row.text != str((records[i] as Dictionary)["label"])):
				m.append("%s row %d does not match its record" % [place, i + 1])
		shown[place] = _scenario(menu, 1).text
	if shown["sanctum"] == shown["combat"] or shown["sanctum"] == shown["path"]:
		m.append("two places show the same first row: %s" % str(shown))
	_press(menu, "TabSanctum")
	var first := DebugScenarios.for_place("sanctum")[0] as Dictionary
	var second := DebugScenarios.for_place("sanctum")[1] as Dictionary
	for rec_v in [first, second]:
		var rec: Dictionary = rec_v
		_scenario(menu, 1 if rec == first else 2).pressed.emit()
		var cmds: Array = rec["commands"]
		for i in DebugSceneMenu.COMMAND_SLOTS:
			var row := _run_row(menu, i)
			if row.visible != (i < cmds.size()) or (i < cmds.size() and (row.get_node("Text") as Label).text != str(cmds[i])):
				m.append("%s: command row %d does not show its command" % [rec["id"], i])
		if _button(menu, "SceneCheckButton").visible or _button(menu, "ApplyButton").visible or _button(menu, "YesButton").visible \
				or (menu.get_node("%ActionRow") as Control).visible or (menu.get_node("%StatusLabel") as Control).visible:
			m.append("%s: a commands record must hide Check, Apply, Yes and the status" % rec["id"])
	_press(menu, "TabPath")
	if not _button(menu, "SceneCheckButton").visible or not (menu.get_node("%StatusLabel") as Control).visible:
		m.append("a scene record shows Check and the status")
	_free(ctx)
	return _result(m)


## Mutation: a Run that emits a trimmed, changed or neighbouring string, or that also emits a check or apply, fails;
## so does a command with no Run row. Every shipped commands record is pressed row by row.
static func _t_run_exact() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var rec: Dictionary = ctx["rec"]
	var m: Array = []
	var expected: Array = []
	for place in DebugScenarios.PLACES:
		_press(menu, "Tab" + str(place).capitalize())
		var records := DebugScenarios.for_place(place)
		for r in records.size():
			var record: Dictionary = records[r]
			if str(record["kind"]) != DebugScenarios.KIND_COMMANDS:
				continue
			_scenario(menu, r + 1).pressed.emit()
			var cmds: Array = record["commands"]
			if cmds.size() > DebugSceneMenu.COMMAND_SLOTS:
				m.append("%s has more commands than rows" % record["id"])
			for i in cmds.size():
				_run_button(menu, i).pressed.emit()
				expected.append(str(cmds[i]))
	if str(rec["run"]) != str(expected):
		m.append("Run emitted %s, wanted %s" % [str(rec["run"]), str(expected)])
	if (rec["check"] as Array).size() != 0 or (rec["apply"] as Array).size() != 0:
		m.append("a Run press must not emit a check or an apply: %s" % _count(rec))
	if expected.size() < 8:
		m.append("only %d commands were pressed" % expected.size())
	_free(ctx)
	return _result(m)


## Mutation: any layout code needed for a new record (it would not show), options not read from the record (wrong label,
## range, `requires` or key), or a stepper default ignored fail here. The record is built in this test and never shipped.
static func _t_new_record() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var rec: Dictionary = ctx["rec"]
	var m: Array = []
	var scene_record := { "id": "test_scene", "place": "combat", "label": "Test scene", "kind": "scene", "commands": [],
		"options": [
			{ "key": "big", "label": "Big one", "type": "toggle", "min": 0, "max": 1, "default": false, "requires": "" },
			{ "key": "amount", "label": "Amount", "type": "stepper", "min": 0, "max": 3, "default": 2, "requires": "big" },
		] }
	var commands_record := { "id": "test_commands", "place": "combat", "label": "Test list", "kind": "commands", "options": [],
		"commands": ["seed show", "ase show"] }
	menu.show_place("combat", [scene_record, commands_record])
	if _scenario(menu, 1).text != "Test scene" or _scenario(menu, 2).text != "Test list" or _scenario(menu, 3).visible:
		m.append("the two new records must be the only scenario rows")
	var toggle := _cell(menu, 1)
	var stepper := _cell(menu, 2)
	if (toggle.get_node("Toggle") as Button).text != "Big one: off" or stepper.visible or _cell(menu, 3).visible:
		m.append("the toggle shows by its label; the stepper waits for its `requires`")
	_toggle(menu, 1)
	if not stepper.visible or (stepper.get_node("StepLabel") as Label).text != "Amount" or (stepper.get_node("Value") as Label).text != "2":
		m.append("the stepper shows its label and default after its toggle is on")
	_step(menu, 2, "Plus")
	_step(menu, 2, "Plus")
	if (stepper.get_node("Value") as Label).text != "3" or not (stepper.get_node("Plus") as Button).disabled or str(menu.options()) != str({ "big": true, "amount": 3 }):
		m.append("the stepper stops at its own max 3: %s" % str(menu.options()))
	_press(menu, "SceneCheckButton")
	var checks: Array = rec["check"]
	if checks.size() != 1 or str((checks[0] as Array)[0]) != "test_scene" or str((checks[0] as Array)[1]) != str({ "big": true, "amount": 3 }):
		m.append("Check must send the new record's id and options: %s" % str(checks))
	_scenario(menu, 2).pressed.emit()
	_run_button(menu, 1).pressed.emit()
	if str(rec["run"]) != str(["ase show"]) or _cell(menu, 1).visible:
		m.append("the new commands record must give its Run rows and no option cells: %s" % str(rec["run"]))
	_free(ctx)
	return _result(m)


## Mutation: a row, gap or label that grows (a 48 px minimum back, a larger font, a gap over 4) pushes the content over
## 460 and fails. Four tall pickup states are measured: event_now with all four options in confirm and after an apply with
## the freeze warning, each once with made-up rows and once with the rows of a real PickupDebug check (all four options on).
static func _t_fit() -> Dictionary:
	var ctx := _mount()
	if ctx.is_empty():
		return { "ok": false, "error": "no UISnapshotRenderer host" }
	var menu: DebugSceneMenu = ctx["menu"]
	var m: Array = []
	menu.size = Vector2(560, 100)
	_toggle(menu, _CELL_FULL)
	_toggle(menu, _CELL_SWAP)
	_toggle(menu, _CELL_FROZEN)
	_step(menu, _CELL_STANDING, "Plus")
	_step(menu, _CELL_STANDING, "Plus")
	var frozen := { "chooser": "e2", "standing": 3 }
	var heights: Array = []
	_to_confirm(menu)
	heights.append(_content_height(menu))
	menu.show_apply_block(_apply_block("event_now", true, frozen))
	heights.append(_content_height(menu))
	var real := PickupDebugTests._ctx(2, 4)
	var rep := PickupDebugTests._check(real, "event_now", { "ids": ["ph_weapon_a", "ph_charm_a"], "count": 2, "chooser_standing": 3,
		"held": ["ph_relic_a"], "swap_used": true, "frozen": true })
	var real_block := DebugSceneReport.block_of("check", { "kind": "report", "report": rep, "frozen_not_reached": {} })
	if str(real_block["state"]) != "ok":
		m.append("the real check did not pass: %s" % str(real_block))
	else:
		_answer(menu, real_block)
		_press(menu, "ApplyButton")
		heights.append(_content_height(menu))
		var done: Dictionary = rep.duplicate(true)
		done.merge({ "applied": true, "confirmed": true }, true)
		menu.show_apply_block(DebugSceneReport.block_of("apply", { "kind": "report", "report": done, "frozen_not_reached": frozen }))
		heights.append(_content_height(menu))
	if heights.size() != 4 and m.is_empty():
		m.append("expected four measures, got %d" % heights.size())
	for h in heights:
		if float(h) > _FIT_HEIGHT:
			m.append("the pickup scene needs %d high; at most %d" % [int(h), int(_FIT_HEIGHT)])
		if float(h) < 120.0:
			m.append("the measure looks wrong (%d high)" % int(h))
	_free(ctx)
	return _result(m)
