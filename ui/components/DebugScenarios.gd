class_name DebugScenarios
extends RefCounted

## The data of the F1 debug menu (V2-ITEM-001b U11a). Pure: static functions, no node, no dispatch.
## One record per scenario; the menu draws any record, so a new scenario is one new record here.
##   { id, place, label, kind, options: [option], commands: [String] }
##   kind "scene":    Check and Apply through AppRoot, two-press confirm.
##   kind "commands": one Run row per console command string; each command must need no typed argument.
##   option: { key, label, type: "toggle"|"stepper", min, max, default, requires }
##     `requires` is "" or the key of a toggle that must be on for this option to show and to be sent.
## All labels are PROPOSAL (Jeff): he edits the lists.

const PLACE_SANCTUM := "sanctum"
const PLACE_PATH := "path"
const PLACE_COMBAT := "combat"
const PLACES: Array = [PLACE_SANCTUM, PLACE_PATH, PLACE_COMBAT]

const KIND_SCENE := "scene"
const KIND_COMMANDS := "commands"

const TYPE_TOGGLE := "toggle"
const TYPE_STEPPER := "stepper"


## The place a snapshot type belongs to. An unknown type gives the path.
static func place_of_snapshot_type(snapshot_type: String) -> String:
	if snapshot_type in [FlowStateIds.SANCTUM, FlowStateIds.SUMMON, FlowStateIds.ECHO_PARTY, FlowStateIds.REALM_SELECT,
			FlowStateIds.VOW_MANAGE, FlowStateIds.WEAVING_RITE]:
		return PLACE_SANCTUM
	if snapshot_type in [FlowStateIds.ENCOUNTER, FlowStateIds.PICKUP, FlowStateIds.KEEPER_TRIAL, FlowStateIds.RESOLVE]:
		return PLACE_COMBAT
	return PLACE_PATH


## The records of one place, in display order. An unknown place gives no record.
static func for_place(place: String) -> Array:
	var out: Array = []
	for rec_v in _all():
		var rec: Dictionary = rec_v
		if str(rec["place"]) == place:
			out.append(rec)
	return out


static func _all() -> Array:
	return [
		_commands("sanctum_summon", PLACE_SANCTUM, "Summon and Ase", ["summon", "summon 3", "ase add 100"]),
		_commands("sanctum_echoes", PLACE_SANCTUM, "Echoes and buildings", ["rankup", "institution unlock all", "force_recruit success", "force_recruit clear"]),
		{
			"id": "event_now", "place": PLACE_PATH, "label": "Pickup event now (from the path)", "kind": KIND_SCENE,
			"options": [_toggle("full_pack", "Full pack"), _toggle("swap_used", "Swap already used"), _toggle("frozen", "Frozen chooser"),
				_stepper("chooser_standing", "Chooser Standing", 1, 9, 1, "frozen")],
			"commands": [],
		},
		{
			"id": "arm", "place": PLACE_PATH, "label": "Arm finds for the next real fight", "kind": KIND_SCENE,
			"options": [_toggle("full_pack", "Full pack"), _toggle("swap_used", "Swap already used")],
			"commands": [],
		},
		_commands("path_realm", PLACE_PATH, "Realm", ["realm show", "realm select realm.01", "realm select realm.02"]),
		# TEMPORARY V2-STAGE-010 (remove with the debug.hazard.* commands, D-94). `hazard place` needs a cell, so it stays console only.
		_commands("path_hazard", PLACE_PATH, "Hazards (stage only)", ["hazard reveal", "hazard reveal all", "hazard trap"]),
		_commands("combat_force", PLACE_COMBAT, "Force a fight (path view only)", ["force_claimant_combat", "spawn_ally", "force_charge_pressure on", "force_charge_pressure off"]),
		_commands("combat_guide", PLACE_COMBAT, "Guide and stop short", ["guide hold", "guide clear", "stopshort", "combat_objective show"]),
	]


static func _commands(id: String, place: String, label: String, commands: Array) -> Dictionary:
	return { "id": id, "place": place, "label": label, "kind": KIND_COMMANDS, "options": [],
		"commands": commands }


static func _toggle(key: String, label: String) -> Dictionary:
	return { "key": key, "label": label, "type": TYPE_TOGGLE, "min": 0, "max": 1, "default": false, "requires": "" }


static func _stepper(key: String, label: String, min_value: int, max_value: int, default_value: int, requires: String) -> Dictionary:
	return { "key": key, "label": label, "type": TYPE_STEPPER, "min": min_value, "max": max_value, "default": default_value, "requires": requires }
