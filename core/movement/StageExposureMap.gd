extends RefCounted
## Exposure maps for the stage route (V2-DIRECTIVE-002 design 3b). Pure and static.
## Cell key "col,row" -> exposure 0..1. Three separate maps:
##   build            known hostile situations (revealed, unresolved, not passed). Feeds price AND pause.
##   hazard_exposure  known typed hazards: full peak on the tile, half on the ring. Price only.
##   bridge_exposure  a flat value on every bridge tile cell. Price only.
## `price_map` max-merges them for the route price. The pause map is `build` alone.

const AdapterScript := preload("res://core/movement/StagePartyMovementAdapter.gd")
const StageTerrainScript := preload("res://core/realms/StageTerrain.gd")

## Category token in `data.stages.situation_category`, not a Directive id.
const HOSTILE_CATEGORY := "combat"


static func cfg_num(cfg: Dictionary, key: String) -> float:
	var v: Variant = cfg.get(key, 0.0)
	return float(v) if v is int or v is float else 0.0


## An absent or empty `exposure_cfg` gives an empty map: no pricing. `exclude_id` leaves out one
## situation as a source (the exposure pause ignores the hostile the party walks to, D-52 F1).
static func build(explore_map: Dictionary, category_map: Dictionary, exposure_cfg: Dictionary, exclude_id: String = "") -> Dictionary:
	var exposure: Dictionary = {}
	var radius := int(cfg_num(exposure_cfg, "hostile_radius"))
	var peak := cfg_num(exposure_cfg, "hostile_peak")
	if radius < 0 or peak <= 0.0:
		return exposure
	var sits_v: Variant = explore_map.get("situations", [])
	for sit_v in (sits_v as Array if sits_v is Array else []):
		var sit: Dictionary = sit_v if sit_v is Dictionary else {}
		if not bool(sit.get("revealed", false)) or bool(sit.get("resolved", false)) or bool(sit.get("passed", false)):
			continue
		if str(category_map.get(str(sit.get("type", "")), "")) != HOSTILE_CATEGORY:
			continue
		if not exclude_id.is_empty() and str(sit.get("id", "")) == exclude_id:
			continue
		_stamp(exposure, sit.get("pos", {}), radius, peak)
	return exposure


## Known hazards only; `hidden_hazards` never counts. A typed hazard stamps its tile at the type's
## peak and its ring (Chebyshev 1..radius) at peak * `stamp.ring_factor`. An entry with no known type is skipped.
static func hazard_exposure(explore_map: Dictionary, hazard_cfg: Dictionary) -> Dictionary:
	var exposure: Dictionary = {}
	var stamp_v: Variant = hazard_cfg.get("stamp", {})
	var stamp: Dictionary = stamp_v if stamp_v is Dictionary else {}
	var radius := int(cfg_num(stamp, "radius"))
	var ring_factor := cfg_num(stamp, "ring_factor")
	var peaks_v: Variant = stamp.get("peak", {})
	var peaks: Dictionary = peaks_v if peaks_v is Dictionary else {}
	var known_v: Variant = explore_map.get("known_hazards", [])
	for hazard_v in (known_v as Array if known_v is Array else []):
		var hazard: Dictionary = hazard_v if hazard_v is Dictionary else {}
		var peak := cfg_num(peaks, str(hazard.get("type", "")))
		if peak <= 0.0 or radius < 0:
			continue
		if not (hazard.get("col") is int or hazard.get("col") is float) or not (hazard.get("row") is int or hazard.get("row") is float):
			continue
		var col := int(hazard["col"])
		var row := int(hazard["row"])
		for dc in range(-radius, radius + 1):
			for dr in range(-radius, radius + 1):
				var value := peak if dc == 0 and dr == 0 else peak * ring_factor
				if value <= 0.0:
					continue
				var key := "%d,%d" % [col + dc, row + dr]
				exposure[key] = maxf(float(exposure.get(key, 0.0)), value)
	return exposure


## `hazard_cfg.bridge_exposure` on every bridge tile cell. Route price only: a bridge never pauses.
static func bridge_exposure(explore_map: Dictionary, hazard_cfg: Dictionary) -> Dictionary:
	var exposure: Dictionary = {}
	var value := cfg_num(hazard_cfg, "bridge_exposure")
	var terrain_v: Variant = explore_map.get("terrain", {})
	if value <= 0.0 or not terrain_v is Dictionary:
		return exposure
	for key in StageTerrainScript.bridge_tile_cell_set(terrain_v):
		exposure[key] = value
	return exposure


## The route price map shared by the walk and the counterfactual: hostile, known hazard and bridge
## exposure, max-merged. The pause map is NOT this map.
static func price_map(explore_map: Dictionary, category_map: Dictionary, exposure_cfg: Dictionary, hazard_cfg: Dictionary) -> Dictionary:
	return merge_max([
		build(explore_map, category_map, exposure_cfg),
		hazard_exposure(explore_map, hazard_cfg),
		bridge_exposure(explore_map, hazard_cfg),
	])


## Per-cell max of the given maps.
static func merge_max(maps: Array) -> Dictionary:
	var out: Dictionary = {}
	for m_v in maps:
		var m: Dictionary = m_v if m_v is Dictionary else {}
		for key in m:
			out[key] = maxf(float(out.get(key, 0.0)), float(m[key]))
	return out


## Entry cost = 1 + round(exposure * (1 - tolerance) * price_scale). Cells that stay at 1 are omitted,
## so an empty map gives {} and the caller keeps today's plain call.
static func to_terrain_costs(exposure: Dictionary, tolerance: float, price_scale: int) -> Dictionary:
	var costs: Dictionary = {}
	var weight := 1.0 - clampf(tolerance, 0.0, 1.0)
	for key in exposure:
		var cost := 1 + roundi(float(exposure[key]) * weight * float(price_scale))
		if cost > 1:
			costs[key] = cost
	return costs


## A priced route longer than the plain route plus the slack envelope is refused (never a wall).
static func detour_within_slack(priced_len: int, plain_len: int, slack_config: Dictionary) -> bool:
	return priced_len <= plain_len + AdapterScript._slack_envelope(plain_len, slack_config)


static func _stamp(exposure: Dictionary, cell_v: Variant, radius: int, peak: float) -> void:
	var cell: Dictionary = cell_v if cell_v is Dictionary else {}
	if not (cell.get("col") is int or cell.get("col") is float) or not (cell.get("row") is int or cell.get("row") is float):
		return
	var col := int(cell["col"])
	var row := int(cell["row"])
	for dc in range(-radius, radius + 1):
		for dr in range(-radius, radius + 1):
			var d := maxi(absi(dc), absi(dr))
			var value := peak * (1.0 - float(d) / float(radius + 1))
			var key := "%d,%d" % [col + dc, row + dr]
			exposure[key] = maxf(float(exposure.get(key, 0.0)), value)
