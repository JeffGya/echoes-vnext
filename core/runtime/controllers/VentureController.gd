# res://core/runtime/controllers/VentureController.gd
# V2-INFRA-003 Phase 5 Slice D: the VENTURE domain extracted out of FlowRuntime.gd, following
# the contract WeaveController/VowController/DebugController/ProgressionController/
# EconomySettlementController/SanctumController/OnboardingController/ContactController set
# (see WeaveController.gd for the full contract writeup).
#
# CONTRACT:
#   - Typed RefCounted. Explicit typed dependencies passed at construction — no autoloads,
#     no service locator, no reaching back into FlowRuntime.
#   - No flow_machine reference — this controller does not (and structurally cannot)
#     transition state or refresh a snapshot itself. Every handler returns a
#     FlowActionOutcome; FlowRuntime._apply_action_outcome() is the single place that acts on it.
#   - Never calls another controller. Never calls SaveService directly — saves go through
#     flow_ctx.request_save(reason).
#   - No UI or scene-tree reference.
#   - Reached through FlowRuntime._venture_controller(), a per-call factory.
#
# Owns 12 actions: stage.advance_turn, stage.engage_situation, stage.resolve_situation_choice,
# flow.complete_stage, stage.return_home, stage.ignore_situation, stage.retreat_return,
# stage.standoff_return, directive.select,
# stage.dismiss_overlay, flow.select_realm (also serves debug.realm.select), and — added in Phase 6
# Slice 6F — flow.select_stage.
#
# ---------------------------------------------------------------------------
# STEP 0a — what could NOT move in Slice D, and why it moved in Slice 6F
# ---------------------------------------------------------------------------
#
# SLICE D RECORDED (SUPERSEDED — see SLICE 6F below): flow.select_stage had to stay inline on
# FlowRuntime.dispatch(), because its body called
# `_progression_controller().persist_equipped_skills(t)` before transitioning to STAGE.
# Moving the case here would have made VentureController call ProgressionController, which
# AGENTS.md forbids outright ("Controllers must never call one another").
#
# SLICE 6F RESOLVED IT, by doing precisely the fix Slice D named. persist_equipped_skills is now
# core/progression/SkillLoadoutService.gd::persist_equipped_skills — a service, reachable by any
# caller — so no controller-to-controller call remains and the case moved here verbatim as
# handle_select_stage(). Nothing was duplicated and no lookalike API was substituted; the single
# definition moved and both the old and new owners are forwarder-free. With this, every action
# FlowRuntime.dispatch() routes has exactly one non-provisional owner.
#
# _apply_victory_return_to_explore and _handle_encounter_retreat also stay on FlowRuntime —
# neither is in this slice's move list, and the first reads flow_machine._current_state_id
# (recorded by Slice B).
#
# ---------------------------------------------------------------------------
# STEP 0b — THE CONTACT SEAM
# ---------------------------------------------------------------------------
#
# stage.engage_situation routes NPC-with-contact situations into the conversation setup that
# Slice C left on FlowRuntime as _start_contact_conversation. A controller may not call
# ContactController, so that route now passes through a SERVICE:
# core/realms/ContactConversationService.start_conversation(). See that file's header for the
# full reasoning and for the CORRECTION it records against ContactController's STEP 0 note —
# in short, the "services take no flow_machine" objection dissolves because the only
# flow_machine work on that path was the trailing
#   flow_ctx.last_snapshot = StageExploreSnapshotBuilder.build(flow_ctx, t)
#   flow_machine.refresh_snapshot(flow_ctx, logger, t)
# pair, which handle_engage_situation() now returns as
# FlowActionOutcome.snapshot_outcome(StageExploreSnapshotBuilder.build(flow_ctx, t)) — the
# exact assign-then-refresh _apply_action_outcome() performs. The service publishes nothing.
#
# ---------------------------------------------------------------------------
# SIZE — how this file stays inside its budget
# ---------------------------------------------------------------------------
# The eleven pre-extraction bodies total ~1,040 lines. A controller routes an action, applies
# domain calls and returns an outcome; it does not hold long procedural bodies. The four
# heaviest bodies therefore moved into core/realms/ActiveStageService.gd — the service
# Slice A built for exactly this — as advance_turn(), engage_situation() and
# resolve_situation_choice(), each returning a plain verdict this file translates into an
# outcome. Two snapshot PRODUCERS moved there too: build_scout_return_snapshot() (two callers
# in two domains — handle_return_home here and FlowRuntime._handle_encounter_retreat — and it
# reads FlowContext, so ResolveSnapshotBuilder's no-FlowContext purity contract disqualifies
# that file as its home) and build_situation_resolve_snapshot() (reached from both situation
# handlers). Nothing was duplicated and no lookalike API was substituted.
#
# SLICE E UPDATE — those five landed on ActiveStageService and took it to 1,461 lines,
# past the ~1,000-line guard. Slice E re-homed them without changing behaviour, so this file's
# call sites now read:
#   advance_turn                     → StageExploreTurnService              (_turn_service())
#   engage_situation                 → SituationEngagementService  (_situation_engagement_service())
#   resolve_situation_choice         → SituationEngagementService  (_situation_engagement_service())
#   build_scout_return_snapshot      → VentureResolveSnapshotBuilder (static)
#   build_situation_resolve_snapshot → VentureResolveSnapshotBuilder (static)
# The producers moved BESIDE ResolveSnapshotBuilder, not INTO it — the purity contract quoted
# above is intact and untouched. See VentureResolveSnapshotBuilder.gd's header.
#
# ---------------------------------------------------------------------------
# TRANSLATIONS APPLIED (the only edits to the moved bodies)
# ---------------------------------------------------------------------------
#
# 1) `flow_ctx.last_snapshot = <build>` + `flow_machine.refresh_snapshot(...)`
#    → `return FlowActionOutcome.snapshot_outcome(<build>)`.
#
# 2) `flow_ctx.last_snapshot = <build>` + `flow_machine.transition(RESOLVE, ...)` with NO
#    refresh between them (handle_return_home's escape success, and the situation resolve
#    screen) → snapshot_outcome_no_refresh() + transition_to. suppress_refresh is REQUIRED,
#    not stylistic: plain snapshot_outcome() would inject a refresh that never ran before.
#
# 3) A BARE `flow_machine.refresh_snapshot(...)` with no preceding assignment →
#    FlowActionOutcome.refresh_outcome(), a shape added by this slice. Two paths need it:
#    stage.advance_turn's not-exploring guard, and directive.select when the live snapshot is
#    not flow.stage. handled_outcome() would silently DROP that refresh.
#
# 4) `flow_machine.transition(X, ...)` + bare `return` → FlowActionOutcome.transition_outcome().
#
# 5) Every bare `return` guard → FlowActionOutcome.handled_outcome() — matches the
#    pre-extraction void return exactly (no snapshot, no refresh, no transition, no save).
#
# 6) `_mark_save_requested(reason)` → `flow_ctx.request_save(reason)`, at the ORIGINAL point.
#    Deliberately NOT translated to FlowActionOutcome.with_save_reason(): _apply_action_outcome()
#    applies save_reasons AFTER the transition, and FlowContext.request_save() appends to a
#    "|"-joined string FlowRuntime logs at its save choke point — deferring a reason past a
#    transition whose enter() may itself request a save would reorder that string.
#
# ---------------------------------------------------------------------------
# DETERMINISM
# ---------------------------------------------------------------------------
# 1) THE ESCAPE ROLL. Seed path "stage.escape.%s.%d" % [stage_id, turn_count]. The turn_count
#    READ is in handle_return_home() below; the INCREMENT is inside
#    StageExploreTurnService.advance_turn(). They are different handlers and both moved in
#    this slice; their relative order is unchanged — the increment still happens only on an
#    advance, after target selection, and the read still happens only on a return-home attempt.
#    No seed path string was edited and no draw was reordered inside a generator.
# 2) CONVERSATION TEXT IS TICK-DERIVED. ConversationService uses (t + str(echo_id).hash()) % 997
#    and dispatch() computes one tick per action, so adding, removing or reordering a dispatch
#    changes what an NPC says. This slice adds, removes and reorders none.
#    tests/ConversationRepairTests.gd guards it.
# All other venture randomness is path-derived (CampaignSeed.get_rng_from(realm_seed, path)),
# so extraction is safe.
#
# ---------------------------------------------------------------------------
# DEFECTS REPRODUCED, NOT FIXED (this slice is pure extraction)
# ---------------------------------------------------------------------------
# KNOWN DEFECT 1 — FIXED IN PHASE 8 (register D05). handle_complete_stage() on a NO-ENCOUNTER
#   path (encounter_ctx == null) defaulted `outcome` to "loss", so a stage completed without any
#   encounter paid nothing and was flavoured as a defeat by apply_encounter_emotion_drift / the
#   bond hooks, and wrote its Thread segment with grade "F" (= "broken"). The four
#   encounter-consequence hooks are now skipped when there was no encounter, the segment grade
#   comes from NO_COMBAT_GRADE, and the stage settlement below pays the stage regardless of
#   whether a fight happened. See the comments at each site.
# KNOWN DEFECT 2 — FIXED IN PHASE 8 (register D39). ActiveStageService.get_stage_base_reward()
#   read objectives[0] only, under a key ObjectiveModel never writes, so it returned a flat 30
#   for every stage while RewardCalc SUMMED the same stage's weights. Both readers now call
#   RewardCalc.base_reward(). Reached from handle_return_home() below.
# KNOWN DEFECT 3 — FIXED (register D37/D38). The victory-return path
#   (FlowRuntime._apply_victory_return_to_explore → resolve_combat_situation_and_objective)
#   now passes skip_if_already_resolved=true and commit_only_when_modified=true, so it can no
#   longer double-increment explore_map.objectives_found or commit, save and log a resolution
#   that matched nothing.
# ---------------------------------------------------------------------------

class_name VentureController
extends RefCounted

## V2-INFRA-003 Phase 8 (defect D05): the Thread-segment grade for a stage completed without any
## encounter. "C" maps to `"compromised"` in `data.threads.segment_quality_by_grade` — the stage
## counts toward the realm's recovery, but earns none of the `"clean"` tier that "S"/"A" give.
## Before Phase 8 this path silently used the "F" default, i.e. `"broken"`.
const NO_COMBAT_GRADE: String = "C"
const StagePartyStanceScript := preload("res://core/movement/StagePartyStance.gd")
const StageBondInterruptScript := preload("res://core/realms/StageBondInterrupt.gd")
const BOND_CHOICES: Array[String] = ["rescue", "abandon"]

var flow_ctx: FlowContext
var config_service: ConfigService
var econ: EconomyService
var directive_service: DirectiveService
var logger: StructuredLogger


func _init(
	_flow_ctx: FlowContext,
	_config_service: ConfigService,
	_econ: EconomyService,
	_directive_service: DirectiveService,
	_logger: StructuredLogger
) -> void:
	flow_ctx = _flow_ctx
	config_service = _config_service
	econ = _econ
	directive_service = _directive_service
	logger = _logger


# ---------------------------------------------------------------------------
# Per-call service factories (same rationale as FlowRuntime's own: cheap RefCounted,
# always correct even when flow_ctx is replaced after construction).
# ---------------------------------------------------------------------------

## V2-INFRA-003 Phase 5 Slice E: the stage-explore procedure bodies split in two when
## ActiveStageService passed the ~1,000-line guard. advance_turn lives on
## StageExploreTurnService; engage_situation / resolve_situation_choice on
## SituationEngagementService. Both take the same (flow_ctx, config_service, logger)
## constructor, so this is two factory lines where there was one.
func _turn_service() -> StageExploreTurnService:
	return StageExploreTurnService.new(flow_ctx, config_service, logger)


func _situation_engagement_service() -> SituationEngagementService:
	return SituationEngagementService.new(flow_ctx, config_service, logger)


func _voice_service() -> NarrativeVoiceService:
	return NarrativeVoiceService.new(flow_ctx, config_service, logger)


func _emotion_consequence_service() -> EmotionConsequenceService:
	return EmotionConsequenceService.new(flow_ctx, config_service, logger)


func _vow_consequence_service() -> VowConsequenceService:
	return VowConsequenceService.new(flow_ctx, config_service, econ, logger)


func _recruitment_consequence_service() -> RecruitmentConsequenceService:
	return RecruitmentConsequenceService.new(flow_ctx, config_service, logger)


## V2-INFRA-003 Phase 6 Slice 6F: reaches the skill loadout persist that flow.select_stage runs
## before entering a stage. Takes (flow_ctx, logger) only — the service reads no config, and an
## unused config_service field would be a speculative dependency.
func _skill_loadout_service() -> SkillLoadoutService:
	return SkillLoadoutService.new(flow_ctx, logger)


# ---------------------------------------------------------------------------
# Stage exploration (V2-STAGE-001)
# ---------------------------------------------------------------------------

## stage.advance_turn — move the party toward the nearest unresolved situation
## (directive-guided), lifting fog per step and queueing an engagement popup on arrival.
## The whole turn body lives in StageExploreTurnService.advance_turn(); this maps its
## status onto the four pre-extraction snapshot tails.
func handle_advance_turn(_action: Dictionary, t: int) -> FlowActionOutcome:
	var status := _turn_service().advance_turn(directive_service, t)
	if status == "not_exploring" or status == "bond_pending":
		# Pre-extraction: a BARE flow_machine.refresh_snapshot() with no rebuild.
		return FlowActionOutcome.refresh_outcome()
	# no_stage / no_target / advanced all rebuilt from save_data then refreshed.
	# refresh_snapshot() alone only re-validates ctx.last_snapshot — it does not rebuild.
	return FlowActionOutcome.snapshot_outcome(StageExploreSnapshotBuilder.build(flow_ctx, t))


## stage.engage_situation — resolve a situation the party has reached.
## Routes: combat/shrine → flow.encounter; NPC-with-contact → conversation (via the contact
## seam service); choice panel → overlay on the explore snapshot; everything else → the
## situation resolve card on flow.resolve.
func handle_engage_situation(action: Dictionary, t: int) -> FlowActionOutcome:
	if _bond_stop_pending():
		return _refuse_while_bond_stop("stage.engage_situation", t)
	var sit_id := str(action.get("situation_id", ""))
	var verdict := _situation_engagement_service().engage_situation(sit_id, econ, t)
	match str(verdict.get("outcome", "")):
		"async":
			# V2-COMBAT-003.5 Phase 2a (board variety): encounter_id previously identified only
			# the STAGE (realm_id + stage_id, set once in handle_select_stage), so every fight
			# inside one stage shared the same seed identity and produced identical terrain and
			# spawn cells every time. sit_id (the encountered situation's own "sit.<idx>" id,
			# unique per stage — RealmGenerator._place_situations) is appended here so each fight
			# gets a distinct encounter_id. Every seed path keyed on encounter_id
			# (EncounterSetupService terrain/board/placement, EncounterObjectiveSpawnService,
			# CombatRoundObjectiveService theft, retreat, RecruitmentConsequenceService,
			# LiveMovementContextService) now varies per encounter with no other change needed.
			flow_ctx.encounter_id = flow_ctx.realm_id + "." + flow_ctx.stage_id + "." + sit_id
			return FlowActionOutcome.transition_outcome(
				FlowStateIds.ENCOUNTER, str(verdict.get("reason", ""))
			)
		"contact":
			return FlowActionOutcome.snapshot_outcome(StageExploreSnapshotBuilder.build(flow_ctx, t))
		"choice":
			# Do not resolve — player must pick a choice first.
			var _snap := StageExploreSnapshotBuilder.build(flow_ctx, t)
			_snap["data"]["situation_overlay"] = {
				"situation_id": str(verdict.get("situation_id", "")),
				"type":         str(verdict.get("type", "")),
				"result_text":  "",
				"panel_kind":   "choice",
				"choices":      verdict.get("choices", []),
			}
			return FlowActionOutcome.snapshot_outcome(_snap)
		"resolved":
			return _situation_resolve_outcome(verdict, t)
		_:
			return FlowActionOutcome.handled_outcome()


## stage.resolve_situation_choice — player picked an option on a choice overlay
## (obstacle / structure). Payload: { "situation_id": String, "choice_id": String }.
func handle_resolve_situation_choice(action: Dictionary, t: int) -> FlowActionOutcome:
	if _bond_stop_pending():
		return _refuse_while_bond_stop("stage.resolve_situation_choice", t)
	var verdict := _situation_engagement_service().resolve_situation_choice(
		str(action.get("situation_id", "")), str(action.get("choice_id", "")), t
	)
	if str(verdict.get("outcome", "")) != "resolved":
		return FlowActionOutcome.handled_outcome()
	return _situation_resolve_outcome(verdict, t)


## P1 CLOSE: shared tail for both situation handlers — build the resolve card and route to the
## RESOLVE screen. Pre-extraction (_resolve_situation_to_screen) this assigned
## flow_ctx.last_snapshot and transitioned with NO refresh in between, hence
## snapshot_outcome_no_refresh(). `resolved=true` and the save were already applied by the
## session service, exactly as the pre-extraction caller applied them.
func _situation_resolve_outcome(verdict: Dictionary, t: int) -> FlowActionOutcome:
	var sit_v: Variant = verdict.get("sit", {})
	var sit: Dictionary = sit_v if sit_v is Dictionary else {}
	var emo_v: Variant = verdict.get("emotion_summary", [])
	var eff_v: Variant = verdict.get("effects", [])
	var _snap := VentureResolveSnapshotBuilder.build_situation_resolve_snapshot(
		sit,
		str(verdict.get("summary_line", "")),
		emo_v if emo_v is Array else [],
		eff_v if eff_v is Array else [],
		int(verdict.get("ase_gathered", 0)),
		t
	)
	var outcome := FlowActionOutcome.snapshot_outcome_no_refresh(_snap)
	outcome.transition_to = FlowStateIds.RESOLVE
	outcome.transition_reason = "stage.situation.resolve_screen"
	return outcome


## stage.return_home — party attempts to leave before completing all objectives. Refused with `not_on_path`
## unless the last snapshot is `flow.stage_explore` (the failed-escape overlay and the standoff confirmation are
## that type too): a repeat from the scout-return card or the Sanctum would draw the held pieces a second time.
## A refusal settles, draws, saves and publishes nothing.
## Escape check: seeded roll > (stages.escape_base_threshold - bent escape bonus) = success.
## Success → party_state = "escaped", the settle roll pays, transition to the scout-return card.
## Failure → return_home_result overlay on the explore snapshot.
##
## DETERMINISM: the turn_count READ below is the counterpart of the increment inside
## StageExploreTurnService.advance_turn(). Do not move either relative to the other.
func handle_return_home(_action: Dictionary, t: int) -> FlowActionOutcome:
	if _bond_stop_pending():
		return _refuse_while_bond_stop("stage.return_home", t)
	var _on_type := str(flow_ctx.last_snapshot.get("type", ""))
	if _on_type != FlowStateIds.STAGE_EXPLORE:
		logger.info(t, "stage.return.denied", "return_home refused: the party is not on the path", {
			"reason_key": "not_on_path", "snapshot_type": _on_type })
		return FlowActionOutcome.error_outcome("not_on_path")
	var stage := RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		logger.debug(t, "stage.return.no_stage", "return_home: no active stage", {})
		return FlowActionOutcome.handled_outcome()

	var map_v: Variant = stage.get("explore_map", {})
	var explore_map: Dictionary = map_v if map_v is Dictionary else {}

	var turn_count := int(explore_map.get("turn_count", 0))
	var realm_seed := int(flow_ctx.save_data.get("realms", {}).get(flow_ctx.realm_id, {}).get("seed", 0))

	# V2-STAGE-004-P2: directive-driven escape threshold
	var directive := directive_service.get_active_directive()
	var escape_bonus: int = StagePartyStanceScript.escape_bonus(
		_turn_service().read_party_echoes(), directive, ConfigService.get_party_stance_cfg(config_service))
	var escape_threshold := maxi(0, ConfigService.get_escape_base_threshold(config_service) - escape_bonus)

	var rng := CampaignSeed.get_rng_from(
		realm_seed,
		"stage.escape.%s.%d" % [flow_ctx.stage_id, turn_count]
	)
	var roll := rng.randi_range(0, 100)
	var success := roll > escape_threshold

	logger.info(t, "stage.return_home", "Party return home attempt", {
		"stage_id":        flow_ctx.stage_id,
		"roll":            roll,
		"escape_threshold": escape_threshold,
		"success":         success,
		"turn_count":      turn_count,
	})

	if success:
		return _finish_leave(stage, explore_map, directive, "scout_return",
			["stage.escaped", "return_home_settle", "stage.return_home.scout_return"], t)

	# Escape failed — show overlay. Full consequence mechanic deferred to V2-INTEL-002.
	# V2-STAGE-004 P5 (playtest fix): Anansi event (d) — a failed return-home escape roll is
	# a genuine narrative beat. Clear any stale snippet first, then fire (gated by config).
	explore_map["travel_snippet"] = ""
	_voice_service().fire_anansi_snippet(explore_map, "return_home_failed", t)
	stage["explore_map"] = explore_map
	RealmService.write_stage_back(flow_ctx, stage)
	var snap_fail := StageExploreSnapshotBuilder.build(flow_ctx, t)
	snap_fail["data"]["return_home_result"] = {
		"success": false,
		"message": "It was not possible to escape at the moment. Move on, we can try again later.",
	}
	return FlowActionOutcome.snapshot_outcome(snap_fail)


## The tail of every early leave (the escape and the all-benched leave): the party is out, one roll settles the
## packs (D-104 to D-106, ANSWERS #87), the Sanctum tick runs and the leave card is built.
## `reasons`: [save reason, ledger reason, transition reason].
func _finish_leave(stage: Dictionary, explore_map: Dictionary, directive: Dictionary, run_type: String, reasons: Array,
		t: int, thread_marked: bool = false, keep_all: bool = false) -> FlowActionOutcome:
	explore_map["party_state"] = StageExploreModel.STATE_ESCAPED
	stage["explore_map"] = explore_map
	InventoryRules.clear_path_marks(stage)
	RealmService.write_stage_back(flow_ctx, stage)
	flow_ctx.request_save(str(reasons[0]))

	var _settle := StageSettlementService.settle_leave(flow_ctx, config_service, econ,
		StageSettlementService.retention_mul(directive), str(reasons[1]), logger, t, keep_all)
	flow_ctx.pending_scout_return_ase            = _settle["ase"]
	flow_ctx.pending_scout_return_ekwan          = _settle["ekwan"]
	flow_ctx.pending_scout_return_intel_count    = _settle["intel_count"]
	flow_ctx.pending_scout_return_settle_outcome = _settle["outcome"]
	flow_ctx.pending_scout_return_items          = StageSettlementService.card_items(_settle["items"])

	_emotion_consequence_service().apply_sanctum_emotion_tick(t)
	var _outcome := FlowActionOutcome.snapshot_outcome_no_refresh(
		VentureResolveSnapshotBuilder.build_scout_return_snapshot(flow_ctx, t, run_type, thread_marked)
	)
	_outcome.transition_to = FlowStateIds.RESOLVE
	_outcome.transition_reason = str(reasons[2])
	return _outcome


## stage.ignore_situation — V2-STAGE-002: dismiss the engagement popup without resolving.
## Clears pending_situation_id — intel gathered (revealed state) is preserved. Party stays
## parked at the situation's position; the next Advance naturally bypasses it.
func handle_ignore_situation(_action: Dictionary, t: int) -> FlowActionOutcome:
	if _bond_stop_pending():
		return _refuse_while_bond_stop("stage.ignore_situation", t)
	var stage := RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		return FlowActionOutcome.handled_outcome()
	var map_v: Variant = stage.get("explore_map", {})
	var explore_map: Dictionary = map_v if map_v is Dictionary else {}

	var sit_id := str(explore_map.get("pending_situation_id", ""))

	# V2-STAGE-004 Phase 2.5 (pass-fix): mark the ignored situation as passed=true
	# so find_explore_target skips it in Tiers 1–2 and the party explores the frontier
	# instead of immediately re-targeting the same node.  revealed stays true (it remains
	# visible on the map).  A passed OBJECTIVE is re-offered once the map is fully explored
	# (Tier 4) so the stage stays completable.
	if not sit_id.is_empty():
		var _pass_sits_v: Variant = explore_map.get("situations", [])
		var _pass_sits: Array = _pass_sits_v if _pass_sits_v is Array else []
		for _ps_v in _pass_sits:
			if not (_ps_v is Dictionary):
				continue
			var _ps: Dictionary = _ps_v
			if str(_ps.get("id", "")) == sit_id:
				_ps["passed"] = true
				# A fight a retreat or standoff passed is offered again on a later turn; ignoring that offer ends it.
				_ps.erase("retreat_pass_turn")
				break
		explore_map["situations"] = _pass_sits

	explore_map["pending_situation_id"] = ""
	stage["explore_map"] = explore_map
	RealmService.write_stage_back(flow_ctx, stage)
	flow_ctx.request_save("stage.ignore_situation")

	logger.debug(t, "stage.explore.situation_ignored", "Engagement popup dismissed — situation marked passed", {
		"stage_id":     flow_ctx.stage_id,
		"situation_id": sit_id,
	})

	return FlowActionOutcome.snapshot_outcome(StageExploreSnapshotBuilder.build(flow_ctx, t))


## stage.retreat_return — the pulled-back card's action (D-106). Goes back to the path. It is not a
## go_state, so the vow stage-entry check does not run a second time for the same visit.
func handle_retreat_return(_action: Dictionary, _t: int) -> FlowActionOutcome:
	var data_v: Variant = flow_ctx.last_snapshot.get("data", {})
	if not (data_v is Dictionary) or str((data_v as Dictionary).get("run_type", "")) != "retreat_return":
		return FlowActionOutcome.handled_outcome()
	return FlowActionOutcome.transition_outcome(FlowStateIds.STAGE_EXPLORE, "stage.retreat_return")


## stage.standoff_return — the standoff card's action (D-116). Back to the path, like stage.retreat_return
## (a dedicated action, so the vow stage-entry check does not run). `to_sanctum` is honoured only when the
## card offered the Sanctum button; it sets a one-shot flag that makes the stage_explore snapshot ask the UI
## to open the return confirmation. The escape check and the settle roll stay in stage.return_home.
func handle_standoff_return(action: Dictionary, _t: int) -> FlowActionOutcome:
	var data_v: Variant = flow_ctx.last_snapshot.get("data", {})
	if not (data_v is Dictionary) or str((data_v as Dictionary).get("run_type", "")) != "standoff":
		return FlowActionOutcome.handled_outcome()
	flow_ctx.pending_return_confirm = bool(action.get("to_sanctum", false)) \
		and bool((data_v as Dictionary).get("can_go_sanctum", false))
	return FlowActionOutcome.transition_outcome(FlowStateIds.STAGE_EXPLORE, "stage.standoff_return")


## stage.dismiss_overlay — rebuild the explore snapshot from save_data so overlay data
## (return_home_result, situation_overlay) is stripped. refresh_snapshot() alone just
## re-validates the stale snapshot. Pre-extraction the whole body sat inside the
## `not _stg.is_empty()` guard: with no active stage NOTHING happened, not even a refresh.
func handle_dismiss_overlay(_action: Dictionary, t: int) -> FlowActionOutcome:
	if RealmService.selected_stage(flow_ctx).is_empty():
		return FlowActionOutcome.handled_outcome()
	return FlowActionOutcome.snapshot_outcome(StageExploreSnapshotBuilder.build(flow_ctx, t))


## stage.bond_interrupt.resolve — the Keeper answers the bond stop. Payload: { "choice": "rescue" | "abandon" }.
## Both choices end the stop, so the party can always Advance again. A refusal writes nothing.
func handle_bond_interrupt_resolve(action: Dictionary, t: int) -> FlowActionOutcome:
	# Off the path, the explore snapshot this handler returns would replace another screen's snapshot.
	if str(flow_ctx.last_snapshot.get("type", "")) != FlowStateIds.STAGE_EXPLORE:
		logger.debug(t, "stage.bond_interrupt.refused", "The party is not on the path", { "reason_key": "not_on_path" })
		return FlowActionOutcome.error_outcome("not_on_path")
	if not _bond_stop_pending():
		logger.debug(t, "stage.bond_interrupt.refused", "No bond stop waits for an answer", { "reason_key": "no_bond_stop" })
		return FlowActionOutcome.error_outcome("no_bond_stop")
	var choice := str(action.get("choice", ""))
	if not BOND_CHOICES.has(choice):
		logger.debug(t, "stage.bond_interrupt.refused", "Unknown bond stop choice", { "reason_key": "unknown_choice", "choice": choice })
		return FlowActionOutcome.error_outcome("unknown_choice")
	var stage := RealmService.selected_stage(flow_ctx)
	var explore_map: Dictionary = stage["explore_map"]
	var record: Dictionary = (explore_map[StageBondInterruptScript.PENDING_KEY] as Dictionary).duplicate(true)
	StageBondInterruptScript.finish(explore_map, config_service)
	var consequences := BondConsequenceService.new(flow_ctx, config_service, logger)
	var bonds_before := consequences.bonds_copy()
	var outcome := _bond_interrupt_outcome(record, choice, stage, explore_map, t)
	var info: Dictionary = outcome["info"]
	var override: Dictionary = info.get("override", {})
	logger.info(t, "stage.bond_interrupt.resolved", "The Keeper answered the bond stop", {
		"echo_id": str(record.get("echo_id", "")), "choice": choice, "override_echo_id": str(override.get("echo_id", "")),
		"all_benched": bool(info.get("all_benched", false)) })
	if bool(info.get("all_benched", false)):
		return _all_benched_leave(stage, explore_map, info, t)
	var distressed_id := str(record.get("echo_id", ""))
	var party := StageBondInterruptScript.party_of(flow_ctx.save_data)
	StageBarks.set_card_barks(explore_map, StageBondInterruptScript.answer_lines(info, distressed_id, party, bonds_before,
		ConfigService.get_bond_cfg(config_service), StageBondInterruptScript.out_ids(flow_ctx.save_data, explore_map), record), flow_ctx.save_data, config_service)
	RealmService.write_stage_back(flow_ctx, stage)
	flow_ctx.request_save("stage.bond_interrupt.resolve")
	var snap := StageExploreSnapshotBuilder.build(flow_ctx, t)
	var answer := StageBondInterruptScript.answer_view(record, choice, info, consequences.biggest_bond_change(bonds_before))
	if answer.has("turned_back"):
		# In bond_answer, not card_barks: it plays once, before the rescue lines.
		(answer["turned_back"] as Dictionary)["line"] = StageBondInterruptScript.spoken_line("turn_back", distressed_id, party)
	StageExploreSnapshotBuilder.add_bond_answer(snap, answer)
	return FlowActionOutcome.snapshot_outcome(snap)


## Every party Echo is benched (D-27, D-35): a forced early leave with no escape roll, counted as a soft defeat. The
## shared-defeat bond trigger ran with the abandon (`info.soft_defeat`); the Thread gets a compromised segment; no rank
## cap. PendingResultService.classify reads run_type "all_benched" as a defeat. The leave tail requests the one save.
func _all_benched_leave(stage: Dictionary, explore_map: Dictionary, info: Dictionary, t: int) -> FlowActionOutcome:
	flow_ctx.bond_outcome = { "soft_defeat": (info.get("soft_defeat", {}) as Dictionary).duplicate(true) }
	var thread_cfg := ConfigService.get_threads_cfg(config_service)
	# contribute_segment writes the CURRENT stage's segment: a replayed earlier stage must not write it.
	var thread_marked := false
	if not thread_cfg.is_empty() and int(stage.get("index", -1)) == int(RealmService.get_active(flow_ctx).get("current_stage_index", -2)):
		RealmService.contribute_segment(flow_ctx, NO_COMBAT_GRADE, thread_cfg, t)
		thread_marked = _segment_compromised(int(stage.get("index", -1)))
	logger.info(t, "stage.bond_interrupt.all_benched", "Every party Echo is benched: the party leaves the path", {
		"stage_id": flow_ctx.stage_id, "benched": StageBondInterruptScript.out_ids(flow_ctx.save_data, explore_map) })
	return _finish_leave(stage, explore_map, directive_service.get_active_directive(), "all_benched",
		["stage.bond_interrupt.all_benched", "all_benched_settle", "stage.bond_interrupt.all_benched"], t, thread_marked)


## Nobody of the party can fight (V2-PROG-017 plan default 1), so the path cannot go on. After a won fight the party
## leaves with everything it carries: no roll, no defeat. Before a path, it goes to the Sanctum at once.
func handle_party_out(after_fight: bool, t: int) -> FlowActionOutcome:
	var stage := RealmService.selected_stage(flow_ctx)
	logger.info(t, "stage.party_out", "Every party Echo is Out: the party returns to the Sanctum", {
		"stage_id": flow_ctx.stage_id, "after_fight": after_fight })
	if not after_fight or stage.is_empty():
		return FlowActionOutcome.transition_outcome(FlowStateIds.SANCTUM, "stage.party_out")
	PendingResultService.drop(flow_ctx.save_data)  # the fight card was read; the leave card is the result now
	return _finish_leave(stage, stage.get("explore_map", {}), directive_service.get_active_directive(), "scout_return",
		["stage.party_out", "party_out_settle", "stage.party_out"], t, false, true)


## True when the active realm's stored Thread segment for `stage_index` has `quality_tier` "compromised".
func _segment_compromised(stage_index: int) -> bool:
	var realm_v: Variant = flow_ctx.save_data.get("realms", {}).get(flow_ctx.realm_id, {})
	var segs_v: Variant = (realm_v as Dictionary).get("realm_recovery_segments", []) if realm_v is Dictionary else []
	for seg_v in (segs_v if segs_v is Array else []):
		if seg_v is Dictionary and int((seg_v as Dictionary).get("stage_index", -1)) == stage_index:
			return str((seg_v as Dictionary).get("quality_tier", "")) == "compromised"
	return false


## The bond consequence of the choice, then the rescue cost. One bond budget per dispatch: any later bond write here
## shares it. The cost plan reads the stop-time state, so it runs before the bond answer moves any emotion.
## An Echo that overrides Keep going (D-09) turns it into the full rescue; `info.override` tells the caller.
func _bond_interrupt_outcome(record: Dictionary, choice: String, stage: Dictionary, explore_map: Dictionary, t: int) -> Dictionary:
	var bond_budget: Dictionary = {}
	var override: Dictionary = StageBondInterruptScript.claim_override(record, explore_map, flow_ctx.save_data,
		config_service) if choice == "abandon" else {}
	var applied := "rescue" if not override.is_empty() else choice
	var cost_plan: Dictionary = StageBondInterruptScript.rescue_cost_plan(record, flow_ctx.save_data,
		ConfigService.get_balance_data(config_service)) if applied == "rescue" else {}
	var shown: Dictionary = {}
	if applied == "rescue":
		var fx := ActiveStageService.get_payout_factors(flow_ctx, config_service)
		shown = StageBondInterruptScript.cost_preview(record, flow_ctx.save_data, stage, config_service,
			float(fx["realm_scale"]), float(fx["replay_factor"]))["rescue"]
	# Read around the call, so the reported fear change is the one that really happened (resilience, clamps).
	var turner: Dictionary = SanctumService.find_roster_echo(flow_ctx.save_data, str(override.get("echo_id", ""))) if not override.is_empty() else {}
	var fear_before := int((turner.get("emotion", {}) as Dictionary).get("fear_current", 0))
	var outcome := BondConsequenceService.new(flow_ctx, config_service, logger).apply_bond_interrupt(record, applied, explore_map,
		bond_budget, t, override)
	if not turner.is_empty():
		(outcome["info"] as Dictionary)["fear_change"] = int((turner.get("emotion", {}) as Dictionary).get("fear_current", 0)) - fear_before
	if not cost_plan.is_empty():
		(outcome["info"] as Dictionary)["cost"] = StageBondInterruptScript.apply_rescue_cost(cost_plan, record, stage, explore_map,
			ConfigService.get_rewards_cfg(config_service), logger, t, shown)
		(outcome["info"] as Dictionary)["step"] = StageBondInterruptScript.step_back(explore_map, record, logger, t)
	if not override.is_empty():
		var price: Dictionary = (outcome["info"] as Dictionary).get("override", {})
		logger.info(t, "stage.bond_interrupt.override", "An Echo acted against Keep going", {
			"rescued_id": str(record.get("echo_id", "")), "echo_id": str(override["echo_id"]), "band": str(override["band"]),
			"break_away": bool(override["break_away"]), "fear_delta": int(price.get("fear_delta", 0)),
			"obeyer_ids": (price.get("obeyers", []) as Array).map(func(o: Dictionary) -> String: return str(o["echo_id"])) })
	if applied == "abandon":
		var info: Dictionary = outcome["info"]
		info["benched_id"] = str(record.get("echo_id", ""))
		info["all_benched"] = StageBondInterruptScript.bench(explore_map, flow_ctx.save_data, str(info["benched_id"]))
		if info["all_benched"]:
			info["soft_defeat"] = BondConsequenceService.new(flow_ctx, config_service, logger).apply_soft_defeat(bond_budget, t)
	return outcome


## True while a bond stop waits on the selected stage. Every action that moves the party or leaves the
## path refuses then, so no exit skips the choice (D-74 f); dispatch does not enforce a disabled slot.
func _bond_stop_pending() -> bool:
	var map_v: Variant = RealmService.selected_stage(flow_ctx).get("explore_map", {})
	return map_v is Dictionary and (map_v as Dictionary).has(StageBondInterruptScript.PENDING_KEY)


func _refuse_while_bond_stop(action_type: String, t: int) -> FlowActionOutcome:
	logger.debug(t, "stage.bond_interrupt.refused", "A bond stop waits for an answer", {
		"reason_key": "bond_pending", "action": action_type })
	return FlowActionOutcome.error_outcome("bond_pending")


# ---------------------------------------------------------------------------
# Directives (DIRECTIVE-001)
# ---------------------------------------------------------------------------

## directive.select — set the active directive.
## Lesson 9: non-SANCTUM states read ctx.last_snapshot as-is on refresh. STAGE uses static
## build_snapshot() — rebuild before refresh so the snapshot reflects the new choice. Every
## other state refreshes WITHOUT a rebuild, which is what refresh_outcome() expresses.
func handle_directive_select(action: Dictionary, t: int) -> FlowActionOutcome:
	var id := str(action.get("directive_id", ""))
	directive_service.set_active_directive(id, logger, t)
	flow_ctx.request_save("directive.select")
	if flow_ctx.last_snapshot.get("type", "") == FlowStateIds.STAGE:
		return FlowActionOutcome.snapshot_outcome(FlowStageState.build_snapshot(flow_ctx, t))
	return FlowActionOutcome.refresh_outcome()


# ---------------------------------------------------------------------------
# Realm / stage progression (REALM-001 / REALM-004)
# ---------------------------------------------------------------------------

## flow.select_realm — REALM-001: create/retrieve the RealmModel, then go to the stage map.
##
## V2-INFRA-003 Phase 8C: validated against the opening-Realm gate. The normal Realms open only
## after the prologue is finished; until then this denies the selection and leaves the player on
## Realm Select (handled_outcome() — no transition, no snapshot replacement, no save), exactly
## the shape `handle_fragment_confirm`'s denied path uses. A Realm whose card is locked is denied
## the same way. Only the debug.realm.select route sets `skip_realm_lock`, never an action field.
##
## `realm.prologue` is not selectable through here at all. It is opened once, from
## `keeper_intro.complete`, by OpeningRealmService — Realm Select never lists it (it is absent
## from `realm_order`), so the only way to reach this branch with it is a hand-built action.
func handle_select_realm(action: Dictionary, t: int, skip_realm_lock: bool = false) -> FlowActionOutcome:
	var realm_id := str(action.get("realm_id", ""))
	if RealmService.is_prologue_run(realm_id):
		logger.info(t, "realm.select.denied", "The opening Realm is not selectable; it opens from the keeper intro", {
			"realm_id": realm_id,
		})
		return FlowActionOutcome.handled_outcome()
	if not OpeningRealmService.normal_realms_unlocked(flow_ctx.save_data):
		logger.info(t, "realm.select.denied", "Realms are locked until the opening Realm is complete", {
			"realm_id": realm_id,
			"opening_realm_status": OpeningRealmService.get_status(flow_ctx.save_data),
		})
		return FlowActionOutcome.handled_outcome()
	var locks := RealmService.locks_for_config(config_service.get_realms().get("data", {}),
		flow_ctx.save_data.get("realms", {}))
	if not skip_realm_lock and bool(locks.get(realm_id, false)):
		logger.info(t, "realm.select.denied", "The Realm is locked", { "realm_id": realm_id })
		return FlowActionOutcome.handled_outcome()
	flow_ctx.realm_id = realm_id
	RealmService.get_or_create(realm_id, flow_ctx, t)  # sets save_request internally
	return FlowActionOutcome.transition_outcome(FlowStateIds.STAGE_MAP, "ui.realm_selected")


## flow.select_stage — sets the stage/encounter identity on FlowContext, persists the staged
## skill loadout, then transitions to STAGE.
##
## V2-INFRA-003 Phase 6 Slice 6F: moved verbatim out of FlowRuntime.dispatch()'s inline
## "flow.select_stage" case — the last action in the codebase whose owner was provisional. STEP
## 0a above recorded why it could not move in Slice D: its body called
## _progression_controller().persist_equipped_skills(t), and controllers may not call one
## another. Slice 6F demoted that function to core/progression/SkillLoadoutService.gd, which any
## caller may reach, so the recorded blocker is gone and the case moves as-is.
##
## ORDER IS LOAD-BEARING, and unchanged. The persist call stays INLINE here rather than becoming
## an outcome save_reason: FlowContext.request_save() joins reasons with "|", and
## FlowRuntime._apply_action_outcome() drains an outcome's save_reasons AFTER it applies the
## transition. Returning the reason instead of queuing it here would move "skill.persist" behind
## any reason the STAGE transition queues for itself, changing the joined string. Calling the
## service mid-handler reproduces the pre-move sequence exactly: identity writes → persist (which
## queues "skill.persist") → log → transition.
##
## No save is queued outside a dispatch boundary — this handler runs inside dispatch(), the same
## place the inline case ran.
func handle_select_stage(action: Dictionary, t: int) -> FlowActionOutcome:
	var stage_id := str(action.get("stage_id", ""))
	flow_ctx.stage_id     = stage_id
	flow_ctx.encounter_id = flow_ctx.realm_id + "." + stage_id  # BUG-003: was always ""
	# Stage-level default. handle_engage_situation() appends the situation id on entry to any
	# async objective (combat, shrine, recover, protect, endure, pursue, guide_spirit — see
	# SituationResolutionService._ASYNC_OBJ_TYPES), so each one gets its own identity (V2-COMBAT-003.5 Phase 2a).
	flow_ctx.active_encounter_objective_index = -1  # V2-STAGE-002: reset on stage entry
	# PROG-009: persist skill loadout to save before entering the stage
	_skill_loadout_service().persist_equipped_skills(t)
	# VOW-001 / V2-VOW-002: vow entry condition evaluated on actual entry (go_state→STAGE_EXPLORE),
	# not here — covers first entry and re-entry after defeat.
	logger.info(t, "state.stage_select", "Stage selected", { "stage_id": stage_id })
	return FlowActionOutcome.transition_outcome(FlowStateIds.STAGE, "ui.flow.select_stage")


## resolve.ledger.mark_seen — the player has now seen a result ledger. Sets
## `ui_flags.result_ledger_seen` once, patches the live Resolve snapshot so a re-render does not
## reopen the ledger, and queues the save. No payout effect.
func handle_ledger_mark_seen(t: int) -> FlowActionOutcome:
	if SaveSchema.ledger_seen(flow_ctx.save_data):
		return FlowActionOutcome.handled_outcome()
	var flags_v: Variant = flow_ctx.save_data.get(SaveSchema.UI_FLAGS_KEY, {})
	var flags: Dictionary = flags_v if flags_v is Dictionary else {}
	flags[SaveSchema.LEDGER_SEEN_KEY] = true
	flow_ctx.save_data[SaveSchema.UI_FLAGS_KEY] = flags
	var snap_data_v: Variant = flow_ctx.last_snapshot.get("data", {})
	if snap_data_v is Dictionary and (snap_data_v as Dictionary).has("ledger_seen"):
		(snap_data_v as Dictionary)["ledger_seen"] = true
	logger.info(t, "ui.ledger.seen", "Result ledger marked as seen", {})
	return FlowActionOutcome.handled_outcome().with_save_reason("ui.ledger.seen")


## flow.complete_stage — REALM-004: advance the stage index; on realm complete, clear context
## and route to REALM_SELECT. `destination` overrides the non-completed destination (cta.continue
## on victory routes to SANCTUM instead of STAGE_MAP); realm completion always wins.
func handle_complete_stage(action: Dictionary, t: int) -> FlowActionOutcome:
	if _bond_stop_pending():
		return _refuse_while_bond_stop("flow.complete_stage", t)
	var realm := RealmService.get_active(flow_ctx)
	var stage := RealmService.selected_stage(flow_ctx)
	# The selected stage can still point to the last fight after the Realm advances.
	if flow_ctx.stage_id.is_empty() or stage.is_empty() or bool(realm.get("is_completed", false)) \
			or int(stage.get("index", -1)) != int(realm.get("current_stage_index", 0)):
		logger.debug(t, "stage.complete.stale", "Stage completion ignored for a stage that is no longer current", {
			"stage_id": flow_ctx.stage_id,
		})
		return FlowActionOutcome.handled_outcome()

	# Keep the existing exception for a stage with no objectives.
	var _gate_objs_v: Variant = stage.get("objectives", [])
	var _gate_objs: Array = _gate_objs_v if _gate_objs_v is Array else []
	if not _gate_objs.is_empty() and not ObjectiveModel.stage_completable(_gate_objs):
		logger.warn(t, "stage.complete.refused", "flow.complete_stage refused: the stage is not completable", {
			"stage_id": flow_ctx.stage_id,
		})
		return FlowActionOutcome.handled_outcome()
	var destination_override := str(action.get("destination", ""))

	# Fix BUG-003: read outcome BEFORE nulling encounter_ctx so drift reflects the actual result.
	#
	# V2-INFRA-003 Phase 8 — KNOWN DEFECT 1 (D05) FIXED HERE. `outcome` used to be seeded to
	# "loss" and upgraded only when an encounter context existed, so a stage completed WITHOUT a
	# fight took the full defeat treatment: the loss emotion drift (morale down, fear up,
	# loss_streak incremented, fear_base pushed up) and all three loss-flavoured bond hooks.
	# Nothing about finishing a stage without a fight is a defeat.
	#
	# The fix is a removal, not an invention. These four calls are ENCOUNTER-consequence hooks —
	# `apply_encounter_emotion_drift`, `apply_combat_bond_triggers`,
	# `apply_bond_aftermath_modifiers`, `seed_rival_stage_incidents` all take a combat outcome as
	# their subject. With no encounter there is no combat outcome for them to act on, so they do
	# not run. A no-encounter completion is deliberately NOT flavoured as a win either: the party
	# is not paid a victory's morale, it is simply not punished for a defeat that never happened.
	# The reward it SHOULD receive is D05's other half, and it now arrives through the stage
	# settlement below, which does not care whether an encounter happened.
	var has_encounter := flow_ctx.encounter_ctx != null
	var is_combat_victory := false
	if has_encounter:
		is_combat_victory = bool(flow_ctx.encounter_ctx.combat_result.get("victory", false))
	if has_encounter:
		var outcome := "win" if is_combat_victory else "loss"
		_emotion_consequence_service().apply_encounter_emotion_drift(outcome, t)
		# V2-INFRA-003 (defect D84): the three bond hooks used to run here, one dispatch after
		# the Resolve card was published, so the card could never report them. They now run in
		# FlowRuntime._end_round(), in the dispatch that ends the fight.
	# V2-VOW-002: decrement pledge cooldown on stage completion (victory only).
	var _cd_sanc_v: Variant = flow_ctx.save_data.get("sanctum", {})
	if _cd_sanc_v is Dictionary:
		var _cd_sanc: Dictionary = _cd_sanc_v as Dictionary
		var _cd_rem := int(_cd_sanc.get("pledge_cooldown_stages_remaining", 0))
		if _cd_rem > 0:
			_cd_sanc["pledge_cooldown_stages_remaining"] = _cd_rem - 1

	# VOW-001: post-stage complete benefit (obi_nnim_kyere full-scout bonus).
	_vow_consequence_service().apply_vow_stage_complete_benefit(t)

	if is_combat_victory and not ActiveStageService.last_situation_id(stage).is_empty():
		ActiveStageService.new(flow_ctx, config_service, logger).resolve_combat_situation_and_objective(
			t, true, true, "stage.combat_resolved", "Combat situation resolved on victory", true
		)
		# The map counts all objective situations, including optional ones. Stage advance saves it.
		var explore_map: Dictionary = stage["explore_map"]
		var objectives_total := int(explore_map.get("objectives_total", 0))
		if objectives_total > 0 and int(explore_map.get("objectives_found", 0)) >= objectives_total:
			explore_map["party_state"] = StageExploreModel.STATE_COMPLETE

	# A fight ran its own discovery in FlowRuntime._end_round(). Only scouting can unlock a vow here.
	if not has_encounter:
		_vow_consequence_service().check_vow_discovery(t)
	# V2-STAGE-004 Phase 4 (S12): ally is spent for one battle only — clear before nulling ctx.
	_recruitment_consequence_service().clear_ally_fields_if_present(t)

	# ── V2-INFRA-003 Phase 8: THE STAGE SETTLEMENT (defects D36 / D77 / D05) ────────────────
	# Base objective weights + realm-virtue bonus + stage-clear Storyweight, paid ONCE per
	# stage, behind the stage's `settlement_receipt` stamp. This used to fire inside
	# `FlowEncounterState.build_final_snapshot()`, once per ENCOUNTER, in a dispatch that never
	# advanced the stage — so a multi-situation stage paid several full stage rewards (D77) and
	# quitting at the Resolve screen banked the money with the stage still "current" (D36).
	# Here it is one dispatch with `RealmService.advance_stage()` below and one save flush, so
	# there is no window to quit inside, and it pays on the no-encounter path too (D05).
	#
	# PLACED HERE, not earlier: it must run while `encounter_ctx` is still non-null (the
	# Storyweight virtue multiplier reads each echo's action log off it) and after
	# `check_vow_discovery`/`clear_ally_fields_if_present`, so not one existing call changed
	# order. It is still ahead of `advance_stage`, which is the ordering the fix requires.
	#
	# `stage_cleared` is true on a combat victory and on the no-encounter path. A defeat pays
	# nothing and stamps nothing — and cannot reach here anyway, because the defeat Resolve
	# screen offers no `flow.complete_stage` action.
	var _stage_cleared := is_combat_victory or not has_encounter
	StageSettlementService.new(flow_ctx, config_service, econ, logger).settle(_stage_cleared, t)

	flow_ctx.encounter_ctx     = null
	flow_ctx.encounter_machine = null
	flow_ctx.active_encounter_objective_index = -1  # V2-STAGE-002: reset after combat resolves
	flow_ctx.encounter_start_revealed_count = -1

	# V2-WEAVE-001: thread config (read-only). V2-INFRA-003 D84: the inline balance.json walk
	# became ConfigService.get_threads_cfg() when _end_round() gained a second read of it.
	var _thread_cfg := ConfigService.get_threads_cfg(config_service)

	# V2-WEAVE-001: contribute segment — grade from the final encounter snapshot.
	#
	# V2-INFRA-003 Phase 8 — the second half of KNOWN DEFECT 1 (D05). With no encounter there is
	# no resolve snapshot, so `data.rank` is absent and this fell through to the default "F",
	# which `data.threads.segment_quality_by_grade` maps to `"broken"`. A stage the party
	# COMPLETED contributed a broken Thread segment.
	#
	# A stage cleared without a fight now contributes NO_COMBAT_GRADE = "C" → "compromised": it
	# counts, because the party completed the content, but it earns none of the clean tier that
	# only "S"/"A" give, because no fight was graded. This is the one value in this slice that is
	# a judgement rather than a repair; it is recorded against D05 in the defect register, where
	# D05's open question ("what grade should a no-encounter stage carry?") is answered.
	#
	# V2-INFRA-003 D84: on the COMBAT path _end_round() already contributed this stage's segment
	# with the same grade, so contribute_segment's per-stage_index receipt makes this call a
	# no-op there. The call stays because it is the only contributor on the no-encounter path.
	if not _thread_cfg.is_empty() and not flow_ctx.realm_id.is_empty():
		var _combat_grade := NO_COMBAT_GRADE
		if has_encounter:
			var _snap_data_v: Variant = flow_ctx.last_snapshot.get("data", {})
			var _snap_data: Dictionary = _snap_data_v if _snap_data_v is Dictionary else {}
			_combat_grade = str(_snap_data.get("rank", "F"))
		RealmService.contribute_segment(flow_ctx, _combat_grade, _thread_cfg, t)

	var result := RealmService.advance_stage(flow_ctx, t)  # sets save_request + logs internally
	if result.get("is_completed", false):
		# V2-INFRA-003 Phase 8C: finishing the prologue Realm is what opens the normal Realms.
		# Stamped BEFORE realm_id is cleared below, and idempotent ("active" -> "complete" only).
		if RealmService.is_prologue_run(flow_ctx.realm_id):
			OpeningRealmService.mark_complete(flow_ctx.save_data, logger, t)
			flow_ctx.request_save("onboarding.opening_realm.complete")
		# V2-WEAVE-001: crystallize Threads before clearing realm context
		flow_ctx.last_realm_threads_earned = []
		if not _thread_cfg.is_empty():
			var _completed_realm_id := flow_ctx.realm_id  # capture BEFORE clearing
			flow_ctx.last_realm_threads_earned = ThreadService.crystallize_threads(
				_completed_realm_id, flow_ctx.save_data, _thread_cfg, t, flow_ctx.logger
			)
			flow_ctx.request_save("thread.crystallize")

		# Clear stale context so re-entry into a new realm starts clean
		flow_ctx.realm_id = ""
		flow_ctx.stage_id = ""
		return FlowActionOutcome.transition_outcome(FlowStateIds.REALM_SELECT, "realm.complete")

	var dest: String = destination_override if destination_override != "" else FlowStateIds.STAGE_MAP
	if StageBondInterruptScript.party_is_out(flow_ctx.save_data, stage):
		dest = FlowStateIds.SANCTUM
	# V2-SANCTUM-001: victory — apply emotion modifiers + vow release when routing back to Sanctum
	if dest == FlowStateIds.SANCTUM:
		_emotion_consequence_service().apply_run_emotion_modifiers("victory", t)
		_vow_consequence_service().check_vow_release_condition(t)
	return FlowActionOutcome.transition_outcome(dest, "realm.stage_complete")
