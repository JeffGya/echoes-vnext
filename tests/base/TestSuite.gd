class_name TestSuite
extends RefCounted
## Base for test suites. A test is a method `t_<name>` that ends with `return done()`.
## The suite registers them all: `TestSuite.add(runner, "suite", MySuite)`.
## A test that stops on a script error never reaches done(), so the runner fails it.

var errs: Array[String] = []
var _owned: Array[Node] = []


static func add(runner: CoreTestRunner, suite: String, script: GDScript) -> void:
	for method: Dictionary in script.get_script_method_list():
		var method_name := str(method["name"])
		if method_name.begins_with("t_"):
			runner.register_test("%s/%s" % [suite, method_name.substr(2)], Callable(TestSuite, "_run").bind(script, method_name))


static func _run(script: GDScript, method: String) -> Dictionary:
	var suite: TestSuite = script.new()
	var out: Variant = suite.call(method)
	for node: Node in suite._owned:
		if is_instance_valid(node):
			node.free()
	if out is Dictionary:
		return out
	return { "ok": false, "error": "stopped before done(): " + "; ".join(suite.errs) }


# ---- Checks ----

## The failure is added first: comparing two types that cannot be compared is a script error, which
## stops only this function. The message then stays, and the test fails.
func eq(label: String, got: Variant, want: Variant) -> void:
	errs.append("%s: got %s, want %s" % [label, str(got), str(want)])
	if got == want:
		errs.pop_back()


func yes(label: String, condition: bool) -> void:
	if not condition:
		errs.append(label)


func done() -> Dictionary:
	return { "ok": errs.is_empty(), "error": "; ".join(errs) }


# ---- Runtime fixtures ----

## A booted FlowRuntime with logging off and a fresh save file of its own.
func runtime(tag: String) -> FlowRuntime:
	var logger := StructuredLogger.new()
	logger.set_level("off")
	var rt := FlowRuntime.new(logger, ConfigService.new(), TestSaveHarness.fresh_save_path(tag + ".json", tag))
	rt.boot()
	return rt


# ---- Screen fixtures ----

## Frees the node after the test.
func own(node: Node) -> Node:
	_owned.append(node)
	return node


## The node that screen tests mount under.
static func ui_host() -> Node:
	return (Engine.get_main_loop() as SceneTree).current_scene.get_node("UISnapshotRenderer")


## The scene inside its own SubViewport of the given size. Freed after the test.
func mount(scene: PackedScene, size := Vector2i(1280, 720)) -> Control:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ui_host().add_child(own(viewport))
	var screen := scene.instantiate() as Control
	viewport.add_child(screen)
	return screen


static func node(root: Node, node_name: String) -> Node:
	return root.find_child(node_name, true, false)


static func text_of(root: Node, node_name: String) -> String:
	return str(node(root, node_name).get("text"))


static func press(root: Node, node_name: String) -> void:
	(node(root, node_name) as BaseButton).pressed.emit()
