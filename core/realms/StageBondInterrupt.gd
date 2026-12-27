extends RefCounted
## The bond stop on the path (V2-BOND-004 C3; D-12, D-26, D-42, D-43). Pure static, draws nothing itself, no clock.
## Saved keys exist only while they mean something, so a path with no distress saves the same map as before:
##   explore_map.bond_rescue_gains        { "a|b": rescue gain so far on this path } (gain limit, C5), written by a rescue
##   explore_map.pending_bond_interrupt  { echo_id, cause, candidates: [{ echo_id, band, reluctant }], col, row, turn,
##                                         deferred_situation_id, back: { col, row } | {} (the Go back cell, D-141),
##                                         no_helper: true } (only on a low-health stop without a friend, V2-PROG-017 D-18)
##   explore_map.bond_interrupt_cooldown  walking Advances left before a new bond stop may fire (erased at 0)
##   explore_map.bond_tending_advances    Advances left that take no step after a rescue (erased at 0)
##   explore_map.benched_echo_ids         Echoes abandoned on this path (C8; D-26, D-41): no fight seat until the path ends
## Guard: "party:<echo_id>" in explore_map.stop_events_seen, one stop per Echo until a return home or a Sanctum entry (D-82).
## Ceiling: "override:<echo_id>" in explore_map.stop_events_seen counts that Echo's overrides, reset at the same two points (C7, D-46, D-82).

const PENDING_KEY := "pending_bond_interrupt"
const COOLDOWN_KEY := "bond_interrupt_cooldown"
const TENDING_KEY := "bond_tending_advances"
const GUARD_PREFIX := "party:"
const OVERRIDE_PREFIX := "override:"
const GAINS_KEY := "bond_rescue_gains"
const BENCH_KEY := "benched_echo_ids"
const DEFAULT_COOLDOWN := 3
## Lines an Echo speaks after the answer (D-145). APPROVED (Jeff 2026-12-22, D-155). {them} is the distressed Echo.
const ANSWER_LINES: Dictionary = {
	"rescued": "Thanks. I need to rest.",
	"friend_rescue": "We've got you.",
	"reluctant": "All right. We go back.",
	# Go back with no Echo who helped. APPROVED (Jeff 2026-12-23, D-176).
	"rescued_alone": "I need to rest.",
	# By the stop record's cause; "damage" is low health. APPROVED (Jeff 2026-12-23, D-175; health lines V2-PROG-017 D-28).
	"left_behind_fear": "My nerves are shot. Go on without me.",
	"left_behind_damage": "I'm worn down. Go on without me.",
	"left_behind_both": "I'm worn down and my nerves are shot. Go on without me.",
	"friend_abandon": "I hate leaving {them} here.",
	"turn_back": "No. We don't go without {them}.",
}
const COST_BANDS: Array = ["light", "heavy", "severe"]
## Band by the stop record's cause (p1 group 6, ASSUMED mapping): fear only light, low health only heavy, both severe.
const CAUSE_BAND: Dictionary = { "fear": 0, "damage": 1, "both": 2 }


## Runs once per Advance, after the walk and the arrival check. Returns the new pending record, or {}.
## Cost order (handoff PERFORMANCE): flag, cooldown, the O(party) distress scan; pair reads only after a distress.
## A popup that the same Advance queued moves into the record (D-42: one blocker at a time); `finish` gives it back.
static func after_walk(explore_map: Dictionary, save_data: Dictionary, config_service: ConfigService, walked: bool,
		logger: StructuredLogger, t: int, realm_seed: int, stage_id: String) -> Dictionary:
	var bi_cfg := ConfigService.get_stage_bond_interrupt_cfg(config_service)
	if not bool(bi_cfg.get("enabled", false)):
		return {}
	if explore_map.has(COOLDOWN_KEY):
		if walked:
			var left := int(explore_map[COOLDOWN_KEY]) - 1
			if left > 0:
				explore_map[COOLDOWN_KEY] = left
			else:
				explore_map.erase(COOLDOWN_KEY)
		return {}
	var party := party_of(save_data)
	var losses := HealthService.path_losses(save_data)
	var cfg_data := ConfigService.get_balance_data(config_service)
	var rolls := HealthService.stop_rolls(losses, realm_seed, stage_id)
	var distressed := BondService.distressed_ids(party, losses, cfg_data, rolls)
	if distressed.is_empty():
		return {}
	var seen: Dictionary = explore_map.get("stop_events_seen", {}) if explore_map.get("stop_events_seen", {}) is Dictionary else {}
	var sanctum: Dictionary = save_data.get("sanctum", {}) if save_data.get("sanctum", {}) is Dictionary else {}
	var bonds: Array = sanctum.get("bonds", []) if sanctum.get("bonds", []) is Array else []
	var bond_cfg := ConfigService.get_bond_cfg(config_service)
	# Guarded Echoes and frightened Echoes without a friend are dropped before the fold, so one of them cannot hide another
	# Echo for the whole path. Low health needs no friend (V2-PROG-017 D-18), and the last Echo that is not Out needs none (D-176).
	# A solo party gets no stop: `distressed_ids` needs 2 Echoes.
	var out := out_ids(save_data, explore_map)
	var standing: Array = party.map(func(e: Dictionary) -> String: return str(e.get("id", ""))) \
		.filter(func(id: String) -> bool: return not out.has(id))
	var eligible: Array = []
	var causes: Dictionary = {}
	for e: Dictionary in party:
		var id := str(e.get("id", ""))
		if not distressed.has(id) or out.has(id) or seen.has(GUARD_PREFIX + id):
			continue
		var cause_of := str(BondService.distress_of(e, losses, cfg_data, rolls)["cause"])
		if cause_of != "fear" or standing == [id] or _has_friend(id, party, bonds, bond_cfg):
			eligible.append(id)
			causes[id] = cause_of
	var ctx := { "party": party, "bonds": bonds, "cfg_data": cfg_data }
	var echo_id := BondService.strongest_distress(eligible, party, ctx, bond_cfg)
	if echo_id.is_empty():
		return {}
	# An Echo that is Out is no candidate, though a friend who is Out still lets a stop fire.
	var candidates: Array = []
	for row_v in BondService.pulls_for(echo_id, party, ctx, bond_cfg):
		var row: Dictionary = row_v
		if out.has(str(row["rescuer_id"])):
			continue
		candidates.append({ "echo_id": str(row["rescuer_id"]), "band": str(row["band"]), "reluctant": bool(row["reluctant"]) })
	var cause := str(causes[echo_id])
	var pos: Dictionary = explore_map.get("party_pos", {}) if explore_map.get("party_pos", {}) is Dictionary else {}
	var record := {
		"echo_id": echo_id, "cause": cause, "candidates": candidates,
		"col": int(pos.get("col", 0)), "row": int(pos.get("row", 0)), "turn": int(explore_map.get("turn_count", 0)),
		"deferred_situation_id": str(explore_map.get("pending_situation_id", "")),
		# Saved here because a re-entry erases the walk fields while the stop still waits.
		"back": cell_before(explore_map),
	}
	if not candidates.is_empty() and not _has_friend(echo_id, party, bonds, bond_cfg):
		record["no_helper"] = true
	explore_map["pending_situation_id"] = ""
	seen[GUARD_PREFIX + echo_id] = true
	explore_map["stop_events_seen"] = seen
	explore_map[PENDING_KEY] = record
	logger.info(t, "stage.bond_interrupt.stop", "A distressed Echo holds the party", {
		"echo_id": echo_id, "cause": cause, "turn": record["turn"], "deferred_situation_id": record["deferred_situation_id"] })
	return record


## The cell the party stood on just before its present cell in the walk just made; {} when no step was walked.
## `last_traveled_path` holds destinations only, so a one-cell walk reads `last_traveled_origin`.
static func cell_before(explore_map: Dictionary) -> Dictionary:
	var path_v: Variant = explore_map.get("last_traveled_path", [])
	var path: Array = path_v if path_v is Array else []
	if path.is_empty():
		return {}
	var cell_v: Variant = path[path.size() - 2] if path.size() > 1 else explore_map.get("last_traveled_origin", {})
	if not (cell_v is Dictionary) or (cell_v as Dictionary).is_empty():
		return {}
	return { "col": int((cell_v as Dictionary).get("col", 0)), "row": int((cell_v as Dictionary).get("row", 0)) }


## Why Go back cannot move the party onto `record.back`, or "". Call it after `finish`.
## "held_popup": a popup the stop held back belongs to the present cell, so the party stays with it.
static func step_back_refusal(explore_map: Dictionary, record: Dictionary) -> String:
	var to_v: Variant = record.get("back", {})
	var to: Dictionary = to_v if to_v is Dictionary else {}
	if to.is_empty():
		return "no_walk"
	if not str(explore_map.get("pending_situation_id", "")).is_empty():
		return "held_popup"
	var cell := ActiveStageService.stage_integer_cell(to)
	var bounds := { "w": int(explore_map.get("width", 0)), "h": int(explore_map.get("height", 0)) }
	if not StageTerrain.is_legal_edge(ActiveStageService.stage_integer_cell(explore_map.get("party_pos", {})), cell,
			ActiveStageService.explore_walkable(explore_map), bounds):
		return "blocked"
	for h_v in explore_map.get("known_hazards", []):
		if ActiveStageService.stage_integer_cell(h_v) == cell:
			return "hazard"
	for s_v in explore_map.get("situations", []):
		var s: Dictionary = s_v
		if not bool(s.get("resolved", false)) and not bool(s.get("passed", false)) \
				and ActiveStageService.stage_integer_cell(s.get("pos", {})) == cell:
			return "situation"
	return ""


## Go back (D-141): the party moves one cell back, or stays. Returns { from, to }, or {} when it stayed.
## It runs no entry effect. The walk fields are emptied: they describe the cell the party left, and a stored
## backward step would turn the heading of the next target choice away from the goal.
static func step_back(explore_map: Dictionary, record: Dictionary, logger: StructuredLogger, t: int) -> Dictionary:
	var reason := step_back_refusal(explore_map, record)
	if not reason.is_empty():
		logger.info(t, "stage.bond_interrupt.step_back_stayed", "The party did not move back", { "reason_key": reason })
		return {}
	var from := ActiveStageService.stage_integer_cell(explore_map.get("party_pos", {}))
	var to := ActiveStageService.stage_integer_cell(record["back"])
	explore_map["party_pos"] = to.duplicate()
	explore_map["last_traveled_path"] = []
	explore_map["last_traveled_origin"] = {}
	explore_map["hazard_beats"] = []
	explore_map["hazard_damage"] = []
	explore_map["travel_bark"] = {}
	explore_map["travel_snippet"] = ""
	explore_map["last_stop"] = {}
	explore_map["travel_why"] = {}
	logger.info(t, "stage.bond_interrupt.step_back", "The party moved one cell back", { "from": from, "to": to })
	return { "from": from, "to": to }


## The one-time answer result for the snapshot (`data.bond_answer`): ids, numbers and names, never saved.
## `info` is the handler's outcome info; `bond_change` is a `BondCardChanges.biggest_change` result.
static func answer_view(record: Dictionary, choice: String, info: Dictionary, bond_change: Dictionary) -> Dictionary:
	var override: Dictionary = info.get("override", {})
	var out := {
		"choice": choice, "applied": "rescue" if choice == "rescue" or not override.is_empty() else "abandon",
		"echo_id": str(record.get("echo_id", "")), "step": (info.get("step", {}) as Dictionary).duplicate(true),
		"reluctant_ids": (info.get("rescuers", []) as Array) \
			.filter(func(r: Dictionary) -> bool: return r["result"] == "forced") \
			.map(func(r: Dictionary) -> String: return str(r["echo_id"])),
	}
	if info.has("cost"):
		var cost: Dictionary = info["cost"]
		out["cost"] = { "ase": cost["ase_lost"], "ekwan": cost["ekwan_lost"], "tending": cost["tending"] }
	if not override.is_empty():
		out["turned_back"] = { "echo_id": str(override.get("echo_id", "")), "fear_delta": int(info.get("fear_change", 0)) }
	if not bond_change.is_empty():
		out["bond_change"] = bond_change
	return out


## One `ANSWER_LINES` entry with {them} fitted to the distressed Echo. `party` is roster Echoes.
static func spoken_line(key: String, distressed_id: String, party: Array) -> String:
	return str(ANSWER_LINES[key]).replace("{them}", BondService.them_word(distressed_id, party))


## Who speaks after the answer: [{ echo_id, line }] for StageBarks. `info` is the outcome info and `bonds` the records
## from BEFORE the answer. A forced Echo (lowest strength) speaks instead of the rescued one, and then not as the friend.
## The friend is the strongest candidate of the stop `record` not in `benched`; ties keep party order. An Echo that was
## Out at the stop never speaks, even when a Sanctum entry has cleared the bench since (D-82, D-176).
static func answer_lines(info: Dictionary, distressed_id: String, party: Array, bonds: Array, bond_cfg: Dictionary,
		benched: Array, record: Dictionary) -> Array:
	var rescue := str(info.get("situation", "")) == "distress_rescue"
	var forced: Array = (info.get("rescuers", []) as Array) \
		.filter(func(r: Dictionary) -> bool: return r["result"] == "forced") \
		.map(func(r: Dictionary) -> String: return str(r["echo_id"]))
	var reluctant := ""
	var lowest := 0
	for e_v in party:
		var id := str((e_v as Dictionary).get("id", ""))
		if not forced.has(id):
			continue
		var strength := int(BondService.view(bonds, bond_cfg, id, distressed_id)["strength"])
		if reluctant.is_empty() or strength < lowest:
			reluctant = id
			lowest = strength
	var candidates: Array = (record.get("candidates", []) as Array).map(func(c: Dictionary) -> String: return str(c["echo_id"]))
	var friend := ""
	var highest := 0
	for e_v in party:
		var id := str((e_v as Dictionary).get("id", ""))
		if not candidates.has(id) or id == reluctant or benched.has(id):
			continue
		var pair: Dictionary = BondService.view(bonds, bond_cfg, id, distressed_id)
		if str(pair["type"]) == "friend" and (friend.is_empty() or int(pair["strength"]) > highest):
			friend = id
			highest = int(pair["strength"])
	var first := distressed_id
	var first_key := "left_behind_" + str(record.get("cause", ""))
	if rescue:
		first_key = "rescued_alone" if (info.get("rescuers", []) as Array).is_empty() else "rescued"
	if not reluctant.is_empty():
		first = reluctant
		first_key = "reluctant"
	var out: Array = [{ "echo_id": first, "line": spoken_line(first_key, distressed_id, party) }]
	if not friend.is_empty():
		out.append({ "echo_id": friend, "line": spoken_line("friend_rescue" if rescue else "friend_abandon", distressed_id, party) })
	return out


## Ends the pending stop: gives back a deferred popup whose situation is still open, then starts the cooldown.
## C4 resolves through this. The tending Advance takes no step, so it does not count down (D-43).
static func finish(explore_map: Dictionary, config_service: ConfigService) -> void:
	var record: Dictionary = explore_map.get(PENDING_KEY, {}) if explore_map.get(PENDING_KEY, {}) is Dictionary else {}
	explore_map.erase(PENDING_KEY)
	_give_back_deferred(explore_map, record)
	var n := clampi(int(ConfigService.get_stage_bond_interrupt_cfg(config_service).get("cooldown_advances", DEFAULT_COOLDOWN)), 1, 12)
	explore_map[COOLDOWN_KEY] = n


## Keep going was chosen: the Echo that acts against it (BondService.override_pick), or {}. A pick spends one of its
## overrides. The count resets on a return home and a Sanctum entry (D-82), so the ceiling does not outlive them.
static func claim_override(record: Dictionary, explore_map: Dictionary, save_data: Dictionary, config_service: ConfigService) -> Dictionary:
	var seen: Dictionary = explore_map.get("stop_events_seen", {}) if explore_map.get("stop_events_seen", {}) is Dictionary else {}
	var used: Dictionary = {}
	for key: String in seen.keys():
		if key.begins_with(OVERRIDE_PREFIX):
			used[key.trim_prefix(OVERRIDE_PREFIX)] = int(seen[key])
	var sanctum: Dictionary = save_data.get("sanctum", {}) if save_data.get("sanctum", {}) is Dictionary else {}
	var bonds: Array = sanctum.get("bonds", []) if sanctum.get("bonds", []) is Array else []
	var pick := BondService.override_pick(record, party_of(save_data), bonds, ConfigService.get_bond_cfg(config_service), used)
	if not pick.is_empty():
		var id := str(pick["echo_id"])
		seen[OVERRIDE_PREFIX + id] = int(used.get(id, 0)) + 1
		explore_map["stop_events_seen"] = seen
	return pick


static func _give_back_deferred(explore_map: Dictionary, record: Dictionary) -> void:
	var deferred := str(record.get("deferred_situation_id", ""))
	if deferred.is_empty():
		return
	for s_v in explore_map.get("situations", []):
		if s_v is Dictionary and str((s_v as Dictionary).get("id", "")) == deferred and not bool((s_v as Dictionary).get("resolved", false)):
			explore_map["pending_situation_id"] = deferred


## Erases the guard and override keys from `seen` (D-82). Other keys belong to other stories and stay. Returns how many went.
static func erase_guards(seen: Dictionary) -> int:
	var n := 0
	for key: String in seen.keys():
		if key.begins_with(GUARD_PREFIX) or key.begins_with(OVERRIDE_PREFIX):
			seen.erase(key)
			n += 1
	return n


## Re-entry (D-82): a pending stop whose distressed Echo left the party is dropped. No bond change, no cost, no bench,
## no cooldown. A popup the stop held back is given back. Returns true when a record was dropped.
static func drop_stale_stop(explore_map: Dictionary, save_data: Dictionary, logger: StructuredLogger, t: int) -> bool:
	var record_v: Variant = explore_map.get(PENDING_KEY, null)
	if not (record_v is Dictionary) or _party_ids(save_data).has(str((record_v as Dictionary).get("echo_id", ""))):
		return false
	explore_map.erase(PENDING_KEY)
	_give_back_deferred(explore_map, record_v)
	if logger != null:
		logger.info(t, "stage.bond_interrupt.stale_dropped", "The distressed Echo left the party: the stop is dropped",
			{ "echo_id": str((record_v as Dictionary).get("echo_id", "")) })
	return true


## Roster Echoes in active_party_ids order (the order the candidates keep).
static func party_of(save_data: Dictionary) -> Array:
	var sanctum: Dictionary = save_data.get("sanctum", {}) if save_data.get("sanctum", {}) is Dictionary else {}
	var roster: Array = sanctum.get("roster", []) if sanctum.get("roster", []) is Array else []
	var out: Array = []
	for id_v in (sanctum.get("active_party_ids", []) if sanctum.get("active_party_ids", []) is Array else []):
		for e_v in roster:
			if e_v is Dictionary and str((e_v as Dictionary).get("id", "")) == str(id_v):
				out.append(e_v)
				break
	return out


# ── The bench (C8; D-26, D-36, D-41) ────────────────────────────────────────────

static func benched_ids(explore_map: Dictionary) -> Array:
	var v: Variant = explore_map.get(BENCH_KEY, [])
	return v if v is Array else []


## Sanctum entry (D-81, D-82): erases the bench, the guard and the override count in every stage of every realm. Returns how many stages changed. Idempotent.
static func clear_path_state(save_data: Dictionary) -> int:
	var cleared := 0
	var realms_v: Variant = save_data.get("realms", {})
	for realm_v in (realms_v as Dictionary).values() if realms_v is Dictionary else []:
		var stages_v: Variant = (realm_v as Dictionary).get("stages", []) if realm_v is Dictionary else []
		for stage_v in stages_v if stages_v is Array else []:
			var map_v: Variant = (stage_v as Dictionary).get("explore_map", {}) if stage_v is Dictionary else {}
			if not (map_v is Dictionary):
				continue
			var changed := (map_v as Dictionary).erase(BENCH_KEY)
			var seen_v: Variant = (map_v as Dictionary).get("stop_events_seen", {})
			if seen_v is Dictionary and erase_guards(seen_v) > 0:
				changed = true
			if changed:
				cleared += 1
	return cleared


## The party Echoes that are Out, in party order: benched on this path, or fallen in a fight since the Sanctum
## (V2-PROG-017 D-03). They take no fight seat, cannot help and do not burn. The one answer to "who is Out".
## `seated` (the actors of a fight) leaves out the Echoes that have a seat in it: one that falls in this fight is on
## the board and in its rows already.
static func out_ids(save_data: Dictionary, explore_map: Dictionary, seated: Array = []) -> Array:
	var benched := benched_ids(explore_map)
	var on_board: Dictionary = {}
	for a_v: Variant in seated:
		if a_v is Dictionary:
			on_board[str((a_v as Dictionary).get("id", ""))] = true
	var fallen: Dictionary = {}
	for echo: Dictionary in party_of(save_data):
		if HealthService.is_fallen(echo):
			fallen[str(echo.get("id", ""))] = true
	return _party_ids(save_data).filter(func(id: String) -> bool:
		return (benched.has(id) or fallen.has(id)) and not on_board.has(id))


## out_ids for a stage record; {} works (no stage).
static func out_in_stage(save_data: Dictionary, stage: Dictionary, seated: Array = []) -> Array:
	var map_v: Variant = stage.get("explore_map", {})
	return out_ids(save_data, map_v if map_v is Dictionary else {}, seated)


## True when nobody of the party can fight.
static func party_is_out(save_data: Dictionary, stage: Dictionary) -> bool:
	var party := _party_ids(save_data)
	return not party.is_empty() and out_in_stage(save_data, stage).size() == party.size()


## Benches `echo_id` for the rest of the path. True when every party Echo is now Out.
static func bench(explore_map: Dictionary, save_data: Dictionary, echo_id: String) -> bool:
	var ids: Array = benched_ids(explore_map).duplicate()
	if not ids.has(echo_id):
		ids.append(echo_id)
	explore_map[BENCH_KEY] = ids
	return party_is_out(save_data, { "explore_map": explore_map })


## The health fields of an Echo that is Out, with why: "fell" (until the Sanctum) wins over "stayed" (this path).
static func out_view(echo: Dictionary, health_cfg: Dictionary) -> Dictionary:
	var view := HealthService.view(echo, health_cfg)
	view["out_reason"] = view.get("out_reason", "stayed")
	return view


## The out cards of the fight bar (D-54): one row per party Echo that is Out and has no seat. `seat` is its index in the
## party order. Health is the value she would start the fight with; `out_reason` is "fell" or "stayed".
static func benched_cards(save_data: Dictionary, stage: Dictionary, health_cfg: Dictionary, seated: Array = []) -> Array:
	var ids := out_in_stage(save_data, stage, seated)
	if ids.is_empty():
		return []
	var party_ids := _party_ids(save_data)
	var out: Array = []
	for e_v in party_of(save_data):
		var id := str((e_v as Dictionary).get("id", ""))
		if not ids.has(id):
			continue
		var actor := EchoActor.from_echo(e_v)
		var card := { "id": id, "name": str(actor.get("name", "")), "calling_origin": str(actor.get("calling_origin", "")),
			"seat": party_ids.find(id), "emotional_status": EmotionStatusLean.status_of(actor) }
		card.merge(out_view(e_v, health_cfg))
		out.append(card)
	return out


## The party Echoes that are Out and have no seat as Resolve actor rows (D-110): the four fields of the party preview row and `out_view`. A Resolve
## card builder marks them "out" with `ResolveSnapshotBuilder.add_out_marks`. Party order; [] for a stage with no bench.
static func benched_out_rows(save_data: Dictionary, stage: Dictionary, health_cfg: Dictionary, seated: Array = []) -> Array:
	var ids := out_in_stage(save_data, stage, seated)
	var rows: Array = []
	if ids.is_empty():
		return rows
	for e_v in party_of(save_data):
		if not ids.has(str((e_v as Dictionary).get("id", ""))):
			continue
		var actor := EchoActor.from_echo(e_v)
		var row := { "id": str(actor.get("id", "")), "name": str(actor.get("name", "")),
			"calling_origin": str(actor.get("calling_origin", "")), "emotional_status": EmotionStatusLean.status_of(actor) }
		row.merge(out_view(e_v, health_cfg))
		rows.append(row)
	return rows


static func _party_ids(save_data: Dictionary) -> Array:
	var sanctum: Dictionary = save_data.get("sanctum", {}) if save_data.get("sanctum", {}) is Dictionary else {}
	var ids_v: Variant = sanctum.get("active_party_ids", [])
	return (ids_v as Array).map(func(id: Variant) -> String: return str(id)) if ids_v is Array else []


static func _has_friend(echo_id: String, party: Array, bonds: Array, bond_cfg: Dictionary) -> bool:
	for e_v in party:
		var other := str((e_v as Dictionary).get("id", ""))
		if other != echo_id and BondService.type_of(bonds, bond_cfg, echo_id, other) == "friend":
			return true
	return false


# ── The rescue cost (C6; D-18, D-20, D-38, D-43, D-47) ─────────────────────────

## `data.stages.bond_interrupt.cost`, clamped to the p1 ranges; p1 defaults when a key is absent.
static func cost_cfg(cfg_data: Dictionary) -> Dictionary:
	var stages_v: Variant = cfg_data.get("stages", {})
	var bi_v: Variant = (stages_v as Dictionary).get("bond_interrupt", {}) if stages_v is Dictionary else {}
	var c_v: Variant = (bi_v as Dictionary).get("cost", {}) if bi_v is Dictionary else {}
	var c: Dictionary = c_v if c_v is Dictionary else {}
	var shares_v: Variant = c.get("pack_share", {})
	var shares: Dictionary = shares_v if shares_v is Dictionary else {}
	var d_v: Variant = c.get("discount", {})
	var d: Dictionary = d_v if d_v is Dictionary else {}
	var steady_v: Variant = d.get("steady_statuses", ["grounded", "whole", "radiant"])
	return {
		"pack_share": {
			"light": clampf(float(shares.get("light", 0.10)), 0.0, 1.0),
			"heavy": clampf(float(shares.get("heavy", 0.15)), 0.0, 1.0),
			"severe": clampf(float(shares.get("severe", 0.25)), 0.0, 1.0),
		},
		"tending_advances": clampi(int(c.get("tending_advances", 1)), 0, 3),
		"traits_needed": clampi(int(d.get("traits_needed", 2)), 1, 3),
		"anchor_family": str(d.get("anchor_family", "anchor")),
		"steady_statuses": steady_v if steady_v is Array else [],
		"standing_min": int(d.get("standing_min", 6)),
	}


## The three discount traits of the party (p1 group 6). `party` is roster Echoes; `rescued_id` is the distressed Echo.
## anchor: a party Echo whose Calling (calling, else calling_origin) has family `anchor_family`.
## steady: every OTHER party Echo has a status (EmotionStatusLean) in `steady_statuses`.
## standing: the highest party Standing (`rank`) is at least `standing_min`.
static func cost_traits(rescued_id: String, party: Array, cfg_data: Dictionary, cfg: Dictionary) -> Dictionary:
	var calling_v: Variant = cfg_data.get("calling", {})
	var defs_v: Variant = (calling_v as Dictionary).get("definitions", {}) if calling_v is Dictionary else {}
	var defs: Dictionary = defs_v if defs_v is Dictionary else {}
	var anchor := false
	var others := 0
	var calm := 0
	var top_rank := 0
	for e_v in party:
		var e: Dictionary = e_v if e_v is Dictionary else {}
		var calling := str(e.get("calling", ""))
		if calling.is_empty():
			calling = str(e.get("calling_origin", ""))
		var def_v: Variant = defs.get(calling, {})
		anchor = anchor or (def_v is Dictionary and str((def_v as Dictionary).get("family", "")) == str(cfg["anchor_family"]))
		top_rank = maxi(top_rank, int(e.get("rank", 0)))
		if str(e.get("id", "")) == rescued_id:
			continue
		var emotion_v: Variant = e.get("emotion", {})
		others += 1
		if (cfg["steady_statuses"] as Array).has(EmotionStatusLean.status_of_emotion(emotion_v if emotion_v is Dictionary else {})):
			calm += 1
	return { "anchor": anchor, "steady": others > 0 and calm == others, "standing": top_rank >= int(cfg["standing_min"]) }


## The cost of Go back, read from the stop-time state BEFORE any write. Pure.
static func rescue_cost_plan(record: Dictionary, save_data: Dictionary, cfg_data: Dictionary) -> Dictionary:
	var cfg := cost_cfg(cfg_data)
	var base := int(CAUSE_BAND.get(str(record.get("cause", "")), 0))
	var traits := cost_traits(str(record.get("echo_id", "")), party_of(save_data), cfg_data, cfg)
	var held: int = traits.values().count(true)
	var discounted := held >= int(cfg["traits_needed"]) and base > 0
	var band := str(COST_BANDS[base - 1 if discounted else base])
	return {
		"band": band, "base_band": str(COST_BANDS[base]), "traits": traits, "discounted": discounted,
		"pack_share": float((cfg["pack_share"] as Dictionary)[band]), "tending": int(cfg["tending_advances"]),
	}


## Applies a `rescue_cost_plan`: the pack share is lost (EarningsService) and the next `tending` Advances take no step.
## A rescue costs no health (D-152). `turn_count` is not written.
## Returns the numbers for the Resolve card. `shown` is `cost_preview(...)["rescue"]`, read before this call: the card's `ase_lost` and `ekwan_lost` are those scaled numbers. The loss row keeps base units and also stores them as `shown_ase`, `shown_ekwan`.
static func apply_rescue_cost(plan: Dictionary, record: Dictionary, stage: Dictionary, explore_map: Dictionary,
		reward_cfg: Dictionary, logger: StructuredLogger, t: int, shown: Dictionary) -> Dictionary:
	var echo_id := str(record.get("echo_id", ""))
	var share := float(plan["pack_share"])
	var lost := EarningsService.lose_pack_share(stage, "rescue:%d:%s" % [int(record.get("turn", 0)), echo_id], "rescue",
		share, share, reward_cfg, logger, t, shown)
	var tending := int(plan["tending"])
	if tending > 0:
		explore_map[TENDING_KEY] = tending
	var out := {
		"band": plan["band"], "base_band": plan["base_band"], "discounted": plan["discounted"], "traits": (plan["traits"] as Dictionary).duplicate(),
		"ase_lost": int(shown["ase"]), "ekwan_lost": int(shown["ekwan"]), "ase_held": int(lost["ase_held"]), "ekwan_held": int(lost["ekwan_held"]),
		"tending": tending,
	}
	logger.info(t, "stage.bond_interrupt.rescue_cost", "The rescue cost was taken", out)
	return out


## What the two answers would cost NOW, as ids and numbers, for the stop snapshot. Pure: it reads the stop-time state
## and writes nothing. `ase` and `ekwan` are what the rescue takes from the settle preview at the realm scale and
## replay factor (`settle_plan`'s formula), so each is the net drop of that preview, rounded once per side.
## `abandon.bond` is "thinner" when any pair would lose score, else "none".
static func cost_preview(record: Dictionary, save_data: Dictionary, stage: Dictionary, config_service: ConfigService,
		realm_scale: float, replay_factor: float) -> Dictionary:
	var plan := rescue_cost_plan(record, save_data, ConfigService.get_balance_data(config_service))
	var packs := EarningsService.plan(stage, ConfigService.get_rewards_cfg(config_service))
	var k := realm_scale * replay_factor
	var held_ase := maxi(0, int(packs["scaled_ase"]))
	var held_ekwan := maxi(0, int(packs["scaled_ekwan"]))
	var share := float(plan["pack_share"])
	var ase := RewardCalc.round_payout(float(held_ase) * k) - RewardCalc.round_payout(float(held_ase - EarningsService.lost_share(held_ase, share, true)) * k)
	var ekwan := RewardCalc.round_payout(float(held_ekwan) * k) - RewardCalc.round_payout(float(held_ekwan - EarningsService.lost_share(held_ekwan, share, false)) * k)
	var sanctum: Dictionary = save_data.get("sanctum", {}) if save_data.get("sanctum", {}) is Dictionary else {}
	var bonds: Array = sanctum.get("bonds", []) if sanctum.get("bonds", []) is Array else []
	var bond_cfg := ConfigService.get_bond_cfg(config_service)
	# Keep going on the last Echo that is not Out ends the path, and the shared defeat changes the bonds (D-176).
	var out := out_in_stage(save_data, stage)
	var ends_path := _party_ids(save_data).all(func(id: String) -> bool:
		return id == str(record.get("echo_id", "")) or out.has(id))
	var thinner := false
	if ends_path:
		# Run on a copy, so the floor and the cap answer as they will at the leave.
		var defeat: Array = BondService.resolve("soft_defeat", { "party_ids": _party_ids(save_data) }, bonds, bond_cfg)["pair_changes"]
		var after := BondService.apply_pair_changes(bonds.duplicate(true), defeat, bond_cfg)
		for c: Dictionary in defeat:
			var was := int(BondService.get_edge(bonds, c["a"], c["b"]).get("strength", 0))
			thinner = thinner or int(BondService.get_edge(after, c["a"], c["b"]).get("strength", 0)) < was
	else:
		var fall: Dictionary = BondService.resolve("distress_abandon", { "record": record, "party": party_of(save_data) },
			bonds, bond_cfg)
		thinner = (fall["pair_changes"] as Array).any(func(c: Dictionary) -> bool: return int(c["delta"]) < 0)
	return {
		"rescue": { "ase": maxi(ase, 0), "ekwan": maxi(ekwan, 0), "tending": int(plan["tending"]), "band": str(plan["band"]) },
		"abandon": { "benched": not ends_path, "bond": "thinner" if thinner else "none", "ends_path": ends_path },
	}


## Starts an Advance: true when this Advance is a tending one (no step). Counts the tending down.
static func take_tending(explore_map: Dictionary) -> bool:
	if not explore_map.has(TENDING_KEY):
		return false
	var left := int(explore_map[TENDING_KEY]) - 1
	if left > 0:
		explore_map[TENDING_KEY] = left
	else:
		explore_map.erase(TENDING_KEY)
	return true
