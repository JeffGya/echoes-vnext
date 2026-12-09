class_name StageAmbushHandoff
extends RefCounted
## When the stage screen engages an ambush itself (D-97, D-98). Pure: reads a snapshot, owns no state.

const ENGAGE_SLOT := "cta.engage_situation"


## The pending situation id when the screen must engage it, else "". True only for a pending ambush that is not passed.
## After a retreat or a standoff the ambush is passed and gets the normal Enter or Pass popup.
static func ambush_id(data: Dictionary, actions: Dictionary) -> String:
	var pending_v: Variant = data.get("situation_pending", {})
	var pending: Dictionary = pending_v if pending_v is Dictionary else {}
	var pending_id := str(pending.get("situation_id", ""))
	var engage_v: Variant = actions.get(ENGAGE_SLOT, {})
	if pending_id.is_empty() or not engage_v is Dictionary or (engage_v as Dictionary).is_empty():
		return ""
	var sits_v: Variant = data.get("situations", [])
	for sit_v in (sits_v if sits_v is Array else []):
		var sit: Dictionary = sit_v if sit_v is Dictionary else {}
		if str(sit.get("id", "")) == pending_id:
			return pending_id if bool(sit.get("ambush", false)) and not bool(sit.get("passed", false)) else ""
	return ""


static func should_auto_engage(data: Dictionary, actions: Dictionary) -> bool:
	return not ambush_id(data, actions).is_empty()


## One engage dispatch per pending situation id: the engage service has no pending check of its own.
static func is_claimable(latched_id: String, pending_id: String) -> bool:
	return not pending_id.is_empty() and pending_id != latched_id
