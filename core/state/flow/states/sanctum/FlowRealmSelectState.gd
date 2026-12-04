class_name FlowRealmSelectState

extends State

# REALM-001: Config-driven realm selection screen.
# Reads realm list from realms.json via ConfigService.
# Computes runtime lock status from save_data["realms"] via RealmService.
#
# Realm card selection is per-row dispatch from UI (not in snapshot.actions),
# consistent with other sanctum screens.
# snapshot.actions only contains nav.back.

func _init(id: String = FlowStateIds.REALM_SELECT) -> void:
	super(id)

func enter(ctx: RefCounted, t: int) -> void:
	var flow_ctx := ctx as FlowContext

	# Load realm config
	var realms_cfg : Dictionary = flow_ctx.config_service.get_realms()
	var data_v: Variant = realms_cfg.get("data", {})
	var cfg_data: Dictionary = data_v if data_v is Dictionary else {}

	var realm_order_v: Variant = cfg_data.get("realm_order", [])
	var realm_order: Array = realm_order_v if realm_order_v is Array else []

	var realms_map_v: Variant = cfg_data.get("realms", {})
	var realms_map: Dictionary = realms_map_v if realms_map_v is Dictionary else {}

	# Current save state for lock computation
	var save_realms_v: Variant = flow_ctx.save_data.get("realms", {})
	var save_realms: Dictionary = save_realms_v if save_realms_v is Dictionary else {}

	# Build config list for lock computation (ordered by realm_order)
	var realm_cfg_list: Array = []
	for rid in realm_order:
		if realms_map.has(rid):
			realm_cfg_list.append(realms_map[rid])

	var locks := RealmService.compute_runtime_locks(realm_cfg_list, save_realms)

	# Build realm cards for snapshot
	var realms_out: Array = []
	for rid in realm_order:
		if not realms_map.has(rid):
			continue

		var cfg_entry_v: Variant = realms_map[rid]
		var cfg_entry: Dictionary = cfg_entry_v if cfg_entry_v is Dictionary else {}

		# Runtime status from save, or "not_started" if never touched
		var saved_v: Variant = save_realms.get(rid, {})
		var saved: Dictionary = saved_v if saved_v is Dictionary else {}
		var status := str(saved.get("status", RealmModel.STATUS_NOT_STARTED))

		# Locked = computed runtime lock
		var is_locked: bool = locks.get(rid, false)

		realms_out.append({
			"id":          str(cfg_entry.get("id", rid)),
			"name":        str(cfg_entry.get("name", rid)),
			"virtue":      str(cfg_entry.get("virtue", "")),
			"description": str(cfg_entry.get("description", "")),
			"stage_count_min": int(cfg_entry.get("stage_count_min", 0)),
			"stage_count_max": int(cfg_entry.get("stage_count_max", 0)),
			"status":      status,
			"locked":      is_locked,
		})

	# V2-WEAVE-001: Thread count + last earned for post-realm feedback
	var _sanctum_rs_v: Variant = flow_ctx.save_data.get("sanctum", {})
	var _sanctum_rs: Dictionary = _sanctum_rs_v if _sanctum_rs_v is Dictionary else {}
	var _threads_rs_v: Variant = _sanctum_rs.get("threads", {})
	var _threads_rs: Dictionary = _threads_rs_v if _threads_rs_v is Dictionary else {}
	var _last_threads_earned: Array = flow_ctx.last_realm_threads_earned.duplicate(true)
	var _cfgs := ConfigService.get_thread_cap_cfgs(flow_ctx.config_service)
	var _view := ThreadService.reserve_view(_threads_rs, ThreadService.cap_for(flow_ctx.save_data, flow_ctx.config_service), _cfgs["threads"])
	var _earned_ids: Array = _last_threads_earned.map(func(th): return str((th as Dictionary).get("id", "")) if th is Dictionary else "")
	var _entered_held: Array = (_view["held"] as Array).filter(func(e): return _earned_ids.has(e["id"]))
	var _entered_loose: Array = (_view["loose"] as Array).filter(func(e): return _earned_ids.has(e["id"]))
	var _reserve_full: bool = int(_view["held_count"]) >= int(_view["cap"])
	var _result := {
		"earned_count":   _last_threads_earned.size(),
		"entered_held":   _entered_held,
		"entered_loose":  _entered_loose,
		"reserve_full":   _reserve_full,
		"decision":       "weave_one" if (_last_threads_earned.size() > 0 and _reserve_full and bool(_view["a_thread_is_loose"])) else "none",
	}

	flow_ctx.last_snapshot = {
		"type": FlowStateIds.REALM_SELECT,
		"data": {
			"title":               "Select Realm",
			"current_realm_id":    flow_ctx.realm_id,
			"realms":              realms_out,
			"thread_count":        _view["all_count"],         # all Threads, held and loose (D-33d)
			"last_threads_earned": _last_threads_earned,  # V2-WEAVE-001: from most recent realm
			"thread_held_count":   _view["held_count"],   # V2-WEAVE-003
			"thread_loose_count":  _view["loose_count"],  # V2-WEAVE-003
			"thread_cap":          _view["cap"],          # V2-WEAVE-003
			"a_thread_is_loose":   _view["a_thread_is_loose"],  # V2-WEAVE-003
			"last_threads_result": _result,               # V2-WEAVE-003: facts about the most recent payout
		},
		"actions": {
			"nav.back": {
				"type":  "flow.go_state",
				"to":    FlowStateIds.SANCTUM,
				"label": "← Back",
				"slot":  "nav.back",
			}
		},
		"meta": { "t": t }
	}

func exit(ctx: RefCounted, t: int) -> void:
	pass
