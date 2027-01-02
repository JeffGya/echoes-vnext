# res://core/combat/CombatState.gd
# COMBAT-001: Centralized combat state container.
# COMBAT-002: Initiative order added — composite readiness scoring mirroring GridService._placement_score().
# V2-COMBAT-001: "initiative score" renamed to "readiness score" — reflects tactical attributes + emotional readiness.
#
# Readiness formula (per actor):
#   score = (speed * 3 + agi * 2)
#           + archetype_mod + calling_mod + trait_mod + vector_mod
#           + state_mod     (afraid x afraid_points + bold x bold_points, from the status lean)
#           + seed_nudge
#
# Calculated ONCE at combat start. Mid-combat morale recovery does not re-sort.
#
# Shape: {
#   "actors":                  Array,   # deep copy of placed actors at combat start
#   "objective":               String,  # from EncounterContext.resolution_mode
#   "round_counter":           int,     # starts at 0
#   "initiative_order":        Array,   # [{ "id": String, "name": String }, ...] descending score
#   "active_initiative_index": int,     # whose turn it is; always 0 at init; COMBAT-004 advances
# }

class_name CombatState

extends RefCounted

const REQUIRED_FIELDS := [
	"actors",
	"objective",
	"round_counter",
	"initiative_order",
	"active_initiative_index",
]

## Returns a new CombatState dictionary.
## actors is deep-copied so mutations to the source do not propagate.
## initiative_seed: derived from ectx.placement_seed (pass 0 in tests for seed-agnostic checks).
## init_cfg: initiative_cfg(data.combat) from balance.json (pass {} for modifier-free checks).
## stalemate_cfg: data.combat.stalemate from balance.json (pass {} to disable the no-progress
## forced retreat — no_progress_round_limit defaults to 0, which check_end_condition() reads
## as "off").
## pace_cfg: ectx.pace_cfg from EncounterSetupService ({} for a no-pace mode).
static func create(actors: Array, objective: String,
		initiative_seed: int = 0, init_cfg: Dictionary = {},
		objective_params: Dictionary = {}, stalemate_cfg: Dictionary = {},
		pace_cfg: Dictionary = {}) -> Dictionary:
	var state: Dictionary = {
		"actors":                  actors.duplicate(true),
		"objective":               objective,
		"objective_params":        objective_params,
		"round_counter":           0,
		"initiative_order":        _calc_initiative(actors, initiative_seed, init_cfg),
		"active_initiative_index": 0,
		# COMBAT-SEQ: sequential resolution fields — runtime only, not in REQUIRED_FIELDS.
		"current_actor_index":     0,     # pointer into initiative_order for the current round
		"round_phase":             "idle", # "idle" (between rounds) | "in_round" (round active)
		# RECOVER and the shrine rite: contested rounds since the last slowed point, and whether the last round was contested.
		"hold_contest_rounds": 0,
		"hold_contested":      false,
		# V2-STAGE-004 P3b: PURSUE — contain counter and escape flag.
		# Safe defaults for all modes; only PURSUE logic writes to these.
		"contain_counter":    0,
		"quarry_escaped":     false,
		"quarry_id":          _find_quarry_id(actors),
		# V2-STAGE-004 P3c: GUIDE_SPIRIT — escort mode, joined-spirit tracking, destination state.
		# guide_mode/spirit_joins_battle/destination_col/destination_row are seeded via
		# objective_params by EncounterSetupService / EncounterObjectiveSpawnService (runtime decisions made at encounter setup).
		# Safe defaults for all modes; only GUIDE_SPIRIT logic writes to escort_started/destination_reached.
		"guide_mode":           str(objective_params.get("guide_mode", "protect")),
		"spirit_id":            _find_spirit_id(actors),
		"spirit_joins_battle":  bool(objective_params.get("spirit_joins_battle", false)),
		"escort_started":       false,
		"guide_protect_counter": 0,  # guard-to-count: advances only when an echo is within
			#                              escort_radius of the living spirit; NEVER resets (accumulates,
			#                              unlike PROTECT's resetting protect_counter).
			"destination_col":      int(objective_params.get("destination_col", -1)),
		"destination_row":      int(objective_params.get("destination_row", -1)),
		"destination_reached":  false,
		# V2-STAGE-004 P4: temporary-ally death bark guard. Fires once per encounter.
		# Declared here with the other latches so it is not an undeclared runtime key.
		"_ally_killed_barked":  false,
		# V2-COMBAT-003.5: universal no-progress detector. no_progress_streak counts consecutive
		# rounds in which no damage was dealt AND get_progress_watch() produced a board state the
		# fight has already been in. Applies to every objective uniformly — no by-name exemption
		# list — because the watch carries both generic activity and each objective's own clock.
		# _no_progress_seen is the set of watch states already visited; declared here so it is
		# not an undeclared runtime key. Runtime only, never persisted.
		"no_progress_streak":       0,
		"no_progress_round_limit":  int(stalemate_cfg.get("no_progress_round_limit", 0)),
		"_no_progress_seen":        {},
		# Last stand (COMBAT): true from a quiet run of last_stand_streak until damage occurs.
		"last_stand":               false,
		# Pace (docs/stories/pace-reward/design.md). par_rounds 0.0 = no-pace mode. Runtime only.
		# reached_enemy_ids only grows: PaceService.record_reached_enemies() and record_kill()
		# append, nothing removes. ally_killed_enemy_ids: enemies a Temporary Ally or joined
		# spirit killed; out of both sides of the rank (decisions.md D-23).
		"par_rounds":        float(pace_cfg.get("par_rounds", 0.0)),
		"pace_full_ratio":   float(pace_cfg.get("pace_full_ratio", 0.0)),
		"pace_zero_ratio":   float(pace_cfg.get("pace_zero_ratio", 0.0)),
		"reached_enemy_ids": [],
		"ally_killed_enemy_ids": [],
	}
	# ENDURE: the attacks of the schedule; the round 0 arrival is already on the board.
	var arrivals: Array = objective_params.get("arrivals", [])
	if objective == EncounterResolutionModes.ENDURE and not arrivals.is_empty():
		var at_start: int = 0
		while at_start < arrivals.size() and int(arrivals[at_start]["round"]) <= 0:
			at_start += 1
		state["endure_next"] = at_start
		state["total_waves"] = int(objective_params.get("attack_count", 0))
		state["waves_spawned"] = mini(at_start, 1)
		state["all_waves_spawned"] = false
	# Seed with the START-of-combat state, so a round 1 in which literally nothing moved counts
	# as the stall it is.
	record_progress_watch(state, get_progress_watch(actors, objective, state))
	return state


## Returns true if all required fields are present in the dictionary.
static func validate(state: Dictionary) -> bool:
	for f in REQUIRED_FIELDS:
		if not state.has(f):
			return false
	return true


## Calculates readiness order for all actors.
##
## Formula (per actor):
##   score = (speed * 3 + agi * 2)
##           + archetype_mod + calling_mod + trait_mod + vector_mod
##           + state_mod + seed_nudge
##
## state_mod = afraid x afraid_points + bold x bold_points of the status lean (may be a fraction)
## seed_nudge = CampaignSeed.derive_from(seed, actor_id) % 10
## Calculated once at combat start — mid-combat morale recovery does not re-sort.
##
## Sort: descending by score.
## Tiebreak: original list position (stable — echoes before enemies = party list order).
##
## Returns: [{ "id": String, "name": String }, ...]
static func _calc_initiative(actors: Array, seed: int, cfg: Dictionary) -> Array:
	var arch_table: Dictionary   = cfg.get("by_archetype",       {})
	var call_table: Dictionary   = cfg.get("by_calling_origin",  {})
	var trait_table: Dictionary  = cfg.get("by_dominant_trait",  {})
	var vec_table: Dictionary    = cfg.get("by_dominant_vector", {})
	var lean_table: Dictionary   = cfg.get("band_lean",          {})
	var afraid_points: float     = float(cfg.get("afraid_points", 0.0))
	var bold_points: float       = float(cfg.get("bold_points",   0.0))

	# Build scored list with original index for stable tiebreak.
	var scored: Array = []
	for i in range(actors.size()):
		var actor_v: Variant = actors[i]
		if not actor_v is Dictionary:
			continue
		var actor := actor_v as Dictionary

		var spd: int = int(actor.get("speed", 5))
		var stats_v: Variant = actor.get("stats", {})
		var stats: Dictionary = stats_v if stats_v is Dictionary else {}
		var agi: int = int(stats.get("agi", 0))
		var base: int = spd * 3 + agi * 2

		# Archetype modifier.
		var arch_mod: int = int(arch_table.get(str(actor.get("archetype_birth", "")), 0))

		# Calling modifier — V2-PROG-002: prefer confirmed calling over birth origin.
		var _act_confirmed: String = str(actor.get("calling", ""))
		var _call_key: String = _act_confirmed \
			if not _act_confirmed.is_empty() and _act_confirmed != "uncalled" \
			else str(actor.get("calling_origin", ""))
		var call_mod: int = int(call_table.get(_call_key, 0))

		# Dominant trait modifier. All keys in actor.traits are candidates —
		# GridService.dominant_key() scores every key in the dict. The list below is a
		# TIEBREAK ONLY, for equal values (courage > faith > wisdom).
		var traits_v: Variant = actor.get("traits", {})
		var traits: Dictionary = traits_v if traits_v is Dictionary else {}
		var dom_trait: String = GridService.dominant_key(traits, ["courage", "faith", "wisdom"])
		var trait_mod: int = int(trait_table.get(dom_trait, 0))

		# Dominant vector modifier. All ten V2 vectors are candidates —
		# GridService.dominant_key() scores every key in the dict. The list below is a
		# TIEBREAK ONLY, for equal values among all ten.
		var vec_v: Variant = actor.get("vector_scores", {})
		var vectors: Dictionary = vec_v if vec_v is Dictionary else {}
		var dom_vec: String = GridService.dominant_key(vectors, ["vanguard", "seeker", "protector", "pillar", "strategist", "skeptic", "devoted", "opportunist", "mediator", "nurturer"])
		var vec_mod: int = int(vec_table.get(dom_vec, 0))

		# Status at combat start. No composure exists yet, so the lean is unsoftened; the afraid
		# end stays linear here (no afraid_curve_exponent): the numbers check fitted it better.
		var lean: float = EmotionStatusLean.lean(EmotionStatusLean.status_of(actor), lean_table)
		var state_mod: float = EmotionStatusLean.afraid(lean) * afraid_points + EmotionStatusLean.bold(lean) * bold_points

		# Deterministic seed nudge (0-9) for remaining ties.
		var actor_id: String = str(actor.get("id", ""))
		var nudge: int = int(CampaignSeed.derive_from(seed, actor_id) % 10)

		var score: float = base + arch_mod + call_mod + trait_mod + vec_mod + state_mod + nudge

		scored.append({
			"id":    actor_id,
			"name":  str(actor.get("name", "??")),
			"score": score,
			"index": i,
		})

	# Stable descending sort: primary = score DESC, tiebreak = original index ASC.
	scored.sort_custom(func(a, b):
		if a["score"] != b["score"]:
			return a["score"] > b["score"]
		return a["index"] < b["index"]
	)

	# Strip internal fields — return only { id, name }.
	var order: Array = []
	for entry in scored:
		order.append({ "id": entry["id"], "name": entry["name"] })
	return order


## COMBAT-005/006: Returns { "over": bool, "victory": bool, "reason": String }.
## "reason" is "" when not over. Check priority (locked):
##   0. PURSUE quarry_escaped → defeat  (immediate — takes priority over kill-win)
##   0b. GUIDE_SPIRIT spirit_killed → defeat  (immediate — takes priority over kill-win)
##   0c. all_echoes_dead → defeat  (before every win: a party in which nobody stands has lost,
##       also when the last enemy died or the goal was reached in the same round; V2-PROG-017 D-29)
##   0d. GUIDE_SPIRIT destination_reached → victory  (escort win, before kill-win)
##   0e. PURIFY_SHRINE with the rite: shrine_destroyed → defeat  (before both wins)
##   1. all_enemies_defeated → victory  (echoes that kill the last enemy win even if the shrine
##      falls the same round)
##      EXCEPTION: ENDURE while not all_waves_spawned — lull between waves, fight continues.
##      EXCEPTION: a shrine rite while not all_waves_spawned.
##      EXCEPTION: objective_params.all_enemies_defeated_wins == false (RECOVER, PROTECT).
##   2. shrine_destroyed (purify_shrine objective only) → defeat
##   3. PROTECT entity lost → defeat  (structure actor dead)
##   5. RECOVER secured → victory  (hold_counter >= hold_rounds)
##   5b. Shrine rite complete → victory  (hold_counter >= hold_rounds)
##   6. PROTECT guarded → victory  (protect_counter >= duration_turns AND not totem_stolen)
##      OR PROTECT stolen-at-clockout → defeat (reason: "totem_taken")
##   7. ENDURE survived → victory   (round_counter >= duration_turns)
##   8. PURSUE escaped/window → defeat / contained → victory
##   9. GUIDE_SPIRIT (protect mode) survived → victory  (guide_protect_counter >= duration_turns)
##      guide_protect_counter advances only on rounds an echo was within escort_radius of the
##      living spirit (guard-to-count) and never resets — the party must actually reach the spirit.
##   10. No-progress stalemate → forced retreat  (checked LAST, every objective uniformly — see
##       get_progress_watch(); no_progress_streak >= no_progress_round_limit, both stored on
##       combat_state)
##
## combat_state carries round_counter, protect_counter, objective_params, hold_counter,
## no_progress_streak, and no_progress_round_limit.
## Callers that omit combat_state (COMBAT / PURIFY_SHRINE) receive byte-identical results
## to the previous 2-arg signature — no new branches fire for those modes.
static func check_end_condition(actors: Array, objective: String,
		combat_state: Dictionary = {}) -> Dictionary:
	# Read combat_state fields with safe defaults.
	var round_counter: int     = int(combat_state.get("round_counter", 0))
	var obj_params: Dictionary = combat_state.get("objective_params", {})
	var hold_counter: int      = int(combat_state.get("hold_counter", 0))

	# 0. PURSUE: quarry_escaped is an immediate defeat — takes priority over kill-win.
	if objective == EncounterResolutionModes.PURSUE and bool(combat_state.get("quarry_escaped", false)):
		return { "over": true, "victory": false, "reason": "quarry_escaped" }

	# 0b. GUIDE_SPIRIT: spirit death is an immediate defeat — takes priority over kill-win.
	if objective == EncounterResolutionModes.GUIDE_SPIRIT:
		var _gs_spirit: Dictionary = _find_spirit(actors)
		if not _gs_spirit.is_empty() and _gs_spirit.get("is_dead", false):
			return { "over": true, "victory": false, "reason": "spirit_killed" }

	# 0c. Defeat: every Echo of the party has fallen. Runs before every win: a goal reached in the
	# same round is no win when nobody stands (V2-PROG-017 D-29).
	# A joined GUIDE_SPIRIT combatant has faction "echo" + is_spirit true, but it must never
	# keep a wiped party "alive" — exclude it so a dead party still triggers all_echoes_dead.
	# V2-STAGE-004 Phase 4 (S12): a joined Temporary Ally (is_ally true) gets the same
	# exclusion — party wipe is defeat even if the ally still stands.
	var living_echoes := actors.filter(func(a: Dictionary) -> bool:
		return a.get("faction", "") == "echo" and not a.get("is_dead", false) \
			and not a.get("is_spirit", false) and not a.get("is_ally", false))
	if living_echoes.is_empty():
		return { "over": true, "victory": false, "reason": "all_echoes_dead" }

	# 0d. GUIDE_SPIRIT escort: destination reached wins before all_enemies_defeated.
	if objective == EncounterResolutionModes.GUIDE_SPIRIT and combat_state.get("destination_reached", false):
		return { "over": true, "victory": true, "reason": "spirit_escorted" }

	# 0e. Shrine rite: the fall of the shrine comes before both wins.
	var rite: bool = ShrineService.rite_enabled(objective, obj_params)
	if rite and bool(_find_shrine(actors).get("is_dead", false)):
		return { "over": true, "victory": false, "reason": "shrine_destroyed" }

	# 1. Victory: all enemies dead (universal).
	# ENDURE exception: while waves are still scheduled (all_waves_spawned == false),
	# clearing the field between waves must NOT end the fight — the next wave must spawn.
	# Once all_waves_spawned is true, all_enemies_defeated fires normally ("out-kill" win).
	var living_enemies := actors.filter(func(a: Dictionary) -> bool:
		return a.get("faction", "") == "enemy" and not a.get("is_dead", false))
	if living_enemies.is_empty():
		var skip_universal_win: bool = (
			(objective == EncounterResolutionModes.ENDURE or rite)
			and not combat_state.get("all_waves_spawned", false)
		) or not bool(obj_params.get("all_enemies_defeated_wins", true))
		if not skip_universal_win:
			return { "over": true, "victory": true, "reason": "all_enemies_defeated" }

	# 2. Shrine destroyed (purify_shrine objective only, unchanged).
	if objective == EncounterResolutionModes.PURIFY_SHRINE:
		var shrine: Dictionary = _find_shrine(actors)
		if not shrine.is_empty() and shrine.get("is_dead", false):
			return { "over": true, "victory": false, "reason": "shrine_destroyed" }

	# 3. PROTECT: guarded entity destroyed → immediate defeat.
	#    Uses same structure-finder as PURIFY_SHRINE; RECOVER's relic is also is_structure
	#    but this branch is gated on the PROTECT objective string so it cannot misfire.
	if objective == EncounterResolutionModes.PROTECT:
		var entity: Dictionary = _find_shrine(actors)
		if not entity.is_empty() and entity.get("is_dead", false):
			return { "over": true, "victory": false, "reason": "entity_lost" }

	# 5. RECOVER: relic held for required number of rounds → victory.
	if objective == EncounterResolutionModes.RECOVER:
		var hold_rounds: int = int(obj_params.get("hold_rounds", 2))
		if hold_counter >= hold_rounds:
			return { "over": true, "victory": true, "reason": "relic_secured" }

	# 5b. Shrine rite: complete → victory.
	if rite and hold_counter >= int(obj_params["hold_rounds"]):
		return { "over": true, "victory": true, "reason": "rite_complete" }

	# 6. PROTECT: guarded for the required number of rounds.
	# protect_counter only advances on rounds where an echo was within guard radius of the entity.
	# Victory only when the totem was NOT stolen at clockout.
	# If the totem was stolen (totem_stolen == true) and the guard threshold is met → defeat "totem_taken".
	if objective == EncounterResolutionModes.PROTECT:
		var duration_turns: int = int(obj_params.get("duration_turns", 4))
		var protect_counter: int = int(combat_state.get("protect_counter", 0))
		if protect_counter >= duration_turns:
			if combat_state.get("totem_stolen", false):
				return { "over": true, "victory": false, "reason": "totem_taken" }
			return { "over": true, "victory": true, "reason": "protected" }

	# 7. ENDURE: survived the required wave duration → victory.
	if objective == EncounterResolutionModes.ENDURE:
		var duration_turns: int = int(obj_params.get("duration_turns", 5))
		if round_counter >= duration_turns:
			return { "over": true, "victory": true, "reason": "endured" }

	# 8. PURSUE: quarry escaped or window expired → defeat; contained → victory.
	if objective == EncounterResolutionModes.PURSUE:
		# Immediate defeat: quarry reached board edge.
		if combat_state.get("quarry_escaped", false):
			return { "over": true, "victory": false, "reason": "quarry_escaped" }
		var window_turns: int   = int(obj_params.get("window_turns",   8))
		var contain_rounds: int = int(obj_params.get("contain_rounds", 3))
		var contain_counter: int = int(combat_state.get("contain_counter", 0))
		# Window expired with quarry alive (all_enemies_defeated would have fired first if quarry dead).
		if round_counter >= window_turns and contain_counter < contain_rounds:
			return { "over": true, "victory": false, "reason": "window_expired" }
		# Victory: held adjacent for required rounds.
		if contain_counter >= contain_rounds:
			return { "over": true, "victory": true, "reason": "quarry_contained" }

	# 9. GUIDE_SPIRIT (protect mode): spirit guarded for the required duration → victory.
	# guide_protect_counter advances only on rounds where a living echo was within escort_radius
	# of the living spirit (guard-to-count) and never resets — a bare round timer no longer wins,
	# so the party must actually reach the spirit.
	if objective == EncounterResolutionModes.GUIDE_SPIRIT and str(combat_state.get("guide_mode", "protect")) == "protect":
		var _gs_duration: int = int(obj_params.get("duration_turns", 4))
		if int(combat_state.get("guide_protect_counter", 0)) >= _gs_duration:
			return { "over": true, "victory": true, "reason": "spirit_protected" }

	# 10. Universal no-progress stalemate. Checked LAST, after every objective-specific win or
	# loss, so it only fires when nothing else ended the fight this round. It is the fallback for
	# a fight where nothing above can fire — no damage AND a board state already seen, e.g. both
	# actors refuse or guard every round. FlowRuntime._end_round() is the sole writer of
	# no_progress_streak; it resets whenever get_progress_watch() produces a state this fight has
	# never been in, so a party still walking toward a spirit, a draining shrine, or an ENDURE
	# timer running down never gets cut short here. Ends as a forced retreat, not a defeat: see
	# FlowRuntime._resolve_forced_retreat().
	#
	# No objective is exempt by name (V2-COMBAT-003.5). A new objective is covered as soon as it
	# exposes its progress in get_progress_watch() — nothing needs adding here.
	var no_progress_limit: int = int(combat_state.get("no_progress_round_limit", 0))
	if no_progress_limit > 0:
		var no_progress_streak: int = int(combat_state.get("no_progress_streak", 0))
		if no_progress_streak >= no_progress_limit:
			return { "over": true, "victory": false, "reason": "no_progress_forced_retreat" }

	return { "over": false, "victory": false, "reason": "" }


## Rounds without damage while exactly one Echo of the party stands (allies and spirits do not
## count). Damage sets it back to 0. It feeds the last stand only, never the forced retreat.
static func record_lone_echo(combat_state: Dictionary, actors: Array, damaged: bool) -> int:
	var standing: int = actors.filter(func(actor: Dictionary) -> bool:
		return EmotionStatusLean.is_echo(actor) and not bool(actor.get("is_dead", false)) \
			and int(actor.get("current_hp", 0)) > 0).size()
	var quiet: int = 0 if damaged or standing != 1 else int(combat_state.get("lone_quiet_rounds", 0)) + 1
	combat_state["lone_quiet_rounds"] = quiet
	return quiet


## V2-COMBAT-003.5: the no-progress detector's actual signal — one round's worth of "did
## anything happen". `board` is the generic term and carries most of the weight: every actor's
## position, hit points and death state. An Echo walking toward a spirit it has not reached yet
## is activity; two actors standing still swinging for zero damage is not. Fear and morale are
## deliberately absent — the per-round emotion tick moves them every round, so including them
## would make every round look like progress and switch the detector off.
##
## The counters and the two objective clocks below are kept as explicit terms even though
## `board` would also move for most of them: they state each objective's own definition of
## progress at the place the detector reads it.
##
## EVERY VALUE MUST BE FLAT (int/String). Godot compares nested Arrays and Dictionaries inside a
## Dictionary by REFERENCE, so a nested container here would read as "changed" every round and
## silently disable the detector.
static func get_progress_watch(actors: Array, objective: String, combat_state: Dictionary) -> Dictionary:
	var watch: Dictionary = {
		"protect_counter":       int(combat_state.get("protect_counter", 0)),
		"guide_protect_counter": int(combat_state.get("guide_protect_counter", 0)),
		"contain_counter":       int(combat_state.get("contain_counter", 0)),
		"hold_counter":          int(combat_state.get("hold_counter", 0)),
		"hold_contest_rounds":   int(combat_state.get("hold_contest_rounds", 0)),
		"board":                 _board_fingerprint(actors),
	}
	# ENDURE and PURSUE both end on round_counter alone — branch 7 (endured) and branch 8
	# (window_expired) — so they cannot run forever and a quiet round of either is a player
	# surviving, not a stall. The countdown to that guaranteed end is their real progress signal.
	# It clamps at 0, so if the objective ever stops ending on its own the detector re-arms.
	var obj_params: Dictionary = combat_state.get("objective_params", {})
	var round_counter: int = int(combat_state.get("round_counter", 0))
	if objective == EncounterResolutionModes.ENDURE:
		watch["objective_countdown"] = maxi(0, int(obj_params.get("duration_turns", 5)) - round_counter)
	if objective == EncounterResolutionModes.PURSUE:
		watch["objective_countdown"] = maxi(0, int(obj_params.get("window_turns", 8)) - round_counter)
	# Shrine rite: the countdown to the last wave. Kills cannot end the fight before it.
	if ShrineService.rite_enabled(objective, obj_params):
		watch["objective_countdown"] = maxi(0,
			int((obj_params.get("arrivals", []) as Array).back()["round"])
			- ObjectiveClock.at(combat_state, round_counter))
	if objective == EncounterResolutionModes.PURIFY_SHRINE:
		var shrine: Dictionary = _find_shrine(actors)
		if not shrine.is_empty():
			watch["shrine_hp"] = int(shrine.get("current_hp", 0))
	if objective == EncounterResolutionModes.GUIDE_SPIRIT \
			and str(combat_state.get("guide_mode", "protect")) == "escort":
		var dest_col: int = int(combat_state.get("destination_col", -1))
		var dest_row: int = int(combat_state.get("destination_row", -1))
		if dest_col >= 0 and dest_row >= 0:
			var spirit: Dictionary = _find_spirit(actors)
			if not spirit.is_empty():
				var pos: Dictionary = spirit.get("grid_pos", {})
				# Chebyshev distance, inlined rather than calling GridService.chebyshev_distance()
				# for one line of arithmetic.
				watch["spirit_distance"] = maxi(
					absi(int(pos.get("col", 0)) - dest_col),
					absi(int(pos.get("row", 0)) - dest_row))
	return watch


## One flat, order-independent line describing where every actor stands and how hurt it is.
## Sorted by the encoded string so a pure reorder of the actor list (initiative, a late spawn
## appended) is not mistaken for activity, while a new or removed actor still is.
static func _board_fingerprint(actors: Array) -> String:
	var rows: PackedStringArray = PackedStringArray()
	for actor_v in actors:
		if not (actor_v is Dictionary):
			continue
		var actor: Dictionary = actor_v
		var pos: Dictionary = actor.get("grid_pos", {})
		rows.append("%s@%d,%d hp%d d%d" % [
			str(actor.get("id", "")),
			int(pos.get("col", -1)),
			int(pos.get("row", -1)),
			int(actor.get("current_hp", 0)),
			1 if bool(actor.get("is_dead", false)) else 0,
		])
	rows.sort()
	return "|".join(rows)


## Records this round's watch and reports whether the fight has ever been in this exact state
## before. Returning to a configuration already seen is NOT progress — that is what separates a
## party walking toward a spirit it has not reached (a new board every round) from two actors
## pacing between the same two tiles forever, which a plain "differs from last round" test would
## read as progress and never end. A counter falling back to a value it already had is caught by
## the same rule. Called once per round by FlowRuntime._end_round(), the sole writer of
## no_progress_streak, and once by create() to seed the start-of-combat state.
static func record_progress_watch(combat_state: Dictionary, watch: Dictionary) -> bool:
	var seen: Dictionary = combat_state.get("_no_progress_seen", {})
	var key: String = JSON.stringify(watch)
	var is_new: bool = not seen.has(key)
	seen[key] = true
	combat_state["_no_progress_seen"] = seen
	return is_new


## Returns the first structure actor (is_structure == true) from the list, or {} if none found.
static func _find_shrine(actors: Array) -> Dictionary:
	for actor_v in actors:
		if not (actor_v is Dictionary):
			continue
		var actor: Dictionary = actor_v
		if actor.get("is_structure", false):
			return actor
	return {}


## The init_cfg for create(): data.combat.initiative_modifiers plus the status lean table.
static func initiative_cfg(combat_cfg: Dictionary) -> Dictionary:
	var cfg: Dictionary = (combat_cfg.get("initiative_modifiers", {}) as Dictionary).duplicate()
	cfg["band_lean"] = EmotionStatusLean.table_of(combat_cfg.get("movement", {}) as Dictionary)
	return cfg


## Returns the id of the first actor with is_quarry == true, or "" if none found.
static func _find_quarry_id(actors: Array) -> String:
	for a_v in actors:
		if not (a_v is Dictionary): continue
		var a: Dictionary = a_v
		if bool(a.get("is_quarry", false)):
			return str(a.get("id", ""))
	return ""


## Returns the id of the first actor with is_spirit == true, or "" if none found.
static func _find_spirit_id(actors: Array) -> String:
	for a_v in actors:
		if not (a_v is Dictionary): continue
		var a: Dictionary = a_v
		if bool(a.get("is_spirit", false)):
			return str(a.get("id", ""))
	return ""


## Returns the first spirit actor (is_spirit == true) from the list, or {} if none found.
static func _find_spirit(actors: Array) -> Dictionary:
	for actor_v in actors:
		if not (actor_v is Dictionary):
			continue
		var actor: Dictionary = actor_v
		if actor.get("is_spirit", false):
			return actor
	return {}
