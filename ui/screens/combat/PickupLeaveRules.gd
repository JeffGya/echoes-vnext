class_name PickupLeaveRules
extends RefCounted

## The pure rule of the leave prompt (V2-ITEM-001b U9, D-93 c). No node, no state.
## The prompt asks once per event, in `idle`, when the Directive asks (`data.confirm_leave_items`) and the swap is still on offer (`data.swap.offered`).


## `data`: the `data` of a `flow.pickup` snapshot. `asked`: the prompt already showed in this event.
static func needs_prompt(data: Dictionary, asked: bool) -> bool:
	if asked or str(data.get("phase", "")) != "idle":
		return false
	var swap_v: Variant = data.get("swap", {})
	return bool(data.get("confirm_leave_items", false)) and swap_v is Dictionary and bool((swap_v as Dictionary).get("offered", false))
