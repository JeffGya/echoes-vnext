class_name FleeBehaviorModule
extends BehaviorModule

## The live movement service selects an extraction tile before the quarry acts.
var _target: Dictionary


func _init(target: Dictionary) -> void:
	_target = target


func get_module_id() -> String:
	return "flee_behavior"


func select_intent(context: Dictionary) -> Dictionary:
	var position: Dictionary = context.get("actor", {}).get("grid_pos", {})
	if _target.is_empty() or _target == position:
		return {"action_type": "actor.idle", "target_id": "", "priority": 0.0}
	return {
		"action_type": "actor.move",
		"target_pos": _target,
		"target_id": "",
		"priority": 1.0,
	}
