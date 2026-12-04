# res://tests/ReserveUnwiredTests.gd
# V2-WEAVE-003 step 4: advance_reserve_loose is dormant (D-12). No production file may call it.
# The step 4b debug controller is the one allowed caller (TEMPORARY); SANCTUM-004 adds one call from its pulse;
# whoever does that adds the file to ALLOWED_CALLERS in the same change.
#
# The scan covers core/, ui/ and tools/. A CODE line (text before a trailing comment) that holds the
# fragment "reserve_loose" is a hit, so a plain call, a multi-line call, a Callable(..., "name") and a
# string-built name ("advance_" + "reserve_loose") all fail. A comment line and the definition line are allowed.
# Mutation: add such a call to any .gd file under those roots that is not in ALLOWED_CALLERS; no_production_caller
# fails. The self-tests prove the scanner on synthetic sources.

class_name ReserveUnwiredTests
extends RefCounted

const FRAGMENT := "reserve_loose"
const DEFINITION_PREFIX := "static func advance_reserve_loose"
const SCAN_ROOTS: Array = ["res://core", "res://ui", "res://tools"]
const ALLOWED_CALLERS: Array = ["res://core/runtime/controllers/DebugController.gd"]


static func register(runner: CoreTestRunner) -> void:
	runner.register_test("reserve_unwired/no_production_caller", Callable(ReserveUnwiredTests, "_t_no_production_caller"))
	runner.register_test("reserve_unwired/scanner_finds_calls", Callable(ReserveUnwiredTests, "_t_scanner_finds_calls"))
	runner.register_test("reserve_unwired/scanner_allows_comments_and_definition", Callable(ReserveUnwiredTests, "_t_scanner_allows_comments_and_definition"))
	runner.register_test("reserve_unwired/scanner_reports_tools_and_honours_allow_list", Callable(ReserveUnwiredTests, "_t_scanner_tools_and_allow_list"))


## The part of a line before a trailing comment; a "#" inside a string literal does not start a comment.
static func _code_part(line: String) -> String:
	var quote := ""
	for i in line.length():
		var c := line[i]
		if quote != "":
			if c == quote and (i == 0 or line[i - 1] != "\\"):
				quote = ""
		elif c == "\"" or c == "'":
			quote = c
		elif c == "#":
			return line.substr(0, i)
	return line


## "path:line" for every hit in `text`. A path in `allowed` has none.
static func _hits(path: String, text: String, allowed: Array) -> Array:
	var out: Array = []
	if allowed.has(path):
		return out
	var lines := text.split("\n")
	for i in lines.size():
		var code := _code_part(lines[i]).strip_edges()
		if code.contains(FRAGMENT) and not code.begins_with(DEFINITION_PREFIX):
			out.append("%s:%d" % [path, i + 1])
	return out


static func _collect(dir_path: String, out: Array) -> void:
	for sub in DirAccess.get_directories_at(dir_path):
		if not sub.begins_with("."):
			_collect(dir_path.path_join(sub), out)
	for f in DirAccess.get_files_at(dir_path):
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))


static func _t_no_production_caller() -> Dictionary:
	var paths: Array = []
	for root: String in SCAN_ROOTS:
		_collect(root, paths)
	var found: Array = []
	for p: String in paths:
		found.append_array(_hits(p, FileAccess.get_file_as_string(p), ALLOWED_CALLERS))
	return { "ok": found.is_empty(), "error": "production caller of advance_reserve_loose: %s" % ", ".join(found) }


static func _t_scanner_finds_calls() -> Dictionary:
	var m: Array = []
	var cases := {
		"plain call": "func f():\n\tThreadService.advance_reserve_loose(s, \"t\", c, 1, l)\n",
		"call with a trailing comment": "func f():\n\tThreadService.advance_reserve_loose(s, \"t\", c, 1, l) # tick\n",
		"multi-line call": "func f():\n\tThreadService.advance_reserve_loose(\n\t\ts, \"t\", c, 1, l)\n",
		"string-built name": "func f():\n\tcall(\"advance_\" + \"reserve_loose\")\n",
		"Callable with the name": "func f():\n\tvar c := Callable(ThreadService, \"advance_reserve_loose\")\n",
	}
	for label in cases.keys():
		var hits := _hits("res://core/x.gd", cases[label], [])
		if hits.is_empty():
			m.append("not found: " + label)
	if _hits("res://core/x.gd", cases["multi-line call"], []) != ["res://core/x.gd:2"]:
		m.append("multi-line call: wrong line %s" % str(_hits("res://core/x.gd", cases["multi-line call"], [])))
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _t_scanner_allows_comments_and_definition() -> Dictionary:
	var m: Array = []
	var text := "## advance_reserve_loose is dormant\n# advance_reserve_loose again\nstatic func advance_reserve_loose(a, b):\n\tpass\nfunc g():\n\tfoo() # advance_reserve_loose is not called here\n\tvar s := \"# not a comment\"\n"
	if not _hits("res://core/x.gd", text, []).is_empty():
		m.append("a comment or the definition counted: %s" % str(_hits("res://core/x.gd", text, [])))
	if _hits("res://core/x.gd", "var s := \"#\"; ThreadService.advance_reserve_loose(a)\n", []).is_empty():
		m.append("a '#' inside a string hid a call")
	return { "ok": m.is_empty(), "error": "; ".join(m) }


static func _t_scanner_tools_and_allow_list() -> Dictionary:
	var m: Array = []
	var call := "func f():\n\tThreadService.advance_reserve_loose(s, \"t\", c, 1, l)\n"
	if _hits("res://tools/Probe.gd", call, []).is_empty():
		m.append("a tools/ call was not reported")
	if not SCAN_ROOTS.has("res://tools"):
		m.append("tools/ is not scanned")
	if not _hits("res://core/x.gd", call, ["res://core/x.gd"]).is_empty():
		m.append("the allow list is ignored")
	if ALLOWED_CALLERS != ["res://core/runtime/controllers/DebugController.gd"]:
		m.append("ALLOWED_CALLERS must be exactly the debug controller until SANCTUM-004 adds its caller")
	return { "ok": m.is_empty(), "error": "; ".join(m) }
