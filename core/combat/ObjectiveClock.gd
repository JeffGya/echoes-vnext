## ObjectiveClock
## Pure static. In a shrine rite, PROTECT and RECOVER the rite, the guard count, the hold count and the
## later arrivals start in the round in which an Echo first stands next to the object. The rounds of the
## schedules count from that round, which is round 1. objective_params.walk_gate turns the rule on;
## without it the clock is the round counter.

class_name ObjectiveClock
extends RefCounted

const REACHED_KEY := "object_reached_round"


## The schedule round of the fight round `round_no`; 0 while nobody has reached the object.
static func at(combat_state: Dictionary, round_no: int) -> int:
	if not bool(combat_state.get("objective_params", {}).get("walk_gate", false)):
		return round_no
	var reached: int = int(combat_state.get(REACHED_KEY, 0))
	return 0 if reached <= 0 else maxi(0, round_no - reached + 1)


## Writes the start round once: a living party Echo is next to the living object.
static func note(ectx: EncounterContext) -> void:
	var state: Dictionary = ectx.combat_state
	if not bool(state.get("objective_params", {}).get("walk_gate", false)) or int(state.get(REACHED_KEY, 0)) > 0:
		return
	for object: Dictionary in ectx.actors:
		if bool(object.get("is_structure", false)) and not bool(object.get("is_dead", false)):
			if int(CombatRoundSpawnService.objective_contact(ectx.actors, object["grid_pos"], true)["echoes"]) > 0:
				state[REACHED_KEY] = maxi(1, int(state.get("round_counter", 0)))
			return
