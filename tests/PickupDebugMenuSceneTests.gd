# res://tests/PickupDebugMenuSceneTests.gd
# The release gates of the F1 debug menu, the debug console and the debug overlay.

class_name PickupDebugMenuSceneTests
extends RefCounted


const _SCENE := "res://ui/components/DebugSceneMenu.tscn"


const _MENU_FILES: Array = ["res://ui/components/DebugSceneMenu.gd", "res://ui/components/DebugSceneMenu.tscn"]


const _APP := "res://ui/AppRoot.gd"


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("pickup_ui/debug_menu_scene_hidden_outside_debug_builds", Callable(PickupDebugMenuSceneTests, "_t_release"))
	runner.register_test("pickup_ui/debug_console_and_overlay_are_gated_for_release_builds", Callable(PickupDebugMenuSceneTests, "_t_release_gate"))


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


static func _free(ctx: Dictionary) -> void:
	(ctx["host"] as Control).free()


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
