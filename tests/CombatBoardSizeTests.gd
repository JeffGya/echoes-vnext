# res://tests/CombatBoardSizeTests.gd
# Fight board size by Realm position: CombatBoardRules, the small-map keys of StageTerrain, the
# config check, and the wiring in EncounterSetupService. Registered in the suite `combat_terrain`.
# Expected numbers are the approved values of data.combat.board, written out by hand.

extends RefCounted
class_name CombatBoardSizeTests

const SIDES := [13, 15, 16, 18, 20, 21, 23, 25, 26, 28]
const SMALL_MAP_KEYS := ["island_strip", "small_island_max", "min_land_cells", "min_land_extra_pieces"]


static func register(runner: CoreTestRunner) -> void:
	for name: String in [
		"side_by_position", "shape_by_virtue", "setup_uses_the_side", "pieces_follow_the_side",
		"small_board_keeps_islands", "small_board_has_enough_land", "strip_takes_the_longer_side", "strip_stops_bridges",
		"extra_land_stops_at_the_limit", "same_seed_same_board", "large_board_and_explore_map_unchanged",
		"every_fight_has_legal_cells", "start_distance_order", "arrival_distance_first", "config_check",
		"endure_areas_on_small_boards", "endure_warns_without_areas",
	]:
		runner.register_test("combat_terrain/board_" + name, Callable(CombatBoardSizeTests, "_t_" + name))


# ─── Helpers ────────────────────────────────────────────────────────────────

static func _cfg() -> Dictionary:
	return RealmGrowthTests._config().get_balance()["data"]["combat"]["board"]


static func _signatures() -> Dictionary:
	return RealmGrowthTests._config().get_balance()["data"]["stages"]["map_shape"]["by_virtue"]


static func _eq(errors: Array, label: String, got: Variant, want: Variant) -> void:
	RealmGrowthTests._eq(errors, label, got, want)


static func _map(signature: Dictionary, w: int, h: int, n: int) -> Dictionary:
	return StageTerrain.generate(1000 + n, n % 5, signature, { "w": w, "h": h }, "combat.terrain.board%d" % n)


static func _asked_islands(signature: Dictionary, n: int) -> int:
	return CampaignSeed.get_rng_from(1000 + n, "combat.terrain.board%d.island.count" % n).randi_range(
		int(signature["island_count_min"]), int(signature["island_count_max"]))


## The cells of the pieces, or of the pieces with the bridges between them (no island bridge).
static func _land(terrain: Dictionary, with_bridges: bool) -> Dictionary:
	var out: Dictionary = {}
	for piece: Dictionary in terrain["plateaus"]:
		for cell: Array in piece["cells"]:
			out[Vector2i(cell[0], cell[1])] = true
	if with_bridges:
		for bridge: Dictionary in terrain["bridges"]:
			if not bridge.has("island_bridge"):
				for c in range(bridge["w"]):
					for r in range(bridge["h"]):
						out[Vector2i(bridge["col"] + c, bridge["row"] + r)] = true
	return out


## Free columns at the left and right, free rows at the top and bottom.
static func _free_sides(land: Dictionary, w: int, h: int) -> Array:
	var low := Vector2i(w, h)
	var high := Vector2i.ZERO
	for cell: Vector2i in land:
		low = low.min(cell)
		high = high.max(cell)
	return [low.x, w - 1 - high.x, low.y, h - 1 - high.y]


# ─── Rules ──────────────────────────────────────────────────────────────────

static func _t_side_by_position() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	for position in range(1, 11):
		_eq(errors, "position %d" % position, CombatBoardRules.side_at(cfg, position), SIDES[position - 1])
	_eq(errors, "opening Realm", CombatBoardRules.side_at(cfg, 0), 13)
	return RealmGrowthTests._result(errors)


static func _t_shape_by_virtue() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	# Width and height in the 1st, 5th and 10th Realm.
	var table: Dictionary = {
		"courage": [14, 12, 22, 18, 31, 25], "wisdom": [14, 14, 21, 21, 29, 29], "leadership": [13, 13, 20, 20, 28, 28],
		"acceptance": [14, 12, 21, 19, 29, 27], "humility": [14, 14, 22, 22, 31, 31], "forgiveness": [15, 12, 23, 18, 32, 25],
		"truth": [14, 12, 22, 19, 31, 27], "generosity": [14, 13, 21, 20, 29, 28], "compassion": [12, 12, 19, 19, 27, 27],
		"empathy": [13, 14, 20, 21, 28, 29],
	}
	_eq(errors, "designs", table.keys(), _signatures().keys())
	for virtue: String in table:
		var got: Array = []
		for side: int in [13, 20, 28]:
			var size := CombatBoardRules.size_for(cfg, virtue, side)
			got.append_array([size.x, size.y])
		_eq(errors, virtue, got, table[virtue])
	_eq(errors, "no entry", CombatBoardRules.size_for(cfg, "unknown", 20), Vector2i(20, 20))
	return RealmGrowthTests._result(errors)


static func _t_setup_uses_the_side() -> Dictionary:
	var errors: Array = []
	# [position, side, PURSUE long side, GUIDE_SPIRIT long side, ordinary board of a Courage Realm]
	for c: Array in [[0, 13, 76, 65, [11, 10]], [1, 13, 76, 65, [11, 10]], [3, 16, 76, 80, [15, 13]],
			[5, 20, 80, 100, [22, 18]], [10, 28, 112, 140, [31, 25]]]:
		for mode: String in [EncounterResolutionModes.COMBAT, EncounterResolutionModes.PURSUE, EncounterResolutionModes.GUIDE_SPIRIT]:
			var env := RealmGrowthTests._enter(mode, c[0], 0, "board_side", { "virtue": "courage" })
			var bounds: Dictionary = env["ectx"].terrain["bounds"]
			var got := [bounds["w"], bounds["h"]]
			if mode == EncounterResolutionModes.COMBAT:
				_eq(errors, "position %d" % c[0], got, c[4])
				continue
			# The design shape never changes a long board.
			got.sort()
			_eq(errors, "%s position %d" % [mode, c[0]], got, [c[1], c[2] if mode == EncounterResolutionModes.PURSUE else c[3]])
	# The number of land pieces follows the real long side, 76 / 13. With the multiplier 4 it is 8 to 12.
	var pieces: Array = []
	for stage in range(4):
		var pursue := RealmGrowthTests._enter(EncounterResolutionModes.PURSUE, 1, stage, "board_side", { "virtue": "courage" })
		pieces.append(pursue["ectx"].terrain["plateaus"].size())
	if pieces.min() < 12 or pieces.max() < 13 or pieces.max() > 18:
		errors.append("PURSUE 13 x 76 has %s land pieces, expected 12 to 18" % str(pieces))
	return RealmGrowthTests._result(errors)


static func _t_pieces_follow_the_side() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	var sig: Dictionary = _signatures()["courage"]
	var limits := func(s: Dictionary) -> Array:
		return [int(s["plateau_w_min"]), int(s["plateau_w_max"]), int(s["plateau_h_min"]), int(s["plateau_h_max"])]
	_eq(errors, "courage 13", limits.call(CombatBoardRules.signature_for(cfg, "courage", 13, sig)), [7, 12, 6, 10])
	_eq(errors, "courage 16", limits.call(CombatBoardRules.signature_for(cfg, "courage", 16, sig)), [9, 14, 7, 12])
	_eq(errors, "humility 13, never below 4",
		limits.call(CombatBoardRules.signature_for(cfg, "humility", 13, _signatures()["humility"])), [4, 6, 4, 6])
	_eq(errors, "courage 28, growth 0.5", limits.call(CombatBoardRules.signature_for(cfg, "courage", 28, sig)), [12, 20, 10, 17])
	_eq(errors, "truth 28, growth 1",
		limits.call(CombatBoardRules.signature_for(cfg, "truth", 28, _signatures()["truth"])), [19, 25, 12, 22])
	for side: int in SIDES.slice(3):
		for virtue: String in ["wisdom", "leadership", "generosity", "empathy"]:
			_eq(errors, "%s %d, growth 0" % [virtue, side],
				limits.call(CombatBoardRules.signature_for(cfg, virtue, side, _signatures()[virtue])), limits.call(_signatures()[virtue]))
		var large := CombatBoardRules.signature_for(cfg, "humility", side, _signatures()["humility"])
		if large.has("island_strip") or large.has("small_island_max"):
			errors.append("side %d has the island rules of a small board" % side)
		_eq(errors, "least land %d" % side, large["min_land_cells"], 6 * side)
	cfg["min_land_below_side"] = 18
	_eq(errors, "least land on small boards only",
		[CombatBoardRules.signature_for(cfg, "wisdom", 16, sig).has("min_land_cells"), CombatBoardRules.signature_for(cfg, "wisdom", 18, sig)], [true, sig])
	return RealmGrowthTests._result(errors)


# ─── Maps ───────────────────────────────────────────────────────────────────

static func _t_small_board_keeps_islands() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	var signatures := _signatures()
	for virtue: String in signatures:
		var sig := CombatBoardRules.signature_for(cfg, virtue, 13, signatures[virtue])
		var size := CombatBoardRules.size_for(cfg, virtue, 13)
		var asked := 0
		var got := 0
		for n in range(30):
			var terrain := _map(sig, size.x, size.y, n)
			var wanted := _asked_islands(sig, n)
			asked += wanted
			got += terrain["islands"].size()
			for island: Dictionary in terrain["islands"]:
				if island["cells"].size() > 6:
					errors.append("%s board %d: an island has %d cells" % [virtue, n, island["cells"].size()])
			if wanted > 0 and _free_sides(_land(terrain, true), size.x, size.y).max() < 3:
				errors.append("%s board %d: the main land enters the island strip" % [virtue, n])
		if got * 100 < asked * 85:
			errors.append("%s: %d islands on 30 boards, the design asks for %d" % [virtue, got, asked])
	return RealmGrowthTests._result(errors)


static func _t_small_board_has_enough_land() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	var signatures := _signatures()
	for virtue: String in signatures:
		var sig := CombatBoardRules.signature_for(cfg, virtue, 13, signatures[virtue])
		var size := CombatBoardRules.size_for(cfg, virtue, 13)
		var total := 0
		for n in range(30):
			var terrain := _map(sig, size.x, size.y, n)
			var region := GridService.largest_walkable_region(StageTerrain.walkable_set(terrain), terrain["bounds"]).size()
			total += region
			if region < 55:
				errors.append("%s board %d: %d connected cells" % [virtue, n, region])
		if total < 75 * 30:
			errors.append("%s: %.1f connected cells on average" % [virtue, total / 30.0])
	return RealmGrowthTests._result(errors)


static func _t_strip_takes_the_longer_side() -> Dictionary:
	var errors: Array = []
	var sig: Dictionary = _signatures()["leadership"].merged({ "island_strip": 3 }, true)
	var ends: Dictionary = {}
	for n in range(12):
		var wide := _free_sides(_land(_map(sig, 20, 13, n), true), 20, 13)
		var high := _free_sides(_land(_map(sig, 13, 20, n), true), 13, 20)
		if maxi(wide[0], wide[1]) < 3 or maxi(high[2], high[3]) < 3:
			errors.append("board %d: free sides %s and %s" % [n, wide, high])
		ends[wide[0] >= 3] = true
	_eq(errors, "both ends are used", ends.size(), 2)
	# No island asked, no strip: the map is the same with and without the key.
	var bare: Dictionary = _signatures()["truth"].merged({ "island_count_max": 0 }, true)
	_eq(errors, "no island, no strip", _map(bare.merged({ "island_strip": 3 }), 13, 13, 1), _map(bare, 13, 13, 1))
	return RealmGrowthTests._result(errors)


## A bridge is wider than the cell it starts from, and the objective site is 3 x 3. Neither may enter the strip.
static func _t_strip_stops_bridges() -> Dictionary:
	var errors: Array = []
	for land: Rect2i in [Rect2i(3, 0, 10, 13), Rect2i(0, 0, 10, 13), Rect2i(0, 3, 13, 10), Rect2i(0, 0, 13, 10)]:
		var first := land.position
		var last := land.end - Vector2i.ONE
		# Along each edge of the land, and from corner to corner.
		for pair: Array in [[first, Vector2i(first.x, last.y)], [first, Vector2i(last.x, first.y)], [last, Vector2i(last.x, first.y)],
				[last, Vector2i(first.x, last.y)], [first, last], [Vector2i(first.x, last.y), Vector2i(last.x, first.y)]]:
			for width: int in [2, 3]:
				for rng_seed in range(4):
					var rng := RandomNumberGenerator.new()
					rng.seed = rng_seed
					var cells: Dictionary = {}
					for rect: Dictionary in StageTerrain._make_bridge_rects(pair[0].x, pair[0].y, pair[1].x, pair[1].y, width,
							land.end.x, land.end.y, rng, land.position):
						if not land.encloses(Rect2i(rect["col"], rect["row"], rect["w"], rect["h"])):
							errors.append("land %s, bridge %s" % [land, rect])
						cells.merge(StageTerrain._cells_from_rect(rect))
					for cell: Vector2i in pair:
						if not cells.has("%d,%d" % [cell.x, cell.y]):
							errors.append("land %s, the bridge misses its end %s" % [land, cell])
		var corner := { "%d,%d" % [first.x, first.y]: true }
		_eq(errors, "objective site in %s" % land, StageTerrain._find_objective_site(corner, corner, land.end.x, land.end.y, land.position),
			{ "col": first.x + 1, "row": first.y + 1 })
	return RealmGrowthTests._result(errors)


static func _t_extra_land_stops_at_the_limit() -> Dictionary:
	var errors: Array = []
	var sig: Dictionary = _signatures()["truth"].merged({ "plateau_count_max": 1, "plateau_w_min": 4, "plateau_w_max": 4,
		"plateau_h_min": 4, "plateau_h_max": 4, "island_count_max": 0 }, true)
	# [least cells, extra pieces, lowest and highest number of pieces]
	for c: Array in [[0, 6, 1, 1], [500, 6, 7, 7], [500, 0, 1, 1], [40, 20, 3, 21]]:
		for n in range(6):
			var terrain := _map(sig.merged({ "min_land_cells": c[0], "min_land_extra_pieces": c[1] }), 13, 13, n)
			var pieces: int = terrain["plateaus"].filter(func(p: Dictionary) -> bool: return not p.has("objective_site")).size()
			if pieces < c[2] or pieces > c[3]:
				errors.append("least %d, extra %d: %d pieces" % [c[0], c[1], pieces])
			if c[0] == 40 and _land(terrain, false).size() < 40:
				errors.append("board %d has %d cells of land" % [n, _land(terrain, false).size()])
	return RealmGrowthTests._result(errors)


static func _t_same_seed_same_board() -> Dictionary:
	var errors: Array = []
	var cfg := _cfg()
	for virtue: String in _signatures():
		var sig := CombatBoardRules.signature_for(cfg, virtue, 13, _signatures()[virtue])
		_eq(errors, virtue, JSON.stringify(_map(sig, 13, 13, 7)), JSON.stringify(_map(sig, 13, 13, 7)))
	return RealmGrowthTests._result(errors)


## The hashes were taken from the generator before it knew the small-map keys (main 9a37db6).
static func _t_large_board_and_explore_map_unchanged() -> Dictionary:
	var errors: Array = []
	var fight: Array = []
	var explore: Array = []
	for virtue: String in _signatures():
		var sig: Dictionary = _signatures()[virtue]
		fight.append(_map(sig, 18, 18, 3))
		explore.append(StageTerrain.generate(77, 2, sig, { "w": 44, "h": 34 }))
		for key: String in SMALL_MAP_KEYS:
			if sig.has(key):
				errors.append("%s: %s must not be in the shared signature" % [virtue, key])
	_eq(errors, "fight maps", JSON.stringify(fight).sha256_text(), "1441c2d3eb628380452aff59cde3fe1f8d4bf998211ce348880c911d00a3ac51")
	_eq(errors, "explore maps", JSON.stringify(explore).sha256_text(), "ed1d050c28189a280af0965455f2550f45bf624d124743a29f36d4f8d2260a64")
	return RealmGrowthTests._result(errors)


# ─── Fights ─────────────────────────────────────────────────────────────────

static func _t_every_fight_has_legal_cells() -> Dictionary:
	var errors: Array = []
	var modes: Array = [EncounterResolutionModes.COMBAT, EncounterResolutionModes.PURIFY_SHRINE, EncounterResolutionModes.RECOVER,
		EncounterResolutionModes.PROTECT, EncounterResolutionModes.ENDURE, EncounterResolutionModes.PURSUE, EncounterResolutionModes.GUIDE_SPIRIT]
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.COMBAT, "board_cells")
	var ctx: FlowContext = env["flow_ctx"]
	var party: Array = env["party_ids"]
	var model: Dictionary = RealmService.get_active(ctx)
	var signatures := _signatures()
	for d in range(signatures.size()):
		model["virtue"] = signatures.keys()[d]
		for position: int in [1, 5, 10]:
			model["difficulty_position"] = position
			for m in range(modes.size()):
				# Every party size meets every mode and position, over the 10 designs.
				var size: int = 1 + (d + m) % 5
				ctx.save_data["sanctum"]["active_party_ids"] = party.slice(0, size)
				var ectx := RealmGrowthTests._enter_realm(env, "realm.01", int(model["stage_count"]) - 1, -1, modes[m])
				var tag := "%s position %d %s party %d" % [model["virtue"], position, modes[m], size]
				var walkable: Dictionary = StageTerrain.walkable_set(ectx.terrain)
				var region: Dictionary = GridService.largest_walkable_region(walkable, ectx.terrain["bounds"])
				var taken: Dictionary = {}
				for actor: Dictionary in ectx.actors:
					var cell := "%d,%d" % [actor["grid_pos"]["col"], actor["grid_pos"]["row"]]
					if not region.has(cell) or taken.has(cell):
						errors.append("%s: %s on a bad cell %s" % [tag, actor["id"], cell])
					taken[cell] = true
				# Every party cell is nearer to the party edge than every enemy start cell.
				if str(modes[m]) != EncounterResolutionModes.ENDURE:
					var cols := { "echo": [], "enemy": [] }
					for actor: Dictionary in ectx.actors:
						if cols.has(str(actor["faction"])) and not bool(actor.get("is_spirit", false)) \
								and not bool(actor.get("is_ally", false)):
							cols[str(actor["faction"])].append(int(actor["grid_pos"]["col"]))
					if not cols["enemy"].is_empty() and cols["echo"].max() >= cols["enemy"].min():
						errors.append("%s: the sides mix %s" % [tag, str(cols)])
				if int(ectx.objective_params.get("arrival_distance", 0)) == 6:
					_check_arrival(errors, tag, ctx, ectx, region)
	return RealmGrowthTests._result(errors)


## An arrival gets a free cell of the main region, 5 to 7 cells from the point it gathers around.
static func _check_arrival(errors: Array, tag: String, ctx: FlowContext, ectx: EncounterContext, region: Dictionary) -> void:
	var service := CombatRoundSpawnService.new(ctx, ctx.config_service, ctx.logger)
	ectx.start_areas = {}  # the distance rule of a board without enemy areas
	var placed: Array = service._place_enemy_spawns(ectx, [{ "id": "arrival" }])
	if placed.is_empty():
		errors.append(tag + ": no cell for an arrival")
		return
	var anchor: Dictionary = CombatRoundSpawnService._arrival_anchor(ectx.actors)
	var cell := Vector2i(placed[0]["grid_pos"]["col"], placed[0]["grid_pos"]["row"])
	var offset := (Vector2(cell) - Vector2(anchor["sum"]) / float(anchor["count"])).abs()
	var distance := maxf(offset.x, offset.y)
	if not region.has("%d,%d" % [cell.x, cell.y]) or distance < 5.0 or distance > 7.0:
		errors.append("%s: arrival at distance %.1f" % [tag, distance])


## Two arrivals at once, and three. The spread alone would put some of them nearer than 6 cells.
## ENDURE has enemy areas in every fight (StartAreaRules).
static func _t_arrival_distance_first() -> Dictionary:
	var errors: Array = []
	for mode: String in [EncounterResolutionModes.RECOVER, EncounterResolutionModes.PURIFY_SHRINE, EncounterResolutionModes.PROTECT]:
		var env: Dictionary = FlowFingerprintTests._setup_encounter(mode, "board_arrivals")
		var ctx: FlowContext = env["flow_ctx"]
		var service := CombatRoundSpawnService.new(ctx, ctx.config_service, ctx.logger)
		var model: Dictionary = RealmService.get_active(ctx)
		model["difficulty_position"] = 1
		var at_6 := 0
		for virtue: String in _signatures():
			model["virtue"] = virtue
			for stage in range(2):
				var ectx := RealmGrowthTests._enter_realm(env, "realm.01", stage, -1, mode)
				_eq(errors, mode + " arrival distance", int(ectx.objective_params.get("arrival_distance", 0)), 6)
				# The distance rule is the one of a board without enemy areas.
				ectx.start_areas = {}
				var anchor: Dictionary = CombatRoundSpawnService._arrival_anchor(ectx.actors)
				var walkable: Dictionary = StageTerrain.walkable_set(ectx.terrain)
				var region: Dictionary = GridService.largest_walkable_region(walkable, ectx.terrain["bounds"])
				for size: int in [2, 3]:
					var group: Array = range(size).map(func(i: int) -> Dictionary: return { "id": "arrival_%d" % i })
					service._place_enemy_spawns(ectx, group)
					var free_at_6: Array = GridService.collect_unoccupied_cells(walkable,
						GridService.occupied_cells([ectx.actors, group]), region).filter(func(cell: Dictionary) -> bool:
							return _steps_from(anchor, cell) == 6)
					for actor: Dictionary in group:
						var steps: int = _steps_from(anchor, actor["grid_pos"])
						at_6 += 1 if steps == 6 else 0
						if steps == 6 or free_at_6.is_empty():
							continue
						errors.append("%s %s stage %d: %s of %d at %d, with free cells at 6" % [mode, virtue, stage, actor["id"], size, steps])
		if at_6 < 40:
			errors.append("%s: only %d of 100 arrivals at 6 cells" % [mode, at_6])
	return RealmGrowthTests._result(errors)


## The distance is kept where it fits; a small board takes 5, then 4, and below that gives no area.
static func _t_endure_areas_on_small_boards() -> Dictionary:
	var errors: Array = []
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.ENDURE, "endure_areas")
	var cfg: Dictionary = (env["runtime"] as FlowRuntime).config_service.get_balance()["data"]["combat"]["start_areas"]
	# [side of a full square board, lowest and highest distance used; 0 = no area]
	for c: Array in [[21, 6, 6], [11, 4, 5], [6, 0, 0]]:
		var region: Dictionary = {}
		for col in range(c[0]):
			for row in range(c[0]):
				region["%d,%d" % [col, row]] = true
		var echoes: Array = range(4).map(func(i: int) -> Dictionary: return { "id": "e%d" % i })
		var plan: Dictionary = StartAreaRules.plan_middle(echoes, region, cfg, 3, 2)
		var distance: int = int(plan.get("distance", 0))
		if distance < int(c[1]) or distance > int(c[2]):
			errors.append("side %d: distance %d" % [c[0], distance])
		for area: Dictionary in plan.get("enemy", []):
			for cell: Dictionary in area["cells"]:
				for echo: Dictionary in echoes:
					if GridService.chebyshev_distance(cell, echo["grid_pos"]) < distance:
						errors.append("side %d: an area cell is nearer than %d" % [c[0], distance])
	return RealmGrowthTests._result(errors)


static func _t_endure_warns_without_areas() -> Dictionary:
	var env: Dictionary = FlowFingerprintTests._setup_encounter(EncounterResolutionModes.ENDURE, "endure_plain")
	var ctx: FlowContext = env["flow_ctx"]
	var cfg: Dictionary = (ctx.config_service as ConfigService)._balance["data"]["combat"]["start_areas"]
	var kept: Dictionary = cfg.duplicate()
	# No board holds this distance, so the older placement stays.
	cfg["arrival_min_distance"] = 40
	cfg["endure_distance_min"] = 40
	ctx.encounter_ctx = null
	ctx.encounter_machine = null
	FlowEncounterState.new().enter(ctx, 0)
	cfg.merge(kept, true)
	var ectx: EncounterContext = ctx.encounter_ctx
	var shown: Array = (ectx.start_areas.get("first_arrivals", {}) as Dictionary).get("cells", [])
	var ok: bool = (ectx.start_areas.get("enemy", []) as Array).is_empty() and not shown.is_empty()
	return { "ok": ok, "error": "no warning on a board without areas: %s" % str(ectx.start_areas) }


static func _steps_from(anchor: Dictionary, cell: Dictionary) -> int:
	var offset: Vector2i = (Vector2i(cell["col"], cell["row"]) * int(anchor["count"]) - Vector2i(anchor["sum"])).abs()
	return maxi(offset.x, offset.y) / int(anchor["count"])


## No cell at the distance: first the nearest one above it, then the nearest one below it.
static func _t_start_distance_order() -> Dictionary:
	var errors: Array = []
	var none: Array[Vector2i] = []
	var near: Array[Vector2i] = [Vector2i(5, 0)]
	var anchor := { "sum": Vector2i.ZERO, "count": 1 }
	# [cells, earlier picks, chosen cell]
	for c: Array in [[["4,0", "5,1", "7,0"], near, 1], [["4,0", "3,0", "8,0", "7,0"], none, 3], [["2,0", "4,0", "3,0"], none, 1],
			[["5,1", "0,5"], near, 1]]:
		_eq(errors, str(c[0]), CombatRoundSpawnService._best_arrival_index(c[0], anchor, 5, c[1], 5, 2, true), c[2])
	# ENDURE arrivals weigh the distance and the spread together.
	_eq(errors, "arrival", CombatRoundSpawnService._best_arrival_index(["4,0", "5,1", "7,0"], anchor, 5, near, 1, 0), 1)
	_eq(errors, "arrival, spread first", CombatRoundSpawnService._best_arrival_index(["5,1", "-4,0"], anchor, 5, near, 5, 2), 1)
	return RealmGrowthTests._result(errors)


static func _t_config_check() -> Dictionary:
	var errors: Array = []
	var block := _cfg()
	_eq(errors, "shipped block", ConfigValidator.validate_board(block), [])
	var broken := block.duplicate(true)
	broken["side_by_position"][4] = 17
	broken["piece_min_side"] = 1
	broken["small_island_max"] = 3
	broken.erase("min_land_per_side")
	broken["shape_by_virtue"]["courage"] = { "w": 3.0, "h": "x" }
	broken["pursue_override"].erase("min_long_side")
	_eq(errors, "problems in a broken block", ConfigValidator.validate_board(broken).size(), 8)
	broken["side_by_position"].pop_back()
	_eq(errors, "nine sides", ConfigValidator.validate_board(broken).size(), 8)
	_eq(errors, "not a Dictionary", ConfigValidator.validate_board([]).size(), 1)
	return RealmGrowthTests._result(errors)
