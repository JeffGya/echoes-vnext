# res://tests/StageExploreP5Tests.gd
# V2-STAGE-004 Phase 5 — UI/UX backend seams: directive composite, party_preview
# emotional_status, situation_pending.choices (obstacle/structure), travel-beat
# (bark/snippet) selection + determinism + non-advance gating, and data-file
# contract checks for anansi_travel_snippets.json / journey.json.
#
# Tests:
#   1.  explore_p5/directive_composite_id_label_present     — data.directive has non-empty id + label
#   2.  explore_p5/directive_composite_matches_active        — id/label match the active directive config entry
#   3.  explore_p5/party_preview_emotional_status_valid_tier — every party_preview entry's emotional_status is one of the 10 canonical tiers
#   4.  explore_p5/party_preview_emotional_status_matches_service — matches EmotionService.get_emotional_status(morale, fear) for the same echo
#   5.  explore_p5/situation_pending_choices_obstacle_nonempty — obstacle pending situation → choices non-empty, each has id+label
#   6.  explore_p5/situation_pending_choices_structure_nonempty — structure pending situation → choices non-empty, each has id+label
#   7.  explore_p5/situation_pending_choices_combat_empty     — combat pending situation → choices == []
#   8.  explore_p5/situation_pending_choices_loot_empty       — loot pending situation → choices == []
#   9.  explore_p5/travel_beat_bark_on_odd_t                 — t=1 advance (moved) → travel_bark populated, travel_snippet empty
#   10. explore_p5/anansi_snippet_on_first_entry             — fresh stage enter() (event-driven) → travel_snippet populated (first-entry whisper)
#   11. explore_p5/travel_beat_determinism_same_seed         — two fresh runtimes, identical seed + actions → identical bark/snippet sequence
#   12. explore_p5/travel_beat_gated_on_non_advance_refresh  — re-entering (session reset, already-locked) clears travel_bark/travel_snippet, fires no snippet
#   13. explore_p5/travel_snippets_json_contract             — anansi_travel_snippets.json parses, "travel" has ≥20 lines
#   14. explore_p5/journey_travel_shout_resolves_non_fallback — ShoutBank.get_expression_shout("journey.travel", "canny", "forming", "", 0) is non-empty and not the generic fallback line
#   15. explore_p5/anansi_no_snippet_on_plain_advance        — a plain travel advance (no narrative event) fires NO Anansi snippet

extends RefCounted
class_name StageExploreP5Tests

const SituationModelScript        := preload("res://core/realms/SituationModel.gd")
const StageExploreModelScript     := preload("res://core/realms/StageExploreModel.gd")
const FlowStageExploreStateScript := preload("res://core/state/flow/states/venture/FlowStageExploreState.gd")
const StageTerrainScript          := preload("res://core/realms/StageTerrain.gd")
const EmotionServiceScript        := preload("res://core/emotion/EmotionService.gd")
const StageBarksScript            := preload("res://core/realms/StageBarks.gd")
const StageBondInterruptScript    := preload("res://core/realms/StageBondInterrupt.gd")

static var TEST_SAVE_PATH := TestSaveHarness.dir() + "explore_p5_slot.json"

# Canonical 10-tier emotional_status set (EmotionService.get_emotional_status).
const VALID_EMOTIONAL_TIERS: Array = [
	"hollow", "fraying", "strained", "pressed", "burdened",
	"radiant", "whole", "grounded", "uncertain", "hesitant",
]


# ─── Registration ────────────────────────────────────────────────────────────

static func register(runner: CoreTestRunner) -> void:
	runner.register_test("explore_p5/directive_composite_id_label_present",       Callable(StageExploreP5Tests, "_t_directive_composite_id_label_present"))
	runner.register_test("explore_p5/directive_composite_matches_active",         Callable(StageExploreP5Tests, "_t_directive_composite_matches_active"))
	runner.register_test("explore_p5/party_preview_emotional_status_valid_tier",  Callable(StageExploreP5Tests, "_t_party_preview_emotional_status_valid_tier"))
	runner.register_test("explore_p5/party_preview_emotional_status_matches_service", Callable(StageExploreP5Tests, "_t_party_preview_emotional_status_matches_service"))
	runner.register_test("explore_p5/party_preview_carries_roster_id_for_same_name", Callable(StageExploreP5Tests, "_t_party_preview_carries_roster_id_for_same_name"))
	runner.register_test("explore_p5/snapshot_camera_shake_cfg_matches_config", Callable(StageExploreP5Tests, "_t_snapshot_camera_shake_cfg_matches_config"))
	runner.register_test("explore_p5/stage_preview_presentation_matches_config", Callable(StageExploreP5Tests, "_t_stage_preview_presentation_matches_config"))
	runner.register_test("explore_p5/situation_pending_choices_obstacle_nonempty", Callable(StageExploreP5Tests, "_t_situation_pending_choices_obstacle_nonempty"))
	runner.register_test("explore_p5/situation_pending_choices_structure_nonempty", Callable(StageExploreP5Tests, "_t_situation_pending_choices_structure_nonempty"))
	runner.register_test("explore_p5/situation_pending_choices_combat_empty",     Callable(StageExploreP5Tests, "_t_situation_pending_choices_combat_empty"))
	runner.register_test("explore_p5/situation_pending_choices_loot_empty",       Callable(StageExploreP5Tests, "_t_situation_pending_choices_loot_empty"))
	runner.register_test("explore_p5/travel_beat_bark_on_odd_t",                  Callable(StageExploreP5Tests, "_t_travel_beat_bark_on_odd_t"))
	runner.register_test("explore_p5/travel_bark_projection_keys",                Callable(StageExploreP5Tests, "_t_travel_bark_projection_keys"))
	runner.register_test("explore_p5/card_barks_absent_when_empty", Callable(StageExploreP5Tests, "_t_card_barks_absent_when_empty"))
	runner.register_test("explore_p5/card_barks_set_validates_and_caps", Callable(StageExploreP5Tests, "_t_card_barks_set_validates_and_caps"))
	runner.register_test("explore_p5/card_barks_accepted_advance_clears", Callable(StageExploreP5Tests, "_t_card_barks_accepted_advance_clears"))
	runner.register_test("explore_p5/card_barks_refused_advance_keeps", Callable(StageExploreP5Tests, "_t_card_barks_refused_advance_keeps"))
	runner.register_test("explore_p5/card_barks_carry_journey", Callable(StageExploreP5Tests, "_t_card_barks_carry_journey"))
	runner.register_test("explore_p5/card_barks_save_round_trip", Callable(StageExploreP5Tests, "_t_card_barks_save_round_trip"))
	runner.register_test("explore_p5/card_barks_no_rng_source", Callable(StageExploreP5Tests, "_t_card_barks_no_rng_source"))
	runner.register_test("explore_p5/bond_fields_absent_without_bonds", Callable(StageExploreP5Tests, "_t_bond_fields_absent_without_bonds"))
	runner.register_test("explore_p5/bond_tags_count_shown_partners", Callable(StageExploreP5Tests, "_t_bond_tags_count_shown_partners"))
	runner.register_test("explore_p5/bond_side_table_tiers_minus5_to_5", Callable(StageExploreP5Tests, "_t_bond_side_table"))
	runner.register_test("explore_p5/bond_tags_middle_bonds_count_as_neither", Callable(StageExploreP5Tests, "_t_bond_tags_middle_neither"))
	runner.register_test("explore_p5/bond_tags_counts_both_sides_and_words_from_service", Callable(StageExploreP5Tests, "_t_bond_tags_counts_and_words"))
	runner.register_test("explore_p5/bond_rows_before_the_path_equal_the_path", Callable(StageExploreP5Tests, "_t_bond_rows_before_the_path"))
	runner.register_test("explore_p5/bond_stop_rows_strongest_first_both_signs", Callable(StageExploreP5Tests, "_t_bond_stop_rows_order"))
	runner.register_test("explore_p5/bond_rows_equal_party_screen_rows", Callable(StageExploreP5Tests, "_t_bond_rows_equal_party_screen_rows"))
	runner.register_test("explore_p5/bond_rows_left_behind_flag", Callable(StageExploreP5Tests, "_t_bond_rows_left_behind_flag"))
	runner.register_test("explore_p5/bond_fields_deterministic_and_pure", Callable(StageExploreP5Tests, "_t_bond_fields_deterministic_and_pure"))
	runner.register_test("explore_p5/bond_fields_no_rng_source", Callable(StageExploreP5Tests, "_t_bond_fields_no_rng_source"))
	runner.register_test("explore_p5/anansi_snippet_on_first_entry",              Callable(StageExploreP5Tests, "_t_anansi_snippet_on_first_entry"))
	runner.register_test("explore_p5/travel_beat_determinism_same_seed",          Callable(StageExploreP5Tests, "_t_travel_beat_determinism_same_seed"))
	runner.register_test("explore_p5/travel_beat_gated_on_non_advance_refresh",   Callable(StageExploreP5Tests, "_t_travel_beat_gated_on_non_advance_refresh"))
	runner.register_test("explore_p5/travel_snippets_json_contract",              Callable(StageExploreP5Tests, "_t_travel_snippets_json_contract"))
	runner.register_test("explore_p5/journey_travel_shout_resolves_non_fallback", Callable(StageExploreP5Tests, "_t_journey_travel_shout_resolves_non_fallback"))
	runner.register_test("explore_p5/anansi_no_snippet_on_plain_advance",         Callable(StageExploreP5Tests, "_t_anansi_no_snippet_on_plain_advance"))
	runner.register_test("explore_p5/stop_fields_typed_before_and_after_advance", Callable(StageExploreP5Tests, "_t_stop_fields_typed_before_and_after_advance"))
	runner.register_test("explore_p5/travel_why_names_true_decider", Callable(StageExploreP5Tests, "_t_travel_why_names_true_decider"))
	runner.register_test("explore_p5/travel_why_sanitiser", Callable(StageExploreP5Tests, "_t_travel_why_sanitiser"))
	runner.register_test("explore_p5/presentation_has_no_comment_keys", Callable(StageExploreP5Tests, "_t_presentation_has_no_comment_keys"))
	runner.register_test("explore_p5/dry_runs_not_counted_as_stances", Callable(StageExploreP5Tests, "_t_dry_runs_not_counted_as_stances"))
	runner.register_test("explore_p5/first_step_never_pauses_for_exposure", Callable(StageExploreP5Tests, "_t_first_step_never_pauses_for_exposure"))
	runner.register_test("explore_p5/snapshot_effective_steps_follows_readiness", Callable(StageExploreP5Tests, "_t_snapshot_effective_steps_follows_readiness"))
	runner.register_test("explore_p5/snapshot_commitment_depth_scout_and_seek", Callable(StageExploreP5Tests, "_t_snapshot_commitment_depth_scout_and_seek"))
	runner.register_test("explore_p5/snapshot_commitment_depth_clamped", Callable(StageExploreP5Tests, "_t_snapshot_commitment_depth_clamped"))
	runner.register_test("explore_p5/peek_does_not_reveal", Callable(StageExploreP5Tests, "_t_peek_does_not_reveal"))
	runner.register_test("explore_p5/profileless_directive_advances_with_readiness", Callable(StageExploreP5Tests, "_t_profileless_directive_advances_with_readiness"))


# ─── Save-file isolation helpers (mirrors UnifiedResolveTests) ──────────────
# Tests that boot a real FlowRuntime flush to disk — capture/restore keeps the
# developer's real save file untouched.

static func _capture_save() -> Dictionary:
	var path: String = TEST_SAVE_PATH
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		return { "existed": true, "bytes": bytes }
	return { "existed": false, "bytes": PackedByteArray() }


static func _restore_save(snapshot: Dictionary) -> void:
	var path: String = TEST_SAVE_PATH
	if snapshot.get("existed", false):
		TestSaveHarness.remove_save_artifacts(path)
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_buffer(snapshot["bytes"])
			f.close()
	else:
		TestSaveHarness.remove_save_artifacts(path)


static func _make_logger() -> StructuredLogger:
	var l := StructuredLogger.new()
	l.set_level("off")
	return l


# ─── ctx-only helpers (no full FlowRuntime — mirrors StageExploreTests) ─────
# Used for directive-composite and situation_pending.choices tests: these read
# flow_ctx.config_service, so we load the REAL balance.json (no full runtime
# boot needed — build_snapshot is a pure static function of ctx).

static func _make_ctx_with_real_config(realm_id: String = "realm.01", stage_id: String = "stage.0") -> FlowContext:
	var ctx := FlowContext.new()
	var logger := _make_logger()
	ctx.logger              = logger
	ctx.realm_id            = realm_id
	ctx.stage_id            = stage_id
	ctx.save_request        = false
	ctx.save_request_reason = ""
	ctx.save_data = {
		"realms": {},
		"sanctum": { "roster": [], "active_party_ids": [] },
		"stage_context": { "active_directive_id": "directive.scout_carefully" },
	}
	ctx.campaign_seed = CampaignSeed.new(42)

	var config := ConfigService.new()
	config.load_balance(logger, 0)
	ctx.config_service = config

	return ctx


# Inject a single-situation stage with the given type, revealed + pending, for
# situation_pending.choices tests.
static func _inject_pending_situation(ctx: FlowContext, sit_type: String) -> void:
	var sit := SituationModelScript.make("sit.pending", sit_type, 5, 5, 777, false)
	sit["revealed"] = true

	var explore_map := StageExploreModelScript.make(30, 30, [sit])
	explore_map["pending_situation_id"] = "sit.pending"
	explore_map["party_pos"] = { "col": 5, "row": 5 }

	var stage := StageModel.make(0, StageModel.TYPE_COMBAT, 999, [], explore_map)
	var model := RealmModel.make(ctx.realm_id, "Vale of Dust", "courage", "desc", 42, 1, 0, 0)
	model["stages"] = [stage]
	ctx.save_data["realms"][ctx.realm_id] = model


# Inject a roster of party echoes with explicit fear/morale onto ctx.save_data.
# Returns the list of (fear, morale) pairs used, for comparison in assertions.
static func _inject_party_with_emotions(ctx: FlowContext, fear_morale_pairs: Array) -> void:
	var roster: Array = []
	var active_ids: Array = []
	for i in range(fear_morale_pairs.size()):
		var pair: Dictionary = fear_morale_pairs[i]
		var eid := "echo.p5.%d" % i
		roster.append({
			"id":             eid,
			"name":           "Echo %d" % i,
			"rank":           1,
			"calling_origin": "okofor",
			"emotion": {
				"fear_current":   int(pair.get("fear", 0)),
				"morale_current": int(pair.get("morale", 50)),
			},
		})
		active_ids.append(eid)
	ctx.save_data["sanctum"] = { "roster": roster, "active_party_ids": active_ids }


# ─── Full-runtime helpers (mirrors TraversalModelTests) ─────────────────────
# Used for travel-beat tests: need dispatch() + step_budget/terrain traversal,
# and a party roster so _select_travel_bark has an echo to pick from.

static func _make_directive_cfg() -> Dictionary:
	return {
		"data": {
			"directives": {
				"directive.scout_carefully": {
					"id":                  "directive.scout_carefully",
					"label":               "Scout Carefully",
					"description":         "Moves carefully, scouts widely, withdraws safely, keeps intel.",
					"pros":                ["p1", "p2"],
					"cons":                ["c1", "c2"],
					"intent_weights":      { "survival_bias": 0.4 },
					"unlock_condition":    "always",
					"step_budget":         3,
					"reveal_radius":       3,
					"passive_reveal":      true,
					"passive_reveal_radius": 3,
					"target_preference":   { "intel": 1.4, "objective": 1.2, "combat": 0.4, "reward": 1.2 },
					"precise_intel_bias":  25,
					"exposure_tolerance":  0.3,
					"escape_bonus":        20,
					"intel_retention":     true,
					"intel_retention_bonus": 1.5,
				},
			},
			"stages": {
				"objective_types":             {},
				"calling_action_bonuses":      {},
				"party_return_fear_threshold": 60,
				"cautious_advance_fear_threshold": 50,
				"situation_emotion_effects":   {},
			},
		}
	}


# Build a bare FlowRuntime wired for stage-explore dispatch with a party roster
# (needed for travel bark selection). Does NOT call boot() — no disk I/O.
static func _make_travel_runtime(seed_suffix: String) -> FlowRuntime:
	var logger := _make_logger()
	var runtime := FlowRuntime.new(logger, ConfigService.new(), TestSaveHarness.dir() + "explore_p5_travel_%s.json" % seed_suffix)

	runtime.flow_ctx          = FlowContext.new()
	runtime.flow_ctx.logger   = logger
	runtime.flow_ctx.sim_tick = 0

	var save_data := {
		"schema_version": SaveSchema.SCHEMA_VERSION,
		"first_boot": false,
		"meta": {
			"created_at_unix": 0,
			"last_saved_at_unix": 0,
			"save_generation": 0,
			"app_version": "explore-p5-test",
		},
		"realms": {},
		"sanctum": {
			"roster": [
				{
					"id":              "echo.travel.1",
					"name":            "Kesi",
					"rank":            1,
					"archetype_birth": "canny",
					"calling_origin":  "",
					"emotion": { "fear_current": 0, "morale_current": 50 },
				},
			],
			"active_party_ids": ["echo.travel.1"],
		},
		"stage_context": { "active_directive_id": "directive.scout_carefully" },
		"economy": { "ase": 0 },
		"campaign": { "root_seed": 42 },
		"flow": { "state": FlowStateIds.STAGE_EXPLORE, "context": {} },
	}
	runtime.flow_ctx.save_data = save_data
	runtime.flow_ctx.campaign_seed = CampaignSeed.new(42)

	runtime.directive_service = DirectiveService.new(save_data)
	runtime.directive_service.load_from_config(_make_directive_cfg())

	runtime.econ = EconomyService.new(save_data)
	runtime.flow_machine = FlowStateMachine.new()
	runtime.flow_machine.register_default_states()
	# Dispatch refreshes the current flow state's snapshot. Keep this lightweight
	# fixture on the real state-machine contract instead of relying on a snapshot
	# type alone while leaving the machine itself uninitialized.
	runtime.flow_machine.set_initial(
		FlowStateIds.STAGE_EXPLORE,
		runtime.flow_ctx,
		logger,
		0
	)

	return runtime


# Injects a terrain stage with one distant situation so the first advance moves
# the party (stepped non-empty), which is required for travel-beat selection to fire.
static func _inject_travel_stage(runtime: FlowRuntime, realm_seed: int) -> void:
	var sig := {
		"plateau_count_min": 2, "plateau_count_max": 3,
		"plateau_w_min": 4, "plateau_w_max": 8,
		"plateau_h_min": 4, "plateau_h_max": 8,
		"bridge_width": 2, "bridge_density": 0.3,
		"island_count_min": 1, "island_count_max": 2,
		"island_size_min": 4, "island_size_max": 8,
	}
	var bounds := { "w": 30, "h": 30 }
	var terrain: Dictionary = StageTerrainScript.generate(realm_seed, 0, sig, bounds)
	var walkable: Dictionary = StageTerrainScript.walkable_set(terrain)
	var entry: Dictionary = StageTerrainScript.entry_cell(walkable, bounds)

	# Pick a walkable cell far (Chebyshev-wise) from entry so the party doesn't
	# arrive in a single turn (step_budget=3) — guarantees stepped is non-empty
	# for several consecutive advances.
	var far_pos: Dictionary = { "col": 25, "row": 15 }
	if not walkable.is_empty() and not walkable.has("%d,%d" % [int(far_pos.get("col", 0)), int(far_pos.get("row", 0))]):
		var best_dist := -1
		for k in walkable:
			var parts: PackedStringArray = (k as String).split(",")
			var kc := int(parts[0])
			var kr := int(parts[1])
			var d: int = max(abs(kc - int(entry.get("col", 0))), abs(kr - int(entry.get("row", 0))))
			if d > best_dist:
				best_dist = d
				far_pos = { "col": kc, "row": kr }

	var sit := SituationModelScript.make("sit.far", SituationModelScript.TYPE_COMBAT,
		int(far_pos.get("col", 25)), int(far_pos.get("row", 15)), 5001, true)

	var explore_map := StageExploreModelScript.make(int(bounds.get("w", 30)), int(bounds.get("h", 30)), [sit])
	explore_map["locked"]              = true
	explore_map["party_pos"]           = entry.duplicate()
	explore_map["terrain"]             = terrain
	explore_map["loot_results"]        = []
	explore_map["in_transit"]          = false
	explore_map["target_situation_id"] = ""
	explore_map["explored_cells"]      = {}

	var stage := StageModel.make(0, StageModel.TYPE_COMBAT, realm_seed, [], explore_map)
	var realm := RealmModel.make("realm.01", "Vale of Dust", "courage", "desc", realm_seed, 1, 0, 0)
	realm["stages"] = [stage]

	runtime.flow_ctx.save_data["realms"]["realm.01"] = realm
	runtime.flow_ctx.realm_id = "realm.01"
	runtime.flow_ctx.stage_id = "stage.0"
	runtime.flow_ctx.last_snapshot = {
		"type": FlowStateIds.STAGE_EXPLORE,
		"data": {}, "actions": {}, "meta": { "t": 0 },
	}


static func _read_em(runtime: FlowRuntime, field: String) -> Variant:
	var realms_v: Variant = runtime.flow_ctx.save_data.get("realms", {})
	var realms: Dictionary = realms_v if realms_v is Dictionary else {}
	var realm_v: Variant = realms.get("realm.01", {})
	var realm: Dictionary = realm_v if realm_v is Dictionary else {}
	var stages_v: Variant = realm.get("stages", [])
	var stages: Array = stages_v if stages_v is Array else []
	for s_v in stages:
		var s: Dictionary = s_v if s_v is Dictionary else {}
		var em_v: Variant = s.get("explore_map", {})
		var em: Dictionary = em_v if em_v is Dictionary else {}
		return em.get(field, null)
	return null


# ═══════════════════════════════════════════════════════════════════════════
# Test 1 — directive composite: data.directive has non-empty id + label
# ═══════════════════════════════════════════════════════════════════════════
static func _t_directive_composite_id_label_present() -> Dictionary:
	var ctx := _make_ctx_with_real_config()
	_inject_pending_situation(ctx, SituationModelScript.TYPE_LOOT)

	var snap := StageExploreSnapshotBuilder.build(ctx, 1)
	var data_v: Variant = snap.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var directive_v: Variant = data.get("directive", null)
	if not (directive_v is Dictionary):
		return { "ok": false, "error": "data.directive missing or not a Dictionary" }
	var directive: Dictionary = directive_v

	if str(directive.get("id", "")).is_empty():
		return { "ok": false, "error": "data.directive.id is empty" }
	if str(directive.get("label", "")).is_empty():
		return { "ok": false, "error": "data.directive.label is empty" }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 2 — directive composite matches the active directive's real config entry
# ═══════════════════════════════════════════════════════════════════════════
static func _t_directive_composite_matches_active() -> Dictionary:
	var ctx := _make_ctx_with_real_config()
	_inject_pending_situation(ctx, SituationModelScript.TYPE_LOOT)

	var snap := StageExploreSnapshotBuilder.build(ctx, 1)
	var data_v: Variant = snap.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var directive: Dictionary = data.get("directive", {})

	if str(directive.get("id", "")) != "directive.scout_carefully":
		return { "ok": false, "error": "directive.id expected 'directive.scout_carefully', got '%s'" % directive.get("id", "") }
	if str(directive.get("label", "")) != "Scout Carefully":
		return { "ok": false, "error": "directive.label expected 'Scout Carefully', got '%s'" % directive.get("label", "") }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 3 — party_preview entries all carry a valid canonical emotional_status tier
# ═══════════════════════════════════════════════════════════════════════════
static func _t_party_preview_emotional_status_valid_tier() -> Dictionary:
	var ctx := _make_ctx_with_real_config()
	_inject_pending_situation(ctx, SituationModelScript.TYPE_LOOT)
	_inject_party_with_emotions(ctx, [
		{ "fear": 0,  "morale": 80 },   # radiant
		{ "fear": 90, "morale": 50 },   # hollow
		{ "fear": 40, "morale": 40 },   # grounded
		{ "fear": 60, "morale": 50 },   # pressed-ish
		{ "fear": 45, "morale": 35 },   # uncertain-ish
	])

	var snap := StageExploreSnapshotBuilder.build(ctx, 1)
	var data_v: Variant = snap.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var preview_v: Variant = data.get("party_preview", [])
	var preview: Array = preview_v if preview_v is Array else []

	if preview.size() != 5:
		return { "ok": false, "error": "Expected 5 party_preview entries, got %d" % preview.size() }

	for entry_v in preview:
		var entry: Dictionary = entry_v if entry_v is Dictionary else {}
		if not entry.has("emotional_status"):
			return { "ok": false, "error": "party_preview entry missing emotional_status key" }
		var tier := str(entry.get("emotional_status", ""))
		if not (tier in VALID_EMOTIONAL_TIERS):
			return { "ok": false, "error": "party_preview emotional_status '%s' is not one of the 10 canonical tiers" % tier }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 4 — party_preview emotional_status matches EmotionService derivation directly
# ═══════════════════════════════════════════════════════════════════════════
static func _t_party_preview_emotional_status_matches_service() -> Dictionary:
	var ctx := _make_ctx_with_real_config()
	_inject_pending_situation(ctx, SituationModelScript.TYPE_LOOT)
	var pairs := [
		{ "fear": 5,  "morale": 75 },
		{ "fear": 88, "morale": 8 },
	]
	_inject_party_with_emotions(ctx, pairs)

	var snap := StageExploreSnapshotBuilder.build(ctx, 1)
	var data_v: Variant = snap.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var preview_v: Variant = data.get("party_preview", [])
	var preview: Array = preview_v if preview_v is Array else []

	if preview.size() != pairs.size():
		return { "ok": false, "error": "Expected %d party_preview entries, got %d" % [pairs.size(), preview.size()] }

	for i in range(pairs.size()):
		var expected := EmotionServiceScript.get_emotional_status(int(pairs[i].get("morale", 50)), int(pairs[i].get("fear", 0)))
		var entry: Dictionary = preview[i] if preview[i] is Dictionary else {}
		var actual := str(entry.get("emotional_status", ""))
		if actual != expected:
			return { "ok": false, "error": "party_preview[%d] emotional_status expected '%s', got '%s'" % [i, expected, actual] }

	return { "ok": true }


static func _t_party_preview_carries_roster_id_for_same_name() -> Dictionary:
	var ctx := _make_ctx_with_real_config()
	_inject_pending_situation(ctx, SituationModelScript.TYPE_LOOT)
	var bal: Dictionary = ctx.config_service.get_balance()
	var summ_cfg: Dictionary = bal.get("data", {}).get("summoning", {})
	var expr_cfg: Dictionary = bal.get("data", {}).get("maturity_expression", {})
	var roster: Array = []
	var ids: Array = []
	for i in range(2):
		var echo: Dictionary = EchoFactory.generate("p5_id", "echo." + str(i), i, "summon", summ_cfg, expr_cfg)
		echo["id"] = "echo_%04d" % (i + 1)
		echo["name"] = "Same Name"
		roster.append(echo)
		ids.append(str(echo["id"]))
	ctx.save_data["sanctum"] = { "roster": roster, "active_party_ids": ids }

	var preview: Array = StageExploreSnapshotBuilder.build(ctx, 1).get("data", {}).get("party_preview", [])
	if preview.size() != 2:
		return { "ok": false, "error": "Expected 2 party_preview rows, got %d" % preview.size() }
	var got: Array = [str(preview[0].get("id", "")), str(preview[1].get("id", ""))]
	if got != ids or got[0] == got[1]:
		return { "ok": false, "error": "party_preview ids expected %s, got %s" % [str(ids), str(got)] }
	return { "ok": true }


static func _t_stage_preview_presentation_matches_config() -> Dictionary:
	var ctx := _make_ctx_with_real_config()
	var expected: Dictionary = {}
	var raw: Dictionary = ctx.config_service.get_balance().get("data", {}).get("stages", {}).get("presentation", {})
	for key in raw:
		if not str(key).begins_with("_comment"):
			expected[key] = raw[key]
	if expected.is_empty():
		return { "ok": false, "error": "stages.presentation is empty in balance.json" }
	var data: Dictionary = FlowStageState.build_snapshot(ctx, 0).get("data", {})
	var actual: Variant = data.get("presentation", null)
	if not (actual is Dictionary) or actual != expected:
		return { "ok": false, "error": "preview presentation differs from config copy" }
	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 5 — obstacle pending situation → situation_pending.choices non-empty, id+label present
# ═══════════════════════════════════════════════════════════════════════════
static func _t_situation_pending_choices_obstacle_nonempty() -> Dictionary:
	return _assert_choices_for_type(SituationModelScript.TYPE_OBSTACLE, true)


# ═══════════════════════════════════════════════════════════════════════════
# Test 6 — structure pending situation → situation_pending.choices non-empty, id+label present
# ═══════════════════════════════════════════════════════════════════════════
static func _t_situation_pending_choices_structure_nonempty() -> Dictionary:
	return _assert_choices_for_type(SituationModelScript.TYPE_STRUCTURE, true)


# ═══════════════════════════════════════════════════════════════════════════
# Test 7 — combat pending situation → situation_pending.choices == []
# ═══════════════════════════════════════════════════════════════════════════
static func _t_situation_pending_choices_combat_empty() -> Dictionary:
	return _assert_choices_for_type(SituationModelScript.TYPE_COMBAT, false)


# ═══════════════════════════════════════════════════════════════════════════
# Test 8 — loot pending situation → situation_pending.choices == []
# ═══════════════════════════════════════════════════════════════════════════
static func _t_situation_pending_choices_loot_empty() -> Dictionary:
	return _assert_choices_for_type(SituationModelScript.TYPE_LOOT, false)


static func _assert_choices_for_type(sit_type: String, expect_nonempty: bool) -> Dictionary:
	var ctx := _make_ctx_with_real_config()
	_inject_pending_situation(ctx, sit_type)

	var snap := StageExploreSnapshotBuilder.build(ctx, 1)
	var data_v: Variant = snap.get("data", {})
	var data: Dictionary = data_v if data_v is Dictionary else {}
	var pending_v: Variant = data.get("situation_pending", {})
	var pending: Dictionary = pending_v if pending_v is Dictionary else {}

	if str(pending.get("type", "")) != sit_type:
		return { "ok": false, "error": "situation_pending.type expected '%s', got '%s'" % [sit_type, pending.get("type", "")] }

	var choices_v: Variant = pending.get("choices", null)
	if not (choices_v is Array):
		return { "ok": false, "error": "situation_pending.choices missing or not an Array for type '%s'" % sit_type }
	var choices: Array = choices_v

	if expect_nonempty:
		if choices.is_empty():
			return { "ok": false, "error": "situation_pending.choices expected non-empty for type '%s'" % sit_type }
		for choice_v in choices:
			var choice: Dictionary = choice_v if choice_v is Dictionary else {}
			if str(choice.get("id", "")).is_empty():
				return { "ok": false, "error": "choice entry missing non-empty 'id' for type '%s'" % sit_type }
			if str(choice.get("label", "")).is_empty():
				return { "ok": false, "error": "choice entry missing non-empty 'label' for type '%s'" % sit_type }
	else:
		if not choices.is_empty():
			return { "ok": false, "error": "situation_pending.choices expected EMPTY for type '%s', got size %d" % [sit_type, choices.size()] }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 9 — travel beat: t=1 (odd) advance where party moved → bark populated, snippet empty
# ═══════════════════════════════════════════════════════════════════════════
static func _t_travel_beat_bark_on_odd_t() -> Dictionary:
	var _save_bak := _capture_save()
	var runtime := _make_travel_runtime("bark")
	_inject_travel_stage(runtime, 42)
	# sim_tick starts at 0 (even → no bark). Burn one turn first so the SECOND advance
	# consumes t=1 (odd → bark fires), while still guaranteeing the party is in transit
	# (moved, objective not yet revealed → no Anansi snippet) on that second turn.
	runtime.dispatch({ "type": "stage.advance_turn" })  # t=0
	var pending_after_first := str(_read_em(runtime, "pending_situation_id"))
	if not pending_after_first.is_empty():
		_restore_save(_save_bak)
		return { "ok": true }  # Degenerate: arrived in one turn — nothing to assert for t=1

	runtime.dispatch({ "type": "stage.advance_turn" })  # t=1 → bark turn

	var bark_v: Variant = _read_em(runtime, "travel_bark")
	var snippet_v: Variant = _read_em(runtime, "travel_snippet")
	var bark: Dictionary = bark_v if bark_v is Dictionary else {}
	var snippet := str(snippet_v) if snippet_v != null else ""

	_restore_save(_save_bak)

	if bark.is_empty():
		return { "ok": false, "error": "travel_bark should be populated on odd t (t=1) after party moved" }
	if str(bark.get("actor_name", "")).is_empty():
		return { "ok": false, "error": "travel_bark.actor_name should be non-empty" }
	if str(bark.get("line", "")).is_empty():
		return { "ok": false, "error": "travel_bark.line should be non-empty" }
	if not snippet.is_empty():
		return { "ok": false, "error": "travel_snippet should be empty when bark fired (odd t), got '%s'" % snippet }

	return { "ok": true }


static func _t_travel_bark_projection_keys() -> Dictionary:
	# Every journey.travel line is a party bark (D-59): the projection carries no about_echo_id.
	var projected: Dictionary = FlowStageExploreState._project_travel_bark({ "travel_bark": { "actor_name": "A", "line": "L", "extra": 1 } })
	var keys := projected.keys()
	keys.sort()
	if keys != ["actor_name", "line"]:
		return { "ok": false, "error": "projected travel_bark keys expected [actor_name, line], got %s" % str(keys) }
	if not FlowStageExploreState._project_travel_bark({}).is_empty():
		return { "ok": false, "error": "empty travel_bark must project to {}" }
	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 10 — Anansi snippets are EVENT-DRIVEN: a fresh stage entry (event
# "stage_first_entry") fires a snippet, independent of any advance cadence.
# ═══════════════════════════════════════════════════════════════════════════
static func _t_anansi_snippet_on_first_entry() -> Dictionary:
	var _save_bak := _capture_save()
	var runtime := _make_travel_runtime("first_entry")
	_inject_travel_stage(runtime, 42)

	# Reset to a genuine first entry: flip locked→false so enter() detects the false→true
	# lock flip. The distant objective is far from entry, so the entry-fog seed does NOT
	# reveal it and objectives are not complete → the first-entry event is the one that fires.
	var realms: Dictionary = runtime.flow_ctx.save_data["realms"]
	var em: Dictionary = realms["realm.01"]["stages"][0]["explore_map"]
	em["locked"]           = false
	em["explored_cells"]   = {}
	em["travel_snippet"]   = ""
	em.erase("anansi_complete_fired")

	var explore_state := FlowStageExploreStateScript.new()
	explore_state.enter(runtime.flow_ctx, 0)

	var snippet := str(_read_em(runtime, "travel_snippet"))

	# Snapshot the UI actually reads must also carry it.
	var snap: Dictionary = runtime.flow_ctx.last_snapshot
	var snap_data_v: Variant = snap.get("data", {})
	var snap_data: Dictionary = snap_data_v if snap_data_v is Dictionary else {}
	var snap_snippet := str(snap_data.get("travel_snippet", ""))

	_restore_save(_save_bak)

	if snippet.is_empty():
		return { "ok": false, "error": "Anansi 'stage_first_entry' snippet should fire on first entry; explore_map.travel_snippet was empty" }
	if snap_snippet.is_empty():
		return { "ok": false, "error": "First-entry snapshot data.travel_snippet should carry the Anansi snippet, was empty" }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 11 — determinism: two fresh runtimes, identical seed + action sequence
# → identical bark/snippet at each turn.
# ═══════════════════════════════════════════════════════════════════════════
static func _t_travel_beat_determinism_same_seed() -> Dictionary:
	var _save_bak := _capture_save()

	var runtime_a := _make_travel_runtime("det_a")
	_inject_travel_stage(runtime_a, 42)
	var runtime_b := _make_travel_runtime("det_b")
	_inject_travel_stage(runtime_b, 42)

	var bark_lines_a: Array = []
	var bark_lines_b: Array = []
	var snippet_lines_a: Array = []
	var snippet_lines_b: Array = []

	for _i in range(4):
		var pending_a := str(_read_em(runtime_a, "pending_situation_id"))
		var pending_b := str(_read_em(runtime_b, "pending_situation_id"))
		if not pending_a.is_empty() or not pending_b.is_empty():
			break
		runtime_a.dispatch({ "type": "stage.advance_turn" })
		runtime_b.dispatch({ "type": "stage.advance_turn" })

		var bark_a_v: Variant = _read_em(runtime_a, "travel_bark")
		var bark_b_v: Variant = _read_em(runtime_b, "travel_bark")
		bark_lines_a.append((bark_a_v as Dictionary).get("line", "") if bark_a_v is Dictionary else "")
		bark_lines_b.append((bark_b_v as Dictionary).get("line", "") if bark_b_v is Dictionary else "")

		snippet_lines_a.append(str(_read_em(runtime_a, "travel_snippet")))
		snippet_lines_b.append(str(_read_em(runtime_b, "travel_snippet")))

	_restore_save(_save_bak)

	if bark_lines_a != bark_lines_b:
		return { "ok": false, "error": "Determinism failure: bark lines diverged: A=%s vs B=%s" % [str(bark_lines_a), str(bark_lines_b)] }
	if snippet_lines_a != snippet_lines_b:
		return { "ok": false, "error": "Determinism failure: snippet lines diverged: A=%s vs B=%s" % [str(snippet_lines_a), str(snippet_lines_b)] }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 12 — gating: a non-advance refresh (re-entry / session reset) does not
# carry forward a stale travel_bark/travel_snippet from the prior advance.
# ═══════════════════════════════════════════════════════════════════════════
static func _t_travel_beat_gated_on_non_advance_refresh() -> Dictionary:
	var _save_bak := _capture_save()
	var runtime := _make_travel_runtime("gating")
	_inject_travel_stage(runtime, 42)

	# Echo barks are the only travel beat left on a fixed cadence (odd t, party moved) —
	# Anansi snippets are event-driven now, so they can't be relied on to guarantee a beat
	# here. Burn the first (even, t=0) advance, then take the second (odd, t=1) advance,
	# which deterministically fires a bark as long as the party is still travelling.
	runtime.dispatch({ "type": "stage.advance_turn" })  # t=0
	var pending_after_first := str(_read_em(runtime, "pending_situation_id"))
	if not pending_after_first.is_empty():
		_restore_save(_save_bak)
		return { "ok": true }  # Degenerate: arrived in one turn — nothing to assert.

	runtime.dispatch({ "type": "stage.advance_turn" })  # t=1 → bark turn
	var bark_after_advance_v: Variant = _read_em(runtime, "travel_bark")
	var snippet_after_advance_v: Variant = _read_em(runtime, "travel_snippet")
	var had_beat := (bark_after_advance_v is Dictionary and not (bark_after_advance_v as Dictionary).is_empty()) \
		or (snippet_after_advance_v != null and not str(snippet_after_advance_v).is_empty())
	if not had_beat:
		_restore_save(_save_bak)
		return { "ok": false, "error": "Test setup: expected a travel beat (bark) to fire on the odd-t advance but neither bark nor snippet were set" }

	# Simulate re-entry: FlowStageExploreState.enter() runs _reset_session_state,
	# which rebuilds explore_map without travel_bark/travel_snippet keys.
	var explore_state := FlowStageExploreStateScript.new()
	explore_state.enter(runtime.flow_ctx, 99)

	var bark_after_reenter_v: Variant = _read_em(runtime, "travel_bark")
	var snippet_after_reenter_v: Variant = _read_em(runtime, "travel_snippet")
	var bark_after_reenter: Dictionary = bark_after_reenter_v if bark_after_reenter_v is Dictionary else {}
	var snippet_after_reenter := str(snippet_after_reenter_v) if snippet_after_reenter_v != null else ""

	# Also check the rebuilt snapshot itself (what the UI actually reads).
	var snap: Dictionary = runtime.flow_ctx.last_snapshot
	var snap_data_v: Variant = snap.get("data", {})
	var snap_data: Dictionary = snap_data_v if snap_data_v is Dictionary else {}
	var snap_bark_v: Variant = snap_data.get("travel_bark", {})
	var snap_bark: Dictionary = snap_bark_v if snap_bark_v is Dictionary else {}
	var snap_snippet := str(snap_data.get("travel_snippet", ""))

	_restore_save(_save_bak)

	if not bark_after_reenter.is_empty():
		return { "ok": false, "error": "explore_map.travel_bark should be cleared after session reset, got %s" % str(bark_after_reenter) }
	if not snippet_after_reenter.is_empty():
		return { "ok": false, "error": "explore_map.travel_snippet should be cleared after session reset, got '%s'" % snippet_after_reenter }
	if not snap_bark.is_empty():
		return { "ok": false, "error": "snapshot data.travel_bark should be empty after non-advance refresh, got %s" % str(snap_bark) }
	if not snap_snippet.is_empty():
		return { "ok": false, "error": "snapshot data.travel_snippet should be empty after non-advance refresh, got '%s'" % snap_snippet }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 13 — data file contract: anansi_travel_snippets.json parses; "travel" has ≥20 lines
# ═══════════════════════════════════════════════════════════════════════════
static func _t_travel_snippets_json_contract() -> Dictionary:
	var path := "res://data/stages/anansi_travel_snippets.json"
	if not FileAccess.file_exists(path):
		return { "ok": false, "error": "%s does not exist" % path }
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return { "ok": false, "error": "Could not open %s" % path }
	var raw := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return { "ok": false, "error": "%s did not parse to a Dictionary" % path }
	var parsed_dict: Dictionary = parsed
	var travel_v: Variant = parsed_dict.get("travel", null)
	if not (travel_v is Array):
		return { "ok": false, "error": "%s missing 'travel' Array key" % path }
	var travel: Array = travel_v
	if travel.size() < 20:
		return { "ok": false, "error": "%s 'travel' array has %d lines, expected >= 20" % [path, travel.size()] }
	for line_v in travel:
		if str(line_v).is_empty():
			return { "ok": false, "error": "%s 'travel' array contains an empty line" % path }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 14 — journey.travel ShoutBank contract resolves through to a non-fallback line
# ═══════════════════════════════════════════════════════════════════════════
static func _t_journey_travel_shout_resolves_non_fallback() -> Dictionary:
	var line := ShoutBank.get_expression_shout("journey.travel", "canny", "forming", "", 0)
	if line.is_empty():
		return { "ok": false, "error": "ShoutBank.get_expression_shout('journey.travel', 'canny', 'forming', '', 0) returned empty string" }
	if line == "I'll do my part.":
		return { "ok": false, "error": "ShoutBank.get_expression_shout('journey.travel', ...) fell back to the generic fallback line — data/shouts/journey.json is missing the 'canny' voice key" }

	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Test 15 — a PLAIN travel advance (no narrative event: no objective revealed,
# not a return-home fail) fires NO Anansi snippet. Proves Anansi is incidental,
# not a constant narrator.
# ═══════════════════════════════════════════════════════════════════════════
static func _t_anansi_no_snippet_on_plain_advance() -> Dictionary:
	var _save_bak := _capture_save()
	var runtime := _make_travel_runtime("plain_adv")
	_inject_travel_stage(runtime, 42)

	# First advance (t=0): the party moves toward the distant objective but is far too
	# far to reveal it this turn — a plain travel advance with no narrative event.
	runtime.dispatch({ "type": "stage.advance_turn" })

	var snippet := str(_read_em(runtime, "travel_snippet"))
	# Guard: confirm the objective is genuinely still hidden (no reveal this turn), so the
	# absence of a snippet reflects "no event" and not an unexpected arrival.
	var pending := str(_read_em(runtime, "pending_situation_id"))

	_restore_save(_save_bak)

	if not pending.is_empty():
		# Degenerate map: party engaged something on turn 1 — not a plain advance; skip.
		return { "ok": true }
	if not snippet.is_empty():
		return { "ok": false, "error": "A plain travel advance (no narrative event) must NOT fire an Anansi snippet, got '%s'" % snippet }

	return { "ok": true }


# ─── V2-DIRECTIVE-002 S3: stop, travel_why, effective_steps, presentation ────

const _StopPolicyP5 = preload("res://core/movement/StageStopPolicy.gd")
const _StanceP5 = preload("res://core/movement/StagePartyStance.gd")


static func _snap(runtime: FlowRuntime) -> Dictionary:
	return (StageExploreSnapshotBuilder.build(runtime.flow_ctx, 1) as Dictionary)["data"]


static func _t_snapshot_camera_shake_cfg_matches_config() -> Dictionary:
	var runtime := TraversalModelTests._stance_runtime("directive.scout_carefully", 0, 70)
	var test_block := { "amplitude_share": 0.031, "amplitude_floor_px": 4.5, "amplitude_cap_px": 27.0, "jitter_amplitude_share": 0.17, "jitter_angle_degrees": 23.0 }
	runtime.config_service._balance["data"]["ui"] = { "camera_shake": test_block.duplicate() }
	runtime.flow_ctx.config_service = runtime.config_service
	var got: Variant = _snap(runtime).get("camera_shake_cfg")
	if not got is Dictionary or got != test_block:
		return { "ok": false, "error": "data.camera_shake_cfg must carry the test block, got %s" % str(got) }
	return { "ok": true }


static func _t_stop_fields_typed_before_and_after_advance() -> Dictionary:
	var runtime := TraversalModelTests._stance_runtime("directive.scout_carefully", 0, 70)
	runtime.flow_ctx.config_service = runtime.config_service
	for phase in ["before", "after"]:
		if phase == "after" and TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0) != "advanced":
			return { "ok": false, "error": "the Advance did not move" }
		var d := _snap(runtime)
		var stop: Variant = d.get("stop")
		var why: Variant = d.get("travel_why")
		if not stop is Dictionary or not why is Dictionary or not d.get("effective_steps") is int or not d.get("presentation") is Dictionary:
			return { "ok": false, "error": "%s: stop, travel_why, effective_steps or presentation missing or mistyped" % phase }
		var kind := str((stop as Dictionary).get("kind", "?"))
		if not (stop as Dictionary).get("col") is int or not (stop as Dictionary).get("row") is int or not (kind == "" or _StopPolicyP5.KINDS.has(kind)):
			return { "ok": false, "error": "%s: bad stop %s" % [phase, stop] }
		if (why as Dictionary).keys() != _StopPolicyP5.WHY_SLOTS + ["hazard_log", "known_slowing", "hazard_log_echo_id"]:
			return { "ok": false, "error": "%s: travel_why slots %s" % [phase, (why as Dictionary).keys()] }
		if int(d["effective_steps"]) < 1 or int(d["effective_steps"]) > int(d["step_budget"]):
			return { "ok": false, "error": "%s: effective_steps %s outside 1..step_budget" % [phase, d["effective_steps"]] }
		if var_to_str(d["presentation"]) != var_to_str(ConfigService.get_stage_presentation_cfg(runtime.config_service)) or (d["presentation"] as Dictionary).is_empty():
			return { "ok": false, "error": "%s: presentation is not the stages.presentation copy" % phase }
		if phase == "before" and kind != "":
			return { "ok": false, "error": "no stop before the first Advance" }
		if phase == "after" and kind.is_empty():
			return { "ok": false, "error": "an Advance that moved must set a stop kind" }
	return { "ok": true }


## D-52 F6: snapshot.presentation holds every numeric timing and no `_comment*` key.
static func _t_presentation_has_no_comment_keys() -> Dictionary:
	var runtime := TraversalModelTests._stance_runtime("directive.scout_carefully", 0, 70)
	runtime.flow_ctx.config_service = runtime.config_service
	var pres: Dictionary = _snap(runtime)["presentation"]
	var raw: Dictionary = runtime.config_service.get_balance()["data"]["stages"]["presentation"]
	for key in raw:
		var is_comment := str(key).begins_with("_comment")
		if is_comment == pres.has(key):
			return { "ok": false, "error": "presentation key %s %s" % [key, "leaked" if is_comment else "missing"] }
		if not is_comment and not _is_positive_number_or_list(pres[key]):
			return { "ok": false, "error": "presentation.%s is not a positive number or list of them" % key }
	return { "ok": true }


static func _is_positive_number_or_list(v: Variant) -> bool:
	if v is Array:
		for item: Variant in v:
			if not (item is float or item is int) or float(item) <= 0.0:
				return false
		return true
	return (v is float or v is int) and float(v) > 0.0


## N7 (design 7d): the Echo named in the why is a true decider (the naming service confirms it), the
## stop sits on that Echo, and the calm Echo is not named.
static func _t_travel_why_names_true_decider() -> Dictionary:
	var runtime := TraversalModelTests._cf_runtime("directive.scout_carefully", TraversalModelTests._cf_tie_members(), TraversalModelTests._full_rect_terrain(30, 11), [])
	var expect := TraversalModelTests._cf_name(runtime)
	if TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0) != "advanced":
		return { "ok": false, "error": "the Advance did not move" }
	var d := _snap(runtime)
	var why: Dictionary = d["travel_why"]
	var names: Dictionary = {}
	for echo: Dictionary in runtime.flow_ctx.save_data["sanctum"]["roster"]:
		names[str(echo["id"])] = str(echo["name"])
	var id := str(expect["decisive_contributor_id"])
	if why["cause"] != "echo" or id.is_empty() or why["named_echo_name"] != names[id] or why["echo_reason_class"] != expect["reason_class"]:
		return { "ok": false, "error": "why %s does not match the confirmed decider %s" % [why, expect] }
	if (d["stop"] as Dictionary)["echo_id"] != id:
		return { "ok": false, "error": "the stop must sit on the named Echo: %s" % [d["stop"]] }
	if why["named_echo_name"] == names["e_z"]:
		return { "ok": false, "error": "the calm Echo must not be named" }
	if why["purpose_family"] != "read" or why["route_character"] != "":
		return { "ok": false, "error": "a frontier walk has purpose read and no route character: %s" % [why] }
	return { "ok": true }


static func _t_travel_why_sanitiser() -> Dictionary:
	var dirty := { "cause": "echo_0001", "purpose_family": 3, "route_character": "stage.0", "stop_kind": 2.5,
		"named_echo_name": 7, "echo_reason_class": "fear", "extra": "x", "weights": { "intel": 1.4 } }
	var clean: Dictionary = _StopPolicyP5.sanitise_why(dirty)
	if clean.keys() != _StopPolicyP5.WHY_SLOTS or clean["echo_reason_class"] != "fear":
		return { "ok": false, "error": "sanitiser kept a bad slot or dropped a good one: %s" % [clean] }
	if _StopPolicyP5.sanitise_why({ "echo_reason_class": "steadied" })["echo_reason_class"] != "steadied":
		return { "ok": false, "error": "sanitiser dropped the steadied reason class" }
	if _StopPolicyP5.sanitise_why({ "purpose_family": "hold" })["purpose_family"] != "":
		return { "ok": false, "error": "sanitiser kept purpose_family hold" }
	for slot in ["cause", "purpose_family", "route_character", "stop_kind", "named_echo_name"]:
		if clean[slot] != "":
			return { "ok": false, "error": "%s kept a value that is an id or a number: %s" % [slot, clean] }
	var runtime := TraversalModelTests._cf_runtime("directive.scout_carefully", TraversalModelTests._cf_tie_members(), TraversalModelTests._full_rect_terrain(30, 11), [])
	TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0)
	var ids: Array = ["e_x", "e_y", "e_z", "realm.01", "stage.0"]
	var why: Dictionary = _snap(runtime)["travel_why"]
	for slot in why:
		var text := str(why[slot])
		for id in ids:
			if text.contains(id):
				return { "ok": false, "error": "slot %s holds an id: %s" % [slot, text] }
		for ch in text:
			if ch >= "0" and ch <= "9":
				return { "ok": false, "error": "slot %s holds a number: %s" % [slot, text] }
	return { "ok": true }


## One Advance builds one counted stance; the naming dry runs count apart (S2e finding).
static func _t_dry_runs_not_counted_as_stances() -> Dictionary:
	var runtime := TraversalModelTests._cf_runtime("directive.scout_carefully", TraversalModelTests._cf_tie_members(), TraversalModelTests._full_rect_terrain(30, 11), [])
	var builds: int = _StanceP5.builds
	var dry: int = _StanceP5.dry_builds
	TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0)
	if _StanceP5.builds - builds != 1:
		return { "ok": false, "error": "expected 1 counted stance, got %d" % (_StanceP5.builds - builds) }
	if _StanceP5.dry_builds - dry < 2:
		return { "ok": false, "error": "the naming dry runs must be counted apart, got %d" % (_StanceP5.dry_builds - dry) }
	var cap: int = int(ConfigService.get_party_stance_cfg(runtime.config_service)["stop"]["pause_cap_per_advance"])
	if cap < 1:
		return { "ok": false, "error": "pause_cap_per_advance key must stay in config" }
	return { "ok": true }


## Design 9: an Advance always makes progress. Step 1 enters the exposed cell next to the hostile
## spur (2,4) without a pause; the pause comes before step 2.
static func _t_first_step_never_pauses_for_exposure() -> Dictionary:
	var runtime := TraversalModelTests._stance_runtime("directive.scout_carefully", 0, 70)
	var cells: Array = [[2, 4]]
	for c in range(14):
		cells.append([c, 5])
	var terrain := { "bounds": { "w": 14, "h": 6 }, "bridges": [], "islands": [],
		"plateaus": [{ "col": 0, "row": 4, "w": 14, "h": 2, "cells": cells }] }
	var hostile: Dictionary = SituationModelScript.make("hostile", SituationModelScript.TYPE_COMBAT, 2, 4, 900, false)
	var goal: Dictionary = SituationModelScript.make("goal", SituationModelScript.TYPE_NPC, 4, 5, 901, true)
	hostile["revealed"] = true
	goal["revealed"] = true
	TraversalModelTests._inject_stage_with_terrain(runtime, terrain, [hostile, goal], { "col": 0, "row": 5 }, 900, 0)
	var verdict := TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0)
	var stop: Dictionary = TraversalModelTests._read_em(runtime, "last_stop")
	if verdict != "advanced" or TraversalModelTests._steps_taken(runtime) != 1 or str(stop.get("kind", "")) != "paused_to_read":
		return { "ok": false, "error": "expected one step then paused_to_read, got %s / %d steps / %s" % [verdict, TraversalModelTests._steps_taken(runtime), stop] }
	return { "ok": true }


## The crossed-out steps in the step bar read `effective_steps`; a shaken party must show fewer than the budget.
static func _t_snapshot_effective_steps_follows_readiness() -> Dictionary:
	var runtime := TraversalModelTests._stance_runtime("directive.scout_carefully", 95, 2)
	runtime.flow_ctx.config_service = runtime.config_service
	var want := int(TraversalModelTests._adv_service(runtime)._build_stance(runtime.directive_service.get_active_directive())["effective_steps"])
	if TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0) != "advanced":
		return { "ok": false, "error": "the Advance did not move" }
	var d := _snap(runtime)
	if int(d["effective_steps"]) >= int(d["step_budget"]) or int(d["effective_steps"]) != want:
		return { "ok": false, "error": "a shaken party must show %d of %d steps, got %s" % [want, int(d["step_budget"]), d["effective_steps"]] }
	return { "ok": true }


## The step row crosses out the steps past `commitment_depth` (D-60). Real factory Echoes, calm, real stance.
static func _t_snapshot_commitment_depth_scout_and_seek() -> Dictionary:
	var members := [["n_a", "okofor", 3, 0, 50, 1], ["n_b", "aduro", 3, 0, 50, 2]]
	for c in [["directive.scout_carefully", 2, 3], ["directive.seek_signs", 5, 6]]:
		var runtime := TraversalModelTests._cf_runtime(c[0], members, TraversalModelTests._full_rect_terrain(30, 11), [])
		runtime.flow_ctx.config_service = runtime.config_service
		var before := _snap(runtime)
		if before["commitment_depth"] != before["step_budget"]:
			return { "ok": false, "error": "%s: before the first Advance the depth must equal the budget, got %s of %s" % [c[0], before["commitment_depth"], before["step_budget"]] }
		var stance := TraversalModelTests._adv_service(runtime)._build_stance(runtime.directive_service.get_active_directive())
		if TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0) != "advanced":
			return { "ok": false, "error": "%s: the Advance did not move" % c[0] }
		var d := _snap(runtime)
		if not d["commitment_depth"] is int or d["commitment_depth"] != c[1] or d["step_budget"] != c[2] or d["commitment_depth"] != int(stance["commitment_depth"]):
			return { "ok": false, "error": "%s: expected depth %d of %d, got %s of %s (stance %s)" % [c[0], c[1], c[2], d["commitment_depth"], d["step_budget"], stance["commitment_depth"]] }
	return { "ok": true }


## The snapshot depth is an int in 0..step_budget whatever the explore map holds.
static func _t_snapshot_commitment_depth_clamped() -> Dictionary:
	var runtime := TraversalModelTests._stance_runtime("directive.scout_carefully", 0, 70)
	runtime.flow_ctx.config_service = runtime.config_service
	var em: Dictionary = runtime.flow_ctx.save_data["realms"]["realm.01"]["stages"][0]["explore_map"]
	for c in [[99, -1], [7.0, -1], [-3, 0], ["x", -1]]:
		em["last_commitment_depth"] = c[0]
		var d := _snap(runtime)
		var want: int = int(d["step_budget"]) if c[1] == -1 else c[1]
		if not d["commitment_depth"] is int or d["commitment_depth"] != want:
			return { "ok": false, "error": "stored %s gave depth %s, want %d" % [c[0], d["commitment_depth"], want] }
	return { "ok": true }


## The reveal peek reads the explore map and writes nothing: the find is revealed by the sweep later.
static func _t_peek_does_not_reveal() -> Dictionary:
	var find: Dictionary = SituationModelScript.make("find", SituationModelScript.TYPE_NPC, 4, 2, 700, false)
	var em := { "situations": [find] }
	var before := var_to_str(em)
	var cfg := ConfigService.get_party_stance_cfg(TraversalModelTests._make_runtime().config_service)
	var kind := _StopPolicyP5.classify_reveals(em, ["4,2"], { "npc": "intel" }, { "intel": 1.4 },
		["spotted_ahead", "paused_to_read"], cfg["stop"], 0.0)
	if kind != "paused_to_read":
		return { "ok": false, "error": "fixture: the peek must see the find, got '%s'" % kind }
	if var_to_str(em) != before or bool(find.get("revealed", false)):
		return { "ok": false, "error": "the peek changed the map: %s" % [em] }
	return { "ok": true }


## D-14, D-54 N2: a Directive with no directive_profile entry still advances, and readiness still lowers its steps.
static func _t_profileless_directive_advances_with_readiness() -> Dictionary:
	var runtime := TraversalModelTests._stance_runtime("directive.synthetic", 95, 2)
	var cfg := TraversalModelTests._make_directive_cfg()
	var synthetic: Dictionary = (cfg["data"]["directives"]["directive.scout_carefully"] as Dictionary).duplicate(true)
	synthetic["id"] = "directive.synthetic"
	cfg["data"]["directives"] = { "directive.synthetic": synthetic }
	runtime.directive_service.load_from_config(cfg)
	runtime.flow_ctx.config_service = runtime.config_service
	if (ConfigService.get_party_stance_cfg(runtime.config_service)["directive_profile"] as Dictionary).has("directive.synthetic"):
		return { "ok": false, "error": "fixture: the synthetic Directive must have no profile" }
	if TraversalModelTests._adv_service(runtime).advance_turn(runtime.directive_service, 0) != "advanced" or TraversalModelTests._steps_taken(runtime) < 1:
		return { "ok": false, "error": "a profile-less Directive must advance" }
	var d := _snap(runtime)
	if str((d["stop"] as Dictionary).get("kind", "")).is_empty() or int(d["effective_steps"]) >= int(d["step_budget"]):
		return { "ok": false, "error": "expected a stop kind and readiness steps below the budget, got %s / %s of %s" % [d["stop"], d["effective_steps"], d["step_budget"]] }
	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# Card barks (StageBarks): lines spoken by one Echo, saved as explore_map.card_barks.
# ═══════════════════════════════════════════════════════════════════════════
static func _card_runtime(tag: String) -> FlowRuntime:
	var rt := _make_travel_runtime(tag)
	_inject_travel_stage(rt, 42)
	return rt


static func _card_map(rt: FlowRuntime) -> Dictionary:
	return (rt.flow_ctx.save_data["realms"]["realm.01"]["stages"][0] as Dictionary)["explore_map"]


static func _bark(id: String, line: String) -> Dictionary:
	return { "echo_id": id, "line": line }


static func _t_card_barks_absent_when_empty() -> Dictionary:
	var rt := _card_runtime("cb_absent")
	var snap := StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)
	if (snap["data"] as Dictionary).has("card_barks") or _card_map(rt).has("card_barks"):
		return { "ok": false, "error": "card_barks must be absent from the snapshot and the map when empty" }
	var before := var_to_str(snap)
	StageBarksScript.set_card_barks(_card_map(rt), [], rt.flow_ctx.save_data, rt.config_service)
	StageBarksScript.clear_card_barks(_card_map(rt))
	if var_to_str(StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)) != before:
		return { "ok": false, "error": "an empty set and a clear must leave the snapshot byte-equal" }
	StageBarksScript.set_card_barks(_card_map(rt), [_bark("echo.travel.1", "Hot!")], rt.flow_ctx.save_data, rt.config_service)
	var data: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)["data"]
	if data.get("card_barks", []) != [_bark("echo.travel.1", "Hot!")]:
		return { "ok": false, "error": "card_barks missing after set: %s" % str(data.get("card_barks")) }
	return { "ok": true }


static func _t_card_barks_set_validates_and_caps() -> Dictionary:
	var rt := _card_runtime("cb_set")
	var save: Dictionary = rt.flow_ctx.save_data
	(save["sanctum"] as Dictionary)["active_party_ids"] = ["a", "b", "c", "d"]
	var em := _card_map(rt)
	var turns_before := int(em.get("turn_count", 0))
	var kept := StageBarksScript.set_card_barks(em, [_bark("a", "One"), _bark("zz", "Not in party"), _bark("b", "  "),
		_bark("", "No id"), _bark("c", "Two"), _bark("d", "Three"), _bark("a", "Four")], save, rt.config_service)
	if kept != 3 or (em["card_barks"] as Array).size() != 3 or (em["card_barks"] as Array)[1] != _bark("c", "Two"):
		return { "ok": false, "error": "default cap 3 and validation failed: %s" % str(em.get("card_barks")) }
	var cfg := ConfigService.new()
	cfg._balance = { "data": { "stages": { "card_barks": { "max": 2 } } } }
	if StageBarksScript.set_card_barks(em, [_bark("a", "x"), _bark("b", "y"), _bark("c", "z")], save, cfg) != 2:
		return { "ok": false, "error": "config max 2 not applied" }
	StageBarksScript.set_card_barks(em, [_bark("zz", "x")], save, rt.config_service)
	if em.has("card_barks") or int(em.get("turn_count", 0)) != turns_before:
		return { "ok": false, "error": "all-invalid set must erase the key; turn_count must not move" }
	return { "ok": true }


static func _t_card_barks_accepted_advance_clears() -> Dictionary:
	var rt := _card_runtime("cb_clear")
	var rt_ref := _card_runtime("cb_clear_ref")
	StageBarksScript.set_card_barks(_card_map(rt), [_bark("echo.travel.1", "Hot!")], rt.flow_ctx.save_data, rt.config_service)
	rt.dispatch({ "type": "stage.advance_turn" })
	rt_ref.dispatch({ "type": "stage.advance_turn" })
	if _card_map(rt).has("card_barks") or (rt.flow_ctx.last_snapshot["data"] as Dictionary).has("card_barks"):
		return { "ok": false, "error": "an accepted Advance must clear card_barks from the map and the snapshot" }
	if int(_card_map(rt)["turn_count"]) != int(_card_map(rt_ref)["turn_count"]) \
			or _card_map(rt)["party_pos"] != _card_map(rt_ref)["party_pos"]:
		return { "ok": false, "error": "card_barks must not change turn_count or the walk" }
	return { "ok": true }


static func _t_card_barks_refused_advance_keeps() -> Dictionary:
	var rt := _card_runtime("cb_keep")
	var em := _card_map(rt)
	StageBarksScript.set_card_barks(em, [_bark("echo.travel.1", "Stay with us.")], rt.flow_ctx.save_data, rt.config_service)
	em[StageBondInterruptScript.PENDING_KEY] = { "echo_id": "echo.travel.1", "cause": "x", "candidates": [] }
	var turns := int(em.get("turn_count", 0))
	rt.dispatch({ "type": "stage.advance_turn" })
	if _card_map(rt).get("card_barks", []) != [_bark("echo.travel.1", "Stay with us.")] or int(_card_map(rt).get("turn_count", 0)) != turns:
		return { "ok": false, "error": "a refused Advance (bond_pending) must keep card_barks and turn_count" }
	return { "ok": true }


static func _t_card_barks_carry_journey() -> Dictionary:
	var old := { "card_barks": [_bark("a", "Hi")], "party_state": StageExploreModelScript.STATE_EXPLORING }
	var kept: Dictionary = FlowStageExploreStateScript.carry_journey(old, true)
	if kept.get("card_barks", []) != [_bark("a", "Hi")] or is_same(kept["card_barks"], old["card_barks"]):
		return { "ok": false, "error": "re-entry must keep a deep copy of card_barks: %s" % str(kept) }
	old["party_state"] = StageExploreModelScript.STATE_ESCAPED
	if FlowStageExploreStateScript.carry_journey(old, true).has("card_barks"):
		return { "ok": false, "error": "a return home must drop card_barks" }
	if FlowStageExploreStateScript.carry_journey({ "party_state": "exploring" }, true).has("card_barks"):
		return { "ok": false, "error": "a map without card_barks must not gain the key" }
	return { "ok": true }


static func _t_card_barks_save_round_trip() -> Dictionary:
	var rt := _card_runtime("cb_save")
	StageBarksScript.set_card_barks(_card_map(rt), [_bark("echo.travel.1", "Efua! Stay with us.")], rt.flow_ctx.save_data, rt.config_service)
	var back: Variant = JSON.parse_string(JSON.stringify(rt.flow_ctx.save_data["realms"]))
	var em: Dictionary = (((back as Dictionary)["realm.01"] as Dictionary)["stages"] as Array)[0]["explore_map"]
	if StageBarksScript.project(em) != [_bark("echo.travel.1", "Efua! Stay with us.")]:
		return { "ok": false, "error": "card_barks lost in a JSON round trip: %s" % str(em.get("card_barks")) }
	return { "ok": true }


static func _t_card_barks_no_rng_source() -> Dictionary:
	var text := FileAccess.get_file_as_string("res://core/realms/StageBarks.gd")
	for token in ["randf", "randi", "randomize", "rand_range", "RandomNumberGenerator", "get_unix_time", "Time.get_", "print("]:
		if text.contains(token):
			return { "ok": false, "error": "StageBarksScript.gd contains forbidden token '%s'" % token }
	return { "ok": true }


# ═══════════════════════════════════════════════════════════════════════════
# party_preview bond_tags and bonds (D-58): present only when non-empty.
# ═══════════════════════════════════════════════════════════════════════════
static func _bond_runtime(tag: String) -> FlowRuntime:
	var rt := _card_runtime(tag)
	var sanctum: Dictionary = rt.flow_ctx.save_data["sanctum"]
	var roster: Array = []
	for i in range(5):
		roster.append({ "id": "p%d" % i, "name": "Echo %d" % i, "rank": 1, "archetype_birth": "canny",
			"calling_origin": "", "emotion": { "fear_current": 0, "morale_current": 50 } })
	sanctum["roster"] = roster
	sanctum["active_party_ids"] = ["p0", "p1", "p2", "p3"]
	return rt


## p0-p1 Friendly (40, met), p0-p2 Tense (-40, met), p0-p3 Friendly but unmet, p0-p4 Tense (-40) shown by a rescue event.
static func _set_real_bonds(rt: FlowRuntime) -> void:
	var cfg: Dictionary = ConfigService.get_bond_cfg(rt.config_service)
	var bonds: Array = []
	for row_v: Variant in [["p0", "p1", 40], ["p0", "p2", -40], ["p0", "p3", 40], ["p0", "p4", -40]]:
		var row: Array = row_v
		bonds = BondService.apply_pair_changes(bonds, [{ "a": str(row[0]), "b": str(row[1]), "delta": int(row[2]),
			"reason": "t", "event_key": "bond.rescue" if str(row[1]) == "p4" else "" }], cfg, null, 0)
	bonds = BondService.record_met(bonds, [["p0", "p1"], ["p0", "p2"]], "test", 0)
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["bonds"] = bonds


static func _preview(rt: FlowRuntime) -> Array:
	return StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)["data"]["party_preview"]


static func _t_bond_fields_absent_without_bonds() -> Dictionary:
	var rt := _bond_runtime("bf_absent")
	var before := var_to_str(StageExploreSnapshotBuilder.build(rt.flow_ctx, 0))
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["bonds"] = []
	for row_v in _preview(rt):
		if (row_v as Dictionary).has("bond_tags") or (row_v as Dictionary).has("bonds"):
			return { "ok": false, "error": "empty bonds must add no key" }
	if var_to_str(StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)) != before:
		return { "ok": false, "error": "no bonds must leave the snapshot byte-equal" }
	# Met-only strength-0 pair: shown, tier 0, no tag, one row.
	var bonds: Array = BondService.record_met([], [["p0", "p1"]], "test", 0)
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["bonds"] = bonds
	var row0: Dictionary = _preview(rt)[0]
	if row0.has("bond_tags") or (row0.get("bonds", []) as Array).size() != 1:
		return { "ok": false, "error": "a met neutral pair gives a row and no tag: %s" % str(row0) }
	return { "ok": true }


static func _t_bond_tags_count_shown_partners() -> Dictionary:
	var rt := _bond_runtime("bf_tags")
	_set_real_bonds(rt)
	var pv := _preview(rt)
	var tags0: Dictionary = pv[0].get("bond_tags", {})
	# p3 is unmet and not counted; p4 is shown by an event and is a rival.
	if tags0 != { "friend": 1, "rival": 2 }:
		return { "ok": false, "error": "p0 tags wrong: %s" % str(tags0) }
	if pv[1].get("bond_tags", {}) != { "friend": 1 } or pv[2].get("bond_tags", {}) != { "rival": 1 }:
		return { "ok": false, "error": "p1/p2 tags wrong: %s %s" % [str(pv[1].get("bond_tags")), str(pv[2].get("bond_tags"))] }
	if pv[3].has("bond_tags") or pv[3].has("bonds"):
		return { "ok": false, "error": "unmet pair must add no key to p3" }
	for key in (pv[0]["bond_tags"] as Dictionary):
		if int(pv[0]["bond_tags"][key]) <= 0:
			return { "ok": false, "error": "a zero count must have no key" }
	return { "ok": true }


static func _t_bond_rows_equal_party_screen_rows() -> Dictionary:
	var rt := _bond_runtime("bf_rows")
	_set_real_bonds(rt)
	var screen: Array = FlowEchoPartyState.build_snapshot(rt.flow_ctx, 0)["data"]["echoes"]
	var pv := _preview(rt)
	var checked := 0
	for p_v in pv:
		var p: Dictionary = p_v
		var want: Array = []
		for e_v in screen:
			if str((e_v as Dictionary)["id"]) == str(p["id"]):
				want = (e_v as Dictionary)["bond_entries"]
		var got: Array = p.get("bonds", [])
		if got.size() != want.size():
			return { "ok": false, "error": "%s row count %d vs party screen %d" % [str(p["id"]), got.size(), want.size()] }
		for i in range(got.size()):
			var g: Dictionary = got[i]
			if g != want[i]:
				return { "ok": false, "error": "%s row %d differs: %s vs %s" % [str(p["id"]), i, str(g), str(want[i])] }
			checked += 1
	if checked != 5:
		return { "ok": false, "error": "fixture too thin, only %d rows compared" % checked }
	return { "ok": true }


static func _t_bond_rows_left_behind_flag() -> Dictionary:
	var rt := _bond_runtime("bf_left")
	_set_real_bonds(rt)
	var sanctum: Dictionary = rt.flow_ctx.save_data["sanctum"]
	sanctum["bonds"] = BondService.apply_marks(sanctum["bonds"], [{ "a": "p0", "b": "p2", "mark": BondService.left_behind_mark("p2") }])
	for row_v in _preview(rt)[0]["bonds"]:
		var row: Dictionary = row_v
		var want := str(row["echo_id"]) == "p2"
		if bool(row.get("left_behind", false)) != want or (row.has("left_behind") and not want):
			return { "ok": false, "error": "left_behind wrong on %s: %s" % [str(row["echo_id"]), str(row)] }
	var p2_rows: Array = _preview(rt)[2]["bonds"]
	if not bool((p2_rows[0] as Dictionary).get("left_behind", false)):
		return { "ok": false, "error": "the mark must show from either side of the pair" }
	if str((p2_rows[0] as Dictionary).get("left_behind_word", "")) != str(BondService.left_behind_words()["chip"]):
		return { "ok": false, "error": "the chip word must come from BondService" }
	return { "ok": true }


static func _t_bond_fields_deterministic_and_pure() -> Dictionary:
	var rt := _bond_runtime("bf_pure")
	_set_real_bonds(rt)
	var bonds_before := var_to_str((rt.flow_ctx.save_data["sanctum"] as Dictionary)["bonds"])
	var a := var_to_str(StageExploreSnapshotBuilder.build(rt.flow_ctx, 0))
	var b := var_to_str(StageExploreSnapshotBuilder.build(rt.flow_ctx, 0))
	if a != b:
		return { "ok": false, "error": "two builds differ" }
	if var_to_str((rt.flow_ctx.save_data["sanctum"] as Dictionary)["bonds"]) != bonds_before:
		return { "ok": false, "error": "the build wrote to the bonds" }
	var row: Dictionary = _preview(rt)[0]["bonds"][0]
	row["tier"] = 99
	if int(_preview(rt)[0]["bonds"][0]["tier"]) == 99:
		return { "ok": false, "error": "snapshot rows alias the save" }
	return { "ok": true }


static func _t_bond_fields_no_rng_source() -> Dictionary:
	var text := FileAccess.get_file_as_string("res://core/state/flow/states/venture/StageExploreSnapshotBuilder.gd")
	if text.is_empty():
		return { "ok": false, "error": "builder file not read" }
	for token in ["randf", "randi", "randomize", "rand_range", "RandomNumberGenerator", "get_unix_time", "Time.get_", "print("]:
		if text.contains(token):
			return { "ok": false, "error": "StageExploreSnapshotBuilder.gd contains forbidden token '%s'" % token }
	return { "ok": true }


# Tier -5..+5 with the default cuts and thresholds: one strength per tier, its word and the side the card tag counts it in.
static func _t_bond_side_table() -> Dictionary:
	var rt := _bond_runtime("bf_table")
	var cfg: Dictionary = ConfigService.get_bond_cfg(rt.config_service)
	var table: Array = [
		[-95, -5, "Nemesis", "rival"], [-75, -4, "Rival", "rival"], [-55, -3, "Resentful", "rival"], [-35, -2, "Tense", "rival"],
		[-15, -1, "Wary", ""], [0, 0, "Indifferent", ""], [15, 1, "Familiar", ""],
		[35, 2, "Friendly", "friend"], [55, 3, "Trusted", "friend"], [75, 4, "Bonded", "friend"], [95, 5, "Kindred", "friend"],
	]
	for row_v in table:
		var row: Array = row_v
		var bonds: Array = BondService.apply_pair_changes([], [{ "a": "p0", "b": "p1", "delta": int(row[0]), "reason": "t", "event_key": "" }], cfg, null, 0)
		var v := BondService.view(bonds, cfg, "p0", "p1")
		var got := [int(v["tier"]), str(v["tier_name"]), BondService.side_of(str(v["type"]))]
		if got != [row[1], row[2], row[3]]:
			return { "ok": false, "error": "strength %d: got %s want %s" % [int(row[0]), str(got), str([row[1], row[2], row[3]])] }
		if BondService.get_tier_name(int(row[1])) != str(row[2]):
			return { "ok": false, "error": "tier %d word differs from get_tier_name" % int(row[1]) }
	return { "ok": true }


static func _set_pairs(rt: FlowRuntime, pairs: Array) -> void:
	var cfg: Dictionary = ConfigService.get_bond_cfg(rt.config_service)
	var bonds: Array = []
	var met: Array = []
	for row_v in pairs:
		var row: Array = row_v
		bonds = BondService.apply_pair_changes(bonds, [{ "a": str(row[0]), "b": str(row[1]), "delta": int(row[2]), "reason": "t", "event_key": "" }], cfg, null, 0)
		met.append([str(row[0]), str(row[1])])
	(rt.flow_ctx.save_data["sanctum"] as Dictionary)["bonds"] = BondService.record_met(bonds, met, "test", 0)


## The stage map and the stage screen send the path's `bonds` rows, a friend and a rival; no bonds, no key; no tags.
static func _t_bond_rows_before_the_path() -> Dictionary:
	var rt := _bond_runtime("bf_overview")
	_set_pairs(rt, [["p0", "p1", 40], ["p0", "p2", -40]])
	var path: Array = StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)["data"]["party_preview"]
	var types: Array = (path[0].get("bonds", []) as Array).map(func(b: Dictionary) -> String: return str(b["bond_type"]))
	if types != ["rival", "friend"]:
		return { "ok": false, "error": "fixture: path rows %s" % str(types) }
	for screen: Array in [["map", FlowStageMapState.build_snapshot(rt.flow_ctx, 0)], ["stage", FlowStageState.build_snapshot(rt.flow_ctx, 0)]]:
		var preview: Array = screen[1]["data"].get("party_preview", [])
		if preview.size() != 4:
			return { "ok": false, "error": "%s: %d cards" % [screen[0], preview.size()] }
		for i in 4:
			var row: Dictionary = preview[i]
			if row.has("bonds") != path[i].has("bonds") or row.get("bonds", []) != path[i].get("bonds", []):
				return { "ok": false, "error": "%s card %d: %s, path %s" % [screen[0], i, str(row.get("bonds")), str(path[i].get("bonds"))] }
			if row.has("bond_tags") or row.has("bond_levels"):
				return { "ok": false, "error": "%s card %d has tags" % [screen[0], i] }
		if (preview[3] as Dictionary).has("bonds"):
			return { "ok": false, "error": "%s: the Echo with no bond has the key" % screen[0] }
	return { "ok": true }


## Familiar (+15) and Wary (-15) sit near the middle: rows show, the tag and the words do not.
static func _t_bond_tags_middle_neither() -> Dictionary:
	var rt := _bond_runtime("bf_mid")
	_set_pairs(rt, [["p0", "p1", 15], ["p0", "p2", -15], ["p0", "p3", 0]])
	var snap := StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)
	var row0: Dictionary = (snap["data"]["party_preview"] as Array)[0]
	if row0.has("bond_tags") or (row0.get("bonds", []) as Array).size() != 3:
		return { "ok": false, "error": "middle bonds: three rows and no tag expected: %s" % str(row0) }
	if row0.has("bond_levels"):
		return { "ok": false, "error": "no tag anywhere: bond_levels must be absent" }
	return { "ok": true }


static func _t_bond_tags_counts_and_words() -> Dictionary:
	var rt := _bond_runtime("bf_both")
	_set_pairs(rt, [["p0", "p1", 35], ["p0", "p2", 90], ["p0", "p3", -35], ["p0", "p4", -90], ["p1", "p3", -95]])
	var snap := StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)
	var pv: Array = snap["data"]["party_preview"]
	if pv[0].get("bond_tags", {}) != { "friend": 2, "rival": 2 }:
		return { "ok": false, "error": "p0 tags: %s" % str(pv[0].get("bond_tags")) }
	if pv[1].get("bond_tags", {}) != { "friend": 1, "rival": 1 } or pv[2].get("bond_tags", {}) != { "friend": 1 } or pv[3].get("bond_tags", {}) != { "rival": 2 }:
		return { "ok": false, "error": "p1..p3 tags: %s" % str([pv[1].get("bond_tags"), pv[2].get("bond_tags"), pv[3].get("bond_tags")]) }
	var level := func(name: String, n: int) -> Dictionary: return { "tier_name": name, "count": n }
	# Both sides, a friend only, and two rival levels; friend levels first, the strongest first on each side.
	var want := [
		[level.call("Kindred", 1), level.call("Friendly", 1), level.call("Nemesis", 1), level.call("Tense", 1)],
		[level.call("Friendly", 1), level.call("Nemesis", 1)],
		[level.call("Kindred", 1)],
		[level.call("Nemesis", 1), level.call("Tense", 1)]]
	for i in want.size():
		if pv[i].get("bond_levels", []) != want[i]:
			return { "ok": false, "error": "p%d levels %s, want %s" % [i, str(pv[i].get("bond_levels")), str(want[i])] }
	var row := func(tier: int, type: String) -> Dictionary: return { "tier": tier, "bond_type": type }
	var counted := BondService.level_counts([row.call(-2, "rival"), row.call(-2, "rival"), row.call(-5, "rival"), row.call(2, "friend"), row.call(4, "friend"), row.call(0, "neutral")])
	if counted != [level.call("Bonded", 1), level.call("Friendly", 1), level.call("Nemesis", 1), level.call("Tense", 2)]:
		return { "ok": false, "error": "level_counts on hand rows: %s" % str(counted) }
	if var_to_str(snap) != var_to_str(StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)):
		return { "ok": false, "error": "two builds differ" }
	return { "ok": true }


## The stopped Echo's rows: best bond first, tier 0 left out, each with its phrase; the two pronoun words follow the gender.
static func _t_bond_stop_rows_order() -> Dictionary:
	var rt := _bond_runtime("bf_order")
	_set_pairs(rt, [["p0", "p1", -55], ["p0", "p2", -40], ["p0", "p3", 40], ["p0", "p4", 15], ["p0", "p5", 0]])
	_card_map(rt)["pending_bond_interrupt"] = { "echo_id": "p0", "cause": "damage", "candidates": [{ "echo_id": "p1", "band": "medium", "reluctant": false }],
		"col": 0, "row": 0, "turn": 1 }
	var bi: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)["data"].get("bond_interrupt", {})
	var ids: Array = (bi.get("bonds", []) as Array).map(func(b: Dictionary) -> String: return str(b["echo_id"]))
	if ids != ["p3", "p2", "p1"]:
		return { "ok": false, "error": "stop rows order %s, want p3 p2 p1 (party members only, no tier 0)" % str(ids) }
	var said: Array = (bi.get("bonds", []) as Array).map(func(b: Dictionary) -> String: return "%s %s" % [b.get("phrase"), b["name"]])
	if said != ["Friendly with Echo 3", "Tense with Echo 2", "Resentful of Echo 1"]:
		return { "ok": false, "error": "stop row phrases %s" % str(said) }
	for words: Array in [["female", "her", "her"], ["male", "him", "his"]]:
		rt.flow_ctx.save_data["sanctum"]["roster"][0]["gender"] = words[0]
		var again: Dictionary = StageExploreSnapshotBuilder.build(rt.flow_ctx, 0)["data"]["bond_interrupt"]
		if [again.get("object_word"), again.get("possessive_word")] != [words[1], words[2]]:
			return { "ok": false, "error": "%s pronouns: %s" % [words[0], str(again)] }
	var tied: Array = [{ "echo_id": "a", "strength": -40 }, { "echo_id": "b", "strength": 40 }, { "echo_id": "c", "strength": 40 }]
	var best: Array = BondService.best_first(tied).map(func(b: Dictionary) -> String: return str(b["echo_id"]))
	if best != ["b", "c", "a"]:
		return { "ok": false, "error": "best_first ties: %s" % str(best) }
	var rows: Array = [{ "echo_id": "a", "strength": -40 }, { "echo_id": "b", "strength": 40 }, { "echo_id": "c", "strength": 5 }]
	var fwd: Array = BondService.strongest_first(rows).map(func(b: Dictionary) -> String: return str(b["echo_id"]))
	var rev: Array = BondService.strongest_first([rows[1], rows[0], rows[2]]).map(func(b: Dictionary) -> String: return str(b["echo_id"]))
	if fwd != ["a", "b", "c"] or rev != ["b", "a", "c"]:
		return { "ok": false, "error": "equal strength must keep input order: %s %s" % [str(fwd), str(rev)] }
	return { "ok": true }
