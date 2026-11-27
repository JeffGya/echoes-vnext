class_name DebugSceneReport
extends RefCounted

## What one F1 debug scene block shows (V2-ITEM-001b U11a, D-100). Pure: it turns the result of
## `AppRoot._dispatch_pickup_scene` into a block of plain data. No node, no dispatch.
## Block: { state, status, errors: [String], setup: [String], commands: [{ text, command }], freeze_warning,
## scene, reason_key }. Debug-only texts: they are proposals until Jeff approves them.

const STATE_IDLE := "idle"
const STATE_FAILED := "failed"
const STATE_OK := "ok"
const STATE_CONFIRM := "confirm"
const STATE_APPLIED := "applied"
const STATE_REFUSED := "refused"
const STATE_DENIED := "denied"

const TEXT_IDLE := "Not checked yet. Check changes nothing."
const TEXT_FAILED := "Not ready. Nothing changed."
const TEXT_OK := "Ready. Check changed nothing."
const TEXT_CONFIRM := "This changes the save. Press Yes, apply to go ahead."
const TEXT_APPLIED_EVENT_NOW := "Done. The event is open."
const TEXT_APPLIED_ARM := "Armed. Win a fight to see the event. A reload clears it."
const TEXT_APPLIED_OTHER := "Done."
const TEXT_REFUSED := "Refused. Nothing changed."
const TEXT_DENIED := "Refused: %s."
const TEXT_FREEZE_WARNING := "The chooser did not freeze at fear 95. Try a lower composure Echo."
const ERROR_PREFIX := "ERROR: "
const REASON_GATE := "not_debug_build"
const REASON_UNKNOWN := "see the log"

const SCENE_EVENT_NOW := "event_now"
const SCENE_ARM := "arm"


## The block before any check.
static func idle_block() -> Dictionary:
	return _block(STATE_IDLE, "", "")


## The block of one result. `verb` is "check" or "apply" (what was sent).
static func block_of(verb: String, result: Dictionary) -> Dictionary:
	var kind := str(result.get("kind", ""))
	if kind == "gate":
		return _block(STATE_DENIED, "", REASON_GATE)
	var rep: Dictionary = result.get("report", {})
	if kind != "report":
		return _block(STATE_DENIED, "", str(rep.get("reason_key", REASON_UNKNOWN)))
	var state := STATE_OK if bool(rep.get("ok", false)) else STATE_FAILED
	if verb == "apply" and bool(rep.get("confirmed", false)):
		state = STATE_APPLIED if bool(rep.get("applied", false)) else STATE_REFUSED
	var block := _block(state, str(rep.get("scene", "")), "")
	var errors: Array = []
	for line in rep.get("errors", []):
		errors.append(ERROR_PREFIX + str(line))
	var setup: Array = []
	var rows: Array = rep.get("setup", [])
	for row_v in rows:
		setup.append(str((row_v as Dictionary).get("text", "")))
	block["errors"] = errors
	block["setup"] = setup
	block["commands"] = commands_of(rows)
	var frozen: Dictionary = result.get("frozen_not_reached", {})
	block["freeze_warning"] = TEXT_FREEZE_WARNING if not frozen.is_empty() else ""
	return block


## The same block in another state (the menu moves ok to confirm and back). The status text follows the state.
static func with_state(block: Dictionary, state: String) -> Dictionary:
	var out := block.duplicate(true)
	out["state"] = state
	out["status"] = status_for(state, str(block.get("scene", "")), str(block.get("reason_key", "")))
	return out


static func status_for(state: String, scene: String, reason_key: String) -> String:
	match state:
		STATE_FAILED:
			return TEXT_FAILED
		STATE_OK:
			return TEXT_OK
		STATE_CONFIRM:
			return TEXT_CONFIRM
		STATE_APPLIED:
			return TEXT_APPLIED_EVENT_NOW if scene == SCENE_EVENT_NOW else (TEXT_APPLIED_ARM if scene == SCENE_ARM else TEXT_APPLIED_OTHER)
		STATE_REFUSED:
			return TEXT_REFUSED
		STATE_DENIED:
			return TEXT_DENIED % (reason_key if reason_key != "" else REASON_UNKNOWN)
	return TEXT_IDLE


## One entry per distinct command string, in setup order. `text` is the text of the first row that carries it;
## `command` goes unchanged to the console command path.
static func commands_of(rows: Array) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for row_v in rows:
		var row: Dictionary = row_v
		for c_v in row.get("commands", []):
			var command := str(c_v)
			if command == "" or seen.has(command):
				continue
			seen[command] = true
			out.append({ "text": str(row.get("text", "")), "command": command })
	return out


static func _block(state: String, scene: String, reason_key: String) -> Dictionary:
	return { "state": state, "status": status_for(state, scene, reason_key), "errors": [], "setup": [], "commands": [],
		"freeze_warning": "", "scene": scene, "reason_key": reason_key }
