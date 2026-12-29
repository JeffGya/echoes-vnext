class_name FlowContext

extends RefCounted

# Flow owns tick
var sim_tick: int = 0
var now_unix: int = 0  # wall-clock seconds of the current dispatch, written by FlowRuntime.dispatch(). 0 = no dispatch ran

# Last snapshot produced by Flow (UI renders this)
var last_snapshot: Dictionary = {}

# ---- UI-only vars (NOT saved) ----
# Used for summon reveal overlays (Summon screen only).
var pending_summon_reveals: Array = [] # Array[Dictionary] (Echo records or summaries)

# Used by flow.echo_party for immediate party selection state.
var pending_party_ids: Array = [] # Array[String] (Echo ids)

# PROG-009: skill loadout built during party prep on STAGE_MAP.
# Dict: echo_id → { slot_index_str → skill_id }. Persisted to save on flow.select_stage (cta.enter_stage).
var pending_equipped_skills: Dictionary = {}

# Selected summon grade for the current Summon screen visit.
# Reset to "uncalled" each time FlowSummonState.enter() runs — never persisted to save.
var selected_summon_grade: String = "uncalled"

# V2-WEAVE-002: selected Thread and Echo in the Weaving Rite flow.
var selected_weave_thread_id: String = ""
var selected_weave_echo_id: String = ""

# V2-WEAVE-002: commitment lock and rite result payload.
var weave_commit_locked: bool = false
var weave_resolution: Dictionary = {}

# ----

# Session / run metadata (placeholders; filled in later)
var realm_id: String = ""
var stage_id: String = ""
var encounter_id: String = ""

# Encounter runtime (active only while in flow.encounter)
var encounter_ctx: EncounterContext = null
var encounter_machine: EncounterStateMachine = null

# Save payload (pure data) + request mechanism
var save_data: Dictionary = {}
var save_request: bool = false
var save_request_reason: String = ""

# Optional core services (core-safe)
var config_service = null # ConfigService
var campaign_seed = null # CampaignSeed
var logger = null # StructuredLogger — injected by FlowRuntime; GRID-002 allows flow states to log
var flow_machine = null # FlowStateMachine — injected by FlowStateMachine.start(); allows states to trigger deferred transitions

# Debug / diagnostics
var last_error: String = ""
var last_transition_reason: String = ""

# COMBAT-006 dev toggle: overrides encounter objective when non-empty.
# Set via AppRoot debug command "combat_objective <mode>". Empty = use default.
var dev_combat_objective: String = ""

# V2-STAGE-004 P3c dev toggle: forces the GUIDE_SPIRIT guide_mode when non-empty.
# Set via AppRoot debug command "combat_objective guide_spirit [protect|escort] ...".
# "" = use the seeded 50/50 roll; "protect"/"escort" = forced. Draw-then-override:
# the seeded draw still runs so RNG draw order is identical with or without the override.
var dev_guide_mode: String = ""

# V2-STAGE-004 P3c dev toggle: forces whether an escort spirit joins battle when non-empty.
# Set via AppRoot debug command "combat_objective guide_spirit escort [join|nojoin]".
# "" = use the seeded 50/50 roll; "join"/"nojoin" = forced. Only meaningful in escort mode
# (same as the natural roll). Draw-then-override preserves RNG draw order.
var dev_guide_joins: String = ""

# V2-STAGE-004 Phase 4 (S14) dev toggle: forces the ally recruit-offer roll outcome when
# non-empty. Set via AppRoot debug command "force_recruit <success|fail|clear>".
# "" = use the seeded roll; "success"/"fail" = forced. Draw-then-override: the seeded
# roll in RecruitmentConsequenceService.compute_ally_recruit_offer_if_eligible always runs first (RNG
# draw order is byte-identical with or without the override) — only the boolean result
# is swapped afterward.
var dev_force_recruit: String = ""

# V2-COMBAT-003 decision 2: the HEADLESS Keeper-guidance source. Empty means no
# suggestion is active, and every behaviour decision is then byte-identical to one made
# with this field absent. Only tests and the AppRoot debug command "guide" write it;
# V2-COMBAT-004 replaces this seam with the real ping interface and reads the same
# shape. See GuidanceContribution.resolve() for the fields.
var dev_guidance: Dictionary = {}

# Play-test toggle: "on"/"off" overrides data.actor.stop_short.enabled, "" uses balance.json.
# Runtime only, never saved. Copied into EncounterContext at encounter start, so a mid-fight change waits.
var dev_stop_short: String = ""

# V2-STAGE-002: index into stage.objectives[] for the currently active encounter.
# Set by FlowRuntime when stage.engage_situation transitions to ENCOUNTER.
# Read by EncounterSetupService._resolve_mode_from_stage() to pick encounter resolution mode.
# Reset to -1 on flow.select_stage and after objective is marked complete.
var active_encounter_objective_index: int = -1

# Revealed-situation count when the current encounter began; -1 when none is running. Volatile,
# never saved. build_final_snapshot reads it to report `intel_gained`.
var encounter_start_revealed_count: int = -1

# V2-WEAVE-001: Threads crystallized from the most recently completed Realm (session-transient).
# Populated by FlowRuntime._handle_complete_stage() on realm_complete.
# Reset to [] by boot() (fresh FlowContext) and by _handle_new_game.
var last_realm_threads_earned: Array = []


# ECONOMY-005: one-shot Sanctum return notification payload, surfaced through the next
# flow.sanctum snapshot and then cleared.
var pending_return_notification: Dictionary = {}

# VOW-001 / V2-VOW-002: transient vow consequence for resolve screen.
# Cleared on every stage enter (VowConsequenceService.apply_vow_stage_entry_condition).
# Set by VowConsequenceService.apply_vow_break_aftermath (break events) or
# VowConsequenceService.store_vow_benefit_preview (benefit probe).
var vow_outcome: Dictionary = {}

# V2-INFRA-003 (defect D84): the bond consequences of the fight that just ended, produced by
# the three BondConsequenceService hooks in FlowRuntime._end_round() and read once, in the same
# dispatch, by PendingResultService._build_result(). Session-transient, never persisted here —
# the durable copy is the one inside save.flow.pending_result.bond_outcome.
var bond_outcome: Dictionary = {}

# V2-VOW-002: vows unlocked since boot, for the "Discovered" badge on VowScreen. Never emptied.
var session_unlocked_vows: Array = []  # Array[Dictionary] {vow_id, vow_name, proverb_twi, proverb_en}
# Same entries until a Resolve card takes them: the card of the fight that earned them. A vow found
# with no fight waits here for the next card.
var unannounced_vows: Array = []

# V2-VOW-002: monotonic tick of the last vow stage-entry condition check.
# Guards against double-fire when re-entry paths both route through flow.go_state → STAGE_EXPLORE.
var vow_entry_check_t: int = -1

# V2-VOW-002: transient debuff chip shown in the Sanctum ActiveEffectsPanel after a vow breaks.
# Written by VowConsequenceService.apply_vow_break_aftermath; cleared on next stage entry.
# Shape: { effect_id, label, direction, headline, body, duration_hint, source }
var session_broken_vow_effect: Dictionary = {}

# V2-ECONOMY-001: transient economy cadence flags (never persisted to save)
var pending_awakening_banner: bool = false         # true once after Ase Flame awakens
## One-shot { echo_id, from, to, max }: the first Echo recovers after the trial (V2-PROG-017 D-10). Memory only.
var pending_health_recovery: Dictionary = {}
var pending_scout_return_ase: int = 0              # Ase paid by the settle roll on return_home
var pending_scout_return_intel_count: int = 0      # situations revealed on return_home
var pending_scout_return_ekwan: int = 0            # Ekwan settled on return_home
var pending_scout_return_settle_outcome: String = ""  # "none"|"some"|"all"|"nothing_new" after a return home; "" otherwise
var pending_scout_return_items: Dictionary = {}    # { kept, lost } item report of the leave (StageSettlementService.card_items); {} when no item was settled
var pending_inventory_refusal: Dictionary = {}  # one-shot: { action: "move"|"discard", reason: String } of a refused inventory action; the rebuilt snapshot shows it as data.inventory.refused, then dispatch() clears it. Never persisted
var pending_return_confirm: bool = false      # one-shot: the standoff card asked for the Sanctum return confirmation; the next stage_explore snapshot shows it, then dispatch() clears it. Never persisted
var pickup_session: Dictionary = {}  # volatile pickup event state { phase, swap_origin, swap_target, selected } (PickupController). Never persisted; a reload resumes at idle
var debug_thread_age_seq: int = 0  # TEMPORARY (debug.thread.age): highest generated tick number this session, so a given id between two generated ones cannot restart the count. Never persisted
var pickup_armed: Array = []  # debug finds for the next won fight (PickupFinds). Never persisted
var pickup_armed_opts: Dictionary = {}  # debug options of the armed finds { count?, cap?, chooser_id? }. Never persisted

# V2-INFRA-003: single choke point for requesting a save. Sets save_request and, when a
# reason is given, accumulates it into save_request_reason (pipe-joined) so multiple
# mutations within one dispatch are all recorded. Callers outside FlowRuntime.gd that hold
# a FlowContext should call this instead of writing save_request(_reason) by hand.
# FlowRuntime._mark_save_requested() delegates here so there is exactly one implementation.
# reason == "" (default) flags a save without touching save_request_reason at all — used by
# the handful of call sites that never recorded a reason.
#
# CONTRACT (D58): call this ONLY from inside a FlowRuntime.dispatch(). FlowRuntime clears
# save_request_reason after each flush, so a reason queued outside a dispatch is not flushed on
# its own — it stays in the accumulator and is pipe-joined onto the NEXT dispatch's reason
# string. No caller does this today. It is not asserted because CombatBaselineTests pins the
# joined string per dispatch, so any guard that alters accumulation would move that baseline.
func request_save(reason: String = "") -> void:
	save_request = true
	if reason == "":
		return
	if save_request_reason != "":
		save_request_reason += "|" + reason
	else:
		save_request_reason = reason
