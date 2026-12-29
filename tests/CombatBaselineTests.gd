# res://tests/CombatBaselineTests.gd
# V2-INFRA-003 — CHARACTERIZATION baseline for the parts of the combat spine that the seven
# mode fingerprints in tests/FlowFingerprintTests.gd leave unguarded.
#
# Phase 6 will move core/runtime/FlowRuntime.gd::_resolve_next_actor (:2132–:2699) and
# ::_end_round (:2700–:3779) into services. The mode fingerprints already pin per-turn actions,
# damage, positions and the final resolve snapshot. They pin NOTHING about:
#
#   A. Emotion. No `fear` and no `morale` value appears anywhere in a mode fingerprint, so
#      _end_round()'s seven-term emotion block (:2765–:2998) has no guard at all — and it is the
#      cleanest extraction seam in the function, so it moves first. Terms, as measured:
#         A) ally-KO fear spread      :2768–:2800  writes actor.fear
#         B) per-round fear tick      :2801–:2813  writes actor.fear
#         C) morale decay every N     :2814–:2828  writes actor.morale
#         D) outnumber relief         :2829–:2880  writes actor.fear
#         E) witness-refuse           :2881–:2946  writes actor.fear + _witness_fear_taken
#         F) overwhelmed              :2947–:2969  writes actor.fear
#         G) no-damage streak         :2970–:2998  writes actor.morale + _no_damage_streak
#      Pinned here per mode, per round, per actor: fear, morale, _witness_fear_taken,
#      _no_damage_streak (plus is_dead / faction / is_structure, which gate every term).
#
#   B. Transition sequence. Which state machines transition, in what order, with what reason,
#      over one full encounter. A restructure that expresses a mid-function transition as a
#      returned outcome must not change this list. Nothing pins it today.
#
#   C. Save flush count + reason for the three combat dispatches. tests/FlowTransactionTests.gd
#      proves the general "at most one flush per dispatch" invariant on non-combat actions and
#      counts dispatch()'s match labels; it never dispatches combat.init / combat.confirm_round /
#      combat.next_actor. This file pins the exact count AND the reason string for each.
#
#   D. encounter.retreat's roll is TICK-BOUND: the seed path is
#      "encounter.retreat." + encounter_id + "." + str(t) (:1015), so the outcome depends on how
#      many dispatches preceded it. A refactor that adds or removes one dispatch silently
#      re-rolls every retreat. Pinned as (tick, outcome) pairs.
#
#   E. "encounter.advance" (:389–:395) and "encounter.complete" (:403–:411) are registered and
#      functional but unreachable from any shipped snapshot, and NO test in the repository
#      dispatched either before this file. Nine lines each, with zero guard.
#
# CHARACTERIZATION, NOT CORRECTION. Every assertion records what the code does TODAY, defects
# included. Where a pinned behaviour looks wrong it carries
#   # CHARACTERIZATION — current behaviour, not necessarily correct
# and is reported, never fixed. Inverting one of these is the job of the slice that fixes it.
#
# ISOLATION (AGENTS.md #21/#22, tests/AGENTS.md):
#   - Every runtime boots against its own file under /tmp/echoes-vnext-tests/ via
#     TestSaveHarness, which clears the primary save AND SaveService's whole backup chain, so
#     boot() always mints a brand-new save with the pinned literal root_seed 12346.
#   - "flow.new_game" is never dispatched (AGENTS.md #17 — Crypto.generate_random_bytes()).
#   - Balances are written directly onto the save dict, never through "economy.ase.add".
#
# HARNESS REUSE: sections A–E all build their encounter through
# FlowFingerprintTests._setup_encounter(), the proven mode-forcing setup, rather than a second
# copy of it. Only the round-driving loop is local, because the fingerprint driver captures
# turns/positions and returns no emotion — the exact gap this file exists to close.
#
# EMOTION HASHES RE-RECORDED ONCE, WITH ATTRIBUTION — D01, the near-death trigger
#
# The near-death trigger in CombatTurnActionService read max_hp at the top level of the actor
# dict, where no builder writes it, so the guard default of 1 made `current_hp * 4 <= max_hp`
# unsatisfiable and the branch never ran. It now reads stats.max_hp. That turns on two authored
# keys that had never paid: data.combat.emotion.morale_on_near_death (7) and
# .fear_on_near_death (8).
#
# 7 of the 34 emotion constants moved. Nothing else in this file moved — no round count, no
# transition sequence, no flush count or reason, no retreat (tick, outcome) pair — and NOT ONE
# of the seven mode fingerprints in FlowFingerprintTests moved either.
#
#   COMBAT          idx 3, 4    enemy.dust_wanderer_1  morale 50 → 57, fear +8
#   PURIFY_SHRINE   idx 3       enemy.dust_wanderer_1  morale 50 → 57, fear +8
#   ENDURE          idx 3, 4    enemy.dust_wanderer_1  morale 50 → 57, fear +8
#   PURSUE          idx 3, 4    pursue_quarry_01       morale 50 → 57, fear +8
#   RECOVER, PROTECT, GUIDE_SPIRIT — byte-identical: no actor is left alive at or below a
#   quarter of its max HP in those traces.
#
# The whole delta is one actor per mode, once, at exactly +7 morale and +8 fear — the two
# authored values, unscaled. In all four modes the actor is the enemy, crossing the quarter-HP
# line in round 4 and dying in round 5; the +8 and +7 then carry unchanged into the idx-4
# round. No Echo crosses the line in any recorded trace. Because the affected actor dies the
# following round in every mode, its raised fear changes no decision here, which is why the
# mode fingerprints are unmoved — that is a property of these fixtures, not of the mechanic.
#
# PERMANENT GAP (cannot be closed without a production change, so it is not attempted):
# the movement decision (goal_id / option_id) chosen inside _resolve_next_actor is a private
# local on the selected MovementIntent. It is never written to EncounterContext and never
# logged. Capturing it would require adding logging to production code, which this slice may
# not do. It stays unguarded through the Phase 6 move.

class_name CombatBaselineTests
extends RefCounted

## Set true to print the observed baselines instead of asserting them (used once, to record
## the constants below). Left in place so a future re-record is a one-line change rather than
## a rewrite. MUST be false in a committed tree — a recording run asserts nothing.
const RECORD_MODE := false

const MAX_ROUNDS := 30


static func register(runner) -> void:
	# A — emotion per actor per round, all seven modes
	runner.register_test("combat_baseline/emotion_trace_combat", func(): return _t_emotion(EncounterResolutionModes.COMBAT, "fp_combat", "", "", COMBAT_EMOTION_HASHES, "COMBAT"))
	runner.register_test("combat_baseline/emotion_trace_purify_shrine", func(): return _t_emotion(EncounterResolutionModes.PURIFY_SHRINE, "fp_purify_shrine", "", "", PURIFY_SHRINE_EMOTION_HASHES, "PURIFY_SHRINE"))
	runner.register_test("combat_baseline/emotion_trace_recover", func(): return _t_emotion(EncounterResolutionModes.RECOVER, "fp_recover", "", "", RECOVER_EMOTION_HASHES, "RECOVER"))
	runner.register_test("combat_baseline/emotion_trace_protect", func(): return _t_emotion(EncounterResolutionModes.PROTECT, "fp_protect", "", "", PROTECT_EMOTION_HASHES, "PROTECT"))
	runner.register_test("combat_baseline/emotion_trace_endure", func(): return _t_emotion(EncounterResolutionModes.ENDURE, "fp_endure", "", "", ENDURE_EMOTION_HASHES, "ENDURE"))
	runner.register_test("combat_baseline/emotion_trace_pursue", func(): return _t_emotion(EncounterResolutionModes.PURSUE, "fp_pursue", "", "", PURSUE_EMOTION_HASHES, "PURSUE"))
	runner.register_test("combat_baseline/emotion_trace_guide_spirit", func(): return _t_emotion(EncounterResolutionModes.GUIDE_SPIRIT, "fp_guide_spirit", "protect", "nojoin", GUIDE_SPIRIT_EMOTION_HASHES, "GUIDE_SPIRIT"))
	# A' — the emotion block must actually move values, or the hashes above pin nothing
	runner.register_test("combat_baseline/emotion_block_actually_moves_values", func(): return _t_emotion_is_non_trivial())
	# B — transition sequence per mode
	runner.register_test("combat_baseline/transition_sequence_combat", func(): return _t_transitions(EncounterResolutionModes.COMBAT, "cb_tr_combat", "", "", COMBAT_TRANSITIONS, "COMBAT"))
	runner.register_test("combat_baseline/transition_sequence_purify_shrine", func(): return _t_transitions(EncounterResolutionModes.PURIFY_SHRINE, "cb_tr_purify", "", "", PURIFY_SHRINE_TRANSITIONS, "PURIFY_SHRINE"))
	runner.register_test("combat_baseline/transition_sequence_guide_spirit", func(): return _t_transitions(EncounterResolutionModes.GUIDE_SPIRIT, "cb_tr_guide", "protect", "nojoin", GUIDE_SPIRIT_TRANSITIONS, "GUIDE_SPIRIT"))
	# C — save flush count + reason per combat dispatch
	runner.register_test("combat_baseline/flush_reasons_per_combat_dispatch", func(): return _t_flush_reasons())
	runner.register_test("combat_baseline/no_combat_dispatch_ever_flushes_twice", func(): return _t_flush_never_exceeds_one())
	# D — encounter.retreat randomness is independent of the dispatch tick
	runner.register_test("combat_baseline/retreat_roll_is_tick_independent", func(): return _t_retreat_tick_independent())
	runner.register_test("combat_baseline/retreat_uses_seeded_branch_not_fallback", func(): return _t_retreat_branch())
	# E — the two dormant actions
	runner.register_test("combat_baseline/dormant_encounter_advance", func(): return _t_encounter_advance())
	runner.register_test("combat_baseline/dormant_encounter_advance_without_context", func(): return _t_encounter_advance_no_ctx())
	runner.register_test("combat_baseline/dormant_encounter_complete", func(): return _t_encounter_complete())


# ---------------------------------------------------------------------------
# Shared harness
# ---------------------------------------------------------------------------

static func _hash(v: Variant) -> String:
	return JSON.stringify(v, "", true).sha256_text()


## Reuses the proven mode-forcing setup from tests/FlowFingerprintTests.gd rather than keeping a
## second copy of it: same isolated save path, same pinned root_seed 12346, same draw-then-
## override forcing of the resolution mode (so no RNG draw order shifts).
static func _setup(mode: String, seed_tag: String, guide_mode: String = "", guide_joins: String = "") -> Dictionary:
	return FlowFingerprintTests._setup_encounter(mode, seed_tag, guide_mode, guide_joins)


## Every field the seven emotion terms in _end_round() read or write, for one actor.
## `fear` / `morale` / the two scratch counters are captured with a -1 sentinel when the key is
## absent, so the ABSENCE of a field is pinned too (structures never receive an emotion tick).
static func _actor_emotion(a: Dictionary) -> Dictionary:
	return {
		"id":                  str(a.get("id", "")),
		"faction":             str(a.get("faction", "")),
		"is_dead":             bool(a.get("is_dead", false)),
		"is_structure":        bool(a.get("is_structure", false)),
		"fear":                int(a.get("fear", -1)),
		"morale":              int(a.get("morale", -1)),
		"witness_fear_taken":  int(a.get("_witness_fear_taken", -1)),
		"no_damage_streak":    int(a.get("_no_damage_streak", -1)),
	}


## id-sorted emotion projection of the whole board — stable regardless of initiative order.
static func _emotion_snapshot(actors: Array) -> Array:
	var rows: Array = []
	for a_v in actors:
		if a_v is Dictionary:
			rows.append(_actor_emotion(a_v as Dictionary))
	rows.sort_custom(func(x, y): return str(x["id"]) < str(y["id"]))
	return rows


## Drives the real round loop exactly the way FlowFingerprintTests._drive_and_capture does
## (combat.init → confirm_round → next_actor*), but captures the emotion projection at each
## round boundary instead of turns/positions. Same guards, same early stop on combat_over.
static func _drive_emotion(runtime: FlowRuntime, ectx: EncounterContext, max_rounds: int) -> Dictionary:
	var rounds: Array = []
	runtime.dispatch({ "type": "combat.init" })
	for _r in range(max_rounds):
		runtime.dispatch({ "type": "combat.confirm_round" })
		var guard: int = 0
		while guard < 40:
			guard += 1
			var cs: Dictionary = ectx.combat_state
			if bool(cs.get("combat_over", false)):
				break
			if str(cs.get("round_phase", "")) != "in_round":
				break
			runtime.dispatch({ "type": "combat.next_actor" })
		rounds.append({
			"round":   int(ectx.combat_state.get("round_counter", 0)),
			"emotion": _emotion_snapshot(ectx.actors),
		})
		if bool(ectx.combat_state.get("combat_over", false)):
			break
	return {
		"rounds":      rounds,
		"combat_over": bool(ectx.combat_state.get("combat_over", false)),
	}


static func _flush_events(logger: StructuredLogger) -> Array:
	var out: Array = []
	for event_v in logger.get_logs():
		var event: Dictionary = event_v as Dictionary
		if str(event.get("type", "")) == "save.flush":
			out.append(str((event.get("data", {}) as Dictionary).get("reason", "")))
	return out


## Every state.transition the machines logged, as "machine_id|from|to|reason" strings in order.
static func _transition_events(logger: StructuredLogger) -> Array:
	var out: Array = []
	for event_v in logger.get_logs():
		var event: Dictionary = event_v as Dictionary
		if str(event.get("type", "")) != "state.transition":
			continue
		var d: Dictionary = event.get("data", {}) as Dictionary
		out.append("%s|%s|%s|%s" % [
			str(d.get("machine_id", "")),
			str(d.get("from_state", "")),
			str(d.get("to_state", "")),
			str(d.get("reason", "")),
		])
	return out


## RealmService.get_or_create() runs OUTSIDE dispatch() during setup, so it leaves a save
## queued under the reason "realm_create" that the NEXT dispatch flushes — and
## FlowRuntime._mark_save_requested() concatenates reasons with "|", so an unrelated setup
## reason would otherwise be glued onto the combat reason under test ("realm_create|combat.init").
## Draining it first is a harness concern, not a production one: in play the dispatch that
## created the realm flushed it. Returns false if the drain did not clear the queue.
static func _drain_pending_save(runtime: FlowRuntime) -> bool:
	# "debug.seed.show" only reads and logs (pinned flush-free by FlowTransactionTests), so it
	# adds nothing of its own to the queue.
	runtime.dispatch({ "type": "debug.seed.show" })
	return not runtime.flow_ctx.save_request


static func _has_log(logger: StructuredLogger, type: String) -> bool:
	for event_v in logger.get_logs():
		if str((event_v as Dictionary).get("type", "")) == type:
			return true
	return false


# ---------------------------------------------------------------------------
# A — emotion values per actor per round
# ---------------------------------------------------------------------------
#
# One constant per mode: the ordered list of per-round emotion hashes. A single whole-trace hash
# would be one byte cheaper and useless in a failure — this shape lets the assertion name the
# mode AND the round index that first diverged, which is what a Phase 6 debugging session needs.

# RE-RECORDED, V2-COMBAT-003 Phase 2b — production-shaped fixtures (ANSWERS.md #50).
# _setup_encounter() now calls EmotionService.init_echo() + VectorService.init_vectors() on
# every generated Echo, exactly as the real summon path does (SanctumController.gd:223-225).
# Root cause of the move, demonstrated on the fp_combat board: with vector_scores no longer
# {} for every Echo, GridService._placement_score()'s vec_mod term (GridService.gd:627-631,
# "by_dominant_vector") stops being a no-op — _dominant_key({}, ...) always returned "" before,
# so every actor got vec_mod=0 and placement order was decided purely by archetype/calling/
# trait modifiers with an id tiebreak. On this board the five Echoes now score: echo_0001
# dominant="pillar" -2.0, echo_0002 dominant="pillar" -2.0, echo_0003 dominant="vanguard"
# +2.0, echo_0004 dominant="seeker" 0.0, echo_0005 dominant="pillar" -2.0 (traits/archetype/
# calling terms are identical before and after — EchoFactory.generate()'s RNG draw order is
# untouched). Placement sorts ascending by score with an id tiebreak, so echo_0003 — the only
# Echo whose score rose — moves later in sort order and is placed further forward (closer to
# the enemy spawn), while echo_0001/echo_0002/echo_0005 (score -2) are pushed back; echo_0004
# (score unchanged) keeps its relative slot. The five destination cells produced by round 1's
# movement are the SAME SET as before the fix ({(3,1),(3,2),(3,3),(3,4),(4,6)}) — only which
# Echo is assigned to which cell changed — which is exactly what a reordered starting column
# assignment produces, and confirms the terrain/movement mechanics themselves are untouched.
# That reshuffle cascades into every subsequent round (who reaches the enemy first, who tanks
# the counter-attack), which is why every mode's emotion trace diverges starting at round
# index 0. This is a SEPARATE vector consumer from BehaviorArbiter._score()'s vector_bonus
# term (BehaviorArbiter.gd:2109-2114) named in ANSWERS.md #50 — both were silently disabled by
# the same empty vector_scores, and this one turned out to be the dominant cause of the
# fingerprint moves. GridService.dominant_key()'s placement tiebreak_order once listed only
# four legacy vectors, so six V2 vectors could never win an exact tie there — fixed by
# extending the list to all ten (docs/stories/v2-combat-003.5/decisions.md #69).
# V2-COMBAT-003: by_calling_origin re-migrated to V2 ids. fp_combat's party has echo_0002
# (aduro) and echo_0005 (kra_soro) -- unrecognized V1-only keys before the fix, so both scored
# 0; now aduro=+3.0, kra_soro=+1.0. Initiative order shifts, so the fight runs 6 rounds instead
# of 5 (rounds 1-2 unchanged, diverging from round 3 once the reorder changes who acts first).
# V2-COMBAT-003 Phase 6: exposure/congestion/cohesion reach _spatial_utility for the first
# time. Rounds 1-3 are byte-identical (the first three hashes below are unchanged); the trace
# diverges at round 4, where echo_0002 attacks from 6,3 instead of retreating to 5,3, and the
# fight ends in 5 rounds instead of 6.
# V2-COMBAT-003 Phase 7a: a mover already within ranges[melee_attack] now gets a zero-step
# stay option. Rounds 1-2 are byte-identical; the trace diverges at round index 2, the same
# round the decision log names (r03 enemy.dust_wanderer_1 strikes echo_0003 from 7,1 instead
# of stepping to 7,2). The fight runs 6 rounds again.
#
# ALL SEVEN CONSTANTS BELOW RE-RECORDED, V2-COMBAT-003.5 Phase 2d/2f — board size 12..22 ->
# 18..28 (docs/stories/v2-combat-003.5/decisions.md #2). Board bounds are an INPUT to StageTerrain.generate()
# (EncounterSetupService.gd:363-372), so every fixture fights on a wholly different map, not a
# stretched one: walkable set, spawn cells and placement order all change. Attribution proved by
# reverting only the four balance.json numbers with every other Phase 2 core change in place —
# all 18 tests pass again, so the no-progress rewrite (CombatState.get_progress_watch) and the
# per-situation encounter_id contribute nothing here. Neither can: no fixture runs the 15 rounds
# the stall detector needs, and _setup_encounter sets encounter_id literally.
# These hashes cover emotion fields only, so a round in which no damage lands hashes the same on
# any map — that is why several traces keep a byte-identical prefix.
# Phase 2d COMBAT: 6 -> 7 rounds, diverging at round index 2 (rounds 1-2 are damage-free on both
# maps). The bigger board costs one extra round to close.
# V2-COMBAT-003.5 Phase 3c fix re-record (decision #40) — held since decision #27, cause now
# fixed (decisions #32-38). Round count holds at 7; indices 0-2 stay byte-identical, diverging
# from index 3 as the urgency fix reshapes routes.
# V2-COMBAT-003.5 lateral/low_exposure fix re-record (decision #54) — still 7 rounds; indices
# 0-2 stay byte-identical, diverging again from index 3 as `lateral` now routes correctly.
# Re-recorded: Directive stop cause. 7 rounds; indices 0-3 byte-identical, diverging from index 4.
# RE-RECORDED, balance step 1 (Echoes keep acting). Cause proved with a control run: with only the old
# no-damage morale rule put back, RECOVER, PROTECT, ENDURE and PURSUE match their old values in every round.
# COMBAT (from round 4) and PURIFY_SHRINE (from round 6) also move with the new damage and hit-fear rules.
const COMBAT_EMOTION_HASHES: Array = [
	"865f6b0a1f52a530dd917c6a7e2a99e4e9152ab294df05de8d91f470df372c42",
	"bc3685ea44839daf22091c71e7dd0ebd7a82914c0fc361be5a7c75cb40818815",
	"93719ae6bec0cd6eaca9d13df7f63e3e28c56c52cc805bd85dd3190b5cf6ca8a",
	"d0feab83568e869b1ee6c2dd091b568bb482350774b17b5425bdc1bc6c2ade0b",
	"ce5178d282dabe5dd0ac409e6abd559ff68c7d162b780e3511ad752d53d15833",
	"259986aa52170e282a63b2d1fcd6f94a87f0085b53815168246f08776f9a033a",
	"b1449deed1ce69f0789b018c47fe45579543cef27139c2c9397b5dea09cea944",
]
# V2-COMBAT-003 Phase 6: same cause as COMBAT above. Rounds 1-2 unchanged; round 3 diverges
# because echo_0003 no longer steps 5,2 -> 6,3 into the enemy's control to attack. Still 4 rounds.
# Phase 7a moved this mode's ROUND fingerprint but NOT its emotion trace: the three attackers
# that stopped stepping kept their targets and their damage, so no emotion changed.
# Phase 7b: 4 rounds -> 6. The purifier echo_0005 now holds the shrine cell 4,6 on actor.guard
# from r02 instead of attacking (see FlowFingerprintTests PURIFY_SHRINE for the turn-level
# attribution). Rounds 1 and 2 are BYTE-IDENTICAL — no damage lands in either round in either
# arm — and the trace first diverges at r03, the same round the turn trace loses two of its
# three attackers. Two rounds are appended because the fight now takes two more.
# Phase 7c: still 6 rounds, but the trace now diverges at round index 0 — earlier than the
# round fingerprint's own first divergence is visible in damage, because purify pays morale.
# echo_0005 resolves actor.purify_shrine in r01 (7b: actor.move to the same cell), which awards
# data.combat.shrine morale_on_shrine_purify 5 to the purifier and morale_ripple_shrine_purify 2
# to its allies. r04 carries the second purify once the 3-round cooldown is spent. No damage,
# target or position changed in any round.
# Phase 2d: 6 -> 7 rounds. Round index 0 moves (the shrine sits on a different cell, so the
# purifier's first round differs and pays different morale) while index 1 is byte-identical —
# the morale the two arms award by r02 lands on the same totals. Diverges again from index 2.
# V2-COMBAT-003.5 Phase 3c fix re-record (decision #40) — held since decision #27, cause now
# fixed (decisions #32-38). Round count grows 7 -> 9 (matches the FlowFingerprintTests
# PURIFY_SHRINE round_ended move). Index 0 stays byte-identical; diverges from index 1, with two
# rounds appended.
# V2-COMBAT-003.5 lateral/low_exposure fix re-record (decisions #54-55) — 9 -> 8 rounds (matches
# the FlowFingerprintTests PURIFY_SHRINE round_ended move). Indices 0-3 stay byte-identical,
# diverging from index 4, with one round removed.
# Re-recorded: cell_search.enabled true. 8 rounds held; indices 3, 5, 6 and 7 moved.
# Re-recorded: Scout route exposure acceptance x weight 17. 8 rounds held; indices 6 and 7 moved.
# Re-recorded: the three fixed hazard cells are off in live fights (until V2-COMBAT-004 draws hazards). PURIFY_SHRINE_EMOTION_HASHES moved.
const PURIFY_SHRINE_EMOTION_HASHES: Array = [
	"740b0c67590fe57f8c3b2493daf3cae5816033bda1906fef68c035183deb7a85",
	"79b3ed6736e0086f3a3abbd65fe48575b12f8ee67937b433e6e5030465ab4589",
	"91e053df19e73cf3643a27fce4bfbf4bc88ecdaf3070d25f1e4e3e73339639b0",
	"0647f41185cd3a196de7702c0dcbcba06c31a340af0653367d28ab5879f0de08",
	"b3a4682943ed94ea5322008f22c0eb54f87a8e9194f113eadd8a4955d3f598bd",
	"6a7eca7717fc4d8307c028f9e2b91c7f970060280b968ae8a8ac7b4187a80989",
	"ba54e7f1a15275510db426ece7ebdb41bd124a9d029a4b54b494f8272d88c7b2",
	"dbc33805a9dc6938c668abdef67d62fd57e79405236c8707bab23ec4316883c0",
]
# Phase 2d: 2 -> 3 rounds, both existing hashes byte-identical and one appended. The recover
# cell is further from the party on the larger map, so the hold takes one more round to finish.
# Re-recorded: emotional-state pull and state steps in route scoring. RECOVER_EMOTION_HASHES 3 -> 2 rounds; indices 0-1 byte-identical; 1 round(s) removed.
const RECOVER_EMOTION_HASHES: Array = [
	"a276cd73944fb2654403dc8bc15e1c2b51dcf151570c9f08c8b3436dd90bb32a",
	"90f5e6e9157ba0f3537c6d1fdb7ed0aecd5ef04ce3b0fd7d288163dd574248aa",
]
# V2-COMBAT-003 Phase 7a: rounds 1-3 unchanged; diverges at round index 3, the same round the
# decision log names (r04 enemy.dust_wanderer_1 stops walking off 6,4 to swing at echo_0001 for
# 0 and breaks protect_entity_01 for 11 from where it stands).
# Phase 2d: 4 -> 5 rounds, indices 0-2 byte-identical; diverges at index 3. The attacker needs
# one more round to reach protect_entity_01 across the larger board.
# V2-COMBAT-003.5 Phase 3c fix re-record (decision #40) — held since decision #27, cause now
# fixed (decisions #32-38). Round count holds at 5; indices 0-2 stay byte-identical, diverging
# from index 3.
# Re-recorded: stop_short.enabled true. Only the last index (4) moved; 5 rounds held.
# Re-recorded: emotional-state pull and state steps in route scoring. PROTECT_EMOTION_HASHES 5 -> 5 rounds; indices 0-3 byte-identical; diverges from index 4.
# Re-recorded: the three fixed hazard cells are off in live fights (until V2-COMBAT-004 draws hazards). PROTECT_EMOTION_HASHES moved.
const PROTECT_EMOTION_HASHES: Array = [
	"2e597eac376a90bf068f5b367266eeadef53914a18199c0d591016c2e5b0bffc",
	"9c988c5cf25c48b48a928ca51fee1bfe5ea3de92b9afcfb318f14fba07a48f71",
	"1c7eabe14cc023537c13727e6368f37c07783ac4c1b02fc3b1edaeb1f1069e05",
	"9b470103624afc9c1c24fa235ad7aef7e4e0665129d008d002a798e88e26a8ad",
	"d822624272ba68f0f1df8a58feee47f574808dc3209b0352eb38023fdad2dd9b",
]
# V2-COMBAT-003 Phase 7a: rounds 1-2 unchanged; diverges at round index 2, the same round the
# decision log names (r03, echo_0001 at 6,2). Still 5 rounds.
# Phase 2d: still 5 rounds — ENDURE ends on duration_turns, which no board size can move — but
# the fight inside those rounds differs from index 1 on.
# V2-COMBAT-003.5 Phase 3c fix re-record (decision #40) — held since decision #27, cause now
# fixed (decisions #32-38). Still 5 rounds (duration_turns unmoved); indices 0-1 stay
# byte-identical, diverging from index 2 — the accepted rank/reward regression (decision #39)
# shows up here as a later, not earlier, split.
# Re-recorded: Directive stop cause. 5 rounds; indices 0-1 byte-identical, diverging from index 2.
# Re-recorded: emotional-state pull and state steps in route scoring. ENDURE_EMOTION_HASHES 5 -> 5 rounds; indices 0-1 byte-identical; diverges from index 2.
const ENDURE_EMOTION_HASHES: Array = [
	"6ed69ae9d191cdf180d2d30a0d9d08147a58336379755701fc321c5dfc46c1db",
	"58f12d1073364f6aa0d4a1f4b2d096bcd8aab65c18fe2a127695074bb7bda911",
	"3cc677514ca279013b8e86f91a12576bcb5b756f3ec577c3158bccf5aaa24b2c",
	"fa095c7c29cb37ba56f7bdc08989ac502e8364108cf7f3c0b75ec84c579b316a",
	"e5f2b5cad55b4bfa560578c811b91c679c4f2a2b94e9e80f29134647e9bb1c53",
]
# Phase 2d: 5 -> 4 rounds, index 0 byte-identical, diverging from index 1. The long_multiplier
# is applied AFTER the max clamp (EncounterSetupService.gd:332-347), so this board went 48x12 ->
# 72x18: the short axis grew as much as the long one. The fight got SHORTER, against the
# prediction that a longer board delays contact — reported rather than explained away. The
# mechanism is unattributed at turn level here, because this constant records emotion only.
# V2-COMBAT-003.5 Phase 3c fix re-record (decision #40) — held since decision #27, cause now
# fixed (decisions #32-38). Round count grows 4 -> 7 (matches the FlowFingerprintTests PURSUE
# loss-to-win flip, decision #38); index 0 stays byte-identical, diverging from index 1.
# V2-COMBAT-003.5 lateral/low_exposure fix re-record (decisions #54-55) — 7 -> 5 rounds (matches
# the FlowFingerprintTests PURSUE round_ended move). Index 0 stays byte-identical, diverging
# from index 1, with two rounds removed.
# Follow-up #14 re-record (decisions #96) - 5 -> 4 rounds. A stretched board of a scatter virtue now
# takes plateau_count x long_multiplier. With every stretch_fill set to "none" the old 5 hashes return.
# Matches the FlowFingerprintTests PURSUE round_ended move.
# Re-recorded: group A, status reading in action layer and style (curved afraid value), composure computed before the movement profile, and initiative and bark triggers on the status. PURSUE_EMOTION_HASHES moved.
# The quarry runs toward the extraction area. Rounds 1 and 2 are unchanged.
# Re-recorded: the three fixed hazard cells are off in live fights (until V2-COMBAT-004 draws hazards). PURSUE_EMOTION_HASHES moved.
const PURSUE_EMOTION_HASHES: Array = [
	"85a90f60d938ab76c8bec51ae93c6b6f9a9ebe662f628f02f71b2a8376c41bf4",
	"9ddf1e7b8eeae616fe7df46ba103e33a0626683edfbff98e24477de68b4595f7",
	"6ff4cc5fcdcecbfcd0f8164bd1814ec84429e7da283ce381a60ec169625fa1c4",
	"8d189c419366863c67c739c2726f246d9804604649513042c8065c9706d9e540",
	"164661772f39bd88f038b212e03bbe5f9714c864cfa5e34ac6695751fd641653",
	"cf7d80cfcead4b7d4bc22cbbbb60a03b0fa0213fc6587749d774ff00b913a902",
	"502e1873f1dfab23e4c690d5ccccc16d5980b951f690dd1afc9392da09c43417",
	"8a33778ae81a5041c55d6a163036c5d2ee9e3166fbcc1e8661739862817fb3cb",
]
# Phase 2d: 6 -> 5 rounds, indices 0-3 byte-identical (no damage lands in those rounds on either
# map, and this hash reads emotion only), diverging at index 4. Board went 60x12 -> 90x18. Like
# PURSUE, this long-axis mode got SHORTER, not longer — recorded, not explained.
# V2-COMBAT-003.5 Phase 3c fix re-record (decision #40) — held since decision #27, cause now
# fixed (decisions #32-38). Still 5 rounds; indices 0-3 stay byte-identical, diverging only at
# the final index 4.
# V2-COMBAT-003.5 lateral/low_exposure fix re-record (decision #54) — still 5 rounds; indices
# 0-3 stay byte-identical, diverging again only at the final index 4.
# Follow-up #14 re-record (decisions #96) - 5 -> 25 rounds. Same cause and attribution as
# PURSUE_EMOTION_HASHES above. Matches the FlowFingerprintTests GUIDE_SPIRIT round_ended move.
# Re-recorded: stop_short.enabled true. 25 -> 24 rounds: indices 0-23 are byte-identical and the
# last round is gone, because the fight now ends one round earlier.
# Re-recorded: Directive stop cause. 24 -> 22 rounds; indices 0-21 byte-identical; the fight ends two rounds earlier.
# Re-recorded: emotional-state pull and state steps in route scoring. GUIDE_SPIRIT_EMOTION_HASHES 22 -> 24 rounds; indices 0-21 byte-identical; 2 round(s) appended.
# Re-recorded: group A, status reading in action layer and style (curved afraid value), composure computed before the movement profile, and initiative and bark triggers on the status. GUIDE_SPIRIT_EMOTION_HASHES moved.
const GUIDE_SPIRIT_EMOTION_HASHES: Array = [
	"49acdb120e2066fb670f18adc0be75fbe3e75a61142409cf5db9189e316d6b17",
	"d7be95a128806cd97204bb52591741ebb57e43ca34200e082233314c7d0a24b9",
	"1ba9871bfa252dcec302cfb5a770535a4e263d937656314855a58af0274d8ee3",
	"303c7b738148e85da85c60d55524f5ebcfc8ddcc8835fe69cdf8b40928b31311",
	"906721cc0b0aaeb5600c9fecca3e6fe975469cea2f6b57360a641c20b31b6030",
	"c1f91c3582018adf36cad257655c8ce226ac7de31ef12a1e84a9fd515743be50",
	"a79b69194e2f90442cc84e4843405f08f446ca45900089fe02cff38cb7e31e4d",
	"96e3caaacfd2aa09ce30009db74b03b17fe7020a785a8155a05f6ac9b3b90a3a",
	"05043a4e026ef5056b7118c59378fb69e5e66794835020151b0ade06a3fd5f36",
	"bc387f13453abc51f8c402bb76ad91605a8a8e933a41963791d8c615ca820206",
	"f5afa12829c7b8db23a126649f794c25d81f7bd2a51bf963a769c2cd26b184d5",
	"f2eb39613d414ac11312050e06a93779eff89fa2e980479461b50afe3275e460",
	"37ed4a061a3ff62e07d482a093486c8b73b05f93fa1c114cbd977793c0ecf30c",
	"704ef516116f61242eac058dcdec966d8fde823adb36b2e1c7cfb5acc7e3057a",
	"1f990abb817b289a0979c4203eba1eeb68cc7b992878494faa33246aca7a5c98",
	"450d68cfd354b3fde787038e253665f83ef0219b1d43bb33e61c93181c7d804b",
	"a69a926502cdbe562cfb9e31ab3ab482edef819d343b4c07ede80d5ee4e84f9a",
	"1b485fd1c31d179009e2c9cbe8822289133b9e8b735661f881a9ad61cd2ea8b9",
	"f8c1b714825139f8a18afab1a99c2ed76884aed90c77c289c213a5f8d405dd3a",
	"1c0f3fa8482f2b92880fbd73c91711a6630d9bed09f77985220925f7e35597d8",
	"e068982334181da4c353bfa68862d40a2efd85fcb97b7b1e28d071e681160d6c",
	"6517042d6c2d8943861ed15105dddf2074da8c86def2095a9229e405e1342de7",
	"687185d1d2bc7281d9820c5907b86ecb4cdcc3fdc60af395962f051d012b5cc7",
	"243fe6ea8bb04c7e0b3d3cec704d4fa3ef83f8914a786b3493dd79343f09126f",
]


static func _emotion_trace(mode: String, seed_tag: String, guide_mode: String, guide_joins: String) -> Dictionary:
	var env: Dictionary = _setup(mode, seed_tag, guide_mode, guide_joins)
	if env.is_empty():
		return { "ok": false, "error": "setup failed for mode %s" % mode }
	var drive: Dictionary = _drive_emotion(env["runtime"], env["ectx"], MAX_ROUNDS)
	if not bool(drive.get("combat_over", false)):
		return { "ok": false, "error": "mode %s did not reach combat_over within %d rounds — refusing to record a baseline" % [mode, MAX_ROUNDS] }
	var rounds: Array = drive["rounds"]
	var hashes: Array = []
	for r_v in rounds:
		hashes.append(_hash(r_v))
	return { "ok": true, "hashes": hashes, "rounds": rounds }


static func _t_emotion(mode: String, seed_tag: String, guide_mode: String, guide_joins: String, expected: Array, label: String) -> Dictionary:
	var r: Dictionary = _emotion_trace(mode, seed_tag, guide_mode, guide_joins)
	if not bool(r.get("ok", false)):
		return r
	var actual: Array = r["hashes"]
	if RECORD_MODE or expected.is_empty():
		print("CB_RECORD emotion %s = %s" % [label, JSON.stringify(actual)])
		if RECORD_MODE:
			return { "ok": true }
		return { "ok": false, "error": "%s: no recorded emotion baseline — constant is empty (see CB_RECORD output)" % label }
	if actual.size() != expected.size():
		return { "ok": false, "error": "%s emotion trace: expected %d rounds, got %d (actual=%s)" % [label, expected.size(), actual.size(), JSON.stringify(actual)] }
	for i in range(actual.size()):
		if str(actual[i]) != str(expected[i]):
			var round_no: int = int((r["rounds"][i] as Dictionary).get("round", -1))
			return { "ok": false, "error": "%s emotion trace diverged at round index %d (round_counter=%d): expected=%s actual=%s | full actual trace=%s" \
				% [label, i, round_no, str(expected[i]), str(actual[i]), JSON.stringify(actual)] }
	return { "ok": true }


## A hash over values that never move would look like protection and provide none. This proves
## the emotion block writes real, changing values in the mode the fingerprints call baseline.
static func _t_emotion_is_non_trivial() -> Dictionary:
	var r: Dictionary = _emotion_trace(EncounterResolutionModes.COMBAT, "cb_emo_nontrivial", "", "")
	if not bool(r.get("ok", false)):
		return r
	var rounds: Array = r["rounds"]
	if rounds.size() < 2:
		return { "ok": false, "error": "expected at least 2 rounds to compare emotion movement, got %d" % rounds.size() }
	var first: Array = (rounds[0] as Dictionary)["emotion"]
	var last: Array = (rounds[rounds.size() - 1] as Dictionary)["emotion"]
	var fear_moved := false
	var morale_moved := false
	for i in range(mini(first.size(), last.size())):
		var a: Dictionary = first[i]
		var b: Dictionary = last[i]
		if str(a["id"]) != str(b["id"]):
			continue
		if int(a["fear"]) != int(b["fear"]):
			fear_moved = true
		if int(a["morale"]) != int(b["morale"]):
			morale_moved = true
	if not fear_moved:
		return { "ok": false, "error": "no actor's fear changed across the whole encounter — the emotion hashes pin nothing" }
	# CHARACTERIZATION — current behaviour, not necessarily correct.
	# morale is NOT asserted to move: terms C and G are gated (every morale_decay_n rounds;
	# a >= 2-round no-damage streak) and a short fight can legitimately end before either
	# fires. Recorded as an observation, not a requirement.
	var _morale_observed := morale_moved
	return { "ok": true }


# ---------------------------------------------------------------------------
# B — transition sequence
# ---------------------------------------------------------------------------
#
# Captured from combat.init to combat_over, so the list is exactly what the round loop produces.
# The setup transitions before combat.init (boot → splash → … → flow.encounter) belong to the
# encounter-entry path, not to the two functions Phase 6 moves, and are deliberately excluded.

const COMBAT_TRANSITIONS: Array = [
	"state.encounter||encounter.setup|initial",
	"state.encounter|encounter.setup|encounter.rounds|combat.init",
]
const PURIFY_SHRINE_TRANSITIONS: Array = [
	"state.encounter||encounter.setup|initial",
	"state.encounter|encounter.setup|encounter.rounds|combat.init",
]
const GUIDE_SPIRIT_TRANSITIONS: Array = [
	"state.encounter||encounter.setup|initial",
	"state.encounter|encounter.setup|encounter.rounds|combat.init",
]


static func _t_transitions(mode: String, seed_tag: String, guide_mode: String, guide_joins: String, expected: Array, label: String) -> Dictionary:
	var env: Dictionary = _setup(mode, seed_tag, guide_mode, guide_joins)
	if env.is_empty():
		return { "ok": false, "error": "setup failed for mode %s" % mode }
	var runtime: FlowRuntime = env["runtime"]
	runtime.logger.set_level(StructuredLogger.LEVEL_INFO)
	runtime.logger.clear()
	var drive: Dictionary = _drive_emotion(runtime, env["ectx"], MAX_ROUNDS)
	if not bool(drive.get("combat_over", false)):
		return { "ok": false, "error": "mode %s did not reach combat_over within %d rounds" % [mode, MAX_ROUNDS] }
	var actual: Array = _transition_events(runtime.logger)
	if RECORD_MODE or expected.is_empty():
		print("CB_RECORD transitions %s = %s" % [label, JSON.stringify(actual)])
		if RECORD_MODE:
			return { "ok": true }
		return { "ok": false, "error": "%s: no recorded transition baseline — constant is empty (see CB_RECORD output)" % label }
	if JSON.stringify(actual) != JSON.stringify(expected):
		return { "ok": false, "error": "%s transition sequence changed:\n  expected=%s\n  actual  =%s" % [label, JSON.stringify(expected), JSON.stringify(actual)] }
	return { "ok": true }


# ---------------------------------------------------------------------------
# C — save flush count + reason per combat dispatch
# ---------------------------------------------------------------------------
#
# tests/FlowTransactionTests.gd owns the general invariant ("a dispatch flushes at most once")
# and the dispatch() action-label census. Neither of its tests touches a combat action. What is
# new here is the exact count AND the reason string each of the three combat dispatches
# produces, because a Phase 6 controller that requests a save under a different reason — or an
# extra time — would pass every existing test.

const FLUSH_INIT_REASONS: Array = ["combat.init"]
const FLUSH_CONFIRM_ROUND_REASONS: Array = []
const FLUSH_NEXT_ACTOR_REASONS: Array = []


static func _t_flush_reasons() -> Dictionary:
	var env: Dictionary = _setup(EncounterResolutionModes.COMBAT, "cb_flush")
	if env.is_empty():
		return { "ok": false, "error": "setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var ectx: EncounterContext = env["ectx"]
	var logger: StructuredLogger = runtime.logger
	logger.set_level(StructuredLogger.LEVEL_DEBUG)
	if not _drain_pending_save(runtime):
		return { "ok": false, "error": "setup's queued save did not drain — the measured reasons would carry a harness prefix" }

	logger.clear()
	runtime.dispatch({ "type": "combat.init" })
	var init_reasons: Array = _flush_events(logger)

	logger.clear()
	runtime.dispatch({ "type": "combat.confirm_round" })
	var confirm_reasons: Array = _flush_events(logger)

	logger.clear()
	runtime.dispatch({ "type": "combat.next_actor" })
	var next_reasons: Array = _flush_events(logger)
	# Keep ectx referenced so a future edit cannot silently drop the encounter under test.
	var _phase: String = str(ectx.combat_state.get("round_phase", ""))

	if RECORD_MODE or FLUSH_INIT_REASONS.is_empty():
		print("CB_RECORD flush init=%s confirm=%s next=%s phase=%s" % [
			JSON.stringify(init_reasons), JSON.stringify(confirm_reasons), JSON.stringify(next_reasons), _phase])
		if RECORD_MODE:
			return { "ok": true }
		return { "ok": false, "error": "no recorded flush baseline — constants are empty (see CB_RECORD output)" }

	var mismatches: Array = []
	if JSON.stringify(init_reasons) != JSON.stringify(FLUSH_INIT_REASONS):
		mismatches.append("combat.init flushes: expected %s got %s" % [JSON.stringify(FLUSH_INIT_REASONS), JSON.stringify(init_reasons)])
	if JSON.stringify(confirm_reasons) != JSON.stringify(FLUSH_CONFIRM_ROUND_REASONS):
		mismatches.append("combat.confirm_round flushes: expected %s got %s" % [JSON.stringify(FLUSH_CONFIRM_ROUND_REASONS), JSON.stringify(confirm_reasons)])
	if JSON.stringify(next_reasons) != JSON.stringify(FLUSH_NEXT_ACTOR_REASONS):
		mismatches.append("combat.next_actor flushes: expected %s got %s" % [JSON.stringify(FLUSH_NEXT_ACTOR_REASONS), JSON.stringify(next_reasons)])
	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


## Extends FlowTransactionTests' "at most one flush per dispatch" to every dispatch of a whole
## combat, including the final one that runs _end_round() and publishes the resolve snapshot.
static func _t_flush_never_exceeds_one() -> Dictionary:
	var env: Dictionary = _setup(EncounterResolutionModes.COMBAT, "cb_flush_seq")
	if env.is_empty():
		return { "ok": false, "error": "setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var ectx: EncounterContext = env["ectx"]
	var logger: StructuredLogger = runtime.logger
	logger.set_level(StructuredLogger.LEVEL_DEBUG)

	# No lambda here on purpose: GDScript lambdas capture locals BY VALUE, so a closure that
	# incremented these counters would leave them at zero and the test would always pass.
	var worst: int = 0
	var worst_action: String = ""
	var dispatches: int = 0
	var pending: Array = [{ "type": "combat.init" }]

	while not pending.is_empty():
		var action: Dictionary = pending.pop_front()
		logger.clear()
		runtime.dispatch(action)
		var n: int = _flush_events(logger).size()
		dispatches += 1
		if n > worst:
			worst = n
			worst_action = str(action.get("type", ""))

		var cs: Dictionary = ectx.combat_state
		if bool(cs.get("combat_over", false)):
			break
		if dispatches > MAX_ROUNDS * 41:
			return { "ok": false, "error": "combat drive exceeded its dispatch budget without concluding" }
		if str(cs.get("round_phase", "")) == "in_round":
			pending.append({ "type": "combat.next_actor" })
		else:
			pending.append({ "type": "combat.confirm_round" })

	if not bool(ectx.combat_state.get("combat_over", false)):
		return { "ok": false, "error": "combat did not conclude within %d rounds" % MAX_ROUNDS }
	if dispatches < 3:
		return { "ok": false, "error": "expected the drive to issue at least 3 combat dispatches, issued %d" % dispatches }
	if worst > 1:
		return { "ok": false, "error": "a single '%s' dispatch produced %d save flushes" % [worst_action, worst] }
	return { "ok": true }


# ---------------------------------------------------------------------------
# D — encounter.retreat randomness is independent of the dispatch tick
# ---------------------------------------------------------------------------
#
# The roll key is "encounter.retreat.<id>.<run_count>.<turn_count>.<attempt>" (D-109,
# ActiveStageService.next_retreat_roll_key). All three numbers are saved, so one saved state gives
# one roll at any dispatch tick.
#
# RE-RECORDED, V2-ECONOMY-004 step 6.2b (D-109). The old key was "encounter.retreat.<id>.<t>",
# where t is the unsaved dispatch tick. Old table: pad 0 and 1 were flow.resolve/true, pad 2 and 3
# were flow.encounter/false. New table: all four rows are flow.resolve/true. One cause: the key no
# longer contains the tick. The ticks (7 to 10) are unchanged.
#
# CHARACTERIZATION — current behaviour, not necessarily correct: the null-seed fallback branch
# in FlowRuntime seeds an RNG with hash(<the same roll key>) instead of campaign_seed.get_rng(<key>),
# so it draws from a different stream. It is unreachable in normal play, because boot() always
# populates flow_ctx.campaign_seed; _t_retreat_branch forces it to prove which branch production takes.

const RETREAT_TICK_OUTCOMES: Array = [
	{ "pad": 0, "snapshot_type": "flow.resolve",   "success": true,  "tick": 7 },
	{ "pad": 1, "snapshot_type": "flow.resolve",   "success": true,  "tick": 8 },
	{ "pad": 2, "snapshot_type": "flow.resolve",   "success": true,  "tick": 9 },
	{ "pad": 3, "snapshot_type": "flow.resolve",   "success": true,  "tick": 10 },
]
const RETREAT_FALLBACK_OUTCOME: Dictionary = { "snapshot_type": "flow.resolve", "success": true }

## A retreat that has a real chance of failing (a 100 percent chance short-circuits the roll's
## observable effect and would pin nothing about the tick).
const RETREAT_SUCCESS_PCT := 50


## Runs one retreat at a controlled tick offset. Returns the tick it landed on and the outcome.
static func _retreat_probe(tag: String, padding_dispatches: int, null_seed: bool) -> Dictionary:
	var env: Dictionary = _setup(EncounterResolutionModes.COMBAT, tag)
	if env.is_empty():
		return { "ok": false, "error": "setup failed for %s" % tag }
	var runtime: FlowRuntime = env["runtime"]
	var flow_ctx: FlowContext = env["flow_ctx"]
	flow_ctx.save_data["economy"]["ase"] = 500

	# "debug.seed.show" only reads and logs (FlowTransactionTests pins it as flush-free), so it
	# is a pure tick pump: it advances sim_tick and changes nothing else.
	for _i in range(padding_dispatches):
		runtime.dispatch({ "type": "debug.seed.show" })

	if null_seed:
		flow_ctx.campaign_seed = null

	var tick_at_dispatch: int = int(flow_ctx.sim_tick)
	RetreatTests.force_chance(flow_ctx, RETREAT_SUCCESS_PCT)
	runtime.dispatch({ "type": "encounter.retreat", "ase_cost": 0 })
	# Success clears the encounter and publishes the retreat-return resolve card; failure
	# falls through to _handle_combat_init and leaves the context in place.
	var success: bool = flow_ctx.encounter_ctx == null
	return {
		"ok":               true,
		"tick":             tick_at_dispatch,
		"success":          success,
		"snapshot_type":    str((flow_ctx.last_snapshot as Dictionary).get("type", "")),
	}


static func _t_retreat_tick_independent() -> Dictionary:
	var observed: Array = []
	for pad in [0, 1, 2, 3]:
		var p: Dictionary = _retreat_probe("cb_retreat_pad%d" % pad, pad, false)
		if not bool(p.get("ok", false)):
			return p
		observed.append({ "pad": pad, "tick": int(p["tick"]), "success": bool(p["success"]), "snapshot_type": str(p["snapshot_type"]) })

	if RECORD_MODE or RETREAT_TICK_OUTCOMES.is_empty():
		print("CB_RECORD retreat_tick = %s" % JSON.stringify(observed))
		if RECORD_MODE:
			return { "ok": true }
		return { "ok": false, "error": "no recorded retreat baseline — constant is empty (see CB_RECORD output)" }

	if JSON.stringify(observed) != JSON.stringify(RETREAT_TICK_OUTCOMES):
		return { "ok": false, "error": "retreat tick/outcome table changed — the roll or the saved state it reads moved:\n  expected=%s\n  actual  =%s" \
			% [JSON.stringify(RETREAT_TICK_OUTCOMES), JSON.stringify(observed)] }

	# The proof of tick independence: the ticks differ across rows, so every row must have the
	# same outcome. Different outcomes mean the tick is back in the roll key.
	var outcomes: Dictionary = {}
	for row_v in RETREAT_TICK_OUTCOMES:
		var row: Dictionary = row_v
		outcomes["%s|%s" % [bool(row.get("success", false)), str(row.get("snapshot_type", ""))]] = true
	if outcomes.size() != 1:
		return { "ok": false, "error": "padding offsets produced different retreat outcomes — the roll depends on the dispatch tick again (table=%s)" % JSON.stringify(RETREAT_TICK_OUTCOMES) }
	return { "ok": true }


static func _t_retreat_branch() -> Dictionary:
	# Production always takes the seeded branch: boot() populates campaign_seed.
	var env: Dictionary = _setup(EncounterResolutionModes.COMBAT, "cb_retreat_branch")
	if env.is_empty():
		return { "ok": false, "error": "setup failed" }
	var flow_ctx: FlowContext = env["flow_ctx"]
	if flow_ctx.campaign_seed == null:
		return { "ok": false, "error": "campaign_seed was null after boot() — the primary seeded branch would not be the one production takes" }

	# CHARACTERIZATION — current behaviour, not necessarily correct: the null-seed fallback in
	# _handle_encounter_retreat uses hash(roll_key), a different stream from campaign_seed.get_rng(roll_key).
	# Forced here purely to prove it is reachable code with an observable, deterministic outcome —
	# not to endorse it.
	var p: Dictionary = _retreat_probe("cb_retreat_fallback", 0, true)
	if not bool(p.get("ok", false)):
		return p
	var observed: Dictionary = { "success": bool(p["success"]), "snapshot_type": str(p["snapshot_type"]) }
	if RECORD_MODE or RETREAT_FALLBACK_OUTCOME.is_empty():
		print("CB_RECORD retreat_fallback = %s" % JSON.stringify(observed))
		if RECORD_MODE:
			return { "ok": true }
		return { "ok": false, "error": "no recorded retreat fallback baseline — constant is empty (see CB_RECORD output)" }
	if JSON.stringify(observed) != JSON.stringify(RETREAT_FALLBACK_OUTCOME):
		return { "ok": false, "error": "retreat fallback branch outcome changed: expected=%s actual=%s" % [JSON.stringify(RETREAT_FALLBACK_OUTCOME), JSON.stringify(observed)] }
	return { "ok": true }


# ---------------------------------------------------------------------------
# E — the two dormant actions
# ---------------------------------------------------------------------------

const ADVANCE_RESULT: Dictionary = {
	"encounter_alive": true,
	"flushes":         [],
	"snapshot_type":   "flow.encounter",
	# from_state is "encounter.setup", not "": dispatch()'s common closure bootstraps the
	# encounter machine on the FIRST dispatch after an encounter context exists (the same
	# closure tests/FlowTransactionTests.gd documents), so by the time this action lands the
	# machine has already been started into SETUP. encounter.advance then jumps straight to
	# BLESSING with no phase guard of its own.
	"transitions":     ["state.encounter|encounter.setup|encounter.blessing|ui.encounter.advance"],
}
const COMPLETE_RESULT: Dictionary = {
	"encounter_ctx_null":     true,
	"encounter_machine_null": true,
	"flushes":                ["encounter.emotion_drift"],
	"snapshot_type":          "flow.resolve",
	"transitions":            ["state.flow|flow.splash|flow.resolve|ui.encounter.complete"],
}


## "encounter.advance" (FlowRuntime.gd:389). Registered, functional, and unreachable from any
## shipped snapshot — no snapshot builder emits an action of this type. Before this test no test
## in the repository dispatched it, so a Phase 6 edit to those nine lines had no guard at all.
static func _t_encounter_advance() -> Dictionary:
	var env: Dictionary = _setup(EncounterResolutionModes.COMBAT, "cb_advance")
	if env.is_empty():
		return { "ok": false, "error": "setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var flow_ctx: FlowContext = env["flow_ctx"]
	var logger: StructuredLogger = runtime.logger
	logger.set_level(StructuredLogger.LEVEL_DEBUG)
	if not _drain_pending_save(runtime):
		return { "ok": false, "error": "setup's queued save did not drain" }
	logger.clear()

	var out: Dictionary = runtime.dispatch({ "type": "encounter.advance", "to": EncounterStateIds.BLESSING })

	var observed: Dictionary = {
		"snapshot_type":   str(out.get("type", "")),
		"transitions":     _transition_events(logger),
		"flushes":         _flush_events(logger),
		"encounter_alive": flow_ctx.encounter_ctx != null,
	}
	if RECORD_MODE or ADVANCE_RESULT.is_empty():
		print("CB_RECORD advance = %s" % JSON.stringify(observed))
		if RECORD_MODE:
			return { "ok": true }
		return { "ok": false, "error": "no recorded encounter.advance baseline — constant is empty (see CB_RECORD output)" }
	if JSON.stringify(observed) != JSON.stringify(ADVANCE_RESULT):
		return { "ok": false, "error": "encounter.advance behaviour changed:\n  expected=%s\n  actual  =%s" % [JSON.stringify(ADVANCE_RESULT), JSON.stringify(observed)] }
	return { "ok": true }


## The guard arm of the same nine lines: with no encounter context the handler logs and does
## nothing. Pinned so a restructure cannot turn a no-op into a crash or a transition.
static func _t_encounter_advance_no_ctx() -> Dictionary:
	var env: Dictionary = _setup(EncounterResolutionModes.COMBAT, "cb_advance_noctx")
	if env.is_empty():
		return { "ok": false, "error": "setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var flow_ctx: FlowContext = env["flow_ctx"]
	var logger: StructuredLogger = runtime.logger
	logger.set_level(StructuredLogger.LEVEL_DEBUG)

	if not _drain_pending_save(runtime):
		return { "ok": false, "error": "setup's queued save did not drain" }
	flow_ctx.encounter_ctx = null
	flow_ctx.encounter_machine = null
	var before: String = JSON.stringify(flow_ctx.last_snapshot)
	logger.clear()

	var out: Dictionary = runtime.dispatch({ "type": "encounter.advance", "to": EncounterStateIds.BLESSING })

	var mismatches: Array = []
	if not _has_log(logger, "ui.encounter.advance"):
		mismatches.append("expected a ui.encounter.advance debug log for the uninitialized-encounter arm")
	if not _transition_events(logger).is_empty():
		mismatches.append("uninitialized encounter.advance transitioned a state machine: %s" % JSON.stringify(_transition_events(logger)))
	if not _flush_events(logger).is_empty():
		mismatches.append("uninitialized encounter.advance requested a save: %s" % JSON.stringify(_flush_events(logger)))
	if JSON.stringify(flow_ctx.last_snapshot) != before:
		mismatches.append("uninitialized encounter.advance changed the published snapshot")
	if JSON.stringify(out) != before:
		mismatches.append("dispatch() did not return the unchanged snapshot")
	if not mismatches.is_empty():
		return { "ok": false, "error": " | ".join(mismatches) }
	return { "ok": true }


## "encounter.complete" (FlowRuntime.gd:403). Same story: registered, functional, unreachable,
## and never dispatched by any test. It applies encounter emotion drift, clears the ally fields,
## nulls the encounter context and transitions the FLOW machine to RESOLVE — four side effects
## in nine lines, previously unguarded.
static func _t_encounter_complete() -> Dictionary:
	var env: Dictionary = _setup(EncounterResolutionModes.COMBAT, "cb_complete")
	if env.is_empty():
		return { "ok": false, "error": "setup failed" }
	var runtime: FlowRuntime = env["runtime"]
	var flow_ctx: FlowContext = env["flow_ctx"]
	var logger: StructuredLogger = runtime.logger
	logger.set_level(StructuredLogger.LEVEL_DEBUG)
	if not _drain_pending_save(runtime):
		return { "ok": false, "error": "setup's queued save did not drain" }
	logger.clear()

	var out: Dictionary = runtime.dispatch({ "type": "encounter.complete", "outcome": "victory" })

	var observed: Dictionary = {
		"snapshot_type":       str(out.get("type", "")),
		"transitions":         _transition_events(logger),
		"flushes":             _flush_events(logger),
		"encounter_ctx_null":     flow_ctx.encounter_ctx == null,
		"encounter_machine_null": flow_ctx.encounter_machine == null,
	}
	if RECORD_MODE or COMPLETE_RESULT.is_empty():
		print("CB_RECORD complete = %s" % JSON.stringify(observed))
		if RECORD_MODE:
			return { "ok": true }
		return { "ok": false, "error": "no recorded encounter.complete baseline — constant is empty (see CB_RECORD output)" }
	if JSON.stringify(observed) != JSON.stringify(COMPLETE_RESULT):
		return { "ok": false, "error": "encounter.complete behaviour changed:\n  expected=%s\n  actual  =%s" % [JSON.stringify(COMPLETE_RESULT), JSON.stringify(observed)] }
	return { "ok": true }
