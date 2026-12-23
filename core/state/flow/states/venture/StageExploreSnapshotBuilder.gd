class_name StageExploreSnapshotBuilder

extends RefCounted

const StageExploreModelScript := preload("res://core/realms/StageExploreModel.gd")  # V2-STAGE-001
const SituationModelScript    := preload("res://core/realms/SituationModel.gd")      # V2-INTEL-001
const EmotionServiceScript    := preload("res://core/emotion/EmotionService.gd")
const StageBarksScript        := preload("res://core/realms/StageBarks.gd")

const StageTerrainScript      := preload("res://core/realms/StageTerrain.gd")        # V2-STAGE-004-P2
const StageBondInterruptScript := preload("res://core/realms/StageBondInterrupt.gd")
const StageStopPolicyScript   := preload("res://core/movement/StageStopPolicy.gd")

## V2-INFRA-003 Phase 5 Slice B.
##
## Pure projection for the flow.stage_explore snapshot, extracted verbatim from
## FlowStageExploreState.build_snapshot(). Reads `flow_ctx` and `flow_ctx.save_data` only —
## writes nothing. No save_data mutation, no FlowContext field mutation, no request_save(),
## no service constructed (in particular never SanctumService.new(), whose SanctumState
## constructor can write to save_data via _ensure_sanctum_dict_exists()).
##
## The selected stage comes from RealmService. Its record is live, so this builder
## only reads it. Exploration-specific projection helpers live on FlowStageExploreState.
##
## FlowStageExploreState no longer declares build_snapshot() at all (mirroring
## FlowSanctumState, which likewise kept no delegating static). Every call site — enter(),
## eleven in FlowRuntime, and the test suites — now calls StageExploreSnapshotBuilder.build()
## directly. A delegating static left behind would have proved the extraction did not happen.
##
## Lifecycle work — _lock_map_if_needed(), _reset_session_state(), _fire_entry_anansi_snippets()
## and any other save_data repair — belongs in FlowStageExploreState.enter() BEFORE this is
## called. Never add lifecycle/repair work here.
# Build the flow.stage_explore snapshot.
# Follows the same static builder pattern as FlowSummonState / FlowStageMapState.
static func build(flow_ctx: FlowContext, t: int) -> Dictionary:
	var stage := RealmService.selected_stage(flow_ctx)

	# Guard: no active stage found
	if stage.is_empty():
		return {
			"type": FlowStateIds.STAGE_EXPLORE,
			"data": { "error": "no_active_stage" },
			"actions": {
				"nav.back": {
					"type":  "flow.go_state",
					"to":    FlowStateIds.STAGE_MAP,
					"label": "Back",
					"slot":  "nav.back",
				}
			},
			"meta": { "t": t },
		}

	var map_v: Variant = stage.get("explore_map", {})
	var explore_map: Dictionary = map_v if map_v is Dictionary else {}

	var party_state  := str(explore_map.get("party_state", StageExploreModelScript.STATE_EXPLORING))
	var turn_count   := int(explore_map.get("turn_count", 0))
	var obj_found    := int(explore_map.get("objectives_found", 0))
	var obj_total    := int(explore_map.get("objectives_total", 0))
	var party_pos_v: Variant = explore_map.get("party_pos", { "col": 0, "row": 0 })
	var party_pos: Dictionary = party_pos_v if party_pos_v is Dictionary else { "col": 0, "row": 0 }
	var map_width    := int(explore_map.get("width",  StageExploreModelScript.MIN_WIDTH))
	var map_height   := int(explore_map.get("height", StageExploreModelScript.MIN_HEIGHT))

	# V2-STAGE-004 Phase 2.5 — fog-of-war projection: emit ONLY discovered (revealed==true)
	# situations. Undiscovered situations are absent entirely — true fog (UI cannot draw what
	# it isn't given). Hidden placeholders dropped; the snapshot is the authoritative contract.
	var raw_sits: Variant = explore_map.get("situations", [])
	var situations_raw: Array = raw_sits if raw_sits is Array else []
	var situations: Array = []
	for sit_v in situations_raw:
		var sit: Dictionary = sit_v if sit_v is Dictionary else {}
		if bool(sit.get("revealed", false)):
			situations.append({
				"id":           str(sit.get("id", "")),
				"pos":          sit.get("pos", { "col": 0, "row": 0 }),
				"revealed":     true,
				"type":         str(sit.get("type", "")),
				"is_objective": bool(sit.get("is_objective", false)),
				"resolved":     bool(sit.get("resolved", false)),
				# V2-STAGE-004 Phase 2.5 (pass-fix): passed nodes remain visible on the map
				# but the UI can style them differently (e.g. dimmed icon).
				"passed":       bool(sit.get("passed", false)),
				"ambush":       bool(sit.get("ambush", false)),
			})
		# Undiscovered situations: no entry emitted (true fog of war)

	# Pending situation — set by advance_turn, cleared by engage_situation
	var pending_sit_id := str(explore_map.get("pending_situation_id", ""))
	var pending_sit: Dictionary = {}
	if not pending_sit_id.is_empty():
		for sit_v2 in situations_raw:
			var sit2: Dictionary = sit_v2 if sit_v2 is Dictionary else {}
			if str(sit2.get("id", "")) == pending_sit_id and not bool(sit2.get("resolved", false)):
				pending_sit = sit2
				break

	var has_pending := not pending_sit.is_empty()

	# V2-STAGE-003: pending contact state
	var pending_contact_v: Variant = explore_map.get("pending_contact", {})
	var pending_contact: Dictionary = pending_contact_v if pending_contact_v is Dictionary else {}
	var has_contact := not pending_contact.is_empty()
	var contact_pending: Dictionary = {}
	var contact_responses_out: Array = []
	var contact_echo_bids: Array = []

	if has_contact:
		var contact_cfg_v: Variant = {}
		if flow_ctx.config_service != null:
			var _bal_v: Variant = flow_ctx.config_service.get_balance()
			var _bal: Dictionary = _bal_v if _bal_v is Dictionary else {}
			var _bd_v: Variant = _bal.get("data", {})
			var _bd: Dictionary = _bd_v if _bd_v is Dictionary else {}
			contact_cfg_v = _bd.get("contact", {})
		var contact_cfg: Dictionary = contact_cfg_v if contact_cfg_v is Dictionary else {}
		var roles_cfg_v: Variant = contact_cfg.get("roles", {})
		var roles_cfg: Dictionary = roles_cfg_v if roles_cfg_v is Dictionary else {}
		var contact_role := str(pending_contact.get("role", ""))
		var role_cfg_v: Variant = roles_cfg.get(contact_role, {})
		var role_cfg: Dictionary = role_cfg_v if role_cfg_v is Dictionary else {}

		contact_pending = {
			"role":              contact_role,
			"role_label":        str(role_cfg.get("label", contact_role.capitalize())),
			"name":              str(pending_contact.get("name", "")),
			"virtue_primary":    str(pending_contact.get("virtue_primary",   "")),
			"virtue_secondary":  str(pending_contact.get("virtue_secondary", "")),
			"disposition":       str(pending_contact.get("disposition", "")),
			"fear":              int(pending_contact.get("fear",         50)),
			"morale":            int(pending_contact.get("morale",       50)),
			"turn_current":      int(pending_contact.get("turn_current", 0)),
			"turn_count":        int(pending_contact.get("turn_count",   2)),
			"state":             str(pending_contact.get("state", "pending")),
			"npc_line":          str(pending_contact.get("npc_line",         "")),
			"npc_reaction_word": str(pending_contact.get("npc_reaction_word", "")),
			# V2-PROG-012 playtest fix: winning-turn Storyweight feedback for the speaking Echo.
			# Reset to 0/"" every turn in FlowRuntime._handle_stage_speak_response — never stale.
			"last_turn_storyweight_gain": int(pending_contact.get("last_turn_storyweight_gain", 0)),
			"last_turn_speaker_name":     str(pending_contact.get("last_turn_speaker_name",     "")),
		}

		# Contact responses (pre-generated by FlowRuntime)
		var cr_v: Variant = explore_map.get("contact_responses", [])
		var cr: Array = cr_v if cr_v is Array else []
		for resp_v in cr:
			var resp: Dictionary = resp_v if resp_v is Dictionary else {}
			contact_responses_out.append({
				"echo_id":             str(resp.get("echo_id",             "")),
				"echo_name":           str(resp.get("echo_name",           "")),
				"calling":             str(resp.get("calling",             "")),
				"response_text":       str(resp.get("response_text",       "")),
				"resonance_score":     float(resp.get("resonance_score",   0.5)),
				"emotional_status":   str(resp.get("emotional_status", "grounded")),
				"stat_texture":        str(resp.get("stat_texture",        "thoughtful")),
				"is_calling_aligned":  bool(resp.get("is_calling_aligned", false)),
				"bid_type":            str(resp.get("bid_type",            "")),
			})

		var bid_party := SanctumService.get_active_party_echoes(flow_ctx.save_data)
		var choices := ContactConversationService.prepare_choices(
			flow_ctx.save_data, flow_ctx.config_service, pending_contact, bid_party
		)
		var bid_by_id: Dictionary = choices["bids"]
		for be_v in bid_party:
			var be: Dictionary = be_v
			var be_calling := str(be.get("calling", ""))
			if be_calling.is_empty():
				be_calling = str(be.get("calling_origin", ""))
			var emo_v2: Variant = be.get("emotion", {})
			var emo2: Dictionary = emo_v2 if emo_v2 is Dictionary else {}
			var emotional_status2 := EmotionStatusLean.status_of_emotion(emo2)
			var bid_type := str(bid_by_id.get(str(be.get("id", "")), ""))
			# dominant_vector is the unique differentiator — two echoes with the same calling
			# but different vectors lean in meaningfully different directions.
			var be_dominant_vector := str(be.get("dominant_vector", ""))
			# Generate hint from dominant_vector (not calling) so each echo reads differently.
			var hint := FlowStageExploreState._echo_picker_hint(bid_type, be_dominant_vector)
			# Always include every party echo — bid_type may be empty for neutral echoes.
			# The UI shows alignment/reactive badges when present, plain chip when absent.
			contact_echo_bids.append({
				"echo_id":          str(be.get("id",   "")),
				"echo_name":        str(be.get("name", "")),
				"calling":          be_calling,
				"dominant_vector":  be_dominant_vector,
				"emotional_status": emotional_status2,
				"bid_type":         bid_type,
				"bid_label":        "Wants to help" if bid_type == "alignment" else ("Reacting from fear" if bid_type == "reactive" else ""),
				"hint":             hint,
			})

	# Build situation_pending payload for the UI engagement popup
	var situation_pending: Dictionary = {}
	if has_pending:
		var pend_revealed: bool = bool(pending_sit.get("revealed", false))
		# V2-INTEL-001: include intel_clues + enemy_estimate for previously scouted situations
		var sit_clues_v: Variant = pending_sit.get("intel_clues", [])
		var sit_clues: Array = sit_clues_v if sit_clues_v is Array else []
		var sit_quality := str(pending_sit.get("intel_quality", ""))
		var enemy_estimate := ""
		if str(pending_sit.get("type", "")) == SituationModelScript.TYPE_COMBAT and pend_revealed:
			match sit_quality:
				"precise": enemy_estimate = "You make out %d figures." % (int(pending_sit.get("seed", 0)) % 5 + 1)
				"rough":   enemy_estimate = "Hard to tell — could be a few, could be several."
		# V2-STAGE-004 Phase 5: authored choice list for obstacle/structure situations.
		# Empty for all other types — only these two route to the "choice" panel_kind
		# (see SituationResolutionService + data.stages.situation_resolution config).
		var pend_type := str(pending_sit.get("type", ""))
		var pend_choices: Array = []
		if pend_revealed and (pend_type == SituationModelScript.TYPE_OBSTACLE or pend_type == SituationModelScript.TYPE_STRUCTURE):
			pend_choices = FlowStageExploreState._build_situation_choices(flow_ctx, pend_type)
		situation_pending = {
			"situation_id":   pending_sit_id,
			"revealed":       pend_revealed,
			"type":           str(pending_sit.get("type", "unknown")) if pend_revealed else "hidden",
			"is_objective":   bool(pending_sit.get("is_objective", false)) if pend_revealed else false,
			"intel_clues":    sit_clues,
			"choices":        pend_choices,
			"intel_quality":  sit_quality,
			"enemy_estimate": enemy_estimate,
		}

	# Party preview (same shape as flow.stage and flow.stage_map)
	var sanctum_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
	var active_ids_v: Variant = sanctum.get("active_party_ids", [])
	var active_ids: Array = active_ids_v if active_ids_v is Array else []
	var roster_v: Variant = sanctum.get("roster", [])
	var roster: Array = roster_v if roster_v is Array else []
	var party_preview: Array = []
	var pp_damage := _dict(explore_map.get("stage_damage", {}))
	var party_max := ConfigService.get_party_max_size(flow_ctx.config_service)
	var pp_bonds_v: Variant = sanctum.get("bonds", [])
	var pp_bonds: Array = pp_bonds_v if pp_bonds_v is Array else []
	var pp_bond_cfg: Dictionary = {}
	if not pp_bonds.is_empty():
		pp_bond_cfg = ConfigService.get_bond_cfg(flow_ctx.config_service)
	var pp_benched: Array = StageBondInterruptScript.benched_ids(explore_map)
	for echo_id_v in active_ids:
		if party_preview.size() >= party_max:
			break
		var echo_id := str(echo_id_v)
		for echo_v in roster:
			var echo: Dictionary = echo_v if echo_v is Dictionary else {}
			if str(echo.get("id", "")) == echo_id:
				# V2-STAGE-004 Phase 5: mirror the contact-bids emotional_status derivation
				# (see contact_echo_bids above) -- defaults to "grounded" defensively.
				var pp_emo_v: Variant = echo.get("emotion", {})
				var pp_emo: Dictionary = pp_emo_v if pp_emo_v is Dictionary else {}
				var pp_emotional_status := EmotionStatusLean.status_of_emotion(pp_emo)
				var pp_max_hp := int((EchoActor.from_echo(echo).get("stats", {}) as Dictionary).get("max_hp", 0))
				party_preview.append({
					"hp":               maxi(pp_max_hp - int(pp_damage.get(echo_id, 0)), mini(pp_max_hp, 1)),
					"max_hp":           pp_max_hp,
					"id":               echo_id,
					"name":             str(echo.get("name", "")),
					"rank":             int(echo.get("rank", 1)),
					"calling_origin":   str(echo.get("calling_origin", "")),
					"emotional_status": pp_emotional_status,
				})
				if pp_benched.has(echo_id):
					(party_preview.back() as Dictionary)["benched"] = true
				if not pp_bonds.is_empty():
					_add_bond_fields(party_preview.back(), pp_bonds, roster, pp_bond_cfg)
				break

	var is_exploring := party_state == StageExploreModelScript.STATE_EXPLORING
	var bond_interrupt := _project_bond_interrupt(explore_map, roster, flow_ctx, stage, party_preview)
	var has_bond := not bond_interrupt.is_empty()

	# V2-STAGE-002: project stage objectives with label, reveal_hint, completed, required.
	var objectives: Array = FlowStageExploreState._build_objective_entries(flow_ctx, stage, explore_map)
	var objectives_remaining := 0
	for _obj_entry_v in objectives:
		var _oe: Dictionary = _obj_entry_v if _obj_entry_v is Dictionary else {}
		if bool(_oe.get("required", true)) and not bool(_oe.get("completed", false)):
			objectives_remaining += 1

	# V2-STAGE-002: calling-action bonuses + fear-based actions.
	var party_calling_actions: Array = []
	var calling_action_slots: Dictionary = FlowStageExploreState._build_calling_actions(flow_ctx, stage, party_calling_actions)

	# V2-STAGE-002: party return request — fires when avg party fear > threshold.
	var party_requesting_return := FlowStageExploreState._check_party_return_request(flow_ctx)

	var actions: Dictionary = {
		"cta.advance_turn": {
			"type":     "stage.advance_turn",
			"label":    "Advance",
			"slot":     "cta.advance_turn",
			"disabled": not is_exploring or has_pending or has_bond,
		},
		"cta.return_home": {
			"type":     "stage.return_home",
			"label":    "Return Home",
			"slot":     "cta.return_home",
			"disabled": has_pending or has_bond,
		},
		"nav.back": {
			"type":     "flow.go_state",
			"to":       FlowStateIds.STAGE_MAP,
			"label":    "Back",
			"slot":     "nav.back",
			"disabled": is_exploring,  # Party is in the field — can't teleport back
		},
	}

	# V2-STAGE-003: when contact conversation is active, override normal explore actions
	if has_contact:
		# Disable advance_turn and return_home during conversation
		actions["cta.advance_turn"]["disabled"] = true
		actions["cta.return_home"]["disabled"]   = true
		# disengage_contact always present
		actions["cta.disengage_contact"] = {
			"type":  "stage.disengage_contact",
			"label": "Disengage",
			"slot":  "cta.disengage_contact",
		}
		# speak_response slots — one per response option
		for _cr_v in contact_responses_out:
			var _cr: Dictionary = _cr_v if _cr_v is Dictionary else {}
			var _cr_eid := str(_cr.get("echo_id", ""))
			if not _cr_eid.is_empty():
				actions["cta.speak_response." + _cr_eid] = {
					"type":    "stage.speak_response",
					"echo_id": _cr_eid,
					"label":   str(_cr.get("echo_name", _cr_eid)),
					"slot":    "cta.speak_response." + _cr_eid,
				}
		# consult_echoes slot: show when party > 3 and responses not yet generated.
		# Include all party IDs in the action — handler trims to max 3 automatically.
		var _snap_party_ids_v: Variant = flow_ctx.save_data.get("sanctum", {}).get("active_party_ids", []) \
			if flow_ctx.save_data.get("sanctum", null) is Dictionary else []
		var _snap_party_ids: Array = _snap_party_ids_v if _snap_party_ids_v is Array else []
		var _snap_party_count := _snap_party_ids.size()
		if contact_responses_out.is_empty() and _snap_party_count > 3:
			actions["cta.consult_echoes"] = {
				"type":     "stage.consult_echoes",
				"echo_ids": _snap_party_ids,
				"label":    "Hear Them Out",
				"slot":     "cta.consult_echoes",
			}

	if has_pending:
		actions["cta.engage_situation"] = {
			"type":         "stage.engage_situation",
			"situation_id": pending_sit_id,
			"label":        "Enter",
			"slot":         "cta.engage_situation",
		}
		# V2-STAGE-002: player can dismiss the engagement popup without resolving the situation.
		actions["cta.ignore_situation"] = {
			"type":         "stage.ignore_situation",
			"situation_id": pending_sit_id,
			"label":        "Ignore",
			"slot":         "cta.ignore_situation",
		}

	# The two answers to a bond stop; absent otherwise, so an idle snapshot keeps its key set.
	# The two labels: APPROVED (Jeff 2026-12-22, D-155).
	if has_bond:
		for _bond_choice: String in ["rescue", "abandon"]:
			actions["cta.bond_" + _bond_choice] = {
				"type":   "stage.bond_interrupt.resolve",
				"choice": _bond_choice,
				"label":  "Go back" if _bond_choice == "rescue" else "Keep going",
				"slot":   "cta.bond_" + _bond_choice,
			}

	# Stage-complete gate: ObjectiveModel.stage_completable (D-82). Skipping an optional
	# objective is allowed; the "one overcome" term is the D94 guard, so a stage with no
	# required objective cannot complete on entry or on dismissing a popup.
	if is_exploring and not has_pending and not has_bond and ObjectiveModel.stage_completable(objectives):
		actions["cta.proceed_to_stage_map"] = {
			"type":  "flow.complete_stage",
			"label": "Stage Complete",
			"slot":  "cta.proceed_to_stage_map",
		}

	# V2-STAGE-002: party return request notification action (separate from player-initiated).
	if party_requesting_return and is_exploring:
		actions["cta.party_return_request"] = {
			"type":  "ui.show_return_confirm",
			"label": "Party Requests Return",
			"slot":  "cta.party_return_request",
		}

	# Add calling-action bonus slots to actions dict.
	for _slot_key in calling_action_slots:
		actions[_slot_key] = calling_action_slots[_slot_key]

	# V2-STAGE-004-P2: resolve directive fields for snapshot projection.
	# Reads active_directive_id from save_data → looks up directive dict from balance config.
	var _dir_snap: Dictionary = DirectiveService.resolve(flow_ctx.save_data, ConfigService.get_directives_cfg(flow_ctx.config_service)) \
		if flow_ctx.config_service != null else {}
	var _dir_id_snap := str(_dir_snap.get("id", DirectiveService.active_id(flow_ctx.save_data)))
	var _step_budget_snap := int(_dir_snap.get("step_budget", DirectiveService.DEFAULT_STEP_BUDGET))

	# V2-STAGE-004 Phase 5: composite directive field — bundles the active directive's
	# id + label so the UI does not need to separately resolve config to show it.
	# All existing individual directive-derived fields (step_budget etc.) are unchanged.
	var _directive_snap: Dictionary = {
		"id":    _dir_id_snap,
		"label": str(_dir_snap.get("label", "")),
	}

	# steps_to_target: BFS distance from party to the in-transit target situation.
	var _steps_to_target := 0
	var _target_sit_id_snap := str(explore_map.get("target_situation_id", ""))
	if not _target_sit_id_snap.is_empty():
		var _tsit_pos_v: Variant = { "col": 0, "row": 0 }
		for _sn_v in situations_raw:
			var _sn: Dictionary = _sn_v if _sn_v is Dictionary else {}
			if str(_sn.get("id", "")) == _target_sit_id_snap:
				var _snp_v: Variant = _sn.get("pos", { "col": 0, "row": 0 })
				_tsit_pos_v = _snp_v if _snp_v is Dictionary else { "col": 0, "row": 0 }
				break
		var _tsit_pos: Dictionary = _tsit_pos_v if _tsit_pos_v is Dictionary else { "col": 0, "row": 0 }
		var _terrain_snap_v: Variant = explore_map.get("terrain", {})
		var _terrain_snap: Dictionary = _terrain_snap_v if _terrain_snap_v is Dictionary else {}
		var _wk_snap: Dictionary = StageTerrainScript.walkable_set(_terrain_snap)
		if not _wk_snap.is_empty():
			var _df_snap: Dictionary = StageTerrainScript.bfs_distance_field(_tsit_pos, _wk_snap)
			var _pk_snap: String = "%d,%d" % [int(party_pos.get("col", 0)), int(party_pos.get("row", 0))]
			_steps_to_target = int(_df_snap.get(_pk_snap, 0))
		else:
			_steps_to_target = GridService.chebyshev_distance(party_pos, _tsit_pos)

	var snap: Dictionary = {
		"type": FlowStateIds.STAGE_EXPLORE,
		"data": {
			"stage_id":               flow_ctx.stage_id,
			"realm_id":               flow_ctx.realm_id,
			"map_width":              map_width,
			"map_height":             map_height,
			"party_pos":              party_pos,
			"party_state":            party_state,
			"turn_count":             turn_count,
			"objectives_found":       obj_found,
			"objectives_total":       obj_total,
			"objectives":             objectives,
			"objectives_remaining":   objectives_remaining,
			"situations":             situations,
			"situation_pending":      situation_pending,
			"party_preview":          party_preview,
			"party_calling_actions":  party_calling_actions,
			"party_requesting_return": party_requesting_return,
			"contact_pending":         contact_pending,
			"contact_responses":       contact_responses_out,
			"contact_echo_bids":       contact_echo_bids,
			# V2-STAGE-004 Phase 5: composite directive (id + label) for UI display.
			"directive":               _directive_snap,
			# V2-STAGE-004-P2 traversal fields
			"step_budget":             _step_budget_snap,
			"steps_to_target":         _steps_to_target,
			"in_transit":              bool(explore_map.get("in_transit", false)),
			"target_situation_id":     str(explore_map.get("target_situation_id", "")),
			"terrain":                 explore_map.get("terrain", {}),
			# traveled_path: Array of {col,row} dicts — DESTINATIONS ONLY, one per cell entered
			# this turn. Excludes the origin (movement-contract path-excludes-origin rule).
			# Empty when no movement occurred (non-advance refreshes). UI uses this for chained tween.
			"traveled_path":           FlowStageExploreState._project_traveled_path(explore_map),
			# traveled_origin: {col,row} — the pre-advance cell the path starts FROM. The UI
			# anchors the first tween segment / ghost here. Falls back to the current party
			# cell when no advance has been stashed (zero-step advance, session reset).
			"traveled_origin":         FlowStageExploreState._project_traveled_origin(explore_map),
			# V2-STAGE-004 Phase 2.5: discovered-tile set { "col,row": true } for fog-of-war rendering.
			# Three tile states: void (not walkable) = no tile; walkable + in explored_cells = normal;
			# walkable + NOT in explored_cells = fog tile. Drives both overview and in-exploration views.
			"explored_cells":          explore_map.get("explored_cells", {}),
			# V2-STAGE-004 Phase 5: transient travel-beat fields, stashed onto explore_map by
			# FlowRuntime._handle_stage_advance_turn only when the party actually moved this turn.
			# Same lifecycle as last_traveled_path: cleared by session reset, absent/empty on
			# non-advance refreshes (contact turns, situation overlays, etc.).
			"travel_bark":             FlowStageExploreState._project_travel_bark(explore_map),
			"travel_snippet":          str(explore_map.get("travel_snippet", "")),
			"stop":                    _project_stop(explore_map, party_pos),
			"travel_why":              _hazard_log_why(explore_map, party_pos),
			"known_hazards":           _project_known_hazards(explore_map),
			"hazard_beats":            _project_hazard_beats(explore_map),
			"hazard_damage":           _project_hazard_damage(explore_map),
			"effective_steps":         int(explore_map.get("last_effective_steps", _step_budget_snap)),
			"commitment_depth":        _commitment_depth(explore_map, _step_budget_snap),
			"presentation":            ConfigService.get_stage_presentation_cfg(flow_ctx.config_service),
			"camera_shake_cfg":        ConfigService.get_camera_shake_cfg(flow_ctx.config_service),
			# What the party has gathered and has not yet settled: { ase, ekwan, overcome, total,
			# nothing_new, gathered: { ase, ekwan, rows, has_fight_rows, has_found_rows } }. No odds. Read only.
			"carry_home_preview":      _carry_preview(flow_ctx),
			# The pack button and the one-discard state of the path view. Always on a path.
			"inventory":               InventoryRules.projection(flow_ctx, true),
		},
		"actions": actions,
		"meta": { "t": t },
	}
	# One-shot, present only when true: the standoff card's Sanctum button asks the UI to open the return confirmation.
	if flow_ctx.pending_return_confirm:
		snap["data"]["return_confirm_requested"] = true
	# Present only while a card bark waits, so a path with none keeps its key set.
	var card_barks := StageBarksScript.project(explore_map)
	if not card_barks.is_empty():
		snap["data"]["card_barks"] = card_barks
	# Present only while a bond stop waits, so the snapshot of a path with no stop keeps its key set.
	if has_bond:
		snap["data"]["bond_interrupt"] = bond_interrupt
	# Present only while the next Advance is the tending one (D-43), so a path with none keeps its key set.
	if int(explore_map.get(StageBondInterruptScript.TENDING_KEY, 0)) > 0:
		snap["data"]["tending"] = true
	return snap


## Puts the one-time `data.bond_answer` on the snapshot that answers a bond stop, and only on that one:
## { choice, applied, echo_id, step: { from, to } | {}, reluctant_ids, cost? (rescue): { ase, ekwan,
## tending }, turned_back? (override): { echo_id, fear_delta, line }, bond_change?: { a_id, b_id, a_name,
## b_name, direction } }. Never saved, so no rebuild carries it (`StageBondInterrupt.answer_view`).
static func add_bond_answer(snap: Dictionary, answer: Dictionary) -> void:
	(snap["data"] as Dictionary)["bond_answer"] = answer


## The waiting bond stop: { echo_id, name, cause, candidates: [{ echo_id, name, band, reluctant }] } in party order; {} when none.
## Adds `bond_tags`, `bond_levels` and `bonds` to one party_preview row, each only when non-empty.
## Rows come from BondService.entries_for over shown_partners: the call the party screen makes.
## `bond_tags` counts by side ({ friend, rival }, a key only above 0); `bond_levels` counts the same bonds by level name.
static func _add_bond_fields(row: Dictionary, bonds: Array, roster: Array, bond_cfg: Dictionary) -> void:
	var id := str(row.get("id", ""))
	var partners: Array = BondService.shown_partners(bonds, id)
	if partners.is_empty():
		return
	var rows: Array = BondService.entries_for(id, partners, roster, bonds, bond_cfg)
	var tags := BondService.side_counts(rows)
	if not tags.is_empty():
		row["bond_tags"] = tags
		row["bond_levels"] = BondService.level_counts(rows)
	if not rows.is_empty():
		row["bonds"] = rows


## `bonds` is the stopped Echo's own bond rows to the party, no tier-0 ties, best bond first, equal strength in party order.
## `object_word` and `possessive_word` are the stopped Echo's pronouns for the reason line.
static func _project_bond_interrupt(explore_map: Dictionary, roster: Array, flow_ctx: FlowContext, stage: Dictionary, party_preview: Array) -> Dictionary:
	var raw := _dict(explore_map.get("pending_bond_interrupt", {}))
	if raw.is_empty():
		return {}
	var names: Dictionary = {}
	for e_v in roster:
		if e_v is Dictionary:
			names[str((e_v as Dictionary).get("id", ""))] = str((e_v as Dictionary).get("name", ""))
	var candidates: Array = []
	for c_v in (raw.get("candidates", []) if raw.get("candidates", []) is Array else []):
		var c := _dict(c_v)
		var cid := str(c.get("echo_id", ""))
		candidates.append({ "echo_id": cid, "name": str(names.get(cid, "")), "band": str(c.get("band", "")),
			"reluctant": bool(c.get("reluctant", false)) })
	var id := str(raw.get("echo_id", ""))
	var fx := ActiveStageService.get_payout_factors(flow_ctx, flow_ctx.config_service)
	var costs := StageBondInterruptScript.cost_preview(raw, flow_ctx.save_data, stage, flow_ctx.config_service,
		float(fx["realm_scale"]), float(fx["replay_factor"]))
	var own_rows: Dictionary = {}
	for p_v in party_preview:
		if str(_dict(p_v).get("id", "")) == id:
			for b_v in _dict(p_v).get("bonds", []):
				own_rows[str(_dict(b_v).get("echo_id", ""))] = b_v
	var line_rows: Array = []
	for p_v in party_preview:
		var b: Dictionary = _dict(own_rows.get(str(_dict(p_v).get("id", "")), {}))
		if not b.is_empty() and int(b.get("tier", 0)) != 0:
			var line_row: Dictionary = b.duplicate()
			line_row["phrase"] = BondService.get_tier_phrase(int(b.get("tier", 0)))
			line_rows.append(line_row)
	return { "echo_id": id, "name": str(names.get(id, "")), "cause": str(raw.get("cause", "")), "candidates": candidates, "costs": costs,
		"bonds": BondService.best_first(line_rows),
		"object_word": BondService.them_word(id, roster), "possessive_word": BondService.their_word(id, roster) }


## The carry-home preview. `items_at_risk` is present only when an item is at risk: [{ type_id, kind, grade,
## quantity, source ("gathered"|"held"), mark_index (-1 for "gathered") }], open item rows first, then held pieces.
## `nothing_new` is false whenever an item is at risk (even with 0 Ase and 0 Ekwan), so a non-empty `items_at_risk`
## and `nothing_new == false` always agree; the UI reads `items_at_risk` for the "nothing gathered" wording.
static func _carry_preview(flow_ctx: FlowContext) -> Dictionary:
	var plan := StageSettlementService.settle_plan(flow_ctx, flow_ctx.config_service)
	var preview := { "ase": plan["ase"], "ekwan": plan["ekwan"], "overcome": plan["overcome"], "total": plan["total"],
		"nothing_new": plan["nothing_new"],
		"gathered": { "ase": plan["ase"], "ekwan": plan["ekwan"], "rows": plan["rows"],
			"has_fight_rows": int(plan["fight_rows"]) > 0, "has_found_rows": int(plan["found_rows"]) > 0 } }
	if int(plan["item_rows"]) > 0 or int(plan["held_pieces"]) > 0:
		var at_risk := StageSettlementService.items_at_risk(flow_ctx, flow_ctx.config_service)
		if not at_risk.is_empty():
			preview["items_at_risk"] = at_risk
	return preview


static func _commitment_depth(explore_map: Dictionary, step_budget: int) -> int:
	var v: Variant = explore_map.get("last_commitment_depth", step_budget)
	return clampi(int(v), 0, step_budget) if (v is int or v is float) else step_budget


static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


## Found hazards only, no id. Hidden hazards are never read here.
static func _project_known_hazards(explore_map: Dictionary) -> Array:
	var out: Array = []
	var raw: Variant = explore_map.get("known_hazards", [])
	for h_v in (raw if raw is Array else []):
		if h_v is Dictionary:
			var h: Dictionary = h_v
			out.append({"type": str(h.get("type", "")), "col": int(h.get("col", 0)), "row": int(h.get("row", 0)),
				"triggered": bool(h.get("triggered", false))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["col"]) < int(b["col"]) if int(a["col"]) != int(b["col"]) else int(a["row"]) < int(b["row"]))
	return out


## The sanitised why plus `hazard_log`, `known_slowing` and `hazard_log_echo_id`. All three are derived here and never written to `explore_map`,
## so they stay out of WHY_SLOTS (the turn service saves its sanitise_why result).
static func _hazard_log_why(explore_map: Dictionary, party_pos: Dictionary) -> Dictionary:
	var why := StageStopPolicyScript.sanitise_why(_dict(explore_map.get("travel_why", {})))
	var note: String = why["hazard_note"]
	var beats := _project_hazard_beats(explore_map)
	var path := FlowStageExploreState._project_traveled_path(explore_map)
	why["hazard_log"] = StageStopPolicyScript.hazard_log(beats, path, note, _project_hazard_damage(explore_map))
	why["known_slowing"] = _project_stop(explore_map, party_pos)["kind"] == "held_up" and note == "" and why["cause"] != "party"
	why["hazard_log_echo_id"] = str(StageStopPolicyScript.avoided_beat(beats, path).get("echo_id", "")) if why["hazard_log"] == "noticed_avoided" else ""
	return why


## Latest Advance's discoveries, kept in step order. `echo_id` is for the card pulse and is never shown.
static func _project_hazard_beats(explore_map: Dictionary) -> Array:
	var out: Array = []
	var raw: Variant = explore_map.get("hazard_beats", [])
	for b_v in (raw if raw is Array else []):
		if b_v is Dictionary:
			var b: Dictionary = b_v
			out.append({"col": int(b.get("col", 0)), "row": int(b.get("row", 0)), "type": str(b.get("type", "")),
				"step_index": int(b.get("step_index", 0)), "mode": str(b.get("mode", "")), "echo_id": str(b.get("echo_id", "")),
				"trapped": bool(b.get("trapped", false))})
	return out


## Health a burn took in the latest Advance, party order. `echo_id` only matches a card; the screen never shows it.
static func _project_hazard_damage(explore_map: Dictionary) -> Array:
	var out: Array = []
	var raw: Variant = explore_map.get("hazard_damage", [])
	for d_v in (raw if raw is Array else []):
		if d_v is Dictionary:
			var d: Dictionary = d_v
			out.append({"col": int(d.get("col", 0)), "row": int(d.get("row", 0)), "step_index": int(d.get("step_index", 0)),
				"echo_id": str(d.get("echo_id", "")), "amount": int(d.get("amount", 0)), "hp_before": int(d.get("hp_before", 0)),
				"hp_after": int(d.get("hp_after", 0)), "max_hp": int(d.get("max_hp", 0))})
	return out


## Last Advance's stop; an empty kind (no Advance yet) sits on the party cell.
static func _project_stop(explore_map: Dictionary, party_pos: Dictionary) -> Dictionary:
	var raw := _dict(explore_map.get("last_stop", {}))
	return {
		"kind":    str(raw.get("kind", "")),
		"col":     int(raw.get("col", party_pos.get("col", 0))),
		"row":     int(raw.get("row", party_pos.get("row", 0))),
		"echo_id": str(raw.get("echo_id", "")),
	}
