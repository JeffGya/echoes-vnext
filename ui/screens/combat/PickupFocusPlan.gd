class_name PickupFocusPlan
extends RefCounted

## Pure keyboard rules of the swap pick in the pickup event (V2-ITEM-001b U8, D-87). Input is `PickupSwapPlan.modes(snapshot).items`.
## The finds are marks and the pack tiles are buttons, and the cursor crosses both, so it is one id list with one order.

const _ORDER: Array = [PickupSwapPlan.MODE_ORIGIN, PickupSwapPlan.MODE_LEGAL, PickupSwapPlan.MODE_TWIN]
const _ROLE := {
	PickupSwapPlan.MODE_ORIGIN: "origin", PickupSwapPlan.MODE_LEGAL: "partner", PickupSwapPlan.MODE_TWIN: "twin",
}


## The ids the keyboard can reach: the origin, the legal partners, then the twins. A dim item is not reachable.
## Inside one group the order of `items` holds (the finds on the field, then the pack).
static func swap_order(items: Dictionary) -> Array:
	var out: Array = []
	for mode: String in _ORDER:
		for id: String in items:
			if str((items[id] as Dictionary).get("mode", "")) == mode:
				out.append(id)
	return out


## The id after `current` in `direction` (1 or -1). The order is a ring. An id that is not in it enters at the first id (forward) or the last (back).
static func step(order: Array, current: String, direction: int) -> String:
	if order.is_empty() or direction == 0:
		return ""
	var at := order.find(current)
	if at < 0:
		return str(order[0] if direction > 0 else order[order.size() - 1])
	return str(order[posmod(at + direction, order.size())])


## The `PickupUiText.pick_label` role of a `PickupSwapPlan` mode, or "" for a dim item (it has no pick role).
static func label_role(mode: String) -> String:
	return str(_ROLE.get(mode, ""))
