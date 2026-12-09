extends SceneTree

## V2-STAGE-010 diagnostic: expected hazard count (base + realm bonus) against the count placed.
## NOT a test. Writes only <out_file>. Production balance and realms through ConfigService.
## Run: godot --headless --path <checkout> --script res://tools/StageHazardCountCheck.gd -- <out_file>

const REALMS: Array = ["realm.01", "realm.02"]
const SEEDS: Array = [101, 202, 303]
const COMPLETED: Array = [0, 2, 4, 6]


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("usage: -- <out_file>")
		quit(1)
		return
	var cs := ConfigService.new()
	if not cs.load_balance() or not cs.load_realms():
		push_error("config did not load")
		quit(1)
		return
	var bal: Dictionary = cs.get_balance().get("data", {})
	var realms: Dictionary = (cs.get_realms().get("data", {}) as Dictionary).get("realms", {})
	var stages_cfg: Dictionary = (bal.get("stages", {}) as Dictionary).duplicate(true)
	var hazard_cfg: Dictionary = stages_cfg.get("hazards", {})
	var totals: Dictionary = {}
	for c in COMPLETED:
		totals[c] = { "expected": 0, "placed": 0 }
	var lines: Array = ["seed | realm | stage | completed | expected (base+bonus) | placed | region | walkable"]
	for realm_id in REALMS:
		if not realms.has(realm_id):
			lines.append("skip %s: not in realms.json" % realm_id)
			continue
		var cfg: Dictionary = (realms[realm_id] as Dictionary).duplicate(true)
		var virtue: String = str(cfg.get("virtue", ""))
		for realm_seed in SEEDS:
			for completed in COMPLETED:
				for st in _generate(realm_id, cfg, int(realm_seed), stages_cfg, bal, int(completed)):
					var emap: Dictionary = st["explore_map"]
					var bounds := { "w": int(emap["width"]), "h": int(emap["height"]) }
					var walkable: Dictionary = StageTerrain.walkable_set(emap["terrain"])
					var region: Dictionary = GridService.largest_walkable_region(walkable, bounds)
					var hs: Array = emap.get("hidden_hazards", [])
					var drawn: Dictionary = StageHazardPlacement._draw_count(hazard_cfg, int(realm_seed), int(st["index"]), virtue, int(completed), realm_id == "realm.prologue", region.size())
					var expected: int = int(drawn["base"]) + int(drawn["bonus"])
					lines.append("%d | %s | %d | %d | %d (%d+%d) | %d | %d | %d" % [
						realm_seed, realm_id, int(st["index"]), completed, expected, int(drawn["base"]), int(drawn["bonus"]),
						hs.size(), region.size(), walkable.size()])
					totals[completed]["expected"] += expected
					totals[completed]["placed"] += hs.size()
	for c in COMPLETED:
		lines.append("total completed %d: expected %d, placed %d" % [c, totals[c]["expected"], totals[c]["placed"]])
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % args[0])
		quit(1)
		return
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))
	quit()


## Same call as RealmService.get_or_create into RealmGenerator.generate, with hazards on and stage_count_max stages.
func _generate(realm_id: String, cfg: Dictionary, realm_seed: int, stages_cfg: Dictionary, bal: Dictionary, completed: int) -> Array:
	var explore_cfg := {
		"sit_count_min": int(cfg.get("sit_count_min", 4)), "sit_count_max": int(cfg.get("sit_count_max", 6)),
		"map_width_min": int(cfg.get("map_width_min", 30)), "map_width_max": int(cfg.get("map_width_max", 45)),
		"map_height_min": int(cfg.get("map_height_min", 30)), "map_height_max": int(cfg.get("map_height_max", 40)),
	}
	if cfg.get("objective_pool", null) is Array:
		explore_cfg["objective_pool"] = cfg["objective_pool"]
	var contact: Dictionary = (bal.get("contact", {}) as Dictionary).duplicate(true)
	contact["realm_id"] = realm_id
	contact["realm_virtue"] = str(cfg.get("virtue", ""))
	return RealmGenerator.generate(
		realm_seed, int(cfg.get("stage_count_max", 3)), int(cfg.get("obj_count_min", 1)), int(cfg.get("obj_count_max", 2)),
		explore_cfg, stages_cfg, contact, cfg, completed)
