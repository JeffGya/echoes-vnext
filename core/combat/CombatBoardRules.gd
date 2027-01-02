## CombatBoardRules
## Pure static owner of the fight board size: the side for a Realm position, the width and height of a
## Realm design, the long boards, and the terrain signature that fits the side.
## `cfg` is balance.json data.combat.board, checked by ConfigValidator.validate_board at load.
## Without `side_by_position` the caller keeps the older base/growth/max sizing and never calls this.
## Fight boards only: the explore maps use the same generator and must not get these signature keys.
## No RNG, no config reads, no save reads.

class_name CombatBoardRules
extends RefCounted


## Position 1 to 10 reads its entry. Position 0 (opening Realm) uses the first entry.
## `normal` = a fight with no objective; it has its own row (side_by_position_normal).
static func side_at(cfg: Dictionary, position: int, normal: bool = false) -> int:
	var row: Array = cfg.get("side_by_position_normal", cfg["side_by_position"]) if normal \
		else cfg["side_by_position"]
	return int(RealmGrowthRules.value_at(row, position - 1))


## Width (x) and height (y) of an ordinary board. A virtue without an entry gets a square.
static func size_for(cfg: Dictionary, virtue: String, side: int) -> Vector2i:
	var shape: Dictionary = _shape(cfg, virtue)
	return Vector2i(roundi(side * float(shape.get("w", 1.0))), roundi(side * float(shape.get("h", 1.0))))


## The long side of a stretched board (PURSUE, GUIDE_SPIRIT). The short side is `side` for every virtue.
static func long_side(override_cfg: Dictionary, multiplier: float, side: int) -> int:
	return maxi(int(float(side) * multiplier), int(override_cfg.get("min_long_side", 0)))


## A copy of `signature` that fits `side`: piece limits scaled, plus the StageTerrain keys for the
## island strip, the small islands and the least land. Returns `signature` itself when nothing applies.
static func signature_for(cfg: Dictionary, virtue: String, side: int, signature: Dictionary) -> Dictionary:
	var ratio: float = float(side) / float(cfg["piece_reference_side"])
	var small: bool = ratio < 1.0
	var factor: float = ratio if small else pow(ratio, float(_shape(cfg, virtue).get("piece_growth", 0.0)))
	var out: Dictionary = {}
	if factor != 1.0:
		for key: String in ["plateau_w_min", "plateau_w_max", "plateau_h_min", "plateau_h_max"]:
			if signature.has(key):
				out[key] = maxi(int(cfg["piece_min_side"]), roundi(float(signature[key]) * factor))
	if small:
		out["island_strip"] = int(cfg["island_strip"])
		out["small_island_max"] = int(cfg["small_island_max"])
	if side < int(cfg["min_land_below_side"]):
		out["min_land_cells"] = int(cfg["min_land_per_side"]) * side
		out["min_land_extra_pieces"] = int(cfg["min_land_extra_pieces"])
	return signature if out.is_empty() else signature.merged(out, true)


static func _shape(cfg: Dictionary, virtue: String) -> Dictionary:
	return cfg.get("shape_by_virtue", {}).get(virtue, {})
