class_name ResolveItemBlocks
extends RefCounted

## The Resolve item row: one merged `{ kept, lost }` pair for every card (D-97 c). Pure: reads a snapshot
## `data`, changes nothing, passes the rows through unchanged. `{}` means no row.
## `data.items` already holds this event's taken finds, so `pickup_result.taken` is read only without it.
## `pickup_result.dropped` is skipped when core marks it `of_event`: that find is already in `left`.


static func blocks(data: Dictionary) -> Dictionary:
	var kept: Array = []
	var lost: Array = []
	var items_v: Variant = data.get("items", null)
	if items_v is Dictionary:
		kept.append_array(_rows(items_v.get("kept", [])))
		lost.append_array(_rows(items_v.get("lost", [])))
	else:
		lost.append_array(_packs_lost_rows(data))
	var result_v: Variant = data.get("pickup_result", null)
	if result_v is Dictionary:
		var result: Dictionary = result_v
		if not items_v is Dictionary:
			kept.append_array(_rows(result.get("taken", [])))
		lost.append_array(_rows(result.get("left", [])))
		lost.append_array(_rows(result.get("lost", [])))
		var dropped_v: Variant = result.get("dropped", null)
		if dropped_v is Dictionary and not (dropped_v as Dictionary).is_empty() \
				and not bool((dropped_v as Dictionary).get("of_event", false)):
			lost.append(dropped_v)
	if kept.is_empty() and lost.is_empty():
		return {}
	return { "kept": kept, "lost": lost }


static func _rows(value: Variant) -> Array:
	return value if value is Array else []


static func _packs_lost_rows(data: Dictionary) -> Array:
	var rows_v: Variant = data.get("reward_breakdown", [])
	if not rows_v is Array:
		return []
	for row_v in (rows_v as Array):
		if row_v is Dictionary and str((row_v as Dictionary).get("cause", "")) == "packs_lost":
			var params_v: Variant = (row_v as Dictionary).get("params", {})
			return _rows((params_v as Dictionary).get("items", [])) if params_v is Dictionary else []
	return []
