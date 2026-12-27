# res://core/runtime/controllers/DebugController.gd
# V2-INFRA-003 Phase 4 Slice 6a: third bounded domain controller extracted out of
# FlowRuntime.gd, following the pattern WeaveController/VowController set (see
# WeaveController.gd for the full contract writeup).
#
# CONTRACT:
#   - Typed RefCounted. Explicit typed dependencies passed at construction — no autoloads,
#     no service locator, no reaching back into FlowRuntime.
#   - No flow_machine reference — this controller does not (and structurally cannot)
#     transition state or rebuild a snapshot itself. Every handler returns a
#     FlowActionOutcome describing what should happen; FlowRuntime.dispatch() applies it
#     via _apply_action_outcome(), the single place that acts on a controller's intent.
#   - Never calls another controller. Never calls SaveService directly — save intent is
#     reported on the returned FlowActionOutcome (save_reasons) and applied by
#     FlowRuntime.dispatch() via flow_ctx.request_save().
#   - No UI or scene-tree reference.
#
# Owns 19 actions: debug.health.set, debug.health.show, debug.bond.set, debug.bond.list, debug.seed.show, debug.seed.set, debug.seed.reset, debug.echo.gen_test,
# debug.ally.spawn, debug.claimant.force_combat, debug.charge_pressure.set, debug.guidance.set,
# debug.progression.force_rank_up (temporary instrumentation for the progress.rank_up bark
# rewrite — see handle_force_rank_up below), debug.emotion.set, debug.stop_short.set and
# debug.inventory.produce (V2-ITEM-001a play-test producer — see handle_inventory_produce below) and
# debug.recipe.run (recipe price check and payment — see handle_recipe_run below) and
# debug.pickup.scene.check and debug.pickup.scene.apply (pickup scenes — see PickupDebug).
# All but debug.guidance.set, debug.progression.force_rank_up, debug.inventory.produce and debug.recipe.run were moved
# verbatim (behaviour unchanged) from FlowRuntime.gd: _handle_debug_seed_show, _handle_debug_seed_set,
# _handle_debug_echo_gen_test, _echo_fingerprint, _handle_debug_spawn_ally,
# _handle_debug_force_claimant_combat, _handle_debug_force_charge_pressure.
#
# debug.vow.unlock already belongs to VowController (V2-INFRA-003 Phase 4 Slice 2) and is
# left there.
#
# THE REFRESH-SNAPSHOT TRANSLATION: none of these handlers build a new/rebuilt snapshot —
# pre-extraction they all ended with a bare `flow_machine.refresh_snapshot(flow_ctx, logger, t)`
# call, which only re-validates the CURRENT flow_ctx.last_snapshot (FlowStateMachine's
# _rebuild_snapshot() reads ctx.last_snapshot as-is; it does not call enter() or otherwise
# rebuild anything — see core/state/flow/FlowStateMachine.gd and lesson #9 in
# docs/LESSONS.md). To reproduce that exact call, each such handler here returns
# `FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot)` — assigning last_snapshot back
# to itself is a no-op, and _apply_action_outcome()'s has_replacement_snapshot branch then
# calls flow_machine.refresh_snapshot() on FlowRuntime's behalf, exactly matching the
# pre-extraction call. The one branch that instead transitions
# (handle_force_claimant_combat's success path) returns FlowActionOutcome.transition_outcome()
# instead, matching the pre-extraction flow_machine.transition() call with no refresh_snapshot
# beforehand.
#
# SHARED HELPER RELOCATED: _handle_debug_seed_set called a private FlowRuntime helper,
# _legacy_root_seed_from_seed_root(), also used by _handle_new_game() (flow.new_game, which
# stays on FlowRuntime — not a debug action). A helper used by two domains has an owner
# (core/AGENTS.md Extraction & Refactor Rules), so it was relocated (verbatim body, no
# behaviour change) to a static function on CampaignSeed — core/CampaignSeed.gd,
# `legacy_root_seed_from_seed_root(seed_root: String) -> int` — the class that already owns
# every other "derive a seed value from a seed string" concern. Both call sites (FlowRuntime's
# _handle_new_game and this controller's _handle_seed_set) now call the same static function;
# no duplicate remains.
#
# CORRECTION vs the story brief's "t = -1" note: no code path in FlowRuntime.dispatch()
# invokes these handlers with t = -1. dispatch() always computes `var t := _next_tick()`
# before the match block runs (FlowRuntime.gd, top of dispatch()), and every debug.* action
# routes through that same match block — there is no special-cased debug tick. Nothing here
# depended on a literal -1 tick value; the constructor/handler signatures below take whatever
# t dispatch() passes them, same as the pre-extraction private methods did.

class_name DebugController
extends RefCounted

const ContactModelScript          := preload("res://core/realms/ContactModel.gd")
const FlowEchoPartyStateScript     := preload("res://core/state/flow/states/sanctum/FlowEchoPartyState.gd")
const SanctumSnapshotBuilderScript := preload("res://core/state/flow/states/sanctum/SanctumSnapshotBuilder.gd")
const StageExploreSnapshotBuilderScript := preload("res://core/state/flow/states/venture/StageExploreSnapshotBuilder.gd")

const StageBondInterruptScript := preload("res://core/realms/StageBondInterrupt.gd")

const BOND_USAGE := "Usage: bond set <echo> <echo> <friend|close|none|-100..100|level> | bond set party <word> | bond list. Levels: nemesis rival resentful tense wary indifferent familiar friendly trusted bonded kindred"

var flow_ctx: FlowContext
var config_service: ConfigService
var logger: StructuredLogger


func _init(_flow_ctx: FlowContext, _config_service: ConfigService, _logger: StructuredLogger) -> void:
	flow_ctx = _flow_ctx
	config_service = _config_service
	logger = _logger


## debug.seed.show — logs the current campaign seed fields. Read-only; never saves.
func handle_seed_show(t: int) -> FlowActionOutcome:
	var camp: Dictionary = {}
	if flow_ctx.save_data != null and flow_ctx.save_data.has("campaign") and typeof(flow_ctx.save_data["campaign"]) == TYPE_DICTIONARY:
		camp = flow_ctx.save_data["campaign"]

	var seed_root := str(camp.get("seed_root", ""))
	var seed_source := str(camp.get("seed_source", ""))
	var root_seed := int(camp.get("root_seed", 0))

	logger.info(t, "debug.seed.show", "Seed show", {
		"seed_root": seed_root,
		"seed_source": seed_source,
		"root_seed": root_seed
	})

	# Refresh is optional, but harmless and keeps UI consistent if you display seed-derived hints.
	return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot)


## debug.seed.set — routes to _handle_seed_set with do_reset = false. Kept as its own entry
## point (distinct from handle_seed_reset) matching the two dispatch()-level action types.
func handle_seed_set(action: Dictionary, t: int) -> FlowActionOutcome:
	return _handle_seed_set(action, t, false)


## debug.seed.reset — routes to _handle_seed_set with do_reset = true. Kept as its own entry
## point (distinct from handle_seed_set) matching the two dispatch()-level action types.
func handle_seed_reset(action: Dictionary, t: int) -> FlowActionOutcome:
	return _handle_seed_set(action, t, true)


## Moved verbatim from FlowRuntime._handle_debug_seed_set. Sets the debug seed_root (and, when
## do_reset, wipes sanctum roster/name data for a clean re-test). Denied (empty seed_root) case
## does not save or refresh — matches pre-extraction behaviour exactly.
func _handle_seed_set(action: Dictionary, t: int, do_reset: bool) -> FlowActionOutcome:
	var seed_root := str(action.get("seed_root", "")).strip_edges()
	if seed_root.is_empty():
		logger.info(t, "debug.seed.denied", "Denied seed set/reset (empty seed_root)", {})
		return FlowActionOutcome.handled_outcome()

	# Ensure campaign dict exists
	if not flow_ctx.save_data.has("campaign") or typeof(flow_ctx.save_data["campaign"]) != TYPE_DICTIONARY:
		flow_ctx.save_data["campaign"] = {}
	var camp: Dictionary = flow_ctx.save_data["campaign"]

	# Update canonical seed fields
	camp["seed_root"] = seed_root
	camp["seed_source"] = "debug"

	# Keep legacy root_seed in sync for current systems (e.g., sanctum name suggestion)
	camp["root_seed"] = CampaignSeed.legacy_root_seed_from_seed_root(seed_root)

	# Reset sanctum data if requested
	if do_reset:
		if not flow_ctx.save_data.has("sanctum") or typeof(flow_ctx.save_data["sanctum"]) != TYPE_DICTIONARY:
			flow_ctx.save_data["sanctum"] = {}
		var sanctum: Dictionary = flow_ctx.save_data["sanctum"]

		# Reset everything test-relevant
		sanctum["name"] = ""
		sanctum["name_roll_index"] = 0
		sanctum["roster"] = []
		sanctum["active_party_ids"] = []
		sanctum["summon_count"] = 0
		sanctum["starter_granted"] = false

		logger.info(t, "debug.seed.reset", "Seed reset applied", {
			"seed_root": seed_root,
			"root_seed": int(camp.get("root_seed", 0))
		})
	else:
		logger.info(t, "debug.seed.set", "Seed set applied", {
			"seed_root": seed_root,
			"root_seed": int(camp.get("root_seed", 0))
		})

	# Save once via the Flow-owned choke point; no flow transition occurs, so refresh snapshot
	# immediately (both handled by FlowRuntime._apply_action_outcome() from this outcome).
	return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot).with_save_reason(
		"debug.seed.reset" if do_reset else "debug.seed.set"
	)


## debug.echo.gen_test — moved verbatim from FlowRuntime._handle_debug_echo_gen_test. Generates
## the same EchoFactory path twice plus one different path, and logs determinism fingerprints.
## NEVER reorder the EchoFactory.generate() calls below — RNG draw order is immutable and
## append-only (core/AGENTS.md, EchoFactory RNG draw order v1).
func handle_echo_gen_test(t: int) -> FlowActionOutcome:
	# Pull seed_root from save
	var camp: Dictionary = {}
	if flow_ctx.save_data != null and flow_ctx.save_data.has("campaign") and typeof(flow_ctx.save_data["campaign"]) == TYPE_DICTIONARY:
		camp = flow_ctx.save_data["campaign"]

	var seed_root := str(camp.get("seed_root", "")).strip_edges()
	if seed_root.is_empty():
		logger.info(t, "debug.echo.gen_test.denied", "Denied echo gen test (missing seed_root)", {})
		return FlowActionOutcome.handled_outcome()

	# Pull summoning config from balance.json
	var balance := config_service.get_balance()
	var data_v: Variant = balance.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var summ_v: Variant = data.get("summoning", {})
	var summ_cfg: Dictionary = summ_v if summ_v is Dictionary else {}

	# Generate same path twice
	var path0 := "campaign.summon.0"
	var e1: Dictionary = EchoFactory.generate(seed_root, path0, 0, "summon", summ_cfg)
	var e2: Dictionary = EchoFactory.generate(seed_root, path0, 0, "summon", summ_cfg)

	# Generate different path
	var path1 := "campaign.summon.1"
	var e3: Dictionary = EchoFactory.generate(seed_root, path1, 1, "summon", summ_cfg)

	var fp1 := _echo_fingerprint(e1)
	var fp2 := _echo_fingerprint(e2)
	var fp3 := _echo_fingerprint(e3)

	logger.info(t, "debug.echo.gen_test", "EchoFactory determinism test", {
		"seed_root": seed_root,
		"path_a": path0,
		"path_b": path1,
		"fingerprint_1": fp1,
		"fingerprint_2": fp2,
		"fingerprint_3": fp3,
		"same_path_equal": fp1 == fp2,
		"diff_path_differs": fp1 != fp3,
	})

	# No state transition: refresh snapshot so UI/debug panels remain in sync
	return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot)


## Moved verbatim from FlowRuntime._echo_fingerprint. Pure — no dependencies beyond its
## argument. Stable, human-readable digest for determinism checks. Do NOT include id (caller
## assigns it).
func _echo_fingerprint(e: Dictionary) -> String:
	var name := str(e.get("name", ""))
	var gender := str(e.get("gender", ""))
	var rarity := str(e.get("rarity", ""))
	var calling := str(e.get("calling_origin", ""))
	var arch := str(e.get("archetype_birth", ""))
	var traits_v: Variant = e.get("traits", {})
	var traits: Dictionary = traits_v if traits_v is Dictionary else {}
	var stats_v: Variant = e.get("stats", {})
	var stats: Dictionary = stats_v if stats_v is Dictionary else {}

	return "%s|%s|%s|%s|%s|c%dw%df%d|hp%datk%ddef%dagi%dint%dcha%d" % [
		name,
		gender,
		rarity,
		calling,
		arch,
		int(traits.get("courage", 0)),
		int(traits.get("wisdom", 0)),
		int(traits.get("faith", 0)),
		int(stats.get("max_hp", 0)),
		int(stats.get("atk", 0)),
		int(stats.get("def", 0)),
		int(stats.get("agi", 0)),
		int(stats.get("int", 0)),
		int(stats.get("cha", 0)),
	]


## debug.ally.spawn — moved verbatim from FlowRuntime._handle_debug_spawn_ally. V2-STAGE-004
## Phase 4 (S12) dev command: stages a synthetic ContactModel-shaped temporary_ally contact on
## explore_map.ally_contact so the next encounter fought in this stage auto-joins it (mirrors
## the real temporary_ally/good outcome in _apply_contact_outcome, minus the
## situation/Continuity side effects). Dev-only: reached only via the F1 debug panel. AppRoot
## guards the "must be exploring a stage" precondition before dispatching, so this handler
## additionally no-ops safely (push_warning + refresh, never crash) if called from an
## unexpected context.
func handle_spawn_ally(t: int) -> FlowActionOutcome:
	var stage: Dictionary = RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		push_warning("debug.ally.spawn: no active stage — command ignored")
		return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot)
	var map_v: Variant = stage.get("explore_map", {})
	var explore_map: Dictionary = map_v if map_v is Dictionary else {}

	var contact: Dictionary = ContactModelScript.make(
		"dev_ally", "temporary_ally", "courage", "wisdom",
		20, 75, "bold", "Dev Ally", 3
	)
	contact["state"]   = "concluded"
	contact["outcome"] = "good"
	contact["allied"]  = true
	# S14a engagement-signal fields (RecruitmentService._conversation_component) — set to
	# plausible non-zero values so the recruit-chance formula has real signal to work with.
	contact["conv_score_sum"] = 4.0
	contact["winning_turns"]  = 2

	explore_map["ally_contact"]               = contact
	explore_map["ally_contact_id"]            = "dev_ally"
	explore_map["ally_consumed_in_encounter"] = false
	stage["explore_map"] = explore_map
	RealmService.write_stage_back(flow_ctx, stage)

	logger.info(t, "debug.ally.spawn", "Dev ally staged for next encounter", {
		"stage_id": flow_ctx.stage_id,
	})
	return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot).with_save_reason("debug.ally.spawn")


## debug.claimant.force_combat — moved verbatim from FlowRuntime._handle_debug_force_claimant_combat.
## V2-STAGE-004 Phase 4 (S13) dev command: replicates the claimant-hostile branch of
## _apply_contact_outcome (the "claimant" / "failed" case) — sets the durable
## combat_intro_reason marker and force-transitions straight to flow.encounter with the same
## transition reason, so FlowEncounterState's combat_intro_line projection matches the real
## path exactly.
func handle_force_claimant_combat(t: int) -> FlowActionOutcome:
	var stage: Dictionary = RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		push_warning("debug.claimant.force_combat: no active stage — command ignored")
		return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot)
	var map_v: Variant = stage.get("explore_map", {})
	var explore_map: Dictionary = map_v if map_v is Dictionary else {}

	explore_map["combat_intro_reason"] = "claimant_hostile"
	stage["explore_map"] = explore_map

	# Lives on `stage`, not `explore_map`: _reset_session_state() (FlowStageExploreState.gd)
	# rebuilds explore_map from a field whitelist on every re-entry, which happens after
	# every combat — a counter nested there would silently reset each time. `stage`'s other
	# top-level fields are untouched by that rebuild.
	var force_count: int = int(stage.get("debug_claimant_force_count", 0)) + 1
	stage["debug_claimant_force_count"] = force_count

	RealmService.write_stage_back(flow_ctx, stage)

	flow_ctx.active_encounter_objective_index = -1

	logger.info(t, "debug.claimant.force_combat", "Dev-forced hostile Claimant combat", {
		"stage_id": flow_ctx.stage_id,
	})

	flow_ctx.encounter_id = flow_ctx.realm_id + "." + flow_ctx.stage_id + ".claimant_debug." + str(force_count)
	return FlowActionOutcome.transition_outcome(
		FlowStateIds.ENCOUNTER, "stage.claimant.combat_forced"
	).with_save_reason("debug.claimant.force_combat")


## debug.charge_pressure.set — moved verbatim from FlowRuntime._handle_debug_force_charge_pressure.
## V2-STAGE-004 Phase 4 (S13) dev command: sets/clears explore_map.hostile_charge_sit_id,
## consumed exactly once by the next PROTECT/ENDURE objective combat
## (EncounterSetupService.setup, charge-pressure block) for the charge-pressure duration/wave bump.
func handle_force_charge_pressure(action: Dictionary, t: int) -> FlowActionOutcome:
	var on: bool = bool(action.get("on", true))
	var stage: Dictionary = RealmService.selected_stage(flow_ctx)
	if stage.is_empty():
		push_warning("debug.charge_pressure.set: no active stage — command ignored")
		return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot)
	var map_v: Variant = stage.get("explore_map", {})
	var explore_map: Dictionary = map_v if map_v is Dictionary else {}

	explore_map["hostile_charge_sit_id"] = "dev_charge" if on else ""
	stage["explore_map"] = explore_map
	RealmService.write_stage_back(flow_ctx, stage)

	logger.info(t, "debug.charge_pressure.set", "Dev charge pressure toggled", {
		"stage_id": flow_ctx.stage_id,
		"on": on,
	})
	return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot).with_save_reason("debug.charge_pressure.set")


## debug.guidance.set — sets or clears the headless Keeper suggestion (flow_ctx.dev_guidance).
## An empty "guidance" dictionary clears it. The field is session-transient, so no save is
## requested. See FlowContext.dev_guidance and GuidanceContribution.resolve() for the shape.
func handle_guidance_set(action: Dictionary, t: int) -> FlowActionOutcome:
	var guidance_v: Variant = action.get("guidance", {})
	var guidance: Dictionary = guidance_v if guidance_v is Dictionary else {}

	flow_ctx.dev_guidance = guidance.duplicate(true)

	logger.info(t, "debug.guidance.set", "Dev Keeper guidance set", {
		"guidance_id": str(guidance.get("guidance_id", "")),
		"subject_id":  str(guidance.get("subject_id", "")),
		"cleared":     guidance.is_empty(),
	})
	return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot)


## debug.emotion.set — sets one roster Echo's fear_current, fear_base or morale_current (clamped 0-100).
## Combat actors copy them at fight start, so the change shows from the next combat.
func handle_emotion_set(action: Dictionary, t: int) -> FlowActionOutcome:
	var echo_id: String = str(action.get("echo_id", "")).strip_edges()
	var field: String = str(action.get("field", ""))
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var roster_v: Variant = (sanctum_v as Dictionary).get("roster", []) if sanctum_v is Dictionary else []
	var echo_ref: Dictionary = {}
	for echo_v: Variant in (roster_v as Array if roster_v is Array else []):
		if echo_v is Dictionary and str((echo_v as Dictionary).get("id", "")) == echo_id:
			echo_ref = echo_v as Dictionary
			break
	if echo_ref.is_empty() or not ["fear", "fear_base", "morale"].has(field):
		logger.info(t, "debug.emotion.set.denied", "Emotion set denied", {
			"echo_id": echo_id, "field": field,
		})
		return FlowActionOutcome.handled_outcome()
	var value: int = int(action.get("value", 0))
	match field:
		"fear":
			EmotionService.set_fear_current(echo_ref, value, logger, t)
		"fear_base":
			EmotionService.set_fear_base(echo_ref, value, logger, t)
		"morale":
			EmotionService.set_morale_current(echo_ref, value, logger, t)
	logger.info(t, "debug.emotion.set", "Dev emotion value set", {
		"echo_id": echo_id, "field": field, "value": int(action.get("value", 0)),
	})
	return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot).with_save_reason("debug.emotion.set")


const HEALTH_USAGE := "Usage: health party <1-100> | health <name or id> <1-100> | health show"


## debug.health.set — { percent, party: true } or { percent, echo }. Debug builds only. Refused in a running fight, where
## the fighters hold their own health. Every denial writes nothing. `message` in the log is what the console prints.
func handle_health_set(action: Dictionary, t: int) -> FlowActionOutcome:
	if not OS.is_debug_build():
		return _health_denied("health: this command works in debug builds only.", t)
	if str(flow_ctx.last_snapshot.get("type", "")) in [FlowStateIds.ENCOUNTER, FlowStateIds.KEEPER_TRIAL]:
		return _health_denied("health: not in a running fight. Finish or leave the fight first.", t)
	var percent := int(action.get("percent", 0))
	if percent < 1 or percent > 100:
		return _health_denied(HEALTH_USAGE, t)
	var sanctum: Dictionary = flow_ctx.save_data.get("sanctum", {})
	var roster: Array = sanctum.get("roster", [])
	var ids: Array = []
	if bool(action.get("party", false)):
		ids = sanctum.get("active_party_ids", [])
		if ids.is_empty():
			return _health_denied("health: the active party is empty", t)
	else:
		var found := _match_echo(roster, str(action.get("echo", "")))
		if found.has("error"):
			return _health_denied(str(found["error"]).replace("bond:", "health:"), t)
		ids = [found["id"]]
	for id: Variant in ids:
		var echo := SanctumService.find_roster_echo(flow_ctx.save_data, str(id))
		if not echo.is_empty():
			HealthService.debug_set_share(flow_ctx.save_data, echo, percent)
	logger.info(t, "debug.health.set", "Dev health set", { "percent": percent, "ids": ids, "message": _health_lines(ids) })
	var snap: Dictionary = flow_ctx.last_snapshot
	match str(snap.get("type", "")):
		FlowStateIds.SANCTUM:
			snap = SanctumSnapshotBuilderScript.build(flow_ctx, t)
		FlowStateIds.ECHO_PARTY:
			snap = FlowEchoPartyStateScript.build_snapshot(flow_ctx, t)
		FlowStateIds.STAGE_MAP:
			snap = FlowStageMapState.build_snapshot(flow_ctx, t)
		FlowStateIds.STAGE_EXPLORE:
			snap = StageExploreSnapshotBuilderScript.build(flow_ctx, t)
	return FlowActionOutcome.snapshot_outcome(snap).with_save_reason("debug.health.set")


## debug.health.show — the active party: health, max, personal line and Out. Read-only.
func handle_health_show(t: int) -> FlowActionOutcome:
	var ids: Array = (flow_ctx.save_data.get("sanctum", {}) as Dictionary).get("active_party_ids", [])
	logger.info(t, "debug.health.show", "Dev health list", {
		"message": _health_lines(ids) if not ids.is_empty() else "health: the active party is empty" })
	return FlowActionOutcome.handled_outcome()


func _health_lines(ids: Array) -> String:
	var cfg := ConfigService.get_balance_data(config_service)
	var stage: Dictionary = RealmService.selected_stage(flow_ctx) if str(flow_ctx.stage_id) != "" else {}
	var out: Array = StageBondInterruptScript.out_in_stage(flow_ctx.save_data, stage)
	var lines: PackedStringArray = []
	for id: Variant in ids:
		var echo := SanctumService.find_roster_echo(flow_ctx.save_data, str(id))
		lines.append("%s  health %d of %d, stops below %d%%%s" % [str(echo.get("name", "?")), HealthService.current_of(echo),
			HealthService.max_of(echo), BondService.health_line(echo, cfg), ", Out" if out.has(str(id)) else ""])
	return "\n".join(lines)


func _health_denied(message: String, t: int) -> FlowActionOutcome:
	logger.info(t, "debug.health.denied", "Health command denied", { "message": message })
	return FlowActionOutcome.handled_outcome()


## debug.bond.set — { a, b, value } or { party: true, value }. `a` and `b` are an Echo id or a name part;
## `value` is friend, close, none, a number or a level name (the first strength of that level). The pair is marked met. No floor or cap applies: the change
## carries no event key. Every denial writes nothing. `message` in the log is what the console prints.
func handle_bond_set(action: Dictionary, t: int) -> FlowActionOutcome:
	var sanctum: Dictionary = flow_ctx.save_data.get("sanctum", {})
	var roster: Array = sanctum.get("roster", [])
	var bond_cfg := ConfigService.get_bond_cfg(config_service)
	var word := str(action.get("value", "")).strip_edges().to_lower()
	var target := 0
	match word:
		"friend":
			target = int(bond_cfg.get("thresholds", {}).get("friend_min", BondService.DEFAULT_FRIEND_MIN))
		"close":
			target = BondService.sure_override_strength(bond_cfg)
		"none":
			target = 0
		_:
			var level: int = BondService.TIER_NAMES.map(func(n: String) -> String: return n.to_lower()).find(word)
			if level >= 0:
				target = BondService.tier_entry_strength(level - 5, bond_cfg)
			elif word.is_valid_int():
				target = clampi(int(word), -100, 100)
			else:
				return _bond_denied("bond: unknown value '%s'. %s" % [word, BOND_USAGE], t)

	var pairs: Array = []
	if bool(action.get("party", false)):
		var party: Array = sanctum.get("active_party_ids", [])
		for i in party.size():
			for j in range(i + 1, party.size()):
				pairs.append([str(party[i]), str(party[j])])
		if pairs.is_empty():
			return _bond_denied("bond: the active party has fewer than two Echoes", t)
	else:
		var ids: Array = []
		for key: String in ["a", "b"]:
			var found := _match_echo(roster, str(action.get(key, "")))
			if found.has("error"):
				return _bond_denied(str(found["error"]), t)
			ids.append(found["id"])
		if ids[0] == ids[1]:
			return _bond_denied("bond: name two different Echoes", t)
		pairs.append(ids)

	var bonds: Array = sanctum.get("bonds", [])
	var lines: PackedStringArray = []
	for pair: Array in pairs:
		var delta := target - int(BondService.get_edge(bonds, pair[0], pair[1]).get("strength", 0))
		bonds = BondService.apply_pair_changes(bonds, [{ "a": pair[0], "b": pair[1], "delta": delta, "reason": "debug.bond.set" }],
			bond_cfg, logger, t)
		bonds = BondService.record_met(bonds, [pair], "debug", t)
		lines.append(_pair_line(roster, bonds, bond_cfg, pair[0], pair[1]))
	sanctum["bonds"] = bonds
	logger.info(t, "debug.bond.set", "Dev bond set", { "value": target, "pairs": pairs, "message": "\n".join(lines) })

	var snap: Dictionary = flow_ctx.last_snapshot
	match str(snap.get("type", "")):
		FlowStateIds.SANCTUM:
			snap = SanctumSnapshotBuilderScript.build(flow_ctx, t)
		FlowStateIds.ECHO_PARTY:
			snap = FlowEchoPartyStateScript.build_snapshot(flow_ctx, t)
		FlowStateIds.STAGE_EXPLORE:
			snap = StageExploreSnapshotBuilderScript.build(flow_ctx, t)
	return FlowActionOutcome.snapshot_outcome(snap).with_save_reason("debug.bond.set")


## debug.bond.list — the active party and its pairs, as log `message`. Read-only.
func handle_bond_list(t: int) -> FlowActionOutcome:
	var sanctum: Dictionary = flow_ctx.save_data.get("sanctum", {})
	var roster: Array = sanctum.get("roster", [])
	var bonds: Array = sanctum.get("bonds", [])
	var party: Array = sanctum.get("active_party_ids", [])
	var bond_cfg := ConfigService.get_bond_cfg(config_service)
	var lines: PackedStringArray = []
	for id_v in party:
		lines.append("%s  %s" % [str(id_v), str(SanctumService.find_roster_echo(flow_ctx.save_data, str(id_v)).get("name", "?"))])
	for i in party.size():
		for j in range(i + 1, party.size()):
			lines.append(_pair_line(roster, bonds, bond_cfg, str(party[i]), str(party[j])))
	if lines.is_empty():
		lines.append("bond: the active party is empty")
	logger.info(t, "debug.bond.list", "Dev bond list", { "message": "\n".join(lines) })
	return FlowActionOutcome.handled_outcome()


## { id } for an exact id, or for the one roster name that contains `token` (case ignored); else { error }.
func _match_echo(roster: Array, token: String) -> Dictionary:
	var needle := token.strip_edges()
	var hits: Array = []
	for echo: Dictionary in roster:
		if str(echo.get("id", "")) == needle:
			return { "id": needle }
		if not needle.is_empty() and str(echo.get("name", "")).containsn(needle):
			hits.append(echo)
	if hits.size() == 1:
		return { "id": str(hits[0].get("id", "")) }
	if hits.is_empty():
		return { "error": "bond: no Echo matches '%s'" % needle }
	return { "error": "bond: '%s' matches %s. Use more of the name or the id." % [needle,
		", ".join(hits.map(func(e: Dictionary) -> String: return "%s (%s)" % [str(e.get("name", "")), str(e.get("id", ""))]))] }


func _pair_line(roster: Array, bonds: Array, bond_cfg: Dictionary, a: String, b: String) -> String:
	var view := BondService.view(bonds, bond_cfg, a, b)
	var names: Array = [a, b]
	for echo: Dictionary in roster:
		var i := names.find(str(echo.get("id", "")))
		if i >= 0:
			names[i] = str(echo.get("name", ""))
	return "%s - %s: %d %s (%s)" % [names[0], names[1], view["strength"], view["tier_name"], view["type"]]


func _bond_denied(message: String, t: int) -> FlowActionOutcome:
	logger.info(t, "debug.bond.set.denied", "Bond set denied", { "message": message })
	return FlowActionOutcome.handled_outcome()


## debug.stop_short.set — mode "on" or "off" overrides data.actor.stop_short.enabled from the
## NEXT encounter start (FlowContext.dev_stop_short). Session-transient: no save is requested.
func handle_stop_short_set(action: Dictionary, t: int) -> FlowActionOutcome:
	var mode: String = str(action.get("mode", "")).strip_edges().to_lower()
	if not ["on", "off"].has(mode):
		logger.info(t, "debug.stop_short.set.denied", "Stop-short override denied", { "mode": mode })
		return FlowActionOutcome.handled_outcome()
	flow_ctx.dev_stop_short = mode
	logger.info(t, "debug.stop_short.set", "Dev stop-short override set for the next encounter", { "mode": mode })
	return FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot)


## debug.progression.force_rank_up — verification aid for the progress.rank_up bark rewrite:
## reaching a real Standing gain in normal play takes a long session, so this forces one.
## action.echo_id is optional — when empty, the FIRST roster echo not already at the configured
## rank cap is used. Makes the target eligible (sets level = prog_cfg.max_level_per_rank, the
## field ProgressionService.is_rank_up_eligible() checks) then runs the SAME execution path
## sanctum.rank_up uses: ProgressionService.execute_rank_up() followed by
## NarrativeVoiceService.select_sanctum_bark_for_echo_data_and_write(echo_ref, "progress.rank_up",
## t, roster) — see ProgressionController.handle_rank_up(), the real handler this mirrors. Does
## NOT call ProgressionController (this controller may never call another controller) or
## reimplement rank-up; it calls the same two domain services directly, so the bark write is the
## real one. handle_rank_up()'s only gate this command deliberately skips is its
## `flow_ctx.last_snapshot.type == FlowStateIds.ECHO_PARTY` check — a UI-context guard, not a
## rank-up rule, so a debug console command run from anywhere would otherwise be denied for the
## wrong reason. The rank-cap guard IS a rank-up rule, so it is kept.
##
## POST-PR-#64-REVIEW FIX: the success path used to return
## FlowActionOutcome.snapshot_outcome(flow_ctx.last_snapshot) — the PRE-mutation snapshot,
## unchanged, re-validated by refresh_snapshot() but never rebuilt. The UI kept showing the old
## Standing/eligibility/bark until the player left the screen and came back, defeating the
## command's purpose (verifying the rank-up UI reaction). Fixed by rebuilding the snapshot for
## whichever roster-showing screen the player is actually on:
##   - ECHO_PARTY: rebuild via FlowEchoPartyState.build_snapshot() and attach data.rank_up_event,
##     the exact shape ProgressionController.handle_rank_up() produces, so RankUpOverlay (the
##     only consumer of rank_up_event — see ui/screens/sanctum/EchoPartyScreen.gd) fires for real.
##     Uses snapshot_outcome_no_refresh(), matching handle_rank_up() exactly (see that function's
##     doc comment for why: the pre-extraction path never called refresh_snapshot() on success).
##   - SANCTUM: rebuild via SanctumSnapshotBuilder.build() so the roster-derived fields the
##     Sanctum party-manage view shows (Standing, Step, rank_benefits, bark) are current too.
##     No rank_up_event attach — SanctumScreen has no RankUpOverlay consumer for it, so attaching
##     it there would be a shape no one reads.
##   - Any other screen: return handled_outcome() (no snapshot touched at all). Rebuilding an
##     ECHO_PARTY or SANCTUM snapshot while the player is on, say, a combat or venture screen
##     would hand the renderer a snapshot type it isn't currently driving — worse than doing
##     nothing. The save still happens (with_save_reason below applies regardless of branch), so
##     the mutation is not lost; the player just sees the update on next visit to a roster screen,
##     same as before this fix for those screens.
func handle_force_rank_up(action: Dictionary, t: int) -> FlowActionOutcome:
	var echo_id: String = str(action.get("echo_id", "")).strip_edges()

	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
	var roster_v: Variant = sanctum.get("roster", [])
	var roster: Array = roster_v if roster_v is Array else []

	# Same balance.json keys ProgressionController.handle_rank_up() reads.
	var prog_cfg: Dictionary = {}
	var birth_stats: Dictionary = {}
	var calling_cfg: Dictionary = {}
	var max_rank: int = 9
	if config_service != null:
		var bal: Dictionary = config_service.get_balance()
		var bd_v: Variant = bal.get("data", {})
		var bd: Dictionary = bd_v if bd_v is Dictionary else {}
		var prog_cfg_v: Variant = bd.get("progression", {})
		prog_cfg = prog_cfg_v if prog_cfg_v is Dictionary else {}
		var summ_v: Variant = bd.get("summoning", {})
		var summ: Dictionary = summ_v if summ_v is Dictionary else {}
		var birth_stats_v: Variant = summ.get("birth_stats", {})
		birth_stats = birth_stats_v if birth_stats_v is Dictionary else {}
		var calling_cfg_v: Variant = bd.get("calling", {})
		calling_cfg = calling_cfg_v if calling_cfg_v is Dictionary else {}
		var mat_exp_v: Variant = bd.get("maturity_expression", {})
		var mat_exp: Dictionary = mat_exp_v if mat_exp_v is Dictionary else {}
		var rank_scale_v: Variant = mat_exp.get("rank_strength_scale", {})
		var rank_scale: Dictionary = rank_scale_v if rank_scale_v is Dictionary else {}
		max_rank = int(rank_scale.get("max_rank", 9))
	var max_level_per_rank: int = int(prog_cfg.get("max_level_per_rank", 5))

	# Resolve target: named echo_id, or the first roster echo below the rank cap.
	var echo_ref: Dictionary = {}
	var echo_idx: int = -1
	if not echo_id.is_empty():
		for i in range(roster.size()):
			if roster[i] is Dictionary and str((roster[i] as Dictionary).get("id", "")) == echo_id:
				echo_ref = roster[i]
				echo_idx = i
				break
		if echo_idx == -1:
			logger.info(t, "debug.progression.force_rank_up.denied", "Force rank-up denied (echo not in roster)", {
				"echo_id": echo_id,
			})
			return FlowActionOutcome.handled_outcome()
	else:
		for i in range(roster.size()):
			if roster[i] is Dictionary and int((roster[i] as Dictionary).get("rank", 1)) < max_rank:
				echo_ref = roster[i]
				echo_idx = i
				break
		if echo_idx == -1:
			logger.info(t, "debug.progression.force_rank_up.denied", "Force rank-up denied (no roster echo below rank cap)", {
				"max_rank": max_rank,
			})
			return FlowActionOutcome.handled_outcome()

	var old_rank: int = int(echo_ref.get("rank", 1))
	if old_rank >= max_rank:
		logger.info(t, "debug.progression.force_rank_up.denied", "Force rank-up denied (echo already at rank cap)", {
			"echo_id": str(echo_ref.get("id", "")),
			"rank": old_rank,
			"max_rank": max_rank,
		})
		return FlowActionOutcome.handled_outcome()

	# Make eligible: force level to the configured per-rank cap — exactly what
	# ProgressionService.is_rank_up_eligible() checks. echo_ref is the same Dictionary
	# reference stored in roster[echo_idx], so this mutates the roster entry in place.
	echo_ref["level"] = max_level_per_rank

	# Execute the SAME rank-up path sanctum.rank_up uses — no reimplementation here.
	var event: Dictionary = ProgressionService.execute_rank_up(
		echo_ref,
		flow_ctx.campaign_seed,
		prog_cfg,
		birth_stats,
		calling_cfg,
		logger,
		t
	)

	# Write the progress.rank_up bark for real — same call sanctum.rank_up makes.
	NarrativeVoiceService.new(flow_ctx, config_service, logger).select_sanctum_bark_for_echo_data_and_write(
		echo_ref, "progress.rank_up", t, roster
	)
	sanctum["roster"] = roster
	flow_ctx.save_data["sanctum"] = sanctum

	var bark_v: Variant = echo_ref.get("_sanctum_bark", {})
	var bark: Dictionary = bark_v if bark_v is Dictionary else {}

	logger.info(t, "debug.progression.force_rank_up", "Forced rank-up for verification", {
		"echo_id": str(echo_ref.get("id", "")),
		"old_rank": old_rank,
		"new_rank": int(echo_ref.get("rank", old_rank)),
		"bark_line": str(bark.get("line", "")),
	})

	# Rebuild the snapshot for whatever roster-showing screen is currently live, so the UI
	# reflects the mutation instead of re-rendering the stale pre-rank-up snapshot. See the doc
	# comment above for why each branch does what it does.
	var current_snap_type: String = str(flow_ctx.last_snapshot.get("type", ""))
	if current_snap_type == FlowStateIds.ECHO_PARTY:
		var new_snapshot: Dictionary = FlowEchoPartyStateScript.build_snapshot(flow_ctx, t)
		if new_snapshot.has("data") and new_snapshot["data"] is Dictionary:
			new_snapshot["data"]["rank_up_event"] = event
		return FlowActionOutcome.snapshot_outcome_no_refresh(new_snapshot).with_save_reason("debug.progression.force_rank_up")
	elif current_snap_type == FlowStateIds.SANCTUM:
		var new_sanctum_snapshot: Dictionary = SanctumSnapshotBuilderScript.build(flow_ctx, t)
		return FlowActionOutcome.snapshot_outcome_no_refresh(new_sanctum_snapshot).with_save_reason("debug.progression.force_rank_up")

	return FlowActionOutcome.handled_outcome().with_save_reason("debug.progression.force_rank_up")


## debug.inventory.produce — play-test producer of placeholder items (V2-ITEM-001a). Payload
## { ids: Array[String], mode: "gather"|"direct" }; default ids are the four below, default mode "direct".
## It reads the definitions from the tests fixture and lays them over a COPY of the inventory cfg for this call
## only: it never writes balance.json and keeps nothing. Every id is checked first; one bad id denies the
## whole call and changes nothing. `direct` runs InventoryService.intake (mode direct) per id in the order
## given. `gather` writes item rows through ActiveStageService.record_found_items and needs a live path
## (realm, stage id and stage record). `event` and `arm` open the pickup event now or at the next real won fight
## (`PickupDebug`). A missing fixture is denied with a log. One save request.
## Only the F1 debug console (ui/AppRoot.gd) sends this action; no code in core/ calls this handler.
const _PRODUCE_FIXTURE := "res://tests/fixtures/inventory_placeholders.json"
const _PRODUCE_DEFAULT_IDS: Array = ["ph_weapon_a", "ph_charm_a", "ph_relic_a", "ph_consumable_a"]
## Test seam: a test points this at a missing file to prove the denial. Play never sets it.
var produce_fixture_path: String = _PRODUCE_FIXTURE


func handle_inventory_produce(action: Dictionary, t: int) -> FlowActionOutcome:
	var payload_v: Variant = action.get("payload", {})
	var payload: Dictionary = payload_v if payload_v is Dictionary else {}
	var mode := str(payload.get("mode", "direct"))
	if not ["direct", "gather", "event", "arm"].has(mode):
		return _produce_denied(t, "bad_mode", { "mode": mode })
	if mode == "event" or mode == "arm":
		return _produce_pickup(payload, PickupDebug.SCENE_EVENT_NOW if mode == "event" else PickupDebug.SCENE_ARM, t)
	var ids_v: Variant = payload.get("ids", null)
	var ids: Array = ids_v if ids_v is Array and not (ids_v as Array).is_empty() else _PRODUCE_DEFAULT_IDS

	var overlay := _overlay_cfg()
	if not bool(overlay["ok"]):
		return _produce_denied(t, str(overlay["reason_key"]), overlay["extra"])
	var cfg: Dictionary = overlay["cfg"]
	var fixture_defs: Dictionary = overlay["defs"]

	var entries: Array = []
	for id_v in ids:
		var type_id := str(id_v) if id_v is String else ""
		var def_v: Variant = fixture_defs.get(type_id, null)
		if not (def_v is Dictionary):
			return _produce_denied(t, "unknown_id", { "type_id": type_id })
		var def: Dictionary = def_v
		var entry := { "type_id": type_id, "kind": str(def.get("kind", "")), "grade": str(def.get("grade", "")), "quantity": 1 }
		var bad := InventoryService.check_entry(cfg, entry)
		if bad != "":
			return _produce_denied(t, bad, { "type_id": type_id })
		entries.append(entry)

	var stage: Dictionary = {}
	if not flow_ctx.realm_id.is_empty() and not flow_ctx.stage_id.is_empty():
		stage = RealmService.selected_stage(flow_ctx)
	var results: Array = []
	if mode == "gather":
		if stage.is_empty():
			return _produce_denied(t, "no_live_path", {})
		var finds: Array = []
		for i in entries.size():
			var f: Dictionary = (entries[i] as Dictionary).duplicate()
			f["find_id"] = "t%d.%d" % [t, i]
			finds.append(f)
		var got := ActiveStageService.record_found_items(flow_ctx, "debug", finds, t)
		results.append(got)
	else:
		var reserved := EarningsService.open_item_rows_in_save(flow_ctx.save_data)
		for entry in entries:
			results.append(InventoryService.intake(flow_ctx.save_data, cfg, entry, InventoryService.MODE_DIRECT,
				reserved, logger, t))

	logger.info(t, "debug.inventory.produce", "Dev placeholder items produced", {
		"mode": mode, "count": entries.size(), "results": results.size() })
	var outcome: FlowActionOutcome
	if str(flow_ctx.last_snapshot.get("type", "")) == FlowStateIds.SANCTUM:
		outcome = FlowActionOutcome.reenter_outcome()
	else:
		outcome = FlowActionOutcome.handled_outcome()
	return outcome.with_save_reason("debug.inventory.produce")


## The inventory cfg COPY with the placeholder definitions laid over it, for one call. { ok, cfg, defs } or
## { ok: false, reason_key, extra } when the fixture is missing or has no definitions block.
func _overlay_cfg() -> Dictionary:
	if not FileAccess.file_exists(produce_fixture_path):
		return { "ok": false, "reason_key": "fixture_missing", "extra": { "path": produce_fixture_path } }
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(produce_fixture_path))
	var fixture_defs_v: Variant = (parsed as Dictionary).get("definitions", null) if parsed is Dictionary else null
	if not (fixture_defs_v is Dictionary):
		return { "ok": false, "reason_key": "fixture_bad", "extra": { "path": produce_fixture_path } }
	var fixture_defs: Dictionary = fixture_defs_v
	var cfg: Dictionary = ConfigService.get_inventory_cfg(config_service).duplicate(true)
	var defs_v: Variant = cfg.get("definitions", {})
	var defs: Dictionary = defs_v if defs_v is Dictionary else {}
	for key in fixture_defs:
		defs[key] = (fixture_defs[key] as Dictionary).duplicate(true) if fixture_defs[key] is Dictionary else fixture_defs[key]
	cfg["definitions"] = defs
	return { "ok": true, "cfg": cfg, "defs": fixture_defs }


## Modes `event` and `arm` (V2-ITEM-001b C10): `PickupDebug` checks every input first; any error denies the call and
## changes nothing. Payload keys: see `PickupDebug`.
func _produce_pickup(payload: Dictionary, scene: String, t: int) -> FlowActionOutcome:
	if payload.has("frozen") or payload.has("full_pack"):
		return _produce_denied(t, "scene_only_option", { "scene": scene, "text": "frozen and full_pack belong to the pickup scene actions." })
	var overlay := _overlay_cfg()
	if not bool(overlay["ok"]):
		return _produce_denied(t, str(overlay["reason_key"]), overlay["extra"])
	var prep := PickupDebug.prepare(flow_ctx, overlay["cfg"], overlay["defs"], _PRODUCE_DEFAULT_IDS, payload, scene, t)
	if not (prep["errors"] as Array).is_empty():
		var first: Dictionary = (prep["errors"] as Array)[0]
		return _produce_denied(t, str(first["key"]), { "scene": scene, "text": str(first["text"]) })
	logger.info(t, "debug.inventory.produce", "Dev pickup scene run", { "mode": "event" if scene == PickupDebug.SCENE_EVENT_NOW else "arm" })
	return PickupDebug.run(flow_ctx, logger, prep, t)


## debug.pickup.scene.check — payload { scene: "event_now"|"arm", options: {} }. Changes nothing. The answer is
## the log line `debug.pickup.scene.check` with data { scene, ok, errors: [String], keys: [String], setup: [row] }.
func handle_pickup_scene_check(action: Dictionary, t: int) -> FlowActionOutcome:
	var scene_prep := _scene_prep(action, t)
	if scene_prep.has("denied"):
		return scene_prep["denied"]
	logger.info(t, "debug.pickup.scene.check", "Pickup scene check", PickupDebug.report(flow_ctx, scene_prep))
	return FlowActionOutcome.handled_outcome()


## debug.pickup.scene.apply — the same payload plus `confirm`. Without `confirm: true` it changes nothing and
## logs the same answer (`applied: false`). With it, a scene with errors changes nothing; a clean scene runs through
## the same producer (which also writes the frozen fear and morale). Log line `debug.pickup.scene.apply`.
func handle_pickup_scene_apply(action: Dictionary, t: int) -> FlowActionOutcome:
	var scene_prep := _scene_prep(action, t)
	if scene_prep.has("denied"):
		return scene_prep["denied"]
	var payload_v: Variant = action.get("payload", {})
	var confirm_v: Variant = (payload_v as Dictionary).get("confirm", false) if payload_v is Dictionary else false
	var confirmed: bool = confirm_v is bool and confirm_v
	var rep := PickupDebug.report(flow_ctx, scene_prep)
	var go := confirmed and bool(rep["ok"])
	rep["applied"] = go
	rep["confirmed"] = confirmed
	logger.info(t, "debug.pickup.scene.apply", "Pickup scene apply", rep)
	if not go:
		return FlowActionOutcome.error_outcome(str((rep["keys"] as Array)[0])) if confirmed else FlowActionOutcome.handled_outcome()
	var outcome := PickupDebug.run(flow_ctx, logger, scene_prep, t)
	return outcome.with_save_reason("debug.pickup.scene.apply") if outcome.error_code == "" and not outcome.save_reasons.is_empty() else outcome


## The prepared scene of a scene action, or { denied: outcome } for an unknown scene or a missing fixture.
func _scene_prep(action: Dictionary, t: int) -> Dictionary:
	var payload_v: Variant = action.get("payload", {})
	var payload: Dictionary = payload_v if payload_v is Dictionary else {}
	var scene := str(payload.get("scene", ""))
	if not PickupDebug.SCENES.has(scene):
		logger.info(t, "debug.pickup.scene.denied", "Unknown pickup scene", { "reason_key": "bad_scene", "scene": scene })
		return { "denied": FlowActionOutcome.error_outcome("bad_scene") }
	var overlay := _overlay_cfg()
	if not bool(overlay["ok"]):
		logger.info(t, "debug.pickup.scene.denied", "Pickup scene fixture problem", { "reason_key": overlay["reason_key"] })
		return { "denied": FlowActionOutcome.error_outcome(str(overlay["reason_key"])) }
	var options_v: Variant = payload.get("options", {})
	return PickupDebug.prepare(flow_ctx, overlay["cfg"], overlay["defs"], _PRODUCE_DEFAULT_IDS,
		options_v if options_v is Dictionary else {}, scene, t)


func _produce_denied(t: int, reason_key: String, extra: Dictionary) -> FlowActionOutcome:
	var data := extra.duplicate()
	data["reason_key"] = reason_key
	logger.info(t, "debug.inventory.produce.denied", "Dev item producer denied", data)
	return FlowActionOutcome.error_outcome(reason_key)


## debug.recipe.run — play-test check and payment of a recipe price. Only the F1 debug console sends it. Payload
## { op: "check"|"pay", type_id, grade, route: "make"|"upgrade" (default "make") }. The recipe cfg is a COPY
## built for this call only: shipping `data.inventory`, the fixture definitions, the fixture recipes and the
## grades g1 and g2. It never writes balance.json and keeps nothing. `check` changes nothing and requests no
## save. `pay` pays through EconomyService.pay_cost and requests one save only when the payment happened.
## A missing fixture is denied with a log.
const _RECIPE_FIXTURE := "res://tests/fixtures/recipe_placeholders.json"
const _RECIPE_GRADES: Array = ["g1", "g2"]
## Test seam: a test points this at a missing file to prove the denial. Play never sets it.
var recipe_fixture_path: String = _RECIPE_FIXTURE


func handle_recipe_run(action: Dictionary, t: int) -> FlowActionOutcome:
	var payload_v: Variant = action.get("payload", {})
	var payload: Dictionary = payload_v if payload_v is Dictionary else {}
	var op := str(payload.get("op", ""))
	if op != "check" and op != "pay":
		return _recipe_denied(t, "bad_op", { "op": op })
	var type_id := str(payload.get("type_id", ""))
	var grade := str(payload.get("grade", ""))
	var route := str(payload.get("route", RecipeCostService.ROUTE_MAKE))

	for path in [produce_fixture_path, recipe_fixture_path]:
		if not FileAccess.file_exists(path):
			return _recipe_denied(t, "fixture_missing", { "path": path })
	var defs_v: Variant = _fixture_block(produce_fixture_path, "definitions")
	var recipes_v: Variant = _fixture_block(recipe_fixture_path, "recipes")
	if defs_v == null or recipes_v == null:
		return _recipe_denied(t, "fixture_bad", {})

	var cfg: Dictionary = ConfigService.get_inventory_cfg(config_service).duplicate(true)
	var defs_now: Variant = cfg.get("definitions", {})
	var defs: Dictionary = defs_now if defs_now is Dictionary else {}
	defs.merge(defs_v as Dictionary, true)
	cfg["definitions"] = defs
	cfg["recipes"] = recipes_v
	cfg["grades"] = _RECIPE_GRADES.duplicate()

	var econ := EconomyService.new(flow_ctx.save_data)
	var before := { "ase": econ.get_ase(), "ekwan": econ.get_ekwan() }
	var priced := RecipeCostService.cost_of(cfg, type_id, grade, route)
	var key: String = priced["reason_key"]
	var paid := false
	if key == RecipeCostService.OK:
		if op == "pay":
			key = econ.pay_cost(priced["cost"], "craft.%s.%s" % [route, type_id], logger, t,
				{ "type_id": type_id, "route": route })
			paid = key == RecipeCostService.OK
		else:
			key = RecipeCostService.afford(priced["cost"], before["ase"], before["ekwan"])

	logger.info(t, "debug.recipe.run", "Dev recipe %s" % op, {
		"op": op, "type_id": type_id, "grade": grade, "route": route, "reason_key": key,
		"cost": priced["cost"], "paid": paid, "before": before,
		"after": { "ase": econ.get_ase(), "ekwan": econ.get_ekwan() } })
	if paid:
		var outcome: FlowActionOutcome
		if str(flow_ctx.last_snapshot.get("type", "")) == FlowStateIds.SANCTUM:
			outcome = FlowActionOutcome.reenter_outcome()
		else:
			outcome = FlowActionOutcome.handled_outcome()
		return outcome.with_save_reason("debug.recipe.run")
	if op == "pay":
		return FlowActionOutcome.error_outcome(key)
	return FlowActionOutcome.handled_outcome()


## The block `key` of a JSON fixture when it is a Dictionary, else null.
func _fixture_block(path: String, key: String) -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var block: Variant = (parsed as Dictionary).get(key, null) if parsed is Dictionary else null
	return block if block is Dictionary else null


func _recipe_denied(t: int, reason_key: String, extra: Dictionary) -> FlowActionOutcome:
	var data := extra.duplicate()
	data["reason_key"] = reason_key
	logger.info(t, "debug.recipe.run.denied", "Dev recipe run denied", data)
	return FlowActionOutcome.error_outcome(reason_key)


const THREAD_DEBUG_REALM := "debug.thread"
const THREAD_DEBUG_TIERS: Array = ["clean", "compromised", "broken"]
const THREAD_DEBUG_MAX := 12
const THREAD_AGE_TOKEN_PREFIX := "debug.age."


func _thread_denied(t: int, type: String, reason: String, data: Dictionary) -> FlowActionOutcome:
	data["reason"] = reason
	logger.info(t, type + ".denied", "Dev thread command denied", data)
	return FlowActionOutcome.handled_outcome()


## Sanctum re-enters so its Thread lists rebuild; any other screen is left untouched.
func _thread_saved_outcome(reason: String) -> FlowActionOutcome:
	var outcome: FlowActionOutcome
	if str(flow_ctx.last_snapshot.get("type", "")) == FlowStateIds.SANCTUM:
		outcome = FlowActionOutcome.reenter_outcome()
	else:
		outcome = FlowActionOutcome.handled_outcome()
	return outcome.with_save_reason(reason)


## TEMPORARY (remove when V2-SANCTUM-004 wires the clock)
## debug.thread.grant — payload { count: 1..12, virtue?: String, tier?: clean|compromised|broken }.
## Adds Threads through ThreadService.add_thread, so each gets arrived_seq, loose_ticks 0 and a
## unique id. Default virtue cycles data.contact.virtue_wheel by arrived_seq. Over the cap they
## arrive loose. A bad value is logged and changes nothing.
func handle_thread_grant(action: Dictionary, t: int) -> FlowActionOutcome:
	var payload_v: Variant = action.get("payload", {})
	var payload: Dictionary = payload_v if payload_v is Dictionary else {}
	var count_v: Variant = payload.get("count", 1)
	var virtue := str(payload.get("virtue", "")).strip_edges()
	var tier := str(payload.get("tier", "clean")).strip_edges()
	var req := { "count": count_v, "virtue": virtue, "tier": tier }
	if typeof(count_v) != TYPE_INT or int(count_v) < 1 or int(count_v) > THREAD_DEBUG_MAX:
		return _thread_denied(t, "debug.thread.grant", "count_out_of_range_1_%d" % THREAD_DEBUG_MAX, req)
	var wheel_v: Variant = ConfigService.get_weaving_rite_cfg(config_service).get("virtue_wheel", [])
	var wheel: Array = wheel_v if wheel_v is Array else []
	if not virtue.is_empty() and not wheel.has(virtue):
		return _thread_denied(t, "debug.thread.grant", "unknown_virtue", req)
	if not THREAD_DEBUG_TIERS.has(tier):
		return _thread_denied(t, "debug.thread.grant", "unknown_tier", req)
	if virtue.is_empty() and wheel.is_empty():
		return _thread_denied(t, "debug.thread.grant", "no_virtue_wheel_in_config", req)

	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
	var run_index := int(sanctum.get("thread_seq_next", 0))
	var ids: Array = []
	for i in range(int(count_v)):
		var seq := int(sanctum.get("thread_seq_next", 0))
		var v: String = virtue if not virtue.is_empty() else str(wheel[seq % wheel.size()])
		var th := ThreadService.add_thread(flow_ctx.save_data, THREAD_DEBUG_REALM, i, run_index, v, tier)
		ids.append(th["id"])
	var cap := ThreadService.cap_for(flow_ctx.save_data, config_service)
	var threads_v: Variant = sanctum.get("threads", {})
	var total: int = (threads_v as Dictionary).size() if threads_v is Dictionary else 0
	logger.info(t, "debug.thread.grant", "Dev Threads granted", {
		"granted": ids, "tier": tier, "cap": cap, "held": mini(total, cap), "loose": maxi(0, total - cap),
	})
	return _thread_saved_outcome("debug.thread.grant")


## TEMPORARY (remove when V2-SANCTUM-004 wires the clock)
## debug.thread.age — payload { steps: 1..12 (default 1), trigger_id?: String }. The only production
## caller of ThreadService.advance_reserve_loose. Tick ids: a given id, with "#<n>" when steps > 1;
## else "debug.age.<k+1>" with k the larger of the saved last token's number and flow_ctx.debug_thread_age_seq. The service
## ignores only a repeat of the LAST token, so a repeated "<id>" with steps > 1 is caught here: the
## whole command is skipped when the last token is already "<id>#<steps>". Every step logs its full result.
func handle_thread_age(action: Dictionary, t: int) -> FlowActionOutcome:
	var payload_v: Variant = action.get("payload", {})
	var payload: Dictionary = payload_v if payload_v is Dictionary else {}
	var steps_v: Variant = payload.get("steps", 1)
	var given := str(payload.get("trigger_id", "")).strip_edges()
	if typeof(steps_v) != TYPE_INT or int(steps_v) < 1 or int(steps_v) > THREAD_DEBUG_MAX:
		return _thread_denied(t, "debug.thread.age", "steps_out_of_range_1_%d" % THREAD_DEBUG_MAX, { "steps": steps_v })
	if given.contains("#"):
		return _thread_denied(t, "debug.thread.age", "trigger_id_contains_hash", { "trigger_id": given })
	var steps := int(steps_v)
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
	var last := str(sanctum.get("last_loose_token", ""))
	var k := int(last.substr(THREAD_AGE_TOKEN_PREFIX.length())) if last.begins_with(THREAD_AGE_TOKEN_PREFIX) and last.substr(THREAD_AGE_TOKEN_PREFIX.length()).is_valid_int() else 0
	k = maxi(k, flow_ctx.debug_thread_age_seq)
	if not given.is_empty() and steps > 1 and last == "%s#%d" % [given, steps]:
		logger.info(t, "debug.thread.age", "Dev Thread age repeat ignored", {
			"step": 0, "steps": steps, "trigger_id": last, "loose_before_call": 0, "ignored_repeat": true,
			"skipped": false, "skip_reason": "", "aged": [], "coming_undone": [], "forgiven": [], "unravelled": [], "note": "",
		})
		return FlowActionOutcome.handled_outcome()
	var cfg := {
		"threads": ConfigService.get_threads_cfg(config_service),
		"continuity": ConfigService.get_continuity_cfg(config_service),
		"weaving_rite": ConfigService.get_weaving_rite_cfg(config_service),
	}
	var loose_before := ThreadService.loose_ids(sanctum.get("threads", {}), ThreadService.cap_for(flow_ctx.save_data, config_service)).size()
	for n in range(1, steps + 1):
		var token: String
		if given.is_empty():
			k += 1
			token = THREAD_AGE_TOKEN_PREFIX + str(k)
		else:
			token = given if steps == 1 else "%s#%d" % [given, n]
		var res := ThreadService.advance_reserve_loose(flow_ctx.save_data, token, cfg, t, logger)
		logger.info(t, "debug.thread.age", "Dev Thread age step %d of %d" % [n, steps], {
			"step": n, "steps": steps, "trigger_id": token, "loose_before_call": loose_before,
			"ignored_repeat": res["ignored_repeat"], "skipped": res["skipped"], "skip_reason": res["skip_reason"],
			"aged": res["aged"], "coming_undone": res["coming_undone"], "forgiven": res["forgiven"],
			"unravelled": res["unravelled"],
			"note": "no loose Threads" if loose_before == 0 and not res["skipped"] and not res["ignored_repeat"] else "",
		})
		loose_before = ThreadService.loose_ids(sanctum.get("threads", {}), ThreadService.cap_for(flow_ctx.save_data, config_service)).size()
	flow_ctx.debug_thread_age_seq = k
	return _thread_saved_outcome("debug.thread.age")
