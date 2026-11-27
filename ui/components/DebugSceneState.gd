class_name DebugSceneState
extends RefCounted

## The confirm steps of one F1 debug scene block (V2-ITEM-001b U11a, D-100 e). Pure: it holds a state name and
## returns what to send. Apply is possible only after a passing check, and only `press_yes` returns
## `EMIT_APPLY_CONFIRMED`.
##   idle    --check_result(true)--> ok      idle --check_result(false)--> failed
##   ok      --press_apply--> confirm        confirm --press_yes--> applied (emits)
##   confirm --cancel--> ok
##   any     --option_toggled / check_pressed / reset--> idle

const EMIT_APPLY_CONFIRMED := "apply_confirmed"

## One of the `DebugSceneReport.STATE_*` names: idle, failed, ok, confirm or applied.
var state: String = DebugSceneReport.STATE_IDLE


func reset() -> void:
	state = DebugSceneReport.STATE_IDLE


func option_toggled() -> void:
	state = DebugSceneReport.STATE_IDLE


func check_pressed() -> void:
	state = DebugSceneReport.STATE_IDLE


## The answer of the check that `check_pressed` started. Ignored in any other state.
func check_result(ok: bool) -> void:
	if state == DebugSceneReport.STATE_IDLE:
		state = DebugSceneReport.STATE_OK if ok else DebugSceneReport.STATE_FAILED


## First Apply press: ok moves to confirm. It never sends anything.
func press_apply() -> void:
	if state == DebugSceneReport.STATE_OK:
		state = DebugSceneReport.STATE_CONFIRM


func cancel() -> void:
	if state == DebugSceneReport.STATE_CONFIRM:
		state = DebugSceneReport.STATE_OK


## The Yes press: returns `EMIT_APPLY_CONFIRMED` only from confirm, else "".
func press_yes() -> String:
	if state != DebugSceneReport.STATE_CONFIRM:
		return ""
	state = DebugSceneReport.STATE_APPLIED
	return EMIT_APPLY_CONFIRMED
