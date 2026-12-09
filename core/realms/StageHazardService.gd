extends RefCounted
## The only reader of `explore_map.hidden_hazards` (V2-STAGE-010 B3). Static and tick-free.
## Hidden hazards stay in `hidden_hazards` for good; a noticed one is copied to `known_hazards`.

const PerceptionScript := preload("res://core/movement/StageHazardPerception.gd")


## Party entries for `StageHazardPerception.look`: the stance echoes joined by id with the party actors.
static func build_party(echoes: Array, actors: Array) -> Array:
	var by_id: Dictionary = {}
	for a_v in actors:
		var a: Dictionary = a_v if a_v is Dictionary else {}
		by_id[str(a.get("id", ""))] = a
	var party: Array = []
	for e_v in echoes:
		var e: Dictionary = e_v if e_v is Dictionary else {}
		var actor: Dictionary = by_id.get(str(e.get("id", "")), {})
		var stats_v: Variant = actor.get("stats", {})
		var stats: Dictionary = stats_v if stats_v is Dictionary else {}
		party.append({
			"id": str(e.get("id", "")), "family": str(e.get("family", "")),
			"dominant_vector": str(actor.get("dominant_vector", "")), "judgment": float(e.get("width", 0.0)),
			"int": int(stats.get("int", 0)), "agi": int(stats.get("agi", 0)), "lean": float(e.get("lean", 0.0)),
		})
	return party


static func _cell_dist(a: Dictionary, b: Dictionary) -> int:
	return maxi(absi(int(a.get("col", 0)) - int(b.get("col", 0))), absi(int(a.get("row", 0)) - int(b.get("row", 0))))


## Hidden, not yet known hazards inside `reach` (Chebyshev) of `entered`, each as [hazard, distance]. Distance 0 is the cell itself.
static func in_reach(hidden: Array, known_ids: Dictionary, entered: Dictionary, reach: int) -> Array:
	var out: Array = []
	for h_v in hidden:
		var h: Dictionary = h_v if h_v is Dictionary else {}
		var d := _cell_dist(entered, h)
		if not known_ids.has(str(h.get("id", ""))) and d <= reach:
			out.append([h, d])
	return out


## Id of the known hazard with the highest stamp on cell `col,row`: peak on its tile, peak * ring_factor on the ring.
## A tie goes to the lowest hazard index, then the lowest id. "" when no known hazard stamps the cell.
static func stop_source_id(known: Array, hazard_cfg: Dictionary, col: int, row: int) -> String:
	var stamp_v: Variant = hazard_cfg.get("stamp", {})
	var stamp: Dictionary = stamp_v if stamp_v is Dictionary else {}
	var peaks_v: Variant = stamp.get("peak", {})
	var peaks: Dictionary = peaks_v if peaks_v is Dictionary else {}
	var radius := int(stamp.get("radius", 0))
	var ring_factor := float(stamp.get("ring_factor", 0.0))
	var best_id := ""
	var best_value := 0.0
	var best_index := -1
	for h_v in known:
		var h: Dictionary = h_v if h_v is Dictionary else {}
		var d := _cell_dist({"col": col, "row": row}, h)
		var peak := float(peaks.get(str(h.get("type", "")), 0.0))
		if d > radius or peak <= 0.0:
			continue
		var value := peak if d == 0 else peak * ring_factor
		if value <= 0.0:
			continue
		var index := PerceptionScript.hazard_index(h)
		var id := str(h.get("id", ""))
		if value > best_value or (value == best_value and (index < best_index or (index == best_index and id < best_id))):
			best_id = id
			best_value = value
			best_index = index
	return best_id


## One look at every hidden, not yet known hazard inside `reach` of `entered`, at the CURRENT distance.
## Nothing is stored for a miss: the jitter is keyed by hazard and distance, so a repeat look at the same distance gives
## the same result. A noticed hazard is added to `known_hazards` (sorted, no duplicate, `triggered: false`) and a `noticed`
## beat is appended to `hazard_beats`. Returns the number of newly noticed hazards; the caller reprices only when it is above 0.
static func reveal_step(explore_map: Dictionary, reach: int, entered: Dictionary, step_index: int,
		party: Array, directive_look: Dictionary, cfg: Dictionary, realm_seed: int, stage_index: int) -> int:
	var hidden_v: Variant = explore_map.get("hidden_hazards", [])
	var hidden: Array = hidden_v if hidden_v is Array else []
	if hidden.is_empty():
		return 0
	var known_v: Variant = explore_map.get("known_hazards", [])
	var known: Array = known_v if known_v is Array else []
	var known_ids: Dictionary = {}
	for k_v in known:
		if k_v is Dictionary:
			known_ids[str((k_v as Dictionary).get("id", ""))] = true
	var beats_v: Variant = explore_map.get("hazard_beats", [])
	var beats: Array = beats_v if beats_v is Array else []
	var added := 0
	for pair: Array in in_reach(hidden, known_ids, entered, reach):
		var h: Dictionary = pair[0]
		var id := str(h.get("id", ""))
		var seen := PerceptionScript.look(h, int(pair[1]), party, directive_look, cfg, realm_seed, stage_index)
		if not bool(seen["noticed"]):
			continue
		known_ids[id] = true
		known.append({"id": id, "type": str(h.get("type", "")), "col": int(h.get("col", 0)), "row": int(h.get("row", 0)), "triggered": false})
		beats.append({"col": int(h.get("col", 0)), "row": int(h.get("row", 0)), "type": str(h.get("type", "")),
			"step_index": step_index, "mode": "noticed", "echo_id": str(seen["named_echo_id"])})
		added += 1
	if added > 0:
		known.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ia := PerceptionScript.hazard_index(a)
			var ib := PerceptionScript.hazard_index(b)
			return ia < ib if ia != ib else str(a.get("id", "")) < str(b.get("id", "")))
		explore_map["known_hazards"] = known
		explore_map["hazard_beats"] = beats
	return added


## A stage hazard `{id, type, col, row}` as a `MovementKnownHazardFact`. Only the three fact keys may leave the stage shape.
static func to_fact(stage_hazard: Dictionary) -> Dictionary:
	return MovementKnownHazardFact.build("stage." + str(stage_hazard.get("id", "")),
		{"col": int(stage_hazard.get("col", 0)), "row": int(stage_hazard.get("row", 0))}, str(stage_hazard.get("type", "")))


## The party slips one cell SIDEWAYS of the step `from_cell` -> `entered` (D-26): the two cells at +-90 degrees from `entered`.
## Returns {} when neither is a legal edge. With two legal cells the pick is one draw on a stream keyed by hazard and turn.
## D-90 bias: when exactly one of the two holds a situation (`sit_cells`, "col,row" keys) and the pick missed it, one draw on
## `bias_rng` below `bias` moves the pick onto it. `rng` keeps its one draw, so a slip with no situation beside it never changes.
static func slip_side_cell(entered: Dictionary, from_cell: Dictionary, walkable: Dictionary, bounds: Dictionary,
		rng: RandomNumberGenerator, sit_cells: Dictionary = {}, bias: float = 0.0, bias_rng: RandomNumberGenerator = null) -> Dictionary:
	var dc := int(entered["col"]) - int(from_cell["col"])
	var dr := int(entered["row"]) - int(from_cell["row"])
	var legal: Array = []
	for side: Vector2i in [Vector2i(-dr, dc), Vector2i(dr, -dc)]:
		var cell := {"col": int(entered["col"]) + side.x, "row": int(entered["row"]) + side.y}
		if StageTerrain.is_legal_edge(entered, cell, walkable, bounds):
			legal.append(cell)
	legal.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["col"] < b["col"] if a["col"] != b["col"] else a["row"] < b["row"])
	if legal.size() < 2:
		return legal[0] if legal.size() == 1 else {}
	var i := rng.randi_range(0, 1)
	var pick: Dictionary = legal[i]
	var other: Dictionary = legal[1 - i]
	var key := func(c: Dictionary) -> String: return "%d,%d" % [c["col"], c["row"]]
	if bias > 0.0 and bias_rng != null and not sit_cells.has(key.call(pick)) and sit_cells.has(key.call(other)) \
			and bias_rng.randf() < bias:
		return other
	return pick


## Adds a burn's health cost to `stage_damage` for each party actor: ceil(max_hp x hp_share), at least 1, stored value capped
## at max_hp - 1 (D-48, D-57). A max_hp of 1 or less adds 0. The epsilon keeps 100 x 0.05 from rounding up to 6.
## Returns one row per actor that lost health, in party order: {echo_id, amount, hp_before, hp_after, max_hp} (effective HP, D-84).
static func add_stage_damage(explore_map: Dictionary, actors: Array, hp_share: float) -> Array:
	var damage_v: Variant = explore_map.get("stage_damage", {})
	var damage: Dictionary = damage_v if damage_v is Dictionary else {}
	var rows: Array = []
	for a_v in actors:
		var a: Dictionary = a_v if a_v is Dictionary else {}
		var max_hp := int((a.get("stats", {}) as Dictionary).get("max_hp", 0))
		var id := str(a.get("id", ""))
		var before := int(damage.get(id, 0))
		var loss := maxi(1, int(ceil(float(max_hp) * hp_share - 0.000001)))
		damage[id] = clampi(before + loss, 0, maxi(max_hp - 1, 0)) if max_hp > 1 else before
		if int(damage[id]) > before:
			rows.append({"echo_id": id, "amount": int(damage[id]) - before, "hp_before": max_hp - before, "hp_after": max_hp - int(damage[id]), "max_hp": max_hp})
	explore_map["stage_damage"] = damage
	return rows


## Combat spawn (D-48, D-57, D-58): lowers a fresh party actor's `current_hp` by its counter, at least 1 left, then erases the
## counter entry. Returns true when an entry was erased, so the caller can write the stage back and request a save.
static func consume_spawn_damage(explore_map: Dictionary, actor: Dictionary) -> bool:
	var damage_v: Variant = explore_map.get("stage_damage", {})
	var id := str(actor.get("id", ""))
	if not (damage_v is Dictionary) or not (damage_v as Dictionary).has(id):
		return false
	var max_hp := int((actor.get("stats", {}) as Dictionary).get("max_hp", 0))
	actor["current_hp"] = maxi(1, max_hp - int((damage_v as Dictionary)[id]))
	(damage_v as Dictionary).erase(id)
	return true


## Sanctum return (D-56): erases every non-empty `stage_damage` in every stage of every realm. Returns how many stages changed.
## Walks the whole save because `realm_id` and `stage_id` can be empty at the Sanctum.
static func clear_all_stage_damage(save_data: Dictionary) -> int:
	var cleared := 0
	var realms_v: Variant = save_data.get("realms", {})
	for realm_v in (realms_v as Dictionary).values() if realms_v is Dictionary else []:
		var stages_v: Variant = (realm_v as Dictionary).get("stages", []) if realm_v is Dictionary else []
		for stage_v in stages_v if stages_v is Array else []:
			var map_v: Variant = (stage_v as Dictionary).get("explore_map", {}) if stage_v is Dictionary else {}
			if map_v is Dictionary and not ((map_v as Dictionary).get("stage_damage", {}) as Dictionary).is_empty():
				(map_v as Dictionary)["stage_damage"] = {}
				cleared += 1
	return cleared


## The party steps on `entered` (from `from_cell`). `fx` carries: hazard_cfg, move_cfg (data.combat.movement.hazards), walkable,
## bounds, ledger (one per Advance), save_data, bands, logger, t, realm_seed, stage_index, turn.
## A hidden hazard that was not known is a missed one: it becomes known. Either way the known copy gets `triggered: true`.
## Returns {hit, stop, slip (a cell or {}), note, ledger}; note is "" when nothing happened (a burn already spent this Advance).
## An unstable hazard adds `trap` (true: call spring_trap after the slip-cell fog lift) and `hazard_id`.
static func trigger_entry(explore_map: Dictionary, entered: Dictionary, from_cell: Dictionary, step_index: int, fx: Dictionary) -> Dictionary:
	var out := {"hit": false, "stop": false, "slip": {}, "note": "", "ledger": fx["ledger"]}
	var hazard: Dictionary = {}
	for h_v in explore_map.get("hidden_hazards", []):
		if _cell_dist(entered, h_v) == 0:
			hazard = h_v
			break
	if hazard.is_empty():
		return out
	out["hit"] = true
	var type := str(hazard.get("type", ""))
	var known: Array = explore_map.get("known_hazards", [])
	var record: Dictionary = {}
	var missed := true
	for k_v in known:
		if str((k_v as Dictionary).get("id", "")) == str(hazard.get("id", "")):
			record = k_v
			missed = false
	if record.is_empty():
		record = {"id": str(hazard["id"]), "type": type, "col": int(hazard["col"]), "row": int(hazard["row"]), "triggered": false}
		known.append(record)
		known.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ia := PerceptionScript.hazard_index(a)
			var ib := PerceptionScript.hazard_index(b)
			return ia < ib if ia != ib else str(a.get("id", "")) < str(b.get("id", "")))
		explore_map["known_hazards"] = known
		var beats: Array = explore_map.get("hazard_beats", [])
		beats.append({"col": record["col"], "row": record["row"], "type": type, "step_index": step_index, "mode": "missed", "echo_id": ""})
		explore_map["hazard_beats"] = beats
	record["triggered"] = true
	var effects: Dictionary = (fx["hazard_cfg"] as Dictionary).get("effects", {})
	var context := {"config": fx["move_cfg"], "walkable": fx["walkable"], "bounds": fx["bounds"], "occupied": {}, "from_cell": from_cell,
		"mover_id": "party", "phase": "stage"}
	var facts := [to_fact(hazard)]
	if type == "unstable":
		var stream := "stage.%d.explore.hazard.%d.slip.%d" % [int(fx["stage_index"]), PerceptionScript.hazard_index(hazard), int(fx["turn"])]
		var sit_cells: Dictionary = {}
		for s_v in explore_map.get("situations", []):
			var s: Dictionary = s_v
			if not bool(s.get("resolved", false)) and not bool(s.get("passed", false)):
				sit_cells["%d,%d" % [int(s["pos"]["col"]), int(s["pos"]["row"])]] = true
		out["slip"] = {} if fx.get("no_slip", false) else slip_side_cell(entered, from_cell, fx["walkable"], fx["bounds"],
			CampaignSeed.get_rng_from(int(fx["realm_seed"]), stream), sit_cells,
			float((fx["hazard_cfg"] as Dictionary).get("trap", {}).get("slip_situation_bias", 0.0)),
			CampaignSeed.get_rng_from(int(fx["realm_seed"]), stream + ".bias"))
		out["stop"] = true
		out["note"] = "slipped" if not (out["slip"] as Dictionary).is_empty() else "held"
		# Only a missed trap can spring (D-90: a noticed trap never fires). spring_trap decides the gates.
		out["trap"] = missed and bool(hazard.get("trapped", false)) and not (out["slip"] as Dictionary).is_empty()
		out["hazard_id"] = str(hazard["id"])
	elif type == "binding":
		var r := MovementHazardService.resolve_cell_entry(entered, facts, context, fx["ledger"])
		out["ledger"] = r["hazard_ctx"]
		# The stage reads its own key: the resolver's stop follows the combat config, which must not govern the stage.
		out["stop"] = bool((fx["hazard_cfg"] as Dictionary).get("binding_ends_advance", true))
		out["note"] = "held"
	elif type == "burning":
		var r := MovementHazardService.resolve_end_activation(entered, facts, context, fx["ledger"])
		out["ledger"] = r["hazard_ctx"]
		var burned := false
		for e: Dictionary in r["events"]:
			burned = burned or str(e.get("type", "")) == "hazard.burning.end"
		if not burned:
			return out
		var rows := add_stage_damage(explore_map, SanctumService.get_party_actors_static(fx["save_data"]),
			float((effects.get("burning", {}) as Dictionary).get("hp_share", 0.0)))
		var shown: Array = explore_map.get("hazard_damage", [])
		for row: Dictionary in rows:
			shown.append({"col": int(entered["col"]), "row": int(entered["row"]), "step_index": step_index}.merged(row))
		explore_map["hazard_damage"] = shown
		out["note"] = "burned"
		out["stop"] = bool((fx["hazard_cfg"] as Dictionary).get("burning_ends_advance", true))
	_apply_emotion(fx, type, effects.get(type, {}), int(effects.get("fear_log_threshold", 0)))
	return out


## D-88, D-90: a missed trapped unstable hazard slipped the party onto `slip_cell`. Adds an ambush: a runtime combat
## situation on the slip cell (revealed, not an objective, `ambush: true`), which the arrival check then engages.
## Blocked (the trap is still spent): `fx.ambush_allowed` false (prologue, first realm stage), an unresolved, not passed
## situation ON the slip cell (landing engages that one), or a REVEALED, unresolved, NOT passed situation within
## `trap.ambush_gate_situation_radius` (D-94, D-95). Returns the new id or "".
static func spring_trap(explore_map: Dictionary, hazard_id: String, slip_cell: Dictionary, fx: Dictionary) -> String:
	var hazard: Dictionary = {}
	for h_v in explore_map.get("hidden_hazards", []):
		if str((h_v as Dictionary).get("id", "")) == hazard_id:
			hazard = h_v
	var radius := int(((fx["hazard_cfg"] as Dictionary).get("trap", {}) as Dictionary).get("ambush_gate_situation_radius", 0))
	var blocked := not bool(fx.get("ambush_allowed", false))
	var situations: Array = explore_map.get("situations", [])
	for s_v in situations:
		var s: Dictionary = s_v
		var d := _cell_dist(slip_cell, s["pos"])
		if bool(s.get("resolved", false)):
			continue
		var on_cell_blocks := d == 0 and not bool(s.get("passed", false))
		if on_cell_blocks or (d > 0 and d <= radius and bool(s.get("revealed", false)) and not bool(s.get("passed", false))):
			blocked = true
	hazard["trapped"] = false
	for k_v in explore_map.get("known_hazards", []):
		if str((k_v as Dictionary).get("id", "")) == hazard_id:
			(k_v as Dictionary)["trapped"] = not blocked
	var index := PerceptionScript.hazard_index(hazard)
	if blocked:
		(fx["logger"] as StructuredLogger).info(int(fx["t"]), "stage.hazard.trap_blocked", "Trap spent without an ambush", {"hazard_id": hazard_id})
		return ""
	var id := "ambush.%d.%d" % [index, int(fx["turn"])]
	var sit := SituationModel.make(id, SituationModel.TYPE_COMBAT, int(slip_cell["col"]), int(slip_cell["row"]),
		CampaignSeed.get_rng_from(int(fx["realm_seed"]), "stage.%d.explore.hazard.%d.ambush.%d" % [int(fx["stage_index"]), index, int(fx["turn"])]).randi(), false)
	sit["revealed"] = true
	sit["ambush"] = true
	situations.append(sit)
	explore_map["situations"] = situations
	for b_v in explore_map.get("hazard_beats", []):
		var b: Dictionary = b_v
		if str(b.get("mode", "")) == "missed" and _cell_dist(b, hazard) == 0:
			b["trapped"] = true
	(fx["logger"] as StructuredLogger).info(int(fx["t"]), "stage.hazard.ambush", "Trap sprang an ambush", {"hazard_id": hazard_id, "situation_id": id})
	return id


## Fear and morale on every active party Echo, through `EmotionService` (cause `stage.hazard.<type>`, D-51).
static func _apply_emotion(fx: Dictionary, type: String, delta: Dictionary, fear_threshold: int) -> void:
	var sanctum: Dictionary = (fx["save_data"] as Dictionary).get("sanctum", {})
	var party_ids: Array = sanctum.get("active_party_ids", [])
	for echo_v in sanctum.get("roster", []):
		var echo: Dictionary = echo_v
		if not party_ids.has(str(echo.get("id", ""))):
			continue
		EmotionService.apply_fear_delta(echo, int(delta.get("fear", 0)), "stage.hazard." + type, fear_threshold, fx["logger"], int(fx["t"]),
			echo.get("resilience_traits", []) as Array, MaturityExpressionService.get_expression_band_for_echo(echo, fx["bands"]))
		EmotionService.apply_morale_delta(echo, int(delta.get("morale", 0)), "stage.hazard." + type, fx["logger"], int(fx["t"]))


## TEMPORARY (V2-STAGE-010 B4b, remove with the debug.hazard.* commands). The one place that lists `hidden_hazards` for a dev command.
## Each row: {id, type, col, row, known, triggered}. `triggered` is read from the known copy.
static func debug_list(explore_map: Dictionary) -> Array:
	var known_by_id: Dictionary = {}
	for k_v in explore_map.get("known_hazards", []):
		known_by_id[str((k_v as Dictionary).get("id", ""))] = k_v
	var rows: Array = []
	for h_v in explore_map.get("hidden_hazards", []):
		var h: Dictionary = h_v
		var k: Dictionary = known_by_id.get(str(h.get("id", "")), {})
		rows.append({"id": str(h.get("id", "")), "type": str(h.get("type", "")), "col": int(h.get("col", 0)), "row": int(h.get("row", 0)),
			"known": not k.is_empty(), "triggered": bool(k.get("triggered", false))})
	return rows


## TEMPORARY (B4b). Copies every hidden hazard that is not yet known into `known_hazards` (triggered false). Returns the count added.
static func debug_reveal_all(explore_map: Dictionary) -> int:
	var known: Array = explore_map.get("known_hazards", [])
	var known_ids: Dictionary = {}
	for k_v in known:
		known_ids[str((k_v as Dictionary).get("id", ""))] = true
	var added := 0
	for h_v in explore_map.get("hidden_hazards", []):
		var h: Dictionary = h_v
		if not known_ids.has(str(h.get("id", ""))):
			known.append({"id": str(h.get("id", "")), "type": str(h.get("type", "")), "col": int(h.get("col", 0)), "row": int(h.get("row", 0)), "triggered": false})
			added += 1
	known.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia := PerceptionScript.hazard_index(a)
		var ib := PerceptionScript.hazard_index(b)
		return ia < ib if ia != ib else str(a.get("id", "")) < str(b.get("id", "")))
	explore_map["known_hazards"] = known
	return added


## TEMPORARY (B4b). Adds a hidden hazard with the next free id `haz.N`. Returns the new id, or "" and sets `err` in `out_err[0]`.
## Refuses the party cell, a situation cell and, with `hazard_cfg` (data.stages.hazards), the placement minimums
## `min_from_situation` (per type when `min_from_situation_by_type` has the type) and `min_between_same` / `min_between_other` by type (Chebyshev). No open-ground check.
static func debug_place(explore_map: Dictionary, type: String, col: int, row: int, out_err: Array, hazard_cfg: Dictionary = {}) -> String:
	if not ["unstable", "binding", "burning"].has(type):
		out_err.append("unknown_type")
		return ""
	var walkable := ActiveStageService.explore_walkable(explore_map)
	if not walkable.has("%d,%d" % [col, row]):
		out_err.append("cell_not_walkable")
		return ""
	var pc_v: Variant = hazard_cfg.get("placement", {})
	var pc: Dictionary = pc_v if pc_v is Dictionary else {}
	var cell := {"col": col, "row": row}
	var party_v: Variant = explore_map.get("party_pos", {})
	if party_v is Dictionary and _cell_dist(cell, party_v) == 0:
		out_err.append("party_cell")
		return ""
	for s_v in explore_map.get("situations", []):
		var s: Dictionary = s_v if s_v is Dictionary else {}
		var sp: Dictionary = s.get("pos", s) if s.get("pos", s) is Dictionary else s
		var by_type: Dictionary = pc.get("min_from_situation_by_type", {}) if pc.get("min_from_situation_by_type", {}) is Dictionary else {}
		if _cell_dist(cell, sp) < maxi(int(by_type.get(type, pc.get("min_from_situation", 0))), 1):
			out_err.append("too_close_to_situation")
			return ""
	var hidden: Array = explore_map.get("hidden_hazards", [])
	var next_index := 0
	for h_v in hidden:
		var h: Dictionary = h_v
		if int(h.get("col", -1)) == col and int(h.get("row", -1)) == row:
			out_err.append("cell_already_has_hazard")
			return ""
		if _cell_dist(cell, h) < int(pc.get("min_between_same" if str(h.get("type", "")) == type else "min_between_other", 0)):
			out_err.append("too_close_to_hazard")
			return ""
		next_index = maxi(next_index, PerceptionScript.hazard_index(h) + 1)
	var id := "haz.%d" % next_index
	hidden.append({"id": id, "type": type, "col": col, "row": row})
	explore_map["hidden_hazards"] = hidden
	return id


## D-90 gate: no ambush in the prologue, nor in stage index 0 of the player's first real realm (run_index 0).
static func ambush_allowed(realm_id: String, run_index: int, stage_index: int) -> bool:
	return not RealmService.is_prologue_run(realm_id) and not (run_index == 0 and stage_index == 0)


## TEMPORARY (V2-STAGE-010, remove with the debug.hazard.* commands, D-94). Places a hidden TRAPPED unstable hazard on a
## cell next to the party, through `debug_place` (same refusals). Tries the heading cell first, then the other neighbours
## in (col, row) order. A cell needs a legal step from the party and at least one legal side cell for the slip.
## Returns the id, or "" and sets `err` ("no_party_cell" or "no_free_cell").
static func debug_place_trap(explore_map: Dictionary, hazard_cfg: Dictionary, err: Array) -> String:
	var party_v: Variant = explore_map.get("party_pos", {})
	if not (party_v is Dictionary) or (party_v as Dictionary).is_empty():
		err.append("no_party_cell")
		return ""
	var party := {"col": int((party_v as Dictionary).get("col", 0)), "row": int((party_v as Dictionary).get("row", 0))}
	var walkable := ActiveStageService.explore_walkable(explore_map)
	var bounds := {"w": int(explore_map.get("width", 0)), "h": int(explore_map.get("height", 0))}
	var cells: Array = []
	var heading := ActiveStageService.stage_party_heading(explore_map)
	if not heading.is_empty():
		cells.append({"col": party["col"] + signi(int(heading["col"])), "row": party["row"] + signi(int(heading["row"]))})
	for dc in [-1, 0, 1]:
		for dr in [-1, 0, 1]:
			cells.append({"col": party["col"] + dc, "row": party["row"] + dr})
	for cell: Dictionary in cells:
		if not StageTerrain.is_legal_edge(party, cell, walkable, bounds):
			continue
		var dc: int = int(cell["col"]) - int(party["col"])
		var dr: int = int(cell["row"]) - int(party["row"])
		var has_side := false
		for side: Vector2i in [Vector2i(-dr, dc), Vector2i(dr, -dc)]:
			has_side = has_side or StageTerrain.is_legal_edge(cell, {"col": int(cell["col"]) + side.x, "row": int(cell["row"]) + side.y}, walkable, bounds)
		var ignored: Array = []
		if has_side:
			var id := debug_place(explore_map, "unstable", int(cell["col"]), int(cell["row"]), ignored, hazard_cfg)
			if id != "":
				for h_v in explore_map["hidden_hazards"]:
					if str((h_v as Dictionary)["id"]) == id:
						(h_v as Dictionary)["trapped"] = true
				return id
	err.append("no_free_cell")
	return ""
